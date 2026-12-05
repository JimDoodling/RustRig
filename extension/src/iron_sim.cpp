#include <cstring>
#include "iron_sim.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;
namespace iron {

static constexpr float PG = 0.5f;          // part grid size (m)
// the driver on foot: half width and half height of the collision box (0.96 m tall, so a seated driver fits a 0.5 m
// seat cell; keep in step with VehicleView.DRIVER_SCALE and main.gd player_hit_test)
static constexpr float P_HW = 0.18f, P_HH = 0.72f;   // the driver on foot: 0.36 x 1.44 m (1.5x the old 0.96 m, to sit right beside the cab)
// suspension: soft and slow for a weighty feel, with long travel. A softer spring alone would sag the rig onto its
// tyres, so each wheel also carries a constant preload that keeps the ride height a SUSP_RIDE_HZ spring would give.
static float SUSP_HZ = 1.45f, SUSP_ZETA = .4f, SUSP_TRAVEL = .27f, SUSP_RIDE_HZ = 1.9f;   // tunable at runtime (set_tuning)
// coil-over model: a rising-rate spring that still pushes with SUSP_PRELOAD of the wheel's load at full droop (so an
// unloaded wheel is driven down to its droop stop and keeps the ground as long as it can), stiffening steeply toward
// full bump; the rig sits at SUSP_RIDE (m, along the strut) under its static load; SUSP_HZ sets the rate at ride
static float SUSP_PRELOAD = .12f, SUSP_RIDE = -.06f, SUSP_RISE = .6f, SUSP_BUMP = .7f;   // rising-rate scale, bump damping
static float RIG_STIFF = 1.f, RIG_DAMP = 1.f, RIG_LIFT = 0.f;   // the player's per-rig suspension setting (set_rig_suspension)
static bool DRV_LOW = false, DRV_AWD = true;
static const float REF_TOTAL = 4.1f;   // top gear x final drive the power-to-speed sum is tuned on (the old 1.0 top gear x 4.1)
// tyre surfaces (the tread tables): hard ground (rock, roads, planks), dirt (soil, clay, gravel, salt), sand, mud (tar), snow, ice
static int surf_of(int g) {
	switch (g) {
		case TOPSOIL: case DIRT: case CLAY: case GRAVEL: case SALT: case PERMAFROST: return 1;
		case SAND: return 2; case MUD: case TAR: return 3; case SNOW: return 4; case ICE: return 5;
		default: return 0;
	}
}
static const char *SURF_NAME[6] = {"hard", "dirt", "sand", "mud", "snow", "ice"};
static const int GEARS = 4;                                       // forward gears in every rig's gearbox                    // the player's transfer case (set_drivetrain)
static float SUSP_LOWER = -.55f, SUSP_UPPER = .32f;
// the drivetrain, tunable at runtime (set_tuning; the dev Drive tuning window): see vehicle_substep's gearbox
static float DRV_VMAX = 14.f, DRV_VMIN = 1.5f, DRV_ROLL = .11f, DRV_VMUL = 1.f;   // DRV_VMUL: top speed x (scales every rig's power-limited top speed)              // top speed cap and floor (m/s), rolling resistance in the power-to-speed sum
static float DRV_G1 = 3.f, DRV_G2 = 1.9f, DRV_G3 = 1.35f, DRV_G4 = 1.f;       // gear ratios (torque multiplier; speed divider)
static float DRV_IDLE = .28f, DRV_UP = .8f, DRV_DOWN = .42f;                  // idle revs, auto upshift and downshift points (fraction of redline, by ground speed)
static float DRV_SHIFT_T = .35f, DRV_HOLD_UP = .5f, DRV_HOLD_DOWN = 1.2f;    // drive gap while shifting (s), minimum time in a gear after an up/downshift (s)
static float DRV_SLIP = 1.8f, DRV_LOW_SPD = .42f, DRV_LOW_TQ = 2.6f;          // no upshift while wheels outrun the ground x this; low range speed and torque
static float DRV_LIMIT = 1.05f, DRV_LIMIT_W = .2f, DRV_LUG = .35f;            // rev limiter start and width, torque left when lugging below idle
static float LURCH = .9f;   // soft-ground lurches: how hard a biting tyre kicks the rig (m/s of its share of the mass)
static float DRV_CURVE = .25f, DRV_BOG = .85f, DRV_MUD_DRAG = .14f, DRV_COAST = .3f;   // torque curve hump, high range torque in soft ground, mud drag, engine braking
static float TUNE_GRIP = 1.f, TUNE_TORQUE = 1.f, TUNE_GRAVITY = 9.8f;   // dev tuning multipliers  // wheel travel limits along the chassis up axis (m); keep VehicleView.SUSP_UPPER in step
static struct { const char *k; float *v; } DRV_TUNE[] = {
	{"drv_vmax", &DRV_VMAX}, {"drv_vmul", &DRV_VMUL}, {"drv_vmin", &DRV_VMIN}, {"drv_roll", &DRV_ROLL}, {"drv_g1", &DRV_G1}, {"drv_g2", &DRV_G2}, {"drv_g3", &DRV_G3}, {"drv_g4", &DRV_G4},
	{"drv_idle", &DRV_IDLE}, {"drv_up", &DRV_UP}, {"drv_down", &DRV_DOWN}, {"drv_shift_t", &DRV_SHIFT_T}, {"drv_hold_up", &DRV_HOLD_UP}, {"drv_hold_down", &DRV_HOLD_DOWN},
	{"drv_slip", &DRV_SLIP}, {"drv_low_spd", &DRV_LOW_SPD}, {"drv_low_tq", &DRV_LOW_TQ}, {"drv_limit", &DRV_LIMIT}, {"drv_limit_w", &DRV_LIMIT_W}, {"drv_lug", &DRV_LUG},
	{"drv_curve", &DRV_CURVE}, {"drv_bog", &DRV_BOG}, {"drv_mud_drag", &DRV_MUD_DRAG}, {"drv_coast", &DRV_COAST}, {"lurch", &LURCH}};
static constexpr double FIXED_DT = 1.0 / 120.0; // 120 Hz physics, 4 Box2D substeps each
static constexpr float WING_SCALE = 1.5f; // wings: lift scaled up so light rigs can fly in a side view
static constexpr float WINCH_FORCE = 60000, WINCH_REEL = 3.2f, THRUST_N = 16000, ROTOR_N = 11000, HOVER_H = 1.8f;
static const b2Vec2 ROTV[4] = {{1, 0}, {0, -1}, {-1, 0}, {0, 1}};
static inline float clampf_(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }

IronSim::IronSim() {}
IronSim::~IronSim() { if (b2World_IsValid(world_)) { terrain_.clear(); b2DestroyWorld(world_); } }

void IronSim::init_world(int seed) {
	if (b2World_IsValid(world_)) { terrain_.clear(); b2DestroyWorld(world_); has_vehicle_ = false; has_player_ = false; has_drone_ = false; raiders_.clear(); }
	// the old world's ids die with it: nothing of the old rig may be read by the next build (joints index parts_)
	joints_.clear(); bodies_.clear(); legs_.clear(); good_xf_.clear(); good_wheel_xf_.clear(); chassis_ = b2_nullBodyId;
	clods_.clear();
	statics_.clear(); loose_.clear(); latches_.clear(); wheels_.clear(); pistons_.clear(); winches_.clear(); parts_.clear(); impacts_ = Array(); jacked_ = false; accum_ = 0;
	b2WorldDef wd = b2DefaultWorldDef(); wd.gravity = {0, -TUNE_GRAVITY}; wd.hitEventThreshold = 3.0f;
	world_ = b2CreateWorld(&wd);
	b2World_SetPreSolveCallback(world_, &IronSim::player_presolve, this);
	terrain_.init(world_, seed);
}

// the driver on foot and the rig: the rig's sides don't stop you (you walk past it, in front of it, and climb up its
// side), but its top bears you: you land on the deck from above and stand on it. A one-way platform, per contact
bool IronSim::player_presolve(b2ShapeId a, b2ShapeId b, b2Pos point, b2Vec2 normal, void *ctx) {
	IronSim *self = (IronSim *)ctx;
	if (!self->has_player_) return true;
	b2BodyId ba = b2Shape_GetBody(a), bb = b2Shape_GetBody(b);
	bool pa = B2_ID_EQUALS(ba, self->player_), pb = B2_ID_EQUALS(bb, self->player_);
	if (!pa && !pb) return true;
	b2ShapeId other = pa ? b : a;
	if ((b2Shape_GetFilter(other).categoryBits & CAT_VEHICLE) == 0) return true;
	// the normal points from A to B: turn it to point from the rig to you
	b2Vec2 up = pa ? b2Neg(normal) : normal;
	if (up.y < .6f) return false;                                   // its side, or its underside: walk on through
	b2Vec2 pv = b2Body_GetLinearVelocity(self->player_);
	if (pv.y > .5f) return false;                                   // climbing up through it: let go to stand on top
	// only when your feet are at its top (not when you are standing inside it, walking past)
	b2Vec2 pp = b2Body_GetPosition(self->player_);
	return (float)point.y <= pp.y - P_HH + .25f;
}

// ---------------- terrain bindings ----------------
float IronSim::surface_height(float x) const { return terrain_.surface_h(x); }
int IronSim::zone_at(float x) const { return terrain_.zone_of(x); }
bool IronSim::is_solid(Vector2 at) { return terrain_.solid_at(at.x, at.y); }
void IronSim::reveal(Vector2 at, float r) { terrain_.reveal(at.x, at.y, r); }
void IronSim::place_dirt(Vector2 at, float r) { terrain_.place(at.x, at.y, r, DIRT); }
void IronSim::place_ground(Vector2 at, float r, int mat) { if (mat > 0 && mat <= TAR) terrain_.place(at.x, at.y, r, mat); }   // fills open cells with a material (terrain.h Mat): dev and tests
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
	parts_.clear(); winches_.clear(); torque_ = 0; power_ = 0; parts_mass_ = 0; good_xf_.clear(); good_wheel_xf_.clear();
	for (int i = 0; i < parts.size(); i++) {
		Dictionary p = parts[i];
		PartRec r{(int)p.get("x", 0), (int)p.get("y", 0), (int)p.get("rot", 0), (float)p.get("mass", 50.0), (float)p.get("hp", 10.0),
			(float)p.get("wheel_r", 0.0), (float)p.get("grip", 1.6), (float)p.get("torque", 0.0), (float)p.get("thrust", 0.0), (float)p.get("lift", 0.0),
			(bool)p.get("hover", false), (bool)p.get("piston", false), (bool)p.get("winch", false), String(p.get("t", "frame")), String(p.get("shape", "box"))};
		r.lx = (float)p.get("cx", r.x * PG); r.ly = (float)p.get("cy", r.y * PG);
		r.ang = (float)p.get("ang", 0.0);   // a part welded on at a free angle (radians); grid parts turn by rot
		r.hw = (float)p.get("hw", .25); r.hh = (float)p.get("hh", .25); r.uw = (float)p.get("uw", r.hw); r.uh = (float)p.get("uh", r.hh);
		r.sensor = (bool)p.get("sensor", false); r.pull = (float)p.get("pull", 60000.0); r.reel = (float)p.get("reel", 3.2);
		r.stroke = (float)p.get("stroke", 1.6); r.pforce = (float)p.get("pforce", 70000.0); r.fric = (float)p.get("fric", .6);
		r.wing_area = (float)p.get("wing_area", 0.0); r.wing_cl = (float)p.get("wing_cl", 0.0); r.flap = (bool)p.get("flap", false); r.gyro_torque = (float)p.get("gyro_torque", 0.0); r.belt = (float)p.get("belt", 0.0);
		r.body = (int)p.get("body", 0); r.channel = (int)p.get("channel", 0); r.jchild = (int)p.get("jchild", -1); r.jtype = String(p.get("jtype", ""));
		r.jlo = (float)p.get("jlo", -2.0); r.jhi = (float)p.get("jhi", 2.0); r.jspeed = (float)p.get("jspeed", 1.0); r.jtorque = (float)p.get("jtorque", 2000.0);
		{ Array tr = p.get("tread", Array()); for (int k = 0; k < 6 && k < tr.size(); k++) r.tread[k] = (float)tr[k]; }
		r.kinetic = (float)p.get("kinetic", .85); r.sink_res = (float)p.get("sink_res", .4);
		r.flotation = (float)p.get("flotation", 1.0); r.spikes = (bool)p.get("spikes", false); r.nodrive = (bool)p.get("nodrive", false);
		r.leg_len = (float)p.get("leg_len", 0.0); r.leg_torque = (float)p.get("leg_torque", 0.0); r.leg_speed = (float)p.get("leg_speed", 0.0); r.leg_grip = (float)p.get("leg_grip", .9);
		r.disp = (float)p.get("disp", -1.0); r.water_thrust = (float)p.get("water_thrust", 0.0); r.shaft = (bool)p.get("shaft", false); r.rudder = (float)p.get("rudder", 0.0); r.ballast = (bool)p.get("ballast", false);
		r.jlen = (float)p.get("jlen", 5.0); r.jk = (float)p.get("jk", 10000.0); Vector2 ja = p.get("janchor", Vector2(r.lx, r.ly)); r.janchor = {ja.x, ja.y};
		r.power = (float)p.get("power", 0.0);
		r.arm = (bool)p.get("arm", false);
		if (r.arm) {
			r.apiv = {(float)p.get("apx", r.lx), (float)p.get("apy", r.ly + .5f)}; r.stop = {(float)p.get("stx", r.lx), (float)p.get("sty", r.ly + .5f)};
			r.arm_up = (float)p.get("arm_up", .32); r.arm_dn = (float)p.get("arm_dn", .55); r.coil_k = (float)p.get("coil_k", 1.0); r.coil_c = (float)p.get("coil_c", 1.0);
		}
		parts_.push_back(r); torque_ += r.torque; power_ += r.power; parts_mass_ += r.mass;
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
			q = b2MulRot(b2MakeRot(p.ang), q);
			b2Vec2 pts[3]; for (int k = 0; k < 3; k++) pts[k] = b2Add(c, b2RotateVector(q, base[k]));
			b2Hull h = b2ComputeHull(pts, 3); poly = b2MakePolygon(&h, 0); area = 2 * p.hw * p.hh;
		} else if (p.shape == "half") { b2Rot q = b2MakeRot(p.ang); poly = b2MakeOffsetBox(p.hw, p.hh / 2, b2Add(c, b2RotateVector(q, {0, -p.hh / 2})), q); area = 2 * p.hw * p.hh; }
		else poly = b2MakeOffsetBox(p.hw, p.hh, c, b2MakeRot(p.ang));   // turned with its weld angle, if it has one
		area = std::max(area, .01f);   // a part with no size must not get infinite density (a physics blow-up)
		sd.density = std::max(0.f, p.mass) / area; sd.userData = (void *)(intptr_t)(i + 1); sd.material.friction = p.belt != 0 ? 1.2f : p.fric;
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
		b2ShapeDef ws = b2DefaultShapeDef(); ws.density = p.mass / ((float)M_PI * p.wheel_r * p.wheel_r); ws.material.friction = p.grip * TUNE_GRIP; ws.material.restitution = .05f;
		ws.filter.groupIndex = -1; ws.filter.categoryBits = CAT_VEHICLE; ws.enableHitEvents = true; ws.userData = (void *)(intptr_t)(i + 1);
		b2Circle circ{{0, 0}, p.wheel_r}; b2ShapeId wshape = b2CreateCircleShape(wb, &ws, &circ);
		// a wheel on a swinging arm: the arm is its own body, pinned to the rig at its pivot; the wheel turns on the arm's
		// end (held there: the arm is what moves) and the coilover is a force between the arm and the rig (vehicle_substep)
		b2BodyId arm_body = b2_nullBodyId; b2JointId pivot = b2_nullJointId; b2Vec2 low = {0, 0}; float L0 = 0, mr = 1;
		if (p.arm) {
			b2BodyDef ad = bd; ad.angularDamping = .3f;   // made where the rig is, turned as it is: arm-local = rig-local
			arm_body = b2CreateBody(world_, &ad);
			b2Vec2 av = b2Sub(local, p.apiv); float alen = std::max(.05f, b2Length(av));
			b2ShapeDef as = sd; b2Polygon ap = b2MakeOffsetBox(alen * .5f, .055f, b2Lerp(p.apiv, local, .5f), b2MakeRot(std::atan2(av.y, av.x)));
			as.density = 28.f / (alen * .11f); as.userData = (void *)(intptr_t)(i + 1); as.material.friction = .6f; as.isSensor = false;
			b2CreatePolygonShape(arm_body, &as, &ap);
			bodies_.push_back(arm_body);
			// bump stops: the wheel's travel up and down, as an angle about the pivot (wheel up turns an arm that
			// reaches forward (+x) anticlockwise)
			float lever = std::max(.2f, std::fabs(local.x - p.apiv.x)), up = p.arm_up / lever, dn = p.arm_dn / lever;
			b2RevoluteJointDef rj = b2DefaultRevoluteJointDef();
			rj.base.bodyIdA = host; rj.base.bodyIdB = arm_body; rj.base.localFrameA.p = p.apiv; rj.base.localFrameB.p = p.apiv;
			rj.enableLimit = true; if (local.x >= p.apiv.x) { rj.lowerAngle = -dn; rj.upperAngle = up; } else { rj.lowerAngle = -up; rj.upperAngle = dn; }
			pivot = b2CreateRevoluteJoint(world_, &rj);
			// the coilover's low mount: the point on the arm nearest its top mount, kept between a third of the way
			// out and the hub
			float t = clampf_(b2Dot(b2Sub(p.stop, p.apiv), av) / (alen * alen), .35f, .95f);
			low = b2Add(p.apiv, b2MulSV(t, av));
			b2Vec2 sv = b2Sub(p.stop, low); L0 = std::max(.05f, b2Length(sv)); b2Vec2 u = b2MulSV(1.f / L0, sv);
			b2Vec2 rl = b2Sub(low, p.apiv);
			mr = clampf_(std::fabs(rl.x * u.y - rl.y * u.x) / lever, .15f, 2.f);   // shock travel per metre of wheel travel
			host = arm_body;
		}
		b2WheelJointDef jd = b2DefaultWheelJointDef();
		jd.base.bodyIdA = host; jd.base.bodyIdB = wb;
		jd.base.localFrameA.p = local; jd.base.localFrameA.q = b2MakeRot((float)M_PI / 2); // slide axis = chassis up
		jd.base.localFrameB.p = {0, 0}; jd.base.localFrameB.q = b2MakeRot((float)M_PI / 2);
		jd.enableSpring = true; jd.hertz = 3; jd.dampingRatio = .6f; jd.enableMotor = true; jd.maxMotorTorque = 20; jd.motorSpeed = 0;
		jd.enableLimit = true; jd.lowerTranslation = p.arm ? -.002f : SUSP_LOWER; jd.upperTranslation = p.arm ? .002f : SUSP_UPPER;
		wheels_.push_back({wb, b2CreateWheelJoint(world_, &jd), (int)i, p.wheel_r});
		wheels_.back().shape = wshape; wheels_.back().r_now = p.wheel_r;
		if (p.arm) { auto &wr = wheels_.back(); wr.has_arm = true; wr.arm = arm_body; wr.pivot = pivot; wr.low = low; wr.top = p.stop; wr.L0 = L0; wr.mr = mr; }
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
		if (p.jtype == "pivot") {
			// tow hitch: free to swing within its limits, with a little friction and no motor driving it
			b2RevoluteJointDef rj = b2DefaultRevoluteJointDef();
			rj.base.bodyIdA = A; rj.base.bodyIdB = B; rj.base.localFrameA.p = {p.lx, p.ly}; rj.base.localFrameB.p = {p.lx, p.ly};
			rj.enableLimit = true; rj.lowerAngle = p.jlo; rj.upperAngle = p.jhi;
			rj.enableMotor = true; rj.maxMotorTorque = p.jtorque; rj.motorSpeed = 0;
			jr.kind = J_PIVOT;
			jr.id = b2CreateRevoluteJoint(world_, &rj);
		} else if (p.jtype == "hinge" || p.jtype == "rotator") {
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
	legs_.clear();
	for (size_t i = 0; i < parts_.size(); i++) if (parts_[i].leg_len > .3f) legs_.push_back({(int)i, parts_[i].leg_len});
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
// chassis + two motor-driven wheels on rigid axles (no suspension); they self-right when tipped past ~40 degrees.
// `size` scales the whole buggy (a warlord's battle wagon is about 1.4): wheels, wheelbase, body, and the springs and
// motors that carry it
int IronSim::spawn_raider(Vector2 at, float size) {
	RaiderRec r; r.id = next_raider_++; r.size = size = clampf_(size, .5f, 2.5f);
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {at.x, at.y}; bd.angularDamping = 1.2f;
	r.chassis = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.density = 260; sd.material.friction = .5f; sd.filter.groupIndex = -2; sd.filter.categoryBits = CAT_ENEMY;
	// raider buggies and the rig drive past each other: they never touch (bullets, rams and blasts still hit)
	sd.filter.maskBits = ~CAT_VEHICLE;
	sd.userData = (void *)(intptr_t)(-r.id);
	b2Vec2 pts[5] = {{-1, -.25f}, {1, -.25f}, {1.25f, .05f}, {.3f, .42f}, {-.95f, .35f}};
	for (auto &q : pts) q = b2MulSV(size, q);
	b2Hull h = b2ComputeHull(pts, 5); b2Polygon poly = b2MakePolygon(&h, 0); b2CreatePolygonShape(r.chassis, &sd, &poly);
	for (int k = 0; k < 2; k++) {
		float ox = (k ? .78f : -.78f) * size;
		b2BodyDef wd = b2DefaultBodyDef(); wd.type = b2_dynamicBody; wd.position = {at.x + ox, at.y - .5f * size}; wd.angularDamping = .05f;
		r.wheel[k] = b2CreateBody(world_, &wd);
		b2ShapeDef ws = b2DefaultShapeDef(); ws.density = 200; ws.material.friction = 1.6f; ws.filter.groupIndex = -2; ws.filter.categoryBits = CAT_ENEMY; ws.filter.maskBits = ~CAT_VEHICLE; ws.userData = sd.userData;
		b2Circle c{{0, 0}, .38f * size}; b2CreateCircleShape(r.wheel[k], &ws, &c);
		b2WheelJointDef jd = b2DefaultWheelJointDef(); jd.base.bodyIdA = r.chassis; jd.base.bodyIdB = r.wheel[k];
		jd.base.localFrameA.p = {ox, -.5f * size}; jd.base.localFrameA.q = b2MakeRot((float)M_PI / 2); jd.base.localFrameB.q = b2MakeRot((float)M_PI / 2);
		// no suspension: the axle is held at a fixed height (the sprung version bounced and threw the buggies about)
		jd.enableSpring = false; jd.enableMotor = true; jd.maxMotorTorque = 1100 * size * size * size;
		jd.enableLimit = true; jd.lowerTranslation = 0.f; jd.upperTranslation = 0.f;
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
		float s3 = r.size * r.size * r.size;
		if (r.drive != 0) { b2WheelJoint_SetMotorSpeed(r.joint[k], -r.drive * 12 / (.38f * r.size)); b2WheelJoint_SetMaxMotorTorque(r.joint[k], 1100 * s3); }
		else { b2WheelJoint_SetMotorSpeed(r.joint[k], 0); b2WheelJoint_SetMaxMotorTorque(r.joint[k], 1400 * s3); }
	}
	float a = b2Rot_GetAngle(b2Body_GetRotation(r.chassis));
	if (std::fabs(a) > .7f) b2Body_ApplyTorque(r.chassis, -a * b2Body_GetRotationalInertia(r.chassis) * 9, true);
	// raider buggies are on the same ground: their tyres press ruts into soft ground and a spinning one throws it
	const float dt = (float)FIXED_DT, wr = .38f * r.size;
	for (int k = 0; k < 2; k++) {
		b2ContactData cd[2]; if (b2Body_GetContactData(r.wheel[k], cd, 2) == 0) continue;
		b2Vec2 wp = b2Body_GetPosition(r.wheel[k]), wv = b2Body_GetLinearVelocity(r.wheel[k]);
		int gm = terrain_.mat_at_point(wp.x, wp.y - wr - CELL * .5f);
		if (!gm) gm = terrain_.mat_at_point(wp.x, wp.y - wr - CELL * 1.5f);
		if (!Terrain::mat_deform(gm)) { r.fling[k] = 0; continue; }
		float wspin = b2Body_GetAngularVelocity(r.wheel[k]);
		float slip = std::fabs(wspin * wr + wv.x), dig = std::min(slip / 5.f, 1.f), wet = terrain_.wetness(wp.x);
		r.press_t[k] += dt;
		if (r.press_t[k] >= .1f) {
			float depth = gm == MUD ? .16f + .18f * wet + .2f * dig : gm == SNOW ? .14f + .1f * dig : gm == SAND ? .07f + .12f * dig : .04f * wet + .03f * dig;
			depth = std::min(depth * (.6f + .4f * r.size) * (1.f + terrain_.churn_at(wp.x)), wr * .5f);
			float ahead = std::fabs(wv.x) > .1f ? (wv.x > 0 ? 1.f : -1.f) : 0.f;
			terrain_.press(wp.x, wp.y, wr, depth, .8f * r.press_t[k], (std::fabs(wv.x) > .25f || slip > .6f) ? .03f + .08f * dig : 0.f, ahead);
			r.press_t[k] = 0;
		}
		const float thresh = gm == MUD ? 1.2f : gm == SNOW || gm == SAND ? 1.8f : 3.f;
		if (slip > thresh && clods_.size() < 160) {
			r.fling[k] += dt * (gm == MUD ? 5.f : 3.f) * std::min(slip - thresh, 8.f);
			while (r.fling[k] >= 1.f && clods_.size() < 160) {
				r.fling[k] -= 1.f;
				clod_rng_ = clod_rng_ * 1664525u + 1013904223u; float u = (clod_rng_ >> 8) / 16777216.f;
				float cells = .08f + .1f * u;
				int cm = terrain_.scoop(wp.x, wp.y, cells);
				if (!cm) continue;
				float sgn = wspin < 0 ? -1.f : 1.f, ang = -(float)M_PI * .5f + sgn * (.55f + .5f * u);
				b2Vec2 rel = {std::cos(ang) * wr * 1.04f, std::sin(ang) * wr * 1.04f};
				b2Vec2 vel = b2MulSV(.55f + .35f * u, b2Add(wv, {-wspin * rel.y, wspin * rel.x})); vel.y += .5f + u;
				spawn_clod(b2Add(wp, rel), vel, cells, cm);
			}
		} else r.fling[k] = 0;
	}
}
Array IronSim::raider_states() {
	Array out;
	for (auto &r : raiders_) {
		Dictionary d; b2Vec2 p = b2Body_GetPosition(r.chassis), v = b2Body_GetLinearVelocity(r.chassis);
		d["id"] = r.id; d["size"] = r.size; d["pos"] = Vector2(p.x, p.y); d["vel"] = Vector2(v.x, v.y); d["angle"] = b2Rot_GetAngle(b2Body_GetRotation(r.chassis));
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
String IronSim::ground_material(Vector2 at) { int m = terrain_.mat_at_point(at.x, at.y); return m ? String(mat_info(m).name.c_str()) : String(); }
String IronSim::biome_at(float x) const {
	static const char *N[] = {"grassland", "forest", "jungle", "desert", "salt_flats", "tundra", "mountains", "volcanic", "ocean_shelf", "deep_crust", "wreck_fields", "highway", "town", "ruins"};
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
int IronSim::add_static_plank(Vector2 a, Vector2 b, float half_thick) {
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_staticBody; bd.position = {(a.x + b.x) * .5f, (a.y + b.y) * .5f};
	bd.rotation = b2MakeRot(std::atan2(b.y - a.y, b.x - a.x));
	b2BodyId body = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = .9f; sd.filter.categoryBits = CAT_TERRAIN;
	b2Polygon box = b2MakeBox(std::max(.1f, (b - a).length() * .5f), half_thick); b2CreatePolygonShape(body, &sd, &box);
	int id = next_static_++; statics_[id] = body; return id;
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
int IronSim::forget_terrain_before(float x) { return terrain_.forget_before(x); }
void IronSim::import_terrain(Dictionary chunks) {
	Array keys = chunks.keys();
	for (int i = 0; i < keys.size(); i++) { PackedByteArray a = chunks[keys[i]]; terrain_.load_chunk_bytes((int)keys[i], a.ptr(), a.size()); }
}

// ---------------- thrown mud ----------------
// a clod flies until it hits the ground, and splats there: its mud goes back into the cells where it landed
void IronSim::clods_substep(float dt) {
	for (size_t i = 0; i < clods_.size();) {
		ClodRec &k = clods_[i];
		k.age += dt;
		b2ContactData cd[1];
		bool hit = k.age > .04f && b2Body_GetContactData(k.body, cd, 1) > 0;
		b2Vec2 p = b2Body_GetPosition(k.body);
		if (hit || k.age > 6.f || p.y < TOP - ROWS * CELL + 1.f) {
			if (hit || k.age > 6.f) terrain_.deposit(p.x, p.y - k.r, k.cells, k.mat);
			b2DestroyBody(k.body);
			clods_[i] = clods_.back(); clods_.pop_back();
			continue;
		}
		i++;
	}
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
void IronSim::drone_substep() {
	b2Vec2 v = b2Body_GetLinearVelocity(drone_), p = b2Body_GetPosition(drone_);
	b2ContactData cd[2]; drone_touch_ = b2Body_GetContactData(drone_, cd, 2) > 0;
	int m = drone_mode_;
	if (m == 3 && p.y > terrain_.water_level(p.x) - .1f) m = 2; // a swimmer out of the water flops along like a walker
	if (m == 0 || (m == 1 && drone_touch_) || m == 3) {
		b2Body_SetGravityScale(drone_, 0);
		b2Body_SetLinearVelocity(drone_, b2Add(v, b2MulSV(.12f, b2Sub(drone_want_, v))));
		if (m == 1 && drone_touch_) { // cling to the ground it is on (the normal runs from shape A to shape B)
			b2Vec2 n = cd[0].manifold.normal; if (!B2_ID_EQUALS(b2Shape_GetBody(cd[0].shapeIdA), drone_)) n = b2Neg(n);
			b2Body_ApplyForceToCenter(drone_, b2MulSV(300.f, n), true);
		}
		return;
	}
	b2Body_SetGravityScale(drone_, 1);
	float k = m == 1 ? .03f : (drone_mode_ == 3 ? .04f : .12f);
	v.x += k * (drone_want_.x - v.x);
	if (m == 2 && drone_want_.y > .5f && drone_touch_ && v.y < 1.f) v.y = 4.8f; // hop up a step
	b2Body_SetLinearVelocity(drone_, v);
}
Vector2 IronSim::find_ore(Vector2 c, float r) {
	int gx0, gy0, gx1, gy1; terrain_.cell_of(c.x - r, c.y + r, gx0, gy0); terrain_.cell_of(c.x + r, c.y - r, gx1, gy1);
	float best = r * r; Vector2 out(NAN, NAN);
	for (int gx = gx0; gx <= gx1; gx++) for (int gy = std::max(0, gy0); gy <= std::min(ROWS - 3, gy1); gy++) {
		if (terrain_.mat_at(gx, gy) < ORE_BASE || !terrain_.cell_visible(gx, gy)) continue;
		float x = Terrain::cx_of(gx), y = Terrain::cy_of(gy), d = (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y);
		if (d < best) { best = d; out = Vector2(x, y); }
	}
	return out;
}
void IronSim::remove_drone() { if (has_drone_ && b2Body_IsValid(drone_)) b2DestroyBody(drone_); has_drone_ = false; }
void IronSim::set_drone_velocity(Vector2 want) { drone_want_ = {want.x, want.y}; }
Dictionary IronSim::drone_state() {
	Dictionary d; if (!has_drone_) return d;
	b2Vec2 p = b2Body_GetPosition(drone_), v = b2Body_GetLinearVelocity(drone_);
	d["pos"] = Vector2(p.x, p.y); d["vel"] = Vector2(v.x, v.y); d["touch"] = drone_touch_; d["mode"] = drone_mode_; return d;
}

// Box2D wheel springs are tuned against the wheel's own mass; rescale so each spring carries its share of the chassis
void IronSim::tune_springs() {
	if (!has_vehicle_ || wheels_.empty()) return;
	float cm = b2Body_GetMass(chassis_); if (cm <= 0) return;
	// each wheel's static load: the share that balances the chassis about its centre of mass (least-squares over the
	// wheels' mount positions), so a lone front axle and a group of rear axles both hold their end at ride height
	// instead of every wheel getting the same share and the heavier end sagging
	const size_t n = wheels_.size();
	std::vector<float> shares(n, cm / n);
	float xc = b2Body_GetLocalCenter(chassis_).x, xm = 0, ss = 0; int on = 0;
	for (auto &w : wheels_) if (w.has_arm || B2_ID_EQUALS(b2Joint_GetBodyA(w.joint), chassis_)) { xm += parts_[w.part].lx; on++; }
	if (on >= 2) {
		xm /= on;
		for (auto &w : wheels_) if (w.has_arm || B2_ID_EQUALS(b2Joint_GetBodyA(w.joint), chassis_)) { float d = parts_[w.part].lx - xm; ss += d * d; }
		if (ss > 1e-3f) {
			float base = cm / n, a = cm * (xc - xm) / ss, sum = 0;
			for (size_t i = 0; i < n; i++) {
				if (wheels_[i].has_arm || B2_ID_EQUALS(b2Joint_GetBodyA(wheels_[i].joint), chassis_))
					shares[i] = clampf_(base + a * (parts_[wheels_[i].part].lx - xm) * ((float)on / n), base * .5f, base * 1.8f);
				sum += shares[i];
			}
			for (auto &s : shares) s *= cm / sum;
		}
	}
	for (size_t i = 0; i < n; i++) {
		auto &w = wheels_[i]; float share = shares[i];
		// the joint keeps only its travel limits and drive motor; the spring and damper are forces (vehicle_substep)
		b2WheelJoint_EnableSpring(w.joint, false);
		float mw = b2Body_GetMass(w.body), me = mw * share / (mw + share), om = 6.2832f * SUSP_HZ;
		w.pre = share;
		w.k = om * om * share * RIG_STIFF;
		w.c = (2.f * SUSP_ZETA * std::sqrt(w.k * share) + 2.f * .5f * std::sqrt(w.k * me)) * RIG_DAMP;   // body motion + wheel hop
		if (w.has_arm) { w.k *= parts_[w.part].coil_k; w.c *= parts_[w.part].coil_c; }   // the coilover's grade
	}
}

// the player's suspension setting for this rig (the in-drive widget): stiffness and damping as multipliers on the
// tuned spring rate and damper, and a ride lift (m) that raises (+) or lowers (-) the rig on its springs. Live.
// the transfer case: low range (more torque, lower top speed) and 4WD (every wheel driven) or 2WD (rear axles only)
void IronSim::set_drivetrain(bool low, bool awd) { DRV_LOW = low; DRV_AWD = awd; }
void IronSim::set_gearbox(bool automatic, int gear) { gear_auto_ = automatic; if (gear >= 1 && gear <= (int)gears_.size() && gear != gear_) { gear_ = gear; shift_t_ = shift_time_; } }
void IronSim::shift_gear(int delta) { int g = std::max(1, std::min((int)gears_.size(), gear_ + delta)); if (g != gear_) { gear_ = g; shift_t_ = shift_time_; } }
// the fitted gearbox and engine: {gears: [forward ratios, 1st first], reverse, final_drive, shift_time, low_tq, low_spd,
// idle_rpm, max_rpm, peak_at}
void IronSim::set_transmission(Dictionary d) {
	Array g = d.get("gears", Array());
	if (g.size() > 0) { gears_.clear(); for (int i = 0; i < g.size() && i < 16; i++) gears_.push_back(std::max(.1f, (float)g[i])); }
	rev_ratio_ = std::max(.1f, std::fabs((float)d.get("reverse", rev_ratio_))); fd_ = std::max(.5f, (float)d.get("final_drive", fd_));
	shift_time_ = clampf_((float)d.get("shift_time", shift_time_), .05f, 2.f);
	low_tq_ = std::max(1.f, (float)d.get("low_tq", low_tq_)); low_spd_ = clampf_((float)d.get("low_spd", low_spd_), .1f, 1.f);
	idle_rpm_ = (float)d.get("idle_rpm", idle_rpm_); max_rpm_ = std::max(idle_rpm_ + 100.f, (float)d.get("max_rpm", max_rpm_));
	peak_at_ = clampf_((float)d.get("peak_at", peak_at_), .4f, .95f);
	gear_ = std::max(1, std::min((int)gears_.size(), gear_));
}
Dictionary IronSim::gearbox_state() const {
	Dictionary d; d["gear"] = gear_; d["gears"] = (int)gears_.size(); d["auto"] = gear_auto_; d["rpm"] = rpm_frac_; d["shifting"] = shift_t_ > 0;
	d["low"] = DRV_LOW;
	// telemetry: engine revs, the drive's torque at the wheels (all driven wheels, N m), slip and grip of the driven tyres
	const float IDLE = clampf_(DRV_IDLE, .05f, .9f);
	d["rpm_abs"] = torque_ <= 0 ? 0.f : idle_rpm_ + std::max(0.f, std::min(1.1f, rpm_frac_) - IDLE) / (1.f - IDLE) * (max_rpm_ - idle_rpm_);   // a running engine never drops under idle
	d["idle_rpm"] = idle_rpm_; d["max_rpm"] = max_rpm_; d["wheel_torque"] = wheel_torque_; d["slip"] = slip_avg_; d["grip"] = grip_avg_;
	d["surface"] = surf_now_ >= 0 ? String(SURF_NAME[surf_now_]) : String("air"); d["ratio"] = gears_[std::max(0, std::min((int)gears_.size(), gear_) - 1)];
	d["final_drive"] = fd_; return d;
}

void IronSim::set_rig_suspension(float stiff, float damp, float lift) {
	RIG_STIFF = clampf_(stiff, .3f, 3.f); RIG_DAMP = clampf_(damp, .3f, 3.f); RIG_LIFT = clampf_(lift, -.15f, .4f);   // up to 0.4 m higher: the struts stand visibly taller
	tune_springs();
}

// dev tuning: suspension spring rate / damping / ride height spring / travel limits, tyre grip, drive torque, gravity.
// Applies to the live rig at once (springs, limits, tyre friction) and to rigs built later.
void IronSim::set_tuning(Dictionary t) {
	SUSP_HZ = (float)t.get("susp_hz", SUSP_HZ); SUSP_ZETA = (float)t.get("susp_zeta", SUSP_ZETA); SUSP_RIDE_HZ = (float)t.get("susp_ride_hz", SUSP_RIDE_HZ);
	SUSP_PRELOAD = (float)t.get("susp_preload", SUSP_PRELOAD); SUSP_RIDE = (float)t.get("susp_ride", SUSP_RIDE);
	SUSP_LOWER = (float)t.get("susp_lower", SUSP_LOWER); SUSP_UPPER = (float)t.get("susp_upper", SUSP_UPPER); SUSP_TRAVEL = (float)t.get("susp_travel", SUSP_TRAVEL);
	float g0 = TUNE_GRIP; TUNE_GRIP = (float)t.get("grip", TUNE_GRIP); TUNE_TORQUE = (float)t.get("torque", TUNE_TORQUE); TUNE_GRAVITY = (float)t.get("gravity", TUNE_GRAVITY);
	for (auto &e : DRV_TUNE) *e.v = (float)t.get(e.k, *e.v);
	b2World_SetGravity(world_, {0, -TUNE_GRAVITY});
	for (auto &w : wheels_) {
		if (!w.has_arm) b2WheelJoint_SetLimits(w.joint, SUSP_LOWER, SUSP_UPPER);
		b2ShapeId sh[4]; int n = b2Body_GetShapes(w.body, sh, 4);
		for (int k = 0; k < n; k++) b2Shape_SetFriction(sh[k], b2Shape_GetFriction(sh[k]) / g0 * TUNE_GRIP);
		b2Body_SetAwake(w.body, true);
	}
	tune_springs();
}
Dictionary IronSim::get_tuning() const {
	Dictionary d; d["susp_hz"] = SUSP_HZ; d["susp_zeta"] = SUSP_ZETA; d["susp_ride_hz"] = SUSP_RIDE_HZ; d["susp_preload"] = SUSP_PRELOAD; d["susp_ride"] = SUSP_RIDE; d["susp_lower"] = SUSP_LOWER; d["susp_upper"] = SUSP_UPPER;
	d["susp_travel"] = SUSP_TRAVEL; d["grip"] = TUNE_GRIP; d["torque"] = TUNE_TORQUE; d["gravity"] = TUNE_GRAVITY;
	for (auto &e : DRV_TUNE) d[e.k] = *e.v;
	d["live_vmax"] = live_vmax_; d["live_vgear"] = live_vgear_; d["live_gfrac"] = live_gfrac_; d["live_slip"] = live_slip_; return d;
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
		// whatever the wheels and joints built up while the chassis was pinned (wheels shoved out of the ground) must
		// not fling the rig when it is let go: start every body at rest
		auto still = [](b2BodyId b) { b2Body_SetLinearVelocity(b, {0, 0}); b2Body_SetAngularVelocity(b, 0); };
		for (auto b : bodies_) still(b); for (auto &w : wheels_) still(w.body); for (auto &p : pistons_) still(p.body);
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
	float pitch = b2Body_GetAngularVelocity(chassis_) * throttle_, tilt_up = ang * throttle_;
	// wheelie control: cut drive torque as the nose comes up, and cut it entirely before the rig can go over
	float wheelie = tilt_up > .55f ? 0.f : (pitch > .35f && tilt_up > .2f) ? .25f : (tilt_up > .35f ? .5f : 1.f);
	// only a real wheelie: while the leading wheel (front going forward, rear in reverse) still touches the ground the
	// rig is climbing a slope, not rearing up, so it keeps its drive (eased off only near a backflip)
	if (wheelie < 1.f && !wheels_.empty() && throttle_ != 0) {
		const WheelRec *lead = nullptr; float best = -1e9f;
		for (auto &w : wheels_) { float lx = parts_[w.part].lx * (throttle_ > 0 ? 1.f : -1.f); if (lx > best) { best = lx; lead = &w; } }
		b2ContactData lc[2]; int nl = lead ? b2Body_GetContactData(lead->body, lc, 2) : 0;
		for (int k = 0; k < nl; k++) {
			b2Vec2 n = lc[k].manifold.normal; if (B2_ID_EQUALS(b2Shape_GetBody(lc[k].shapeIdA), lead->body)) n = b2Neg(n); // ground -> wheel
			// ground under it (not a wall ahead): climbing, so it keeps its drive while the nose is still low; steeper
			// than that it eases off and then cuts out before the rig can go over backwards (1st gear pulls hard)
			if (lc[k].manifold.pointCount > 0 && n.y > .6f) wheelie = tilt_up < .7f ? 1.f : (tilt_up < .9f ? .5f : 0.f);
		}
	}
	bool air = true;
	b2Vec2 up = b2Body_GetWorldVector(chassis_, {0, 1});
	// transfer case (the player's switches): low range trades top speed for torque; 2WD drives only the rear axles
	// (behind the wheels' middle), which then take all the engine's torque, while the front wheels roll free
	const float range_spd = DRV_LOW ? low_spd_ : 1.f, range_tq = DRV_LOW ? low_tq_ : 1.f;
	// top speed from power for weight: the engines' kW against rolling the whole rig (cargo too) on rough ground. A
	// worn-out starter diesel makes a slow truck; better engines and lighter builds make faster ones (14 m/s at most)
	const float mt = std::max(100.f, parts_mass_ + cargo_mass_);
	const float vmax = power_ > 0 ? clampf_(DRV_VMUL * power_ * 1000.f / (mt * 9.8f * std::max(.01f, DRV_ROLL)), DRV_VMIN, std::max(DRV_VMIN, DRV_VMAX)) : DRV_VMAX;
	// the gearbox. Each gear's ratio (top gear 1.0) multiplies the engine's torque at the wheels and divides the road
	// speed its redline gives: 1st pulls three times as hard and tops out at a third of top gear's speed. The engine
	// pulls between idle (28% of redline) and redline, best in the middle; below idle in a high gear it lugs. The
	// automatic shifts up near redline and down when the revs sag; every shift is a short gap in the drive. Reverse
	// uses 1st's ratio.
	// the fitted gearbox (set_transmission): its ratios x the final drive. Top gear x final drive against REF_TOTAL
	// sets top speed (a taller top gear goes faster, a shorter one pulls harder); reverse uses its own ratio
	const int G = (int)gears_.size();
	const float IDLE = clampf_(DRV_IDLE, .05f, .9f);
	if (gear_ < 1 || gear_ > G) gear_ = std::max(1, std::min(G, gear_));
	const float top = gears_.back() * fd_;
	// the throttle as the gearbox sees it: toward the rig's front is forward (a turned-round rig drives west in its gears)
	const float thr_f = throttle_ * facing_;
	const float ratio = (thr_f < 0 ? rev_ratio_ : gears_[gear_ - 1]) * fd_;
	// reverse pulls with its own (low) ratio but runs as fast as 2nd gear: backing up shouldn't be a crawl
	const float spd_ratio = thr_f < 0 ? std::min(ratio, gears_[std::min(1, G - 1)] * fd_) : ratio;
	const float vgear = vmax * REF_TOTAL / top * (top / spd_ratio) * range_spd;   // road speed at redline in this gear and range
	float wspd = 0, wdir = 0; int nw = 0;
	const float tdir = throttle_ < 0 ? -1.f : 1.f;
	for (auto &w : wheels_) {
		const float om = b2Body_GetAngularVelocity(w.body) - b2Body_GetAngularVelocity(chassis_);
		// (at the circle rolling on the ground: a tyre sunk into soft ground rolls on its shrunk one, so its revs
		// are the rig's speed there; at the full radius the engine would read a crawl through tar as redline)
		const float rr = std::max(.15f * w.r, w.r_now);
		wspd += std::fabs(om) * rr; wdir += -om * rr * tdir; nw++;   // (a wheel turning clockwise, -om, drives the rig forward)
	}
	wspd = nw ? wspd / nw : std::fabs(v.x);
	wdir = nw ? wdir / nw : v.x * tdir;
	// the revs from the wheels turning the way the throttle drives them: wheels running the other way (rolling back down
	// a hill, or still rolling forward when you back up) are the engine pulling against them from low revs at full
	// torque, not an over-revving engine to cut off
	float frac = std::max(0.f, wdir) / std::max(.1f, vgear);
	rpm_frac_ = std::max(throttle_ != 0 ? IDLE : 0.f, std::min(1.1f, frac));
	// the automatic shifts on the rig's speed over the ground, not its wheels' (a rig stuck and spinning its wheels
	// mustn't climb the gears), never up while the wheels are slipping, and holds a gear at least 1.2 s
	const b2Vec2 fwd = b2Body_GetWorldVector(chassis_, {1, 0});
	const float gspd = std::fabs(v.x * fwd.x + v.y * fwd.y);
	// (the way the throttle drives: rolling back down a hill reads as standing still, so the automatic drops to 1st)
	const float gdir = (v.x * fwd.x + v.y * fwd.y) * tdir;
	const float gfrac = std::max(0.f, gdir) / std::max(.1f, vgear);
	live_vmax_ = vmax; live_vgear_ = vgear; live_gfrac_ = gfrac;
	const bool slipping = wspd > gspd * DRV_SLIP + .6f || slip_avg_ > .25f;   // the driven tyres' slip ratio (last step) over 0.25
	live_slip_ = wspd - gspd;                    // spinning, not the usual give of sand or mud
	// climbing hard: nose up a steep grade under full throttle with the revs sagging: the automatic drops a gear early
	const bool climbing = thr_f > .8f && fwd.y * (fwd.x >= 0 ? 1.f : -1.f) * tdir > .3f && gfrac < DRV_DOWN * 1.6f;
	if (gear_hold_ > 0) gear_hold_ -= dt;
	if (shift_t_ > 0) shift_t_ -= dt;
	else if (gear_auto_ && thr_f >= 0 && gear_hold_ <= 0) {
		// nose up a grade, it holds its gear until it's really wound out (no hunting 1-2-1 on a climb, each shift a
		// gap in the drive), and in LOW on a grade it doesn't upshift at all: that's what LOW is for
		const bool uphill = fwd.y * (fwd.x >= 0 ? 1.f : -1.f) * tdir > .12f;
		// the same in soft ground: in LOW it pulls through sand, mud, snow or tar in its low gear instead of shifting up,
		// lugging the next one in the drag and dropping back, over and over (each shift a gap in the drive)
		int nsoft = 0, ngnd = 0;
		for (auto &w : wheels_) { if (!w.ground) continue; ngnd++; if (w.ground == SAND || w.ground == MUD || w.ground == SNOW || w.ground == TAR) nsoft++; }
		const bool in_soft = ngnd > 0 && nsoft * 2 >= ngnd;
		const float up_at = (uphill || in_soft) ? (DRV_LOW ? 9.f : .97f) : DRV_UP;
		if (gfrac > up_at && !slipping && gear_ < G) { gear_++; shift_t_ = shift_time_; gear_hold_ = DRV_HOLD_UP; }
		else if (gfrac < .05f && thr_f > .5f && gear_ > 1) { gear_ = 1; shift_t_ = shift_time_ * .85f; gear_hold_ = DRV_HOLD_DOWN; }   // stalled or rolling back: straight to 1st
		else if ((gfrac < DRV_DOWN || climbing) && gear_ > 1) { gear_--; shift_t_ = shift_time_ * .85f; gear_hold_ = DRV_HOLD_DOWN; }
	}
	const float rf = clampf_(frac, IDLE, 1.f);
	// the engine's torque curve: a hump between idle and redline peaking at peak_at_ of redline (diesels near 2/3)
	const float pu = clampf_((peak_at_ - IDLE) / (1.f - IDLE), .1f, .9f), uu = (rf - IDLE) / (1.f - IDLE);
	const float su = uu < pu ? .5f * uu / pu : .5f + .5f * (uu - pu) / (1.f - pu);
	float curve = (1.f - DRV_CURVE) + DRV_CURVE * std::sin((float)M_PI * su);
	if (frac < IDLE && thr_f >= 0 && gear_ > 1) curve *= DRV_LUG + (1.f - DRV_LUG) * frac / IDLE;                     // lugging: too high a gear for the speed
	if (frac > DRV_LIMIT) curve *= clampf_(1.f - (frac - DRV_LIMIT) / std::max(.01f, DRV_LIMIT_W), 0.f, 1.f);         // rev limiter: eases off over the top 20%, so a wheel that spins past redline (low range, 1st) doesn't drop to nothing
	const float gearbox = ratio / REF_TOTAL * curve * (shift_t_ > 0 ? .15f : 1.f);
	wheel_torque_ = (throttle_ != 0 && torque_ > 0 && !brake_) ? std::fabs(throttle_) * torque_ * TUNE_TORQUE * gearbox * wheelie * range_tq : 0.f;
	float slip_sum = 0, grip_sum = 0; int slip_n = 0; int surf_count[6] = {0, 0, 0, 0, 0, 0};
	float wxm = 0; for (auto &w : wheels_) wxm += parts_[w.part].lx; wxm /= n;
	// only the wheels the player connected to the driveline take the drive (the rest roll free); of those, 2WD drives the rear ones
	// (the rear: behind the wheels' middle, the rig's back, which is +x once it has been turned round)
	int nd = 0, ndr = 0; for (auto &w : wheels_) { if (parts_[w.part].nodrive) continue; ndr++; if (DRV_AWD || parts_[w.part].lx * facing_ < wxm * facing_ - 1e-3f) nd++; }
	const bool all_driven = nd == 0 || nd == ndr; if (all_driven) nd = std::max(1, ndr);
	for (auto &w : wheels_) {
		const bool driven = !parts_[w.part].nodrive && (all_driven || DRV_AWD || parts_[w.part].lx * facing_ < wxm * facing_ - 1e-3f);
		if (brake_) { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * 1.5f + 300); }
		else if (throttle_ != 0 && torque_ > 0 && !driven) { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, 2.f); }   // rolls free
		else if (throttle_ != 0 && torque_ > 0) {
			// high range lugs in soft ground (the engine can't keep its revs up in sand, mud, snow or tar): low range is
			// what pulls a rig through it
			const bool soft = w.ground == SAND || w.ground == MUD || w.ground == SNOW || w.ground == TAR;
			const float bog = (!DRV_LOW && soft) ? DRV_BOG * (w.ground == TAR ? .7f : 1.f) : 1.f, bog_spd = 1.f;   // (tar clings hardest: HIGH has least to turn a tyre through it)
			// high range in soft ground: the wheels outrun their grip, spin, dig in and throw it
			// LOW is a crawler: the wheels may only run a little ahead of the rig over the ground, so a climb keeps the
			// tread's static grip and creeps up on full torque instead of spinning it away
			const float crawl = DRV_LOW ? std::min(vgear, std::max(0.f, gdir) * 1.2f + .7f) : vgear;
			// the speeds and the pull are at the tread where it meets the ground: a tyre sunk into soft ground rolls on
			// its shrunk circle. (On the full radius a sunk tyre was geared down by the sink: LOW hit its rev limiter at a
			// walking pace in tar, and HIGH, its revs to spare, went faster through it)
			const float roll_r = std::max(.15f * w.r, w.r_now);
			b2WheelJoint_SetMotorSpeed(w.joint, -throttle_ * crawl * bog_spd / roll_r);
			b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ * TUNE_TORQUE / nd * gearbox * wheelie * range_tq * bog * (roll_r / w.r));
		}
		else { b2WheelJoint_SetMotorSpeed(w.joint, 0); b2WheelJoint_SetMaxMotorTorque(w.joint, torque_ / n * DRV_COAST + 40); }
		b2ContactData cd[4]; int ncd_all = b2Body_GetContactData(w.body, cd, 4); if (ncd_all > 0) air = false;
		// soft ground works only where the tyre touches the terrain itself (a plank or a camp box over mud is firm)
		int ncd = 0;
		for (int ci = 0; ci < ncd_all; ci++)
			if (b2Shape_GetUserData(cd[ci].shapeIdA) == Terrain::GROUND_TAG || b2Shape_GetUserData(cd[ci].shapeIdB) == Terrain::GROUND_TAG) ncd++;
		// soft ground (MudRunner-style): a tyre on mud, sand, snow or wet soil presses the ground's cells down under it,
		// so the rut is real ground, drawn and collided with, and stays when the rig has gone. How deep: by the ground,
		// its wetness and the rain, the load on the tyre and its flotation (balloons and tracks spread it), deeper where
		// the ground is already churned up and where a spinning wheel digs itself in, down to the firm ground under the
		// soft (or a cap). How fast: at most so much a second, so a rig with momentum skims and one crawling sinks in.
		// Tar is a liquid: the tyre sinks into it (its collision circle shrinks) instead
		{
			b2Vec2 wp0 = b2Body_GetPosition(w.body);
			float target = 0;
			w.ground = 0;
			if (ncd > 0) {
				float foot = w.r - w.sink + CELL * .5f;
				int gm = terrain_.mat_at_point(wp0.x, wp0.y - foot);
				if (!gm) gm = terrain_.mat_at_point(wp0.x, wp0.y - foot - CELL);
				w.ground = gm;
				float wet = terrain_.wetness(wp0.x), soak = terrain_.weather_wet_;
				b2Vec2 wv0 = b2Body_GetLinearVelocity(w.body);
				float slip = std::fabs(b2Body_GetAngularVelocity(w.body) * w.r + wv0.x);   // (the full radius: the mud's grip, clods and drag are tuned on it)
				float dig = std::min(slip / 5.f, 1.f);
				dig *= clampf_((1.f - parts_[w.part].sink_res) / .6f, .2f, 1.6f);   // a tread made for soft ground digs itself in less
				float load = clampf_(mass / n / 600.f, .6f, 1.5f) * parts_[w.part].flotation;
				// tar takes a tyre in by its own weight, and deeper the more it spins (at the tread where it meets the
				// tar, its shrunk circle): HIGH range spinning in a pit digs itself down, LOW crawling stays nearer the top
				if (gm == TAR) {
					const float cslip = std::fabs(b2Body_GetAngularVelocity(w.body) * w.r_now + wv0.x);
					const float cdig = std::min(cslip / 3.f, 1.f) * clampf_((1.f - parts_[w.part].sink_res) / .6f, .2f, 1.6f);
					target = std::min((.47f + .5f * cdig) * load, w.r * .9f);
				}
				if (Terrain::mat_deform(gm)) {
					float churn = terrain_.churn_at(wp0.x);
					float depth = 0, cap = 0, rate = 0, ch = 0;
					switch (gm) {
						case MUD: depth = .22f + .3f * wet + .12f * soak + .3f * dig; depth *= 1.f + 1.f * churn; cap = .85f; rate = .9f; ch = 1.f; break;
						case SNOW: depth = .18f + .08f * (1 - wet) + .16f * dig; depth *= 1.f + .5f * churn; cap = .5f; rate = .7f; ch = .7f; break;
						case SAND: depth = .08f + .09f * (1 - wet) - .03f * soak + .18f * dig; depth *= 1.f + .4f * churn; cap = .4f; rate = .5f; ch = .5f; break;
						case CLAY: depth = .06f * wet + .05f * soak + .05f * dig * wet; depth *= 1.f + .6f * churn; cap = .18f; rate = .3f; ch = .6f; break;
						default: depth = .04f * wet + .05f * soak + .04f * dig * wet; depth *= 1.f + .5f * churn; cap = .14f; rate = .3f; ch = .5f; break;   // topsoil, dirt
					}
					depth = std::min(std::max(0.f, depth) * load, std::min(cap, w.r * .55f));
					// and the tyre clips into the churned top of it: the collision circle shrinks by this much, and the
					// drawn mud (soft_pile.gd) covers the tread below the ground line, the way a tyre sits in mud
					switch (gm) {
						case MUD: target = .22f + .12f * wet + .06f * soak + .08f * dig; break;
						case SNOW: target = .15f + .05f * dig; break;
						case SAND: target = .08f + .05f * dig; break;
						default: target = .03f * wet + .03f * soak; break;
					}
					target = std::min(target * load * mud_clip_, w.r * .5f);
					w.press_t += dt;
					const float every = .1f;
					if (w.press_t >= every) {
						bool working = std::fabs(wv0.x) > .25f || slip > .6f;
						float ahead = std::fabs(wv0.x) > .1f ? (wv0.x > 0 ? 1.f : -1.f) : (throttle_ != 0 ? (throttle_ > 0 ? 1.f : -1.f) * (fwd.x >= 0 ? 1.f : -1.f) : 0.f);
						w.rut = terrain_.press(wp0.x, wp0.y, w.r, depth, rate * w.press_t, working ? ch * (.025f + .1f * dig) * std::min(1.f, w.press_t / every) : 0.f, ahead);
						w.press_t = 0;
					}
				} else w.rut = 0;
				// a wheel spinning in soft ground throws it: the tread takes lumps off the top of the ground under it and
				// lets go of them at the back of the tyre, at the tread's own speed there (back and up when it drives
				// forward). Real ground: what flies is gone from the rut, and lands where it lands (clods_substep)
				const float wspin = b2Body_GetAngularVelocity(w.body);
				const float thresh = gm == MUD ? .9f : gm == SNOW || gm == SAND ? 1.4f : 2.5f;
				if (Terrain::mat_deform(gm) && slip > thresh && clods_.size() < 160) {
					float rate = (gm == MUD ? 9.f : gm == SNOW || gm == SAND ? 6.f : 2.5f * (.3f + wet)) * std::min(slip - thresh, 8.f);
					w.fling += dt * rate;
					while (w.fling >= 1.f && clods_.size() < 160) {
						w.fling -= 1.f;
						auto rnd = [&]() { clod_rng_ = clod_rng_ * 1664525u + 1013904223u; return (clod_rng_ >> 8) / 16777216.f; };
						float cells = .1f + .14f * rnd();
						int cm = terrain_.scoop(wp0.x + (rnd() - .5f) * w.r * .6f, wp0.y, cells);
						if (!cm) continue;
						float sgn = wspin < 0 ? -1.f : 1.f;
						float a = -(float)M_PI * .5f + sgn * (.55f + .5f * rnd());     // where on the tread it lets go
						b2Vec2 rel = {std::cos(a) * w.r * 1.04f, std::sin(a) * w.r * 1.04f};
						b2Vec2 vel = b2Add(wv0, {-wspin * rel.y, wspin * rel.x});
						vel = b2MulSV(.55f + .35f * rnd(), vel);
						vel.y += .5f + rnd();
						spawn_clod(b2Add(wp0, rel), vel, cells, cm);
					}
				} else w.fling = 0;
			} else w.rut = 0;
			// ease toward it: settle in over a second or so, spring back fast once off the ground
			w.sink += (target - w.sink) * std::min(1.f, dt * (target < w.sink && ncd == 0 ? 8.f : 2.5f));
			float want = w.r - w.sink;
			// resizing the circle drops all its contacts (Box2D resets the proxy): only in 2 cm steps, not every few mm
			// (off soft ground it eases back out in fine steps, so a tyre doesn't ride low on hard road, then pop)
			if (std::fabs(want - w.r_now) > (target <= 0.f ? .004f : .02f) || (want >= w.r - 1e-4f && w.r_now < w.r - 1e-4f)) { b2Circle c{{0, 0}, want}; b2Shape_SetCircle(w.shape, &c); w.r_now = want; }
			// lake ice takes so much: a heavy wheel strains it (most when standing), and past its limit the ice breaks
			if (w.ground == ICE) {
				float load = mass / n, over = std::max(0.f, load - 750.f) / 750.f;
				float spd = std::fabs(b2Body_GetLinearVelocity(w.body).x);
				w.ice += dt * over * (spd < 2.f ? 1.f : .35f);
				if (w.ice > 2.5f) {
					w.ice = 0;
					b2Vec2 c = b2Body_GetPosition(w.body);
					for (float d = .2f; d < 1.2f; d += .3f) terrain_.dig(c.x, c.y - w.r - d, w.r * 1.3f + .4f, 99.f, 99.f);
					Dictionary ev; ev["kind"] = "ice_crack"; ev["part"] = w.part; ev["point"] = Vector2(c.x, c.y - w.r); impacts_.push_back(ev);
				}
			} else w.ice = std::max(0.f, w.ice - dt);
			// spiked tyres bite into snow and gravel: more grip there (the tyre's own friction, set each step)
			{
				const PartRec &wpr = parts_[w.part];
				float fr = wpr.grip * TUNE_GRIP;
				// the tread's grip on this surface, against its grip on dirt (what its catalog grip is): road tyres bite
				// hard ground and slide in mud, mud tyres the other way, paddles and spikes take snow
				const int sf = surf_of(w.ground);
				fr *= wpr.tread[sf] / std::max(.05f, wpr.tread[1]);
				// slip ratio: the tread's speed against the ground's under it (+ spinning forward, - locked or dragged)
				{
					b2Vec2 wv = b2Body_GetLinearVelocity(w.body);
					// (at the circle that's rolling on the ground: a tyre sunk into soft ground rolls on its shrunk one)
					float vw = -(b2Body_GetAngularVelocity(w.body) - b2Body_GetAngularVelocity(chassis_)) * w.r_now;
					float vg = wv.x * fwd.x + wv.y * fwd.y;
					float sr = ncd_all > 0 ? (vw - vg) / std::max(std::max(std::fabs(vw), std::fabs(vg)), .1f) : 0.f;
					w.slip += (sr - w.slip) * std::min(1.f, dt * 10.f);
				}
				// fighting through mud, tar or snow: a driven tyre spinning in it now and then bites (a lug finds firmer
				// stuff, the rut's edge, a buried stone) and the rig bucks: a kick up and on at that wheel, at random, harder
				// the deeper it's sunk and the more it has been spinning, and hardest just as a spinning tyre catches its grip
				{
					const bool fight = ncd > 0 && throttle_ != 0 && !brake_ && torque_ > 0 && !wpr.nodrive && (w.ground == MUD || w.ground == TAR || w.ground == SNOW);
					const float sa0 = std::fabs(w.slip);
					w.slip_peak = std::max(sa0, w.slip_peak - dt * .8f);
					w.lurch -= dt;
					if (fight) {
						auto rnd = [&]() { clod_rng_ = clod_rng_ * 1664525u + 1013904223u; return (clod_rng_ >> 8) / 16777216.f; };
						const bool caught = w.slip_peak > .35f && sa0 < .18f;          // was spinning, now it has hold
						// (crawling through it deep, not spinning, it still heaves now and then, more gently)
						const float deep = clampf_((w.sink + w.rut) / std::max(.1f, w.r), 0.f, 1.f);
						const float work = std::max(clampf_((w.slip_peak - .08f) / .4f, 0.f, 1.f), .4f * clampf_((deep - .25f) / .4f, 0.f, 1.f)) * std::fabs(throttle_);
						if (w.lurch <= 0 && (caught || (work > .05f && rnd() < dt * (.6f + 2.2f * work)))) {
							const float kick = LURCH * (caught ? 1.f : .45f + .55f * work) * (.5f + .9f * deep) * (.55f + .9f * rnd());
							const float share = std::max(100.f, mass) / n;
							b2Vec2 wp = b2Body_GetPosition(w.body), mnt = b2Body_GetWorldPoint(chassis_, {wpr.lx, wpr.ly});
							b2Vec2 imp = b2Add(b2MulSV(share * kick, up), b2MulSV(share * kick * (rnd() * .9f - .25f) * (throttle_ > 0 ? 1.f : -1.f), fwd));
							b2Body_ApplyLinearImpulse(chassis_, imp, mnt, true);
							b2Body_ApplyLinearImpulse(w.body, b2MulSV(.35f * share * kick, up), wp, true);   // and the tyre itself hops in its rut
							w.lurch = .25f + .9f * rnd();
							w.slip_peak *= .5f;
						}
					}
				}
				// spinning (or sliding) past a quarter, the tread lets go: what's left is its kinetic grip
				const float sa = std::fabs(w.slip);
				if (sa > .25f) fr *= 1.f - (1.f - wpr.kinetic) * std::min(1.f, (sa - .25f) / .25f);
				if (Terrain::mat_deform(w.ground)) fr *= 1.f - (w.ground == MUD ? .4f : .2f) * terrain_.churn_at(b2Body_GetPosition(w.body).x);   // churned ground is slick
				if (std::fabs(fr - w.fric_now) > .01f) { b2Shape_SetFriction(w.shape, fr); w.fric_now = fr; }
				w.mu = ncd_all > 0 ? std::sqrt(std::max(0.f, fr) * (w.ground ? mat_friction(w.ground) : .9f)) : 0.f;   // Box2D mixes the two frictions this way
				if (ncd_all > 0 && !wpr.nodrive) { slip_sum += w.slip; grip_sum += w.mu; slip_n++; surf_count[sf]++; }
			}
			// rolling drag: soft ground clings to the tyre, more the deeper it has sunk
			float k = (w.ground == TAR ? 1.f : w.ground == MUD ? DRV_MUD_DRAG : w.ground == SNOW ? .1f : w.ground == SAND ? .08f : 0.f) * (.5f + .5f * parts_[w.part].flotation);
			if (w.ground == TOPSOIL || w.ground == DIRT || w.ground == CLAY) k = .3f * std::max(0.f, terrain_.wetness(wp0.x) - .35f);   // soaked fields drag
			if (k > 0) {
				b2Vec2 wv = b2Body_GetLinearVelocity(w.body);
				b2Body_ApplyForceToCenter(w.body, {-wv.x * k * (mass / n) * (.35f + (w.ground == TAR ? w.sink / .12f : w.sink / .4f) + w.rut / 1.2f), 0.f}, true);
			}
		}
		// a swinging arm's coilover: the same spring and damper, worked out as the wheel feels them (wheel travel up from
		// ride height, its speed), pushing the shock's two mounts apart along the shock by the motion ratio
		if (w.pre > 0 && w.has_arm) {
			b2BodyId host = b2Joint_GetBodyA(w.pivot);
			b2Vec2 T = b2Body_GetWorldPoint(host, w.top), Lw = b2Body_GetWorldPoint(w.arm, w.low), d = b2Sub(T, Lw);
			float L = b2Length(d);
			if (L > 1e-4f) {
				b2Vec2 u = b2MulSV(1.f / L, d);
				float Ld = b2Dot(b2Sub(b2Body_GetWorldPointVelocity(host, T), b2Body_GetWorldPointVelocity(w.arm, Lw)), u);
				float x = (w.L0 - L) / w.mr + SUSP_RIDE, vx = -Ld / w.mr;
				float load = w.pre * TUNE_GRAVITY, A = SUSP_RISE * w.k / std::max(1.f, load * (1.f - SUSP_PRELOAD));
				float Fs = load * (SUSP_PRELOAD + (1.f - SUSP_PRELOAD) * std::exp(clampf_(A * (x - (SUSP_RIDE - RIG_LIFT)), -30.f, 5.f)));
				float c_raw = w.c * (vx < 0 ? .25f : SUSP_BUMP);
				float c_eff = c_raw / std::max(1.f, c_raw * dt / std::max(1.f, b2Body_GetMass(w.body) + b2Body_GetMass(w.arm)));
				float F = clampf_(Fs + c_eff * vx, -load * 2.f, load * 40.f) / w.mr;
				b2Body_ApplyForce(host, b2MulSV(F, u), T, true);
				b2Body_ApplyForce(w.arm, b2MulSV(-F, u), Lw, true);
			}
		}
		// coil-over: spring (rising rate, preloaded) and damper between the wheel and its host, along the strut
		else if (w.pre > 0) {
			const PartRec &wp0 = parts_[w.part];
			b2BodyId host = b2Joint_GetBodyA(w.joint);
			b2Vec2 hup = b2RotateVector(b2Body_GetRotation(host), {0, 1}), wpos = b2Body_GetPosition(w.body);
			b2Vec2 m0 = b2Body_GetWorldPoint(host, {wp0.lx, wp0.ly});
			float x = b2Dot(b2Sub(wpos, m0), hup);                                          // + = compressed (wheel up)
			float vx = b2Dot(b2Sub(b2Body_GetLinearVelocity(w.body), b2Body_GetWorldPointVelocity(host, wpos)), hup);
			// SUSP_RISE < 1 softens the rising rate, so a heavy landing uses the travel down to the bump stop
			float load = w.pre * TUNE_GRAVITY, A = SUSP_RISE * w.k / std::max(1.f, load * (1.f - SUSP_PRELOAD));
			float Fs = load * (SUSP_PRELOAD + (1.f - SUSP_PRELOAD) * std::exp(clampf_(A * (x - (SUSP_RIDE - RIG_LIFT)), -30.f, 5.f)));
			// asymmetric damper: firm in bump, light in rebound, so a wheel that loses the ground drops to meet it fast
			// the damper force is held over the step (explicit): past c = m/dt it overshoots and chatters, so only
			// there is it scaled back (c / (c dt / m)): every ordinary setting is exactly as before
			float c_raw = w.c * (vx < 0 ? .25f : SUSP_BUMP);
			float c_eff = c_raw / std::max(1.f, c_raw * dt / std::max(1.f, b2Body_GetMass(w.body)));
			float F = clampf_(Fs + c_eff * vx, -load * 2.f, load * 40.f);
			b2Body_ApplyForce(host, b2MulSV(F, hup), wpos, true);
			b2Body_ApplyForceToCenter(w.body, b2MulSV(-F, hup), true);
		}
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
	// telemetry for the gauges and the automatic: the driven tyres on the ground, their mean slip ratio and grip,
	// and the surface most of them are on
	slip_avg_ = slip_n ? slip_sum / slip_n : 0.f; grip_avg_ = slip_n ? grip_sum / slip_n : 0.f;
	surf_now_ = -1; for (int k = 0, best = 0; k < 6; k++) if (surf_count[k] > best) { best = surf_count[k]; surf_now_ = k; }
	if (tilt_ != 0) b2Body_ApplyTorque(chassis_, tilt_ * I * 5, true);
	if (wind_ != 0) b2Body_ApplyForceToCenter(chassis_, {wind_ * mass, 0.f}, true);   // weather: a blizzard leans on the rig
	bool winged = false; for (auto &q : parts_) if (q.wing_area > 0) winged = true;
	// only a light hand in the air: the rig keeps the pitch the ramp gave it and lands nose or tail first, heavily
	if (air && !rotor_on_ && !winged) b2Body_ApplyTorque(chassis_, -ang * I * .5f - b2Body_GetAngularVelocity(chassis_) * I * .15f, true);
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

// ---------------- walker legs ----------------
// a leg is a sprung strut under its hip joint: a ray finds the ground below the hip, a spring holds the hip about
// 0.8 of the leg's length above it, and a planted foot drives the rig toward the walking speed the joint can swing
// (its torque over the leg's length, capped by the foot's grip), or holds it still. Planted legs also keep the body
// level. The stepping gait itself is drawn by the view, from the hip and ground points reported here.
static constexpr float LEG_STRIDE_ANGLE = .5f; // radians the leg sweeps per step
void IronSim::legs_substep(float dt) {
	legs_planted_ = false; if (legs_.empty()) return;
	float M = b2Body_GetMass(chassis_); for (size_t k = 1; k < bodies_.size(); k++) M += b2Body_GetMass(bodies_[k]); for (auto &w : wheels_) M += b2Body_GetMass(w.body);
	const float g = TUNE_GRAVITY, share = M / legs_.size();
	int planted = 0;
	for (auto &L : legs_) {
		const PartRec &p = parts_[L.part]; b2BodyId pb = body_of(L.part);
		b2Vec2 hip = b2Body_GetWorldPoint(pb, {p.lx, p.ly}); float fr, reach = L.len * 1.3f;
		L.hit = ray_down(hip, reach, CAT_TERRAIN | CAT_LOOSE, fr); L.load = 0;
		if (!L.hit) continue;
		float d = fr * reach; L.ground = {hip.x, hip.y - d};
		if (d > L.len * 1.05f) continue;
		planted++;
		b2Vec2 v = b2Body_GetWorldPointVelocity(pb, hip);
		float k = share * g / (.2f * L.len), c = 2 * share * std::sqrt(k / share) * .7f;
		float F = clampf_(k * (L.len - d) - c * v.y, 0, share * g * 3); L.load = F;
		float vmax = p.leg_speed * L.len * LEG_STRIDE_ANGLE * 1.6f, want = brake_ ? 0.f : throttle_ * vmax;
		float Fmax = std::min(p.leg_torque / L.len * 1.5f, p.leg_grip * std::max(F, share * g * .5f) * 1.2f);
		float Fx = clampf_((want - v.x) * share * 5, -Fmax, Fmax);
		b2Body_ApplyForce(pb, {Fx, F}, hip, true);
	}
	if (planted > 0) {
		legs_planted_ = true;
		float ang = b2Rot_GetAngle(b2Body_GetRotation(chassis_)), I = b2Body_GetRotationalInertia(chassis_);
		b2Body_ApplyTorque(chassis_, (-ang * 6 - b2Body_GetAngularVelocity(chassis_) * 2.5f) * I * std::min(1.f, planted * .5f), true);
	}
	(void)dt;
}

// ---------------- water ----------------
// every part below a lake's surface is pushed up by the water it displaces (its own displacement for floats, else
// a share of its area) and slowed by drag at its own position, so a lopsided hull lists and rolls back; screws
// and paddle wheels push along the hull while they are in the water, and powered road wheels paddle weakly
static constexpr float GEN_DISP = 220.f, WHEEL_DISP = 350.f, DRAG_LIN_X = 40.f, DRAG_LIN_Y = 250.f, DRAG_QUAD = 24.f;
static inline float sub_frac(float level, float cy, float e) { return clampf_((level - (cy - e)) / (2 * e), 0, 1); }
static void water_drag(b2BodyId b, b2Vec2 at, float frac, float L) {
	b2Vec2 v = b2Body_GetWorldPointVelocity(b, at); float sp = b2Length(v), k = frac * L;
	b2Body_ApplyForce(b, {-k * (DRAG_LIN_X + DRAG_QUAD * sp) * v.x, -k * (DRAG_LIN_Y + DRAG_QUAD * sp) * v.y}, at, true);
}
void IronSim::water_substep(float dt) {
	water_buoy_ = 0; water_frac_ = 0; afloat_ = false;
	b2Vec2 cp = b2Body_GetPosition(chassis_);
	const Terrain::Lake *lake = terrain_.lake_at(cp.x);
	if (!lake) { // a long rig can still dip an end into the water
		bool any = false; for (auto &p : parts_) { b2Vec2 q = b2Body_GetWorldPoint(chassis_, {p.lx, p.ly}); if (terrain_.lake_at(q.x)) { lake = terrain_.lake_at(q.x); any = true; break; } }
		if (!any) return;
	}
	const float level = lake->level, g = TUNE_GRAVITY;
	if (cp.y - 6 > level) return;
	float total_disp = 0, weight = b2Body_GetMass(chassis_); for (size_t k = 1; k < bodies_.size(); k++) weight += b2Body_GetMass(bodies_[k]);
	int n = std::max<int>(1, wheels_.size()); bool grounded = false; float rudder = 0;
	b2Vec2 fwd = b2Body_GetWorldVector(chassis_, {1, 0});
	for (size_t i = 0; i < parts_.size(); i++) {
		const PartRec &p = parts_[i]; if (p.wheel_r > 0) continue;
		b2BodyId pb = body_of((int)i); b2Vec2 c = b2Body_GetWorldPoint(pb, {p.lx, p.ly});
		if (c.x < lake->fx0 || c.x > lake->fx1) continue;
		b2Rot q = b2Body_GetRotation(pb); float e = std::fabs(p.hw * q.s) + std::fabs(p.hh * q.c);
		float disp0 = p.disp >= 0 ? p.disp : p.area * GEN_DISP, disp = disp0; total_disp += disp0;
		if (p.ballast && ballast_ > 0) {
			// a flooded tank loses its air and takes on water: lift gone, weight added, so the rig can dive
			disp *= 1 - ballast_ * .9f;
			b2Body_ApplyForce(pb, {0, -disp0 * ballast_ * g * .6f}, c, true);
		}
		float f = sub_frac(level, c.y, e); if (f <= 0) continue;
		float top = std::min(level, c.y + e), bot = c.y - e;
		b2Body_ApplyForce(pb, {0, disp * g * f}, {c.x, (top + bot) * .5f}, true);
		water_buoy_ += disp * g * f; water_frac_ += disp * f;
		water_drag(pb, c, f, 2 * (p.hw + p.hh) * (p.water_thrust > 0 ? .35f : 1.f)); // drives are open frames
		if (p.water_thrust > 0 && throttle_ != 0 && f > .15f && (!p.shaft || torque_ > 0)) {
			b2Vec2 d = b2Body_GetWorldVector(pb, {1, 0});
			b2Body_ApplyForce(pb, b2MulSV(throttle_ * p.water_thrust * std::min(1.f, f * 1.5f), d), c, true);
		}
		if (p.rudder > 0 && f > .2f) rudder += p.rudder;
	}
	for (auto &w : wheels_) {
		b2Vec2 c = b2Body_GetPosition(w.body); if (c.x < lake->fx0 || c.x > lake->fx1) { total_disp += (float)M_PI * w.r * w.r * WHEEL_DISP; continue; }
		float disp = (float)M_PI * w.r * w.r * WHEEL_DISP; total_disp += disp;
		b2ContactData cd[2]; if (b2Body_GetContactData(w.body, cd, 2) > 0) grounded = true;
		float f = sub_frac(level, c.y, w.r); if (f <= 0) continue;
		b2Body_ApplyForceToCenter(w.body, {0, disp * g * f}, true);
		water_buoy_ += disp * g * f; water_frac_ += disp * f;
		water_drag(w.body, c, f, 4 * w.r);
		if (throttle_ != 0 && torque_ > 0 && f > .3f) b2Body_ApplyForceToCenter(w.body, b2MulSV(throttle_ * std::min(1500.f, torque_ / n / w.r * .1f), fwd), true);
	}
	water_frac_ = total_disp > 0 ? water_frac_ / total_disp : 0;
	afloat_ = !grounded && water_buoy_ > weight * g * .3f;
	// a floating hull settles toward level (a side view has no beam to roll on); rudders hold it level harder
	if (afloat_) {
		float ang = b2Rot_GetAngle(b2Body_GetRotation(chassis_)), I = b2Body_GetRotationalInertia(chassis_);
		float k = 1.f + clampf_(rudder, 0, 3);
		b2Body_ApplyTorque(chassis_, k * (-ang * 3.5f - b2Body_GetAngularVelocity(chassis_) * 1.6f) * I, true);
	}
	(void)dt;
}
Array IronSim::lakes_between(float x0, float x1) const {
	Array out;
	for (long s = (long)std::floor(x0 / Terrain::LAKE_SLOT); s <= (long)std::floor(x1 / Terrain::LAKE_SLOT); s++) {
		const Terrain::Lake &L = terrain_.lake_in_slot(s); if (!L.ok) continue;
		Dictionary d; d["x0"] = L.x0; d["x1"] = L.x1; d["level"] = L.level; d["depth"] = L.depth; d["bottom"] = L.level - L.depth - .6f; d["fx0"] = L.fx0; d["fx1"] = L.fx1; d["rev"] = L.rev; d["frozen"] = L.frozen;
		out.push_back(d);
	}
	return out;
}

void IronSim::player_substep(float dt) {
	b2Vec2 p = b2Body_GetPosition(player_), v = b2Body_GetLinearVelocity(player_);
	p_grounded_ = false; float fr;
	for (float ox : {-P_HW * .8f, 0.f, P_HW * .8f}) if (ray_down({p.x + ox, p.y - P_HH + .08f}, .25f, CAT_TERRAIN | CAT_VEHICLE, fr)) p_grounded_ = true;
	p_jump_cool_ -= dt;
	float vx = v.x + (p_move_ * 5.2f - v.x) * (p_grounded_ ? .35f : .1f), vy = v.y;
	float wl = terrain_.water_level(p.x); p_swim_ = !p_climb_on_ && p.y < wl;
	if (p_swim_) {
		// swimming: float with the head out, paddle slowly, kick up with jump to climb out onto a bank
		vx = v.x + (p_move_ * 2.6f - v.x) * .2f;
		float want = p_jump_ ? 3.4f : clampf_((wl - .2f - p.y) * 2.5f, -1.5f, 1.5f);
		vy = v.y + (want - v.y) * .2f; p_jet_fuel_ = std::min(1.4f, p_jet_fuel_ + dt * .9f);
		b2Body_SetLinearVelocity(player_, {vx, vy}); return;
	}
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
	{ static int flood_tick = 0; if (++flood_tick % 15 == 0) terrain_.flush_floods(); } // flood fills are cheap but not free
	accum_ += std::min(dt, 0.1);
	while (accum_ >= FIXED_DT) {
		accum_ -= FIXED_DT;
		if (has_vehicle_ && !jacked_) { vehicle_substep((float)FIXED_DT); legs_substep((float)FIXED_DT); water_substep((float)FIXED_DT); }
		if (has_player_) player_substep((float)FIXED_DT);
		for (auto &r : raiders_) raider_substep(r);
		if (has_drone_) drone_substep();
		clods_substep((float)FIXED_DT);
		b2World_Step(world_, (float)FIXED_DT, 4);
		guard_nan();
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
		if (j.kind == J_HINGE || j.kind == J_ROTATOR || j.kind == J_PIVOT) jd["angle"] = b2RevoluteJoint_GetAngle(j.id);
		if (j.kind == J_ROPE || j.kind == J_SPRING) { b2Vec2 a = b2Body_GetWorldPoint(body_of(j.part), {parts_[j.part].lx, parts_[j.part].ly}), b = b2Body_GetWorldPoint(bodies_[parts_[j.part].jchild], parts_[j.part].janchor); jd["a"] = Vector2(a.x, a.y); jd["b"] = Vector2(b.x, b.y); }
		jl.push_back(jd); }
	d["joints"] = jl;
	{ PackedVector3Array cl; PackedByteArray cm;
	  PackedInt32Array ci; PackedFloat32Array ca; PackedVector2Array cv;
	  for (auto &k : clods_) { b2Vec2 p = b2Body_GetPosition(k.body), v = b2Body_GetLinearVelocity(k.body); cl.push_back(Vector3(p.x, p.y, k.r)); cm.push_back((uint8_t)k.mat);
		ci.push_back((int)k.id); ca.push_back(b2Rot_GetAngle(b2Body_GetRotation(k.body))); cv.push_back(Vector2(v.x, v.y)); }
	  d["clods"] = cl; d["clod_mats"] = cm; d["clod_ids"] = ci; d["clod_angles"] = ca; d["clod_vels"] = cv; }
	Array wl;
	for (auto &w : wheels_) {
		b2Vec2 wp = b2Body_GetPosition(w.body); float wm = b2Body_GetMass(w.body); mass += wm; cx += wp.x * wm; cy += wp.y * wm;
		b2Vec2 mount = b2Body_GetWorldPoint(body_of(w.part), {parts_[w.part].lx, parts_[w.part].ly + .35f});
		Dictionary wd; wd["pos"] = Vector2(wp.x, wp.y); wd["angle"] = b2Rot_GetAngle(b2Body_GetRotation(w.body)); wd["r"] = w.r; wd["sink"] = w.sink + w.rut; wd["rut"] = w.rut; wd["clip"] = w.r - w.r_now; /* the collider's own sink (it moves in steps) */ wd["spin"] = b2Body_GetAngularVelocity(w.body) * w.r + b2Body_GetLinearVelocity(w.body).x; wd["ground"] = w.ground ? String(mat_info(w.ground).name.c_str()) : String(); wd["slip_ratio"] = w.slip; wd["slipping"] = std::fabs(w.slip) > .25f; wd["slip_k"] = clampf_((std::fabs(w.slip) - .1f) / .5f, 0.f, 1.f); wd["mu"] = w.mu; wd["surface"] = String(SURF_NAME[surf_of(w.ground)]); wd["sink_offset"] = w.sink + w.rut; wd["part"] = w.part; wd["mount"] = Vector2(mount.x, mount.y);
		// ground contact, for the loaded-tyre look: the average contact normal pointing away from the wheel (zero when
		// it touches nothing; speculative points more than 1 cm apart don't count)
		{ b2ContactData cdw[4]; int nc = b2Body_GetContactData(w.body, cdw, 4); b2Vec2 sum = {0, 0}; int np = 0;
		  for (int ci = 0; ci < nc; ci++) {
			  bool touching = false;
			  for (int k = 0; k < cdw[ci].manifold.pointCount; k++) if (cdw[ci].manifold.points[k].separation < .01f) touching = true;
			  if (!touching) continue;
			  bool wheel_is_a = B2_ID_EQUALS(b2Shape_GetBody(cdw[ci].shapeIdA), w.body);
			  sum = b2Add(sum, wheel_is_a ? cdw[ci].manifold.normal : b2Neg(cdw[ci].manifold.normal)); np++;
		  }
		  b2Vec2 cdir = np > 0 ? b2Normalize(sum) : b2Vec2{0, 0};
		  wd["contact"] = np > 0; wd["contact_dir"] = Vector2(cdir.x, cdir.y); }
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
	d["wheels"] = wl; d["pistons"] = pl; d["winches"] = wn; d["mass"] = mass; d["com"] = mass > 1e-6f ? Vector2(cx / mass, cy / mass) : Vector2(c.x, c.y); /* no mass: the chassis point, never NaN */ d["torque"] = torque_; d["jacked"] = jacked_;
	Array ll;
	for (auto &L : legs_) { const PartRec &q = parts_[L.part]; b2Vec2 h = b2Body_GetWorldPoint(body_of(L.part), {q.lx, q.ly});
		Dictionary ld; ld["part"] = L.part; ld["hip"] = Vector2(h.x, h.y); ld["len"] = L.len; ld["hit"] = L.hit; ld["ground"] = Vector2(L.ground.x, L.ground.y); ld["load"] = L.load; ll.push_back(ld); }
	d["legs"] = ll;
	d["afloat"] = afloat_; d["submerged"] = water_frac_; d["water_level"] = terrain_.water_level(p.x);
	d["airborne"] = !afloat_ && !legs_planted_;
	for (auto &w : wheels_) { b2ContactData cd[2]; if (b2Body_GetContactData(w.body, cd, 2) > 0) d["airborne"] = false; }
	return d;
}

static inline bool fin2(b2Vec2 v) { return std::isfinite(v.x) && std::isfinite(v.y); }
static inline bool finxf(b2BodyId b) { b2Transform t = b2Body_GetTransform(b); return fin2(t.p) && std::isfinite(t.q.c) && std::isfinite(t.q.s) && fin2(b2Body_GetLinearVelocity(b)) && std::isfinite(b2Body_GetAngularVelocity(b)); }
void IronSim::guard_nan() {
	// strays first (a NaN body touching the rig would poison it again): clods, loose loads, raider buggies
	for (size_t i = 0; i < clods_.size();) {
		if (!finxf(clods_[i].body)) { if (glitch_.is_empty()) glitch_ = "a thrown clod"; b2DestroyBody(clods_[i].body); clods_[i] = clods_.back(); clods_.pop_back(); continue; }
		i++;
	}
	std::vector<int> bad_loose;
	for (auto &kv : loose_) if (b2Body_IsValid(kv.second) && !finxf(kv.second)) bad_loose.push_back(kv.first);
	for (int id : bad_loose) { if (glitch_.is_empty()) glitch_ = "a loose load"; remove_loose(id); }
	std::vector<int> bad_r;
	for (auto &r : raiders_) if (!finxf(r.chassis) || !finxf(r.wheel[0]) || !finxf(r.wheel[1])) bad_r.push_back(r.id);
	for (int id : bad_r) { if (glitch_.is_empty()) glitch_ = "a raider buggy"; remove_raider(id); }
	if (has_player_ && !finxf(player_)) { if (glitch_.is_empty()) glitch_ = "the player"; b2Body_SetTransform(player_, player_good_, b2Rot_identity); b2Body_SetLinearVelocity(player_, {0, 0}); }
	else if (has_player_) player_good_ = b2Body_GetPosition(player_);
	if (!has_vehicle_) return;
	bool ok = true; godot::String what;
	for (size_t k = 0; k < bodies_.size(); k++) if (!finxf(bodies_[k])) { ok = false; what = k == 0 ? "the rig's chassis" : "a rig body"; break; }
	if (ok) for (auto &w : wheels_) if (!finxf(w.body)) { ok = false; what = "a rig wheel"; break; }
	if (ok) {
		good_xf_.resize(bodies_.size()); for (size_t k = 0; k < bodies_.size(); k++) good_xf_[k] = b2Body_GetTransform(bodies_[k]);
		good_wheel_xf_.resize(wheels_.size()); for (size_t k = 0; k < wheels_.size(); k++) good_wheel_xf_[k] = b2Body_GetTransform(wheels_[k].body);
		return;
	}
	if (glitch_.is_empty()) glitch_ = what;
	if (good_xf_.size() != bodies_.size() || good_wheel_xf_.size() != wheels_.size()) return;   // nothing good to go back to yet
	for (size_t k = 0; k < bodies_.size(); k++) { b2Body_SetTransform(bodies_[k], good_xf_[k].p, good_xf_[k].q); b2Body_SetLinearVelocity(bodies_[k], {0, 0}); b2Body_SetAngularVelocity(bodies_[k], 0); }
	for (size_t k = 0; k < wheels_.size(); k++) { b2Body_SetTransform(wheels_[k].body, good_wheel_xf_[k].p, good_wheel_xf_[k].q); b2Body_SetLinearVelocity(wheels_[k].body, {0, 0}); b2Body_SetAngularVelocity(wheels_[k].body, 0); }
	for (auto &p : pistons_) if (!finxf(p.body)) { b2Body_SetTransform(p.body, good_xf_[0].p, good_xf_[0].q); b2Body_SetLinearVelocity(p.body, {0, 0}); b2Body_SetAngularVelocity(p.body, 0); }
}
// debug: what the rig's bodies touch, as [category bits of the other shape, contact point, part index or -1]
Array IronSim::rig_contacts() {
	Array out; if (!has_vehicle_) return out;
	for (auto b : bodies_) {
		b2ContactData cd[16]; int n = b2Body_GetContactData(b, cd, 16);
		for (int i = 0; i < n; i++) {
			if (cd[i].manifold.pointCount == 0) continue;
			bool a_mine = B2_ID_EQUALS(b2Shape_GetBody(cd[i].shapeIdA), b);
			b2ShapeId other = a_mine ? cd[i].shapeIdB : cd[i].shapeIdA, mine = a_mine ? cd[i].shapeIdA : cd[i].shapeIdB;
			Array e; e.push_back((int)b2Shape_GetFilter(other).categoryBits); b2Vec2 p = b2Add(b2Body_GetWorldCenter(b2Shape_GetBody(cd[i].shapeIdA)), cd[i].manifold.points[0].anchorA); e.push_back(Vector2(p.x, p.y));
			e.push_back((int)(intptr_t)b2Shape_GetUserData(mine) - 1); out.push_back(e);
		}
	}
	return out;
}
godot::String IronSim::take_glitch() { godot::String g = glitch_; glitch_ = ""; return g; }
Array IronSim::take_impacts() { Array a = impacts_; impacts_ = Array(); return a; }

// ---------------- driver on foot ----------------
void IronSim::spawn_player(Vector2 at, bool inherit) {
	remove_player();
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = {at.x, at.y}; bd.motionLocks.angularZ = true;
	if (has_vehicle_ && inherit) bd.linearVelocity = b2Body_GetLinearVelocity(chassis_);
	player_ = b2CreateBody(world_, &bd); player_good_ = {at.x, at.y};   // a NaN before the first good step lands here
	b2ShapeDef sd = b2DefaultShapeDef(); sd.density = 60; sd.material.friction = 0; sd.filter.categoryBits = CAT_PLAYER; sd.enablePreSolveEvents = true;
	b2Polygon box = b2MakeBox(P_HW, P_HH); b2CreatePolygonShape(player_, &sd, &box);
	has_player_ = true; p_jet_fuel_ = 1.4f;
}
void IronSim::remove_player() { if (has_player_ && b2Body_IsValid(player_)) b2DestroyBody(player_); has_player_ = false; }
void IronSim::set_player_input(float move, bool jump, bool jet) { p_move_ = move; p_jump_ = jump; p_jet_ = jet; }
Dictionary IronSim::player_state() {
	Dictionary d; if (!has_player_) return d;
	b2Vec2 p = b2Body_GetPosition(player_), v = b2Body_GetLinearVelocity(player_);
	d["pos"] = Vector2(p.x, p.y); d["vel"] = Vector2(v.x, v.y); d["grounded"] = p_grounded_; d["swimming"] = p_swim_; d["jet"] = p_jet_fuel_ / 1.4f; return d;
}

void IronSim::scorch_ground(float x0, float x1) { terrain_.scorch(x0, x1); }
// a blast or a bullet presses its bowl into the ground, and what the bowl took is kicked up: clods flung out and up
// from the hit (fast and high for a blast, a spatter for a bullet) that land and go back into the ground
void IronSim::crater(Vector2 at, float R, float depth, float tier) {
	int m = 0;
	float cells = terrain_.crater(at.x, at.y, R, depth, tier, &m);
	if (cells <= .01f || !m) return;
	const bool blast = R >= .8f;
	int n = std::min(blast ? 36 : 4, std::max(1, (int)std::ceil(cells / (blast ? .14f : .05f))));
	n = std::min(n, 220 - (int)clods_.size());
	for (int i = 0; i < n; i++) {
		auto rnd = [&]() { clod_rng_ = clod_rng_ * 1664525u + 1013904223u; return (clod_rng_ >> 8) / 16777216.f; };
		float a = (float)M_PI * (.12f + .76f * rnd());                  // up and out, either side
		float sp = blast ? R * (3.5f + 5.f * rnd()) : 1.5f + 2.5f * rnd();
		b2Vec2 pos = {at.x + std::cos(a) * R * .4f, at.y + .15f + std::sin(a) * R * .2f};
		float share = cells / n * (.35f + 1.3f * rnd() * rnd() * 2.f);   // mostly small lumps, a few big ones
		spawn_clod(pos, {std::cos(a) * sp, std::sin(a) * sp}, share, m);
	}
}
void IronSim::spawn_clod(b2Vec2 pos, b2Vec2 vel, float cells, int mat) {
	float cr = std::sqrt(std::max(.02f, cells) * CELL * CELL / (float)M_PI);
	clod_rng_ = clod_rng_ * 1664525u + 1013904223u;
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_dynamicBody; bd.position = pos; bd.linearVelocity = vel; bd.linearDamping = .15f;
	bd.angularVelocity = ((clod_rng_ >> 8) / 16777216.f - .5f) * 24.f;   // it tumbles as it flies
	b2BodyId cb = b2CreateBody(world_, &bd);
	b2ShapeDef sd = b2DefaultShapeDef(); sd.density = 1600; sd.material.friction = .9f; sd.material.restitution = 0;
	sd.filter.categoryBits = CAT_CLOD; sd.filter.maskBits = CAT_TERRAIN;
	b2Circle cc{{0, 0}, cr}; b2CreateCircleShape(cb, &sd, &cc);
	clods_.push_back({cb, mat, cells, cr, 0.f, ++clod_id_});
}
float IronSim::rut_at(float x) { return terrain_.rut_depth(x); }
void IronSim::set_mud_clip(float k) { mud_clip_ = std::max(0.f, std::min(3.f, k)); }
Vector2 IronSim::ground_top(float x, float y_from) { int gm; int gx = (int)std::floor(x / CELL); float t0 = terrain_.column_top_at(gx, y_from, gm); return Vector2(t0, (float)gm); }
void IronSim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_mud_clip", "k"), &IronSim::set_mud_clip);
	ClassDB::bind_method(D_METHOD("rut_at", "x"), &IronSim::rut_at);
	ClassDB::bind_method(D_METHOD("take_glitch"), &IronSim::take_glitch);
	ClassDB::bind_method(D_METHOD("rig_contacts"), &IronSim::rig_contacts);
	ClassDB::bind_method(D_METHOD("crater", "at", "r", "depth", "tier"), &IronSim::crater);
	ClassDB::bind_method(D_METHOD("scorch_ground", "x0", "x1"), &IronSim::scorch_ground);
	ClassDB::bind_method(D_METHOD("ground_top", "x", "y_from"), &IronSim::ground_top);
	ClassDB::bind_method(D_METHOD("init_world", "seed"), &IronSim::init_world);
	ClassDB::bind_method(D_METHOD("set_tuning", "values"), &IronSim::set_tuning);
	ClassDB::bind_method(D_METHOD("set_rig_suspension", "stiffness", "damping", "lift"), &IronSim::set_rig_suspension);
	ClassDB::bind_method(D_METHOD("set_drivetrain", "low_range", "four_wd"), &IronSim::set_drivetrain);
	ClassDB::bind_method(D_METHOD("set_transmission", "profile"), &IronSim::set_transmission);
	ClassDB::bind_method(D_METHOD("set_gearbox", "automatic", "gear"), &IronSim::set_gearbox);
	ClassDB::bind_method(D_METHOD("shift_gear", "delta"), &IronSim::shift_gear);
	ClassDB::bind_method(D_METHOD("gearbox_state"), &IronSim::gearbox_state);
	ClassDB::bind_method(D_METHOD("get_tuning"), &IronSim::get_tuning);
	ClassDB::bind_method(D_METHOD("step", "dt"), &IronSim::step);
	ClassDB::bind_method(D_METHOD("surface_height", "x"), &IronSim::surface_height);
	ClassDB::bind_method(D_METHOD("zone_at", "x"), &IronSim::zone_at);
	ClassDB::bind_method(D_METHOD("take_dirty_chunks"), &IronSim::take_dirty_chunks);
	ClassDB::bind_method(D_METHOD("chunk_mesh", "cx"), &IronSim::chunk_mesh);
	ClassDB::bind_method(D_METHOD("dig", "at", "radius", "amount", "tier"), &IronSim::dig);
	ClassDB::bind_method(D_METHOD("place_dirt", "at", "radius"), &IronSim::place_dirt);
	ClassDB::bind_method(D_METHOD("place_ground", "at", "radius", "mat"), &IronSim::place_ground);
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
	ClassDB::bind_method(D_METHOD("spawn_player", "at", "inherit"), &IronSim::spawn_player, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("remove_player"), &IronSim::remove_player);
	ClassDB::bind_method(D_METHOD("set_player_input", "move", "jump", "jet"), &IronSim::set_player_input);
	ClassDB::bind_method(D_METHOD("player_state"), &IronSim::player_state);
	ClassDB::bind_method(D_METHOD("set_player_climb", "on_ladder", "climb"), &IronSim::set_player_climb);
	ClassDB::bind_method(D_METHOD("spawn_drone", "at"), &IronSim::spawn_drone);
	ClassDB::bind_method(D_METHOD("remove_drone"), &IronSim::remove_drone);
	ClassDB::bind_method(D_METHOD("set_drone_velocity", "want"), &IronSim::set_drone_velocity);
	ClassDB::bind_method(D_METHOD("drone_state"), &IronSim::drone_state);
	ClassDB::bind_method(D_METHOD("find_ore", "center", "radius"), &IronSim::find_ore);
	ClassDB::bind_method(D_METHOD("set_drone_mode", "mode"), &IronSim::set_drone_mode);
	ClassDB::bind_method(D_METHOD("set_ballast", "flooded"), &IronSim::set_ballast);
	ClassDB::bind_method(D_METHOD("set_cargo_mass", "kg"), &IronSim::set_cargo_mass);
	ClassDB::bind_method(D_METHOD("ground_below", "x", "from_y", "max_depth"), &IronSim::ground_below);
	ClassDB::bind_method(D_METHOD("spawn_raider", "at", "size"), &IronSim::spawn_raider, DEFVAL(1.0));
	ClassDB::bind_method(D_METHOD("set_raider_drive", "id", "drive"), &IronSim::set_raider_drive);
	ClassDB::bind_method(D_METHOD("remove_raider", "id"), &IronSim::remove_raider);
	ClassDB::bind_method(D_METHOD("raider_states"), &IronSim::raider_states);
	ClassDB::bind_method(D_METHOD("explode", "at", "radius", "impulse"), &IronSim::explode);
	ClassDB::bind_method(D_METHOD("add_gate", "x", "height"), &IronSim::add_gate);
	ClassDB::bind_method(D_METHOD("add_grade", "x0", "x1"), &IronSim::add_grade);
	ClassDB::bind_method(D_METHOD("clear_grades"), &IronSim::clear_grades);
	ClassDB::bind_method(D_METHOD("set_facing", "f"), &IronSim::set_facing);
	ClassDB::bind_method(D_METHOD("get_facing"), &IronSim::get_facing);
	ClassDB::bind_method(D_METHOD("grade_at", "x"), &IronSim::grade_at);
	ClassDB::bind_method(D_METHOD("add_cavity", "center", "radii"), &IronSim::add_cavity);
	ClassDB::bind_method(D_METHOD("base_surface_height", "x"), &IronSim::base_surface_height);
	ClassDB::bind_method(D_METHOD("ground_material", "at"), &IronSim::ground_material);
	ClassDB::bind_method(D_METHOD("set_weather_wet", "soak"), &IronSim::set_weather_wet);
	ClassDB::bind_method(D_METHOD("set_wind", "accel"), &IronSim::set_wind);
	ClassDB::bind_method(D_METHOD("is_revealed", "at"), &IronSim::is_revealed);
	ClassDB::bind_method(D_METHOD("wetness_at", "x"), &IronSim::wetness_at);
	ClassDB::bind_method(D_METHOD("export_terrain"), &IronSim::export_terrain);
	ClassDB::bind_method(D_METHOD("set_ore_table", "ores"), &IronSim::set_ore_table);
	ClassDB::bind_method(D_METHOD("prewarm", "from", "x0", "x1"), &IronSim::prewarm);
	ClassDB::bind_method(D_METHOD("add_static_box", "center", "half", "solid", "belt"), &IronSim::add_static_box, DEFVAL(0.0));
	ClassDB::bind_method(D_METHOD("remove_static", "id"), &IronSim::remove_static);
	ClassDB::bind_method(D_METHOD("add_static_plank", "a", "b", "half_thick"), &IronSim::add_static_plank);
	ClassDB::bind_method(D_METHOD("add_loose_box", "center", "half", "mass", "angle"), &IronSim::add_loose_box);
	ClassDB::bind_method(D_METHOD("remove_loose", "id"), &IronSim::remove_loose);
	ClassDB::bind_method(D_METHOD("loose_states"), &IronSim::loose_states);
	ClassDB::bind_method(D_METHOD("latch", "part", "loose_id"), &IronSim::latch);
	ClassDB::bind_method(D_METHOD("unlatch", "part"), &IronSim::unlatch);
	ClassDB::bind_method(D_METHOD("winch_attach_loose", "part", "loose_id", "at"), &IronSim::winch_attach_loose);
	ClassDB::bind_method(D_METHOD("biome_at", "x"), &IronSim::biome_at);
	ClassDB::bind_method(D_METHOD("water_level", "x"), &IronSim::water_level);
	ClassDB::bind_method(D_METHOD("lakes_between", "x0", "x1"), &IronSim::lakes_between);
	ClassDB::bind_method(D_METHOD("is_wreck_field", "x"), &IronSim::is_wreck_field);
	ClassDB::bind_method(D_METHOD("import_terrain", "chunks"), &IronSim::import_terrain);
	ClassDB::bind_method(D_METHOD("forget_terrain_before", "x"), &IronSim::forget_terrain_before);
}

} // namespace iron
