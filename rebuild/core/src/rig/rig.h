// A rig in the physics world: the frame as one rigid body, each wheel station as a swinging arm and a wheel,
// held up by coilovers and driven through the driveline. Box2D carries the bodies and hinges; the springs,
// the tyres and the drive torque are forces worked out here and handed to it every step.
#pragma once
#include "rig_spec.h"

#include "box2d/box2d.h"

namespace rr {

// Something that broke on the drive. A flat tyre is soft and wastes more of what flexes it; a blown coilover
// keeps its spring and loses its damping; a snapped shaft turns its axle no more.
enum class BreakKind { Tyre = 0, Coilover = 1, Shaft = 2, Rope = 3, Anchor = 4, Hitch = 5 }; // then: the winch rope parted, or what it was made fast to let go, or the trailer tore off its hitch (station -1)
struct Break {
	int station = 0;
	BreakKind kind = BreakKind::Tyre;
	double load = 0.0; // what did it: N on the rim, N on the coilover, N m in the shaft
};

// A tyre with no air stands on its carcass alone.
constexpr double kFlatStiffness = 0.15; // share of an aired tyre's stiffness
constexpr double kFlatLoss = 0.5;       // share of its spring force lost as it flexes
constexpr double kBlownDamping = 0.1;   // share of a coilover's damping left once its oil is out
constexpr double kRopeDamping = 0.15;   // share of critical, for the rig hanging on its rope
constexpr double kShortestLine = 0.3;   // m: the hook comes no nearer the drum than this
constexpr double kBreakGap = 0.5;       // s before the next of a pair can go: no two wheels meet a rock at the same moment

struct RigControls {
	DriveControls drive;
	double brake = 0.0;     // 0..1 on every station's brakes
	bool handbrake = false; // pulled: clamps the stations it works on with their handbrake torque
};

class Rig {
public:
	struct Station {
		b2BodyId arm = b2_nullBodyId, wheel = b2_nullBodyId;
		b2JointId axle = b2_nullJointId, pivot = b2_nullJointId;
		Vec2 shock_on_arm;       // the coilover's bottom eye, in the arm's frame
		TyreState tyre_state;
		TyreForces tyre;         // last step's tyre forces
		double shock_length = 0.0;
		double shock_force = 0.0; // N, pushing its eyes apart
		double drive_torque = 0.0; // N m on the wheels, forward positive
		double wheel_speed = 0.0;  // rad/s on the hub, forward positive
		double submerged = 0.0;    // 0..1 of the wheel's height under water
		int flats = 0;             // tyres here that are flat
		int blown = 0;             // coilovers here that have lost their oil
		double since_flat = 10.0, since_blown = 10.0; // s
	};

	// The winch rope, once its hook is made fast to something. A rope only pulls: slack, it does nothing.
	struct Line {
		bool hooked = false;
		double x = 0.0, y = 0.0; // what it is made fast to, in the world
		double out = 0.0;        // m of rope off the drum
		double tension = 0.0;    // N
		double holds = 0.0;      // N the anchor holds before it lets go; 0 = whatever the rope can bear
		int motor = 0;           // +1 reeling in, -1 paying out, 0 the drum braked
	};

	// A stiff bar of the rig that can run into the ground: a frame tube or a swinging arm.
	struct Bar {
		b2BodyId body = b2_nullBodyId;
		b2ShapeId shape = b2_nullShapeId;
		Vec2 a, b; // its ends, in the body's own frame
		double radius = 0.0;
	};

	void build(b2WorldId world, const RigSpec &spec, double x, double y);
	void destroy();
	// Carry the whole rig somewhere else as it stands, every part keeping its place among the others: a
	// barge taking it over a river. With `stop`, nothing of it is left moving. The rope is let go.
	void carry(double dx, double dy, bool stop);
	// Turn the whole rig as it stands by `angle` (rad, anticlockwise) about a point in the world.
	void turn(double angle, Vec2 about);
	// Give the frame a new shape while it is moving: bent tubes, and the mounts that went with them. Each
	// station's arm pivot and coilover top are given in the order the stations were built. Nothing's weight moves.
	void reshape(const std::vector<TubeSpec> &tubes, const std::vector<Vec2> &arm_pivots, const std::vector<Vec2> &shock_tops);
	// Which frame tube a collision shape is, or -1 if it is not one.
	int tube_of(b2ShapeId shape) const;
	// Make the rope fast to a place in the world, pulled just taut. False if the rig has no winch or the
	// place is further off than there is rope.
	bool hook(double x, double y, double holds);
	void unhook() { line_ = Line(); }
	void run_winch(int motor) { line_.motor = motor > 0 ? 1 : motor < 0 ? -1 : 0; }
	const Line &line() const { return line_; }
	Vec2 fairlead() const; // where the rope leaves the winch, in the world
	// What has broken since this was last asked.
	std::vector<Break> take_breaks();
	// Mend or break by hand: how many tyres are flat, or coilovers blown, at a station. (A shaft: driveline.connect.)
	void set_fault(size_t station, BreakKind kind, int count);
	// How much tyres, coilovers and shafts take before they break, as a share of what the spec says (1 = as
	// built, 2 = twice as much, 0 or less = they never break). The driver's damage settings.
	void set_break_strength(double tyres, double coilovers, double shafts) { strength_[0] = tyres; strength_[1] = coilovers; strength_[2] = shafts; }
	bool exists() const { return B2_IS_NON_NULL(chassis_); }

	// Work out every force on the rig for one physics step of dt and apply it. Call just before the world steps.
	void apply_forces(Ground &ground, double dt);

	const RigSpec &spec() const { return spec_; }
	b2BodyId chassis() const { return chassis_; }
	const std::vector<Station> &stations() const { return stations_; }
	const std::vector<Bar> &bars() const { return bars_; }
	double mass() const { return mass_; }          // kg, everything
	Vec2 centre_of_mass() const { return com_; }   // of the frame and what is bolted to it, rig frame
	double forward_speed() const;                  // m/s along the rig's own nose

	RigControls controls;
	Driveline driveline;

private:
	RigSpec spec_;
	b2BodyId chassis_ = b2_nullBodyId;
	std::vector<Station> stations_;
	std::vector<Bar> bars_;
	std::vector<double> wheel_speeds_, torques_;
	std::vector<Break> breaks_;
	double strength_[3] = { 1.0, 1.0, 1.0 }; // tyres, coilovers, shafts: see set_break_strength
	Line line_;
	b2ShapeId add_tube(const TubeSpec &tube);
	double mass_ = 0.0;
	Vec2 com_;
};

// Collision groups: the ground stops the frame and the arms. Wheels meet the ground through the tyre model.
constexpr uint64_t kGroundBit = 1, kFrameBit = 2, kWheelBit = 4;

} // namespace rr
