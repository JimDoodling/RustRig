// RustRig sim core exposed to Godot: owns the Box2D v3 world, terrain, the player vehicle and the on-foot driver.
#pragma once
#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include "terrain.h"
#include <unordered_map>

namespace iron {

// collision categories
constexpr uint64_t CAT_TERRAIN = 1, CAT_VEHICLE = 2, CAT_PLAYER = 4, CAT_DRONE = 8, CAT_ENEMY = 16, CAT_LOOSE = 32, CAT_CLOD = 64;

struct PartRec {
	int x, y, rot; float mass, hp, wheel_r, grip, torque, thrust, lift; bool hover, piston, winch;
	godot::String type, shape;
	float lx = 0, ly = 0, hw = .25f, hh = .25f, uw = .25f, uh = .25f, ang = 0; bool sensor = false; float pull = 60000, reel = 3.2f, stroke = 1.6f, pforce = 70000, fric = .6f, wing_area = 0, wing_cl = 0, gyro_torque = 0, belt = 0; bool flap = false;
	b2ShapeId shape_id = b2_nullShapeId; float area = .25f;
	// multi-body rigs: which body the part rides on; joint parts link their body to a child body
	float tread[6] = {1, 1, 1, 1, 1, 1}, kinetic = .85f, sink_res = .4f;   // tyre: grip on hard, dirt, sand, mud, snow, ice (x its own grip on dirt), grip left spinning, how it resists digging in
	float flotation = 1; bool spikes = false; bool nodrive = false;   // soft ground: sink multiplier; spiked tyres bite snow; nodrive: not on the driveline, rolls free
	float power = 0;                            // engine output, kW (sets the rig's top speed for its weight)
	// a wheel on a swinging arm (the tube builder's suspension): the arm pivots on the rig at apiv and the coilover runs
	// from the arm up to stop (rig-local m); arm_up / arm_dn: the wheel's travel up and down (m); coil_k, coil_c: spring
	// and damper multipliers (the coilover's grade)
	bool arm = false; b2Vec2 apiv{0, 0}, stop{0, 0}; float arm_up = .32f, arm_dn = .55f, coil_k = 1, coil_c = 1;
	float leg_len = 0, leg_torque = 0, leg_speed = 0, leg_grip = .9f; // walker hip: leg length below it (m), drive
	float disp = -1, water_thrust = 0, rudder = 0; bool shaft = false, ballast = false; // water: displacement kg (-1 = from its area), drive thrust N
	int body = 0, channel = 0, jchild = -1; godot::String jtype; float jlo = -2, jhi = 2, jspeed = 1, jtorque = 2000, jlen = 5, jk = 10000; b2Vec2 janchor{0, 0};
};
struct JointRec { b2JointId id; int part; int kind; int channel; bool on = false; float lo, hi, speed, torque; };
enum JointKind { J_HINGE = 1, J_ROTATOR = 2, J_ROPE = 3, J_SPRING = 4, J_PIVOT = 5 };
struct LegRec { int part; float len; bool hit = false; b2Vec2 ground{0, 0}; float load = 0; };
// pre: the wheel's share of the sprung load (kg); k: spring rate at ride height (N/m); c: damper (N s/m)
// lurch: time to the next lurch a tyre fighting soft ground may give; slip_peak: how hard it has been spinning lately
struct WheelRec { b2BodyId body; b2JointId joint; int part; float r; float cool = 0; float pre = 0; float k = 0; float c = 0;
	float slip = 0, mu = 0;   // slip ratio (wheel surface speed against the ground's, -1..1) and the grip it has (tyre x ground)
	float sink = 0, r_now = 0, fric_now = -1, ice = 0, press_t = 0, rut = 0, fling = 0, lurch = 0, slip_peak = 0; int ground = 0; b2ShapeId shape = b2_nullShapeId;
	// on a swinging arm: its body, its pivot joint on the rig, the coilover's mounts (low on the arm, top on the rig,
	// body-local), its length as built (ride height) and its motion ratio (shock travel per metre of wheel travel)
	bool has_arm = false; b2BodyId arm = b2_nullBodyId; b2JointId pivot = b2_nullJointId; b2Vec2 low{0, 0}, top{0, 0}; float L0 = 0, mr = 1; };   // soft-ground sink, collision radius in use, ice: strain on lake ice under this tyre
struct ClodRec { b2BodyId body; int mat; float cells, r, age; uint32_t id; };   // a lump of mud (sand, snow, soil) a spinning tyre threw
struct PistonRec { b2BodyId body; b2JointId joint; int part; int channel; bool out = false; };
struct RaiderRec { int id; b2BodyId chassis; b2BodyId wheel[2]; b2JointId joint[2]; float drive = 0; float size = 1; float press_t[2] = {0, 0}, fling[2] = {0, 0}; };
struct WinchRec { int part; bool attached = false; b2Vec2 anchor{0, 0}; float len = 0, pull = 0; int loose = 0; b2Vec2 lanchor{0, 0}; };

class IronSim : public godot::Node {
	GDCLASS(IronSim, godot::Node)
protected:
	static void _bind_methods();
public:
	IronSim();
	~IronSim();
	void init_world(int seed);
	void step(double dt);
	// terrain
	float surface_height(float x) const;
	int zone_at(float x) const;
	godot::PackedInt32Array take_dirty_chunks();
	godot::Dictionary chunk_mesh(int cx);
	godot::Dictionary dig(godot::Vector2 at, float radius, float amount, float tier);
	void place_dirt(godot::Vector2 at, float radius);
	void place_ground(godot::Vector2 at, float radius, int mat);
	void reveal(godot::Vector2 at, float radius);
	bool is_solid(godot::Vector2 at);
	float debug_deepest_reveal(int cx) { return terrain_.deepest_reveal(cx); }
	// vehicle
	void build_vehicle(godot::Array parts, godot::Vector2 position, float angle);
	void set_controls(float throttle, bool brake, float tilt);
	void set_actuators(bool thrust, bool rotor);
	void set_vehicle_velocity(godot::Vector2 v) { for (auto b : bodies_) if (b2Body_IsValid(b)) b2Body_SetLinearVelocity(b, {v.x, v.y}); for (auto &w : wheels_) b2Body_SetLinearVelocity(w.body, {v.x, v.y}); }
	void set_flight(float flap, bool gyro_on, float gyro_pitch) { flap_ = flap; gyro_on_ = gyro_on; gyro_pitch_ = gyro_pitch; }
	void set_piston(int channel, bool out);
	void winch_attach(int part, godot::Vector2 anchor);
	void winch_release(int part);
	void set_jacked(bool on);
	void recover_upright();
	godot::Dictionary vehicle_state();
	godot::Array take_impacts();
	// physics glitch guard: after each step, a vehicle body with a non-finite transform (a NaN blow-up) puts the whole
	// rig back where it was on the last good step; non-finite clods, loose bodies and raiders are removed. What went bad
	// first is kept for the game's report (take_glitch: "" when nothing has)
	godot::String take_glitch();
	godot::Array rig_contacts();   // debug: what the rig's bodies touch
	// driver on foot
	void spawn_player(godot::Vector2 at, bool inherit = true);
	void remove_player();
	void set_player_input(float move, bool jump, bool jet);
	godot::Dictionary player_state();
	void set_player_climb(bool on, float climb) { p_climb_on_ = on; p_climb_ = climb; }
	// mining drone
	void spawn_drone(godot::Vector2 at);
	void remove_drone();
	void set_drone_velocity(godot::Vector2 want);
	// drone mobility: 0 flies, 1 crawls (clings to any ground it touches), 2 walks (gravity, hops), 3 swims (free in water)
	void set_drone_mode(int m) { drone_mode_ = m; }
	// ballast tanks: 0 = blown (full lift) .. 1 = flooded (most lift gone), so a rig with them can dive and surface
	void set_ballast(float f) { ballast_ = f < 0 ? 0 : (f > 1 ? 1 : f); }
	godot::Dictionary drone_state();
	// nearest ore cell the player has seen within r of c (for the drone autopilot); NAN x when none
	godot::Vector2 find_ore(godot::Vector2 c, float r);
	// cargo and world queries
	void set_cargo_mass(float kg);
	float ground_below(float x, float from_y, float max_depth);
	// raider buggies (enemy ground vehicles) and explosions
	int spawn_raider(godot::Vector2 at, float size = 1.f);
	void set_raider_drive(int id, float drive);
	void remove_raider(int id);
	godot::Array raider_states();
	void explode(godot::Vector2 at, float radius, float impulse);
	// camp structures placed on the ground: static boxes the rig and driver collide with
	int add_static_box(godot::Vector2 center, godot::Vector2 half, bool solid, float belt = 0.0f);
	// loose loads (wrecks near the rig): dynamic boxes that can be latched by hooks, claws and magnets or towed by a winch
	int add_loose_box(godot::Vector2 center, godot::Vector2 half, float mass, float angle);
	void remove_loose(int id);
	godot::Array loose_states();
	// soft ground: how far a tyre's physics circle sinks into mud, sand and snow below the drawn tyre (1 = default;
	// the drawn tyre is hidden behind the mud in front of it)
	void set_mud_clip(float k);
	float rut_at(float x);
	void crater(godot::Vector2 at, float r, float depth, float tier);   // blasts and bullets press a bowl (never deeper on repeat)
	void scorch_ground(float x0, float x1);   // a wildfire burned this stretch: its top layer draws charred   // how deep tyres have pressed the ground at x (m); grass there is flattened
	// the top of the ground at x, at or below y_from (m, between cells), and its material id: Vector2(top, mat)
	godot::Vector2 ground_top(float x, float y_from);
	bool latch(int part, int loose_id);
	void unlatch(int part);
	void winch_attach_loose(int part, int loose_id, godot::Vector2 at);
	void remove_static(int id);
	// a deployable bridge deck: a solid plank from a to b (it may slope)
	int add_static_plank(godot::Vector2 a, godot::Vector2 b, float half_thick);
	void add_gate(float x, float h) { terrain_.add_gate(x, h); }
	void add_grade(float x0, float x1) { terrain_.add_grade(x0, x1); }
	void clear_grades() { terrain_.clear_grades(); }
	void set_facing(float f) { facing_ = f < 0 ? -1.f : 1.f; }
	float get_facing() const { return facing_; }
	float grade_at(float x) const { return terrain_.grade_at(x); }
	void add_cavity(godot::Vector2 c, godot::Vector2 r) { terrain_.add_cavity(c.x, c.y, r.x, r.y); }
	float base_surface_height(float x) const { return terrain_.base_surface(x); }
	godot::String ground_material(godot::Vector2 at);
	bool is_revealed(godot::Vector2 at) { int gx, gy; terrain_.cell_of(at.x, at.y, gx, gy); return terrain_.cell_visible(gx, gy); }   // seen: near the surface, dug, or radar
	void set_wind(float accel) { wind_ = accel; }   // m/s2 sideways on the rig (blizzard gusts); + pushes east
	float wind_ = 0;
	void set_weather_wet(float soak) { terrain_.weather_wet_ = soak < 0 ? 0 : (soak > 1 ? 1 : soak); }   // rain soaking the ground
	float wetness_at(float x) const { return terrain_.wetness(x); }   // name of the ground material at a point ("" in the open)
	godot::Dictionary export_terrain();
	void set_ore_table(godot::Array ores);
	godot::String biome_at(float x) const;
	float water_level(float x) const { return terrain_.water_level(x); }
	godot::Array lakes_between(float x0, float x1) const;
	bool is_wreck_field(float x) const { return terrain_.wreck_field(x); }
	void import_terrain(godot::Dictionary chunks);
	int forget_terrain_before(float x);
	// spread terrain generation: make at most one missing chunk in [x0, x1] (nearest to `from` first); returns its index or -99999
	int prewarm(float from, float x0, float x1);
private:
	void destroy_vehicle();
	void tune_springs();
	void set_tuning(godot::Dictionary t);
	void set_rig_suspension(float stiff, float damp, float lift);
	void set_gearbox(bool automatic, int gear);
	void shift_gear(int delta);
	godot::Dictionary gearbox_state() const;
	void set_drivetrain(bool low, bool awd);
	void set_transmission(godot::Dictionary d);
	godot::Dictionary get_tuning() const;
	void vehicle_substep(float dt);
	void player_substep(float dt);
	bool ray_down(b2Vec2 from, float len, uint64_t mask, float &frac);
	b2WorldId world_ = b2_nullWorldId;
	Terrain terrain_;
	b2BodyId chassis_ = b2_nullBodyId;
	bool has_vehicle_ = false, jacked_ = false;
	std::vector<PartRec> parts_;
	std::vector<WheelRec> wheels_;
	std::vector<PistonRec> pistons_;
	std::vector<b2BodyId> bodies_;
	std::vector<JointRec> joints_;
	b2BodyId body_of(int part) const { int b = parts_[part].body; return (b >= 0 && b < (int)bodies_.size()) ? bodies_[b] : chassis_; }
	std::vector<WinchRec> winches_;
	void water_substep(float dt);
	void legs_substep(float dt);
	std::vector<LegRec> legs_; bool legs_planted_ = false;
	int drone_mode_ = 0; bool drone_touch_ = false; float ballast_ = 0;
	void drone_substep();
	float water_buoy_ = 0, water_frac_ = 0; bool afloat_ = false; bool p_swim_ = false;
	float flap_ = 0, gyro_pitch_ = 0; bool gyro_on_ = false; float airspeed_ = 0, lift_n_ = 0;
	float power_ = 0, parts_mass_ = 0;          // engines' kW and the rig's own weight: its top speed
	// gearbox (the driver's controls): gear 1..GEARS, automatic or manual, engine revs as a fraction of redline
	static bool player_presolve(b2ShapeId a, b2ShapeId b, b2Pos point, b2Vec2 normal, void *ctx);
	// the fitted gearbox and engine (set_transmission): forward ratios, reverse, final drive, shift gap, the transfer
	// case's low range, and the engine's rev range for the gauges
	std::vector<float> gears_{3.2f, 2.45f, 1.88f, 1.44f, 1.1f}; float rev_ratio_ = 3.4f, fd_ = 4.1f, shift_time_ = .5f, low_tq_ = 2.2f, low_spd_ = .5f;
	float idle_rpm_ = 800, max_rpm_ = 2200, peak_at_ = .68f;
	float wheel_torque_ = 0, slip_avg_ = 0, grip_avg_ = 0; int surf_now_ = -1;
	int gear_ = 1; bool gear_auto_ = true; float shift_t_ = 0, rpm_frac_ = 0, gear_hold_ = 0;   // gear_hold_: the automatic keeps a gear this long after a shift
	float facing_ = 1;   // +1 the rig faces east (its built front, +x), -1 it was turned round to face west
	float torque_ = 0, throttle_ = 0, tilt_ = 0; bool brake_ = false, thrust_on_ = false, rotor_on_ = false;
	godot::Array impacts_;
	double accum_ = 0;
	// driver
	b2BodyId drone_ = b2_nullBodyId; bool has_drone_ = false; b2Vec2 drone_want_{0, 0};
	float cargo_mass_ = 0;
	std::vector<RaiderRec> raiders_; int next_raider_ = 1;
	float mud_clip_ = 1.f;
	float live_vmax_ = 0, live_vgear_ = 0, live_gfrac_ = 0, live_slip_ = 0;   // the gearbox's numbers this step (get_tuning: live_*)
	std::vector<b2Transform> good_xf_; std::vector<b2Transform> good_wheel_xf_; godot::String glitch_;
	void guard_nan();
	std::vector<ClodRec> clods_; uint32_t clod_rng_ = 12345, clod_id_ = 0;
	void clods_substep(float dt);
	void spawn_clod(b2Vec2 pos, b2Vec2 vel, float cells, int mat);
	std::unordered_map<int, b2BodyId> statics_; int next_static_ = 1;
	std::unordered_map<int, b2BodyId> loose_; int next_loose_ = 1;
	std::unordered_map<int, b2JointId> latches_; // sim part -> weld joint
	void raider_substep(RaiderRec &r);
	void apply_cargo_mass();
	b2BodyId player_ = b2_nullBodyId; bool has_player_ = false; b2Vec2 player_good_{0, 4};
	float p_move_ = 0, p_jet_fuel_ = 1.4f, p_jump_cool_ = 0; bool p_climb_on_ = false; float p_climb_ = 0; bool p_jump_ = false, p_jet_ = false, p_grounded_ = false;
};

} // namespace iron
