// The physics world: the ground, one rig, and the clock. It advances in fixed steps of 1/120 s, each made of
// four smaller ones, so the same inputs always give the same result whatever the frame rate.
#pragma once
#include "../rig/rig.h"
#include "../soil/ground.h"

#include <unordered_map>
#include <vector>

namespace rr {

constexpr double kStep = 1.0 / 120.0;
constexpr int kSubsteps = 4;

struct Throw { // soil a tyre flung out, or that ran off the heap pushed ahead of a tyre or the frame
	double x = 0.0, y = 0.0;
	double speed = 0.0; // m/s, signed (+x)
	double area = 0.0;  // m2 side-on
	int material = 0;
};

struct Hit { // a blow the ground dealt one of the frame's tubes during a fixed step
	int tube = 0;       // which tube of the rig's spec
	Vec2 at;            // where on it, in the rig's frame
	Vec2 push;          // the way the ground pushed it, in the rig's frame (unit length)
	double force = 0.0; // N, at its hardest
	double work = 0.0;  // J the blow took out of the rig's motion
	double slide = 0.0; // m the tube slid along the ground while pressed against it
};

class Sim {
public:
	Sim();
	~Sim();
	Sim(const Sim &) = delete;
	Sim &operator=(const Sim &) = delete;

	Ground ground;
	Rig rig;

	// Stand a rig on the ground with its origin over x, wheels just clear of the surface.
	void place_rig(const RigSpec &spec, double x);
	// Carry the rig as it stands to somewhere else (see Rig::carry). The clock does not move.
	void carry_rig(double dx, double dy, bool stop);
	// Advance by dt seconds of real time (whole fixed steps; the remainder is carried over).
	void step(double dt);
	// Advance by exactly n fixed steps.
	void step_fixed(int n);
	double time() const { return steps_ * kStep; }
	std::vector<Throw> take_throws();
	// The blows the frame has taken since this was last asked. Lighter ones than hit_floor are not kept.
	std::vector<Hit> take_hits();
	double hit_floor = 4000.0; // N

private:
	void fixed_step();
	void plough_soil();
	void note_hits(double dt);
	// Soil that ran off a pushed heap: gathered by whatever pushed it (0: the frame, 1..: a wheel station) and
	// shown as a clod thrown the way the pusher was going each time enough has gathered.
	void note_spill(size_t pusher, double area, double x, double speed);
	static bool meets_ground(b2ShapeId a, b2ShapeId b, b2Pos point, b2Vec2 normal, void *context);
	// Rebuild the collision outlines of ground that has changed.
	void sync_ground_collision();

	struct Push { // the soil's push on a bar that ploughed through it, for one step
		b2BodyId body = b2_nullBodyId;
		b2Vec2 at = { 0.0f, 0.0f }; // in the body's own frame
		double fx = 0.0, fy = 0.0;
	};
	struct Collider {
		b2BodyId body = b2_nullBodyId;
		uint32_t version = 0;
	};
	b2WorldId world_;
	std::unordered_map<int, Collider> colliders_;
	std::vector<Throw> throws_;
	struct Spill {
		double area = 0.0, x = 0.0, speed = 0.0; // x and speed summed by area
	};
	std::vector<Spill> spills_;
	std::vector<Hit> hits_;
	std::vector<Push> pushes_;
	std::vector<b2ShapeId> ploughing_; // the rig's bars that are ploughing soil this step
	double carry_ = 0.0;
	int64_t steps_ = 0;
};

} // namespace rr
