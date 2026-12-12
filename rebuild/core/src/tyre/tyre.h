// A tyre rolling on the ground. The tyre is a ring of radial springs (its carcass and air); the soil under
// each bit of it carries what Bekker's pressure-sinkage curve says it can, and gives way beyond that.
// Grip is the soil's shear strength (Janosi-Hanamoto), or rubber friction where the ground is firmer than that.
// Nothing here knows about engines or suspensions: it turns "where the wheel is and how it moves" into
// "the force and torque on it", and leaves the ruts behind.
#pragma once
#include "../soil/ground.h"

namespace rr {

struct TyreSpec {
	double radius = 0.47;              // m, unloaded
	double width = 0.32;               // m, one tyre
	int count = 2;                     // tyres side by side at this station (an axle's pair)
	double vertical_stiffness = 250e3; // N/m, one tyre on a hard flat at its rated load
	double rated_load = 4000.0;        // N, the load that stiffness was measured at
	double loss_factor = 0.1;          // share of carcass spring force lost as it flexes (hysteresis)
	double sidewall = 0.2;             // m of tyre between tread and rim; past this the rim strikes
	double rim_radius = 0.22;          // m
	double rim_stiffening = 25.0;      // the rim, once the tyre is crushed against it, is this many times stiffer than the tyre
	double lug_depth = 0.015;          // m
	double lug_void = 0.4;             // share of the tread that is groove
	double mass = 45.0;                // kg, one wheel and tyre
	double inertia = 7.0;              // kg m2, one wheel and tyre about its axle
	double grip_floor = 0.0;           // studs or chains: the least the tread grips a slippery surface with (ice, packed snow), 0 = bare rubber
	double pinch_load = 0.0;           // N the rim of one wheel bears down with, through the crushed tyre, that cuts it; 0 = never

	double total_width() const { return width * count; }
	// Radial spring stiffness per unit of tread area [Pa/m], such that one tyre on a hard flat has the
	// vertical stiffness above at its rated load.
	double radial_stiffness() const;
};

// What the tyre remembers between steps.
struct TyreState {
	double shear = 0.0;       // m, how far the soil under the tyre is sheared (signed, +x)
	double spoil = 0.0;       // m2 (side-on area) of soil the tread has cut but not yet thrown
	uint8_t spoil_material = 0;
};

struct WheelMotion {
	double x = 0.0, y = 0.0;   // centre, m
	double vx = 0.0, vy = 0.0; // m/s
	double omega = 0.0;        // rad/s, anticlockwise positive (so rolling toward +x is negative)
};

struct TyreForces {
	double fx = 0.0, fy = 0.0; // N on the wheel centre
	double torque = 0.0;       // N m on the wheel about its axle
	double load = 0.0;         // N the ground pushes back along its normal, summed
	double rim_load = 0.0;     // N of that which one wheel's rim bore, the tyre crushed flat against it
	double contact_length = 0.0; // m of tread on the ground
	double slip_speed = 0.0;   // m/s the tread slides over the ground (+x)
	double sinkage = 0.0;      // m the tyre sits below the lie of the ground around it
	double thrown = 0.0;       // m2 of soil thrown out this step
	double thrown_x = 0.0;     // where it left the tyre
	double thrown_speed = 0.0; // m/s, signed (+x)
	double spilled = 0.0;      // m2 of soil pushed up ahead of the tyre that ran off round its sides this step
	double spilled_x = 0.0;    // where the heap it ran off stood
	double spilled_speed = 0.0; // m/s the wheel was going along the road as it pushed (+x)
	int material = -1;         // soil carrying most of the load, -1 in the air
	double patch_firm = 1.0;   // how that soil lies under the wheel against its usual self: the multiplier on
	double patch_grip = 1.0;   // its strengths and on its friction values (see Patch); 1 where it does not vary
};

// One physics step of one tyre. Presses and digs the ground, updates the tyre's state, returns the forces.
TyreForces tyre_step(Ground &ground, const TyreSpec &spec, TyreState &state, const WheelMotion &wheel, double dt);

// Forces from standing or moving water on a wheel (buoyancy and drag), N at its centre.
void wheel_water_forces(const Ground &ground, const TyreSpec &spec, const WheelMotion &wheel, double &fx, double &fy, double &submerged);

} // namespace rr
