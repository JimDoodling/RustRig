// IRONROAD sim core exposed to Godot: owns the Box2D v3 world, terrain and the player vehicle.
#pragma once
#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include "terrain.h"

namespace iron {

struct PartRec { int x, y, rot; float mass, hp; float wheel_r, grip, torque; godot::String type, shape; };
struct WheelRec { b2BodyId body; b2JointId joint; int part; float r; float cool = 0; };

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
	// vehicle
	void build_vehicle(godot::Array parts, godot::Vector2 position, float angle);
	void set_controls(float throttle, bool brake, float tilt);
	void set_jacked(bool on);
	godot::Dictionary vehicle_state();
	godot::Array take_impacts();
private:
	void destroy_vehicle();
	void tune_springs();
	b2WorldId world_ = b2_nullWorldId;
	Terrain terrain_;
	b2BodyId chassis_ = b2_nullBodyId;
	bool has_vehicle_ = false, jacked_ = false;
	std::vector<PartRec> parts_;
	std::vector<WheelRec> wheels_;
	float torque_ = 0, throttle_ = 0, tilt_ = 0; bool brake_ = false;
	godot::Array impacts_;
	double accum_ = 0;
};

} // namespace iron
