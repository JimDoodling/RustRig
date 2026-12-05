#include "sim.h"

#include <algorithm>
#include <cmath>

namespace rr {

namespace {
const int kColliderReach = 1;         // chunks either side of the rig that the frame can hit
const int kColliderRefreshSteps = 6;  // a changed chunk's collision outline is rebuilt at most 20 times a second
const double kOutlineTolerance = 0.005; // m the collision outline may stray from the true surface

// Douglas-Peucker: keep only the points an outline needs to stay within tolerance.
void simplify(const std::vector<b2Vec2> &in, size_t a, size_t b, std::vector<char> &keep) {
	if (b <= a + 1) return;
	const double ax = in[a].x, ay = in[a].y, bx = in[b].x - ax, by = in[b].y - ay;
	const double len = std::max(1e-9, std::hypot(bx, by));
	double worst = 0.0;
	size_t at = a;
	for (size_t k = a + 1; k < b; k++) {
		const double d = std::fabs((in[k].x - ax) * by - (in[k].y - ay) * bx) / len;
		if (d > worst) {
			worst = d;
			at = k;
		}
	}
	if (worst > kOutlineTolerance) {
		keep[at] = 1;
		simplify(in, a, at, keep);
		simplify(in, at, b, keep);
	}
}
} // namespace

Sim::Sim() {
	b2WorldDef def = b2DefaultWorldDef();
	def.gravity = { 0.0f, -9.81f };
	def.enableSleep = false;
	world_ = b2CreateWorld(&def);
}

Sim::~Sim() {
	b2DestroyWorld(world_);
}

void Sim::place_rig(const RigSpec &spec, double x) {
	double y = -1e9;
	for (const StationSpec &s : spec.stations) {
		double h = 0.0;
		if (ground.height(x + s.hub.x, h)) y = std::max(y, h + s.tyre.radius - s.hub.y);
	}
	if (y < -1e8) y = 0.0;
	rig.build(world_, spec, x, y + 0.02);
	sync_ground_collision();
}

void Sim::step(double dt) {
	carry_ += dt;
	int n = int(carry_ / kStep);
	n = std::min(n, 8); // a long hitch slows the world down rather than snowballing
	if (n > 0) {
		carry_ = std::min(carry_ - n * kStep, kStep);
		step_fixed(n);
	}
}

void Sim::step_fixed(int n) {
	for (int k = 0; k < n; k++) fixed_step();
}

void Sim::fixed_step() {
	const double h = kStep / kSubsteps;
	for (int s = 0; s < kSubsteps; s++) {
		rig.apply_forces(ground, h);
		for (const Rig::Station &st : rig.stations()) {
			if (st.tyre.thrown <= 0.0) continue;
			Throw t;
			t.x = st.tyre.thrown_x;
			ground.height(t.x, t.y);
			t.speed = st.tyre.thrown_speed;
			t.area = st.tyre.thrown;
			t.material = st.tyre.material;
			throws_.push_back(t);
		}
		b2World_Step(world_, float(h), 1);
	}
	ground.slump(kStep);
	steps_++;
	sync_ground_collision();
}

std::vector<Throw> Sim::take_throws() {
	std::vector<Throw> out;
	out.swap(throws_);
	return out;
}

void Sim::sync_ground_collision() {
	if (!rig.exists()) return;
	const b2Pos at = b2Body_GetPosition(rig.chassis());
	const int centre = Ground::chunk_of(Ground::column_at(double(at.x)));

	for (auto it = colliders_.begin(); it != colliders_.end();) {
		if (std::abs(it->first - centre) > kColliderReach || !ground.has_chunk(it->first)) {
			b2DestroyBody(it->second.body);
			it = colliders_.erase(it);
		} else {
			++it;
		}
	}

	for (int c = centre - kColliderReach; c <= centre + kColliderReach; c++) {
		if (!ground.has_chunk(c)) continue;
		const uint32_t version = ground.chunk_version(c);
		auto found = colliders_.find(c);
		if (found != colliders_.end()) {
			if (found->second.version == version || steps_ - found->second.built_at < kColliderRefreshSteps) continue;
			b2DestroyBody(found->second.body);
			colliders_.erase(found);
		}

		// The chunk's surface, with two columns of its neighbours each side so outlines overlap at the joins.
		const int64_t first = int64_t(c) * kChunkColumns;
		const double x0 = double(first) * kColumnWidth;
		const double y0 = ground.at(first)->top;
		std::vector<b2Vec2> line;
		for (int64_t i = first - 2; i <= first + kChunkColumns + 2; i++) {
			const Column *col = ground.at(i);
			if (!col) continue;
			line.push_back({ float(double(i) * kColumnWidth - x0), float(col->top - y0) });
		}
		if (line.size() < 4) continue;
		std::vector<char> keep(line.size(), 0);
		keep.front() = keep.back() = keep[1] = keep[line.size() - 2] = 1;
		simplify(line, 1, line.size() - 2, keep);
		std::vector<b2Vec2> outline;
		for (size_t k = line.size(); k-- > 0;) // right to left: Box2D chains are solid on their left-hand side
			if (keep[k]) outline.push_back(line[k]);

		b2BodyDef bd = b2DefaultBodyDef();
		bd.type = b2_staticBody;
		b2Pos p;
		p.x = x0;
		p.y = y0;
		bd.position = p;
		Collider col;
		col.body = b2CreateBody(world_, &bd);
		b2ChainDef cd = b2DefaultChainDef();
		cd.points = outline.data();
		cd.count = int(outline.size());
		cd.isLoop = false;
		cd.filter.categoryBits = kGroundBit;
		cd.filter.maskBits = kFrameBit;
		b2SurfaceMaterial surface = b2DefaultSurfaceMaterial();
		surface.friction = 0.6f;
		cd.materials = &surface;
		cd.materialCount = 1;
		b2CreateChain(col.body, &cd);
		col.version = version;
		col.built_at = steps_;
		colliders_[c] = col;
	}
}

} // namespace rr
