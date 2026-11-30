// IRONROAD sim core exposed to Godot: owns the Box2D v3 world, terrain, the player vehicle and the on-foot driver.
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
constexpr uint64_t CAT_TERRAIN = 1, CAT_VEHICLE = 2, CAT_PLAYER = 4, CAT_DRONE = 8, CAT_ENEMY = 16, CAT_LOOSE = 32;

struct PartRec {
	int x, y, rot; float mass, hp, wheel_r, grip, torque, thrust, lift; bool hover, piston, winch;
	godot::String type, shape;
	float lx = 0, ly = 0, hw = .25f, hh = .25f, uw = .25f, uh = .25f; bool sensor = false; float pull = 60000, reel = 3.2f, stroke = 1.6f, pforce = 70000, fric = .6f, wing_area = 0, wing_cl = 0, gyro_torque = 0, belt = 0; bool flap = false;
	b2ShapeId shape_id = b2_nullShapeId; float area = .25f;
	// multi-body rigs: which body the part rides on; joint parts link their body to a child body
	int body = 0, channel = 0, jchild = -1; godot::String jtype; float jlo = -2, jhi = 2, jspeed = 1, jtorque = 2000, jlen = 5, jk = 10000; b2Vec2 janchor{0, 0};
};
struct JointRec { b2JointId id; int part; int kind; int channel; bool on = false; float lo, hi, speed, torque; };
enum JointKind { J_HINGE = 1, J_ROTATOR = 2, J_ROPE = 3, J_SPRING = 4 };
struct WheelRec { b2BodyId body; b2JointId joint; int part; float r; float cool = 0; };
struct PistonRec { b2BodyId body; b2JointId joint; int part; int channel; bool out = false; };
struct RaiderRec { int id; b2BodyId chassis; b2BodyId wheel[2]; b2JointId joint[2]; float drive = 0; };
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
	// driver on foot
	void spawn_player(godot::Vector2 at);
	void remove_player();
	void set_player_input(float move, bool jump, bool jet);
	godot::Dictionary player_state();
	void set_player_climb(bool on, float climb) { p_climb_on_ = on; p_climb_ = climb; }
	// mining drone
	void spawn_drone(godot::Vector2 at);
	void remove_drone();
	void set_drone_velocity(godot::Vector2 want);
	godot::Dictionary drone_state();
	// cargo and world queries
	void set_cargo_mass(float kg);
	float ground_below(float x, float from_y, float max_depth);
	// raider buggies (enemy ground vehicles) and explosions
	int spawn_raider(godot::Vector2 at);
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
	bool latch(int part, int loose_id);
	void unlatch(int part);
	void winch_attach_loose(int part, int loose_id, godot::Vector2 at);
	void remove_static(int id);
	void add_gate(float x, float h) { terrain_.add_gate(x, h); }
	void add_cavity(godot::Vector2 c, godot::Vector2 r) { terrain_.add_cavity(c.x, c.y, r.x, r.y); }
	float base_surface_height(float x) const { return terrain_.base_surface(x); }
	godot::Dictionary export_terrain();
	void set_ore_table(godot::Array ores);
	godot::String biome_at(float x) const;
	bool is_wreck_field(float x) const { return terrain_.wreck_field(x); }
	void import_terrain(godot::Dictionary chunks);
	// spread terrain generation: make at most one missing chunk in [x0, x1] (nearest to `from` first); returns its index or -99999
	int prewarm(float from, float x0, float x1);
private:
	void destroy_vehicle();
	void tune_springs();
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
	float flap_ = 0, gyro_pitch_ = 0; bool gyro_on_ = false; float airspeed_ = 0, lift_n_ = 0;
	float torque_ = 0, throttle_ = 0, tilt_ = 0; bool brake_ = false, thrust_on_ = false, rotor_on_ = false;
	godot::Array impacts_;
	double accum_ = 0;
	// driver
	b2BodyId drone_ = b2_nullBodyId; bool has_drone_ = false; b2Vec2 drone_want_{0, 0};
	float cargo_mass_ = 0;
	std::vector<RaiderRec> raiders_; int next_raider_ = 1;
	std::unordered_map<int, b2BodyId> statics_; int next_static_ = 1;
	std::unordered_map<int, b2BodyId> loose_; int next_loose_ = 1;
	std::unordered_map<int, b2JointId> latches_; // sim part -> weld joint
	void raider_substep(RaiderRec &r);
	void apply_cargo_mass();
	b2BodyId player_ = b2_nullBodyId; bool has_player_ = false;
	float p_move_ = 0, p_jet_fuel_ = 1.4f, p_jump_cool_ = 0; bool p_climb_on_ = false; float p_climb_ = 0; bool p_jump_ = false, p_jet_ = false, p_grounded_ = false;
};

} // namespace iron
