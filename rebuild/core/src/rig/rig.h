// A rig in the physics world: the frame as one rigid body, each wheel station as a swinging arm and a wheel,
// held up by coilovers and driven through the driveline. Box2D carries the bodies and hinges; the springs,
// the tyres and the drive torque are forces worked out here and handed to it every step.
#pragma once
#include "rig_spec.h"

#include "box2d/box2d.h"

namespace rr {

// Something that broke on the drive. A flat tyre is soft and wastes more of what flexes it; a blown coilover
// keeps its spring and loses its damping; a snapped shaft turns its axle no more.
enum class BreakKind { Tyre = 0, Coilover = 1, Shaft = 2, Rope = 3, Anchor = 4, Hitch = 5, TrackThrown = 6, TrackSnapped = 7 }; // then: the winch rope parted, or what it was made fast to let go, or the trailer tore off its hitch (station -1); a track ran off its wheels, or a pin sheared and it came apart (station -2)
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

// A wheel the crawler track goes round, where it is now (see Rig::track_discs).
struct TrackDisc {
	Vec2 c, v;        // centre and its velocity, world
	double r = 0.0;   // to the outside of the belt lying on it
	int station = -1; // the road wheel's station; -1 for the sprocket, the idler and the rollers on the frame
	b2BodyId body = b2_nullBodyId; // what a wheel not on a station is carried by: the rig's frame, or a track pod's
};

class Rig {
public:
	// The crawler track, as it ran in the last step.
	struct Track {
		b2BodyId sprocket = b2_nullBodyId; // the sprocket and the belt turning with it, on a hinge on the frame
		b2JointId hinge = b2_nullJointId;  // its motor is the brake
		double inertia = 0.0;      // kg m2 of the sprocket body: the belt's mass and every wheel it turns, brought to the sprocket
		double fitted = 0.0;       // m round the outside of the loop with the rig standing as drawn
		double length = 0.0;       // m round it now
		double speed = 0.0;        // m/s the belt runs round, forward positive (the bottom run going back)
		double travel = 0.0;       // m it has run round since the rig was set down
		double tension = 0.0;      // N in each track, at rest: from the adjuster and the stretch of the loop
		double pull = 0.0;         // N in the tight run, the drive's pull on top of that
		double slack = 0.0;        // m of slack in the loop (0 while the adjuster keeps it tight)
		double recoil = 0.0;       // m the idler's arm has been pushed back toward the sprocket against its recoil spring (less than 0: pushed out by the tensioner)
		double loose_for = 0.0;    // s it has been loose enough to come off
		double load = 0.0;         // N the ground carries on both tracks
		double thrust = 0.0;       // N the ground pushes along them
		double contact = 0.0;      // m of track on the ground
		double sinkage = 0.0;      // m the track sits below the lie of the ground
		double slip = 0.0;         // m/s the shoes slide over the ground
		double drive = 0.0;        // N m the sprocket is driven with
		int material = -1;
		bool off = false;          // run off its wheels or broken: the road wheels roll on the ground by themselves
		TyreState state;           // the shear in the soil under it, and the soil its shoes are carrying round
		double thrown = 0.0, thrown_x = 0.0, thrown_speed = 0.0; // soil it flung out in the last step
		std::vector<Vec2> loop;    // the outside of the belt, in the world, anticlockwise
		std::vector<Vec2> drawn;   // the belt as it lies: the loop with its top run hanging on its own weight onto whatever holds it up
	};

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
		b2BodyId pod = b2_nullBodyId; // a track pod turning about the hub, if the station has one
		Track belt;               // and its belt, as it ran in the last step
		double pod_pitch = 0.0;   // rad the pod is tipped against the frame, nose up positive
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
	const Track &track() const { return track_; }
	bool has_pod(size_t station) const { return station < stations_.size() && B2_IS_NON_NULL(stations_[station].pod); }
	bool has_track() const { return spec_.has_track && B2_IS_NON_NULL(track_.sprocket); }
	bool on_track(size_t station) const { return has_track() && !track_.off && station < tracked_.size() && tracked_[station]; }
	// Put the track back on its wheels (mended), or take it off.
	void set_track_off(bool off);
	Vec2 fairlead() const; // where the rope leaves the winch, in the world
	// What has broken since this was last asked.
	std::vector<Break> take_breaks();
	// Mend or break by hand: how many tyres are flat, or coilovers blown, at a station. (A shaft: driveline.connect.)
	void set_fault(size_t station, BreakKind kind, int count);
	// How much tyres, coilovers and shafts take before they break, as a share of what the spec says (1 = as
	// built, 2 = twice as much, 0 or less = they never break). The driver's damage settings.
	void set_break_strength(double tyres, double coilovers, double shafts, double tracks = -1.0) { strength_[0] = tyres; strength_[1] = coilovers; strength_[2] = shafts; strength_[3] = tracks < 0.0 ? shafts : tracks; }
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
	double strength_[4] = { 1.0, 1.0, 1.0, 1.0 }; // tyres, coilovers, shafts, tracks (pins, and the slack it stays on through): see set_break_strength
	Line line_;
	b2ShapeId add_tube(const TubeSpec &tube);
	Track track_;
	std::vector<bool> tracked_; // which stations' wheels the track runs under
	void build_track(b2WorldId world);
	void track_discs(std::vector<TrackDisc> &out) const;
	std::vector<Vec2> track_loop(const std::vector<TrackDisc> &discs, std::vector<int> *owner) const; // the outside of the belt, and which disc each corner came off
	void track_drape(std::vector<Vec2> &loop, std::vector<int> &owner, const std::vector<TrackDisc> &discs, double tension) const; // the top run hung on its weight
	void track_forces(Ground &ground, double dt, double drive_torque, double brake_force);
	// What a belt does once its wheels are where they are: its tension, the wrap round its wheels, the ground under it.
	// spin: the body its sprocket turns with; grip_body and axle: where the ground's pull along it comes in.
	void belt_forces(Ground &ground, double dt, Track &tr, const TrackSpec &t, std::vector<TrackDisc> &discs, b2BodyId spin, b2BodyId grip_body, Vec2 axle, double drive_pull, bool can_break);
	void pod_discs(size_t station, std::vector<TrackDisc> &out) const;
	void pod_forces(Ground &ground, double dt, size_t station);
	void fit_pods();
	double mass_ = 0.0;
	Vec2 com_;
};

// Collision groups: the ground stops the frame and the arms. Wheels meet the ground through the tyre model.
constexpr uint64_t kGroundBit = 1, kFrameBit = 2, kWheelBit = 4;

} // namespace rr
