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

IronSim::IronSim() {}
IronSim::~IronSim() { if (b2World_IsValid(world_)) { terrain_.clear(); b2DestroyWorld(world_); } }

void IronSim::init_world(int seed) {
	if (b2World_IsValid(world_)) { terrain_.clear(); b2DestroyWorld(world_); has_vehicle_ = false; }
	b2WorldDef wd = b2DefaultWorldDef(); wd.gravity = {0, -9.8f};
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
	std::vector<float> tri, lines; std::vector<uint32_t> col;
	terrain_.build_mesh(cx, tri, col, lines);
	PackedVector2Array v; v.resize(tri.size() / 2);
	for (size_t i = 0; i < tri.size() / 2; i++) v.set(i, Vector2(tri[i * 2], tri[i * 2 + 1]));
	PackedColorArray c; c.resize(col.size());
	for (size_t i = 0; i < col.size(); i++) { uint32_t q = col[i]; c.set(i, Color(((q >> 24) & 255) / 255.f, ((q >> 16) & 255) / 255.f, ((q >> 8) & 255) / 255.f, 1)); }
	PackedVector2Array l; l.resize(lines.size() / 2);
	for (size_t i = 0; i < lines.size() / 2; i++) l.set(i, Vector2(lines[i * 2], lines[i * 2 + 1]));
	Dictionary d; d["verts"] = v; d["colors"] = c; d["lines"] = l; return d;
}

Dictionary IronSim::dig(Vector2 at, float r, float amount, float tier) {
	std::vector<int> got = terrain_.dig(at.x, at.y, r, amount, tier);
	Dictionary d;
	for (int m = 1; m < 15; m++) if (got[m] > 0) { const MatInfo &mi = mat_info(m); d[String(mi.item ? mi.item : "dirt")] = (int)d.get(String(mi.item ? mi.item : "dirt"), 0) + got[m]; }
	return d;
}

// ---------------- vehicle ----------------
void IronSim::destroy_vehicle() {
	if (!has_vehicle_) return;
	for (auto &w : wheels_) if (b2Body_IsValid(w.body)) b2DestroyBody(w.body);
	if (b2Body_IsValid(chassis_)) b2DestroyBody(chassis_);
	wheels_.clear(); has_vehicle_ = false;
}

void IronSim::build_vehicle(Array parts, Vector2 pos, float angle) {
	b2Vec2 vel = {0, 0}; float av = 0;
	if (has_vehicle_) { vel = b2Body_GetLinearVelocity(chassis_); av = b2Body_GetAngularVelocity(chassis_); }
	destroy_vehicle();
	parts_.clear(); torque_ = 0;
	for (int i = 0; i < parts.size(); i++) {
		Dictionary p = parts[i];
		PartRec r{(int)p.get("x", 0), (int)p.get("y", 0), (int)p.get("rot", 0), (float)p.get("mass", 50.0), (float)p.get("hp", 10.0),
			(float)p.get("wheel_r", 0.0), (float)p.get("grip", 1.6), (float)p.get("torque", 0.0), String(p.get("t", "frame")), String(p.get("shape", "box"))};
		parts_.push_back(r); torque_ += r.torque;
	}
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {pos.x, pos.y}; bd.rotation = b2MakeRot(angle);
	bd.angularDamping = 1.6f; bd.linearDamping = .03f; bd.linearVelocity = vel; bd.angularVelocity = av;
	chassis_ = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = .6f; sd.filter.groupIndex = -1;
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.wheel_r > 0) continue;
		b2Polygon poly; float area = .25f; b2Vec2 c = {p.x * PG, p.y * PG};
		if (p.shape == "wedge") {
			b2Vec2 base[3] = {{-.25f, -.25f}, {.25f, -.25f}, {-.25f, .25f}}; b2Rot q = b2MakeRot(-p.rot * (float)M_PI / 2);
			b2Vec2 pts[3]; for (int k = 0; k < 3; k++) pts[k] = b2Add(c, b2RotateVector(q, base[k]));
			b2Hull h = b2ComputeHull(pts, 3); poly = b2MakePolygon(&h, 0); area = .125f;
		} else if (p.shape == "half") { poly = b2MakeOffsetBox(.25f, .125f, {c.x, c.y - .125f}, b2Rot_identity); area = .125f; }
		else poly = b2MakeOffsetBox(.25f, .25f, c, b2Rot_identity);
		sd.density = p.mass / area; sd.userData = (void *)(intptr_t)(i + 1);
		b2CreatePolygonShape(chassis_, &sd, &poly);
	}
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.wheel_r <= 0) continue;
		b2Vec2 local = {p.x * PG, p.y * PG}; b2Vec2 wp = b2Body_GetWorldPoint(chassis_, local);
		b2BodyDef wd = b2DefaultBodyDef(); wd.type = b2_dynamicBody; wd.position = wp; wd.rotation = b2MakeRot(angle); wd.linearVelocity = vel; wd.angularDamping = .05f;
		b2BodyId wb = b2CreateBody(world_, &wd);
		b2ShapeDef ws = b2DefaultShapeDef(); ws.density = p.mass / ((float)M_PI * p.wheel_r * p.wheel_r); ws.material.friction = p.grip; ws.material.restitution = .05f; ws.filter.groupIndex = -1; ws.userData = (void *)(intptr_t)(i + 1);
		b2Circle circ{{0, 0}, p.wheel_r}; b2CreateCircleShape(wb, &ws, &circ);
		b2WheelJointDef jd = b2DefaultWheelJointDef();
		jd.base.bodyIdA = chassis_; jd.base.bodyIdB = wb;
		jd.base.localFrameA.p = local; jd.base.localFrameA.q = b2MakeRot((float)M_PI / 2); // slide axis = chassis up
		jd.base.localFrameB.p = {0, 0}; jd.base.localFrameB.q = b2MakeRot((float)M_PI / 2);
		jd.enableSpring = true; jd.hertz = 3; jd.dampingRatio = .6f; jd.enableMotor = true; jd.maxMotorTorque = 20; jd.motorSpeed = 0;
		jd.enableLimit = true; jd.lowerTranslation = -.45f; jd.upperTranslation = .4f;
		b2JointId j = b2CreateWheelJoint(world_, &jd);
		wheels_.push_back({wb, j, (int)i, p.wheel_r});
	}
	has_vehicle_ = true;
	if (jacked_) b2Body_SetType(chassis_, b2_staticBody);
	tune_springs();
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

void IronSim::set_jacked(bool on) {
	if (!has_vehicle_ || on == jacked_) { jacked_ = on; return; }
	jacked_ = on;
	if (on) { b2Body_SetLinearVelocity(chassis_, {0, 0}); b2Body_SetAngularVelocity(chassis_, 0); b2Body_SetType(chassis_, b2_staticBody); }
	else {
		// lift until no wheel or part overlaps terrain, then drop back to dynamic
		for (int n = 0; n < 60; n++) {
			bool hit = false;
			for (auto &w : wheels_) { b2Vec2 c = b2Body_GetPosition(w.body); for (int k = 0; k < 12 && !hit; k++) { float a = k / 12.f * 6.2832f; if (terrain_.solid_at(c.x + std::cos(a) * w.r * .92f, c.y + std::sin(a) * w.r * .92f)) hit = true; } }
			for (auto &p : parts_) { if (hit || p.wheel_r > 0) continue; b2Vec2 q = b2Body_GetWorldPoint(chassis_, {p.x * PG, p.y * PG}); if (terrain_.solid_at(q.x, q.y)) hit = true; }
			if (!hit) break;
			b2Vec2 cp = b2Body_GetPosition(chassis_); b2Body_SetTransform(chassis_, {cp.x, cp.y + .1f}, b2Body_GetRotation(chassis_));
			for (auto &w : wheels_) { b2Vec2 wp = b2Body_GetPosition(w.body); b2Body_SetTransform(w.body, {wp.x, wp.y + .1f}, b2Body_GetRotation(w.body)); }
		}
		b2Body_SetType(chassis_, b2_dynamicBody); b2Body_SetAwake(chassis_, true); tune_springs();
	}
}

void IronSim::step(double dt) {
	if (!b2World_IsValid(world_)) return;
	std::vector<float> focus;
	if (has_vehicle_) focus.push_back(b2Body_GetPosition(chassis_).x); else focus.push_back(0);
	terrain_.update_physics(focus, 3);
	accum_ += std::min(dt, 0.1);
	while (accum_ >= FIXED_DT) {
		accum_ -= FIXED_DT;
		if (has_vehicle_ && !jacked_) {
			b2Vec2 v = b2Body_GetLinearVelocity(chassis_);
			float ang = b2Rot_GetAngle(b2Body_GetRotation(chassis_));
			int n = std::max<int>(1, wheels_.size());
			float gear = 1 + 1.6f * std::max(0.f, std::min(1.f, 1 - std::fabs(v.x) / 7.f));
			float pitch = b2Body_GetAngularVelocity(chassis_) * throttle_, tiltUp = ang * throttle_;
			float wheelie = (pitch > .35f && tiltUp > .2f) ? .25f : 1.f;
			bool air = true;
			for (auto &w : wheels_) {
				if (brake_) { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * 1.5f + 300); }
				else if (throttle_ != 0 && torque_ > 0) { b2WheelJoint_SetMotorSpeed(w.joint, -throttle_ * 14 / w.r); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * gear * wheelie); }
				else { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * .3f + 40); }
				b2ContactData cd[4]; if (b2Body_GetContactData(w.body, cd, 4) > 0) air = false;
				w.cool -= (float)FIXED_DT;
			}
			float I = b2Body_GetRotationalInertia(chassis_);
			if (tilt_ != 0) b2Body_ApplyTorque(chassis_, tilt_ * I * 5, true);
			if (air) b2Body_ApplyTorque(chassis_, -ang * I * 2.5f - b2Body_GetAngularVelocity(chassis_) * I * .8f, true);
		}
		b2World_Step(world_, (float)FIXED_DT, 4);
	}
	if (has_vehicle_) { b2Vec2 p = b2Body_GetPosition(chassis_); terrain_.reveal(p.x, p.y, 2.4f); }
}

Dictionary IronSim::vehicle_state() {
	Dictionary d; if (!has_vehicle_) return d;
	b2Vec2 p = b2Body_GetPosition(chassis_), v = b2Body_GetLinearVelocity(chassis_), c = b2Body_GetWorldCenter(chassis_);
	d["pos"] = Vector2(p.x, p.y); d["angle"] = b2Rot_GetAngle(b2Body_GetRotation(chassis_)); d["vel"] = Vector2(v.x, v.y);
	float mass = b2Body_GetMass(chassis_); float cx = c.x * mass, cy = c.y * mass;
	Array wl;
	for (auto &w : wheels_) {
		b2Vec2 wp = b2Body_GetPosition(w.body); float wm = b2Body_GetMass(w.body); mass += wm; cx += wp.x * wm; cy += wp.y * wm;
		b2Vec2 mount = b2Body_GetWorldPoint(chassis_, {parts_[w.part].x * PG, parts_[w.part].y * PG + .35f});
		Dictionary wd; wd["pos"] = Vector2(wp.x, wp.y); wd["angle"] = b2Rot_GetAngle(b2Body_GetRotation(w.body)); wd["r"] = w.r; wd["part"] = w.part; wd["mount"] = Vector2(mount.x, mount.y);
		wl.push_back(wd);
	}
	d["wheels"] = wl; d["mass"] = mass; d["com"] = Vector2(cx / mass, cy / mass); d["torque"] = torque_; d["jacked"] = jacked_;
	return d;
}

Array IronSim::take_impacts() { Array a = impacts_; impacts_ = Array(); return a; }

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
	ClassDB::bind_method(D_METHOD("build_vehicle", "parts", "position", "angle"), &IronSim::build_vehicle);
	ClassDB::bind_method(D_METHOD("set_controls", "throttle", "brake", "tilt"), &IronSim::set_controls);
	ClassDB::bind_method(D_METHOD("set_jacked", "on"), &IronSim::set_jacked);
	ClassDB::bind_method(D_METHOD("vehicle_state"), &IronSim::vehicle_state);
	ClassDB::bind_method(D_METHOD("take_impacts"), &IronSim::take_impacts);
}

} // namespace iron
