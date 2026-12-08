#include "sim.h"

#include "../soil/plough.h"

#include <algorithm>
#include <cmath>

namespace rr {

namespace {
const int kColliderReach = 1;         // chunks either side of the rig that the frame can hit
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
	b2World_SetPreSolveCallback(world_, &Sim::meets_ground, this);
}

Sim::~Sim() {
	b2DestroyWorld(world_);
}

void Sim::place_rig(const RigSpec &spec, double x) {
	// as low as it goes with every tyre and every tube still on top of the ground
	double y = -1e9, h = 0.0;
	for (const StationSpec &s : spec.stations) {
		if (ground.height(x + s.hub.x, h)) y = std::max(y, h + s.tyre.radius - s.hub.y);
	}
	for (const TubeSpec &t : spec.tubes) {
		for (const Vec2 &end : { t.a, t.b }) {
			if (ground.height(x + end.x, h)) y = std::max(y, h + t.radius - end.y);
		}
	}
	if (y < -1e8) y = 0.0;
	rig.build(world_, spec, x, y + 0.02);
	spills_.clear();
	sync_ground_collision();
}

void Sim::carry_rig(double dx, double dy, bool stop) {
	rig.carry(dx, dy, stop);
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
	plough_soil();
	const double h = kStep / kSubsteps;
	for (int s = 0; s < kSubsteps; s++) {
		rig.apply_forces(ground, h);
		for (const Push &p : pushes_) b2Body_ApplyForce(p.body, { float(p.fx), float(p.fy) }, b2Body_GetWorldPoint(p.body, p.at), true);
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
		for (size_t i = 0; i < rig.stations().size(); i++) {
			const TyreForces &tyre = rig.stations()[i].tyre;
			if (tyre.spilled > 0.0) note_spill(i + 1, tyre.spilled, tyre.spilled_x, tyre.spilled_speed);
		}
		b2World_Step(world_, float(h), 1);
		note_hits(h);
	}
	ground.slump(kStep);
	steps_++;
}

// Where the frame or an arm is about to run into soil too soft to stop it, the soil gives way and pushes
// back with what strength it has. Anything firmer is left to the collision outline. A bar that is ploughing
// is not also stopped by the outline of the soil it is ploughing: see meets_ground.
void Sim::plough_soil() {
	pushes_.clear();
	ploughing_.clear();
	if (!rig.exists()) return;
	for (const Rig::Bar &b : rig.bars()) {
		const b2Vec2 la = { float(b.a.x), float(b.a.y) }, lb = { float(b.b.x), float(b.b.y) };
		const b2Pos a = b2Body_GetWorldPoint(b.body, la), e = b2Body_GetWorldPoint(b.body, lb);
		const b2Vec2 va = b2Body_GetWorldPointVelocity(b.body, a), vb = b2Body_GetWorldPointVelocity(b.body, e);
		const Bar bar = { double(a.x), double(a.y), double(e.x), double(e.y), b.radius, va.x, va.y, vb.x, vb.y };
		const Ploughed done = plough(ground, bar, rig.spec().frame_width, rig.mass(), kStep);
		if (done.ploughs) ploughing_.push_back(b.shape);
		if (done.spilled > 0.0) note_spill(0, done.spilled, done.spilled_x, done.spilled_speed);
		if (done.work <= 0.0) continue;
		b2Pos at;
		at.x = done.x;
		at.y = done.y;
		pushes_.push_back({ b.body, b2Body_GetLocalPoint(b.body, at), done.fx, done.fy });
	}
	sync_ground_collision(); // the outline the frame meets this step is the ground as it now stands
}

// Box2D asks this of every touch between the rig and the ground's outline. A bar that is ploughing soil
// this step passes through that soil's outline (the soil's push on it is already applied); rock always stops it.
bool Sim::meets_ground(b2ShapeId a, b2ShapeId b, b2Pos point, b2Vec2, void *context) {
	const Sim &sim = *static_cast<const Sim *>(context);
	for (const b2ShapeId &bar : sim.ploughing_) {
		if (!B2_ID_EQUALS(bar, a) && !B2_ID_EQUALS(bar, b)) continue;
		const int64_t at = Ground::column_at(double(point.x) + 0.5 * kColumnWidth);
		return sim.ground.material(sim.ground.top_material(at)).rigid;
	}
	return true;
}

// What the ground did to the frame in the step just taken. A blow's work is its impulse times the speed
// the tube was closing on the ground at, taken as the mean of that speed before the step and after it.
void Sim::note_hits(double dt) {
	if (!rig.exists()) return;
	const b2BodyId frame = rig.chassis();
	b2ContactData touching[48];
	const int count = b2Body_GetContactData(frame, touching, 48);
	for (int c = 0; c < count; c++) {
		const b2ContactData &touch = touching[c];
		const bool frame_is_a = B2_ID_EQUALS(b2Shape_GetBody(touch.shapeIdA), frame);
		const int tube = rig.tube_of(frame_is_a ? touch.shapeIdA : touch.shapeIdB);
		if (tube < 0) continue;
		const b2Vec2 normal = touch.manifold.normal; // from shape A toward shape B
		const b2Vec2 push = frame_is_a ? b2Vec2{ -normal.x, -normal.y } : normal;
		const b2Pos centre_a = b2Body_GetWorldCenter(b2Shape_GetBody(touch.shapeIdA));
		for (int k = 0; k < touch.manifold.pointCount; k++) {
			const b2ManifoldPoint &point = touch.manifold.points[k];
			const double force = double(point.totalNormalImpulse) / dt;
			if (force < hit_floor) continue;
			const b2Pos where = b2OffsetPos(centre_a, point.anchorA);
			const b2Vec2 v = b2Body_GetWorldPointVelocity(frame, where);
			const double closing_after = std::max(0.0, -double(v.x * push.x + v.y * push.y));
			const double closing_before = std::max(0.0, -double(point.normalVelocity));
			const b2Vec2 at = b2Body_GetLocalPoint(frame, where), way = b2Body_GetLocalVector(frame, push);
			Hit hit;
			hit.tube = tube;
			hit.at = { double(at.x), double(at.y) };
			hit.push = { double(way.x), double(way.y) };
			hit.force = force;
			hit.work = double(point.totalNormalImpulse) * 0.5 * (closing_before + closing_after);
			hit.slide = std::fabs(double(v.x * push.y - v.y * push.x)) * dt;
			bool merged = false;
			for (Hit &known : hits_) { // the same spot, a moment later
				if (known.tube != tube || std::hypot(known.at.x - hit.at.x, known.at.y - hit.at.y) > 0.05) continue;
				if (hit.force > known.force) {
					known.force = hit.force;
					known.at = hit.at;
					known.push = hit.push;
				}
				known.work += hit.work;
				known.slide += hit.slide;
				merged = true;
				break;
			}
			if (!merged) hits_.push_back(hit);
		}
	}
}

void Sim::note_spill(size_t pusher, double area, double x, double speed) {
	const double kClod = 2e-3; // m2 side-on: soil runs off a heap a little every step, and is shown a clod at a time
	if (spills_.size() <= pusher) spills_.resize(pusher + 1);
	Spill &s = spills_[pusher];
	s.area += area;
	s.x += area * x;
	s.speed += area * speed;
	if (s.area < kClod) return;
	Throw t;
	t.x = s.x / s.area;
	ground.height(t.x, t.y);
	t.speed = s.speed / s.area;
	t.area = s.area;
	t.material = ground.top_material(Ground::column_at(t.x));
	throws_.push_back(t);
	s = Spill();
}

std::vector<Hit> Sim::take_hits() {
	std::vector<Hit> out;
	out.swap(hits_);
	return out;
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
			if (found->second.version == version) continue;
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
		colliders_[c] = col;
	}
}

} // namespace rr
