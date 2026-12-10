#include "rig.h"

#include <cmath>

namespace rr {

namespace {
const double kAirDensity = 1.2; // kg/m3

b2Vec2 v2(double x, double y) { return { float(x), float(y) }; }
b2Pos pos(double x, double y) {
	b2Pos p;
	p.x = x;
	p.y = y;
	return p;
}

// What a bar of the rig is to the collision world: it meets the ground, and nothing else.
b2ShapeDef bar_shape() {
	b2ShapeDef shape = b2DefaultShapeDef();
	shape.density = 0.0f;
	shape.updateBodyMass = false;
	shape.material.friction = 0.6f;
	shape.enablePreSolveEvents = true; // the world asks Sim whether each touch with the ground counts
	shape.filter.categoryBits = kFrameBit;
	shape.filter.maskBits = kGroundBit;
	return shape;
}
} // namespace

b2ShapeId Rig::add_tube(const TubeSpec &t) {
	const b2ShapeDef shape = bar_shape();
	const b2Capsule cap = { v2(t.a.x, t.a.y), v2(t.b.x, t.b.y), float(t.radius) };
	return b2CreateCapsuleShape(chassis_, &shape, &cap);
}

int Rig::tube_of(b2ShapeId shape) const {
	for (size_t i = 0; i < spec_.tubes.size(); i++)
		if (B2_ID_EQUALS(bars_[i].shape, shape)) return int(i);
	return -1;
}

// The tubes come first in bars_, so the old ones are taken off its front and the new ones put there.
void Rig::reshape(const std::vector<TubeSpec> &tubes, const std::vector<Vec2> &arm_pivots, const std::vector<Vec2> &shock_tops) {
	if (!exists()) return;
	const size_t old = spec_.tubes.size();
	for (size_t i = 0; i < old; i++) b2DestroyShape(bars_[i].shape, false);
	bars_.erase(bars_.begin(), bars_.begin() + long(old));
	std::vector<Bar> bent;
	for (const TubeSpec &t : tubes) bent.push_back({ chassis_, add_tube(t), t.a, t.b, t.radius });
	bars_.insert(bars_.begin(), bent.begin(), bent.end());
	spec_.tubes = tubes;
	for (size_t i = 0; i < stations_.size() && i < arm_pivots.size() && i < shock_tops.size(); i++) {
		spec_.stations[i].arm_pivot = arm_pivots[i];
		spec_.stations[i].shock_top = shock_tops[i];
		b2Joint_SetLocalFrameA(stations_[i].pivot, { v2(arm_pivots[i].x, arm_pivots[i].y), b2Rot_identity });
	}
}

void Rig::build(b2WorldId world, const RigSpec &spec, double x, double y) {
	destroy();
	spec_ = spec;
	driveline.set_spec(spec.driveline);

	// ---- the frame: every tube a solid bar, every mounted part a lump at its place ----
	double m = 0.0, mx = 0.0, my = 0.0;
	for (const TubeSpec &t : spec.tubes) {
		const double len = std::hypot(t.b.x - t.a.x, t.b.y - t.a.y), tm = len * t.kg_per_m;
		m += tm;
		mx += tm * 0.5 * (t.a.x + t.b.x);
		my += tm * 0.5 * (t.a.y + t.b.y);
	}
	for (const MountedMass &p : spec.masses) {
		m += p.mass;
		mx += p.mass * p.at.x;
		my += p.mass * p.at.y;
	}
	com_ = { mx / m, my / m };
	double inertia = 0.0;
	for (const TubeSpec &t : spec.tubes) {
		const double len = std::hypot(t.b.x - t.a.x, t.b.y - t.a.y), tm = len * t.kg_per_m;
		const double cx = 0.5 * (t.a.x + t.b.x) - com_.x, cy = 0.5 * (t.a.y + t.b.y) - com_.y;
		inertia += tm * len * len / 12.0 + tm * (cx * cx + cy * cy);
	}
	for (const MountedMass &p : spec.masses) {
		const double cx = p.at.x - com_.x, cy = p.at.y - com_.y;
		inertia += p.inertia + p.mass * (cx * cx + cy * cy);
	}

	b2BodyDef bd = b2DefaultBodyDef();
	bd.type = b2_dynamicBody;
	bd.position = pos(x, y);
	bd.enableSleep = false;
	chassis_ = b2CreateBody(world, &bd);
	const b2ShapeDef frame_shape = bar_shape();
	for (const TubeSpec &t : spec.tubes) bars_.push_back({ chassis_, add_tube(t), t.a, t.b, t.radius });
	b2Body_SetMassData(chassis_, { float(m), v2(com_.x, com_.y), float(inertia) });
	mass_ = m;

	// ---- wheel stations ----
	b2ShapeDef wheel_shape = b2DefaultShapeDef();
	wheel_shape.density = 0.0f;
	wheel_shape.updateBodyMass = false;
	wheel_shape.filter.categoryBits = kWheelBit;
	wheel_shape.filter.maskBits = 0; // the tyre model is the wheel's only contact with the ground
	stations_.clear();
	for (const StationSpec &s : spec.stations) {
		Station st;
		const double ax = s.hub.x - s.arm_pivot.x, ay = s.hub.y - s.arm_pivot.y, arm_len = std::hypot(ax, ay);

		bd.position = pos(x + s.arm_pivot.x, y + s.arm_pivot.y);
		st.arm = b2CreateBody(world, &bd);
		b2Capsule arm_cap = { v2(0, 0), v2(ax, ay), 0.03f };
		bars_.push_back({ st.arm, b2CreateCapsuleShape(st.arm, &frame_shape, &arm_cap), { 0.0, 0.0 }, { ax, ay }, double(arm_cap.radius) });
		b2Body_SetMassData(st.arm, { float(s.arm_mass), v2(0.5 * ax, 0.5 * ay), float(s.arm_mass * arm_len * arm_len / 12.0) });
		st.shock_on_arm = { ax * s.shock_on_arm, ay * s.shock_on_arm };

		bd.position = pos(x + s.hub.x, y + s.hub.y);
		st.wheel = b2CreateBody(world, &bd);
		b2Circle disc = { v2(0, 0), float(s.tyre.radius) };
		b2CreateCircleShape(st.wheel, &wheel_shape, &disc);
		b2Body_SetMassData(st.wheel, { float(s.tyre.mass * s.tyre.count + s.hub_mass), v2(0, 0), float(s.tyre.inertia * s.tyre.count) });

		b2RevoluteJointDef pivot = b2DefaultRevoluteJointDef();
		pivot.base.bodyIdA = chassis_;
		pivot.base.bodyIdB = st.arm;
		pivot.base.localFrameA.p = v2(s.arm_pivot.x, s.arm_pivot.y);
		pivot.base.localFrameB.p = v2(0, 0);
		st.pivot = b2CreateRevoluteJoint(world, &pivot);

		b2RevoluteJointDef axle = b2DefaultRevoluteJointDef();
		axle.base.bodyIdA = st.arm;
		axle.base.bodyIdB = st.wheel;
		axle.base.localFrameA.p = v2(ax, ay);
		axle.base.localFrameB.p = v2(0, 0);
		axle.enableMotor = true; // the brake: a motor asked to hold the wheel still, with only as much torque as the pedal gives it
		axle.motorSpeed = 0.0f;
		axle.maxMotorTorque = 0.0f;
		st.axle = b2CreateRevoluteJoint(world, &axle);

		mass_ += s.arm_mass + s.hub_mass + s.tyre.mass * s.tyre.count;
		if (s.has_pod) { // a track pod turning about the hub on the arm, beside the sprocket
			b2BodyDef pd = b2DefaultBodyDef();
			pd.type = b2_dynamicBody;
			pd.enableSleep = false;
			pd.position = pos(x + s.hub.x, y + s.hub.y);
			st.pod = b2CreateBody(world, &pd);
			const int pods = std::max(1, s.pod.belt.count);
			b2Body_SetMassData(st.pod, { float(s.pod.mass * pods), v2(0, 0), float(s.pod.inertia * pods) });
			b2RevoluteJointDef hub = b2DefaultRevoluteJointDef();
			hub.base.bodyIdA = st.arm;
			hub.base.bodyIdB = st.pod;
			hub.base.localFrameA.p = v2(ax, ay);
			hub.base.localFrameB.p = v2(0, 0);
			b2CreateRevoluteJoint(world, &hub);
			mass_ += s.pod.mass * pods;
		}
		st.flats = std::max(0, std::min(s.tyre.count, s.flats));
		st.blown = std::max(0, std::min(s.coilover.count, s.blown));
		stations_.push_back(st);
	}
	wheel_speeds_.assign(stations_.size(), 0.0);
	torques_.assign(stations_.size(), 0.0);
	breaks_.clear();
	line_ = Line();
	build_track(world);
	fit_pods();
}

Vec2 Rig::fairlead() const {
	if (!exists()) return {};
	const b2Pos p = b2Body_GetWorldPoint(chassis_, v2(spec_.winch.at.x, spec_.winch.at.y));
	return { double(p.x), double(p.y) };
}

bool Rig::hook(double x, double y, double holds) {
	if (!exists() || !spec_.has_winch) return false;
	const Vec2 from = fairlead();
	const double away = std::hypot(x - from.x, y - from.y);
	if (away > spec_.winch.rope) return false;
	line_ = Line();
	line_.hooked = true;
	line_.x = x;
	line_.y = y;
	line_.out = std::max(kShortestLine, away);
	line_.holds = holds;
	return true;
}

std::vector<Break> Rig::take_breaks() {
	std::vector<Break> out;
	out.swap(breaks_);
	return out;
}

void Rig::set_fault(size_t station, BreakKind kind, int count) {
	if (station >= stations_.size()) return;
	if (kind == BreakKind::Tyre) stations_[station].flats = std::max(0, std::min(spec_.stations[station].tyre.count, count));
	if (kind == BreakKind::Coilover) stations_[station].blown = std::max(0, std::min(spec_.stations[station].coilover.count, count));
}

void Rig::destroy() {
	if (!exists()) return;
	for (Station &s : stations_) {
		if (B2_IS_NON_NULL(s.pod)) b2DestroyBody(s.pod);
		b2DestroyBody(s.wheel);
		b2DestroyBody(s.arm);
	}
	if (B2_IS_NON_NULL(track_.sprocket)) b2DestroyBody(track_.sprocket);
	track_ = Track();
	tracked_.clear();
	b2DestroyBody(chassis_);
	chassis_ = b2_nullBodyId;
	stations_.clear();
	bars_.clear();
	line_ = Line(); // a rig taken away takes its rope with it
}

void Rig::carry(double dx, double dy, bool stop) {
	if (!exists()) return;
	const auto move = [&](b2BodyId body) {
		b2Pos p = b2Body_GetPosition(body);
		p.x += dx;
		p.y += dy;
		b2Body_SetTransform(body, p, b2Body_GetRotation(body));
		if (stop) {
			b2Body_SetLinearVelocity(body, { 0.0f, 0.0f });
			b2Body_SetAngularVelocity(body, 0.0f);
		}
	};
	move(chassis_);
	for (Station &s : stations_) {
		move(s.arm);
		move(s.wheel);
		if (B2_IS_NON_NULL(s.pod)) move(s.pod);
		if (stop) s.tyre_state.shear = s.belt.state.shear = 0.0;
	}
	if (B2_IS_NON_NULL(track_.sprocket)) {
		move(track_.sprocket);
		if (stop) track_.state.shear = 0.0;
	}
	// the belts as they were last laid go with it (carried, the physics is not stepped to lay them again)
	const auto shift = [&](std::vector<Vec2> &points) {
		for (Vec2 &p : points) {
			p.x += dx;
			p.y += dy;
		}
	};
	shift(track_.loop);
	shift(track_.drawn);
	for (Station &s : stations_) {
		shift(s.belt.loop);
		shift(s.belt.drawn);
	}
	line_ = Line();
}

void Rig::turn(double angle, Vec2 about) {
	if (!exists()) return;
	const double c = std::cos(angle), sn = std::sin(angle);
	const auto spin = [&](b2BodyId body) {
		b2Pos p = b2Body_GetPosition(body);
		const double dx = double(p.x) - about.x, dy = double(p.y) - about.y;
		p.x = about.x + c * dx - sn * dy;
		p.y = about.y + sn * dx + c * dy;
		b2Body_SetTransform(body, p, b2MakeRot(float(b2Rot_GetAngle(b2Body_GetRotation(body)) + angle)));
	};
	spin(chassis_);
	for (Station &s : stations_) {
		spin(s.arm);
		spin(s.wheel);
		if (B2_IS_NON_NULL(s.pod)) spin(s.pod);
	}
	if (B2_IS_NON_NULL(track_.sprocket)) spin(track_.sprocket);
	const auto swing = [&](std::vector<Vec2> &points) {
		for (Vec2 &p : points) {
			const double dx = p.x - about.x, dy = p.y - about.y;
			p.x = about.x + c * dx - sn * dy;
			p.y = about.y + sn * dx + c * dy;
		}
	};
	swing(track_.loop);
	swing(track_.drawn);
	for (Station &s : stations_) {
		swing(s.belt.loop);
		swing(s.belt.drawn);
	}
}

double Rig::forward_speed() const {
	if (!exists()) return 0.0;
	const b2Vec2 v = b2Body_GetLinearVelocity(chassis_);
	const b2Rot q = b2Body_GetRotation(chassis_);
	return v.x * q.c + v.y * q.s;
}

void Rig::apply_forces(Ground &ground, double dt) {
	if (!exists()) return;

	// The driveline is told how fast the wheels turn on their hubs and answers with torque.
	// (the stations under a track are turned through the sprocket: their shafts run to it, at its speed)
	const bool tracked = has_track();
	const double sprocket_speed = tracked ? -double(b2Body_GetAngularVelocity(track_.sprocket) - b2Body_GetAngularVelocity(chassis_)) : 0.0;
	for (size_t i = 0; i < stations_.size(); i++) {
		Station &st = stations_[i];
		st.wheel_speed = tracked && tracked_[i] ? sprocket_speed : -double(b2Body_GetAngularVelocity(st.wheel) - b2Body_GetAngularVelocity(st.arm));
		wheel_speeds_[i] = st.wheel_speed;
	}
	driveline.step(controls.drive, wheel_speeds_, dt, torques_);
	// a shaft twisted harder than it can bear snaps, and its axle is driven no more
	for (size_t i = 0; i < torques_.size() && i < spec_.driveline.axles.size(); i++) {
		const double strength = spec_.driveline.axles[i].shaft_strength * std::max(0.0, strength_[2]);
		if (strength <= 0.0 || std::fabs(torques_[i]) <= strength) continue;
		breaks_.push_back({ int(i), BreakKind::Shaft, std::fabs(torques_[i]) });
		driveline.connect(i, false);
		torques_[i] = 0.0;
	}

	double track_drive = 0.0, track_brake = 0.0; // N m on the sprocket, N on the belt
	for (size_t i = 0; i < stations_.size(); i++) {
		Station &st = stations_[i];
		const StationSpec &ss = spec_.stations[i];
		const bool belted = tracked && tracked_[i];

		// drive torque turns the wheel and twists the arm the other way (under a track it turns the sprocket)
		st.drive_torque = i < torques_.size() ? torques_[i] : 0.0;
		const double clamp = std::max(controls.brake * ss.brake_torque, controls.handbrake ? ss.handbrake_torque : 0.0);
		if (belted) {
			track_drive += st.drive_torque;
			track_brake += clamp / std::max(0.05, ss.tyre.radius);
		} else {
			b2Body_ApplyTorque(st.wheel, float(-st.drive_torque), true);
			b2Body_ApplyTorque(st.arm, float(st.drive_torque), true);
		}
		b2RevoluteJoint_SetMaxMotorTorque(st.axle, float(belted && !track_.off ? 0.0 : clamp));

		// coilover: spring, damper, bump stop and top-out between its two eyes
		const CoiloverSpec &co = ss.coilover;
		const b2Pos top = b2Body_GetWorldPoint(chassis_, v2(ss.shock_top.x, ss.shock_top.y));
		const b2Pos bottom = b2Body_GetWorldPoint(st.arm, v2(st.shock_on_arm.x, st.shock_on_arm.y));
		const double lx = double(top.x) - double(bottom.x), ly = double(top.y) - double(bottom.y);
		const double length = std::max(1e-6, std::hypot(lx, ly));
		const double ux = lx / length, uy = ly / length;
		const b2Vec2 vt = b2Body_GetWorldPointVelocity(chassis_, top), vb = b2Body_GetWorldPointVelocity(st.arm, bottom);
		const double rate = (vt.x - vb.x) * ux + (vt.y - vb.y) * uy; // m/s, lengthening positive
		double force = coilover_spring_force(co, length);
		const double damping_left = 1.0 - (1.0 - kBlownDamping) * st.blown / std::max(1, co.count);
		force -= (rate < 0.0 ? co.damping_bump : co.damping_rebound) * damping_left * rate;
		const double into_stop = co.min_length + co.bump_stop_length - length;
		if (into_stop > 0.0) force += co.bump_stop_rate * into_stop;
		if (length > co.max_length) force -= co.bump_stop_rate * (length - co.max_length);
		// hard down, metal to metal, a coilover can only take so much: one goes, and its oil with it
		st.since_blown += dt;
		const double blows_at = co.blow_force * std::max(0.0, strength_[1]);
		if (blows_at > 0.0 && length <= co.min_length && force > blows_at && st.blown < co.count && st.since_blown > kBreakGap) {
			st.blown++;
			st.since_blown = 0.0;
			breaks_.push_back({ int(i), BreakKind::Coilover, force });
		}
		force *= co.count;
		st.shock_length = length;
		st.shock_force = force;
		b2Body_ApplyForce(chassis_, v2(force * ux, force * uy), top, true);
		b2Body_ApplyForce(st.arm, v2(-force * ux, -force * uy), bottom, true);

		// tyre on the ground, and water if it is standing in any
		const b2Pos c = b2Body_GetPosition(st.wheel);
		const b2Vec2 v = b2Body_GetLinearVelocity(st.wheel);
		const WheelMotion motion = { double(c.x), double(c.y), v.x, v.y, b2Body_GetAngularVelocity(st.wheel) };
		if (B2_IS_NON_NULL(st.pod)) { // a track pod on the hub: its sprocket drives the belt round the pod, which is on the ground
			st.tyre = TyreForces();
			pod_forces(ground, dt, i);
			double wx, wy;
			wheel_water_forces(ground, ss.tyre, motion, wx, wy, st.submerged);
			b2Body_ApplyForceToCenter(st.wheel, v2(wx, wy), true);
			continue;
		}
		if (belted && !track_.off) { // a road wheel runs on the belt, and turns as fast as the belt runs under it
			const double belt = -double(b2Body_GetAngularVelocity(track_.sprocket) - b2Body_GetAngularVelocity(chassis_)) * spec_.track.sprocket_radius;
			b2Body_SetAngularVelocity(st.wheel, float(b2Body_GetAngularVelocity(st.arm) - belt / std::max(0.05, ss.tyre.radius)));
			st.tyre = TyreForces();
			double wx, wy;
			wheel_water_forces(ground, ss.tyre, motion, wx, wy, st.submerged);
			b2Body_ApplyForceToCenter(st.wheel, v2(wx, wy), true);
			continue;
		}
		TyreSpec tyre = ss.tyre;
		if (st.flats > 0) { // the flat ones stand on their carcasses beside the aired ones
			const double flat = double(st.flats) / std::max(1, tyre.count), aired = 1.0 - flat;
			const double stiff = aired + flat * kFlatStiffness;
			tyre.loss_factor = (aired * tyre.loss_factor + flat * kFlatStiffness * kFlatLoss) / stiff;
			tyre.vertical_stiffness *= std::pow(stiff, 2.0 / 3.0); // the springs under the tread go as this to the power 1.5
			tyre.rim_stiffening /= stiff;                           // the rims are as hard as ever
		}
		st.tyre = tyre_step(ground, tyre, st.tyre_state, motion, dt);
		// crushed between rim and ground harder than it can bear, a tyre is cut and goes flat
		st.since_flat += dt;
		const double cuts_at = tyre.pinch_load * std::max(0.0, strength_[0]);
		if (cuts_at > 0.0 && st.tyre.rim_load > cuts_at && st.flats < tyre.count && st.since_flat > kBreakGap) {
			st.flats++;
			st.since_flat = 0.0;
			breaks_.push_back({ int(i), BreakKind::Tyre, st.tyre.rim_load });
		}
		double wx, wy;
		wheel_water_forces(ground, ss.tyre, motion, wx, wy, st.submerged);
		b2Body_ApplyForceToCenter(st.wheel, v2(st.tyre.fx + wx, st.tyre.fy + wy), true);
		b2Body_ApplyTorque(st.wheel, float(st.tyre.torque), true);
	}

	if (tracked) track_forces(ground, dt, track_drive, track_brake);

	// the winch: its rope pulls the frame toward what it is made fast to, and only when it is stretched
	if (spec_.has_winch && line_.hooked) {
		const WinchSpec &w = spec_.winch;
		const b2Pos p = b2Body_GetWorldPoint(chassis_, v2(w.at.x, w.at.y));
		const double dx = line_.x - double(p.x), dy = line_.y - double(p.y);
		const double away = std::max(1e-6, std::hypot(dx, dy));
		const double ux = dx / away, uy = dy / away;
		const b2Vec2 vp = b2Body_GetWorldPointVelocity(chassis_, p);
		const double parting = -(vp.x * ux + vp.y * uy); // m/s the winch is moving away from the anchor
		const double k = w.stiffness / std::max(line_.out, 1.0);
		const double stretch = away - line_.out;
		double tension = 0.0;
		if (stretch > 0.0) tension = std::max(0.0, k * stretch + kRopeDamping * 2.0 * std::sqrt(k * mass_) * parting);
		// the motor pulls slower the harder the rope pulls back, and stalls at its limit; the drum's brake
		// holds whatever is on the rope when the motor is not running
		if (line_.motor > 0 && tension < w.pull) line_.out = std::max(kShortestLine, line_.out - w.speed * (1.0 - tension / w.pull) * dt);
		if (line_.motor < 0) line_.out = std::min(w.rope, line_.out + w.speed * dt);
		line_.tension = tension;
		if (tension > w.strength) {
			breaks_.push_back({ -1, BreakKind::Rope, tension });
			line_ = Line();
		} else if (line_.holds > 0.0 && tension > line_.holds) {
			breaks_.push_back({ -1, BreakKind::Anchor, tension });
			line_ = Line();
		} else if (tension > 0.0) {
			b2Body_ApplyForce(chassis_, v2(tension * ux, tension * uy), p, true);
		}
	}

	// air
	const b2Vec2 v = b2Body_GetLinearVelocity(chassis_);
	const double speed = std::hypot(v.x, v.y);
	const double drag = 0.5 * kAirDensity * spec_.drag_area * speed;
	b2Body_ApplyForceToCenter(chassis_, v2(-drag * v.x, -drag * v.y), true);
}

} // namespace rr
