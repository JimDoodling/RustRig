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
	double spring_rate = 30e3;   // N/m, each: the main (lower) spring
	double tender_rate = 0.0;    // N/m, each: the softer upper spring stacked on the main one; 0 = a single spring
	double crossover_length = 0.0; // m, eye to eye: shorter than this the tender spring is locked out and only the main one works
	double free_length = 0.9;    // m, eye to eye, with the springs unloaded (set by the preload collar)
	double max_length = 0.85;    // m, fully extended (the shock tops out)
	double min_length = 0.5;     // m, fully compressed (metal to metal)
	double damping_bump = 2500;  // N s/m, each, as it shortens
	double damping_rebound = 4500; // N s/m, each, as it lengthens
	double bump_stop_length = 0.05; // m of rubber before metal to metal
	double bump_stop_rate = 400e3;  // N/m, each
	double blow_force = 0.0;        // N on one coilover, hard down on its stop, that bursts its seal or bends its rod; 0 = never
};

// Spring force of one coilover at a given length. Two stacked springs work in series (softer than either)
// until the slider reaches the crossover stop; from there on only the main spring shortens.
inline double coilover_spring_force(const CoiloverSpec &c, double length) {
	if (length >= c.free_length) return 0.0;
	if (c.tender_rate <= 0.0) return c.spring_rate * (c.free_length - length);
	const double both = c.spring_rate * c.tender_rate / (c.spring_rate + c.tender_rate);
	if (length >= c.crossover_length) return both * (c.free_length - length);
	return both * (c.free_length - c.crossover_length) + c.spring_rate * (c.crossover_length - length);
}

// A crawler track: a belt of steel links wrapped round a toothed drive sprocket, an idler at the other end
// and the road wheels between them (wheel stations of the rig, each on its own arm and coilover), with
// return rollers holding up the top run. The belt runs round the outside of them all, pulled tight by the
// idler's adjuster. Side on, one track stands for the pair, one each side of the rig.
// Positions are in the rig's frame, like the stations'.
struct TrackSpec {
	std::vector<int> stations;     // the road wheels the belt runs under (indices into RigSpec::stations)
	Vec2 sprocket;                 // the driven sprocket's axle, on the frame
	Vec2 idler_way;                // the way the idler goes as its arm swings back (unit); zero: straight toward the sprocket
	double sprocket_radius = 0.30; // m, to where the links sit on its teeth
	Vec2 idler;                    // the idler's axle, on the frame
	double idler_radius = 0.28;    // m
	std::vector<Vec2> rollers;     // return rollers' axles, on the frame
	double roller_radius = 0.09;   // m
	int count = 2;                 // tracks side by side (one each side)
	double width = 0.40;           // m, one track's shoes
	double thickness = 0.06;       // m from where a wheel runs on a link to its ground face
	double pitch = 0.15;           // m, pin to pin
	double kg_per_m = 55.0;        // kg a metre of one track
	double grouser = 0.03;         // m the bars across the shoes stand up
	double grouser_void = 0.6;     // share of the shoe's face that is gap between bars
	double pad_stiffness = 15e6;   // Pa/m: a shoe and the rubber of the wheel over it squeezed against hard ground
	double rubber = 0.0;           // 0: steel shoes on the ground; 1: rubber pads (they grip rock and roads)
	double tension = 20e3;         // N, each track, as the adjuster sets it with the rig standing as drawn
	double give = 400e3;           // N/m the belt and the idler's recoil spring together: tension gained per metre the loop is stretched
	double recoil = 90e3;          // N where the idler's recoil spring starts to give (0 = never)
	double recoil_give = 60e3;     // N/m past that: the recoil spring alone
	double take_up = 0.08;         // m the tensioner spring can push the idler out to take up slack (0 = a plain adjuster)
	double recoil_travel = 0.15;   // m the idler's arm can swing back toward the sprocket before it is up against its stop
	double loose_limit = 0.07;     // m of slack the teeth and guide horns can keep the belt on with
	double strength = 300e3;       // N a pin bears before it shears and the track comes apart; 0 = never
	double loss = 0.035;           // rolling losses in the pins and wheels, a share of the load on the track
	double loss_per_tension = 0.03; // and a share of the tension, which presses the pins harder
	bool off = false;              // the belt is off (thrown or broken) when the rig is set down
};

// A track pod hung on a wheel station's hub in place of its tyres: a frame that turns about the hub, the hub's own
// sprocket driving a belt round the frame's corner idlers and bogie wheels. An anti-torque arm from the pod to the
// rig's frame holds it level against the drive, springing so far either way so it can tip over what it climbs.
// Side on, one pod stands for the pair at the station, one each side.
struct PodSpec {
	std::vector<Vec2> wheels;    // the idlers' and bogie wheels' axles from the hub, the pod sitting level (x toward the nose)
	std::vector<double> radii;   // how big each of them is, to where the belt runs on it
	double sprocket_radius = 0.25; // m, the hub's sprocket to where the belt's lugs sit on it
	double mass = 150.0;         // kg, one pod's frame, wheels and belt (both pods: times belt.count)
	double inertia = 30.0;       // kg m2, one pod about the hub
	double hold = 20e3;          // N m a radian the anti-torque arms hold both pods level against the frame with
	double hold_damping = 2500.0; // N m s a radian
	double swing = 0.35;         // rad either way before a pod is up against its stops
	TrackSpec belt;              // the belt: width, thickness, kg_per_m, grouser, rubber, pad_stiffness, tension, give, loss
};

struct StationSpec {
	Vec2 hub;          // wheel centre with the rig standing at its design height
	Vec2 arm_pivot;    // where the swinging arm is hinged to the frame
	Vec2 shock_top;    // where the coilover's top eye is bolted to the frame
	double shock_on_arm = 0.75; // how far along the arm (pivot = 0, hub = 1) the coilover's bottom eye sits
	double arm_mass = 30.0;     // kg, the swinging arms at this station, spread along their length
	double hub_mass = 0.0;      // kg that rides at the hub without spinning: axle housing, differential, brakes
	double brake_torque = 6000.0; // N m, all the brakes at this station together
	double handbrake_torque = 0.0; // N m the handbrake clamps these wheels with; 0 = it does not work on them
	TyreSpec tyre;
	CoiloverSpec coilover;
	int flats = 0;     // tyres at this station that are already flat when the rig is set down
	int blown = 0;     // coilovers at this station that have already lost their oil
	bool has_pod = false; // a track pod on the hub in place of tyres (the tyre is then its sprocket, on the ground never)
	PodSpec pod;
};

struct WinchSpec { // an electric winch bolted to the frame, and its rope
	Vec2 at;                  // where the rope leaves it, in the rig's frame
	double pull = 42e3;       // N on the rope at which the motor stalls
	double speed = 0.17;      // m/s the rope comes in with nothing on it; it slows in step with the load
	double rope = 28.0;       // m of rope on the drum
	double stiffness = 2.5e6; // N that would stretch the rope by its own length
	double strength = 90e3;   // N that parts it
};

// How a trailer hangs on the rig that tows it: a pin through the rig's hitch and the trailer's coupling. Side on,
// the coupling turns about it only so far before the drawbar fouls the rig (over a crest, or in a dip), and the
// hitch tears away past what it is made to bear.
struct HitchSpec {
	Vec2 at;                 // the ball or pin on the towing rig, in the rig's frame
	Vec2 coupling;           // the coupling on the trailer's drawbar, in the trailer's frame
	double swing = 0.44;     // rad the trailer can pitch against the rig either way before the drawbar binds
	double strength = 70e3;  // N on the hitch that tears it off; 0 = it never lets go
	bool brakes = true;      // the trailer's brakes work with the rig's pedal (electric brakes and a controller)
	bool jockey = true;      // a jockey wheel to hold its nose up when it is let off the hitch
	double bar = 0.0;        // m: a towbar pinned at both ends from the ball to the coupling (a vehicle towed on its
	                         // own wheels); 0: the coupling sits on the ball
};

struct RigSpec {
	std::vector<TubeSpec> tubes;
	std::vector<MountedMass> masses;
	std::vector<StationSpec> stations; // same order as driveline.axles
	DrivelineSpec driveline;
	double drag_area = 1.6;            // m2, drag coefficient times frontal area
	double frame_width = 1.2;          // m across the rig, side to side
	bool has_winch = false;
	WinchSpec winch;
	bool has_track = false;
	TrackSpec track;
};

} // namespace rr
