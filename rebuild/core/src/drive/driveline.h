// Everything between the throttle pedal and the wheel hubs: engine, torque converter, automatic gearbox,
// transfer case (HI/LO, two or four wheel drive) and a twisting shaft to each driven axle.
// It knows nothing about the ground. It is told how fast each axle's wheels turn and answers with the
// torque it puts on them.
#pragma once
#include "engine.h"
#include "torque_converter.h"

#include <vector>

namespace rr {

enum class Selector { Reverse, Neutral, Drive, Second, First };

struct GearboxSpec {
	std::vector<double> ratios = { 2.48, 1.48, 1.0 }; // forward gears, first gear first
	double reverse = 2.08;
	double efficiency = 0.94;
	double shift_time = 0.4;      // s to go from neutral into first; other changes take their share of it
	double shift_gap = 0.8;       // s the box waits between changes
	double input_inertia = 0.06;  // kg m2, turbine and input shaft
	double output_inertia = 0.05; // kg m2, output shaft, transfer case and prop shafts
	Curve upshift;                // throttle -> turbine speed (rad/s) at which it changes up
	Curve downshift;              // throttle -> turbine speed (rad/s) the lower gear must be under to change down
};

struct TransferSpec {
	double high = 1.0;
	double low = 2.72;
	double crawl = 0.0;      // a third, deeper range (a second reduction box behind the first); 0: the case has none
	double shift_time = 0.5; // s to move between ranges
};

struct AxleDriveSpec {
	double final_drive = 4.56;
	double shaft_stiffness = 12000.0; // N m per rad of wind-up, measured at the wheels
	double shaft_damping = 120.0;     // N m per rad/s
	bool part_time = false;           // true: this axle is only driven in four wheel drive
	bool connected = true;            // false: no shaft reaches this axle, so it is never driven
	double shaft_strength = 0.0;      // N m, measured at the wheels, that snaps a shaft; 0 = never
};

struct DrivelineSpec {
	bool has_engine = true;  // false: nothing turns; the rig only rolls
	bool has_gearbox = true; // false: the engine runs but is joined to nothing
	EngineSpec engine;
	ConverterSpec converter;
	GearboxSpec gearbox;
	TransferSpec transfer;
	std::vector<AxleDriveSpec> axles;
};

struct DriveControls {
	double throttle = 0.0; // 0..1
	bool ignition = true;  // off: the engine gets no fuel and runs down
	Selector selector = Selector::Neutral;
	bool low_range = false;
	bool crawl_range = false; // the deepest range, in a case that has one; it wins over low_range
	bool four_wheel_drive = true;
};

class Driveline {
public:
	void set_spec(const DrivelineSpec &spec);
	const DrivelineSpec &spec() const { return spec_; }
	// A shaft that comes out of line on the drive turns its axle no more; put back, it turns it again.
	void connect(size_t axle, bool on) {
		if (axle < spec_.axles.size()) spec_.axles[axle].connected = on;
	}

	// wheel_speeds: how fast each axle's wheels turn on their hubs, rad/s, forward positive.
	// torques: filled with the torque on each axle's wheels, N m, forward positive.
	void step(const DriveControls &controls, const std::vector<double> &wheel_speeds, double dt, std::vector<double> &torques);

	Engine engine;
	double output_speed = 0.0;   // rad/s, gearbox output shaft
	double ratio = 0.0;          // gearbox ratio in use right now (negative in reverse, 0 in neutral)
	double transfer_ratio = 1.0; // transfer case ratio in use right now
	int gear = 0;                // gear the box is in or going to: 1.., 0 neutral, -1 reverse
	double turbine_speed = 0.0;  // rad/s

private:
	int choose_gear(const DriveControls &controls, double dt);

	DrivelineSpec spec_;
	std::vector<double> twist_; // rad of wind-up in each axle's shafts
	double since_shift_ = 10.0;
};

} // namespace rr
