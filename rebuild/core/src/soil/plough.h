// A stiff bar (a frame tube, an axle housing) running into soil. Soil that cannot stop the bar gives way
// in front of it and takes from the bar the work it costs to move; soil that can stop it is left alone,
// and the rigid collision outline does the stopping.
#pragma once
#include "ground.h"

namespace rr {

struct Bar {
	double ax = 0.0, ay = 0.0, bx = 0.0, by = 0.0; // its two ends now, m
	double radius = 0.02;                          // m
	double avx = 0.0, avy = 0.0, bvx = 0.0, bvy = 0.0; // how fast each end is moving, m/s
};

struct Ploughed {
	bool ploughs = false;      // no soil here can stop the bar this step: whatever it meets gives way
	double work = 0.0;         // J the soil it moved took from it
	double fx = 0.0, fy = 0.0; // N on the bar for this step
	double x = 0.0, y = 0.0;   // where on the bar
	double spilled = 0.0;      // m2 of the soil heaped ahead of the bar that ran off round its ends
	double spilled_x = 0.0;    // where that heap stood
	double spilled_speed = 0.0; // m/s the bar was going along the road (+x)
};

// Move the soil that lies in the bar's path over the next dt out of its way, if `mass` (kg, everything
// behind the bar) arriving at the bar's speed is more than that soil can stop. `width` is how wide a
// front the bar presents across the road, m. A bar that `ploughs` must not also be stopped by the soil's
// collision outline during this step.
Ploughed plough(Ground &ground, const Bar &bar, double width, double mass, double dt);

} // namespace rr
