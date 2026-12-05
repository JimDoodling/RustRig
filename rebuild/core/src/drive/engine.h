// A piston engine as a spinning mass: a full-throttle torque curve, its own friction, an idle governor
// and a rev limiter.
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
};

struct Engine {
	EngineSpec spec;
	double speed = 0.0;        // rad/s
	double idle_trim = 0.0;    // throttle the governor is holding to keep the idle
	double torque_out = 0.0;   // N m the engine made last step, before its load

	double friction() const { return spec.friction_static + spec.friction_per_rad * speed; }

	// Advance by dt with the driver's throttle (0..1) against a load torque on the crank (N m).
	void step(double throttle, double load, double dt) {
		// idle governor: opens the throttle a little when the revs sag
		const double error = (spec.idle - speed) / spec.idle;
		idle_trim = std::max(0.0, std::min(0.35, idle_trim + 2.0 * error * dt));
		const double governor = std::max(0.0, std::min(1.0, idle_trim + 1.5 * error));
		double open = std::max(throttle, governor);
		if (speed > spec.redline) open = 0.0;
		const double drag = friction();
		torque_out = open * (spec.torque.at(speed) + drag) - drag;
		speed = std::max(0.0, speed + (torque_out - load) / spec.inertia * dt);
	}
};

} // namespace rr
