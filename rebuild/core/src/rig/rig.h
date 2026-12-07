// A rig in the physics world: the frame as one rigid body, each wheel station as a swinging arm and a wheel,
// held up by coilovers and driven through the driveline. Box2D carries the bodies and hinges; the springs,
// the tyres and the drive torque are forces worked out here and handed to it every step.
#pragma once
#include "rig_spec.h"

#include "box2d/box2d.h"

namespace rr {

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
	// Give the frame a new shape while it is moving: bent tubes, and the mounts that went with them. Each
	// station's arm pivot and coilover top are given in the order the stations were built. Nothing's weight moves.
	void reshape(const std::vector<TubeSpec> &tubes, const std::vector<Vec2> &arm_pivots, const std::vector<Vec2> &shock_tops);
	// Which frame tube a collision shape is, or -1 if it is not one.
	int tube_of(b2ShapeId shape) const;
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
	b2ShapeId add_tube(const TubeSpec &tube);
	double mass_ = 0.0;
	Vec2 com_;
};

// Collision groups: the ground stops the frame and the arms. Wheels meet the ground through the tyre model.
constexpr uint64_t kGroundBit = 1, kFrameBit = 2, kWheelBit = 4;

} // namespace rr
