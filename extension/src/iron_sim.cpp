#include <cstring>
#include "iron_sim.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;
namespace iron {

static constexpr float PG = 0.5f;          // part grid size (m)
static constexpr float SUSP_HZ = 1.9f, SUSP_ZETA = .45f, SUSP_TRAVEL = .3f;
static constexpr double FIXED_DT = 1.0 / 120.0; // 120 Hz physics, 4 Box2D substeps each
static constexpr float WING_SCALE = 1.5f; // wings: lift scaled up so light rigs can fly in a side view
static constexpr float WINCH_FORCE = 60000, WINCH_REEL = 3.2f, THRUST_N = 16000, ROTOR_N = 11000, HOVER_H = 1.8f;
static const b2Vec2 ROTV[4] = {{1, 0}, {0, -1}, {-1, 0}, {0, 1}};
static inline float clampf_(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }

IronSim::IronSim() {}
IronSim::~IronSim() { if (b2World_IsValid(world_)) { terrain_.clear(); b2DestroyWorld(world_); } }

void IronSim::init_world(int seed) {
	if (b2World_IsValid(world_)) { terrain_.clear(); b2DestroyWorld(world_); has_vehicle_ = false; has_player_ = false; has_drone_ = false; raiders_.clear(); }
	statics_.clear(); loose_.clear(); latches_.clear(); wheels_.clear(); pistons_.clear(); winches_.clear(); parts_.clear(); impacts_ = Array(); jacked_ = false; accum_ = 0;
	b2WorldDef wd = b2DefaultWorldDef(); wd.gravity = {0, -9.8f}; wd.hitEventThreshold = 3.0f;
	world_ = b2CreateWorld(&wd);
	terrain_.init(world_, seed);
}

// ---------------- terrain bindings ----------------
float IronSim::surface_height(float x) const { return terrain_.surface_h(x); }
int IronSim::zone_at(float x) const { return terrain_.zone_of(x); }
bool IronSim::is_solid(Vector2 at) { return terrain_.solid_at(at.x, at.y); }
void IronSim::reveal(Vector2 at, float r) { terrain_.reveal(at.x, at.y, r); }
void IronSim::place_dirt(Vector2 at, float r) { terrain_.place(at.x, at.y, r, DIRT); }
PackedInt32Array IronSim::take_dirty_chunks() { PackedInt32Array out; for (int c : terrain_.take_dirty_visuals()) out.push_back(c); return out; }

Dictionary IronSim::chunk_mesh(int cx) {
	std::vector<float> tri, lines; std::vector<uint32_t> col; std::vector<uint8_t> img;
	terrain_.build_mesh(cx, tri, col, lines, img);
	PackedVector2Array v; v.resize(tri.size() / 2);
	for (size_t i = 0; i < tri.size() / 2; i++) v.set(i, Vector2(tri[i * 2], tri[i * 2 + 1]));
	PackedColorArray c; c.resize(col.size());
	for (size_t i = 0; i < col.size(); i++) { uint32_t q = col[i]; c.set(i, Color(((q >> 24) & 255) / 255.f, ((q >> 16) & 255) / 255.f, ((q >> 8) & 255) / 255.f, 1)); }
	PackedVector2Array l; l.resize(lines.size() / 2);
	for (size_t i = 0; i < lines.size() / 2; i++) l.set(i, Vector2(lines[i * 2], lines[i * 2 + 1]));
	PackedByteArray im; im.resize(img.size()); memcpy(im.ptrw(), img.data(), img.size());
	Dictionary d; d["verts"] = v; d["colors"] = c; d["lines"] = l; d["image"] = im; d["image_w"] = CW; d["image_h"] = ROWS - 1;
	d["image_x"] = Terrain::cx_of(cx * CW); d["image_top"] = Terrain::cy_of(0); return d;
}

Dictionary IronSim::dig(Vector2 at, float r, float amount, float tier) {
	std::vector<int> got = terrain_.dig(at.x, at.y, r, amount, tier);
	Dictionary d;
	for (int m = 1; m < (int)got.size(); m++) if (got[m] > 0) { const MatInfo &mi = mat_info(m); if (mi.item.empty()) continue; String k = mi.item.c_str(); d[k] = (int)d.get(k, 0) + got[m]; }
	return d;
}

bool IronSim::ray_down(b2Vec2 from, float len, uint64_t mask, float &frac) {
	b2QueryFilter f = b2DefaultQueryFilter(); f.categoryBits = 0xFFFF; f.maskBits = mask;
	b2RayResult r = b2World_CastRayClosest(world_, from, {0, -len}, f);
	frac = r.fraction; return r.hit;
}

// ---------------- vehicle ----------------
void IronSim::destroy_vehicle() {
	if (!has_vehicle_) return;
	for (auto &w : wheels_) if (b2Body_IsValid(w.body)) b2DestroyBody(w.body);
	for (auto &p : pistons_) if (b2Body_IsValid(p.body)) b2DestroyBody(p.body);
	for (size_t i = 1; i < bodies_.size(); i++) if (b2Body_IsValid(bodies_[i])) b2DestroyBody(bodies_[i]);
	if (b2Body_IsValid(chassis_)) b2DestroyBody(chassis_);
	wheels_.clear(); pistons_.clear(); bodies_.clear(); joints_.clear(); latches_.clear(); has_vehicle_ = false;
}

void IronSim::build_vehicle(Array parts, Vector2 pos, float angle) {
	b2Vec2 vel = {0, 0}; float av = 0;
	if (has_vehicle_) { vel = b2Body_GetLinearVelocity(chassis_); av = b2Body_GetAngularVelocity(chassis_); }
	// keep piston extension and winch hooks across rebuilds (matched by grid cell)
	std::vector<std::pair<std::pair<int, int>, bool>> piston_out;
	for (auto &p : pistons_) piston_out.push_back({{parts_[p.part].x, parts_[p.part].y}, p.out});
	std::vector<std::pair<std::pair<int, int>, bool>> joint_on;
	for (auto &j : joints_) joint_on.push_back({{parts_[j.part].x, parts_[j.part].y}, j.on});
	std::vector<std::pair<std::pair<int, int>, WinchRec>> old_winch;
	for (auto &w : winches_) old_winch.push_back({{parts_[w.part].x, parts_[w.part].y}, w});
	destroy_vehicle();
	parts_.clear(); winches_.clear(); torque_ = 0;
	for (int i = 0; i < parts.size(); i++) {
		Dictionary p = parts[i];
		PartRec r{(int)p.get("x", 0), (int)p.get("y", 0), (int)p.get("rot", 0), (float)p.get("mass", 50.0), (float)p.get("hp", 10.0),
			(float)p.get("wheel_r", 0.0), (float)p.get("grip", 1.6), (float)p.get("torque", 0.0), (float)p.get("thrust", 0.0), (float)p.get("lift", 0.0),
			(bool)p.get("hover", false), (bool)p.get("piston", false), (bool)p.get("winch", false), String(p.get("t", "frame")), String(p.get("shape", "box"))};
		r.lx = (float)p.get("cx", r.x * PG); r.ly = (float)p.get("cy", r.y * PG);
		r.hw = (float)p.get("hw", .25); r.hh = (float)p.get("hh", .25); r.uw = (float)p.get("uw", r.hw); r.uh = (float)p.get("uh", r.hh);
		r.sensor = (bool)p.get("sensor", false); r.pull = (float)p.get("pull", 60000.0); r.reel = (float)p.get("reel", 3.2);
		r.stroke = (float)p.get("stroke", 1.6); r.pforce = (float)p.get("pforce", 70000.0); r.fric = (float)p.get("fric", .6);
		r.wing_area = (float)p.get("wing_area", 0.0); r.wing_cl = (float)p.get("wing_cl", 0.0); r.flap = (bool)p.get("flap", false); r.gyro_torque = (float)p.get("gyro_torque", 0.0); r.belt = (float)p.get("belt", 0.0);
		r.body = (int)p.get("body", 0); r.channel = (int)p.get("channel", 0); r.jchild = (int)p.get("jchild", -1); r.jtype = String(p.get("jtype", ""));
		r.jlo = (float)p.get("jlo", -2.0); r.jhi = (float)p.get("jhi", 2.0); r.jspeed = (float)p.get("jspeed", 1.0); r.jtorque = (float)p.get("jtorque", 2000.0);
		r.jlen = (float)p.get("jlen", 5.0); r.jk = (float)p.get("jk", 10000.0); Vector2 ja = p.get("janchor", Vector2(r.lx, r.ly)); r.janchor = {ja.x, ja.y};
		parts_.push_back(r); torque_ += r.torque;
	}
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {pos.x, pos.y}; bd.rotation = b2MakeRot(angle);
	bd.angularDamping = 1.6f; bd.linearDamping = .03f; bd.linearVelocity = vel; bd.angularVelocity = av;
	chassis_ = b2CreateBody(world_, &bd);
	int nbodies = 1; for (auto &r : parts_) nbodies = std::max(nbodies, r.body + 1);
	bodies_.assign(1, chassis_);
	for (int k = 1; k < nbodies; k++) { b2BodyDef cb = bd; cb.angularDamping = .3f; bodies_.push_back(b2CreateBody(world_, &cb)); }
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = .6f; sd.filter.groupIndex = -1; sd.filter.categoryBits = CAT_VEHICLE; sd.enableHitEvents = true;
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.wheel_r > 0) continue;
		b2Polygon poly; float area = 4 * p.hw * p.hh; b2Vec2 c = {p.lx, p.ly};
		if (p.shape == "wedge") {
			b2Vec2 base[3] = {{-p.uw, -p.uh}, {p.uw, -p.uh}, {-p.uw, p.uh}}; b2Rot q = b2MakeRot(-p.rot * (float)M_PI / 2);
			b2Vec2 pts[3]; for (int k = 0; k < 3; k++) pts[k] = b2Add(c, b2RotateVector(q, base[k]));
			b2Hull h = b2ComputeHull(pts, 3); poly = b2MakePolygon(&h, 0); area = 2 * p.hw * p.hh;
		} else if (p.shape == "half") { poly = b2MakeOffsetBox(p.hw, p.hh / 2, {c.x, c.y - p.hh / 2}, b2Rot_identity); area = 2 * p.hw * p.hh; }
		else poly = b2MakeOffsetBox(p.hw, p.hh, c, b2Rot_identity);
		sd.density = p.mass / area; sd.userData = (void *)(intptr_t)(i + 1); sd.material.friction = p.belt != 0 ? 1.2f : p.fric;
		sd.material.tangentSpeed = p.belt; // conveyor belts carry whatever rests on them
		sd.isSensor = p.sensor || p.type == "ladder"; // ladders and backdrop panels carry mass but nothing collides with them
		parts_[i].shape_id = b2CreatePolygonShape(body_of((int)i), &sd, &poly); parts_[i].area = area;
		if (p.winch) {
			WinchRec w; w.part = (int)i;
			for (auto &o : old_winch) if (o.first.first == p.x && o.first.second == p.y) { w = o.second; w.part = (int)i; }
			winches_.push_back(w);
		}
	}
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.wheel_r <= 0) continue;
		b2Vec2 local = {p.lx, p.ly}; b2Vec2 wp = b2Body_GetWorldPoint(chassis_, local);
		b2BodyId host = body_of((int)i);
		b2BodyDef wd = b2DefaultBodyDef(); wd.type = b2_dynamicBody; wd.position = wp; wd.rotation = b2MakeRot(angle); wd.linearVelocity = vel; wd.angularDamping = .05f;
		b2BodyId wb = b2CreateBody(world_, &wd);
		b2ShapeDef ws = b2DefaultShapeDef(); ws.density = p.mass / ((float)M_PI * p.wheel_r * p.wheel_r); ws.material.friction = p.grip; ws.material.restitution = .05f;
		ws.filter.groupIndex = -1; ws.filter.categoryBits = CAT_VEHICLE; ws.enableHitEvents = true; ws.userData = (void *)(intptr_t)(i + 1);
		b2Circle circ{{0, 0}, p.wheel_r}; b2CreateCircleShape(wb, &ws, &circ);
		b2WheelJointDef jd = b2DefaultWheelJointDef();
		jd.base.bodyIdA = host; jd.base.bodyIdB = wb;
		jd.base.localFrameA.p = local; jd.base.localFrameA.q = b2MakeRot((float)M_PI / 2); // slide axis = chassis up
		jd.base.localFrameB.p = {0, 0}; jd.base.localFrameB.q = b2MakeRot((float)M_PI / 2);
		jd.enableSpring = true; jd.hertz = 3; jd.dampingRatio = .6f; jd.enableMotor = true; jd.maxMotorTorque = 20; jd.motorSpeed = 0;
		jd.enableLimit = true; jd.lowerTranslation = -.45f; jd.upperTranslation = .4f;
		wheels_.push_back({wb, b2CreateWheelJoint(world_, &jd), (int)i, p.wheel_r});
	}
	int channel = 0;
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (!p.piston) continue;
		b2Vec2 dir = ROTV[p.rot & 3], local = {p.lx + dir.x * .3f, p.ly + dir.y * .3f};
		b2BodyDef rd = b2DefaultBodyDef(); rd.type = b2_dynamicBody; rd.position = b2Body_GetWorldPoint(chassis_, local); rd.rotation = b2MakeRot(angle); rd.linearVelocity = vel;
		b2BodyId rb = b2CreateBody(world_, &rd);
		b2ShapeDef rs = b2DefaultShapeDef(); rs.density = 400; rs.material.friction = 1.2f; rs.filter.groupIndex = -1; rs.filter.categoryBits = CAT_VEHICLE; rs.userData = (void *)(intptr_t)(i + 1);
		b2Polygon pad = dir.x != 0 ? b2MakeBox(.12f, .3f) : b2MakeBox(.3f, .12f); b2CreatePolygonShape(rb, &rs, &pad);
		b2PrismaticJointDef pj = b2DefaultPrismaticJointDef();
		pj.base.bodyIdA = body_of((int)i); pj.base.bodyIdB = rb;
		b2Rot axis = b2MakeRot(std::atan2(dir.y, dir.x));
		pj.base.localFrameA.p = local; pj.base.localFrameA.q = axis; pj.base.localFrameB.p = {0, 0}; pj.base.localFrameB.q = axis;
		pj.enableLimit = true; pj.lowerTranslation = 0; pj.upperTranslation = p.stroke; pj.enableMotor = true; pj.maxMotorForce = p.pforce; pj.motorSpeed = -2.2f;
		++channel; PistonRec rec{rb, b2CreatePrismaticJoint(world_, &pj), (int)i, p.channel > 0 ? p.channel : channel};
		for (auto &o : piston_out) if (o.first.first == p.x && o.first.second == p.y) rec.out = o.second;
		pistons_.push_back(rec);
	}
	// joints between bodies: hinge (servo within limits), rotator (motor), rope/chain (slack up to its length), spring
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.jchild <= 0 || p.jchild >= (int)bodies_.size()) continue;
		b2BodyId A = body_of((int)i), B = bodies_[p.jchild];
		JointRec jr{}; jr.part = (int)i; jr.channel = p.channel; jr.lo = p.jlo; jr.hi = p.jhi; jr.speed = p.jspeed; jr.torque = p.jtorque;
		for (auto &o : joint_on) if (o.first.first == p.x && o.first.second == p.y) jr.on = o.second;
		if (p.jtype == "hinge" || p.jtype == "rotator") {
			b2RevoluteJointDef rj = b2DefaultRevoluteJointDef();
			rj.base.bodyIdA = A; rj.base.bodyIdB = B; rj.base.localFrameA.p = {p.lx, p.ly}; rj.base.localFrameB.p = {p.lx, p.ly};
			rj.enableMotor = true; rj.maxMotorTorque = p.jtorque; rj.motorSpeed = 0;
			if (p.jtype == "hinge") { rj.enableLimit = true; rj.lowerAngle = p.jlo; rj.upperAngle = p.jhi; jr.kind = J_HINGE; } else jr.kind = J_ROTATOR;
			jr.id = b2CreateRevoluteJoint(world_, &rj);
		} else {
			b2DistanceJointDef dj = b2DefaultDistanceJointDef();
			dj.base.bodyIdA = A; dj.base.bodyIdB = B; dj.base.localFrameA.p = {p.lx, p.ly}; dj.base.localFrameB.p = p.janchor;
			float rest = std::max(.05f, b2Distance(b2Vec2{p.lx, p.ly}, p.janchor));
			if (p.jtype == "spring") {
				float m = std::max(1.f, b2Body_GetMass(B));
				dj.length = rest; dj.enableSpring = true; dj.hertz = std::sqrt(p.jk / m) / 6.2832f; dj.dampingRatio = .5f; jr.kind = J_SPRING;
			} else {
				dj.length = rest; dj.enableLimit = true; dj.minLength = 0; dj.maxLength = p.jlen; dj.enableSpring = true; dj.hertz = 0; jr.kind = J_ROPE;
			}
			dj.base.collideConnected = false;
			jr.id = b2CreateDistanceJoint(world_, &dj);
		}
		joints_.push_back(jr);
	}
	has_vehicle_ = true;
	apply_cargo_mass();
	if (jacked_) b2Body_SetType(chassis_, b2_staticBody);
	tune_springs();
}

// cargo weight sits in the cargo bays (or the cockpit when there are none)
void IronSim::apply_cargo_mass() {
	if (!has_vehicle_) return;
	std::vector<int> holders;
	for (size_t i = 0; i < parts_.size(); i++) if (parts_[i].type == "cargo" && b2Shape_IsValid(parts_[i].shape_id)) holders.push_back((int)i);
	if (holders.empty()) for (size_t i = 0; i < parts_.size(); i++) if (parts_[i].type == "cockpit" && b2Shape_IsValid(parts_[i].shape_id)) holders.push_back((int)i);
	for (size_t i = 0; i < parts_.size(); i++) {
		PartRec &p = parts_[i]; if (!b2Shape_IsValid(p.shape_id)) continue;
		bool holds = std::find(holders.begin(), holders.end(), (int)i) != holders.end();
		float m = p.mass + (holds ? cargo_mass_ / holders.size() : 0.f);
		b2Shape_SetDensity(p.shape_id, m / p.area, false);
	}
	for (auto b : bodies_) if (b2Body_IsValid(b)) b2Body_ApplyMassFromShapes(b);
}

void IronSim::set_cargo_mass(float kg) {
	if (std::fabs(kg - cargo_mass_) < 1) return;
	cargo_mass_ = std::max(0.f, kg);
	if (!has_vehicle_ || jacked_) return;
	apply_cargo_mass(); tune_springs();
}

float IronSim::ground_below(float x, float from_y, float max_depth) {
	for (float y = from_y; y > from_y - max_depth; y -= .05f) if (terrain_.solid_at(x, y)) return y;
	return from_y - max_depth;
}

// ---------------- raider buggies ----------------
// chassis + two sprung, motor-driven wheels, as in the prototype; they self-right when tipped past ~40 degrees
int IronSim::spawn_raider(Vector2 at) {
	RaiderRec r; r.id = next_raider_++;
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {at.x, at.y}; bd.angularDamping = 1.2f;
	r.chassis = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.density = 260; sd.material.friction = .5f; sd.filter.groupIndex = -2; sd.filter.categoryBits = CAT_ENEMY;
	sd.userData = (void *)(intptr_t)(-r.id);
	b2Vec2 pts[5] = {{-1, -.25f}, {1, -.25f}, {1.25f, .05f}, {.3f, .42f}, {-.95f, .35f}};
	b2Hull h = b2ComputeHull(pts, 5); b2Polygon poly = b2MakePolygon(&h, 0); b2CreatePolygonShape(r.chassis, &sd, &poly);
	for (int k = 0; k < 2; k++) {
		float ox = k ? .78f : -.78f;
		b2BodyDef wd = b2DefaultBodyDef(); wd.type = b2_dynamicBody; wd.position = {at.x + ox, at.y - .5f}; wd.angularDamping = .05f;
		r.wheel[k] = b2CreateBody(world_, &wd);
		b2ShapeDef ws = b2DefaultShapeDef(); ws.density = 200; ws.material.friction = 1.6f; ws.filter.groupIndex = -2; ws.filter.categoryBits = CAT_ENEMY; ws.userData = sd.userData;
		b2Circle c{{0, 0}, .38f}; b2CreateCircleShape(r.wheel[k], &ws, &c);
		b2WheelJointDef jd = b2DefaultWheelJointDef(); jd.base.bodyIdA = r.chassis; jd.base.bodyIdB = r.wheel[k];
		jd.base.localFrameA.p = {ox, -.5f}; jd.base.localFrameA.q = b2MakeRot((float)M_PI / 2); jd.base.localFrameB.q = b2MakeRot((float)M_PI / 2);
		jd.enableSpring = true; jd.hertz = 4.5f; jd.dampingRatio = .6f; jd.enableMotor = true; jd.maxMotorTorque = 1100;
		jd.enableLimit = true; jd.lowerTranslation = -.3f; jd.upperTranslation = .25f;
		r.joint[k] = b2CreateWheelJoint(world_, &jd);
	}
	raiders_.push_back(r); return r.id;
}
void IronSim::set_raider_drive(int id, float drive) { for (auto &r : raiders_) if (r.id == id) r.drive = drive; }
void IronSim::remove_raider(int id) {
	for (size_t i = 0; i < raiders_.size(); i++) if (raiders_[i].id == id) {
		for (int k = 0; k < 2; k++) b2DestroyBody(raiders_[i].wheel[k]);
		b2DestroyBody(raiders_[i].chassis); raiders_.erase(raiders_.begin() + i); return;
	}
}
void IronSim::raider_substep(RaiderRec &r) {
	for (int k = 0; k < 2; k++) {
		if (r.drive != 0) { b2WheelJoint_SetMotorSpeed(r.joint[k], -r.drive * 12 / .38f); b2WheelJoint_SetMaxMotorTorque(r.joint[k], 1100); }
		else { b2WheelJoint_SetMotorSpeed(r.joint[k], 0); b2WheelJoint_SetMaxMotorTorque(r.joint[k], 1400); }
	}
	float a = b2Rot_GetAngle(b2Body_GetRotation(r.chassis));
	if (std::fabs(a) > .7f) b2Body_ApplyTorque(r.chassis, -a * b2Body_GetRotationalInertia(r.chassis) * 9, true);
}
Array IronSim::raider_states() {
	Array out;
	for (auto &r : raiders_) {
		Dictionary d; b2Vec2 p = b2Body_GetPosition(r.chassis), v = b2Body_GetLinearVelocity(r.chassis);
		d["id"] = r.id; d["pos"] = Vector2(p.x, p.y); d["vel"] = Vector2(v.x, v.y); d["angle"] = b2Rot_GetAngle(b2Body_GetRotation(r.chassis));
		Array w; for (int k = 0; k < 2; k++) { b2Vec2 q = b2Body_GetPosition(r.wheel[k]); Dictionary wd; wd["pos"] = Vector2(q.x, q.y); wd["angle"] = b2Rot_GetAngle(b2Body_GetRotation(r.wheel[k])); w.push_back(wd); }
		d["wheels"] = w; out.push_back(d);
	}
	return out;
}
void IronSim::explode(Vector2 at, float radius, float impulse) {
	b2ExplosionDef ed = b2DefaultExplosionDef(); ed.position = {at.x, at.y}; ed.radius = radius; ed.falloff = radius * 1.4f; ed.impulsePerLength = impulse;
	ed.maskBits = CAT_VEHICLE | CAT_PLAYER | CAT_ENEMY;
	b2World_Explode(world_, &ed);
}

// ---------------- content: resources from the catalog ----------------
int register_mat(const MatInfo &mi);
void IronSim::set_ore_table(Array ores) {
	std::vector<OreDef> defs;
	for (int i = 0; i < ores.size(); i++) {
		Dictionary o = ores[i]; PackedInt32Array c = o.get("colors", PackedInt32Array());
		MatInfo mi; mi.name = String(o.get("name", "")).utf8().get_data(); mi.item = String(o["item"]).utf8().get_data(); mi.hard = (float)o.get("hardness", 2.0);
		for (int k = 0; k < 3; k++) mi.col[k] = c.size() > k ? (uint32_t)c[k] : 0x808080;
		OreDef d; d.mat = register_mat(mi); d.dmin = (float)o.get("dmin", 0.0); d.dmax = (float)o.get("dmax", 99.0); d.biomes = (uint32_t)(int)o.get("biomes", 0x7ff);
		d.thresh = (float)o.get("thresh", .85); d.scale = (float)o.get("scale", .22); d.seed = 100 + i; defs.push_back(d);
	}
	terrain_.set_ores(defs);
}
String IronSim::biome_at(float x) const {
	static const char *N[] = {"grassland", "forest", "jungle", "desert", "salt_flats", "tundra", "mountains", "volcanic", "ocean_shelf", "deep_crust", "wreck_fields"};
	return N[terrain_.biome_of(x)];
}

// ---------------- camp structures ----------------
int IronSim::add_static_box(Vector2 c, Vector2 half, bool solid, float belt) {
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_staticBody; bd.position = {c.x, c.y};
	b2BodyId b = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = belt != 0 ? 1.2f : .7f; sd.material.tangentSpeed = belt; sd.filter.categoryBits = CAT_TERRAIN; sd.isSensor = !solid;
	b2Polygon box = b2MakeBox(half.x, half.y); b2CreatePolygonShape(b, &sd, &box);
	int id = next_static_++; statics_[id] = b; return id;
}
void IronSim::remove_static(int id) {
	auto it = statics_.find(id); if (it == statics_.end()) return;
	if (b2Body_IsValid(it->second)) b2DestroyBody(it->second); statics_.erase(it);
}

// ---------------- loose loads ----------------
int IronSim::add_loose_box(Vector2 c, Vector2 half, float mass, float angle) {
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {c.x, c.y}; bd.rotation = b2MakeRot(angle); bd.angularDamping = .4f;
	b2BodyId b = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = .8f; sd.filter.categoryBits = CAT_LOOSE;
	// loads lie in the scenery: the rig drives past them (they would wall off the road), but hooks, claws and the
	// winch still take hold of them, and they rest on the ground, on each other and on camp structures
	sd.filter.maskBits = CAT_TERRAIN | CAT_LOOSE | CAT_ENEMY;
	sd.density = std::max(1.f, mass) / (4 * half.x * half.y);
	b2Polygon box = b2MakeBox(half.x, half.y); b2CreatePolygonShape(b, &sd, &box);
	int id = next_loose_++; loose_[id] = b; return id;
}
void IronSim::remove_loose(int id) {
	auto it = loose_.find(id); if (it == loose_.end()) return;
	for (auto lt = latches_.begin(); lt != latches_.end();) { if (b2Joint_IsValid(lt->second) && (b2Joint_GetBodyB(lt->second).index1 == it->second.index1)) lt = latches_.erase(lt); else ++lt; }
	for (auto &w : winches_) if (w.loose == id) { w.attached = false; w.loose = 0; }
	if (b2Body_IsValid(it->second)) b2DestroyBody(it->second); loose_.erase(it);
}
Array IronSim::loose_states() {
	Array out;
	for (auto &kv : loose_) {
		if (!b2Body_IsValid(kv.second)) continue;
		b2Vec2 p = b2Body_GetPosition(kv.second), v = b2Body_GetLinearVelocity(kv.second);
		Dictionary d; d["id"] = kv.first; d["pos"] = Vector2(p.x, p.y); d["angle"] = b2Rot_GetAngle(b2Body_GetRotation(kv.second)); d["vel"] = Vector2(v.x, v.y);
		bool held = false; for (auto &lt : latches_) if (b2Joint_IsValid(lt.second) && b2Joint_GetBodyB(lt.second).index1 == kv.second.index1) held = true;
		d["held"] = held; out.push_back(d);
	}
	return out;
}
// weld the load to the grabbing part's body where it is now
bool IronSim::latch(int part, int loose_id) {
	auto it = loose_.find(loose_id); if (it == loose_.end() || !has_vehicle_ || part < 0 || part >= (int)parts_.size()) return false;
	unlatch(part);
	b2BodyId A = body_of(part), B = it->second;
	b2WeldJointDef wj = b2DefaultWeldJointDef(); wj.base.bodyIdA = A; wj.base.bodyIdB = B;
	b2Transform ta = b2Body_GetTransform(A), tb = b2Body_GetTransform(B);
	wj.base.localFrameA = b2InvMulTransforms(ta, tb); wj.base.localFrameB = b2Transform_identity;
	wj.base.collideConnected = false;
	latches_[part] = b2CreateWeldJoint(world_, &wj);
	return true;
}
void IronSim::unlatch(int part) {
	auto it = latches_.find(part); if (it == latches_.end()) return;
	if (b2Joint_IsValid(it->second)) b2DestroyJoint(it->second, true); latches_.erase(it);
}
void IronSim::winch_attach_loose(int part, int loose_id, Vector2 at) {
	auto it = loose_.find(loose_id); if (it == loose_.end()) return;
	for (auto &w : winches_) if (w.part == part) {
		w.attached = true; w.loose = loose_id; w.lanchor = b2Body_GetLocalPoint(it->second, {at.x, at.y}); w.anchor = {at.x, at.y};
		w.len = b2Distance(b2Body_GetWorldPoint(body_of(part), {parts_[part].lx, parts_[part].ly}), w.anchor);
	}
}

int IronSim::prewarm(float from, float x0, float x1) {
	const float cw = CW * CELL;
	int c0 = (int)std::floor(x0 / cw), c1 = (int)std::floor(x1 / cw), cf = (int)std::floor(from / cw);
	for (int d = 0; d <= std::max(c1 - cf, cf - c0); d++)
		for (int s = 1; s >= -1; s -= 2) {
			int cx = cf + s * d; if (cx < c0 || cx > c1 || terrain_.has_chunk(cx)) continue;
			terrain_.ensure_chunk(cx); return cx;
		}
	return -99999;
}

// ---------------- save games ----------------
Dictionary IronSim::export_terrain() {
	Dictionary d; std::vector<uint8_t> buf;
	for (int cx : terrain_.touched_chunks()) {
		terrain_.chunk_bytes(cx, buf); PackedByteArray a; a.resize(buf.size());
		memcpy(a.ptrw(), buf.data(), buf.size()); d[cx] = a;
	}
	return d;
}
void IronSim::import_terrain(Dictionary chunks) {
	Array keys = chunks.keys();
	for (int i = 0; i < keys.size(); i++) { PackedByteArray a = chunks[keys[i]]; terrain_.load_chunk_bytes((int)keys[i], a.ptr(), a.size()); }
}

// ---------------- mining drone ----------------
void IronSim::spawn_drone(Vector2 at) {
	remove_drone();
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {at.x, at.y}; bd.gravityScale = 0; bd.linearDamping = .5f; bd.motionLocks.angularZ = true; bd.isBullet = true;
	drone_ = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.density = 80; sd.material.friction = .3f; sd.material.restitution = .2f;
	sd.filter.categoryBits = CAT_DRONE; sd.filter.maskBits = CAT_TERRAIN; // solid against ground, passes through the rig it docks with
	b2Circle c{{0, 0}, .28f}; b2CreateCircleShape(drone_, &sd, &c);
	has_drone_ = true; drone_want_ = {0, 0};
}
void IronSim::remove_drone() { if (has_drone_ && b2Body_IsValid(drone_)) b2DestroyBody(drone_); has_drone_ = false; }
void IronSim::set_drone_velocity(Vector2 want) { drone_want_ = {want.x, want.y}; }
Dictionary IronSim::drone_state() {
	Dictionary d; if (!has_drone_) return d;
	b2Vec2 p = b2Body_GetPosition(drone_), v = b2Body_GetLinearVelocity(drone_);
	d["pos"] = Vector2(p.x, p.y); d["vel"] = Vector2(v.x, v.y); return d;
}

// Box2D wheel springs are tuned against the wheel's own mass; rescale so each spring carries its share of the chassis
void IronSim::tune_springs() {
	if (!has_vehicle_ || wheels_.empty()) return;
	float cm = b2Body_GetMass(chassis_); if (cm <= 0) return;
	float share = cm / wheels_.size();
	for (auto &w : wheels_) {
		float mw = b2Body_GetMass(w.body), me = mw * cm / (mw + cm), r = share / me;
		b2WheelJoint_SetSpringHertz(w.joint, SUSP_HZ * std::sqrt(r));
		b2WheelJoint_SetSpringDampingRatio(w.joint, std::min(3.f, SUSP_ZETA * std::sqrt(r)));
	}
}

void IronSim::set_controls(float throttle, bool brake, float tilt) { throttle_ = throttle; brake_ = brake; tilt_ = tilt; }
void IronSim::set_actuators(bool thrust, bool rotor) { thrust_on_ = thrust; rotor_on_ = rotor; }
void IronSim::set_piston(int channel, bool out) { for (auto &p : pistons_) if (p.channel == channel) p.out = out; for (auto &j : joints_) if (j.channel == channel) j.on = out; }
void IronSim::winch_attach(int part, Vector2 anchor) {
	for (auto &w : winches_) if (w.part == part) {
		w.attached = true; w.anchor = {anchor.x, anchor.y};
		b2Vec2 o = b2Body_GetWorldPoint(chassis_, {parts_[part].lx, parts_[part].ly});
		w.len = b2Distance(o, w.anchor);
	}
}
void IronSim::winch_release(int part) { for (auto &w : winches_) if (w.part == part) { w.attached = false; w.pull = 0; w.loose = 0; } }

void IronSim::set_jacked(bool on) {
	if (!has_vehicle_ || on == jacked_) { jacked_ = on; return; }
	jacked_ = on;
	if (on) { b2Body_SetLinearVelocity(chassis_, {0, 0}); b2Body_SetAngularVelocity(chassis_, 0); b2Body_SetType(chassis_, b2_staticBody); }
	else {
		// lift until no wheel or part overlaps terrain, then drop back to dynamic
		for (int n = 0; n < 60; n++) {
			bool hit = false;
			for (auto &w : wheels_) { b2Vec2 c = b2Body_GetPosition(w.body); for (int k = 0; k < 12 && !hit; k++) { float a = k / 12.f * 6.2832f; if (terrain_.solid_at(c.x + std::cos(a) * w.r * .92f, c.y + std::sin(a) * w.r * .92f)) hit = true; } }
			for (auto &p : parts_) { if (hit || p.wheel_r > 0) continue; b2Vec2 q = b2Body_GetWorldPoint(chassis_, {p.lx, p.ly}); if (terrain_.solid_at(q.x, q.y)) hit = true; }
			if (!hit) break;
			auto lift = [](b2BodyId b) { b2Vec2 p = b2Body_GetPosition(b); b2Body_SetTransform(b, {p.x, p.y + .1f}, b2Body_GetRotation(b)); };
			for (auto b : bodies_) lift(b); for (auto &w : wheels_) lift(w.body); for (auto &p : pistons_) lift(p.body);
		}
		b2Body_SetType(chassis_, b2_dynamicBody); b2Body_SetAwake(chassis_, true); apply_cargo_mass(); tune_springs();
	}
}

void IronSim::recover_upright() {
	if (!has_vehicle_) return;
	b2Vec2 p = b2Body_GetPosition(chassis_);
	float low = 0; for (auto &r : parts_) low = std::min(low, r.ly - (r.wheel_r > 0 ? r.wheel_r : r.hh));
	float y = std::max(p.y, terrain_.surface_h(p.x)) - low + .4f;
	Array a; for (auto &r : parts_) { Dictionary d; d["t"] = r.type; d["x"] = r.x; d["y"] = r.y; d["rot"] = r.rot; d["mass"] = r.mass; d["hp"] = r.hp; d["wheel_r"] = r.wheel_r; d["grip"] = r.grip; d["torque"] = r.torque; d["thrust"] = r.thrust; d["lift"] = r.lift; d["hover"] = r.hover; d["piston"] = r.piston; d["winch"] = r.winch; d["shape"] = r.shape;
		d["cx"] = r.lx; d["cy"] = r.ly; d["hw"] = r.hw; d["hh"] = r.hh; d["uw"] = r.uw; d["uh"] = r.uh; d["sensor"] = r.sensor; d["pull"] = r.pull; d["reel"] = r.reel; d["stroke"] = r.stroke; d["pforce"] = r.pforce; d["fric"] = r.fric; d["wing_area"] = r.wing_area; d["wing_cl"] = r.wing_cl; d["flap"] = r.flap; d["gyro_torque"] = r.gyro_torque; d["belt"] = r.belt;
		d["body"] = r.body; d["channel"] = r.channel; d["jchild"] = r.jchild; d["jtype"] = r.jtype; d["jlo"] = r.jlo; d["jhi"] = r.jhi; d["jspeed"] = r.jspeed;
		d["jtorque"] = r.jtorque; d["jlen"] = r.jlen; d["jk"] = r.jk; d["janchor"] = Vector2(r.janchor.x, r.janchor.y); a.push_back(d); }
	b2Body_SetLinearVelocity(chassis_, {0, 0}); b2Body_SetAngularVelocity(chassis_, 0);
	for (auto &w : winches_) w.attached = false;
	build_vehicle(a, Vector2(p.x, y), 0);
	bool was = jacked_; jacked_ = true; set_jacked(false); (void)was;
}

void IronSim::vehicle_substep(float dt) {
	b2Vec2 v = b2Body_GetLinearVelocity(chassis_);
	float ang = b2Rot_GetAngle(b2Body_GetRotation(chassis_)), I = b2Body_GetRotationalInertia(chassis_), mass = b2Body_GetMass(chassis_);
	int n = std::max<int>(1, wheels_.size());
	float gear = 1 + 1.6f * clampf_(1 - std::fabs(v.x) / 7.f, 0, 1);
	float pitch = b2Body_GetAngularVelocity(chassis_) * throttle_, tilt_up = ang * throttle_;
	// wheelie control: cut drive torque as the nose comes up, and cut it entirely before the rig can go over
	float wheelie = tilt_up > .55f ? 0.f : (pitch > .35f && tilt_up > .2f) ? .25f : (tilt_up > .35f ? .5f : 1.f);
	bool air = true;
	b2Vec2 up = b2Body_GetWorldVector(chassis_, {0, 1});
	for (auto &w : wheels_) {
		if (brake_) { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * 1.5f + 300); }
		else if (throttle_ != 0 && torque_ > 0) { b2WheelJoint_SetMotorSpeed(w.joint, -throttle_ * 14 / w.r); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * gear * wheelie); }
		else { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * .3f + 40); }
		b2ContactData cd[4]; if (b2Body_GetContactData(w.body, cd, 4) > 0) air = false;
		// suspension over-travel: wheel shoved up past its travel quickly
		w.cool -= dt;
		const PartRec &p = parts_[w.part];
		b2Vec2 mount = b2Body_GetWorldPoint(chassis_, {p.lx, p.ly}), wp = b2Body_GetPosition(w.body);
		b2Vec2 rel = b2Sub(b2Body_GetLinearVelocity(w.body), b2Body_GetWorldPointVelocity(chassis_, mount));
		float t = b2Dot(b2Sub(wp, mount), up), sp = b2Dot(rel, up);
		if (t > SUSP_TRAVEL && sp > 2.6f && w.cool <= 0) {
			w.cool = .6f; Dictionary d; d["part"] = w.part; d["speed"] = sp; d["kind"] = "suspension"; d["over"] = t - SUSP_TRAVEL; d["point"] = Vector2(wp.x, wp.y + w.r * .8f);
			impacts_.push_back(d);
		}
	}
	if (tilt_ != 0) b2Body_ApplyTorque(chassis_, tilt_ * I * 5, true);
	bool winged = false; for (auto &q : parts_) if (q.wing_area > 0) winged = true;
	if (air && !rotor_on_ && !winged) b2Body_ApplyTorque(chassis_, -ang * I * 2.5f - b2Body_GetAngularVelocity(chassis_) * I * .8f, true);
	// actuators
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; b2BodyId pb = body_of((int)i);
		b2Vec2 at = b2Body_GetWorldPoint(pb, {p.lx, p.ly});
		if (thrust_on_ && p.thrust > 0) { b2Vec2 d = b2Body_GetWorldVector(pb, ROTV[p.rot & 3]); b2Body_ApplyForce(pb, b2MulSV(p.thrust, d), at, true); }
		if (rotor_on_ && p.lift > 0) b2Body_ApplyForce(pb, b2MulSV(p.lift, up), b2Body_GetWorldPoint(pb, {p.lx, p.ly + .3f}), true);
		if (p.hover) {
			b2Vec2 o = b2Body_GetWorldPoint(pb, {p.lx, p.ly - .25f}); float fr;
			if (ray_down(o, HOVER_H * 1.6f, CAT_TERRAIN, fr)) {
				float dist = fr * HOVER_H * 1.6f, share = (mass) / 4.f;
				float k = share * 9.8f / HOVER_H * 2.2f, c = share * 2 * std::sqrt(9.8f / HOVER_H) * 1.1f;
				float F = clampf_(k * (HOVER_H - dist) - c * b2Body_GetWorldPointVelocity(pb, o).y, 0, share * 9.8f * 3);
				b2Body_ApplyForce(pb, {0, F}, o, true);
			}
		}
	}
	// wings: lift across the airflow and drag along it, from the part's own velocity; flaps add lift with W/S
	lift_n_ = 0; airspeed_ = b2Length(b2Body_GetLinearVelocity(chassis_));
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.wing_area <= 0) continue;
		b2BodyId pb = body_of((int)i); b2Vec2 at = b2Body_GetWorldPoint(pb, {p.lx, p.ly});
		b2Vec2 v = b2Body_GetWorldPointVelocity(pb, at); float sp = b2Length(v); if (sp < 1.f) continue;
		b2Vec2 flow = b2MulSV(1.f / sp, v), chord = b2Body_GetWorldVector(pb, {1, 0}), wup = b2Body_GetWorldVector(pb, {0, 1});
		if (b2Dot(chord, flow) < 0) chord = b2Neg(chord);
		float aoa = std::atan2(-b2Dot(flow, wup), b2Dot(flow, chord)); // nose-up angle of the wing to the airflow
		float cl = clampf_(p.wing_cl * (.25f + 4.f * aoa) + (p.flap ? flap_ * p.wing_cl * .6f : 0.f), -1.6f, 1.6f);
		float q = .5f * 1.225f * sp * sp * WING_SCALE;
		b2Vec2 ln = b2Vec2{-flow.y, flow.x}; if (b2Dot(ln, wup) < 0) ln = b2Neg(ln);
		float L = q * p.wing_area * cl, D = q * p.wing_area * (.04f + .08f * cl * cl);
		b2Body_ApplyForce(pb, b2Add(b2MulSV(L, ln), b2MulSV(-D, flow)), at, true); lift_n_ += L;
	}
	// gyro stabilisers hold the chassis at a target pitch
	if (gyro_on_) {
		float gt = 0; for (auto &p : parts_) gt += p.gyro_torque;
		if (gt > 0) b2Body_ApplyTorque(chassis_, clampf_(((gyro_pitch_ - ang) * 8 - b2Body_GetAngularVelocity(chassis_) * 3) * I, -gt, gt), true);
	}
	if (rotor_on_) { float want = -tilt_ * .35f; b2Body_ApplyTorque(chassis_, ((want - ang) * 7 - b2Body_GetAngularVelocity(chassis_) * 2.5f) * I, true); }
	for (auto &p : pistons_) b2PrismaticJoint_SetMotorSpeed(p.joint, p.out ? 2.2f : -2.2f);
	for (auto &j : joints_) {
		if (j.kind == J_HINGE) {
			float target = j.on ? j.hi * .75f : 0.f, a = b2RevoluteJoint_GetAngle(j.id);
			b2RevoluteJoint_SetMotorSpeed(j.id, clampf_((target - a) * 4.f, -j.speed, j.speed));
		} else if (j.kind == J_ROTATOR) b2RevoluteJoint_SetMotorSpeed(j.id, j.on ? j.speed : 0.f);
	}
	// winches: reel in and pull with a capped force toward the anchor
	for (auto &w : winches_) {
		if (!w.attached) continue;
		b2BodyId lb = b2_nullBodyId;
		if (w.loose) { auto it = loose_.find(w.loose); if (it == loose_.end() || !b2Body_IsValid(it->second)) { w.attached = false; w.loose = 0; continue; } lb = it->second; w.anchor = b2Body_GetWorldPoint(lb, w.lanchor); }
		else if (!terrain_.solid_at(w.anchor.x, w.anchor.y) && !terrain_.solid_at(w.anchor.x, w.anchor.y - .2f)) { w.attached = false; Dictionary d; d["kind"] = "winch_lost"; d["part"] = w.part; impacts_.push_back(d); continue; }
		const PartRec &p = parts_[w.part]; b2BodyId pb = body_of(w.part);
		b2Vec2 o = b2Body_GetWorldPoint(pb, {p.lx, p.ly}), d = b2Sub(w.anchor, o);
		float dist = std::max(1e-3f, b2Length(d)); b2Vec2 u = b2MulSV(1 / dist, d);
		if (dist < w.len + 1.2f) w.len = std::max(.3f, std::min(w.len, dist + .3f) - dt * p.reel);
		w.pull = 0;
		if (dist > w.len) {
			float away = -b2Dot(b2Body_GetWorldPointVelocity(pb, o), u);
			float F = clampf_((dist - w.len) * 90000 + away * 9000, 0, p.pull);
			b2Body_ApplyForce(pb, b2MulSV(F, u), o, true); w.pull = F / p.pull;
			if (B2_IS_NON_NULL(lb)) b2Body_ApplyForce(lb, b2MulSV(-F, u), w.anchor, true);
		}
	}
}

void IronSim::player_substep(float dt) {
	b2Vec2 p = b2Body_GetPosition(player_), v = b2Body_GetLinearVelocity(player_);
	p_grounded_ = false; float fr;
	for (float ox : {-.2f, 0.f, .2f}) if (ray_down({p.x + ox, p.y - .7f}, .25f, CAT_TERRAIN | CAT_VEHICLE, fr)) p_grounded_ = true;
	p_jump_cool_ -= dt;
	float vx = v.x + (p_move_ * 5.2f - v.x) * (p_grounded_ ? .35f : .1f), vy = v.y;
	if (p_climb_on_) { vy = p_climb_ * 3.2f; }
	else if (p_jump_ && p_grounded_ && p_jump_cool_ <= 0) { vy = 6.8f; p_jump_cool_ = .3f; }
	else if (p_jet_ && !p_grounded_ && p_jet_fuel_ > 0) { vy = std::min(vy + 22 * dt, 4.5f); p_jet_fuel_ -= dt; }
	if (p_grounded_) p_jet_fuel_ = std::min(1.4f, p_jet_fuel_ + dt * .9f);
	b2Body_SetLinearVelocity(player_, {vx, vy});
}

void IronSim::step(double dt) {
	if (!b2World_IsValid(world_)) return;
	std::vector<float> focus;
	focus.push_back(has_vehicle_ ? b2Body_GetPosition(chassis_).x : 0.f);
	if (has_player_) focus.push_back(b2Body_GetPosition(player_).x);
	if (has_drone_) focus.push_back(b2Body_GetPosition(drone_).x);
	for (auto &r : raiders_) focus.push_back(b2Body_GetPosition(r.chassis).x);
	for (auto &kv : loose_) if (b2Body_IsValid(kv.second)) focus.push_back(b2Body_GetPosition(kv.second).x);
	terrain_.update_physics(focus, 3);
	accum_ += std::min(dt, 0.1);
	while (accum_ >= FIXED_DT) {
		accum_ -= FIXED_DT;
		if (has_vehicle_ && !jacked_) vehicle_substep((float)FIXED_DT);
		if (has_player_) player_substep((float)FIXED_DT);
		for (auto &r : raiders_) raider_substep(r);
		if (has_drone_) { b2Vec2 v = b2Body_GetLinearVelocity(drone_); b2Body_SetLinearVelocity(drone_, b2Add(v, b2MulSV(.12f, b2Sub(drone_want_, v)))); }
		b2World_Step(world_, (float)FIXED_DT, 4);
		// crash damage: hit events report the approach speed of any vehicle shape against anything
		b2ContactEvents ev = b2World_GetContactEvents(world_);
		for (int i = 0; i < ev.hitCount; i++) {
			const b2ContactHitEvent &h = ev.hitEvents[i];
			intptr_t ua = b2Shape_IsValid(h.shapeIdA) ? (intptr_t)b2Shape_GetUserData(h.shapeIdA) : 0;
			intptr_t ub = b2Shape_IsValid(h.shapeIdB) ? (intptr_t)b2Shape_GetUserData(h.shapeIdB) : 0;
			bool va = b2Shape_IsValid(h.shapeIdA) && (b2Shape_GetFilter(h.shapeIdA).categoryBits & CAT_VEHICLE);
			bool vb = b2Shape_IsValid(h.shapeIdB) && (b2Shape_GetFilter(h.shapeIdB).categoryBits & CAT_VEHICLE);
			if (va == vb) continue;
			intptr_t u = va ? ua : ub; if (u <= 0 || u > (intptr_t)parts_.size()) continue;
			Dictionary d; d["part"] = (int)(u - 1); d["speed"] = h.approachSpeed; d["kind"] = "impact"; d["point"] = Vector2(h.point.x, h.point.y);
			impacts_.push_back(d);
		}
	}
	if (has_vehicle_) { b2Vec2 p = b2Body_GetPosition(chassis_); terrain_.reveal(p.x, p.y, 2.4f); }
	if (has_player_) { b2Vec2 p = b2Body_GetPosition(player_); terrain_.reveal(p.x, p.y, 2.8f); }
	if (has_drone_) { b2Vec2 p = b2Body_GetPosition(drone_); terrain_.reveal(p.x, p.y, 2.2f); }
}

Dictionary IronSim::vehicle_state() {
	Dictionary d; if (!has_vehicle_) return d;
	b2Vec2 p = b2Body_GetPosition(chassis_), v = b2Body_GetLinearVelocity(chassis_), c = b2Body_GetWorldCenter(chassis_);
	d["pos"] = Vector2(p.x, p.y); d["angle"] = b2Rot_GetAngle(b2Body_GetRotation(chassis_)); d["vel"] = Vector2(v.x, v.y);
	float mass = b2Body_GetMass(chassis_); float cx = c.x * mass, cy = c.y * mass;
	if (jacked_) { mass = 0; cx = cy = 0; for (auto &r : parts_) if (r.wheel_r <= 0 && r.body == 0) { b2Vec2 q = b2Body_GetWorldPoint(chassis_, {r.lx, r.ly}); mass += r.mass; cx += q.x * r.mass; cy += q.y * r.mass; } }
	Array bl;
	for (size_t k = 0; k < bodies_.size(); k++) {
		b2Vec2 bp = b2Body_GetPosition(bodies_[k]); Dictionary bd; bd["pos"] = Vector2(bp.x, bp.y); bd["angle"] = b2Rot_GetAngle(b2Body_GetRotation(bodies_[k])); bl.push_back(bd);
		if (k > 0) { float bm = b2Body_GetMass(bodies_[k]); b2Vec2 bc = b2Body_GetWorldCenter(bodies_[k]); mass += bm; cx += bc.x * bm; cy += bc.y * bm; }
	}
	d["bodies"] = bl; d["airspeed"] = airspeed_; d["lift"] = lift_n_;
	Array jl;
	for (auto &j : joints_) { Dictionary jd; jd["part"] = j.part; jd["kind"] = j.kind; jd["on"] = j.on; jd["channel"] = j.channel;
		if (j.kind == J_HINGE || j.kind == J_ROTATOR) jd["angle"] = b2RevoluteJoint_GetAngle(j.id);
		if (j.kind == J_ROPE || j.kind == J_SPRING) { b2Vec2 a = b2Body_GetWorldPoint(body_of(j.part), {parts_[j.part].lx, parts_[j.part].ly}), b = b2Body_GetWorldPoint(bodies_[parts_[j.part].jchild], parts_[j.part].janchor); jd["a"] = Vector2(a.x, a.y); jd["b"] = Vector2(b.x, b.y); }
		jl.push_back(jd); }
	d["joints"] = jl;
	Array wl;
	for (auto &w : wheels_) {
		b2Vec2 wp = b2Body_GetPosition(w.body); float wm = b2Body_GetMass(w.body); mass += wm; cx += wp.x * wm; cy += wp.y * wm;
		b2Vec2 mount = b2Body_GetWorldPoint(body_of(w.part), {parts_[w.part].lx, parts_[w.part].ly + .35f});
		Dictionary wd; wd["pos"] = Vector2(wp.x, wp.y); wd["angle"] = b2Rot_GetAngle(b2Body_GetRotation(w.body)); wd["r"] = w.r; wd["part"] = w.part; wd["mount"] = Vector2(mount.x, mount.y);
		wl.push_back(wd);
	}
	Array pl;
	for (auto &pr : pistons_) {
		const PartRec &q = parts_[pr.part]; b2Vec2 dir = ROTV[q.rot & 3];
		b2Vec2 base = b2Body_GetWorldPoint(body_of(pr.part), {q.lx + dir.x * .1f, q.ly + dir.y * .1f}), rp = b2Body_GetPosition(pr.body);
		Dictionary pd; pd["base"] = Vector2(base.x, base.y); pd["pad"] = Vector2(rp.x, rp.y); pd["angle"] = b2Rot_GetAngle(b2Body_GetRotation(pr.body)); pd["channel"] = pr.channel; pd["out"] = pr.out; pd["part"] = pr.part; pd["vertical"] = dir.x == 0;
		pl.push_back(pd);
	}
	Array wn;
	for (auto &w : winches_) { Dictionary wd; const PartRec &q = parts_[w.part]; b2Vec2 o = b2Body_GetWorldPoint(body_of(w.part), {q.lx, q.ly});
		wd["part"] = w.part; wd["origin"] = Vector2(o.x, o.y); wd["attached"] = w.attached; wd["anchor"] = Vector2(w.anchor.x, w.anchor.y); wd["len"] = w.len; wd["pull"] = w.pull; wn.push_back(wd); }
	d["wheels"] = wl; d["pistons"] = pl; d["winches"] = wn; d["mass"] = mass; d["com"] = Vector2(cx / mass, cy / mass); d["torque"] = torque_; d["jacked"] = jacked_;
	d["airborne"] = true;
	for (auto &w : wheels_) { b2ContactData cd[2]; if (b2Body_GetContactData(w.body, cd, 2) > 0) d["airborne"] = false; }
	return d;
}

Array IronSim::take_impacts() { Array a = impacts_; impacts_ = Array(); return a; }

// ---------------- driver on foot ----------------
void IronSim::spawn_player(Vector2 at) {
	remove_player();
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {at.x, at.y}; bd.motionLocks.angularZ = true;
	if (has_vehicle_) bd.linearVelocity = b2Body_GetLinearVelocity(chassis_);
	player_ = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.density = 60; sd.material.friction = 0; sd.filter.categoryBits = CAT_PLAYER;
	b2Polygon box = b2MakeBox(.24f, .78f); b2CreatePolygonShape(player_, &sd, &box);
	has_player_ = true; p_jet_fuel_ = 1.4f;
}
void IronSim::remove_player() { if (has_player_ && b2Body_IsValid(player_)) b2DestroyBody(player_); has_player_ = false; }
void IronSim::set_player_input(float move, bool jump, bool jet) { p_move_ = move; p_jump_ = jump; p_jet_ = jet; }
Dictionary IronSim::player_state() {
	Dictionary d; if (!has_player_) return d;
	b2Vec2 p = b2Body_GetPosition(player_), v = b2Body_GetLinearVelocity(player_);
	d["pos"] = Vector2(p.x, p.y); d["vel"] = Vector2(v.x, v.y); d["grounded"] = p_grounded_; d["jet"] = p_jet_fuel_ / 1.4f; return d;
}

void IronSim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("init_world", "seed"), &IronSim::init_world);
	ClassDB::bind_method(D_METHOD("step", "dt"), &IronSim::step);
	ClassDB::bind_method(D_METHOD("surface_height", "x"), &IronSim::surface_height);
	ClassDB::bind_method(D_METHOD("zone_at", "x"), &IronSim::zone_at);
	ClassDB::bind_method(D_METHOD("take_dirty_chunks"), &IronSim::take_dirty_chunks);
	ClassDB::bind_method(D_METHOD("chunk_mesh", "cx"), &IronSim::chunk_mesh);
	ClassDB::bind_method(D_METHOD("dig", "at", "radius", "amount", "tier"), &IronSim::dig);
	ClassDB::bind_method(D_METHOD("place_dirt", "at", "radius"), &IronSim::place_dirt);
	ClassDB::bind_method(D_METHOD("reveal", "at", "radius"), &IronSim::reveal);
	ClassDB::bind_method(D_METHOD("is_solid", "at"), &IronSim::is_solid);
	ClassDB::bind_method(D_METHOD("debug_deepest_reveal", "cx"), &IronSim::debug_deepest_reveal);
	ClassDB::bind_method(D_METHOD("build_vehicle", "parts", "position", "angle"), &IronSim::build_vehicle);
	ClassDB::bind_method(D_METHOD("set_controls", "throttle", "brake", "tilt"), &IronSim::set_controls);
	ClassDB::bind_method(D_METHOD("set_actuators", "thrust", "rotor"), &IronSim::set_actuators);
	ClassDB::bind_method(D_METHOD("set_flight", "flap", "gyro_on", "gyro_pitch"), &IronSim::set_flight);
	ClassDB::bind_method(D_METHOD("set_vehicle_velocity", "v"), &IronSim::set_vehicle_velocity);
	ClassDB::bind_method(D_METHOD("set_piston", "channel", "out"), &IronSim::set_piston);
	ClassDB::bind_method(D_METHOD("winch_attach", "part", "anchor"), &IronSim::winch_attach);
	ClassDB::bind_method(D_METHOD("winch_release", "part"), &IronSim::winch_release);
	ClassDB::bind_method(D_METHOD("set_jacked", "on"), &IronSim::set_jacked);
	ClassDB::bind_method(D_METHOD("recover_upright"), &IronSim::recover_upright);
	ClassDB::bind_method(D_METHOD("vehicle_state"), &IronSim::vehicle_state);
	ClassDB::bind_method(D_METHOD("take_impacts"), &IronSim::take_impacts);
	ClassDB::bind_method(D_METHOD("spawn_player", "at"), &IronSim::spawn_player);
	ClassDB::bind_method(D_METHOD("remove_player"), &IronSim::remove_player);
	ClassDB::bind_method(D_METHOD("set_player_input", "move", "jump", "jet"), &IronSim::set_player_input);
	ClassDB::bind_method(D_METHOD("player_state"), &IronSim::player_state);
	ClassDB::bind_method(D_METHOD("set_player_climb", "on_ladder", "climb"), &IronSim::set_player_climb);
	ClassDB::bind_method(D_METHOD("spawn_drone", "at"), &IronSim::spawn_drone);
	ClassDB::bind_method(D_METHOD("remove_drone"), &IronSim::remove_drone);
	ClassDB::bind_method(D_METHOD("set_drone_velocity", "want"), &IronSim::set_drone_velocity);
	ClassDB::bind_method(D_METHOD("drone_state"), &IronSim::drone_state);
	ClassDB::bind_method(D_METHOD("set_cargo_mass", "kg"), &IronSim::set_cargo_mass);
	ClassDB::bind_method(D_METHOD("ground_below", "x", "from_y", "max_depth"), &IronSim::ground_below);
	ClassDB::bind_method(D_METHOD("spawn_raider", "at"), &IronSim::spawn_raider);
	ClassDB::bind_method(D_METHOD("set_raider_drive", "id", "drive"), &IronSim::set_raider_drive);
	ClassDB::bind_method(D_METHOD("remove_raider", "id"), &IronSim::remove_raider);
	ClassDB::bind_method(D_METHOD("raider_states"), &IronSim::raider_states);
	ClassDB::bind_method(D_METHOD("explode", "at", "radius", "impulse"), &IronSim::explode);
	ClassDB::bind_method(D_METHOD("add_gate", "x", "height"), &IronSim::add_gate);
	ClassDB::bind_method(D_METHOD("add_cavity", "center", "radii"), &IronSim::add_cavity);
	ClassDB::bind_method(D_METHOD("base_surface_height", "x"), &IronSim::base_surface_height);
	ClassDB::bind_method(D_METHOD("export_terrain"), &IronSim::export_terrain);
	ClassDB::bind_method(D_METHOD("set_ore_table", "ores"), &IronSim::set_ore_table);
	ClassDB::bind_method(D_METHOD("prewarm", "from", "x0", "x1"), &IronSim::prewarm);
	ClassDB::bind_method(D_METHOD("add_static_box", "center", "half", "solid", "belt"), &IronSim::add_static_box, DEFVAL(0.0));
	ClassDB::bind_method(D_METHOD("remove_static", "id"), &IronSim::remove_static);
	ClassDB::bind_method(D_METHOD("add_loose_box", "center", "half", "mass", "angle"), &IronSim::add_loose_box);
	ClassDB::bind_method(D_METHOD("remove_loose", "id"), &IronSim::remove_loose);
	ClassDB::bind_method(D_METHOD("loose_states"), &IronSim::loose_states);
	ClassDB::bind_method(D_METHOD("latch", "part", "loose_id"), &IronSim::latch);
	ClassDB::bind_method(D_METHOD("unlatch", "part"), &IronSim::unlatch);
	ClassDB::bind_method(D_METHOD("winch_attach_loose", "part", "loose_id", "at"), &IronSim::winch_attach_loose);
	ClassDB::bind_method(D_METHOD("biome_at", "x"), &IronSim::biome_at);
	ClassDB::bind_method(D_METHOD("is_wreck_field", "x"), &IronSim::is_wreck_field);
	ClassDB::bind_method(D_METHOD("import_terrain", "chunks"), &IronSim::import_terrain);
}

} // namespace iron
