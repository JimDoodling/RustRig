#include "tyre.h"

#include <algorithm>
#include <cmath>

namespace rr {

namespace {
const double kGravity = 9.81;
const double kWaterDensity = 1000.0;
const double kWaterDragCoefficient = 1.0; // a blunt cylinder side-on to the flow
const double kHysteresisSpeed = 0.05;     // m/s: carcass flexing slower than this loses proportionally less
const double kShearDamping = 0.5;         // damping ratio of the sheared soil under a standing tyre
const double kSpoilBatch = 2e-4;          // m2: cut soil is thrown once this much has gathered
const double kThrowAngleSine = 0.94;      // sin(2 * 35 degrees): soil leaves the tread at about 35 degrees
const int kMaxSamples = 400;

struct Sample {
	double nx, ny;   // from the ground point to the wheel centre, unit
	double d;        // m from the wheel centre
	double sigma;    // Pa, normal pressure
	double tau_lim;  // Pa, most shear this spot can give
	double shear_k;  // m
	double ds;       // m of ground this sample stands for
	uint8_t material;
};

// How far down its strength curve the top of a column already is. Loose soil lying thinly in a rut is
// held by the packed rut under and around it, so it starts where the rut left off: a wheel stands on sand
// that has run back into its rut rather than squashing it to nothing. A fill deeper than the tyre is wide
// has forgotten what is under it and starts afresh.
double packed_depth(const Column &c, double tyre_width) {
	double z = c.layers[0].sink;
	if (c.count > 1) z += c.layers[1].sink * std::max(0.0, 1.0 - double(c.layers[0].thickness) / tyre_width);
	return z;
}
} // namespace

double TyreSpec::radial_stiffness() const {
	// On a hard flat, a deflection d flattens a length 2*sqrt(2 R d). Summing the radial springs over it gives
	//   F = k_r * width * (4/3) * sqrt(2 R) * d^1.5 = A * d^1.5
	// whose slope at the rated load F0 is K = 1.5 * A^(2/3) * F0^(1/3). Solve for A, then k_r.
	const double a = std::pow(vertical_stiffness / (1.5 * std::cbrt(rated_load)), 1.5);
	return a / (width * (4.0 / 3.0) * std::sqrt(2.0 * radius));
}

TyreForces tyre_step(Ground &ground, const TyreSpec &spec, TyreState &state, const WheelMotion &wheel, double dt) {
	TyreForces out;
	const double R = spec.radius, R2 = R * R;
	const double width = spec.total_width();
	const double kr = spec.radial_stiffness();
	const double dx = kColumnWidth;
	const int64_t i0 = int64_t(std::floor((wheel.x - R) / dx));
	const int64_t i1 = int64_t(std::ceil((wheel.x + R) / dx));
	std::vector<Removed> removed;
	double spilled = 0.0, spilled_at = 0.0;

	// 1. Where the tyre presses harder than the soil can carry, the soil gives way until the two balance.
	//    Soil pushed straight down packs (or squeezes out to the sides of the rut); soil pushed along the
	//    road is shoved onto the next column, which is how a sunk wheel builds a bank in front of itself.
	//    Each layer answers with its own strength: a skin of mud is squeezed off firm ground and the firm
	//    ground then carries the tyre. Soil standing as high as the axle gives way like any other, so a bank
	//    of mud is ploughed aside while a bank of hard clay stops the wheel.
	const auto give_way = [&](int64_t i) {
		Column *c = ground.at(i);
		if (!c) return;
		const double ex = wheel.x - double(i) * dx;
		if (ex * ex >= R2) return;
		const double underside = wheel.y - std::sqrt(R2 - ex * ex); // the tyre's own surface over this column
		const int64_t away = i + (ex < 0.0 ? 1 : -1);
		for (int layer = 0; layer < kMaxLayers && c->count > 0; layer++) {
			const SoilMaterial &m = ground.material(c->layers[0].material);
			if (m.rigid) return;
			const double clear = c->top - underside; // how far the column would have to drop to clear the tyre
			const double ey = wheel.y - c->top;
			const double d = std::hypot(ex, ey);
			if (clear <= 0.0 || d >= R) return;
			const double z0 = packed_depth(*c, spec.width);
			const double firm = ground.patch(c->layers[0].material, double(i) * dx).firm * Ground::rolling_bears(wheel.vx, m); // a soft patch bears less; rolled over fast, more
			if (kr * (R - d) <= firm * m.bearing(z0, spec.width)) return;
			double lo = 0.0, hi = clear;
			for (int it = 0; it < 20; it++) {
				const double mid = 0.5 * (lo + hi);
				if (kr * (R - std::hypot(ex, ey + mid)) > firm * m.bearing(z0 + mid, spec.width)) lo = mid; else hi = mid;
			}
			const double wanted = 0.5 * (lo + hi);
			const bool whole_layer = c->count > 1 && wanted >= double(c->layers[0].thickness);
			const double dh = whole_layer ? double(c->layers[0].thickness) : wanted;
			// The tyre pushes the soil along the line from its centre: the part of that along the road is
			// shoved, the part straight down is pressed. Soil above the axle can only be shoved.
			const double along = ey > 0.0 && d > 1e-6 ? dh * (ex * ex) / (d * d) : dh;
			if (along > 1e-6) {
				// One tyre's width of soil is pushed: the heap ahead of it runs off round the tyre's sides.
				double off = 0.0;
				ground.shove(i, along, away, spec.width, &off);
				spilled += off;
				spilled_at += off * double(away) * dx;
			}
			ground.press(i, dh - along);
			if (!whole_layer) return;
		}
	};
	// From under the axle outwards, so that soil shoved along is met again by the tyre in the same step.
	const int64_t middle = int64_t(std::llround(wheel.x / dx));
	for (int64_t i = middle; i <= i1; i++) give_way(i);
	for (int64_t i = middle - 1; i >= i0; i--) give_way(i);
	if (spilled > 0.0) {
		out.spilled = spilled * dx;
		out.spilled_x = spilled_at / spilled;
		out.spilled_speed = wheel.vx;
	}

	// 2. Walk the ground under the tyre and collect the pressure on every bit of tread that touches it.
	Sample samples[kMaxSamples];
	int count = 0;
	double load_ds = 0.0, slip_sum = 0.0, length = 0.0, tau_lim_ds = 0.0, rim_ds = 0.0;
	double load_by_material[256] = {};
	Patch kept_patch;
	int64_t kept_for = i0 - 2; // the column kept_patch is of: none yet
	for (int64_t i = i0 - 1; i <= i1; i++) {
		const Column *a = ground.at(i), *b = ground.at(i + 1);
		if (!a || !b || a->count == 0 || b->count == 0) continue;
		const double ax = double(i) * dx, ay = a->top, rise = b->top - a->top;
		if (std::min(ay, b->top) > wheel.y + R || std::max(ay, b->top) < wheel.y - R) continue;
		const double seg = std::sqrt(dx * dx + rise * rise);
		const int parts = std::min(40, std::max(2, int(std::ceil(seg / (0.5 * dx)))));
		const double gnx = -rise / seg, gny = dx / seg; // the ground's own normal here
		// How the soil of each of the two columns lies just here, on a soft patch or a hard one: worked out
		// only once the tyre is found to touch this stretch, and the far column's kept for the next stretch.
		Patch patch_a, patch_b;
		bool patches_known = false;
		for (int s = 0; s < parts && count < kMaxSamples; s++) {
			const double u = (s + 0.5) / parts;
			const double ex = wheel.x - (ax + dx * u), ey = wheel.y - (ay + rise * u);
			const double d2 = ex * ex + ey * ey;
			if (d2 >= R2 || d2 < 1e-12) continue;
			const double d = std::sqrt(d2);
			const double nx = ex / d, ny = ey / d;
			const double delta = R - d;
			// velocity of the bit of tread at this spot
			const double vpx = wheel.vx + wheel.omega * ey, vpy = wheel.vy - wheel.omega * ex;
			const double closing = -(vpx * gnx + vpy * gny);
			double sigma = kr * delta * (1.0 + spec.loss_factor * std::tanh(closing / kHysteresisSpeed));
			const double past_sidewall = delta - 0.85 * spec.sidewall;
			if (past_sidewall > 0.0) sigma += spec.rim_stiffening * kr * past_sidewall;
			if (sigma <= 0.0) continue;
			if (past_sidewall > 0.0) rim_ds += spec.rim_stiffening * kr * past_sidewall * (seg / parts);
			if (!patches_known) {
				patch_a = kept_for == i ? kept_patch : ground.patch(a->layers[0].material, ax);
				kept_patch = patch_b = ground.patch(b->layers[0].material, ax + dx);
				kept_for = i + 1;
				patches_known = true;
			}
			const Column *under = u < 0.5 ? a : b;
			const Patch &here = u < 0.5 ? patch_a : patch_b;
			const Layer &top = under->layers[0];
			const SoilMaterial &m = ground.material(top.material);
			// Grip gives way at the weaker of two places: rubber sliding on the surface, or the soil shearing
			// within itself. Lugs that have bitten in can no longer slide on top, so there only the soil counts.
			// Studs and chains bite into ice and packed snow: there the tread grips at least spec.grip_floor
			// (Jim, 2026-12-11: "we need chains and studs"). Where rubber grips better anyway they add nothing.
			const double rubber = std::max(m.rubber_mu_at(here), spec.grip_floor) * sigma;
			double tau_lim = rubber;
			if (!m.rigid) {
				const double soil = m.cohesion_at(here) + sigma * m.tan_phi_at(here);
				const double bite = std::min(1.0, double(top.sink) / spec.lug_depth);
				tau_lim = std::min(rubber, soil) * (1.0 - bite) + soil * bite;
			}
			const double ds = seg / parts;
			samples[count++] = { nx, ny, d, sigma, tau_lim, m.shear_k, ds, top.material };
			const double tx = ny, ty = -nx;
			load_ds += sigma * ds;
			slip_sum += sigma * ds * (vpx * tx + vpy * ty);
			tau_lim_ds += tau_lim * ds;
			length += ds;
			load_by_material[top.material] += sigma * ds;
		}
	}

	if (count == 0) {
		state.shear *= std::exp(-dt / 0.05); // in the air the sheared soil is left behind
		return out;
	}

	int dominant = 0;
	for (int k = 1; k < 256; k++)
		if (load_by_material[k] > load_by_material[dominant]) dominant = k;
	const SoilMaterial &dom = ground.material(uint8_t(dominant));
	const double slip = slip_sum / load_ds;
	const double load = load_ds * width;

	// 3. Shear. The soil under the tyre is sheared by the slip and left behind as the tyre rolls on; a tyre
	//    standing still keeps its shear, which is what holds a parked rig on a slope.
	const double rolling = std::fabs(wheel.omega) * R;
	const double shear_rate = slip - state.shear * rolling / (0.5 * std::max(length, 0.05));
	state.shear += shear_rate * dt;
	const double shear_max = 8.0 * dom.shear_k;
	state.shear = std::max(-shear_max, std::min(shear_max, state.shear));
	// The sheared soil is a spring under the load it carries; damp it as one.
	const double stiffness = (tau_lim_ds / length) / dom.shear_k;        // Pa/m
	const double carried = load / (kGravity * width * length);           // kg/m2
	const double damping = 2.0 * kShearDamping * std::sqrt(stiffness * carried); // Pa s/m
	const double shear_abs = std::fabs(state.shear), shear_sign = state.shear < 0.0 ? -1.0 : 1.0;

	double shear_force = 0.0; // N per metre of tread width
	for (int k = 0; k < count; k++) {
		const Sample &s = samples[k];
		double tau = s.tau_lim * (1.0 - std::exp(-shear_abs / s.shear_k)) * shear_sign + damping * shear_rate;
		tau = std::max(-s.tau_lim, std::min(s.tau_lim, tau));
		shear_force += std::fabs(tau) * s.ds;
		const double area = width * s.ds;
		const double tx = s.ny, ty = -s.nx;
		out.fx += (s.sigma * s.nx - tau * tx) * area;
		out.fy += (s.sigma * s.ny - tau * ty) * area;
		out.torque -= tau * area * s.d;
	}
	out.load = load;
	out.rim_load = rim_ds * spec.width;
	// How deep the tyre sits in the ground: its lowest point against a line laid across the ground a
	// wheel's width ahead and behind, so a slope reads as nothing and a hole reads as its depth.
	double behind = 0.0, ahead = 0.0;
	if (!dom.rigid && ground.height(wheel.x - 1.5 * R, behind) && ground.height(wheel.x + 1.5 * R, ahead))
		out.sinkage = std::max(0.0, 0.5 * (behind + ahead) - (wheel.y - R));
	out.contact_length = length;
	out.slip_speed = slip;
	out.material = dominant;
	const Patch under_wheel = ground.patch(uint8_t(dominant), wheel.x);
	out.patch_firm = under_wheel.firm;
	out.patch_grip = under_wheel.grip;

	// 4. Digging. Tread that is shearing loose soil carries some away in its grooves and throws it out behind.
	//    Two things limit how much: the grooves can only hold so much each time round, and the soil leaves at
	//    the tread's speed, so the tread's push on the ground must be enough to fling it (force = mass per
	//    second x speed). The second is why a tyre screaming at 200 km/h does not dig ten times faster than
	//    one spinning at 20.
	if (dom.tread_fill > 0.0 && std::fabs(slip) > 1e-3) {
		const double working = 1.0 - std::exp(-shear_abs / dom.shear_k);
		const double grooves = spec.lug_depth * spec.lug_void * dom.tread_fill * std::fabs(slip) * working;
		const double flung = shear_force / (dom.density * std::fabs(slip));
		state.spoil += std::min(grooves, flung) * dt;
		state.spoil_material = uint8_t(dominant);
	}
	if (state.spoil >= kSpoilBatch) {
		const int64_t c0 = int64_t(std::floor((wheel.x - 0.5 * length) / dx)), c1 = int64_t(std::ceil((wheel.x + 0.5 * length) / dx));
		const double each = state.spoil / (double(c1 - c0 + 1) * dx);
		removed.clear();
		for (int64_t i = c0; i <= c1; i++) ground.lower(i, each, &removed);
		const double dir = slip > 0.0 ? 1.0 : -1.0;
		const double range = std::max(0.3, std::min(6.0, slip * slip * kThrowAngleSine / kGravity));
		const double start = wheel.x + dir * (0.5 * length + 0.1);
		const int landing = std::max(1, int(range / dx));
		const double weight_sum = 0.5 * landing * (landing + 1);
		const int64_t first = Ground::column_at(start);
		double area = 0.0;
		for (const Removed &r : removed) {
			area += r.height * dx;
			for (int k = 0; k < landing; k++)
				ground.deposit(first + int64_t(dir) * k, r.material, r.height * double(landing - k) / weight_sum);
		}
		out.thrown = area;
		out.thrown_x = start;
		out.thrown_speed = slip;
		state.spoil = 0.0;
	}
	return out;
}

void wheel_water_forces(const Ground &ground, const TyreSpec &spec, const WheelMotion &wheel, double &fx, double &fy, double &submerged) {
	fx = fy = submerged = 0.0;
	const double R = spec.radius;
	const double depth = std::min(2.0 * R, ground.water_level(wheel.x) - (wheel.y - R));
	if (depth <= 0.0) return;
	// The slice of the wheel disc that is under water, less the open middle of the rim.
	const double slice = R * R * std::acos((R - depth) / R) - (R - depth) * std::sqrt(std::max(0.0, 2.0 * R * depth - depth * depth));
	const double volume = slice * spec.total_width() * (1.0 - (spec.rim_radius * spec.rim_radius) / (R * R));
	fy = kWaterDensity * kGravity * volume;
	const double speed = std::hypot(wheel.vx, wheel.vy);
	const double drag = 0.5 * kWaterDensity * kWaterDragCoefficient * depth * spec.total_width() * speed;
	fx -= drag * wheel.vx;
	fy -= drag * wheel.vy;
	submerged = depth / (2.0 * R);
}

} // namespace rr
