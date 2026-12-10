// The one class Godot sees. It hands the world to scripts as plain numbers: ground chunks in, a rig
// description in, controls in; positions, readings and changed ground out. Everything is in SI units, and
// positions are 64-bit so the world can be hundreds of kilometres long.
#pragma once
#include "../world/sim.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/binder_common.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

#include <memory>

class RigSim : public godot::RefCounted {
	GDCLASS(RigSim, godot::RefCounted)

public:
	enum Selector { SELECT_REVERSE, SELECT_NEUTRAL, SELECT_DRIVE, SELECT_SECOND, SELECT_FIRST };
	enum BreakKind { BREAK_TYRE, BREAK_COILOVER, BREAK_SHAFT, BREAK_ROPE, BREAK_ANCHOR, BREAK_HITCH, BREAK_TRACK_THROWN, BREAK_TRACK_SNAPPED };

	RigSim();

	// ground
	void set_soils(const godot::Array &soils);
	void set_place_seed(int seed);
	godot::Dictionary soil_patch(int soil, double x) const;
	void set_ground_chunk(int chunk, const godot::PackedFloat64Array &tops, const godot::PackedByteArray &materials, const godot::PackedFloat32Array &thicknesses);
	void drop_ground_chunk(int chunk);
	bool has_ground_chunk(int chunk) const;
	double ground_height(double x) const;
	godot::PackedFloat64Array ground_tops(int64_t first_column, int count) const;
	void add_water(double x0, double x1, double level);
	void clear_water();
	godot::PackedInt32Array take_changed_chunks();
	godot::Dictionary chunk_pixels(int chunk) const;

	// rig
	void place_rig(const godot::Dictionary &spec, double x);
	void carry_rig(double dx, double dy, bool stop);
	bool has_rig() const;
	void set_drive(double throttle, double brake, bool handbrake);
	void set_selector(int selector);
	void set_low_range(bool low);
	void set_crawl_range(bool crawl);
	void set_four_wheel_drive(bool on);
	void set_ignition(bool on);
	void set_axle_driven(int station, bool driven);
	godot::PackedFloat64Array rig_bodies() const;
	void reshape_rig(const godot::PackedFloat64Array &tubes, const godot::PackedFloat64Array &mounts);
	void set_hit_floor(double newtons);
	godot::PackedFloat64Array take_hits();
	godot::PackedFloat64Array take_breaks();
	void set_fault(int station, int kind, int count);
	void set_break_strength(double tyres, double coilovers, double shafts, double tracks = -1.0);
	bool winch_hook(double x, double y, double holds);
	void winch_unhook();
	void set_winch(int motor);
	godot::Dictionary rig_readings() const;
	godot::PackedFloat64Array track_loop() const;
	void set_track_off(bool off);

	// trailers, a chain of them: trailer i hangs on a hitch on the one in front (the rig, for i = 0)
	void set_trailer(const godot::Dictionary &spec, const godot::Dictionary &hitch);
	void add_trailer(const godot::Dictionary &spec, const godot::Dictionary &hitch);
	void drop_trailer();
	void drop_trailers_from(int i);
	bool has_trailer() const;
	int trailer_count() const;
	bool hitched(int i = 0) const;
	bool towing(int i = 0) const;
	void unhitch(int i = 0);
	bool rehitch(double reach, int i = 0);
	double coupling_gap(int i = 0) const;
	godot::PackedFloat64Array trailer_bodies(int i = 0) const;
	godot::Dictionary trailer_readings(int i = 0) const;

	// time
	void step(double delta);
	void step_fixed(int steps);
	double time() const;
	godot::Array take_throws();
	godot::Dictionary soil_ledger() const;

	static int chunk_columns() { return rr::kChunkColumns; }
	static double column_width() { return rr::kColumnWidth; }
	static int max_layers() { return rr::kMaxLayers; }
	// The patches the physics lays along the ground and the rule its values swing by, for whoever shapes the
	// ground the same way (see soil_material.h).
	static double patch_noise(double x, double length, int seed) { return rr::patch_noise(x, length > 0.0 ? length : 1.0, uint32_t(seed)); }
	static double swing(double by, double at) { return rr::swing(by, at); }

protected:
	static void _bind_methods();

private:
	std::unique_ptr<rr::Sim> sim_;
};

VARIANT_ENUM_CAST(RigSim::Selector);
VARIANT_ENUM_CAST(RigSim::BreakKind);
