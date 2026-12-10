// Soils and a rig for the native tests. The soils are published Bekker values
// (Wong, Theory of Ground Vehicles, table of terrain values); the rig is a plain two-axle buggy.
#pragma once
#include "../src/world/sim.h"

#include <cmath>

namespace fixtures {

inline std::vector<rr::SoilMaterial> soils() {
	std::vector<rr::SoilMaterial> out(5);
	rr::SoilMaterial &rock = out[0];
	rock.id = "rock";
	rock.rigid = true;
	rock.rubber_mu = 0.85;
	rr::SoilMaterial &sand = out[1];
	sand.id = "dry_sand";
	sand.n = 1.1;
	sand.kc = 0.99e3;
	sand.kphi = 1528.43e3;
	sand.cohesion = 1.04e3;
	sand.tan_phi = std::tan(28.0 * M_PI / 180.0);
	sand.shear_k = 0.025;
	sand.rubber_mu = 0.9;
	sand.repose_tan = std::tan(33.0 * M_PI / 180.0);
	sand.tread_fill = 0.5;
	rr::SoilMaterial &hard = out[2];
	hard.id = "lean_clay_22";
	hard.n = 0.2;
	hard.kc = 16.43e3;
	hard.kphi = 1724.69e3;
	hard.cohesion = 68.95e3;
	hard.tan_phi = std::tan(20.0 * M_PI / 180.0);
	hard.shear_k = 0.006;
	hard.rubber_mu = 0.75;
	hard.repose_tan = std::tan(75.0 * M_PI / 180.0);
	hard.tread_fill = 0.02;
	rr::SoilMaterial &mud = out[3];
	mud.id = "heavy_clay_40";
	mud.n = 0.11;
	mud.kc = 1.84e3;
	mud.kphi = 103.27e3;
	mud.cohesion = 20.69e3;
	mud.tan_phi = std::tan(6.0 * M_PI / 180.0);
	mud.shear_k = 0.01;
	mud.rubber_mu = 0.35;
	mud.repose_tan = std::tan(45.0 * M_PI / 180.0);
	mud.tread_fill = 0.3;
	rr::SoilMaterial &bog = out[4];
	bog.id = "sandy_loam_32";
	bog.n = 0.5;
	bog.kc = 0.77e3;
	bog.kphi = 51.91e3;
	bog.cohesion = 5.17e3;
	bog.tan_phi = std::tan(11.0 * M_PI / 180.0);
	bog.shear_k = 0.02;
	bog.rubber_mu = 0.3;
	bog.repose_tan = std::tan(28.0 * M_PI / 180.0);
	bog.tread_fill = 0.35;
	return out;
}

// Flat or sloping ground of one soil from column lo to hi. slope is rise over run.
inline void fill(rr::Ground &g, int chunk_lo, int chunk_hi, uint8_t material, double slope = 0.0) {
	for (int c = chunk_lo; c <= chunk_hi; c++) {
		std::vector<rr::Column> cols(rr::kChunkColumns);
		for (int k = 0; k < rr::kChunkColumns; k++) {
			const double x = (double(c) * rr::kChunkColumns + k) * rr::kColumnWidth;
			cols[k].top = slope * x;
			cols[k].count = 1;
			cols[k].layers[0] = { material, 0.0f, 0.0f };
		}
		g.set_chunk(c, cols);
	}
}

inline rr::RigSpec buggy() {
	rr::RigSpec r;
	// a simple ladder of tubes, 3.6 m long
	r.tubes.push_back({ { -1.9, 0.0 }, { 1.9, 0.0 }, 0.022, 6.0 });
	r.tubes.push_back({ { -1.9, 0.6 }, { 1.9, 0.6 }, 0.022, 6.0 });
	r.tubes.push_back({ { -1.9, 0.0 }, { -1.9, 0.6 }, 0.022, 6.0 });
	r.tubes.push_back({ { 1.9, 0.0 }, { 1.9, 0.6 }, 0.022, 6.0 });
	r.masses.push_back({ { -0.9, 0.35 }, 400.0, 40.0 }); // engine and gearbox
	r.masses.push_back({ { 0.3, 0.3 }, 400.0, 60.0 });   // crew, tank, body
	for (int k = 0; k < 2; k++) {
		const double s = k == 0 ? -1.0 : 1.0; // rear, front
		rr::StationSpec st;
		st.hub = { s * 1.5, -0.45 };
		st.arm_pivot = { s * 0.6, -0.1 };
		st.shock_top = { s * 1.35, 0.6 };
		st.shock_on_arm = 0.8;
		st.handbrake_torque = k == 0 ? st.brake_torque : 0.0;
		st.coilover.free_length = 1.1;
		st.coilover.max_length = 1.05;
		st.coilover.min_length = 0.65;
		st.coilover.spring_rate = 25e3;
		r.stations.push_back(st);
	}
	rr::DrivelineSpec &d = r.driveline;
	d.engine.torque.points = { { 80, 540 }, { 157, 600 }, { 209, 640 }, { 262, 665 }, { 314, 678 }, { 366, 678 }, { 419, 650 }, { 471, 600 }, { 524, 530 }, { 576, 440 } };
	d.converter.capacity.points = { { 0.0, 8.0 }, { 0.4, 8.3 }, { 0.6, 8.8 }, { 0.8, 10.4 }, { 0.9, 13.2 } };
	d.converter.torque_ratio.points = { { 0.0, 2.1 }, { 0.4, 1.6 }, { 0.6, 1.35 }, { 0.8, 1.1 }, { 0.9, 1.0 } };
	d.gearbox.upshift.points = { { 0.0, 190 }, { 1.0, 480 } };
	d.gearbox.downshift.points = { { 0.0, 120 }, { 1.0, 330 } };
	d.axles.resize(2);
	d.axles[1].part_time = true;
	return r;
}

// A small crawler: a 4.6 m hull on five road wheels a side, each on a trailing arm and coilover, a belt round
// them from a drive sprocket at the back to an idler at the front, two return rollers. The buggy's driveline.
inline rr::RigSpec crawler() {
	rr::RigSpec r = buggy();
	r.tubes.clear();
	r.tubes.push_back({ { -2.3, -0.1 }, { 2.3, -0.1 }, 0.03, 14.0 });
	r.tubes.push_back({ { -2.3, 0.7 }, { 2.3, 0.7 }, 0.03, 10.0 });
	r.tubes.push_back({ { -2.3, -0.1 }, { -2.3, 0.7 }, 0.03, 10.0 });
	r.tubes.push_back({ { 2.3, -0.1 }, { 2.3, 0.7 }, 0.03, 10.0 });
	r.masses.clear();
	r.masses.push_back({ { -1.4, 0.35 }, 700.0, 120.0 }); // engine and gearbox
	r.masses.push_back({ { 0.4, 0.35 }, 1300.0, 600.0 }); // crew, tank, body
	r.masses.push_back({ { 0.0, -0.3 }, 2.0 * 55.0 * 11.0, 0.0 }); // the two tracks' links
	r.stations.clear();
	const double hubs[5] = { -1.6, -0.8, 0.0, 0.8, 1.6 };
	for (int k = 0; k < 5; k++) {
		rr::StationSpec st;
		st.hub = { hubs[k], -0.55 };
		st.arm_pivot = { hubs[k] + 0.45, -0.25 };
		st.shock_top = { hubs[k] + 0.09, 0.30 };
		st.shock_on_arm = 0.8;
		st.arm_mass = 25.0;
		st.hub_mass = 10.0;
		st.brake_torque = 2400.0;
		st.handbrake_torque = 2400.0;
		st.tyre.radius = 0.3;
		st.tyre.width = 0.12;
		st.tyre.rim_radius = 0.25;
		st.tyre.sidewall = 0.05;
		st.tyre.vertical_stiffness = 900e3;
		st.tyre.rated_load = 9000.0;
		st.tyre.mass = 40.0;
		st.tyre.inertia = 1.4;
		st.coilover.free_length = 0.88;
		st.coilover.max_length = 0.86;
		st.coilover.min_length = 0.55;
		st.coilover.spring_rate = 60e3;
		st.coilover.damping_bump = 3000;
		st.coilover.damping_rebound = 5000;
		r.stations.push_back(st);
	}
	r.driveline.axles.assign(5, rr::AxleDriveSpec());
	for (int k = 1; k < 5; k++) r.driveline.axles[k].connected = false; // one shaft, to the sprocket
	r.driveline.axles[0].final_drive = 4.56;
	r.has_track = true;
	rr::TrackSpec &t = r.track;
	for (int k = 0; k < 5; k++) t.stations.push_back(k);
	t.sprocket = { -2.2, -0.25 };
	t.idler = { 2.25, -0.3 };
	t.rollers = { { -1.0, 0.0 }, { 1.0, 0.0 } };
	r.drag_area = 2.5;
	return r;
}

// The buggy on four track pods in place of its tyres: a triangle under each hub, the hub's sprocket at its top
// driving a rubber belt round two corner idlers and three bogie wheels, held level by an anti-torque arm.
inline rr::RigSpec podded() {
	rr::RigSpec r = buggy();
	for (rr::StationSpec &st : r.stations) {
		st.has_pod = true;
		rr::PodSpec &p = st.pod;
		p.sprocket_radius = 0.25;
		p.wheels = { { -0.62, -0.40 }, { 0.62, -0.40 }, { -0.28, -0.47 }, { 0.0, -0.47 }, { 0.28, -0.47 } };
		p.radii = { 0.17, 0.17, 0.11, 0.11, 0.11 };
		p.belt.width = 0.38;
		p.belt.thickness = 0.05;
		p.belt.pitch = 0.1;
		p.belt.kg_per_m = 18.0;
		p.belt.rubber = 1.0;
		p.belt.grouser = 0.025;
		p.belt.pad_stiffness = 8e6;
		p.belt.tension = 6e3;
		p.belt.give = 300e3;
		p.belt.recoil = 0.0;
		p.belt.take_up = 0.0;
		p.belt.strength = 0.0;
		st.tyre.radius = 0.47 + 0.11 + 0.05;   // the hub stands as high as the bottom of the pod lies below it
		st.tyre.mass = 30.0;
		st.tyre.inertia = 1.2;
	}
	r.driveline.axles[1].part_time = false;
	return r;
}

// A box trailer on one axle: a 2.4 m deck, a drawbar out to its coupling, 500 kg of load just ahead of the axle.
inline rr::RigSpec box_trailer() {
	rr::RigSpec r;
	r.tubes.push_back({ { -2.4, 0.0 }, { 0.0, 0.0 }, 0.025, 8.0 });
	r.tubes.push_back({ { -2.4, 0.5 }, { 0.0, 0.5 }, 0.025, 4.0 });
	r.tubes.push_back({ { -2.4, 0.0 }, { -2.4, 0.5 }, 0.025, 4.0 });
	r.tubes.push_back({ { 0.0, 0.0 }, { 0.0, 0.5 }, 0.025, 4.0 });
	r.tubes.push_back({ { 0.0, 0.0 }, { 1.4, 0.25 }, 0.03, 10.0 }); // the drawbar
	r.masses.push_back({ { -1.1, 0.4 }, 500.0, 120.0 });
	rr::StationSpec st;
	st.hub = { -1.4, -0.25 };
	st.arm_pivot = { -0.6, -0.05 };
	st.shock_top = { -1.3, 0.5 };
	st.shock_on_arm = 0.8;
	st.arm_mass = 20.0;
	st.hub_mass = 60.0;
	st.brake_torque = 3000.0;
	st.handbrake_torque = 3000.0;
	st.tyre.radius = 0.4;
	st.coilover.free_length = 0.95;
	st.coilover.max_length = 0.9;
	st.coilover.min_length = 0.55;
	st.coilover.spring_rate = 40e3;
	st.coilover.damping_bump = 1500;
	st.coilover.damping_rebound = 2500;
	r.stations.push_back(st);
	r.driveline.has_engine = false;
	r.driveline.has_gearbox = false;
	r.driveline.axles.resize(1);
	r.driveline.axles[0].connected = false;
	r.drag_area = 1.2;
	return r;
}

inline rr::HitchSpec ball_hitch() {
	rr::HitchSpec h;
	h.at = { -2.05, 0.25 };
	h.coupling = { 1.4, 0.25 };
	return h;
}

} // namespace fixtures
