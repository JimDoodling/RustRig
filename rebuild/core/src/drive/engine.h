// A piston engine as a spinning mass: a full-throttle torque curve, its own friction, an idle governor,
// a rev limiter, and an ignition switch with a starter motor.
#pragma once
#include "curve.h"

#include <algorithm>

namespace rr {

struct EngineSpec {
	Curve torque;                 // rad/s -> N m at full throttle, at the flywheel
	double friction_static = 30;  // N m of friction and pumping at rest
	double friction_per_rad = 0.15; // N m more per rad/s
	double inertia = 0.25;        // kg m2, crank, flywheel and the converter's pump
	double idle = 78.0;           // rad/s
	double redline = 575.0;       // rad/s: fuel is cut above this
	double fires_above = 12.0;    // rad/s: turning slower than this it will not fire
	double fires_after = 12.566;  // rad it must be turned with the ignition on before it fires: two turns, so every cylinder has drawn in and squeezed
	double starter_torque = 150.0; // N m the starter motor puts on a crank that is not turning
	double starter_free = 30.0;    // rad/s the starter can turn nothing faster than; its torque falls away to none there
};

struct Engine {
	EngineSpec spec;
	double speed = 0.0;        // rad/s
	double idle_trim = 0.0;    // throttle the governor is holding to keep the idle
	double torque_out = 0.0;   // N m the engine made last step, before its load
	double turned = 1e9;       // rad turned since the ignition was switched on

	double friction() const { return spec.friction_static + spec.friction_per_rad * speed; }

	// Advance by dt with the driver's throttle (0..1) against a load torque on the crank (N m).
	// Ignition off: no fuel, so it runs down to a stop. Ignition on with the engine stopped: the starter
	// turns it until it fires.
	void step(double throttle, double load, double dt, bool ignition = true) {
		// idle governor: opens the throttle a little when the revs sag
		const double error = (spec.idle - speed) / spec.idle;
		idle_trim = std::max(0.0, std::min(0.35, idle_trim + 2.0 * error * dt));
		const double governor = std::max(0.0, std::min(1.0, idle_trim + 1.5 * error));
		double open = std::max(throttle, governor);
		turned = ignition ? std::min(1e9, turned + speed * dt) : 0.0;
		if (speed > spec.redline || speed < spec.fires_above || turned < spec.fires_after) open = 0.0;
		if (!ignition) idle_trim = 0.0;
		const double drag = friction();
		const double starter = ignition ? spec.starter_torque * std::max(0.0, 1.0 - speed / spec.starter_free) : 0.0;
		torque_out = open * (spec.torque.at(speed) + drag) - drag;
		speed = std::max(0.0, speed + (torque_out + starter - load) / spec.inertia * dt);
	}
};

} // namespace rr
