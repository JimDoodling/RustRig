#include "plough.h"

#include <algorithm>
#include <cmath>

namespace rr {

namespace {
const double kClearance = 0.01; // m of room left under the bar where soil was cut
const double kInTheWay = 1e-4;  // m: less soil than this in the bar's path is not worth moving
const double kBuried = 0.02;    // m: soil standing this far up the bar is burying it, not carrying it

// Height of the underside of a bar over x. False where the bar is not over x at all.
bool underside(double ax, double ay, double bx, double by, double r, double x, double &y) {
	if (ax > bx) {
		std::swap(ax, bx);
		std::swap(ay, by);
	}
	bool found = false;
	y = 1e18;
	const double dx = bx - ax, dy = by - ay, len = std::hypot(dx, dy);
	if (len > 1e-9) {
		// the bar's lower side: its centre line moved down along its own normal
		const double ox = r * dy / len, oy = -r * dx / len;
		if (dx > 1e-9 && x >= ax + ox && x <= bx + ox) {
			y = ay + oy + dy * (x - ax - ox) / dx;
			found = true;
		}
	}
	for (int end = 0; end < 2; end++) { // the rounded ends
		const double ex = end ? bx : ax, ey = end ? by : ay;
		const double off = x - ex;
		if (std::fabs(off) > r) continue;
		y = std::min(y, ey - std::sqrt(r * r - off * off));
		found = true;
	}
	return found;
}

// The lowest the bar's underside comes anywhere over the ground that column i shapes: the surface runs
// straight from each column to the next, so a column holds up the ground one column's width either side
// of itself, and a thin bar can come down between two columns.
bool lowest_over(const Bar &b, int64_t i, double &y) {
	const double x = double(i) * kColumnWidth;
	bool found = false;
	y = 1e18;
	const auto look = [&](double at) {
		double u = 0.0;
		if (std::fabs(at - x) > kColumnWidth || !underside(b.ax, b.ay, b.bx, b.by, b.radius, at, u)) return;
		y = std::min(y, u);
		found = true;
	};
	for (int k = -2; k <= 2; k++) look(x + 0.5 * kColumnWidth * k);
	look(b.ax);
	look(b.bx);
	return found;
}

// What of column i stands in the bar's path. `cut` is how far the column has to come down for the bar to
// pass: soil the bar is moving into, or soil that has been heaped against it (a bar lying on the ground
// has neither). `swept` is how much of that the bar's own movement this step pushes through, and `resist`
// the pressure the soil at the bar's underside pushes back with.
struct InTheWay {
	double cut = 0.0, swept = 0.0, resist = 0.0, pass_y = 0.0;
	bool rock = false;
};

InTheWay in_the_way(const Ground &ground, const Bar &now, const Bar &then, int64_t i, double width) {
	InTheWay w;
	const Column *c = ground.at(i);
	if (!c || c->count == 0 || !lowest_over(then, i, w.pass_y)) return w;
	double before = 0.0;
	double reached = c->top;
	if (lowest_over(now, i, before)) reached = std::min(reached, before);
	const double depth = c->top - w.pass_y;
	if (reached - w.pass_y < kInTheWay && depth < kBuried) return w;
	w.cut = depth + kClearance;
	w.swept = std::max(0.0, reached - w.pass_y);
	// the layer the bar's underside ends up in is the one that has to give
	double above = 0.0;
	for (int l = 0; l < c->count; l++) {
		const SoilMaterial &m = ground.material(c->layers[l].material);
		const bool last = l + 1 == c->count;
		if (m.rigid) {
			w.rock = true;
			return w;
		}
		if (last || above + double(c->layers[l].thickness) >= w.cut) {
			w.resist = ground.patch(c->layers[l].material, double(i) * kColumnWidth).firm * m.bearing(double(c->layers[l].sink) + std::max(0.0, depth - above), width);
			return w;
		}
		above += double(c->layers[l].thickness);
	}
	return w;
}
} // namespace

Ploughed plough(Ground &ground, const Bar &bar, double width, double mass, double dt) {
	Ploughed out;
	const double vx = 0.5 * (bar.avx + bar.bvx), vy = 0.5 * (bar.avy + bar.bvy);
	const double speed = std::hypot(vx, vy);
	if (speed < 1e-3) return out;
	Bar then = bar;
	then.ax += bar.avx * dt;
	then.ay += bar.avy * dt;
	then.bx += bar.bvx * dt;
	then.by += bar.bvy * dt;
	const int64_t i0 = Ground::column_at(std::min(then.ax, then.bx) - bar.radius) - 1;
	const int64_t i1 = Ground::column_at(std::max(then.ax, then.bx) + bar.radius) + 2;

	// What it would cost to push through everything in the way: the soil's pressure times the volume the
	// bar sweeps. Rock in the way cannot be moved at all.
	double cost = 0.0;
	bool any = false;
	for (int64_t i = i0; i <= i1; i++) {
		const InTheWay w = in_the_way(ground, bar, then, i, width);
		if (w.rock) return out;
		any = any || w.cut > 0.0;
		cost += w.resist * w.swept * width * kColumnWidth;
	}
	// Soil that can take all the bar's energy within this step stops it: that is a collision, not ploughing.
	if (cost >= 0.5 * mass * speed * speed) return out;
	out.ploughs = true;
	if (!any) return out;

	// Move it. Soil goes the way the bar is going: along the road it is shoved ahead, straight down it is pressed.
	const double along_share = vy < 0.0 ? vx * vx / (speed * speed) : 1.0;
	const int64_t dir = vx >= 0.0 ? 1 : -1;
	double wx = 0.0, wy = 0.0, spilled = 0.0, spilled_at = 0.0;
	for (int64_t i = dir > 0 ? i0 : i1; i >= i0 && i <= i1; i += dir) {
		const InTheWay w = in_the_way(ground, bar, then, i, width);
		if (w.cut <= 0.0 || w.rock) continue;
		Column *c = ground.at(i);
		double left = w.cut;
		while (left > 1e-6 && c->count > 0 && !ground.material(c->layers[0].material).rigid) {
			const double take = c->count > 1 ? std::min(left, double(c->layers[0].thickness)) : left;
			const double along = along_share * take;
			if (along > 1e-6) {
				double off = 0.0;
				ground.shove(i, along, i + dir, width, &off);
				spilled += off;
				spilled_at += off * double(i + dir) * kColumnWidth;
			}
			ground.press(i, take - along);
			left -= take;
		}
		const double work = w.resist * w.swept * width * kColumnWidth;
		out.work += work;
		wx += work * double(i) * kColumnWidth;
		wy += work * w.pass_y;
	}
	if (spilled > 0.0) {
		out.spilled = spilled * kColumnWidth;
		out.spilled_x = spilled_at / spilled;
		out.spilled_speed = vx;
	}
	if (out.work <= 0.0) return out;
	// The work came out of the bar's motion: a force against the way it is going.
	const double force = out.work / (speed * dt);
	out.fx = -force * vx / speed;
	out.fy = -force * vy / speed;
	out.x = wx / out.work;
	out.y = wy / out.work;
	return out;
}

} // namespace rr
