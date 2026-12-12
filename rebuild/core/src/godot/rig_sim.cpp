#include "rig_sim.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/variant/vector2.hpp>

#include <cmath>
#include <limits>

using namespace godot;

namespace {

double num(const Dictionary &d, const char *key, double fallback) {
	return d.has(key) ? double(d[key]) : fallback;
}

rr::Vec2 vec(const Dictionary &d, const char *key) {
	const Vector2 v = d.get(key, Vector2());
	return { v.x, v.y };
}

rr::Curve curve(const Dictionary &d, const char *key) {
	rr::Curve c;
	const Array points = d.get(key, Array());
	for (int k = 0; k < points.size(); k++) {
		const Array p = points[k];
		if (p.size() >= 2) c.points.push_back({ double(p[0]), double(p[1]) });
	}
	return c;
}

// The belt of a crawler track or a track pod: what it is made of and how tight it runs.
void belt_spec(const Dictionary &t, rr::TrackSpec &k) {
	k.count = int(num(t, "count", k.count));
	k.width = num(t, "width", k.width);
	k.thickness = num(t, "thickness", k.thickness);
	k.pitch = num(t, "pitch", k.pitch);
	k.kg_per_m = num(t, "kg_per_m", k.kg_per_m);
	k.grouser = num(t, "grouser", k.grouser);
	k.grouser_void = num(t, "grouser_void", k.grouser_void);
	k.pad_stiffness = num(t, "pad_stiffness", k.pad_stiffness);
	k.rubber = num(t, "rubber", k.rubber);
	k.tension = num(t, "tension", k.tension);
	k.give = num(t, "give", k.give);
	k.recoil = num(t, "recoil", k.recoil);
	k.recoil_give = num(t, "recoil_give", k.recoil_give);
	k.recoil_travel = num(t, "recoil_travel", k.recoil_travel);
	k.take_up = num(t, "take_up", k.take_up);
	k.loose_limit = num(t, "loose_limit", k.loose_limit);
	k.strength = num(t, "strength", k.strength);
	k.loss = num(t, "loss", k.loss);
	k.loss_per_tension = num(t, "loss_per_tension", k.loss_per_tension);
}

rr::TyreSpec tyre_spec(const Dictionary &d) {
	rr::TyreSpec t;
	t.radius = num(d, "radius", t.radius);
	t.width = num(d, "width", t.width);
	t.count = int(num(d, "count", t.count));
	t.vertical_stiffness = num(d, "vertical_stiffness", t.vertical_stiffness);
	t.rated_load = num(d, "rated_load", t.rated_load);
	t.loss_factor = num(d, "loss_factor", t.loss_factor);
	t.sidewall = num(d, "sidewall", t.sidewall);
	t.rim_radius = num(d, "rim_radius", t.rim_radius);
	t.lug_depth = num(d, "lug_depth", t.lug_depth);
	t.lug_void = num(d, "lug_void", t.lug_void);
	t.mass = num(d, "mass", t.mass);
	t.inertia = num(d, "inertia", t.inertia);
	t.pinch_load = num(d, "pinch_load", t.pinch_load);
	t.grip_floor = num(d, "grip_floor", t.grip_floor);
	return t;
}

rr::CoiloverSpec coilover_spec(const Dictionary &d) {
	rr::CoiloverSpec c;
	c.count = int(num(d, "count", c.count));
	c.spring_rate = num(d, "spring_rate", c.spring_rate);
	c.tender_rate = num(d, "tender_rate", c.tender_rate);
	c.crossover_length = num(d, "crossover_length", c.crossover_length);
	c.free_length = num(d, "free_length", c.free_length);
	c.max_length = num(d, "max_length", c.max_length);
	c.min_length = num(d, "min_length", c.min_length);
	c.damping_bump = num(d, "damping_bump", c.damping_bump);
	c.damping_rebound = num(d, "damping_rebound", c.damping_rebound);
	c.bump_stop_length = num(d, "bump_stop_length", c.bump_stop_length);
	c.bump_stop_rate = num(d, "bump_stop_rate", c.bump_stop_rate);
	c.blow_force = num(d, "blow_force", c.blow_force);
	return c;
}

rr::DrivelineSpec driveline_spec(const Dictionary &d) {
	rr::DrivelineSpec out;
	out.has_engine = bool(d.get("has_engine", true));
	out.has_gearbox = bool(d.get("has_gearbox", true));
	const Dictionary e = d.get("engine", Dictionary());
	out.engine.torque = curve(e, "torque");
	out.engine.friction_static = num(e, "friction_static", out.engine.friction_static);
	out.engine.friction_per_rad = num(e, "friction_per_rad", out.engine.friction_per_rad);
	out.engine.inertia = num(e, "inertia", out.engine.inertia);
	out.engine.idle = num(e, "idle", out.engine.idle);
	out.engine.redline = num(e, "redline", out.engine.redline);

	const Dictionary c = d.get("converter", Dictionary());
	out.converter.capacity = curve(c, "capacity");
	out.converter.torque_ratio = curve(c, "torque_ratio");
	out.converter.coupling_ratio = num(c, "coupling_ratio", out.converter.coupling_ratio);

	const Dictionary g = d.get("gearbox", Dictionary());
	const Array ratios = g.get("ratios", Array());
	if (!ratios.is_empty()) {
		out.gearbox.ratios.clear();
		for (int k = 0; k < ratios.size(); k++) out.gearbox.ratios.push_back(double(ratios[k]));
	}
	out.gearbox.reverse = num(g, "reverse", out.gearbox.reverse);
	out.gearbox.efficiency = num(g, "efficiency", out.gearbox.efficiency);
	out.gearbox.shift_time = num(g, "shift_time", out.gearbox.shift_time);
	out.gearbox.shift_gap = num(g, "shift_gap", out.gearbox.shift_gap);
	out.gearbox.input_inertia = num(g, "input_inertia", out.gearbox.input_inertia);
	out.gearbox.output_inertia = num(g, "output_inertia", out.gearbox.output_inertia);
	out.gearbox.upshift = curve(g, "upshift");
	out.gearbox.downshift = curve(g, "downshift");

	const Dictionary t = d.get("transfer", Dictionary());
	out.transfer.high = num(t, "high", out.transfer.high);
	out.transfer.low = num(t, "low", out.transfer.low);
	out.transfer.crawl = num(t, "crawl", out.transfer.crawl);
	out.transfer.shift_time = num(t, "shift_time", out.transfer.shift_time);

	const Array axles = d.get("axles", Array());
	for (int k = 0; k < axles.size(); k++) {
		const Dictionary a = axles[k];
		rr::AxleDriveSpec axle;
		axle.final_drive = num(a, "final_drive", axle.final_drive);
		axle.shaft_stiffness = num(a, "shaft_stiffness", axle.shaft_stiffness);
		axle.shaft_damping = num(a, "shaft_damping", axle.shaft_damping);
		axle.part_time = bool(a.get("part_time", false));
		axle.connected = bool(a.get("connected", true));
		axle.shaft_strength = num(a, "shaft_strength", axle.shaft_strength);
		out.axles.push_back(axle);
	}
	return out;
}

rr::RigSpec rig_spec(const Dictionary &d) {
	rr::RigSpec out;
	const Array tubes = d.get("tubes", Array());
	for (int k = 0; k < tubes.size(); k++) {
		const Dictionary t = tubes[k];
		out.tubes.push_back({ vec(t, "a"), vec(t, "b"), num(t, "radius", 0.022), num(t, "kg_per_m", 3.0) });
	}
	const Array masses = d.get("masses", Array());
	for (int k = 0; k < masses.size(); k++) {
		const Dictionary m = masses[k];
		out.masses.push_back({ vec(m, "at"), num(m, "mass", 0.0), num(m, "inertia", 0.0) });
	}
	const Array stations = d.get("stations", Array());
	for (int k = 0; k < stations.size(); k++) {
		const Dictionary s = stations[k];
		rr::StationSpec st;
		st.hub = vec(s, "hub");
		st.arm_pivot = vec(s, "arm_pivot");
		st.shock_top = vec(s, "shock_top");
		st.shock_on_arm = num(s, "shock_on_arm", st.shock_on_arm);
		st.arm_mass = num(s, "arm_mass", st.arm_mass);
		st.hub_mass = num(s, "hub_mass", st.hub_mass);
		st.brake_torque = num(s, "brake_torque", st.brake_torque);
		st.handbrake_torque = num(s, "handbrake_torque", st.handbrake_torque);
		st.tyre = tyre_spec(s.get("tyre", Dictionary()));
		st.coilover = coilover_spec(s.get("coilover", Dictionary()));
		if (s.has("pod")) { // a track pod on the hub in place of tyres
			const Dictionary p = s["pod"];
			st.has_pod = true;
			st.pod.sprocket_radius = num(p, "sprocket_radius", st.pod.sprocket_radius);
			const Array wheels = p.get("wheels", Array());
			const Array radii = p.get("radii", Array());
			for (int j = 0; j < wheels.size(); j++) {
				const Variant w = wheels[j];
				if (w.get_type() == Variant::VECTOR2) {
					const godot::Vector2 v = w;
					st.pod.wheels.push_back({ double(v.x), double(v.y) });
				} else if (w.get_type() == Variant::ARRAY && Array(w).size() >= 2) {
					st.pod.wheels.push_back({ double(Array(w)[0]), double(Array(w)[1]) });
				} else {
					continue;
				}
				st.pod.radii.push_back(j < radii.size() ? double(radii[j]) : 0.1);
			}
			st.pod.mass = num(p, "mass", st.pod.mass);
			st.pod.inertia = num(p, "inertia", st.pod.inertia);
			st.pod.hold = num(p, "hold", st.pod.hold);
			st.pod.hold_damping = num(p, "hold_damping", st.pod.hold_damping);
			st.pod.swing = num(p, "swing", st.pod.swing);
			st.pod.belt.recoil = 0.0;   // no recoil arm, no tensioner: the pod's idler is set by its screw
			st.pod.belt.take_up = 0.0;
			st.pod.belt.strength = 0.0;
			belt_spec(p.get("belt", Dictionary()), st.pod.belt);
		}
		st.flats = int(num(s, "flats", 0.0));
		st.blown = int(num(s, "blown", 0.0));
		out.stations.push_back(st);
	}
	out.driveline = driveline_spec(d.get("driveline", Dictionary()));
	if (d.has("winch")) {
		const Dictionary w = d["winch"];
		out.has_winch = true;
		out.winch.at = vec(w, "at");
		out.winch.pull = num(w, "pull", out.winch.pull);
		out.winch.speed = num(w, "speed", out.winch.speed);
		out.winch.rope = num(w, "rope", out.winch.rope);
		out.winch.stiffness = num(w, "stiffness", out.winch.stiffness);
		out.winch.strength = num(w, "strength", out.winch.strength);
	}
	if (d.has("track")) {
		const Dictionary t = d["track"];
		rr::TrackSpec &k = out.track;
		out.has_track = true;
		const Array on = t.get("stations", Array());
		for (int j = 0; j < on.size(); j++) k.stations.push_back(int(on[j]));
		k.sprocket = vec(t, "sprocket");
		if (t.has("idler_way")) k.idler_way = vec(t, "idler_way");
		k.sprocket_radius = num(t, "sprocket_radius", k.sprocket_radius);
		k.idler = vec(t, "idler");
		k.idler_radius = num(t, "idler_radius", k.idler_radius);
		const Array rollers = t.get("rollers", Array());
		for (int j = 0; j < rollers.size(); j++) {
			const Variant r = rollers[j];
			if (r.get_type() == Variant::VECTOR2) {
				const godot::Vector2 v = r;
				k.rollers.push_back({ double(v.x), double(v.y) });
			} else if (r.get_type() == Variant::ARRAY) {
				const Array a = r;
				if (a.size() >= 2) k.rollers.push_back({ double(a[0]), double(a[1]) });
			}
		}
		k.roller_radius = num(t, "roller_radius", k.roller_radius);
		belt_spec(t, k);
		k.off = bool(t.get("off", false));
	}
	out.drag_area = num(d, "drag_area", out.drag_area);
	out.frame_width = num(d, "frame_width", out.frame_width);
	return out;
}

// Where everything of a rig is: see RigSim::rig_bodies.
PackedFloat64Array bodies_of(const rr::Rig &rig) {
	PackedFloat64Array out;
	if (!rig.exists()) return out;
	auto put = [&out](b2BodyId body) {
		const b2Pos p = b2Body_GetPosition(body);
		out.push_back(double(p.x));
		out.push_back(double(p.y));
		out.push_back(b2Rot_GetAngle(b2Body_GetRotation(body)));
	};
	put(rig.chassis());
	for (size_t i = 0; i < rig.stations().size(); i++) {
		const rr::Rig::Station &st = rig.stations()[i];
		const rr::StationSpec &ss = rig.spec().stations[i];
		put(st.arm);
		put(st.wheel);
		const b2Pos bottom = b2Body_GetWorldPoint(st.arm, { float(st.shock_on_arm.x), float(st.shock_on_arm.y) });
		const b2Pos top = b2Body_GetWorldPoint(rig.chassis(), { float(ss.shock_top.x), float(ss.shock_top.y) });
		out.push_back(double(bottom.x));
		out.push_back(double(bottom.y));
		out.push_back(double(top.x));
		out.push_back(double(top.y));
	}
	return out;
}

Array stations_of(const rr::Rig &rig) {
	Array stations;
	for (size_t i = 0; i < rig.stations().size(); i++) {
		const rr::Rig::Station &st = rig.stations()[i];
		Dictionary s;
		s["load"] = st.tyre.load;
		s["thrust"] = st.tyre.fx;
		s["slip_speed"] = st.tyre.slip_speed;
		s["sinkage"] = st.tyre.sinkage;
		s["contact_length"] = st.tyre.contact_length;
		s["soil"] = st.tyre.material;
		s["patch_firm"] = st.tyre.patch_firm;
		s["patch_grip"] = st.tyre.patch_grip;
		s["drive_torque"] = st.drive_torque;
		s["wheel_speed"] = st.wheel_speed;
		s["shock_length"] = st.shock_length;
		s["shock_force"] = st.shock_force;
		s["submerged"] = st.submerged;
		s["rim_load"] = st.tyre.rim_load;
		s["flats"] = st.flats;
		s["blown"] = st.blown;
		if (rig.has_pod(i)) { // a track pod: the ground it is over is its belt's, and the pod turns about the hub
			const rr::Rig::Track &t = st.belt;
			s["soil"] = t.load > 0.0 ? t.material : -1;
			s["load"] = t.load;
			s["sinkage"] = t.sinkage;
			s["slip_speed"] = t.slip;
			s["contact_length"] = t.contact;
			s["thrust"] = t.thrust;
			Dictionary pod;
			const b2Pos at = b2Body_GetPosition(st.pod);
			pod["x"] = double(at.x);
			pod["y"] = double(at.y);
			pod["angle"] = double(b2Rot_GetAngle(b2Body_GetRotation(st.pod)));
			pod["pitch"] = st.pod_pitch;
			pod["speed"] = t.speed;
			pod["travel"] = t.travel;
			pod["tension"] = t.tension;
			PackedFloat64Array loop;
			for (const rr::Vec2 &p : t.drawn) {
				loop.push_back(p.x);
				loop.push_back(p.y);
			}
			pod["loop"] = loop;
			s["pod"] = pod;
		}
		if (rig.on_track(i)) { // a road wheel under the track: the ground it is over is the track's
			const rr::Rig::Track &t = rig.track();
			s["tracked"] = true;
			s["soil"] = t.load > 0.0 ? t.material : -1;
			s["sinkage"] = t.sinkage;
			s["slip_speed"] = t.slip;
			s["contact_length"] = t.contact;
			s["thrust"] = t.thrust;
			s["drive_torque"] = t.drive;
		}
		stations.push_back(s);
	}
	return stations;
}

} // namespace

RigSim::RigSim() :
		sim_(new rr::Sim()) {}

void RigSim::set_soils(const Array &soils) {
	std::vector<rr::SoilMaterial> out;
	for (int k = 0; k < soils.size(); k++) {
		const Dictionary d = soils[k];
		rr::SoilMaterial m;
		m.id = String(d.get("id", "")).utf8().get_data();
		m.rigid = bool(d.get("rigid", false));
		m.n = num(d, "n", m.n);
		m.kc = num(d, "kc", m.kc);
		m.kphi = num(d, "kphi", m.kphi);
		m.cohesion = num(d, "cohesion", m.cohesion);
		m.tan_phi = num(d, "tan_phi", m.tan_phi);
		m.shear_k = num(d, "shear_k", m.shear_k);
		m.rubber_mu = num(d, "rubber_mu", m.rubber_mu);
		m.repose_tan = num(d, "repose_tan", m.repose_tan);
		m.tread_fill = num(d, "tread_fill", m.tread_fill);
		m.density = num(d, "density", m.density);
		m.varies_by = std::max(0.0, std::min(1.0, num(d, "varies_by", m.varies_by)));
		m.varies_over = std::max(1.0, num(d, "varies_over", m.varies_over));
		m.packs_into = int(num(d, "packs_into", -1.0));
		m.packs_after = num(d, "packs_after", 0.0);
		out.push_back(m);
	}
	sim_->ground.set_materials(out);
}

// Which stretch of country the ground is: decides where each soil's soft and hard patches lie.
void RigSim::set_place_seed(int seed) {
	sim_->ground.set_place_seed(uint32_t(seed));
}

// How a soil lies at x against its usual self: { packing: -1 loosest .. +1 hardest, firm: the multiplier on what
// it bears and its cohesion, grip: the multiplier on its two friction values }.
Dictionary RigSim::soil_patch(int soil, double x) const {
	Dictionary out;
	if (soil < 0 || soil >= int(sim_->ground.materials().size())) {
		UtilityFunctions::push_error("RigSim.soil_patch: unknown soil ", soil);
		return out;
	}
	const rr::Patch here = sim_->ground.patch(uint8_t(soil), x);
	out["packing"] = here.packing;
	out["firm"] = here.firm;
	out["grip"] = here.grip;
	return out;
}

void RigSim::set_ground_chunk(int chunk, const PackedFloat64Array &tops, const PackedByteArray &materials, const PackedFloat32Array &thicknesses) {
	const int n = rr::kChunkColumns, layers = rr::kMaxLayers;
	if (tops.size() != n || materials.size() != n * layers || thicknesses.size() != n * layers) {
		UtilityFunctions::push_error("RigSim.set_ground_chunk: wrong array sizes");
		return;
	}
	const int soil_count = int(sim_->ground.materials().size());
	std::vector<rr::Column> cols(n);
	for (int k = 0; k < n; k++) {
		rr::Column &c = cols[k];
		c.top = tops[k];
		c.count = 0;
		for (int l = 0; l < layers; l++) {
			const int m = materials[k * layers + l];
			if (m == 255) break;
			if (m >= soil_count) {
				UtilityFunctions::push_error("RigSim.set_ground_chunk: unknown soil ", m);
				return;
			}
			c.layers[c.count++] = { uint8_t(m), thicknesses[k * layers + l], 0.0f };
		}
		if (c.count == 0) {
			UtilityFunctions::push_error("RigSim.set_ground_chunk: a column has no soil");
			return;
		}
	}
	sim_->ground.set_chunk(chunk, cols);
}

void RigSim::drop_ground_chunk(int chunk) {
	sim_->ground.drop_chunk(chunk);
}

bool RigSim::has_ground_chunk(int chunk) const {
	return sim_->ground.has_chunk(chunk);
}

// The height of `count` columns of the ground from `first_column` on, as they now stand (a column is at
// x = its number times column_width()). NAN where no ground is laid.
PackedFloat64Array RigSim::ground_tops(int64_t first_column, int count) const {
	PackedFloat64Array out;
	out.resize(std::max(count, 0));
	for (int k = 0; k < count; k++) {
		const rr::Column *c = sim_->ground.at(first_column + k);
		out[k] = c && c->count > 0 ? c->top : NAN;
	}
	return out;
}

double RigSim::ground_height(double x) const {
	double h = 0.0;
	return sim_->ground.height(x, h) ? h : std::numeric_limits<double>::quiet_NaN();
}

void RigSim::add_water(double x0, double x1, double level) {
	sim_->ground.add_water({ x0, x1, level });
}

void RigSim::clear_water() {
	sim_->ground.clear_water();
}

PackedInt32Array RigSim::take_changed_chunks() {
	PackedInt32Array out;
	for (int c : sim_->ground.take_changed()) out.push_back(c);
	return out;
}

// One chunk as a small float image for the ground shader: a column per pixel across (plus the first column of
// the next chunk, so neighbours join), a layer per row. Each pixel is
//   R: the height of that layer's top, in metres above "base"   G: its soil   B: how far it is pressed
//   A: 0 if there is no such layer, else how firm its soil lies just there against its usual self (1 as usual,
//      less on a soft patch, more on a hard one: never under a half)
Dictionary RigSim::chunk_pixels(int chunk) const {
	Dictionary out;
	const rr::Ground &g = sim_->ground;
	if (!g.has_chunk(chunk)) return out;
	const int n = rr::kChunkColumns, layers = rr::kMaxLayers, w = n + 1;
	const int64_t first = int64_t(chunk) * n;
	const double base = g.at(first)->top;
	PackedByteArray bytes;
	bytes.resize(w * layers * 4 * sizeof(float));
	float *px = reinterpret_cast<float *>(bytes.ptrw());
	double lowest = 1e18, highest = -1e18;
	for (int k = 0; k < w; k++) {
		const rr::Column *c = g.at(first + k);
		if (!c) c = g.at(first + k - 1);
		double top = c->top;
		lowest = std::min(lowest, top);
		highest = std::max(highest, top);
		for (int l = 0; l < layers; l++) {
			float *p = px + (l * w + k) * 4;
			if (l < c->count) {
				p[0] = float(top - base);
				p[1] = float(c->layers[l].material);
				p[2] = c->layers[l].sink;
				p[3] = float(g.patch(c->layers[l].material, double(first + k) * rr::kColumnWidth).firm);
				top -= c->layers[l].thickness;
			} else {
				p[0] = -1e6f;
				p[1] = p[2] = p[3] = 0.0f;
			}
		}
	}
	out["data"] = bytes;
	out["width"] = w;
	out["height"] = layers;
	out["base"] = base;
	out["lowest"] = lowest;
	out["highest"] = highest;
	return out;
}

void RigSim::place_rig(const Dictionary &spec, double x) {
	const rr::RigSpec r = rig_spec(spec);
	// A frame is all a rig has to have: one with no wheels sits on its tubes, one with no engine only rolls.
	if (r.tubes.empty() || r.driveline.axles.size() != r.stations.size() || (r.driveline.has_engine && r.driveline.engine.torque.points.empty())) {
		UtilityFunctions::push_error("RigSim.place_rig: the rig needs at least one tube, one driveline axle entry per station, and a torque curve if it has an engine");
		return;
	}
	sim_->place_rig(r, x);
}

// Carry the rig as it stands by (dx, dy), as a barge does; with `stop`, nothing of it is left moving.
void RigSim::carry_rig(double dx, double dy, bool stop) {
	sim_->carry_rig(dx, dy, stop);
}

bool RigSim::has_rig() const {
	return sim_->rig.exists();
}

void RigSim::set_drive(double throttle, double brake, bool handbrake) {
	sim_->rig.controls.drive.throttle = std::max(0.0, std::min(1.0, throttle));
	sim_->rig.controls.brake = std::max(0.0, std::min(1.0, brake));
	sim_->rig.controls.handbrake = handbrake;
}

void RigSim::set_selector(int selector) {
	sim_->rig.controls.drive.selector = rr::Selector(std::max(0, std::min(4, selector)));
}

void RigSim::set_low_range(bool low) {
	sim_->rig.controls.drive.low_range = low;
}

void RigSim::set_crawl_range(bool crawl) {
	sim_->rig.controls.drive.crawl_range = crawl;
}

void RigSim::set_four_wheel_drive(bool on) {
	sim_->rig.controls.drive.four_wheel_drive = on;
}

void RigSim::set_ignition(bool on) {
	sim_->rig.controls.drive.ignition = on;
}

// driven false: the shaft to that station's axle is out (broken, or pulled out of line), until it is set true
// again or the rig is placed afresh.
void RigSim::set_axle_driven(int station, bool driven) {
	if (station >= 0) sim_->rig.driveline.connect(size_t(station), driven);
}

// What broke since this was last asked, three numbers each: the station, what (BREAK_TYRE, BREAK_COILOVER,
// BREAK_SHAFT) and the load that did it (N on the rim, N on the coilover, N m in the shaft).
PackedFloat64Array RigSim::take_breaks() {
	PackedFloat64Array out;
	for (const rr::Break &b : sim_->rig.take_breaks()) {
		out.push_back(double(b.station));
		out.push_back(double(int(b.kind)));
		out.push_back(b.load);
	}
	for (const rr::Break &b : sim_->take_hitch_breaks()) { // station -1 - i for trailer i's hitch
		out.push_back(double(b.station));
		out.push_back(double(int(b.kind)));
		out.push_back(b.load);
	}
	return out;
}

// The driver's damage settings: how much tyres, coilovers and shafts take before they break, as a share of
// what their parts say (1 = as built, 0 = never). Kept when the rig is set down again.
void RigSim::set_break_strength(double tyres, double coilovers, double shafts, double tracks) {
	sim_->rig.set_break_strength(tyres, coilovers, shafts, tracks);
}

// Mend or break by hand: how many tyres are flat (BREAK_TYRE) or coilovers blown (BREAK_COILOVER) at a
// station. A shaft is put back with set_axle_driven.
void RigSim::set_fault(int station, int kind, int count) {
	if (station >= 0 && (kind == BREAK_TYRE || kind == BREAK_COILOVER)) sim_->rig.set_fault(size_t(station), rr::BreakKind(kind), count);
}

// Make the winch rope fast to a place in the world, pulled just taut. holds: N the anchor bears before it
// lets go (0: whatever the rope can). False if the rig has no winch or the place is out of the rope's reach.
bool RigSim::winch_hook(double x, double y, double holds) {
	return sim_->rig.hook(x, y, holds);
}

void RigSim::winch_unhook() {
	sim_->rig.unhook();
}

// 1: reel in, -1: pay out, 0: the drum is braked.
void RigSim::set_winch(int motor) {
	sim_->rig.run_winch(motor);
}

// The outside of the crawler track's belt as it lies now (its top run hanging), anticlockwise, in the world: the metres it has run
// round since the rig was set down, then x, y of each corner. Empty with no track (or with it off).
PackedFloat64Array RigSim::track_loop() const {
	PackedFloat64Array out;
	const rr::Rig &rig = sim_->rig;
	if (!rig.has_track() || rig.track().off) return out;
	out.push_back(rig.track().travel);
	for (const rr::Vec2 &p : rig.track().drawn) {
		out.push_back(p.x);
		out.push_back(p.y);
	}
	return out;
}

// Put a thrown or broken track back on its wheels (mended), or take it off.
void RigSim::set_track_off(bool off) {
	sim_->rig.set_track_off(off);
}

// Where everything is: frame x, y, angle, then for each wheel station
//   arm x, y, angle,  wheel x, y, angle,  coilover bottom eye x, y,  coilover top eye x, y
PackedFloat64Array RigSim::rig_bodies() const {
	return bodies_of(sim_->rig);
}

// The frame bent: its tubes as they now lie (ax, ay, bx, by each, rig frame), and for each station where
// its arm pivot and its coilover top now are (pivot x, y, top x, y). The rig keeps moving as it was.
void RigSim::reshape_rig(const PackedFloat64Array &tubes, const PackedFloat64Array &mounts) {
	rr::Rig &rig = sim_->rig;
	if (!rig.exists() || tubes.size() < 4 || tubes.size() % 4 != 0 || mounts.size() != int64_t(rig.stations().size()) * 4) {
		UtilityFunctions::push_error("RigSim.reshape_rig: needs a rig, four numbers a tube and four a station");
		return;
	}
	const rr::TubeSpec like = rig.spec().tubes.front();
	std::vector<rr::TubeSpec> bent;
	for (int64_t k = 0; k < tubes.size(); k += 4) {
		rr::TubeSpec t = like;
		t.a = { tubes[k], tubes[k + 1] };
		t.b = { tubes[k + 2], tubes[k + 3] };
		bent.push_back(t);
	}
	std::vector<rr::Vec2> pivots, tops;
	for (int64_t k = 0; k < mounts.size(); k += 4) {
		pivots.push_back({ mounts[k], mounts[k + 1] });
		tops.push_back({ mounts[k + 2], mounts[k + 3] });
	}
	rig.reshape(bent, pivots, tops);
}

void RigSim::set_hit_floor(double newtons) {
	sim_->hit_floor = std::max(0.0, newtons);
}

// The blows the ground has dealt the frame's tubes since this was last asked, eight numbers each:
//   tube, x, y (where, rig frame), push x, y (the way the ground pushed, rig frame), force N at its hardest,
//   work J it took out of the rig, slide m along the ground
PackedFloat64Array RigSim::take_hits() {
	PackedFloat64Array out;
	for (const rr::Hit &h : sim_->take_hits()) {
		out.push_back(h.tube);
		out.push_back(h.at.x);
		out.push_back(h.at.y);
		out.push_back(h.push.x);
		out.push_back(h.push.y);
		out.push_back(h.force);
		out.push_back(h.work);
		out.push_back(h.slide);
	}
	return out;
}

Dictionary RigSim::rig_readings() const {
	Dictionary out;
	const rr::Rig &rig = sim_->rig;
	if (!rig.exists()) return out;
	const rr::Driveline &d = rig.driveline;
	out["speed"] = rig.forward_speed();
	out["mass"] = rig.mass();
	out["engine_speed"] = d.engine.speed;
	out["engine_torque"] = d.engine.torque_out;
	out["turbine_speed"] = d.turbine_speed;
	out["gear"] = d.gear;
	out["gear_ratio"] = d.ratio;
	out["transfer_ratio"] = d.transfer_ratio;
	const Array stations = stations_of(rig);
	out["stations"] = stations;
	if (rig.has_track()) {
		const rr::Rig::Track &t = rig.track();
		Dictionary k;
		k["speed"] = t.speed;
		k["travel"] = t.travel;
		k["tension"] = t.tension;
		k["pull"] = t.pull;
		k["slack"] = t.slack;
		k["recoil"] = t.recoil;
		k["length"] = t.length;
		k["fitted"] = t.fitted;
		k["load"] = t.load;
		k["thrust"] = t.thrust;
		k["contact_length"] = t.contact;
		k["sinkage"] = t.sinkage;
		k["slip_speed"] = t.slip;
		k["drive_torque"] = t.drive;
		k["soil"] = t.material;
		k["off"] = t.off;
		k["loose_for"] = t.loose_for;
		Array on;
		for (int i : rig.spec().track.stations) on.push_back(i);
		k["stations"] = on;
		out["track"] = k;
	}
	if (rig.spec().has_winch) {
		const rr::Rig::Line &line = rig.line();
		const rr::Vec2 from = rig.fairlead();
		Dictionary w;
		w["hooked"] = line.hooked;
		w["x"] = line.x;
		w["y"] = line.y;
		w["out"] = line.out;
		w["tension"] = line.tension;
		w["motor"] = line.motor;
		w["from_x"] = from.x;
		w["from_y"] = from.y;
		w["rope"] = rig.spec().winch.rope;
		out["winch"] = w;
	}
	return out;
}

// A trailer behind the rig: its own rig description (no engine; one driveline axle entry per station, not
// connected), and how it hangs on the rig: { at: the ball on the rig, coupling: on the trailer (Vector2, each in
// its own frame), swing: rad it may pitch against the rig either way, strength: N that tears the hitch off
// (0: never), brakes: its brakes work with the rig's pedal, jockey: it has a jockey wheel }. It is set down on
// the hitch now, and again each time the rig is placed.
static bool trailer_from(const Dictionary &spec, const Dictionary &hitch, rr::RigSpec &r, rr::HitchSpec &h) {
	r = rig_spec(spec);
	if (r.tubes.empty() || r.driveline.axles.size() != r.stations.size()) {
		UtilityFunctions::push_error("RigSim.set_trailer: the trailer needs at least one tube and one driveline axle entry per station");
		return false;
	}
	h.at = vec(hitch, "at");
	h.coupling = vec(hitch, "coupling");
	h.swing = num(hitch, "swing", h.swing);
	h.strength = num(hitch, "strength", h.strength);
	h.brakes = bool(hitch.get("brakes", h.brakes));
	h.jockey = bool(hitch.get("jockey", h.jockey));
	h.bar = std::max(0.0, num(hitch, "bar", h.bar));
	return true;
}

void RigSim::set_trailer(const Dictionary &spec, const Dictionary &hitch) {
	rr::RigSpec r;
	rr::HitchSpec h;
	if (trailer_from(spec, hitch, r, h)) sim_->set_trailer(r, h);
}

// One more trailer at the back of the chain, on a hitch on the last one (`at` in that one's frame).
void RigSim::add_trailer(const Dictionary &spec, const Dictionary &hitch) {
	rr::RigSpec r;
	rr::HitchSpec h;
	if (trailer_from(spec, hitch, r, h)) sim_->add_trailer(r, h);
}

void RigSim::drop_trailer() {
	sim_->drop_trailer();
}

// Trailer i and every one behind it go from the drive.
void RigSim::drop_trailers_from(int i) {
	sim_->drop_trailers_from(i);
}

bool RigSim::has_trailer() const {
	return sim_->has_trailer();
}

int RigSim::trailer_count() const {
	return sim_->trailers();
}

// Trailer i is on its hitch (on the one in front of it).
bool RigSim::hitched(int i) const {
	return sim_->hitched(i);
}

// Trailer i is joined to the rig by hitches all the way: it goes where the rig goes.
bool RigSim::towing(int i) const {
	return sim_->towing(i);
}

// Let trailer i off its hitch where it stands: its handbrake on, its jockey wheel (if any) down.
void RigSim::unhitch(int i) {
	sim_->unhitch(i);
}

// Put trailer i back on its hitch if its coupling is within reach (m) of the ball.
bool RigSim::rehitch(double reach, int i) {
	return sim_->rehitch(reach, i);
}

double RigSim::coupling_gap(int i) const {
	return sim_->coupling_gap(i);
}

// Where everything of trailer i is, as rig_bodies gives it for the rig. Empty with no such trailer.
PackedFloat64Array RigSim::trailer_bodies(int i) const {
	return bodies_of(sim_->trailer(i));
}

// Trailer i's wheels as rig_readings gives the rig's, and its hitch: hitched, towing (joined to the rig all the
// way), torn (it tore off), pull and down (N the hitch pulls the one in front back with, and presses it down
// with, in that one's frame), swing (rad it is pitched against the one in front, nose up +), swing_limit, gap
// (m from ball to coupling), strain (N it has felt lately: it tears off past strength), strength, mass, speed.
Dictionary RigSim::trailer_readings(int i) const {
	Dictionary out;
	const rr::Rig &t = sim_->trailer(i);
	if (!t.exists()) return out;
	out["mass"] = t.mass();
	out["speed"] = t.forward_speed();
	out["stations"] = stations_of(t);
	out["hitched"] = sim_->hitched(i);
	out["towing"] = sim_->towing(i);
	out["torn"] = sim_->torn_off(i);
	out["pull"] = -sim_->hitch_force(i).x;
	out["down"] = -sim_->hitch_force(i).y;
	out["swing"] = sim_->hitch_swing(i);
	out["swing_limit"] = sim_->hitch_spec(i).swing;
	out["gap"] = sim_->coupling_gap(i);
	out["strain"] = sim_->hitch_strain(i);
	out["strength"] = sim_->hitch_spec(i).strength;
	return out;
}

void RigSim::step(double delta) {
	sim_->step(delta);
}

void RigSim::step_fixed(int steps) {
	sim_->step_fixed(steps);
}

double RigSim::time() const {
	return sim_->time();
}

Array RigSim::take_throws() {
	Array out;
	for (const rr::Throw &t : sim_->take_throws()) {
		Dictionary d;
		d["x"] = t.x;
		d["y"] = t.y;
		d["speed"] = t.speed;
		d["area"] = t.area;
		d["soil"] = t.material;
		out.push_back(d);
	}
	return out;
}

// Where soil has gone since the start, in m2 of side-on area.
Dictionary RigSim::soil_ledger() const {
	const rr::Ground::Ledger &l = sim_->ground.ledger();
	Dictionary out;
	out["pressed"] = l.pressed;
	out["shoved"] = l.shoved;
	out["dug"] = l.dug;
	out["deposited"] = l.deposited;
	out["spilled"] = l.spilled;
	return out;
}

void RigSim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("soil_ledger"), &RigSim::soil_ledger);
	ClassDB::bind_method(D_METHOD("set_soils", "soils"), &RigSim::set_soils);
	ClassDB::bind_method(D_METHOD("set_place_seed", "seed"), &RigSim::set_place_seed);
	ClassDB::bind_method(D_METHOD("soil_patch", "soil", "x"), &RigSim::soil_patch);
	ClassDB::bind_method(D_METHOD("set_ground_chunk", "chunk", "tops", "materials", "thicknesses"), &RigSim::set_ground_chunk);
	ClassDB::bind_method(D_METHOD("drop_ground_chunk", "chunk"), &RigSim::drop_ground_chunk);
	ClassDB::bind_method(D_METHOD("has_ground_chunk", "chunk"), &RigSim::has_ground_chunk);
	ClassDB::bind_method(D_METHOD("ground_height", "x"), &RigSim::ground_height);
	ClassDB::bind_method(D_METHOD("ground_tops", "first_column", "count"), &RigSim::ground_tops);
	ClassDB::bind_method(D_METHOD("add_water", "x0", "x1", "level"), &RigSim::add_water);
	ClassDB::bind_method(D_METHOD("clear_water"), &RigSim::clear_water);
	ClassDB::bind_method(D_METHOD("take_changed_chunks"), &RigSim::take_changed_chunks);
	ClassDB::bind_method(D_METHOD("chunk_pixels", "chunk"), &RigSim::chunk_pixels);
	ClassDB::bind_method(D_METHOD("place_rig", "spec", "x"), &RigSim::place_rig);
	ClassDB::bind_method(D_METHOD("carry_rig", "dx", "dy", "stop"), &RigSim::carry_rig);
	ClassDB::bind_method(D_METHOD("has_rig"), &RigSim::has_rig);
	ClassDB::bind_method(D_METHOD("set_drive", "throttle", "brake", "handbrake"), &RigSim::set_drive);
	ClassDB::bind_method(D_METHOD("set_selector", "selector"), &RigSim::set_selector);
	ClassDB::bind_method(D_METHOD("set_low_range", "low"), &RigSim::set_low_range);
	ClassDB::bind_method(D_METHOD("set_crawl_range", "crawl"), &RigSim::set_crawl_range);
	ClassDB::bind_method(D_METHOD("set_four_wheel_drive", "on"), &RigSim::set_four_wheel_drive);
	ClassDB::bind_method(D_METHOD("set_ignition", "on"), &RigSim::set_ignition);
	ClassDB::bind_method(D_METHOD("set_axle_driven", "station", "driven"), &RigSim::set_axle_driven);
	ClassDB::bind_method(D_METHOD("rig_bodies"), &RigSim::rig_bodies);
	ClassDB::bind_method(D_METHOD("rig_readings"), &RigSim::rig_readings);
	ClassDB::bind_method(D_METHOD("reshape_rig", "tubes", "mounts"), &RigSim::reshape_rig);
	ClassDB::bind_method(D_METHOD("set_hit_floor", "newtons"), &RigSim::set_hit_floor);
	ClassDB::bind_method(D_METHOD("take_hits"), &RigSim::take_hits);
	ClassDB::bind_method(D_METHOD("take_breaks"), &RigSim::take_breaks);
	ClassDB::bind_method(D_METHOD("set_fault", "station", "kind", "count"), &RigSim::set_fault);
	ClassDB::bind_method(D_METHOD("set_break_strength", "tyres", "coilovers", "shafts", "tracks"), &RigSim::set_break_strength, DEFVAL(-1.0));
	ClassDB::bind_method(D_METHOD("track_loop"), &RigSim::track_loop);
	ClassDB::bind_method(D_METHOD("set_track_off", "off"), &RigSim::set_track_off);
	BIND_ENUM_CONSTANT(BREAK_TYRE);
	BIND_ENUM_CONSTANT(BREAK_COILOVER);
	BIND_ENUM_CONSTANT(BREAK_SHAFT);
	BIND_ENUM_CONSTANT(BREAK_ROPE);
	BIND_ENUM_CONSTANT(BREAK_ANCHOR);
	BIND_ENUM_CONSTANT(BREAK_HITCH);
	BIND_ENUM_CONSTANT(BREAK_TRACK_THROWN);
	BIND_ENUM_CONSTANT(BREAK_TRACK_SNAPPED);
	ClassDB::bind_method(D_METHOD("set_trailer", "spec", "hitch"), &RigSim::set_trailer);
	ClassDB::bind_method(D_METHOD("add_trailer", "spec", "hitch"), &RigSim::add_trailer);
	ClassDB::bind_method(D_METHOD("drop_trailer"), &RigSim::drop_trailer);
	ClassDB::bind_method(D_METHOD("drop_trailers_from", "i"), &RigSim::drop_trailers_from);
	ClassDB::bind_method(D_METHOD("has_trailer"), &RigSim::has_trailer);
	ClassDB::bind_method(D_METHOD("trailer_count"), &RigSim::trailer_count);
	ClassDB::bind_method(D_METHOD("hitched", "i"), &RigSim::hitched, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("towing", "i"), &RigSim::towing, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("unhitch", "i"), &RigSim::unhitch, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("rehitch", "reach", "i"), &RigSim::rehitch, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("coupling_gap", "i"), &RigSim::coupling_gap, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("trailer_bodies", "i"), &RigSim::trailer_bodies, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("trailer_readings", "i"), &RigSim::trailer_readings, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("winch_hook", "x", "y", "holds"), &RigSim::winch_hook);
	ClassDB::bind_method(D_METHOD("winch_unhook"), &RigSim::winch_unhook);
	ClassDB::bind_method(D_METHOD("set_winch", "motor"), &RigSim::set_winch);
	ClassDB::bind_method(D_METHOD("step", "delta"), &RigSim::step);
	ClassDB::bind_method(D_METHOD("step_fixed", "steps"), &RigSim::step_fixed);
	ClassDB::bind_method(D_METHOD("time"), &RigSim::time);
	ClassDB::bind_method(D_METHOD("take_throws"), &RigSim::take_throws);
	ClassDB::bind_static_method("RigSim", D_METHOD("chunk_columns"), &RigSim::chunk_columns);
	ClassDB::bind_static_method("RigSim", D_METHOD("column_width"), &RigSim::column_width);
	ClassDB::bind_static_method("RigSim", D_METHOD("max_layers"), &RigSim::max_layers);
	ClassDB::bind_static_method("RigSim", D_METHOD("patch_noise", "x", "length", "seed"), &RigSim::patch_noise);
	ClassDB::bind_static_method("RigSim", D_METHOD("swing", "by", "at"), &RigSim::swing);
	BIND_ENUM_CONSTANT(SELECT_REVERSE);
	BIND_ENUM_CONSTANT(SELECT_NEUTRAL);
	BIND_ENUM_CONSTANT(SELECT_DRIVE);
	BIND_ENUM_CONSTANT(SELECT_SECOND);
	BIND_ENUM_CONSTANT(SELECT_FIRST);
}
