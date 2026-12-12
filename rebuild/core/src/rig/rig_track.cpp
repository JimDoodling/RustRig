// The crawler track: a loop of links pulled tight round the sprocket, the idler, the road wheels and the
// return rollers. Taut, it lies round the outside of them all, so the loop is worked out afresh each step as
// the hull round every wheel where it now stands. The ground presses up on whatever of the loop it reaches:
// under a road wheel that wheel's arm and coilover take it; between two wheels the belt is a string pulled
// tight, which bows up into the gap the more the slacker it is, and hands what it carries to the wheels on
// either side. The links grip the ground over the whole length on it and that pull comes round the loop to
// the sprocket, which the driveline turns. The belt and every wheel it spins are one body turning on the
// sprocket's hinge, and the brake holds that hinge.
#include "rig.h"

#include <algorithm>
#include <cmath>

namespace rr {

namespace {
const double kGravity = 9.81;
const double kHysteresisSpeed = 0.05; // m/s, as for a tyre
const double kPadLoss = 0.1;          // share of a shoe's squeeze lost as it presses and lets go
const double kPadDamping = 0.01;      // s: the rubber under a shoe resists being squeezed fast, as its stiffness times this
const double kShearDamping = 0.5;
const double kSpoilBatch = 2e-4;      // m2
const double kThrowAngleSine = 0.94;
const double kShoesSpread = 0.25;   // the stiffest a run between road wheels stands is at least this share of on a wheel
const double kSteelOnTheGround = 0.6; // steel shoes slide on rock and roads at this share of rubber's grip
const double kLeastTension = 1500.0;  // N: even a slack belt is stiff enough across a span to carry something
const double kShortestSpan = 0.02;    // m
const double kComesOffIn = 0.3;       // s running that loose and it climbs off the teeth
const int kDiscPoints = 28;           // corners round each wheel when the loop is laid round it
const int kMaxSamples = 900;
const double kLossDoublesAt = 8.0;    // m/s: the pins and wheels lose twice as much at this belt speed as creeping, three times at twice it

b2Vec2 v2(double x, double y) { return { float(x), float(y) }; }

double cross(const Vec2 &o, const Vec2 &a, const Vec2 &b) { return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x); }

struct Corner {
	Vec2 p;
	int disc;
};
} // namespace

// The wheels the loop goes round, where they are now: the sprocket, the idler, the rollers on the frame and
// the road wheels on their arms. Each is as big as the outside of the belt lying on it.
void Rig::track_discs(std::vector<TrackDisc> &out) const {
	out.clear();
	const TrackSpec &t = spec_.track;
	const auto on_frame = [&](Vec2 at, double r) {
		TrackDisc d;
		const b2Pos p = b2Body_GetWorldPoint(chassis_, v2(at.x, at.y));
		const b2Vec2 v = b2Body_GetWorldPointVelocity(chassis_, p);
		d.c = { double(p.x), double(p.y) };
		d.v = { double(v.x), double(v.y) };
		d.r = r + t.thickness;
		d.body = chassis_;
		out.push_back(d);
	};
	on_frame(t.sprocket, t.sprocket_radius);
	// the idler rides on its arm: pushed back toward the sprocket as far as its recoil spring has given
	const bool placed = t.idler_way.x != 0.0 || t.idler_way.y != 0.0;   // square to its arm, as the garage laid it
	const double ix = placed ? t.idler_way.x : t.sprocket.x - t.idler.x, iy = placed ? t.idler_way.y : t.sprocket.y - t.idler.y;
	const double il = std::max(1e-6, std::hypot(ix, iy));
	on_frame({ t.idler.x + ix / il * track_.recoil, t.idler.y + iy / il * track_.recoil }, t.idler_radius);
	for (const Vec2 &r : t.rollers) on_frame(r, t.roller_radius);
	for (int i : t.stations) {
		if (i < 0 || size_t(i) >= stations_.size()) continue;
		TrackDisc d;
		const b2Pos p = b2Body_GetPosition(stations_[i].wheel);
		const b2Vec2 v = b2Body_GetLinearVelocity(stations_[i].wheel);
		d.c = { double(p.x), double(p.y) };
		d.v = { double(v.x), double(v.y) };
		d.r = spec_.stations[i].tyre.radius + t.thickness;
		d.station = i;
		out.push_back(d);
	}
}

// The outside of the belt: the hull round every disc, anticlockwise. owner: for each corner, the disc it lies on.
std::vector<Vec2> Rig::track_loop(const std::vector<TrackDisc> &discs, std::vector<int> *owner) const {
	std::vector<Corner> pts;
	for (size_t k = 0; k < discs.size(); k++)
		for (int j = 0; j < kDiscPoints; j++) {
			const double a = 2.0 * M_PI * (j + 0.5) / kDiscPoints;
			pts.push_back({ { discs[k].c.x + discs[k].r * std::cos(a), discs[k].c.y + discs[k].r * std::sin(a) }, int(k) });
		}
	std::sort(pts.begin(), pts.end(), [](const Corner &a, const Corner &b) { return a.p.x < b.p.x || (a.p.x == b.p.x && a.p.y < b.p.y); });
	std::vector<Corner> hull(2 * pts.size());
	size_t k = 0;
	for (size_t i = 0; i < pts.size(); i++) {
		while (k >= 2 && cross(hull[k - 2].p, hull[k - 1].p, pts[i].p) <= 0.0) k--;
		hull[k++] = pts[i];
	}
	for (size_t i = pts.size() - 1, lower = k + 1; i > 0; i--) {
		while (k >= lower && cross(hull[k - 2].p, hull[k - 1].p, pts[i - 1].p) <= 0.0) k--;
		hull[k++] = pts[i - 1];
	}
	hull.resize(k > 0 ? k - 1 : 0);
	std::vector<Vec2> out;
	if (owner) owner->clear();
	for (const Corner &c : hull) {
		out.push_back(c.p);
		if (owner) owner->push_back(c.disc);
	}
	return out;
}

// The top run is not pulled straight: between the wheels that hold it up it hangs on its own weight, as a chain
// does, by w s^2 / (8 T) over a span s, so the slacker it is set the deeper it sags, and it comes down onto the
// return rollers (or any road wheel) that stand under it and rides on them. It leaves the sprocket and the
// idler (discs 0 and 1) leaning down into that sag. loop and owner are the hull from track_loop, anticlockwise;
// they are changed in place. tension: one track's pull now (a floor stands in for a slack belt's own stiffness).
void Rig::track_drape(std::vector<Vec2> &loop, std::vector<int> &owner, const std::vector<TrackDisc> &discs, double tension) const {
	const size_t m = loop.size();
	if (m < 3 || discs.size() < 2 || owner.size() != m) return;
	const double w = spec_.track.kg_per_m * kGravity;
	const double T = std::max(kLeastTension, tension);
	// the top runs from the end on the right back over to the end on the left (the loop goes anticlockwise)
	const int R = discs[0].c.x >= discs[1].c.x ? 0 : 1, L = 1 - R;
	size_t r_last = m, l_first = m;
	for (size_t i = 0; i < m; i++)
		if (owner[i] == R && owner[(i + 1) % m] != R) r_last = i;
	if (r_last == m) return;
	size_t top = 0; // corners between leaving R and reaching L
	for (size_t k = 1; k < m; k++) {
		const size_t i = (r_last + k) % m;
		if (owner[i] == L) { l_first = i; break; }
		if (owner[i] == R) return;
		top++;
	}
	if (l_first == m) return;
	const auto angle_of = [&](int d, const Vec2 &p) { return std::atan2(p.y - discs[d].c.y, p.x - discs[d].c.x); };
	const auto rot = [](Vec2 v, double a) { return Vec2{ v.x * std::cos(a) - v.y * std::sin(a), v.x * std::sin(a) + v.y * std::cos(a) }; };
	struct Span { Vec2 p1, p2; double sag; double a1, a2; };
	// one span from disc A over to disc B: where it leaves A and lands on B, and how deep it hangs
	const auto span = [&](int A, int B) {
		const TrackDisc &a = discs[A], &b = discs[B];
		const double dx = b.c.x - a.c.x, dy = b.c.y - a.c.y, d = std::max(1e-6, std::hypot(dx, dy));
		const double th = std::atan2(dy, dx) - std::acos(std::clamp((a.r - b.r) / d, -1.0, 1.0));
		const Vec2 n = { std::cos(th), std::sin(th) };
		Span sp;
		sp.p1 = { a.c.x + a.r * n.x, a.c.y + a.r * n.y };
		sp.p2 = { b.c.x + b.r * n.x, b.c.y + b.r * n.y };
		sp.sag = 0.0;
		for (int it = 0; it < 3; it++) { // it leans down off A and comes up onto B by the sag's own slope at its ends
			const double s = std::hypot(sp.p2.x - sp.p1.x, sp.p2.y - sp.p1.y);
			sp.sag = std::min(0.45 * s, w * s * s / (8.0 * T));
			const double lean = std::atan(4.0 * sp.sag / std::max(1e-6, s));
			const Vec2 n1 = rot(n, lean), n2 = rot(n, -lean);
			sp.p1 = { a.c.x + a.r * n1.x, a.c.y + a.r * n1.y };
			sp.p2 = { b.c.x + b.r * n2.x, b.c.y + b.r * n2.y };
			sp.a1 = std::atan2(n1.y, n1.x);
			sp.a2 = std::atan2(n2.y, n2.x);
		}
		return sp;
	};
	const auto chain_y = [](const Span &sp, double x, bool &over) {
		const double lo = std::min(sp.p1.x, sp.p2.x), hi = std::max(sp.p1.x, sp.p2.x);
		over = x > lo && x < hi && hi - lo > 1e-6;
		const double u = over ? (x - sp.p1.x) / (sp.p2.x - sp.p1.x) : 0.0;
		return sp.p1.y + (sp.p2.y - sp.p1.y) * u - 4.0 * sp.sag * u * (1.0 - u);
	};
	// the wheels it rests on, right to left: whichever stands up into the hanging run, deepest first
	std::vector<int> holds = { R, L };
	std::vector<bool> used(discs.size(), false);
	used[R] = used[L] = true;
	for (size_t round = 0; round < discs.size(); round++) {
		int best = -1;
		size_t at = 0;
		double deepest = 1e-4;
		for (size_t h = 0; h + 1 < holds.size(); h++) {
			const Span sp = span(holds[h], holds[h + 1]);
			for (size_t k = 0; k < discs.size(); k++) {
				if (used[k]) continue;
				bool over = false;
				const double y = chain_y(sp, discs[k].c.x, over);
				const double into = discs[k].c.y + discs[k].r - y;
				if (over && into > deepest) { deepest = into; best = int(k); at = h + 1; }
			}
		}
		if (best < 0) break;
		holds.insert(holds.begin() + long(at), best);
		used[best] = true;
	}
	std::vector<Span> spans;
	for (size_t h = 0; h + 1 < holds.size(); h++) spans.push_back(span(holds[h], holds[h + 1]));
	// the new top: round R on from where the hull left it, each span hanging, round each wheel it rests on, onto L.
	// The hull's own corners on R and L are sampled round each wheel; any lying past where the hanging run now
	// leaves R, or before where it lands on L, are dropped, so the loop never doubles back on itself there.
	const auto ahead = [](double from, double to) { // how far anticlockwise from one angle round to the other
		double turn = std::fmod(to - from, 2.0 * M_PI);
		return turn < 0.0 ? turn + 2.0 * M_PI : turn;
	};
	std::vector<Vec2> kept;
	std::vector<int> own;
	for (size_t k = 0; k < m - top; k++) {
		const size_t i = (l_first + k) % m;
		kept.push_back(loop[i]);
		own.push_back(owner[i]);
	}
	const double leaves = spans.front().a1, lands = spans.back().a2;
	size_t first = 0, last = kept.size();
	while (first + 1 < last && own[first] == L && ahead(lands, angle_of(L, kept[first])) > M_PI) first++;
	while (last > first + 1 && own[last - 1] == R && ahead(angle_of(R, kept[last - 1]), leaves) > M_PI) last--;
	std::vector<Vec2> run(kept.begin() + long(first), kept.begin() + long(last));
	std::vector<int> by(own.begin() + long(first), own.begin() + long(last));
	const auto put = [&](Vec2 p, int d) { // no two corners on one spot
		if (!run.empty() && std::hypot(p.x - run.back().x, p.y - run.back().y) < 1e-6) return;
		run.push_back(p);
		by.push_back(d);
	};
	const auto arc = [&](int d, double from, double to) { // round wheel d anticlockwise, from excluded, to included
		const double turn = ahead(from, to);
		if (turn > M_PI) return;
		const int steps = std::max(1, int(std::ceil(turn / (2.0 * M_PI / kDiscPoints))));
		for (int j = 1; j <= steps; j++) {
			const double a = from + turn * j / steps;
			put({ discs[d].c.x + discs[d].r * std::cos(a), discs[d].c.y + discs[d].r * std::sin(a) }, d);
		}
	};
	if (by.back() == R) arc(R, angle_of(R, run.back()), leaves);
	for (size_t h = 0; h < spans.size(); h++) {
		const Span &sp = spans[h];
		put(sp.p1, holds[h]);
		const int bits = 10;
		for (int j = 1; j < bits; j++) {
			const double u = double(j) / bits;
			put({ sp.p1.x + (sp.p2.x - sp.p1.x) * u, sp.p1.y + (sp.p2.y - sp.p1.y) * u - 4.0 * sp.sag * u * (1.0 - u) }, u < 0.5 ? holds[h] : holds[h + 1]);
		}
		put(sp.p2, holds[h + 1]);
		if (h + 1 < spans.size()) arc(holds[h + 1], sp.a2, spans[h + 1].a1);
	}
	if (by.front() == L) { // round L from where it lands to the first kept corner on it (that corner is the loop's start)
		const double turn = ahead(lands, angle_of(L, run.front()));
		if (turn <= M_PI) {
			const int steps = int(std::ceil(turn / (2.0 * M_PI / kDiscPoints)));
			for (int j = 1; j < steps; j++) {
				const double a = lands + turn * j / steps;
				put({ discs[L].c.x + discs[L].r * std::cos(a), discs[L].c.y + discs[L].r * std::sin(a) }, L);
			}
		}
	}
	loop.swap(run);
	owner.swap(by);
}

static double perimeter(const std::vector<Vec2> &loop) {
	double sum = 0.0;
	for (size_t i = 0; i < loop.size(); i++) {
		const Vec2 &a = loop[i], &b = loop[(i + 1) % loop.size()];
		sum += std::hypot(b.x - a.x, b.y - a.y);
	}
	return sum;
}

void Rig::build_track(b2WorldId world) {
	track_ = Track();
	tracked_.assign(stations_.size(), false);
	if (!spec_.has_track) return;
	const TrackSpec &t = spec_.track;
	for (int i : t.stations)
		if (i >= 0 && size_t(i) < stations_.size()) tracked_[i] = true;
	std::vector<TrackDisc> discs;
	track_discs(discs);
	std::vector<int> owner;
	track_.loop = track_loop(discs, &owner);
	track_.fitted = track_.length = perimeter(track_.loop);
	track_.drawn = track_.loop;
	track_drape(track_.drawn, owner, discs, t.tension);
	// the belt and every wheel it spins, turning at the sprocket: each wheel's spin brought to belt speed
	double moving = t.kg_per_m * track_.fitted * t.count;
	moving += 0.5 * (t.sprocket_radius * t.sprocket_radius + t.idler_radius * t.idler_radius) * 120.0 * t.count / (t.sprocket_radius * t.sprocket_radius); // the sprocket and idler wheels
	for (int i : t.stations) {
		if (i < 0 || size_t(i) >= stations_.size()) continue;
		const TyreSpec &w = spec_.stations[i].tyre;
		moving += w.inertia * w.count / (w.radius * w.radius);
	}
	track_.inertia = moving * t.sprocket_radius * t.sprocket_radius;
	b2BodyDef bd = b2DefaultBodyDef();
	bd.type = b2_dynamicBody;
	bd.enableSleep = false;
	const b2Pos at = b2Body_GetWorldPoint(chassis_, v2(t.sprocket.x, t.sprocket.y));
	bd.position = at;
	track_.sprocket = b2CreateBody(world, &bd);
	b2Body_SetMassData(track_.sprocket, { 1.0f, v2(0, 0), float(track_.inertia) }); // its weight is on the frame already
	b2RevoluteJointDef hinge = b2DefaultRevoluteJointDef();
	hinge.base.bodyIdA = chassis_;
	hinge.base.bodyIdB = track_.sprocket;
	hinge.base.localFrameA.p = v2(t.sprocket.x, t.sprocket.y);
	hinge.base.localFrameB.p = v2(0, 0);
	hinge.enableMotor = true;
	hinge.motorSpeed = 0.0f;
	hinge.maxMotorTorque = 0.0f;
	track_.hinge = b2CreateRevoluteJoint(world, &hinge);
	track_.off = t.off;
}

void Rig::set_track_off(bool off) {
	if (!has_track()) return;
	track_.off = off;
	track_.loose_for = 0.0;
	track_.recoil = 0.0;
	track_.state = TyreState();
	if (!off) { // put back on, adjusted as it was fitted: what the loop now is, it is cut to
		std::vector<TrackDisc> discs;
		track_discs(discs);
		track_.length = perimeter(track_loop(discs, nullptr));
	}
}

// The wheels a station's track pod's belt goes round, where they are now: the hub's sprocket (the station's own
// wheel, which the driveline turns), then the pod's idlers and bogie wheels, carried by the pod.
void Rig::pod_discs(size_t i, std::vector<TrackDisc> &out) const {
	out.clear();
	const Station &st = stations_[i];
	const PodSpec &p = spec_.stations[i].pod;
	TrackDisc hub;
	const b2Pos c = b2Body_GetPosition(st.wheel);
	const b2Vec2 v = b2Body_GetLinearVelocity(st.wheel);
	hub.c = { double(c.x), double(c.y) };
	hub.v = { double(v.x), double(v.y) };
	hub.r = p.sprocket_radius + p.belt.thickness;
	hub.station = int(i);
	out.push_back(hub);
	for (size_t k = 0; k < p.wheels.size(); k++) {
		TrackDisc d;
		const b2Pos at = b2Body_GetWorldPoint(st.pod, v2(p.wheels[k].x, p.wheels[k].y));
		const b2Vec2 w = b2Body_GetWorldPointVelocity(st.pod, at);
		d.c = { double(at.x), double(at.y) };
		d.v = { double(w.x), double(w.y) };
		d.r = (k < p.radii.size() ? p.radii[k] : 0.1) + p.belt.thickness;
		d.body = st.pod;
		out.push_back(d);
	}
}

// Fit each pod's belt as the rig is set down: cut to go round its wheels as they stand.
void Rig::fit_pods() {
	for (size_t i = 0; i < stations_.size(); i++) {
		Station &st = stations_[i];
		if (B2_IS_NULL(st.pod)) continue;
		st.belt = Track();
		std::vector<TrackDisc> discs;
		pod_discs(i, discs);
		st.belt.loop = track_loop(discs, nullptr);
		st.belt.drawn = st.belt.loop;
		st.belt.fitted = st.belt.length = perimeter(st.belt.loop);
	}
}

// A track pod: its anti-torque arm holds it level against the frame (stiffer past its stops), and its belt does what
// a crawler track's does, driven round by the hub's sprocket. What the ground does to the belt comes back to the
// sprocket as a torque against the drive, and to the pod at the hub.
void Rig::pod_forces(Ground &ground, double dt, size_t i) {
	Station &st = stations_[i];
	const PodSpec &p = spec_.stations[i].pod;
	double pitch = double(b2Rot_GetAngle(b2Body_GetRotation(st.pod)) - b2Rot_GetAngle(b2Body_GetRotation(chassis_)));
	while (pitch > M_PI) pitch -= 2.0 * M_PI;
	while (pitch < -M_PI) pitch += 2.0 * M_PI;
	st.pod_pitch = pitch;
	const double turning = double(b2Body_GetAngularVelocity(st.pod) - b2Body_GetAngularVelocity(chassis_));
	double hold = -p.hold * pitch - p.hold_damping * turning;
	const double past = std::fabs(pitch) - p.swing;
	if (past > 0.0) hold -= (pitch > 0.0 ? 1.0 : -1.0) * p.hold * 20.0 * past + p.hold_damping * 4.0 * turning;
	b2Body_ApplyTorque(st.pod, float(hold), true);
	b2Body_ApplyTorque(chassis_, float(-hold), true);

	Track &tr = st.belt;
	const double rs = p.sprocket_radius;
	tr.speed = -double(b2Body_GetAngularVelocity(st.wheel) - b2Body_GetAngularVelocity(st.pod)) * rs;
	// the pod's wheels and the belt's bending lose what a crawler track's do: friction on the hub with the brake
	const StationSpec &ss = spec_.stations[i];
	const double clamp = std::max(controls.brake * ss.brake_torque, controls.handbrake ? ss.handbrake_torque : 0.0);
	const double friction = (p.belt.loss * tr.load + p.belt.loss_per_tension * std::max(0.0, tr.tension) * p.belt.count) * (1.0 + std::fabs(tr.speed) / kLossDoublesAt) * rs;
	b2RevoluteJoint_SetMaxMotorTorque(st.axle, float(clamp + friction));
	tr.travel += tr.speed * dt;
	tr.drive = st.drive_torque;
	tr.thrown = 0.0;
	std::vector<TrackDisc> discs;
	pod_discs(i, discs);
	belt_forces(ground, dt, tr, p.belt, discs, st.wheel, st.pod, discs[0].c, std::fabs(st.drive_torque) / rs / std::max(1, p.belt.count), false);
}

// Belt speed, forward positive, from how fast the sprocket turns against the frame.
static double belt_speed(b2BodyId sprocket, b2BodyId chassis, double radius) {
	return -double(b2Body_GetAngularVelocity(sprocket) - b2Body_GetAngularVelocity(chassis)) * radius;
}

void Rig::track_forces(Ground &ground, double dt, double drive_torque, double brake_force) {
	Track &tr = track_;
	const TrackSpec &t = spec_.track;
	const double rs = t.sprocket_radius;
	tr.speed = belt_speed(tr.sprocket, chassis_, rs);
	tr.travel += tr.speed * dt;
	tr.drive = drive_torque;
	tr.thrown = 0.0;
	// the driveline turns the sprocket and leans on the frame the other way; the brake holds the sprocket to the frame
	b2Body_ApplyTorque(tr.sprocket, float(-drive_torque), true);
	b2Body_ApplyTorque(chassis_, float(drive_torque), true);
	// The pins and wheels turn stiffly: their losses (last step's load and tension, more the faster the belt runs) act
	// on the sprocket's hinge as friction does, with the brake, so a stopped rig rocking on its springs does not set the
	// belt swinging round to and fro on its own weight.
	const double friction = (t.loss * tr.load + t.loss_per_tension * std::max(0.0, tr.tension) * t.count) * (1.0 + std::fabs(tr.speed) / kLossDoublesAt) * rs;
	b2RevoluteJoint_SetMaxMotorTorque(tr.hinge, float(tr.off ? 0.0 : brake_force * rs + friction));

	std::vector<TrackDisc> discs;
	track_discs(discs);
	const b2Pos axle = b2Body_GetWorldPoint(chassis_, v2(t.sprocket.x, t.sprocket.y));
	belt_forces(ground, dt, tr, t, discs, tr.sprocket, chassis_, { double(axle.x), double(axle.y) }, std::fabs(drive_torque) / rs / std::max(1, t.count), true);
}

void Rig::belt_forces(Ground &ground, double dt, Track &tr, const TrackSpec &t, std::vector<TrackDisc> &discs, b2BodyId spin, b2BodyId grip_body, Vec2 axle, double drive_pull, bool can_break) {
	const double rs = t.sprocket_radius;
	std::vector<int> owner;
	tr.loop = track_loop(discs, &owner);
	tr.length = perimeter(tr.loop);
	tr.load = tr.thrust = tr.contact = tr.sinkage = tr.slip = 0.0;
	tr.material = -1;
	if (tr.off) {
		tr.tension = tr.pull = 0.0;
		tr.slack = 0.0;
		return;
	}

	// ---- tension: what the adjuster set, and what the loop has stretched or shrunk by since ----
	const double stretched = tr.length - tr.fitted;
	tr.tension = t.tension + t.give * stretched;
	// The idler's arm is held out by the recoil spring. When the belt pulls harder than the spring holds (a stone
	// caught in it, a wheel driven up into it) the arm swings back toward the sprocket, which shortens the loop by
	// about twice as much, until the spring holds again; it comes back out as the pull eases. Up against its stop the
	// belt takes it all again. The other way, a tensioner spring under the arm pushes it out, up to take_up, when the
	// loop goes looser than the adjuster set (a road wheel up into it): the track stays tight instead of hanging slack.
	// Backed off below snug (no tension set), the tensioner has nothing to push with.
	const double set = std::max(0.0, t.tension);
	const double out_rate = t.take_up > 0.0 ? set / t.take_up : 0.0;
	if (t.recoil > 0.0 && t.recoil_travel > 0.0 && (tr.recoil > 0.0 || tr.tension > set)) {
		const double holds = std::max(t.recoil, 1.5 * t.tension) + t.recoil_give * std::max(0.0, tr.recoil);
		const double moved = std::max(-std::max(0.0, tr.recoil), std::min(t.recoil_travel - tr.recoil, (tr.tension - holds) / (2.0 * t.give + t.recoil_give)));
		if ((tr.tension > holds && moved > 0.0) || (tr.recoil > 0.0 && moved < 0.0)) {
			tr.recoil += moved;
			tr.tension -= 2.0 * t.give * moved;
		}
	}
	if (out_rate > 0.0 && tr.recoil <= 0.0) {
		const double pushes = set + out_rate * tr.recoil;   // the tensioner's push, less the further out it has gone
		const double moved = std::max(-t.take_up - tr.recoil, std::min(-tr.recoil, (tr.tension - pushes) / (2.0 * t.give + out_rate)));
		if ((tr.tension < pushes && moved < 0.0) || (tr.recoil < 0.0 && moved > 0.0)) {
			tr.recoil += moved;
			tr.tension -= 2.0 * t.give * moved;
		}
	}
	tr.slack = 0.0;
	if (tr.tension < 0.0) {
		tr.slack = -tr.tension / t.give;
		tr.tension = 0.0;
	}
	tr.pull = tr.tension + drive_pull;
	const double pins = t.strength * std::max(0.0, strength_[3]);
	if (can_break && pins > 0.0 && tr.pull > pins) { // a pin shears: the track comes apart and runs off
		breaks_.push_back({ -2, BreakKind::TrackSnapped, tr.pull });
		tr.off = true;
		return;
	}
	// the top run hangs between the wheels holding it up, the slacker the deeper (the length above is the belt pulled
	// straight round them all: what it sags by is the give of a chain, not stretch). It bears on those wheels as it
	// lies; the ground below is met by the loop pulled straight, whose bottom is the same and which stays convex.
	std::vector<int> hung = owner;
	tr.drawn = tr.loop;
	if (&tr == &track_) track_drape(tr.drawn, hung, discs, tr.tension); // (a pod's belt runs tight round its triangle)
	// The tight belt wrapped round each wheel pulls it in toward the loop: a road wheel hanging below the run is held up.
	// Round a closed loop these sum to nothing, so whatever lands on the frame's own wheels balances the road wheels.
	if (tr.tension > 0.0 && tr.drawn.size() >= 3) {
		const size_t m = tr.drawn.size();
		std::vector<Vec2> wrap(discs.size());
		auto dir = [&](size_t e) {
			const Vec2 &a = tr.drawn[e % m], &b = tr.drawn[(e + 1) % m];
			const double l = std::max(1e-9, std::hypot(b.x - a.x, b.y - a.y));
			return Vec2{ (b.x - a.x) / l, (b.y - a.y) / l };
		};
		const double T = tr.tension * std::max(1, t.count);
		for (size_t i = 0; i < m; i++) {
			const Vec2 din = dir(i + m - 1), dout = dir(i);
			wrap[hung[i]].x += T * (dout.x - din.x);
			wrap[hung[i]].y += T * (dout.y - din.y);
		}
		for (size_t k = 0; k < discs.size(); k++) {
			if (discs[k].station >= 0)
				b2Body_ApplyForceToCenter(stations_[discs[k].station].wheel, v2(wrap[k].x, wrap[k].y), true);
			else
				b2Body_ApplyForce(discs[k].body, v2(wrap[k].x, wrap[k].y), { discs[k].c.x, discs[k].c.y }, true);
		}
	}
	// every jolt that lets it run too slack works it further off the teeth; held tight it settles back slowly
	// set stronger in the damage settings, the teeth and horns keep it on through that much more slack
	const double loose_limit = t.loose_limit * std::max(1e-6, strength_[3]);
	if (tr.slack > loose_limit && std::fabs(tr.speed) > 0.5) tr.loose_for += dt * tr.slack / loose_limit;
	else tr.loose_for = std::max(0.0, tr.loose_for - 0.2 * dt);
	if (can_break && tr.loose_for > kComesOffIn && strength_[3] > 0.0) { // too slack for the teeth and horns to hold: it climbs off
		breaks_.push_back({ -2, BreakKind::TrackThrown, tr.slack });
		tr.off = true;
		return;
	}

	const size_t n = tr.loop.size();
	if (n < 3) return;
	// each edge: its outward normal and length
	std::vector<Vec2> out_n(n), dir(n);
	std::vector<double> len(n);
	double x_lo = 1e18, x_hi = -1e18, y_lo = 1e18, cx = 0.0;
	for (size_t i = 0; i < n; i++) {
		const Vec2 &a = tr.loop[i], &b = tr.loop[(i + 1) % n];
		const double dx = b.x - a.x, dy = b.y - a.y, l = std::max(1e-9, std::hypot(dx, dy));
		len[i] = l;
		dir[i] = { dx / l, dy / l };
		out_n[i] = { dy / l, -dx / l };
		x_lo = std::min(x_lo, a.x);
		x_hi = std::max(x_hi, a.x);
		y_lo = std::min(y_lo, a.y);
		cx += a.x;
	}
	cx /= double(n);
	const double tension = std::max(kLeastTension, tr.tension);
	const double width = t.width; // one track: pressures are worked out for one
	// How stiff the belt is at a point along edge i: on a wheel, the shoe and the wheel's rubber; between two
	// wheels, a string pulled tight bowing up into the gap under a spread load, q = 2 T y / (a b).
	const auto stiffness = [&](size_t i, double u) {
		const int A = owner[i], B = owner[(i + 1) % n];
		if (A == B) return t.pad_stiffness;
		const double a = std::max(kShortestSpan, u * len[i]), b = std::max(kShortestSpan, (1.0 - u) * len[i]);
		const double span = 2.0 * tension / (width * a * b);
		// the shoes are rigid plates pinned end to end, and the road wheels run on them in pairs close together: a
		// run between two wheels never gives like a bare string (soft ground stood up into the belt, a step at each wheel)
		return std::max(kShoesSpread * t.pad_stiffness, 1.0 / (1.0 / t.pad_stiffness + 1.0 / span));
	};
	// The lowest edge over x that faces down, and how far along it x is.
	const auto under = [&](double x, size_t &edge, double &u, double &y) {
		bool found = false;
		for (size_t i = 0; i < n; i++) {
			if (out_n[i].y >= -0.05) continue;
			const Vec2 &a = tr.loop[i], &b = tr.loop[(i + 1) % n];
			const double lo = std::min(a.x, b.x), hi = std::max(a.x, b.x);
			if (x < lo || x > hi || hi - lo < 1e-9) continue;
			const double f = (x - a.x) / (b.x - a.x);
			const double yy = a.y + (b.y - a.y) * f;
			if (!found || yy < y) {
				found = true;
				edge = i;
				u = f;
				y = yy;
			}
		}
		return found;
	};

	// ---- 1. where the shoes press harder than the soil can carry, it gives way (as under a tyre) ----
	const double dx = kColumnWidth;
	const double along_v = b2Body_GetLinearVelocity(grip_body).x; // how fast the track runs over the ground
	const int64_t i0 = int64_t(std::floor(x_lo / dx)), i1 = int64_t(std::ceil(x_hi / dx));
	double spilled = 0.0, spilled_at = 0.0;
	const auto give_way = [&](int64_t i) {
		Column *c = ground.at(i);
		if (!c) return;
		size_t e = 0;
		double u = 0.0, y = 0.0;
		if (!under(double(i) * dx, e, u, y)) return;
		const double k = stiffness(e, u);
		for (int layer = 0; layer < kMaxLayers && c->count > 0; layer++) {
			const SoilMaterial &m = ground.material(c->layers[0].material);
			if (m.rigid) return;
			const double clear = c->top - y;
			if (clear <= 0.0) return;
			double z0 = c->layers[0].sink;
			if (c->count > 1) z0 += c->layers[1].sink * std::max(0.0, 1.0 - double(c->layers[0].thickness) / width);
			const double firm = ground.patch(c->layers[0].material, double(i) * dx).firm * Ground::rolling_bears(along_v, m);
			if (k * clear <= firm * m.bearing(z0, width)) return;
			double lo = 0.0, hi = clear;
			for (int it = 0; it < 20; it++) {
				const double mid = 0.5 * (lo + hi);
				if (k * (clear - mid) > firm * m.bearing(z0 + mid, width)) lo = mid; else hi = mid;
			}
			const double wanted = 0.5 * (lo + hi);
			const bool whole_layer = c->count > 1 && wanted >= double(c->layers[0].thickness);
			const double dh = whole_layer ? double(c->layers[0].thickness) : wanted;
			// a run of belt that leans (up to the idler or the sprocket) shoves soil ahead of it as well as down
			const double along = dh * out_n[e].x * out_n[e].x;
			if (along > 1e-6) {
				const int64_t away = i + (out_n[e].x > 0.0 ? 1 : -1);
				double off = 0.0;
				ground.shove(i, along, away, width, &off);
				spilled += off;
				spilled_at += off * double(away) * dx;
			}
			ground.press(i, dh - along);
			if (!whole_layer) return;
		}
	};
	const int64_t middle = int64_t(std::llround(cx / dx));
	for (int64_t i = middle; i <= i1; i++) give_way(i);
	for (int64_t i = middle - 1; i >= i0; i--) give_way(i);
	(void)spilled;
	(void)spilled_at;

	// ---- 2. every bit of ground inside the loop pushes on the belt over it ----
	struct Sample {
		Vec2 at, n_in, t;
		double sigma, tau_lim, ds;
		size_t edge;
		double u;
		int up;       // a wheel up out of the line that the belt is pressed against here, or -1
		double on_up; // Pa of sigma that wheel takes
		uint8_t material;
	};
	static thread_local std::vector<Sample> samples;
	samples.clear();
	const double mu_scale = t.rubber + (1.0 - t.rubber) * kSteelOnTheGround;
	double load_ds = 0.0, slip_sum = 0.0, length = 0.0, tau_lim_ds = 0.0;
	double load_by_material[256] = {};
	for (int64_t i = i0 - 1; i <= i1 && samples.size() < size_t(kMaxSamples); i++) {
		const Column *a = ground.at(i), *b = ground.at(i + 1);
		if (!a || !b || a->count == 0 || b->count == 0) continue;
		const double ax = double(i) * dx, ay = a->top, rise = b->top - a->top;
		if (std::max(ay, b->top) < y_lo) continue;
		const double seg = std::sqrt(dx * dx + rise * rise);
		const int parts = std::min(40, std::max(2, int(std::ceil(seg / (0.5 * dx)))));
		for (int s = 0; s < parts; s++) {
			const double f = (s + 0.5) / parts;
			const Vec2 g = { ax + dx * f, ay + rise * f };
			// inside the loop if behind every edge; the edge it is least far behind is the one it presses on
			double nearest = -1e18;
			size_t e = 0;
			bool inside = true;
			for (size_t k = 0; k < n; k++) {
				const double d = (g.x - tr.loop[k].x) * out_n[k].x + (g.y - tr.loop[k].y) * out_n[k].y;
				if (d > 0.0) {
					inside = false;
					break;
				}
				if (d > nearest) {
					nearest = d;
					e = k;
				}
			}
			if (!inside) continue;
			const double depth = -nearest;
			const double u = std::max(0.0, std::min(1.0, ((g.x - tr.loop[e].x) * dir[e].x + (g.y - tr.loop[e].y) * dir[e].y) / len[e]));
			const Vec2 n_in = { -out_n[e].x, -out_n[e].y };
			const TrackDisc &da = discs[owner[e]], &db = discs[owner[(e + 1) % n]];
			const Vec2 carrier = { da.v.x + (db.v.x - da.v.x) * u, da.v.y + (db.v.y - da.v.y) * u };
			const double closing = carrier.x * out_n[e].x + carrier.y * out_n[e].y;
			// Pushed up into the gap between two wheels, the belt meets any wheel standing a little up out of the
			// line: so far it bows as a string, and from there on it is pressed against that wheel.
			const int A = owner[e], B = owner[(e + 1) % n];
			int up = -1;
			double into = 0.0;
			if (A != B)
				for (size_t k = 0; k < discs.size(); k++) {
					if (int(k) == A || int(k) == B || discs[k].station < 0) continue;
					const double ex = g.x - discs[k].c.x;
					if (ex * ex >= discs[k].r * discs[k].r) continue;
					const double d = g.y - (discs[k].c.y - std::sqrt(discs[k].r * discs[k].r - ex * ex));
					if (d > into) {
						into = std::min(d, depth);
						up = int(k);
					}
				}
			const double k = stiffness(e, u);
			const double squeeze = (1.0 + kPadLoss * std::tanh(closing / kHysteresisSpeed));
			double sigma = std::max(0.0, k * (depth - into) * squeeze + k * kPadDamping * closing);
			double on_up = 0.0;
			if (up >= 0) {
				const double closing_up = discs[up].v.x * out_n[e].x + discs[up].v.y * out_n[e].y;
				on_up = std::max(0.0, t.pad_stiffness * (into * squeeze + kPadDamping * closing_up));
				sigma += on_up;
			}
			if (sigma <= 0.0) continue;
			const Column *under_col = f < 0.5 ? a : b;
			const Patch here = ground.patch(under_col->layers[0].material, f < 0.5 ? ax : ax + dx);
			const Layer &top = under_col->layers[0];
			const SoilMaterial &m = ground.material(top.material);
			// steel slides on bare rock and roads; on soil the bars of the shoes grip it as a lugged tyre does
			const double rubber = m.rubber_mu_at(here) * (m.rigid ? mu_scale : 1.0) * sigma;
			double tau_lim = rubber;
			if (!m.rigid) {
				const double soil = m.cohesion_at(here) + sigma * m.tan_phi_at(here);
				const double bite = std::min(1.0, double(top.sink) / std::max(1e-3, t.grouser));
				tau_lim = std::min(rubber, soil) * (1.0 - bite) + soil * bite;
			}
			const double ds = seg / parts;
			const Vec2 tan = dir[e];
			samples.push_back({ g, n_in, tan, sigma, tau_lim, ds, e, u, up, on_up, top.material });
			// the shoes there move with what carries them and round the loop with the belt
			const double slip = carrier.x * tan.x + carrier.y * tan.y - tr.speed;
			load_ds += sigma * ds;
			slip_sum += sigma * ds * slip;
			tau_lim_ds += tau_lim * ds;
			length += ds;
			load_by_material[top.material] += sigma * ds;
		}
	}
	if (samples.empty()) {
		tr.state.shear *= std::exp(-dt / 0.05);
		return;
	}
	int dominant = 0;
	for (int k = 1; k < 256; k++)
		if (load_by_material[k] > load_by_material[dominant]) dominant = k;
	const SoilMaterial &dom = ground.material(uint8_t(dominant));
	const double slip = slip_sum / load_ds;
	const double total_width = width * t.count;
	const double load = load_ds * total_width;

	// ---- 3. shear: the soil under the whole length on the ground is sheared by the slip, as under a tyre ----
	const double rolling = std::fabs(tr.speed);
	const double shear_rate = slip - tr.state.shear * rolling / (0.5 * std::max(length, 0.05));
	tr.state.shear += shear_rate * dt;
	const double shear_max = 8.0 * dom.shear_k;
	tr.state.shear = std::max(-shear_max, std::min(shear_max, tr.state.shear));
	const double soil_stiffness = (tau_lim_ds / length) / dom.shear_k;
	const double carried = load / (kGravity * total_width * length);
	const double damping = 2.0 * kShearDamping * std::sqrt(soil_stiffness * carried);
	const double shear_abs = std::fabs(tr.state.shear), shear_sign = tr.state.shear < 0.0 ? -1.0 : 1.0;

	// ---- 4. hand it all on: the press to the wheels (or the frame) over it, the grip round the loop ----
	std::vector<Vec2> on_disc(discs.size());
	Vec2 grip;
	double belt_force = 0.0, shear_force = 0.0;
	for (const Sample &s : samples) {
		double tau = s.tau_lim * (1.0 - std::exp(-shear_abs / dom.shear_k)) * shear_sign + damping * shear_rate;
		tau = std::max(-s.tau_lim, std::min(s.tau_lim, tau));
		shear_force += std::fabs(tau) * s.ds;
		const double area = total_width * s.ds;
		if (s.up >= 0) {
			on_disc[s.up].x += s.on_up * s.n_in.x * area;
			on_disc[s.up].y += s.on_up * s.n_in.y * area;
		}
		const double spanned = s.sigma - s.on_up;
		const Vec2 press = { spanned * s.n_in.x * area, spanned * s.n_in.y * area };
		const int A = owner[s.edge], B = owner[(s.edge + 1) % n];
		if (discs[A].station < 0 && discs[B].station < 0) { // a run between two wheels on the frame bears on the frame where it is pressed
			b2Body_ApplyForce(discs[A].body, v2(press.x, press.y), { s.at.x, s.at.y }, true);
		} else {
			on_disc[A].x += press.x * (1.0 - s.u);
			on_disc[A].y += press.y * (1.0 - s.u);
			on_disc[B].x += press.x * s.u;
			on_disc[B].y += press.y * s.u;
		}
		grip.x -= tau * s.t.x * area;
		grip.y -= tau * s.t.y * area;
		belt_force -= tau * area;
	}
	for (size_t k = 0; k < discs.size(); k++) {
		if (on_disc[k].x == 0.0 && on_disc[k].y == 0.0) continue;
		if (discs[k].station >= 0) {
			b2Body_ApplyForceToCenter(stations_[discs[k].station].wheel, v2(on_disc[k].x, on_disc[k].y), true);
			stations_[discs[k].station].tyre.load = std::hypot(on_disc[k].x, on_disc[k].y);
		} else {
			b2Body_ApplyForce(discs[k].body, v2(on_disc[k].x, on_disc[k].y), { discs[k].c.x, discs[k].c.y }, true);
		}
	}
	// The grip pulls the belt round, and the belt pulls the sprocket: on the frame it comes in at the sprocket's axle.
	b2Pos at_axle;
	at_axle.x = axle.x;
	at_axle.y = axle.y;
	b2Body_ApplyForce(grip_body, v2(grip.x, grip.y), at_axle, true);
	// (the losses in the pins and wheels are the hinge's friction, set above)
	// (a positive torque on the sprocket holds it back when the belt runs forward)
	b2Body_ApplyTorque(spin, float(belt_force * rs), true);

	tr.load = load;
	tr.thrust = -belt_force;
	tr.contact = length;
	tr.slip = slip;
	tr.material = dominant;
	double behind = 0.0, ahead = 0.0;
	if (!dom.rigid && ground.height(x_lo - 0.3, behind) && ground.height(x_hi + 0.3, ahead)) {
		// the deepest the belt goes into the ground, against a line laid from the ground behind it to the ground ahead
		double deepest = 0.0;
		for (const Vec2 &p : tr.loop) {
			const double f = (p.x - (x_lo - 0.3)) / (x_hi - x_lo + 0.6);
			deepest = std::max(deepest, behind + (ahead - behind) * f - p.y);
		}
		tr.sinkage = deepest;
	}

	// ---- 5. digging: shoes slipping through loose soil carry some round between their bars and fling it ----
	if (dom.tread_fill > 0.0 && std::fabs(slip) > 1e-3) {
		const double working = 1.0 - std::exp(-shear_abs / dom.shear_k);
		const double grooves = t.grouser * t.grouser_void * dom.tread_fill * std::fabs(slip) * working;
		const double flung = shear_force / (dom.density * std::fabs(slip));
		tr.state.spoil += std::min(grooves, flung) * dt;
		tr.state.spoil_material = uint8_t(dominant);
	}
	if (tr.state.spoil >= kSpoilBatch) {
		// it comes off where the belt leaves the ground, at the back going forward and the front going back
		const double dir_x = slip > 0.0 ? 1.0 : -1.0;
		double end = dir_x > 0.0 ? -1e18 : 1e18;
		for (const Sample &s : samples) end = dir_x > 0.0 ? std::max(end, s.at.x) : std::min(end, s.at.x);
		const int64_t c0 = Ground::column_at(end - 0.3), c1 = Ground::column_at(end + 0.3);
		const double each = tr.state.spoil / (double(c1 - c0 + 1) * dx);
		std::vector<Removed> removed;
		for (int64_t i = c0; i <= c1; i++) ground.lower(i, each, &removed);
		const double range = std::max(0.3, std::min(6.0, slip * slip * kThrowAngleSine / kGravity));
		const double start = end + dir_x * 0.35;
		const int landing = std::max(1, int(range / dx));
		const double weight_sum = 0.5 * landing * (landing + 1);
		const int64_t first = Ground::column_at(start);
		double area = 0.0;
		for (const Removed &r : removed) {
			area += r.height * dx;
			for (int k = 0; k < landing; k++)
				ground.deposit(first + int64_t(dir_x) * k, r.material, r.height * double(landing - k) / weight_sum);
		}
		tr.thrown = area;
		tr.thrown_x = start;
		tr.thrown_speed = slip;
		tr.state.spoil = 0.0;
	}
}

} // namespace rr
