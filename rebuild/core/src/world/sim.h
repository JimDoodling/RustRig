// The physics world: the ground, one rig, and the clock. It advances in fixed steps of 1/120 s, each made of
// four smaller ones, so the same inputs always give the same result whatever the frame rate.
#pragma once
#include "../rig/rig.h"
#include "../soil/ground.h"

#include <memory>
#include <unordered_map>
#include <vector>

namespace rr {

constexpr double kStep = 1.0 / 120.0;
constexpr int kSubsteps = 4;
constexpr double kHitchFeels = 0.1; // s: see Sim::hitch_strain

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
	// Trailers behind the rig, in a chain: the first hangs on the rig's hitch, each next one on a hitch on the
	// one in front of it (HitchSpec::at is on that one). Each is set down behind the one in front on its hitch
	// now, if there is a rig, and again each time the rig is placed. The rig's pedal works the brakes of any
	// still joined to it by hitches; let off its hitch (and any behind it) a trailer stands on its handbrake.
	void set_trailer(const RigSpec &spec, const HitchSpec &hitch); // the one trailer: any others go
	void add_trailer(const RigSpec &spec, const HitchSpec &hitch); // one more at the back of the chain
	void drop_trailer(); // no trailers any more
	void drop_trailers_from(int i); // trailer i and every one behind it go
	int trailers() const { return int(links_.size()); }
	bool has_trailer() const { return !links_.empty() && links_[0]->rig.exists(); }
	const Rig &trailer(int i = 0) const;
	bool hitched(int i = 0) const;   // trailer i is on the hitch of the one in front of it
	bool towing(int i = 0) const;    // and every hitch from it to the rig holds: it goes where the rig goes
	// Let trailer i off its hitch where it stands: its handbrake goes on, and its jockey wheel (if it has
	// one) holds its nose at the height of the ball.
	void unhitch(int i = 0);
	// Put trailer i back on its hitch, if its coupling is within `reach` m of the ball. False if it is not.
	bool rehitch(double reach, int i = 0);
	double coupling_gap(int i = 0) const; // m from the ball to trailer i's coupling, now
	// The hitch's pull on the one in front in the last step, in that one's own frame (N; x toward its nose,
	// y up): a trailer being towed pulls back (x < 0), and one heavy at the nose pushes down (y < 0).
	Vec2 hitch_force(int i = 0) const;
	double hitch_swing(int i = 0) const;  // rad trailer i is pitched against the one in front (its nose up against it: +)
	const HitchSpec &hitch_spec(int i = 0) const;
	bool torn_off(int i = 0) const;
	// The pull the hitch has felt lately (N, smoothed over kHitchFeels): it tears off when this passes its strength.
	double hitch_strain(int i = 0) const;
	std::vector<Break> take_hitch_breaks(); // station -1 - i for trailer i's hitch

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
	struct Link { // a trailer in the chain, and the hitch it hangs on
		Rig rig;
		RigSpec spec;
		HitchSpec hitch;
		b2JointId joint = b2_nullJointId;
		bool torn = false;            // it tore off its hitch (rather than being let off it by hand)
		double jockey_height = -1.0;  // m the jockey wheel holds the coupling above the ground; < 0 = it is not down
		Vec2 force;
		double strain = 0.0;
		Vec2 pull;                    // the hitch's pull, summed over this step's substeps (world)
	};
	const Rig &front_of(int i) const { return i == 0 ? rig : links_[size_t(i) - 1]->rig; }
	bool joined(int i) const;
	void place_link(int i);   // behind the one in front, on its hitch, as low as the ground lets it stand
	void join_hitch(int i);
	void cut_hitch(int i);
	void work_link(int i, double dt); // its brakes, the jockey wheel
	void place_links();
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
	std::vector<std::unique_ptr<Link>> links_;
	std::vector<Break> hitch_breaks_;
};

} // namespace rr
