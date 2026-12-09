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
	if (hitched()) b2DestroyJoint(hitch_, false);
	hitch_ = b2_nullJointId;
	trailer.destroy();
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
	place_trailer();
	spills_.clear();
	sync_ground_collision();
}

void Sim::carry_rig(double dx, double dy, bool stop) {
	rig.carry(dx, dy, stop);
	if (hitched()) trailer.carry(dx, dy, stop); // a trailer let off the hitch stays where it was left
	sync_ground_collision();
}

void Sim::set_trailer(const RigSpec &spec, const HitchSpec &hitch) {
	trailer_spec_ = spec;
	hitch_spec_ = hitch;
	has_trailer_spec_ = true;
	if (hitched()) b2DestroyJoint(hitch_, false);
	hitch_ = b2_nullJointId;
	trailer.destroy();
	place_trailer();
	sync_ground_collision();
}

void Sim::drop_trailer() {
	if (hitched()) b2DestroyJoint(hitch_, false);
	hitch_ = b2_nullJointId;
	trailer.destroy();
	has_trailer_spec_ = false;
	hitch_force_ = Vec2();
}

bool Sim::hitched() const {
	return B2_IS_NON_NULL(hitch_) && b2Joint_IsValid(hitch_);
}

// The trailer's coupling is put on the ball, and the trailer swung down about it until its wheels stand on
// the ground (or as far as the hitch lets it swing).
void Sim::place_trailer() {
	if (!rig.exists() || !has_trailer_spec_) return;
	const HitchSpec &h = hitch_spec_;
	const b2Pos ball = b2Body_GetWorldPoint(rig.chassis(), { float(h.at.x), float(h.at.y) });
	const Vec2 at = { double(ball.x), double(ball.y) };
	const double rig_angle = b2Rot_GetAngle(b2Body_GetRotation(rig.chassis()));
	const bool by_wheels = !trailer_spec_.stations.empty();
	// how far into the ground the lowest of the trailer stands at an angle (+: into it)
	const auto into = [&](double angle) {
		const double c = std::cos(angle), sn = std::sin(angle);
		double worst = -1e9, g = 0.0;
		const auto point = [&](Vec2 local, double r) {
			const double dx = local.x - h.coupling.x, dy = local.y - h.coupling.y;
			const double wx = at.x + c * dx - sn * dy, wy = at.y + sn * dx + c * dy;
			if (ground.height(wx, g)) worst = std::max(worst, g + r - wy);
		};
		if (by_wheels) {
			for (const StationSpec &st : trailer_spec_.stations) point(st.hub, st.tyre.radius);
		} else {
			for (const TubeSpec &t : trailer_spec_.tubes) {
				point(t.a, t.radius);
				point(t.b, t.radius);
			}
		}
		return worst;
	};
	const double clear = -0.02, reach = h.swing > 0.0 ? h.swing : 1.2;
	double lo = rig_angle - reach, hi = rig_angle + reach, angle;
	if (into(lo) >= clear) {
		angle = lo;
	} else if (into(hi) <= clear) {
		angle = hi;
	} else {
		for (int k = 0; k < 40; k++) {
			const double mid = 0.5 * (lo + hi);
			(into(mid) < clear ? lo : hi) = mid;
		}
		angle = lo;
	}
	trailer.build(world_, trailer_spec_, at.x - h.coupling.x, at.y - h.coupling.y);
	trailer.turn(angle, at);
	torn_ = false;
	jockey_height_ = -1.0;
	hitch_force_ = Vec2();
	hitch_strain_ = 0.0;
	join_hitch();
}

void Sim::join_hitch() {
	const HitchSpec &h = hitch_spec_;
	b2RevoluteJointDef j = b2DefaultRevoluteJointDef();
	j.base.bodyIdA = rig.chassis();
	j.base.bodyIdB = trailer.chassis();
	j.base.localFrameA.p = { float(h.at.x), float(h.at.y) };
	j.base.localFrameB.p = { float(h.coupling.x), float(h.coupling.y) };
	j.enableLimit = h.swing > 0.0;
	j.lowerAngle = float(-h.swing);
	j.upperAngle = float(h.swing);
	hitch_ = b2CreateRevoluteJoint(world_, &j);
}

void Sim::unhitch() {
	if (!hitched()) return;
	b2DestroyJoint(hitch_, true);
	hitch_ = b2_nullJointId;
	torn_ = false;
	hitch_force_ = Vec2();
	jockey_height_ = -1.0;
	if (!hitch_spec_.jockey) return;
	const b2Pos c = b2Body_GetWorldPoint(trailer.chassis(), { float(hitch_spec_.coupling.x), float(hitch_spec_.coupling.y) });
	double g = 0.0;
	if (ground.height(double(c.x), g)) jockey_height_ = std::max(0.1, double(c.y) - g);
}

double Sim::coupling_gap() const {
	if (!rig.exists() || !trailer.exists()) return 1e9;
	const b2Pos a = b2Body_GetWorldPoint(rig.chassis(), { float(hitch_spec_.at.x), float(hitch_spec_.at.y) });
	const b2Pos b = b2Body_GetWorldPoint(trailer.chassis(), { float(hitch_spec_.coupling.x), float(hitch_spec_.coupling.y) });
	return std::hypot(double(a.x) - double(b.x), double(a.y) - double(b.y));
}

bool Sim::rehitch(double reach) {
	if (!trailer.exists() || !rig.exists() || hitched() || coupling_gap() > reach) return false;
	hitch_strain_ = 0.0;
	join_hitch();
	torn_ = false;
	jockey_height_ = -1.0;
	return true;
}

double Sim::hitch_swing() const {
	if (!trailer.exists() || !rig.exists()) return 0.0;
	const double d = b2Rot_GetAngle(b2Body_GetRotation(trailer.chassis())) - b2Rot_GetAngle(b2Body_GetRotation(rig.chassis()));
	return std::remainder(d, 2.0 * M_PI);
}

std::vector<Break> Sim::take_hitch_breaks() {
	std::vector<Break> out;
	out.swap(hitch_breaks_);
	return out;
}

void Sim::work_trailer(double dt) {
	if (!trailer.exists()) return;
	if (hitched()) {
		trailer.controls.brake = hitch_spec_.brakes ? rig.controls.brake : 0.0;
		trailer.controls.handbrake = false;
	} else {
		trailer.controls.brake = 0.0;
		trailer.controls.handbrake = !torn_ || hitch_spec_.brakes; // torn off, only a braked trailer's breakaway brake holds it
	}
	trailer.apply_forces(ground, dt);
	if (hitched() || jockey_height_ < 0.0) return;
	// the jockey wheel: a stiff leg under the coupling that only pushes up
	const b2Vec2 local = { float(hitch_spec_.coupling.x), float(hitch_spec_.coupling.y) };
	const b2Pos c = b2Body_GetWorldPoint(trailer.chassis(), local);
	double g = 0.0;
	if (!ground.height(double(c.x), g)) return;
	const b2Vec2 v = b2Body_GetWorldPointVelocity(trailer.chassis(), c);
	const double up = 60e3 * (g + jockey_height_ - double(c.y)) - 4000.0 * double(v.y);
	if (up > 0.0) b2Body_ApplyForce(trailer.chassis(), { 0.0f, float(up) }, c, true);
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
	Vec2 pull;
	for (int s = 0; s < kSubsteps; s++) {
		rig.apply_forces(ground, h);
		work_trailer(h);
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
		if (rig.has_track() && rig.track().thrown > 0.0) {
			Throw t;
			t.x = rig.track().thrown_x;
			ground.height(t.x, t.y);
			t.speed = rig.track().thrown_speed;
			t.area = rig.track().thrown;
			t.material = rig.track().material;
			throws_.push_back(t);
		}
		for (const Rig::Station &st : trailer.stations()) {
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
		for (size_t i = 0; i < trailer.stations().size(); i++) {
			const TyreForces &tyre = trailer.stations()[i].tyre;
			if (tyre.spilled > 0.0) note_spill(rig.stations().size() + i + 1, tyre.spilled, tyre.spilled_x, tyre.spilled_speed);
		}
		b2World_Step(world_, float(h), 1);
		note_hits(h);
		if (hitched()) { // the force the hitch put on the trailer; the rig feels it the other way
			const b2Vec2 f = b2Joint_GetConstraintForce(hitch_);
			pull.x -= double(f.x) / kSubsteps;
			pull.y -= double(f.y) / kSubsteps;
		}
	}
	if (hitched()) {
		const b2Vec2 local = b2Body_GetLocalVector(rig.chassis(), { float(pull.x), float(pull.y) });
		hitch_force_ = { double(local.x), double(local.y) };
		// a hitch bears a knock of a moment (the trailer pitched hard against it over a crest) better than a pull
		// that lasts: what tears it is the pull it has felt over the last tenth of a second or so
		const double felt = std::hypot(pull.x, pull.y);
		hitch_strain_ += (felt - hitch_strain_) * std::min(1.0, kStep / kHitchFeels);
		if (hitch_spec_.strength > 0.0 && hitch_strain_ > hitch_spec_.strength) { // torn off: the trailer runs on by itself
			hitch_breaks_.push_back({ -1, BreakKind::Hitch, hitch_strain_ });
			b2DestroyJoint(hitch_, true);
			hitch_ = b2_nullJointId;
			torn_ = true;
			jockey_height_ = -1.0;
			hitch_force_ = Vec2();
		}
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
	for (const Rig *who : { &rig, &trailer }) for (const Rig::Bar &b : who->bars()) {
		const b2Vec2 la = { float(b.a.x), float(b.a.y) }, lb = { float(b.b.x), float(b.b.y) };
		const b2Pos a = b2Body_GetWorldPoint(b.body, la), e = b2Body_GetWorldPoint(b.body, lb);
		const b2Vec2 va = b2Body_GetWorldPointVelocity(b.body, a), vb = b2Body_GetWorldPointVelocity(b.body, e);
		const Bar bar = { double(a.x), double(a.y), double(e.x), double(e.y), b.radius, va.x, va.y, vb.x, vb.y };
		const Ploughed done = plough(ground, bar, who->spec().frame_width, who->mass(), kStep);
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
	// the chunks about the rig, and about its trailer wherever that has been left
	std::vector<int> wanted;
	for (const Rig *who : { &rig, &trailer }) {
		if (!who->exists()) continue;
		const int centre = Ground::chunk_of(Ground::column_at(double(b2Body_GetPosition(who->chassis()).x)));
		for (int c = centre - kColliderReach; c <= centre + kColliderReach; c++)
			if (std::find(wanted.begin(), wanted.end(), c) == wanted.end()) wanted.push_back(c);
	}
	for (auto it = colliders_.begin(); it != colliders_.end();) {
		if (std::find(wanted.begin(), wanted.end(), it->first) == wanted.end() || !ground.has_chunk(it->first)) {
			b2DestroyBody(it->second.body);
			it = colliders_.erase(it);
		} else {
			++it;
		}
	}

	for (int c : wanted) {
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
