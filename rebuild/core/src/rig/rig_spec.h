// A rig as the physics needs it described: welded tubes, the heavy parts hung on them, and one entry per
// wheel station (the wheels, the swinging arm they ride on and the coilover that holds it up).
// Positions are in the rig's own frame, metres, x toward the nose, y up.
#pragma once
#include "../drive/driveline.h"
#include "../tyre/tyre.h"

#include <string>
#include <vector>

namespace rr {

struct Vec2 {
	double x = 0.0, y = 0.0;
};

struct TubeSpec {
	Vec2 a, b;
	double radius = 0.022;   // m, outside
	double kg_per_m = 3.0;
};

struct MountedMass { // an engine, a seat with someone in it, a tank
	Vec2 at;
	double mass = 0.0;     // kg
	double inertia = 0.0;  // kg m2 about its own centre
};

struct CoiloverSpec {
	int count = 2;               // coilovers at this station (one per side)
	double spring_rate = 30e3;   // N/m, each
	double free_length = 0.9;    // m, eye to eye, with the spring unloaded
	double max_length = 0.85;    // m, fully extended (the shock tops out)
	double min_length = 0.5;     // m, fully compressed (metal to metal)
	double damping_bump = 2500;  // N s/m, each, as it shortens
	double damping_rebound = 4500; // N s/m, each, as it lengthens
	double bump_stop_length = 0.05; // m of rubber before metal to metal
	double bump_stop_rate = 400e3;  // N/m, each
};

struct StationSpec {
	Vec2 hub;          // wheel centre with the rig standing at its design height
	Vec2 arm_pivot;    // where the swinging arm is hinged to the frame
	Vec2 shock_top;    // where the coilover's top eye is bolted to the frame
	double shock_on_arm = 0.75; // how far along the arm (pivot = 0, hub = 1) the coilover's bottom eye sits
	double arm_mass = 30.0;     // kg, the arms and hub carriers at this station
	double brake_torque = 6000.0; // N m, all the brakes at this station together
	bool handbrake = false;
	TyreSpec tyre;
	CoiloverSpec coilover;
};

struct RigSpec {
	std::vector<TubeSpec> tubes;
	std::vector<MountedMass> masses;
	std::vector<StationSpec> stations; // same order as driveline.axles
	DrivelineSpec driveline;
	double drag_area = 1.6;            // m2, drag coefficient times frontal area
};

} // namespace rr
