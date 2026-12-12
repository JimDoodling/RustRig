// Native physics tests. Each test builds a small world, runs it and checks a physical fact.
#include "fixtures.h"

#include "../src/soil/plough.h"

#include <cstdio>
#include <ctime>
#include <cstring>
#include <functional>
#include <string>

using namespace rr;

static int g_failed = 0;
static bool g_verbose = false;
#define CHECK(cond, ...)                                  \
	do {                                                  \
		if (!(cond)) {                                    \
			g_failed++;                                   \
			std::printf("    FAIL %s:%d  %s\n      ", __FILE__, __LINE__, #cond); \
			std::printf(__VA_ARGS__);                     \
			std::printf("\n");                            \
		}                                                 \
	} while (0)
#define NOTE(...)            \
	do {                     \
		if (g_verbose) {     \
			std::printf("    "); \
			std::printf(__VA_ARGS__); \
			std::printf("\n"); \
		}                    \
	} while (0)

static double chassis_x(const Sim &s) { return double(b2Body_GetPosition(s.rig.chassis()).x); }
static double chassis_y(const Sim &s) { return double(b2Body_GetPosition(s.rig.chassis()).y); }
static double chassis_angle(const Sim &s) { return b2Rot_GetAngle(b2Body_GetRotation(s.rig.chassis())); }
static double total_load(const Sim &s) {
	double n = 0.0;
	for (const auto &st : s.rig.stations()) n += st.tyre.fy;
	return n;
}

// ---------------------------------------------------------------- coilover

static void test_dual_rate_coilover() {
	CoiloverSpec c;
	c.spring_rate = 40e3;
	c.tender_rate = 30e3;
	c.free_length = 1.0;
	c.crossover_length = 0.8;
	const double both = 40e3 * 30e3 / 70e3;
	CHECK(coilover_spring_force(c, 1.1) == 0.0, "pulls when longer than free");
	CHECK(std::fabs(coilover_spring_force(c, 0.9) - both * 0.1) < 1e-6, "soft part: %.1f N", coilover_spring_force(c, 0.9));
	const double at = coilover_spring_force(c, 0.8), below = coilover_spring_force(c, 0.7);
	CHECK(std::fabs(at - both * 0.2) < 1e-6, "force jumps at the crossover: %.1f N", at);
	CHECK(std::fabs((below - at) / 0.1 - 40e3) < 1e-3, "main rate after crossover is %.0f N/m", (below - at) / 0.1);
	c.tender_rate = 0.0;
	CHECK(std::fabs(coilover_spring_force(c, 0.9) - 4000.0) < 1e-6, "single spring: %.1f N", coilover_spring_force(c, 0.9));
}

// ---------------------------------------------------------------- soil
static void test_soil_bookkeeping() {
	Ground g;
	g.set_materials(fixtures::soils());
	fixtures::fill(g, 0, 0, 2);
	g.deposit(10, 1, 0.2); // 20 cm of loose sand on hardpack
	CHECK(std::fabs(g.at(10)->top - 0.2) < 1e-9, "top %.4f", g.at(10)->top);
	CHECK(g.at(10)->count == 2 && g.top_material(10) == 1, "layers %d", g.at(10)->count);
	g.press(10, 0.05);
	CHECK(std::fabs(g.at(10)->top - 0.15) < 1e-6 && std::fabs(g.at(10)->layers[0].sink - 0.05) < 1e-6, "pressed top %.4f sink %.4f", g.at(10)->top, g.at(10)->layers[0].sink);
	std::vector<Removed> out;
	const double took = g.lower(10, 0.5, &out);
	CHECK(std::fabs(took - 0.5) < 1e-6 && out.size() == 2, "took %.4f in %zu pieces", took, out.size());
	CHECK(g.at(10)->count == 1 && g.top_material(10) == 2, "sand should be gone");
	// rock does not come off
	Ground r;
	r.set_materials(fixtures::soils());
	fixtures::fill(r, 0, 0, 0);
	CHECK(r.lower(5, 0.1, nullptr) == 0.0, "rock was dug");
}

static void test_pile_slumps_to_repose() {
	Ground g;
	g.set_materials(fixtures::soils());
	fixtures::fill(g, 0, 0, 0);
	for (int i = 95; i <= 105; i++) g.deposit(i, 1, 1.0); // a 1 m block of sand on rock
	double before = 0.0;
	for (int i = 0; i < kChunkColumns; i++) before += g.at(i)->top;
	for (int k = 0; k < 120 * 20; k++) g.slump(kStep);
	double after = 0.0, steepest = 0.0, peak = 0.0;
	for (int i = 0; i < kChunkColumns; i++) {
		after += g.at(i)->top;
		peak = std::max(peak, g.at(i)->top);
		if (i > 0) steepest = std::max(steepest, std::fabs(g.at(i)->top - g.at(i - 1)->top) / kColumnWidth);
	}
	NOTE("pile: peak %.3f m, steepest face %.1f deg", peak, std::atan(steepest) * 180 / M_PI);
	CHECK(std::fabs(after - before) < 1e-6, "sand was lost or made: %.6f -> %.6f", before, after);
	CHECK(std::atan(steepest) * 180 / M_PI < 34.0, "face still at %.1f deg", std::atan(steepest) * 180 / M_PI);
	CHECK(peak < 0.75 && peak > 0.3, "peak %.3f", peak);
}

// A flat of `soil` with a bank 0.3 m high starting at x = 5 m, and a level bar about to run into the bank.
static Ploughed run_bar_into_bank(Ground &g, uint8_t soil, double speed) {
	g.set_materials(fixtures::soils());
	fixtures::fill(g, 0, 0, soil);
	for (int64_t i = Ground::column_at(5.0); i < kChunkColumns; i++) g.at(i)->top = 0.3;
	Bar bar;
	bar.ax = 4.0;
	bar.bx = 4.915;
	bar.ay = bar.by = 0.15;
	bar.radius = 0.03;
	bar.avx = bar.bvx = speed;
	return plough(g, bar, 1.2, 1500.0, kStep);
}

static void test_a_pushed_heap_runs_off_round_the_pusher() {
	// Mud pushed onto the same spot again and again, as the nose of a bogged rig does. With nothing said of
	// how wide the pusher is the heap only grows; a tyre's width keeps a low wave, a frame's width a heap.
	double tall[3] = { 0.0, 0.0, 0.0 }, off[3] = { 0.0, 0.0, 0.0 }, steepest = 0.0;
	const double widths[3] = { 0.0, 0.4, 1.4 };
	double lie = 0.0;
	for (int w = 0; w < 3; w++) {
		Ground g;
		g.set_materials(fixtures::soils());
		fixtures::fill(g, 0, 0, 4);
		lie = std::min(g.material(4).repose_tan, 1.0);
		for (int k = 0; k < 1600; k++) {
			g.deposit(100, 4, 0.01);
			g.shove(100, 0.01, 101, widths[w], &off[w]);
		}
		for (int i = 101; i < 200; i++) {
			tall[w] = std::max(tall[w], g.at(i)->top);
			if (w == 1) steepest = std::max(steepest, g.at(i)->top - g.at(i + 1)->top);
		}
		CHECK(std::fabs(g.ledger().spilled - off[w] * kColumnWidth) < 1e-9, "the ledger says %.4f m2 ran off, the pushes said %.4f", g.ledger().spilled, off[w] * kColumnWidth);
	}
	NOTE("16 m of mud pushed onto one spot: the heap stands %.2f m with no width given, %.2f m ahead of a 0.4 m tyre, %.2f m ahead of a 1.4 m frame", tall[0], tall[1], tall[2]);
	CHECK(off[0] == 0.0 && tall[0] > 0.8, "with no width given %.3f m ran off and the heap stands %.2f m", off[0], tall[0]);
	CHECK(tall[1] < 0.5 * 0.4 * lie + 0.03 && tall[1] > 0.5 * 0.5 * 0.4 * lie, "ahead of a tyre the heap stands %.3f m (soil lies across half its width to %.3f m)", tall[1], 0.5 * 0.4 * lie);
	CHECK(tall[2] < 0.5 * 1.4 * lie + 0.03 && tall[2] > tall[1] + 0.1, "ahead of the frame the heap stands %.3f m (%.3f m at most)", tall[2], 0.5 * 1.4 * lie);
	CHECK(steepest < kColumnWidth * lie + 0.01, "the heap falls away at up to %.3f m a column: steeper than the mud can lie", steepest);
}

static void test_bar_ploughs_soft_soil_only() {
	// 1.5 t behind a bar at 8 m/s: a mud bank cannot stop that, so it is pushed aside and pushes back
	Ground mud;
	const Ploughed fast = run_bar_into_bank(mud, 4, 8.0);
	const int64_t face = Ground::column_at(5.0);
	NOTE("mud bank at 8 m/s: %.0f J of work, %.0f N on the bar, face cut to %.3f m, soil ahead now %.3f m", fast.work, fast.fx, mud.at(face)->top, mud.at(face + 3)->top);
	CHECK(fast.work > 0.0 && fast.fx < -500.0 && fast.fx > -0.5 * 1500.0 * 8.0 / kStep, "push on the bar %.0f N", fast.fx);
	CHECK(mud.at(face)->top < 0.13, "the bank is still in the bar's way at %.3f m", mud.at(face)->top);
	CHECK(mud.at(face + 3)->top > 0.3, "nothing was pushed ahead");
	double soil = 0.0, steepest = 0.0;
	for (int64_t i = 0; i < kChunkColumns; i++) soil += mud.at(i)->top * kColumnWidth;
	for (int64_t i = face + 4; i + 1 < kChunkColumns; i++) steepest = std::max(steepest, std::fabs(mud.at(i)->top - mud.at(i + 1)->top) / kColumnWidth);
	CHECK(std::fabs(soil - 0.3 * (kChunkColumns - face) * kColumnWidth) < 1e-6, "soil went missing: %.5f m2 is there", soil);
	CHECK(std::atan(steepest) * 180 / M_PI < 40.0, "the pushed-up bank stands at %.0f deg", std::atan(steepest) * 180 / M_PI);
	// firm clay stops the same bar at walking pace: it is left standing for the collision to deal with
	Ground clay;
	const Ploughed slow = run_bar_into_bank(clay, 2, 1.0);
	CHECK(slow.work == 0.0 && clay.at(face)->top == 0.3, "clay gave way to a slow bar: %.0f J", slow.work);
	// rock never moves, and a bar that is not moving moves nothing
	Ground rock, still;
	CHECK(run_bar_into_bank(rock, 0, 30.0).work == 0.0 && rock.at(face)->top == 0.3, "rock was ploughed");
	CHECK(run_bar_into_bank(still, 4, 0.0).work == 0.0, "a still bar moved soil");
}

// ---------------------------------------------------------------- tyre
// Hold a wheel at a height over the ground for a moment and return the vertical force on it.
static double tyre_force_at(Ground &g, const TyreSpec &t, double y, TyreState &st) {
	WheelMotion w;
	w.x = 6.4;
	w.y = y;
	TyreForces f;
	for (int k = 0; k < 400; k++) f = tyre_step(g, t, st, w, kStep / kSubsteps);
	return f.fy;
}

static void test_tyre_stiffness_on_rock() {
	Ground g;
	g.set_materials(fixtures::soils());
	fixtures::fill(g, 0, 0, 0);
	TyreSpec t;
	t.count = 1;
	// find the deflection that carries the rated load, then the slope there
	double lo = 0.0, hi = 0.1;
	for (int k = 0; k < 40; k++) {
		TyreState st;
		const double mid = 0.5 * (lo + hi);
		if (tyre_force_at(g, t, t.radius - mid, st) < t.rated_load) lo = mid; else hi = mid;
	}
	TyreState a, b;
	const double k = (tyre_force_at(g, t, t.radius - hi - 0.0005, a) - tyre_force_at(g, t, t.radius - hi + 0.0005, b)) / 0.001;
	NOTE("rated load at %.1f mm deflection, stiffness %.0f N/m (spec %.0f)", hi * 1000, k, t.vertical_stiffness);
	CHECK(std::fabs(k - t.vertical_stiffness) / t.vertical_stiffness < 0.05, "stiffness %.0f vs %.0f", k, t.vertical_stiffness);
}

static void test_tyre_sinks_in_sand_and_less_the_second_time() {
	Ground g;
	g.set_materials(fixtures::soils());
	fixtures::fill(g, 0, 0, 1);
	TyreSpec t;
	t.count = 1;
	// lower the wheel until the sand carries 3.7 kN
	double lo = 0.0, hi = 0.4, sink = 0.0;
	for (int k = 0; k < 30; k++) {
		Ground trial = g;
		TyreState st;
		const double mid = 0.5 * (lo + hi);
		if (tyre_force_at(trial, t, t.radius - mid, st) < 3700.0) lo = mid; else hi = mid;
		sink = -trial.at(128)->top;
	}
	NOTE("3.7 kN on dry sand: axle drops %.1f mm, rut %.1f mm deep", hi * 1000, sink * 1000);
	// Bekker's own answer for a rigid wheel of this size on this sand. An aired-down tyre flattens and
	// spreads its load, so it should sink somewhat less than that, never more.
	const SoilMaterial sand = fixtures::soils()[1];
	const double bekker = std::pow(3.0 * 3700.0 / (t.width * (3.0 - sand.n) * (sand.kc / t.width + sand.kphi) * std::sqrt(2.0 * t.radius)), 2.0 / (2.0 * sand.n + 1.0));
	NOTE("Bekker's rigid wheel would sink %.1f mm", bekker * 1000);
	CHECK(sink > 0.45 * bekker && sink < 1.02 * bekker, "rut %.3f m against Bekker's %.3f m", sink, bekker);
	// the same load again in the same rut goes no deeper
	TyreState st;
	tyre_force_at(g, t, t.radius - hi, st);
	const double first = -g.at(128)->top;
	tyre_force_at(g, t, t.radius - hi, st);
	CHECK(std::fabs(-g.at(128)->top - first) < 1e-4, "rut deepened on the second pass: %.4f -> %.4f", first, -g.at(128)->top);
}

// Fresh snow, packed snow and ice as soils.json has them: fresh snow pressed under a wheel packs, and a spinning
// tyre pushes hardest on fresh snow (its lugs bite), less on packed snow (rubber sliding on it) and least on ice.
static double rut_under(const Ground &g, const TyreSpec &t, double x, double load, double spin, double *thrust);

static std::vector<SoilMaterial> snows() {
	SoilMaterial loose, packed, ice;
	loose.id = "loose_snow";
	loose.n = 1.6; loose.kc = 4370.0; loose.kphi = 196720.0; loose.cohesion = 1030.0; loose.tan_phi = std::tan(19.7 * M_PI / 180.0);
	loose.shear_k = 0.025; loose.rubber_mu = 0.45; loose.density = 150.0; loose.packs_into = 1; loose.packs_after = 0.04;
	loose.tread_fill = 0.35; loose.repose_tan = 1.0;
	packed.id = "snow";
	packed.n = 1.0; packed.kc = 40000.0; packed.kphi = 4000000.0; packed.cohesion = 3000.0; packed.tan_phi = std::tan(16.7 * M_PI / 180.0);
	packed.shear_k = 0.015; packed.rubber_mu = 0.22; packed.density = 450.0;
	packed.tread_fill = 0.2; packed.repose_tan = std::tan(60.0 * M_PI / 180.0);
	ice.id = "ice";
	ice.rigid = true; ice.rubber_mu = 0.12; ice.density = 900.0;
	return { loose, packed, ice };
}

static void test_fresh_snow_packs_and_grips_more_than_packed_snow_and_ice() {
	TyreSpec t;
	t.count = 1;
	double thrust[3] = { 0.0, 0.0, 0.0 }, rut[3] = { 0.0, 0.0, 0.0 };
	for (uint8_t soil = 0; soil < 3; soil++) {
		Ground g;
		g.set_materials(snows());
		fixtures::fill(g, 0, 30, soil);
		rut[soil] = rut_under(g, t, 10.0, 3700.0, 6.0, &thrust[soil]);
	}
	NOTE("3.7 kN on one spinning tyre: fresh snow rut %.0f mm, %.0f N of thrust; packed snow %.0f mm, %.0f N; ice %.0f mm, %.0f N",
			rut[0] * 1000, thrust[0], rut[1] * 1000, thrust[1], rut[2] * 1000, thrust[2]);
	CHECK(thrust[0] > 1.1 * thrust[1] && thrust[1] > 1.5 * thrust[2] && thrust[2] > 0.0, "thrust %.0f (fresh) %.0f (packed) %.0f (ice) N", thrust[0], thrust[1], thrust[2]);
	CHECK(rut[0] > 3.0 * rut[1] && rut[2] == 0.0, "ruts %.3f (fresh) %.3f (packed) %.3f (ice) m: fresh snow should sink far deeper", rut[0], rut[1], rut[2]);
	// pressed down under a wheel, fresh snow is packed snow
	Ground g;
	g.set_materials(snows());
	fixtures::fill(g, 0, 30, 0);
	TyreState st;
	tyre_force_at(g, t, t.radius - 0.12, st);
	const Column *under = g.at(128);
	CHECK(under->layers[0].material == 1, "the snow under the wheel is still %s", g.material(under->layers[0].material).id.c_str());
	CHECK(g.at(40)->layers[0].material == 0, "snow away from the wheel was packed");
	// a column packed under a tyre packs the ones beside it that the tyre has pressed too, not the ones it has not
	Ground row;
	row.set_materials(snows());
	fixtures::fill(row, 0, 2, 0);
	for (int64_t k = 100; k < 106; k++) row.press(k, 0.025);
	row.press(103, 0.02);
	int packed = 0;
	for (int64_t k = 100; k < 106; k++) packed += row.at(k)->layers[0].material == 1;
	CHECK(packed == 6, "%d of the 6 columns under the tyre packed", packed);
	CHECK(row.at(99)->layers[0].material == 0 && row.at(106)->layers[0].material == 0, "snow beside the tyre's track was packed");
}

// Studs and chains: on ice a studded tyre pushes about twice as hard as bare rubber and a chained one about three
// times; on fresh snow (its lugs bite in the snow itself) neither changes much.
static void test_studs_and_chains_grip_ice() {
	double ice[3], fresh[3];
	const double floors[3] = { 0.0, 0.24, 0.36 };
	for (int k = 0; k < 3; k++) {
		TyreSpec t;
		t.count = 1;
		t.grip_floor = floors[k];
		for (uint8_t soil : { uint8_t(0), uint8_t(2) }) {
			Ground g;
			g.set_materials(snows());
			fixtures::fill(g, 0, 30, soil);
			double thrust = 0.0;
			rut_under(g, t, 10.0, 3700.0, 6.0, &thrust);
			(soil == 2 ? ice : fresh)[k] = thrust;
		}
	}
	NOTE("on ice: bare %.0f N, studs %.0f N, chains %.0f N; on fresh snow: bare %.0f, studs %.0f, chains %.0f", ice[0], ice[1], ice[2], fresh[0], fresh[1], fresh[2]);
	CHECK(ice[1] > 1.7 * ice[0] && ice[2] > 1.4 * ice[1], "thrust on ice %.0f (bare) %.0f (studs) %.0f (chains) N", ice[0], ice[1], ice[2]);
	CHECK(fresh[2] < 1.3 * fresh[0], "chains on fresh snow gave %.0f N against %.0f bare: the snow, not the rubber, gives way there", fresh[2], fresh[0]);
}

// ---------------------------------------------------------------- soft and hard patches
static void test_patches_are_smooth_repeatable_and_bounded() {
	// the noise itself: between -1 and +1, the same every time asked, no jumps, and different for another seed
	double lowest = 1.0, highest = -1.0, steepest = 0.0, apart = 0.0;
	for (uint32_t seed : { 0u, 1u, 77u, 4000000000u }) {
		for (int k = -40000; k < 40000; k++) {
			const double x = k * 0.01, here = place_noise(x, seed), next = place_noise(x + 0.01, seed);
			lowest = std::min(lowest, here);
			highest = std::max(highest, here);
			steepest = std::max(steepest, std::fabs(next - here) / 0.01);
			apart = std::max(apart, std::fabs(here - place_noise(x, seed + 1)));
			if (here != place_noise(x, seed)) CHECK(false, "noise at %.2f changed between two askings", x);
		}
	}
	NOTE("noise runs from %.3f to %.3f, steepest %.2f per unit, another seed differs by up to %.2f", lowest, highest, steepest, apart);
	CHECK(lowest >= -1.0 && highest <= 1.0, "noise out of bounds: %.3f .. %.3f", lowest, highest);
	CHECK(lowest < -0.9 && highest > 0.9, "noise does not use its range: %.3f .. %.3f", lowest, highest);
	CHECK(steepest <= 3.0 + 1e-6, "noise jumps: %.2f per unit (an eased run between two values can reach 3)", steepest);
	CHECK(apart > 1.0, "another seed gives much the same noise: %.3f apart at most", apart);

	// a soil's patches: every value stays physical however far it is set to vary, and neighbouring columns differ little
	SoilMaterial loam = fixtures::soils()[1];
	loam.tan_phi = std::tan(35.0 * M_PI / 180.0);
	for (double by : { 0.1, 0.25, 1.0 }) {
		loam.varies_by = by;
		loam.varies_over = 5.0; // the shortest the panel allows
		double softest = 1.0, hardest = 1.0, step = 0.0;
		for (int k = -4000; k < 4000; k++) {
			const double x = k * kColumnWidth;
			const Patch here = loam.patch(x, 9), next = loam.patch(x + kColumnWidth, 9);
			softest = std::min(softest, here.firm);
			hardest = std::max(hardest, here.firm);
			step = std::max(step, std::fabs(next.packing - here.packing));
			CHECK(here.packing >= -1.0 && here.packing <= 1.0, "packing %.3f", here.packing);
			CHECK(here.firm >= 1.0 / (1.0 + by) - 1e-12 && here.firm <= 1.0 + by + 1e-12, "firm %.3f at %.0f%%", here.firm, by * 100);
			CHECK(here.grip >= 1.0 / (1.0 + 0.5 * by) - 1e-12 && here.grip <= 1.0 + 0.5 * by + 1e-12, "grip %.3f at %.0f%%", here.grip, by * 100);
			CHECK((here.firm - 1.0) * (here.grip - 1.0) >= 0.0, "firm %.3f and grip %.3f do not move together", here.firm, here.grip);
			CHECK(loam.cohesion_at(here) > 0.0 && loam.tan_phi_at(here) > 0.0 && loam.tan_phi_at(here) <= kSteepestFriction + 1e-12, "cohesion %.0f Pa, friction angle %.1f deg", loam.cohesion_at(here), std::atan(loam.tan_phi_at(here)) * 180.0 / M_PI);
			CHECK(loam.rubber_mu_at(here) > 0.0 && loam.rubber_mu_at(here) <= kMostRubberGrip + 1e-12, "rubber grip %.2f", loam.rubber_mu_at(here));
		}
		NOTE("varies by %.0f%% over 5 m: firmness from %.2fx to %.2fx, packing changes %.3f at most from one column to the next", by * 100, softest, hardest, step);
		CHECK(softest < 1.0 - 0.4 * by / (1.0 + by) && hardest > 1.0 + 0.4 * by, "patches barely differ: %.2fx .. %.2fx", softest, hardest);
		CHECK(step < 0.06, "packing jumps %.3f between neighbouring columns", step);
	}

	// no variation: exactly the soil as set, wherever and whatever the seed
	Ground g;
	g.set_materials(fixtures::soils());
	g.set_place_seed(123456);
	for (int k = 0; k < 2000; k++) {
		const Patch here = g.patch(uint8_t(k % 5), k * 0.37 - 300.0);
		CHECK(here.packing == 0.0 && here.firm == 1.0 && here.grip == 1.0, "a soil that does not vary has a patch: %.3f %.3f %.3f", here.packing, here.firm, here.grip);
	}
}

// Where a soil's softest and hardest patches lie between two places.
static void softest_and_hardest(const Ground &g, uint8_t soil, double from, double to, double &soft_x, double &hard_x) {
	soft_x = hard_x = from;
	for (double x = from; x < to; x += 0.25) {
		if (g.patch(soil, x).packing < g.patch(soil, soft_x).packing) soft_x = x;
		if (g.patch(soil, x).packing > g.patch(soil, hard_x).packing) hard_x = x;
	}
}

// Lower a wheel onto the ground at x until it carries `load`, and say how deep a rut that leaves. With
// spin (rad/s) the wheel is then spun where it stands for a moment and the push along the road returned.
static double rut_under(const Ground &g, const TyreSpec &t, double x, double load, double spin, double *thrust) {
	double lo = 0.0, hi = 0.4, rut = 0.0;
	for (int k = 0; k < 30; k++) {
		Ground trial = g;
		TyreState st;
		WheelMotion w;
		w.x = x;
		w.y = t.radius - 0.5 * (lo + hi);
		TyreForces f;
		for (int n = 0; n < 400; n++) f = tyre_step(trial, t, st, w, kStep / kSubsteps);
		if (f.fy < load) lo = 0.5 * (lo + hi); else hi = 0.5 * (lo + hi);
		rut = -trial.at(Ground::column_at(x))->top;
		if (k == 29 && thrust) {
			w.omega = -spin;
			for (int n = 0; n < 60; n++) f = tyre_step(trial, t, st, w, kStep / kSubsteps);
			*thrust = f.fx;
		}
	}
	return rut;
}

static void test_a_soft_patch_sinks_deeper_and_grips_less() {
	std::vector<SoilMaterial> soils = fixtures::soils();
	for (SoilMaterial &m : soils) {
		m.varies_by = 0.3;
		m.varies_over = 20.0;
		m.tread_fill = 0.0; // no digging: the same wheel load is to be compared, not the holes it spins
	}
	TyreSpec t;
	t.count = 1;
	for (uint8_t soil : { uint8_t(1), uint8_t(4) }) { // sand, and the sandy loam bog
		Ground g, steady;
		g.set_materials(soils);
		g.set_place_seed(31);
		fixtures::fill(g, 0, 30, soil);
		steady.set_materials(fixtures::soils());
		fixtures::fill(steady, 0, 30, soil);
		double soft_x, hard_x, soft_thrust = 0.0, hard_thrust = 0.0;
		softest_and_hardest(g, soil, 10.0, 370.0, soft_x, hard_x);
		const Patch soft = g.patch(soil, soft_x), hard = g.patch(soil, hard_x);
		const double soft_rut = rut_under(g, t, soft_x, 3700.0, 6.0, &soft_thrust);
		const double hard_rut = rut_under(g, t, hard_x, 3700.0, 6.0, &hard_thrust);
		const double usual_rut = rut_under(steady, t, soft_x, 3700.0, 0.0, nullptr);
		NOTE("%s varying 30%% over 20 m, 3.7 kN on one tyre: soft patch (%.2fx firm) rut %.0f mm and %.0f N of thrust, hard patch (%.2fx) rut %.0f mm and %.0f N; the same soil unvarying %.0f mm",
				soils[soil].id.c_str(), soft.firm, soft_rut * 1000, soft_thrust, hard.firm, hard_rut * 1000, hard_thrust, usual_rut * 1000);
		CHECK(soft.firm < 0.85 && hard.firm > 1.2, "no soft and hard patch found: %.2f, %.2f", soft.firm, hard.firm);
		CHECK(soft_rut > usual_rut * 1.05 && usual_rut > hard_rut * 1.05, "ruts %.4f (soft) %.4f (usual) %.4f (hard) m", soft_rut, usual_rut, hard_rut);
		CHECK(soft_thrust < 0.92 * hard_thrust && soft_thrust > 0.0, "thrust %.0f N on the soft patch, %.0f N on the hard", soft_thrust, hard_thrust);
	}
	// rock does not sink at all, but a spinning tyre's push on it follows its grip there
	Ground rock;
	rock.set_materials(soils);
	rock.set_place_seed(31);
	fixtures::fill(rock, 0, 30, 0);
	double slick_x, grippy_x, slick_thrust = 0.0, grippy_thrust = 0.0;
	softest_and_hardest(rock, 0, 10.0, 370.0, slick_x, grippy_x);
	CHECK(rut_under(rock, t, slick_x, 3700.0, 6.0, &slick_thrust) == 0.0, "rock sank");
	rut_under(rock, t, grippy_x, 3700.0, 6.0, &grippy_thrust);
	const double grips = rock.patch(0, grippy_x).grip / rock.patch(0, slick_x).grip;
	NOTE("rock: %.0f N of thrust on its slickest patch, %.0f N on its grippiest (grip %.2fx apart)", slick_thrust, grippy_thrust, grips);
	CHECK(std::fabs(grippy_thrust / slick_thrust - grips) < 0.03 * grips, "thrust %.3fx apart, grip %.3fx", grippy_thrust / slick_thrust, grips);
}

// A drive over sand, part throttle then full: where the rig ends up and how deep a rut it left on the way.
static void sand_drive(double varies_by, double varies_over, uint32_t seed, double &x, double &rut, double *seconds = nullptr) {
	Sim s;
	std::vector<SoilMaterial> soils = fixtures::soils();
	for (SoilMaterial &m : soils) {
		m.varies_by = varies_by;
		m.varies_over = varies_over;
	}
	s.ground.set_materials(soils);
	s.ground.set_place_seed(seed);
	fixtures::fill(s.ground, -8, 40, 1);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.drive.selector = Selector::Drive;
	const std::clock_t began = std::clock();
	for (int k = 0; k < 120 * 6; k++) {
		s.rig.controls.drive.throttle = (k / 60) % 2 ? 1.0 : 0.3;
		s.step_fixed(1);
	}
	if (seconds) *seconds = double(std::clock() - began) / CLOCKS_PER_SEC;
	x = chassis_x(s);
	rut = s.ground.at(Ground::column_at(x) - 40)->top;
}

static void test_no_variation_is_the_ground_as_it_was() {
	// set not to vary, a soil is the same ground whatever its patch length and wherever it lies: the same
	// drive ends at the same place to the last bit (and the numbers every other test prints did not move
	// when patches were added: see the note in the report of that change)
	double plain_x, plain_rut, x, rut, plain_s = 0.0, patchy_s = 0.0;
	sand_drive(0.0, 50.0, 0, plain_x, plain_rut, &plain_s);
	sand_drive(0.0, 7.0, 987654321, x, rut);
	CHECK(x == plain_x && rut == plain_rut, "a soil that does not vary drove differently: %.12f vs %.12f", x, plain_x);
	// set to vary, the drive is another drive: the setting reaches the tyres
	double patchy_x, patchy_rut;
	sand_drive(0.3, 20.0, 31, patchy_x, patchy_rut, &patchy_s);
	CHECK(patchy_x != plain_x, "sand that varies 30%% drove exactly as sand that does not");
	// the same every time it is driven, and other country for another seed
	sand_drive(0.3, 20.0, 31, x, rut);
	CHECK(x == patchy_x && rut == patchy_rut, "the same patchy ground drove differently twice: %.12f vs %.12f", x, patchy_x);
	sand_drive(0.3, 20.0, 32, x, rut);
	CHECK(x != patchy_x, "another seed laid the same patches");
	NOTE("6 s over sand: %.2f m unvarying (%.0f ms to work out), %.2f m varying 30%% over 20 m (%.0f ms)", plain_x - 5.0, plain_s * 1000, patchy_x - 5.0, patchy_s * 1000);
}

// ---------------------------------------------------------------- driveline
static void test_converter_stall() {
	const RigSpec r = fixtures::buggy();
	Driveline d;
	d.set_spec(r.driveline);
	DriveControls c;
	c.throttle = 1.0;
	c.selector = Selector::Drive;
	std::vector<double> wheels(2, 0.0), torques;
	// hold the wheels still at full throttle: the engine settles at the converter's stall speed
	for (int k = 0; k < 480 * 4; k++) {
		d.step(c, wheels, kStep / kSubsteps, torques);
		d.output_speed = 0.0;
	}
	const double rpm = d.engine.speed * 60 / (2 * M_PI);
	NOTE("stall speed %.0f rpm, engine torque %.0f N m", rpm, d.engine.torque_out);
	CHECK(rpm > 1700 && rpm < 2400, "stall at %.0f rpm", rpm);
	// in neutral at idle the engine sits at its idle speed
	Driveline n;
	n.set_spec(r.driveline);
	DriveControls idle;
	for (int k = 0; k < 480 * 5; k++) n.step(idle, wheels, kStep / kSubsteps, torques);
	CHECK(std::fabs(n.engine.speed - r.driveline.engine.idle) < 4.0, "idle %.1f rad/s", n.engine.speed);
	CHECK(torques[0] == 0.0 || std::fabs(torques[0]) < 1.0, "torque in neutral %.2f", torques[0]);
}

static void test_ignition_off_and_on() {
	const RigSpec r = fixtures::buggy();
	Driveline d;
	d.set_spec(r.driveline);
	DriveControls c;   // neutral, foot off
	std::vector<double> wheels(2, 0.0), torques;
	c.ignition = false;
	double stopped_after = -1.0;
	for (int k = 0; k < 480 * 10; k++) {
		d.step(c, wheels, kStep / kSubsteps, torques);
		if (stopped_after < 0.0 && d.engine.speed == 0.0) stopped_after = k * kStep / kSubsteps;
	}
	NOTE("switched off at idle, the engine stops in %.2f s", stopped_after);
	CHECK(stopped_after > 0.2 && stopped_after < 3.0, "runs down in %.2f s", stopped_after);
	// a foot on the throttle does nothing with the ignition off
	c.throttle = 1.0;
	for (int k = 0; k < 480; k++) d.step(c, wheels, kStep / kSubsteps, torques);
	CHECK(d.engine.speed == 0.0, "turning at %.1f rad/s with the ignition off", d.engine.speed);
	// switched on, the starter turns it, it fires and settles at its idle
	c.throttle = 0.0;
	c.ignition = true;
	double fired_after = -1.0;
	for (int k = 0; k < 480 * 5; k++) {
		d.step(c, wheels, kStep / kSubsteps, torques);
		if (fired_after < 0.0 && d.engine.speed > 0.8 * r.driveline.engine.idle) fired_after = k * kStep / kSubsteps;
	}
	NOTE("switched on, it is running after %.2f s", fired_after);
	CHECK(fired_after > 0.3 && fired_after < 1.5, "starts in %.2f s", fired_after);
	CHECK(std::fabs(d.engine.speed - r.driveline.engine.idle) < 4.0, "idle after a start %.1f rad/s", d.engine.speed);
}

// ---------------------------------------------------------------- whole rig
static void make_world(Sim &s, uint8_t soil, double slope = 0.0, int lo = -8, int hi = 40) {
	s.ground.set_materials(fixtures::soils());
	fixtures::fill(s.ground, lo, hi, soil, slope);
}

static void test_rig_settles_and_carries_its_weight() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 4);
	const b2Vec2 v = b2Body_GetLinearVelocity(s.rig.chassis());
	const double weight = s.rig.mass() * 9.81;
	NOTE("at rest: y %.3f, pitch %.2f deg, tyre load %.0f N of %.0f N, shocks %.3f / %.3f m", chassis_y(s), chassis_angle(s) * 180 / M_PI, total_load(s), weight,
			s.rig.stations()[0].shock_length, s.rig.stations()[1].shock_length);
	CHECK(std::hypot(v.x, v.y) < 0.01, "still moving at %.4f m/s", std::hypot(v.x, v.y));
	CHECK(std::fabs(total_load(s) - weight) / weight < 0.01, "tyres carry %.0f N, rig weighs %.0f N", total_load(s), weight);
	CHECK(std::fabs(chassis_x(s) - 5.0) < 0.02, "crept to %.3f", chassis_x(s));
}

static void test_rig_holds_on_a_slope_with_the_handbrake() {
	Sim s;
	make_world(s, 0, std::tan(15.0 * M_PI / 180.0));
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.brake = 1.0;
	s.step_fixed(120 * 3);
	const double x0 = chassis_x(s);
	s.step_fixed(120 * 6);
	NOTE("on 15 deg with brakes: moved %.4f m in 6 s", chassis_x(s) - x0);
	CHECK(std::fabs(chassis_x(s) - x0) < 0.01, "slid %.4f m", chassis_x(s) - x0);
}

static void test_no_drive_no_motion() {
	Sim s;
	make_world(s, 2);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.drive.throttle = 1.0;
	s.rig.controls.drive.selector = Selector::Neutral;
	s.step_fixed(120 * 5);
	CHECK(std::fabs(chassis_x(s) - 5.0) < 0.05, "moved to %.3f in neutral", chassis_x(s));
	CHECK(s.rig.driveline.engine.speed > 500.0, "engine should be on its limiter, at %.0f rad/s", s.rig.driveline.engine.speed);
}

static void test_a_shaft_out_of_line_turns_nothing() {
	// the rear shaft out: in two wheel drive nothing drives; in four, the front axle alone pulls it away
	for (int four = 0; four < 2; four++) {
		Sim s;
		make_world(s, 2);
		s.place_rig(fixtures::buggy(), 5.0);
		s.rig.driveline.connect(0, false);
		s.rig.controls.drive.selector = Selector::First;
		s.rig.controls.drive.four_wheel_drive = four == 1;
		s.rig.controls.drive.throttle = 0.6;
		s.step_fixed(120 * 4);
		NOTE("rear shaft out, %s wheel drive: went %.2f m, rear torque %.0f N m, front %.0f N m", four ? "four" : "two", chassis_x(s) - 5.0, s.rig.stations()[0].drive_torque, s.rig.stations()[1].drive_torque);
		CHECK(s.rig.stations()[0].drive_torque == 0.0, "the rear wheels are still driven: %.0f N m", s.rig.stations()[0].drive_torque);
		if (four) CHECK(chassis_x(s) > 8.0, "the front axle alone moved it only %.2f m", chassis_x(s) - 5.0);
		else CHECK(std::fabs(chassis_x(s) - 5.0) < 0.05, "moved %.3f m with no shaft turning", chassis_x(s) - 5.0);
		s.rig.driveline.connect(0, true);
		s.rig.controls.drive.four_wheel_drive = false;
		s.step_fixed(120 * 3);
		CHECK(s.rig.forward_speed() > 1.0, "put back, the rear shaft does not drive: %.2f m/s", s.rig.forward_speed());
	}
}

static void test_climbs_30_degrees_of_rock() {
	Sim s;
	make_world(s, 0, std::tan(30.0 * M_PI / 180.0), -4, 20);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.drive.selector = Selector::First;
	s.rig.controls.drive.low_range = true;
	s.rig.controls.drive.four_wheel_drive = true;
	s.rig.controls.drive.throttle = 0.5;
	s.step_fixed(120 * 8);
	NOTE("30 deg rock, 4LO, half throttle: climbed %.1f m along, speed %.2f m/s", chassis_x(s) - 5.0, s.rig.forward_speed());
	CHECK(chassis_x(s) > 12.0, "only reached %.2f", chassis_x(s));
	// two wheel drive cannot: the front goes light and the rears spin or it stalls on grip
	Sim t;
	make_world(t, 0, std::tan(40.0 * M_PI / 180.0), -4, 20);
	t.place_rig(fixtures::buggy(), 5.0);
	t.rig.controls.drive.selector = Selector::First;
	t.rig.controls.drive.low_range = true;
	t.rig.controls.drive.throttle = 0.5;
	t.step_fixed(120 * 8);
	NOTE("40 deg rock: went to %.2f (rubber gives out at %.1f deg)", chassis_x(t), std::atan(0.85) * 180 / M_PI);
	CHECK(chassis_x(t) < 5.5, "climbed a slope steeper than its tyres can hold: %.2f", chassis_x(t));
}

static void test_flat_out_on_hardpack() {
	Sim s;
	make_world(s, 2, 0.0, -2, 200);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	double t60 = -1.0;
	int top_gear = 0;
	for (int k = 0; k < 120 * 25 && chassis_x(s) < 2400.0; k++) {
		s.step_fixed(1);
		top_gear = std::max(top_gear, s.rig.driveline.gear);
		if (t60 < 0 && s.rig.forward_speed() > 26.8) t60 = s.time();
	}
	NOTE("flat out: 0-97 km/h in %.1f s, %.0f km/h after %.0f s, top gear %d, engine %.0f rpm", t60, s.rig.forward_speed() * 3.6, s.time(), top_gear, s.rig.driveline.engine.speed * 9.549);
	CHECK(top_gear == 3, "never reached top gear (%d)", top_gear);
	CHECK(t60 > 3.0 && t60 < 9.0, "0-97 km/h took %.1f s", t60);
	CHECK(s.rig.forward_speed() > 30.0 && s.rig.forward_speed() < 62.0, "speed %.1f m/s", s.rig.forward_speed());
}

static void test_wheelspin_digs_in_sand() {
	// full throttle from rest in two wheel drive: the rear wheels dig holes
	Sim hard;
	make_world(hard, 1);
	hard.place_rig(fixtures::buggy(), 5.0);
	hard.step_fixed(120 * 2);
	hard.rig.controls.drive.selector = Selector::First;
	hard.rig.controls.drive.four_wheel_drive = false;
	hard.rig.controls.drive.throttle = 1.0;
	double thrown = 0.0;
	for (int k = 0; k < 120 * 4; k++) {
		hard.step_fixed(1);
		for (const Throw &t : hard.take_throws()) thrown += t.area;
	}
	const double dug = hard.rig.stations()[0].tyre.sinkage;
	NOTE("sand, 2WD flat out 4 s: went %.1f m, rear ruts %.0f mm, threw %.3f m2 of sand", chassis_x(hard) - 5.0, dug * 1000, thrown);
	CHECK(thrown > 0.02, "threw only %.4f m2", thrown);
	// a light foot in four wheel drive just drives away
	Sim soft;
	make_world(soft, 1);
	soft.place_rig(fixtures::buggy(), 5.0);
	soft.step_fixed(120 * 2);
	soft.rig.controls.drive.selector = Selector::Drive;
	soft.rig.controls.drive.throttle = 0.25;
	soft.step_fixed(120 * 6);
	NOTE("sand, 4WD quarter throttle 6 s: went %.1f m at %.1f m/s, ruts %.0f mm", chassis_x(soft) - 5.0, soft.rig.forward_speed(), soft.rig.stations()[1].tyre.sinkage * 1000);
	CHECK(chassis_x(soft) - 5.0 > 15.0, "only went %.2f m", chassis_x(soft) - 5.0);
}

static void test_a_track_in_fresh_snow_is_packed_smooth() {
	// a rig driven through fresh snow leaves a packed track, not packed and fresh snow column by column:
	// deep fresh snow, a thin cover of it on loam, and fresh snow on old packed snow
	const char *names[3] = { "deep fresh snow", "8 cm of fresh snow on loam", "15 cm of fresh snow on 20 cm of packed snow" };
	for (int kind = 0; kind < 3; kind++) {
		Sim s;
		std::vector<SoilMaterial> soils = snows();
		soils.push_back(fixtures::soils()[1]);
		s.ground.set_materials(soils);
		fixtures::fill(s.ground, -8, 40, 0);
		for (int c = -8; c <= 40; c++) {
			std::vector<Column> cols(kChunkColumns);
			for (Column &col : cols) {
				col.count = kind == 0 ? 1 : kind == 1 ? 2 : 3;
				col.layers[0] = { 0, kind == 1 ? 0.08f : 0.15f, 0.0f };
				col.layers[1] = { uint8_t(kind == 1 ? 3 : 1), 0.2f, 0.0f };
				col.layers[2] = { 3, 0.0f, 0.0f };
			}
			s.ground.set_chunk(c, cols);
		}
		s.place_rig(fixtures::buggy(), 5.0);
		s.step_fixed(120 * 2);
		s.rig.controls.drive.selector = Selector::Drive;
		s.rig.controls.drive.throttle = 0.3;
		s.step_fixed(120 * 6);
		const double went = chassis_x(s) - 5.0;
		const int64_t from = int64_t(7.0 / kColumnWidth), to = int64_t((chassis_x(s) - 2.5) / kColumnWidth);
		double zigzag = 0.0, deepest = 0.0;
		int changes = 0, fresh = 0;
		for (int64_t i = from; i < to; i++) {
			const Column *a = s.ground.at(i - 1), *b = s.ground.at(i), *c = s.ground.at(i + 1);
			zigzag = std::max(zigzag, std::fabs(b->top - 0.5 * (a->top + c->top)));
			deepest = std::max(deepest, -b->top);
			if (b->layers[0].material != c->layers[0].material) changes++;
			if (b->layers[0].material == 0) fresh++;
		}
		NOTE("%s, 4WD 30%% throttle 6 s: went %.1f m, track %.0f mm deep, %d of %d columns still fresh on top, %d changes of soil, zigzag %.1f mm",
				names[kind], went, deepest * 1000, fresh, int(to - from), changes, zigzag * 1000);
		CHECK(went > 5.0, "%s: went only %.2f m", names[kind], went);
		CHECK(changes <= 6, "%s: the track changes between packed and fresh snow %d times", names[kind], changes);
		CHECK(zigzag < 0.01, "%s: the track's floor zigzags %.1f mm from column to column", names[kind], zigzag * 1000);
	}
}

static void test_a_crawl_range_turns_the_wheels_slowly() {
	// the same rig flat out in sand, held in first, four wheel drive: in low range and in a 7.4 to 1 crawl range
	double spin[2] = { 0.0, 0.0 }, thrown[2] = { 0.0, 0.0 }, went[2] = { 0.0, 0.0 };
	for (int crawl = 0; crawl < 2; crawl++) {
		Sim s;
		make_world(s, 1);
		RigSpec rig = fixtures::buggy();
		rig.driveline.transfer.crawl = 7.4;
		s.place_rig(rig, 5.0);
		s.step_fixed(120 * 2);
		s.rig.controls.drive.selector = Selector::First;
		s.rig.controls.drive.low_range = true;
		s.rig.controls.drive.crawl_range = crawl == 1;
		s.step_fixed(120);  // the case changes range before the foot goes down
		s.rig.controls.drive.throttle = 1.0;
		for (int k = 0; k < 120 * 5; k++) {
			s.step_fixed(1);
			for (const Throw &t : s.take_throws()) thrown[crawl] += t.area;
			spin[crawl] = std::max(spin[crawl], std::fabs(s.rig.stations()[0].wheel_speed) * rig.stations[0].tyre.radius);
		}
		went[crawl] = chassis_x(s) - 5.0;
		const double ratio = s.rig.driveline.transfer_ratio;
		NOTE("sand, flat out in first, %s: tyres turned at up to %.1f m/s, went %.1f m, threw %.3f m2 of sand", crawl ? "crawl" : "low", spin[crawl], went[crawl], thrown[crawl]);
		CHECK(std::fabs(ratio - (crawl ? 7.4 : rig.driveline.transfer.low)) < 0.01, "transfer case at %.2f to 1", ratio);
	}
	CHECK(spin[1] < 0.5 * spin[0], "crawl turned the tyres at %.1f m/s, low at %.1f", spin[1], spin[0]);
	CHECK(thrown[1] < thrown[0], "crawl threw %.3f m2 of sand, low %.3f", thrown[1], thrown[0]);
	CHECK(went[1] > 2.0, "in crawl it went only %.2f m", went[1]);
	// a case with no crawl range stays in the range its lever is in
	Sim plain;
	make_world(plain, 2, 0.0, -2, 200);
	plain.place_rig(fixtures::buggy(), 5.0);
	plain.rig.controls.drive.crawl_range = true;
	plain.step_fixed(120);
	CHECK(std::fabs(plain.rig.driveline.transfer_ratio - plain.rig.driveline.spec().transfer.high) < 1e-9, "a case with no crawl range went to %.2f to 1", plain.rig.driveline.transfer_ratio);
}

// Firm clay with a pond of soft mud let into it: the mud starts at x = 20 m, deepens to 0.8 m over 6 m
// and stays that deep. Rock lies 1.2 m under the clay.
static void make_bog(Sim &s) {
	s.ground.set_materials(fixtures::soils());
	for (int c = -8; c <= 40; c++) {
		std::vector<Column> cols(kChunkColumns);
		for (int k = 0; k < kChunkColumns; k++) {
			const double x = (double(c) * kChunkColumns + k) * kColumnWidth;
			const double mud = x < 20.0 ? 0.0 : std::min(0.8, (x - 20.0) * 0.8 / 6.0);
			Column &col = cols[k];
			col.top = 0.0;
			if (mud > 0.0) col.layers[col.count++] = { 4, float(mud), 0.0f };
			col.layers[col.count++] = { 2, 1.2f, 0.0f };
			col.layers[col.count++] = { 0, 0.0f, 0.0f };
		}
		s.ground.set_chunk(c, cols);
	}
}

static void test_driving_into_a_bog() {
	// Flat out off firm clay into the mud. The mud gives way under the tyres; the clay under the mud does
	// not come up through it, nothing stands up as a wall, and the rig is slowed by the mud, not stopped dead.
	Sim s;
	make_bog(s);
	s.place_rig(fixtures::buggy(), 5.0);
	s.step_fixed(120);
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	const double weight = s.rig.mass() * 9.81;
	double peak_load = 0.0, speed_in = 0.0, hardest_stop = 0.0, before = 0.0;
	for (int k = 0; k < 120 * 6 && chassis_x(s) < 45.0; k++) {
		s.step_fixed(1);
		const double v = s.rig.forward_speed();
		if (chassis_x(s) < 18.0) speed_in = v;
		else hardest_stop = std::max(hardest_stop, (before - v) * 120.0);
		before = v;
		for (const auto &st : s.rig.stations()) peak_load = std::max(peak_load, st.tyre.load);
	}
	double clay_on_mud = 0.0, cut_into_clay = 0.0, tallest_step = 0.0;
	for (int64_t i = Ground::column_at(20.0); i <= Ground::column_at(50.0); i++) {
		const Column *c = s.ground.at(i);
		const double x = double(i) * kColumnWidth;
		double clay = 0.0, mud_seen = 0.0, bottom = c->top;
		for (int l = 0; l + 1 < c->count; l++) {
			bottom -= c->layers[l].thickness;
			if (c->layers[l].material == 2) clay += c->layers[l].thickness;
			if (c->layers[l].material == 4) mud_seen += c->layers[l].thickness;
			if (c->layers[l].material == 2 && l + 2 < c->count && mud_seen == 0.0 && c->layers[l + 1].material == 4) clay_on_mud = std::max(clay_on_mud, double(c->layers[l].thickness));
		}
		const double rock = -std::min(0.8, (x - 20.0) * 0.8 / 6.0) - 1.2;
		cut_into_clay = std::max(cut_into_clay, std::fabs(bottom - rock) + std::fabs(clay - 1.2));
		tallest_step = std::max(tallest_step, std::fabs(c->top - s.ground.at(i + 1)->top));
	}
	NOTE("into the bog at %.0f km/h: reached %.1f m, hardest stop %.1f g, peak wheel load %.1f x the rig's weight", speed_in * 3.6, chassis_x(s), hardest_stop / 9.81, peak_load / weight);
	NOTE("clay lying on mud %.3f m, clay under the mud changed by %.3f m, tallest step between columns %.3f m", clay_on_mud, cut_into_clay, tallest_step);
	CHECK(speed_in > 8.0, "only doing %.1f m/s at the mud", speed_in);
	CHECK(cut_into_clay < 0.01, "the clay under the mud moved by %.3f m", cut_into_clay);
	CHECK(clay_on_mud < 0.01, "%.3f m of clay lies on top of the mud", clay_on_mud);
	CHECK(peak_load < 6.0 * weight, "a wheel took %.1f times the rig's weight", peak_load / weight);
	CHECK(hardest_stop < 4.0 * 9.81, "stopped at %.1f g", hardest_stop / 9.81);
}

// A bare frame (no wheels to take the blow) dropped flat onto rock: the ground's blows are reported, and
// the work they took out of it is the energy it fell with.
static void test_a_dropped_frame_reports_the_blow() {
	Sim s;
	make_world(s, 0);
	RigSpec frame = fixtures::buggy();
	frame.stations.clear();
	frame.driveline.axles.clear();
	s.place_rig(frame, 5.0);
	s.step_fixed(120 * 2);
	s.take_hits();
	const double rest_y = chassis_y(s), drop = 1.0;
	b2Pos up = b2Body_GetPosition(s.rig.chassis());
	up.y += drop;
	b2Body_SetTransform(s.rig.chassis(), up, b2Body_GetRotation(s.rig.chassis()));
	b2Body_SetLinearVelocity(s.rig.chassis(), { 0.0f, 0.0f });
	double work = 0.0, hardest = 0.0;
	int blows = 0;
	bool all_up = true, all_on_the_bottom_rail = true;
	for (int k = 0; k < 120 * 2; k++) {
		s.step_fixed(1);
		for (const Hit &h : s.take_hits()) {
			work += h.work;
			hardest = std::max(hardest, h.force);
			blows++;
			all_up = all_up && h.push.y > 0.9;
			all_on_the_bottom_rail = all_on_the_bottom_rail && h.tube != 1 && h.at.y < 0.05;
		}
	}
	const double energy = s.rig.mass() * 9.81 * drop, weight = s.rig.mass() * 9.81;
	NOTE("dropped %.1f m: %d blows, %.0f J of work for %.0f J of fall, hardest %.0f kN (it weighs %.1f kN), came to rest %.3f m from where it lay",
			drop, blows, work, energy, hardest / 1000.0, weight / 1000.0, chassis_y(s) - rest_y);
	CHECK(blows > 0 && all_up && all_on_the_bottom_rail, "the blows should come up through the bottom rail (%d blows)", blows);
	CHECK(work > 0.6 * energy && work < 1.3 * energy, "the blows took %.0f J out of a fall of %.0f J", work, energy);
	CHECK(hardest > 5.0 * weight, "a metre's fall onto rock is far harder than its weight: %.0f N", hardest);
	s.hit_floor = 1e9;
	s.step_fixed(60);
	CHECK(s.take_hits().empty(), "lying still it is under the floor and reports nothing");
}

// The frame is bent while the rig stands: the tubes meet the ground in their new places, and an arm
// follows its pivot to where the bend took it.
static void test_a_bent_frame_keeps_its_wheels_and_meets_the_ground() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 3);
	const double y0 = chassis_y(s), front0 = s.rig.stations()[1].shock_length;
	RigSpec bent = s.rig.spec();
	bent.tubes.push_back({ { 0.0, 0.0 }, { 0.0, -1.1 }, 0.022, 6.0 }); // a leg hanging under the middle, longer than the wheels reach
	std::vector<Vec2> pivots, tops;
	for (const StationSpec &st : bent.stations) {
		pivots.push_back(st.arm_pivot);
		tops.push_back(st.shock_top);
	}
	pivots[1].y -= 0.06; // the front arm's pivot is knocked down
	s.rig.reshape(bent.tubes, pivots, tops);
	s.step_fixed(120 * 4);
	const b2Pos arm = b2Body_GetPosition(s.rig.stations()[1].arm);
	const b2Pos pivot = b2Body_GetWorldPoint(s.rig.chassis(), { float(pivots[1].x), float(pivots[1].y) });
	const b2Vec2 v = b2Body_GetLinearVelocity(s.rig.chassis());
	NOTE("with a leg under it the frame stands %.3f m higher; the front arm is %.4f m from its new pivot; front coilover %.3f -> %.3f m",
			chassis_y(s) - y0, std::hypot(arm.x - pivot.x, arm.y - pivot.y), front0, s.rig.stations()[1].shock_length);
	CHECK(chassis_y(s) - y0 > 0.1, "the new tube should hold the frame up: it rose %.3f m", chassis_y(s) - y0);
	CHECK(std::hypot(arm.x - pivot.x, arm.y - pivot.y) < 0.002, "the arm is %.4f m off its pivot", std::hypot(arm.x - pivot.x, arm.y - pivot.y));
	CHECK(std::hypot(v.x, v.y) < 0.02, "still moving at %.3f m/s", std::hypot(v.x, v.y));
	CHECK(s.rig.tube_of(s.rig.bars()[4].shape) == 4 && s.rig.bars().size() == 7, "five tubes and two arms, tubes first");
}

// Lift a standing rig and let it fall: what the hardest moment asked of its tyres, coilovers and shafts.
static void drop_rig(Sim &s, double height) {
	b2Pos up = b2Body_GetPosition(s.rig.chassis());
	const b2Rot q = b2Body_GetRotation(s.rig.chassis());
	const double dy = height;
	up.y += dy;
	b2Body_SetTransform(s.rig.chassis(), up, q);
	for (const auto &st : s.rig.stations()) {
		for (b2BodyId body : { st.arm, st.wheel }) {
			b2Pos p = b2Body_GetPosition(body);
			p.y += dy;
			b2Body_SetTransform(body, p, b2Body_GetRotation(body));
		}
	}
}

// Rock with a square ledge across the way, `high` metres up, from x = 30 m on.
static void make_ledge(Sim &s, double high) {
	s.ground.set_materials(fixtures::soils());
	for (int c = -4; c <= 12; c++) {
		std::vector<Column> cols(kChunkColumns);
		for (int k = 0; k < kChunkColumns; k++) {
			const double x = (double(c) * kChunkColumns + k) * kColumnWidth;
			cols[k].top = x >= 30.0 ? high : 0.0;
			cols[k].count = 1;
			cols[k].layers[0] = { 0, 0.0f, 0.0f };
		}
		s.ground.set_chunk(c, cols);
	}
}

// A tyre crushed between its rim and a rock's edge harder than it can bear is cut. Flat out into a ledge
// does it, at a crawl the same ledge does not; one of a pair goes at a time; the rig sags on a flat and
// still carries its weight, and stands as it did once the wheel is changed.
static void test_a_tyre_crushed_on_its_rim_goes_flat() {
	RigSpec spec = fixtures::buggy();
	for (StationSpec &st : spec.stations) st.tyre.pinch_load = 5e3;
	for (int fast = 0; fast < 2; fast++) {
		Sim s;
		make_ledge(s, 0.3);
		s.place_rig(spec, fast ? 14.0 : 26.0);
		s.rig.controls.drive.selector = fast ? Selector::Drive : Selector::First;
		s.rig.controls.drive.low_range = !fast;
		s.rig.controls.drive.four_wheel_drive = true;
		s.rig.controls.drive.throttle = fast ? 1.0 : 0.25;
		double worst_rim = 0.0, speed_at_ledge = 0.0;
		int flats = 0;
		for (int k = 0; k < 120 * 12 && chassis_x(s) < 36.0; k++) {
			s.step_fixed(1);
			if (chassis_x(s) < 28.4) speed_at_ledge = s.rig.forward_speed();
			for (const auto &st : s.rig.stations()) worst_rim = std::max(worst_rim, st.tyre.rim_load);
			for (const Break &b : s.rig.take_breaks()) {
				CHECK(b.kind == BreakKind::Tyre && b.load > 5e3, "what broke: kind %d under %.0f N", int(b.kind), b.load);
				flats++;
			}
		}
		NOTE("%s into a 30 cm ledge of rock at %.1f km/h: hardest rim load %.1f kN, tyres cut %d (rear %d, front %d), reached %.1f m", fast ? "flat out" : "at a crawl",
				speed_at_ledge * 3.6, worst_rim / 1000.0, flats, s.rig.stations()[0].flats, s.rig.stations()[1].flats, chassis_x(s));
		if (fast) CHECK(flats > 0 && s.rig.stations()[0].flats + s.rig.stations()[1].flats == flats, "flat out into the ledge cut %d tyres (hardest rim load %.0f N)", flats, worst_rim);
		else CHECK(flats == 0 && chassis_x(s) > 30.5, "at a crawl it cut %d tyres and reached %.1f m", flats, chassis_x(s));
		CHECK(s.rig.stations()[0].flats < 2 || s.rig.stations()[1].flats < 2, "every tyre went at once");
	}
	Sim s;
	make_world(s, 0);
	s.place_rig(spec, 5.0);
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 3);
	CHECK(s.rig.take_breaks().empty(), "standing still broke something");
	const double weight = s.rig.mass() * 9.81;
	double hub[4];
	for (int flat = 0; flat < 4; flat++) { // none, one, both, mended
		s.rig.set_fault(0, BreakKind::Tyre, flat == 3 ? 0 : flat);
		s.step_fixed(120 * 3);
		hub[flat] = double(b2Body_GetPosition(s.rig.stations()[0].wheel).y);
		CHECK(std::fabs(total_load(s) - weight) / weight < 0.01, "with %d flat it carries %.0f N of %.0f N", flat, total_load(s), weight);
	}
	NOTE("rear hub height: aired %.4f m, one flat %.4f, both flat %.4f, mended %.4f", hub[0], hub[1], hub[2], hub[3]);
	CHECK(hub[0] - hub[1] > 0.004 && hub[1] - hub[2] > 0.02, "a flat should sag: aired %.4f, one flat %.4f, both %.4f", hub[0], hub[1], hub[2]);
	CHECK(std::fabs(hub[3] - hub[0]) < 0.002, "mended, it stands %.4f m from where it stood", hub[3] - hub[0]);
}

// A coilover driven metal to metal harder than it can bear loses its oil: the spring still holds the rig
// up, but nothing stills it, so after the same bump it is still bouncing when a sound rig has settled.
static void test_a_coilover_driven_onto_its_stop_blows() {
	RigSpec spec = fixtures::buggy();
	for (StationSpec &st : spec.stations) {
		st.coilover.blow_force = 40e3;
		st.coilover.min_length = 0.9; // little travel
	}
	Sim s;
	make_world(s, 0);
	s.place_rig(spec, 5.0);
	s.rig.controls.handbrake = true;
	s.rig.controls.drive.four_wheel_drive = false; // or the two axles, locked together, hold the wheelbase squeezed after a landing and the rig stands jacked up on it
	s.step_fixed(120 * 3);
	const double rest = chassis_y(s);
	double hardest = 0.0, shortest = 10.0;
	int blown = 0;
	for (double height = 0.25; height <= 4.0 && blown == 0; height += 0.25) {
		drop_rig(s, height);
		for (int k = 0; k < 120 * 3; k++) {
			s.step_fixed(1);
			for (const auto &st : s.rig.stations()) {
				hardest = std::max(hardest, st.shock_force / 2.0);
				shortest = std::min(shortest, st.shock_length);
			}
			for (const Break &b : s.rig.take_breaks()) {
				CHECK(b.kind == BreakKind::Coilover && b.load > 40e3, "what broke: kind %d under %.0f N", int(b.kind), b.load);
				blown++;
			}
		}
		NOTE("dropped %.2f m: hardest coilover force so far %.1f kN each, shortest %.3f m (metal to metal at %.3f), blown %d", height, hardest / 1000.0, shortest, spec.stations[0].coilover.min_length, blown);
	}
	CHECK(blown > 0, "no drop up to 4 m blew a coilover (hardest %.0f N each)", hardest);
	s.step_fixed(120 * 4);
	NOTE("after: y %.4f (was %.4f), pitch %.2f deg, shocks %.3f / %.3f, speed %.3f", chassis_y(s), rest, chassis_angle(s) * 180 / M_PI, s.rig.stations()[0].shock_length, s.rig.stations()[1].shock_length, s.rig.forward_speed());
	CHECK(std::fabs(chassis_y(s) - rest) < 0.005, "with a blown coilover it stands %.4f m from where it stood: the springs still hold it", chassis_y(s) - rest);
	// the same small drop, sound and with every coilover blown: how much it is still moving a second and a half later
	double swing[2];
	for (int run = 0; run < 2; run++) {
		Sim t;
		make_world(t, 0);
		t.place_rig(fixtures::buggy(), 5.0);
		t.rig.controls.handbrake = true;
		t.rig.controls.drive.four_wheel_drive = false;
		for (size_t k = 0; k < 2; k++) t.rig.set_fault(k, BreakKind::Coilover, run == 0 ? 0 : 2);
		t.step_fixed(120 * 3);
		drop_rig(t, 0.15);
		t.step_fixed(120);
		double lo = 1e9, hi = -1e9;
		for (int k = 0; k < 120; k++) {
			t.step_fixed(1);
			lo = std::min(lo, chassis_y(t));
			hi = std::max(hi, chassis_y(t));
		}
		swing[run] = hi - lo;
	}
	NOTE("a second after a 15 cm drop the frame still swings %.1f mm sound, %.1f mm with its coilovers blown", swing[0] * 1000.0, swing[1] * 1000.0);
	CHECK(swing[1] > 3.0 * swing[0] && swing[1] > 0.01, "blown coilovers should leave it bouncing: %.4f m against %.4f m", swing[1], swing[0]);
}

// A shaft twisted past its strength snaps: its axle is driven no more, the other still pulls.
static void test_a_shaft_twisted_too_hard_snaps() {
	for (int weak = 0; weak < 4; weak++) { // 0: strong; 1: weak; 2: weak, set never to break; 3: strong, set to a hundred-thousandth
		RigSpec spec = fixtures::buggy();
		spec.driveline.axles[0].shaft_strength = weak == 1 || weak == 2 ? 2500.0 : 1e9;
		Sim s;
		make_world(s, 0);
		s.place_rig(spec, 5.0);
		if (weak == 2) s.rig.set_break_strength(1.0, 1.0, 0.0);
		if (weak == 3) s.rig.set_break_strength(1.0, 1.0, 2500.0 / 1e9);
		s.rig.controls.drive.selector = Selector::First;
		s.rig.controls.drive.low_range = true;
		s.rig.controls.drive.throttle = 1.0;
		double hardest = 0.0;
		int snapped = 0;
		for (int k = 0; k < 120 * 4; k++) {
			s.step_fixed(1);
			hardest = std::max(hardest, std::fabs(s.rig.stations()[0].drive_torque));
			for (const Break &b : s.rig.take_breaks()) {
				CHECK(b.kind == BreakKind::Shaft && b.station == 0 && b.load > 2500.0, "what broke: kind %d at %d under %.0f", int(b.kind), b.station, b.load);
				snapped++;
			}
		}
		NOTE("flat out in low first on rock, rear shaft good for %s: hardest twist %.0f N m, snapped %d, went %.1f m", weak ? "2500 N m" : "anything", hardest, snapped, chassis_x(s) - 5.0);
		if (weak == 0 || weak == 2) {
			CHECK(snapped == 0 && hardest > 2500.0, "a shaft that should hold snapped, or was never twisted (%.0f N m)", hardest);
			continue;
		}
		CHECK(snapped == 1, "the weak shaft snapped %d times", snapped);
		CHECK(s.rig.stations()[0].drive_torque == 0.0, "snapped, it still turns its axle with %.0f N m", s.rig.stations()[0].drive_torque);
		const double x = chassis_x(s);
		s.rig.controls.drive.four_wheel_drive = true;
		s.step_fixed(120 * 3);
		CHECK(chassis_x(s) - x > 2.0 && s.rig.stations()[1].drive_torque != 0.0, "the front axle alone moved it %.2f m", chassis_x(s) - x);
	}
}

// A winch pulls a rig up rock too steep for its tyres, slower the harder the rope pulls back; braked, it
// holds; paying out, it lets the rig down. An anchor that cannot bear the pull lets go, and a rope jerked
// tight by a rig driving off parts.
static void test_a_winch_pulls_a_rig_up_what_it_cannot_climb() {
	RigSpec spec = fixtures::buggy();
	spec.has_winch = true;
	spec.winch.at = { 1.95, 0.3 };
	const double slope = 40.0 * M_PI / 180.0;
	Sim s;
	make_world(s, 0, std::tan(slope), -4, 20);
	s.place_rig(spec, 5.0);
	s.rig.controls.brake = 1.0;
	s.step_fixed(120 * 2);
	const double pull_needed = s.rig.mass() * 9.81 * std::sin(slope);
	CHECK(!s.rig.hook(60.0, 60.0 * std::tan(slope) + 0.3, 0.0), "hooked to a place further off than there is rope");
	const double ax = 5.0 + 1.95 + 14.0 * std::cos(slope), ay = ax * std::tan(slope) + 0.3;
	CHECK(s.rig.hook(ax, ay, 0.0), "the rope would not reach 14 m up the slope");
	const double out0 = s.rig.line().out;
	s.rig.controls.brake = 0.0;
	s.rig.run_winch(1);
	const double x0 = chassis_x(s);
	s.step_fixed(120 * 30);
	const double climbed = (chassis_x(s) - x0) / std::cos(slope), tension = s.rig.line().tension;
	const double expected = spec.winch.speed * (1.0 - pull_needed / spec.winch.pull) * 30.0;
	NOTE("on 40 degrees of rock, out of gear: the rope pulls %.1f kN (its weight down the slope is %.1f kN), %.2f m up in 30 s (%.2f m of rope in; the motor at that load gives %.2f m)",
			tension / 1000.0, pull_needed / 1000.0, climbed, out0 - s.rig.line().out, expected);
	CHECK(std::fabs(tension - pull_needed) < 0.2 * pull_needed, "the rope pulls %.0f N; holding the rig on the slope takes %.0f N", tension, pull_needed);
	CHECK(climbed > 0.8 * expected && climbed < 1.1 * expected, "it came up %.2f m; the motor at that load gives %.2f m", climbed, expected);
	s.rig.run_winch(0);
	s.step_fixed(120);
	const double held_at = chassis_x(s);
	s.step_fixed(120 * 4);
	CHECK(std::fabs(chassis_x(s) - held_at) < 0.02, "with the drum braked it moved %.3f m", chassis_x(s) - held_at);
	s.rig.run_winch(-1);
	s.step_fixed(120 * 10);
	const double let_down = (held_at - chassis_x(s)) / std::cos(slope);
	NOTE("paying out for 10 s lets it %.2f m back down", let_down);
	CHECK(let_down > 0.8 * spec.winch.speed * 10.0 && let_down < 1.1 * spec.winch.speed * 10.0, "paying out for 10 s let it down %.2f m", let_down);
	CHECK(s.rig.take_breaks().empty(), "something broke in plain winching");
	// an anchor good for less than the pull lets go, and the rig rolls away
	s.rig.run_winch(0);
	s.rig.unhook();
	s.rig.controls.brake = 1.0;
	s.step_fixed(120);
	const Vec2 from = s.rig.fairlead();
	CHECK(s.rig.hook(from.x + 8.0 * std::cos(slope), from.y + 8.0 * std::sin(slope), 0.5 * pull_needed), "the rope would not reach 8 m up the slope");
	s.rig.controls.brake = 0.0;
	s.step_fixed(120 * 2);
	const std::vector<Break> gone = s.rig.take_breaks();
	CHECK(gone.size() == 1 && gone[0].kind == BreakKind::Anchor && !s.rig.line().hooked, "an anchor good for half the pull should let go (%zu things broke)", gone.size());
	// on the flat: hooked behind with a few metres of slack, then driven off flat out
	Sim t;
	make_world(t, 2);
	t.place_rig(spec, 5.0);
	t.step_fixed(120);
	const Vec2 lead = t.rig.fairlead();
	CHECK(t.rig.hook(lead.x - 6.0, lead.y, 0.0), "the rope would not reach 6 m behind");
	t.rig.run_winch(-1);
	t.step_fixed(120 * 60);
	t.rig.run_winch(0);
	const double slack = t.rig.line().out - 6.0;
	t.rig.controls.drive.selector = Selector::Drive;
	t.rig.controls.drive.four_wheel_drive = true;
	t.rig.controls.drive.throttle = 1.0;
	double hardest = 0.0, fastest = 0.0;
	bool parted = false;
	for (int k = 0; k < 120 * 8 && !parted; k++) {
		t.step_fixed(1);
		hardest = std::max(hardest, t.rig.line().tension);
		fastest = std::max(fastest, t.rig.forward_speed());
		for (const Break &b : t.rig.take_breaks()) parted = parted || b.kind == BreakKind::Rope;
	}
	NOTE("driven off flat out with %.1f m of slack: %.0f km/h when the rope came tight, and it %s (%.0f kN; it is good for %.0f kN)", slack, fastest * 3.6, parted ? "parted" : "held", hardest / 1000.0, spec.winch.strength / 1000.0);
	CHECK(parted && !t.rig.line().hooked, "a rope jerked tight at %.0f km/h held (%.0f N)", fastest * 3.6, hardest);
}

static void test_a_carried_rig_stands_as_it_stood() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 4);
	const double y0 = chassis_y(s), pitch0 = chassis_angle(s), shock0 = s.rig.stations()[0].shock_length;
	// a barge's ride: carried a little at a time with the clock stopped, then let stand
	for (int k = 0; k < 1000; k++) s.carry_rig(0.1, 0.0, false);
	s.step_fixed(1);
	const double weight = s.rig.mass() * 9.81;
	NOTE("carried 100 m: y moved %.4f m, pitch %.4f deg, shock %.4f m, tyre load %.0f N of %.0f N the step after", chassis_y(s) - y0, (chassis_angle(s) - pitch0) * 180 / M_PI,
			s.rig.stations()[0].shock_length - shock0, total_load(s), weight);
	CHECK(std::fabs(total_load(s) - weight) / weight < 0.01, "the step after it was set down its tyres carried %.0f N of %.0f N", total_load(s), weight);
	s.step_fixed(120 * 2);
	const b2Vec2 v = b2Body_GetLinearVelocity(s.rig.chassis());
	CHECK(std::fabs(chassis_x(s) - 105.0) < 0.02, "it stands at %.3f, not 105", chassis_x(s));
	CHECK(std::fabs(chassis_y(s) - y0) < 0.002 && std::fabs(chassis_angle(s) - pitch0) < 0.001, "it stands %.4f m higher and %.4f rad more nose-up than it stood", chassis_y(s) - y0, chassis_angle(s) - pitch0);
	CHECK(std::hypot(v.x, v.y) < 0.01, "still moving at %.4f m/s", std::hypot(v.x, v.y));
	// lifted out and set down with `stop`: nothing of it is left moving
	s.rig.controls.handbrake = false;
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	s.step_fixed(120 * 2);
	s.carry_rig(-50.0, 0.5, true);
	const b2Vec2 after = b2Body_GetLinearVelocity(s.rig.chassis());
	CHECK(std::hypot(after.x, after.y) == 0.0 && std::fabs(s.rig.forward_speed()) == 0.0, "set down still moving at %.3f m/s", std::hypot(after.x, after.y));
}


static double trailer_x(const Sim &s) { return double(b2Body_GetPosition(s.trailer().chassis()).x); }
static double trailer_load(const Sim &s) {
	double n = 0.0;
	for (const Rig::Station &st : s.trailer().stations()) n += st.tyre.load;
	return n;
}

// Set behind the rig on its hitch, a trailer stands on its own wheels with some of its weight on the ball; the
// rig's tyres carry that much more, the trailer's that much less.
static void test_a_trailer_stands_on_its_hitch() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	s.set_trailer(fixtures::box_trailer(), fixtures::ball_hitch());
	CHECK(s.has_trailer() && s.hitched(), "no trailer on the hitch");
	CHECK(s.coupling_gap() < 0.01, "set down %.3f m off the ball", s.coupling_gap());
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 4);
	const double rig_w = s.rig.mass() * 9.81, trailer_w = s.trailer().mass() * 9.81;
	const double down = -s.hitch_force().y;
	NOTE("rig tyres %.0f N (weighs %.0f), trailer tyres %.0f N (weighs %.0f), ball takes %.0f N down, %.0f N along; swing %.2f deg, gap %.4f m",
			total_load(s), rig_w, trailer_load(s), trailer_w, down, s.hitch_force().x, s.hitch_swing() * 180 / M_PI, s.coupling_gap());
	CHECK(down > 0.03 * trailer_w && down < 0.3 * trailer_w, "the ball takes %.0f N of a %.0f N trailer", down, trailer_w);
	CHECK(std::fabs(total_load(s) + trailer_load(s) - rig_w - trailer_w) / (rig_w + trailer_w) < 0.01, "tyres carry %.0f N of %.0f N", total_load(s) + trailer_load(s), rig_w + trailer_w);
	CHECK(std::fabs(total_load(s) - rig_w - down) / rig_w < 0.02, "the rig's tyres carry %.0f N, not its own %.0f N and the ball's %.0f N", total_load(s), rig_w, down);
	CHECK(s.coupling_gap() < 0.01, "the coupling has come %.3f m off the ball", s.coupling_gap());
	const b2Vec2 v = b2Body_GetLinearVelocity(s.trailer().chassis());
	CHECK(std::hypot(v.x, v.y) < 0.01, "the trailer is still moving at %.3f m/s", std::hypot(v.x, v.y));
}

// Towed away, the hitch pulls the trailer along; braking, a trailer with brakes helps stop the pair, and one
// without pushes the rig on and it stops longer.
static double stop_from_speed(bool trailer_brakes, double *pushed) {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	rr::HitchSpec h = fixtures::ball_hitch();
	h.brakes = trailer_brakes;
	s.set_trailer(fixtures::box_trailer(), h);
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	double pulled = 0.0;
	while (s.rig.forward_speed() < 14.0 && s.time() < 30.0) {
		s.step_fixed(12);
		pulled = std::min(pulled, s.hitch_force().x);
	}
	CHECK(pulled < -500.0, "the hitch pulled at most %.0f N getting going", -pulled);
	CHECK(std::fabs(chassis_x(s) - trailer_x(s) - 3.45) < 0.1, "the trailer is %.2f m behind the rig", chassis_x(s) - trailer_x(s));
	s.rig.controls.drive.throttle = 0.0;
	s.rig.controls.brake = 1.0;
	const double x0 = chassis_x(s);
	double push = 0.0;
	int steps = 0;
	for (; steps < 120 * 20 && std::fabs(s.rig.forward_speed()) > 0.05; steps++) {
		s.step_fixed(1);
		push += s.hitch_force().x;
	}
	*pushed = push / std::max(1, steps);
	return chassis_x(s) - x0;
}

// Two trailers in a chain, the second on a ball at the back of the first: it stands behind the first, is pulled
// along with it, and stops with the rig. Let the first off its hitch and the second stays on the first, parked
// with it; the rig drives off alone, and backs up to hitch the pair again.
static void test_a_chain_of_trailers() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	s.set_trailer(fixtures::box_trailer(), fixtures::ball_hitch());
	rr::HitchSpec second = fixtures::ball_hitch();
	second.at = { -2.45, 0.25 }; // a ball at the back of the first trailer
	s.add_trailer(fixtures::box_trailer(), second);
	CHECK(s.trailers() == 2 && s.hitched(0) && s.hitched(1) && s.towing(1), "two trailers on their hitches");
	CHECK(s.coupling_gap(1) < 0.01, "the second set down %.3f m off the first's ball", s.coupling_gap(1));
	const auto x_of = [&](int i) { return double(b2Body_GetPosition(s.trailer(i).chassis()).x); };
	CHECK(x_of(1) < x_of(0) - 3.0, "the second stands behind the first (%.2f, %.2f)", x_of(1), x_of(0));
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	while (s.rig.forward_speed() < 8.0 && s.time() < 30.0) s.step_fixed(12);
	CHECK(s.towing(1) && std::fabs(s.trailer(1).forward_speed() - s.rig.forward_speed()) < 1.0, "both pulled along at %.1f and %.1f m/s", s.trailer(1).forward_speed(), s.rig.forward_speed());
	CHECK(s.hitch_force(1).x < -100.0 && s.hitch_force(0).x < s.hitch_force(1).x, "the first hitch pulls both (%.0f N), the second one (%.0f N)", -s.hitch_force(0).x, -s.hitch_force(1).x);
	s.rig.controls.drive.throttle = 0.0;
	s.rig.controls.brake = 1.0;
	for (int k = 0; k < 120 * 8 && std::fabs(s.rig.forward_speed()) > 0.02; k++) s.step_fixed(1);
	s.step_fixed(120);
	s.unhitch(0);
	CHECK(!s.hitched(0) && s.hitched(1) && !s.towing(1), "the first let off; the second still on it, but not towed");
	const double left = x_of(1);
	s.rig.controls.brake = 0.0;
	s.rig.controls.drive.throttle = 0.5;
	s.step_fixed(120 * 3);
	CHECK(chassis_x(s) > x_of(0) + 5.0 && std::fabs(x_of(1) - left) < 0.05, "the rig drove off alone (%.1f m ahead), the pair stayed (%.3f m)", chassis_x(s) - x_of(0), x_of(1) - left);
	const rr::HitchSpec first = fixtures::ball_hitch();
	const b2Pos ball = b2Body_GetWorldPoint(s.rig.chassis(), { float(first.at.x), float(first.at.y) });
	const b2Pos coupling = b2Body_GetWorldPoint(s.trailer(0).chassis(), { float(first.coupling.x), float(first.coupling.y) });
	s.carry_rig(double(coupling.x) - double(ball.x), 0.0, true); // backed up to where it let them off
	s.rig.controls.drive.throttle = 0.0;
	s.rig.controls.brake = 1.0;
	NOTE("carried back: %.2f m off", s.coupling_gap(0));
	s.step_fixed(30);
	const bool on = s.rehitch(0.3, 0);
	CHECK(on && s.towing(1), "hitched the pair again (%.2f m off)", s.coupling_gap(0));
}

// A vehicle towed on its own wheels on a towbar pinned at both ends: its weight stays on its own wheels (the
// ball bears next to nothing up or down), and it is pulled along the bar's length behind.
static void test_a_vehicle_on_a_towbar() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 8.0);
	rr::HitchSpec bar = fixtures::ball_hitch();
	bar.coupling = { 1.9, 0.25 }; // on the towed buggy's nose, level with the ball
	bar.bar = 1.2;
	bar.jockey = false;
	rr::RigSpec towed = fixtures::buggy(); // in neutral with its drives let off, as the game tows one
	towed.driveline.has_engine = false;
	for (auto &axle : towed.driveline.axles) axle.connected = false;
	s.set_trailer(towed, bar);
	CHECK(s.hitched(0) && s.coupling_gap(0) < 0.01, "set down on its towbar (%.3f m off the bar's length)", s.coupling_gap(0));
	s.rig.controls.brake = 1.0;
	s.step_fixed(120 * 3);
	const double weight = 9.81 * s.trailer(0).mass();
	const double down = std::fabs(s.hitch_force(0).y);
	CHECK(down < 0.03 * weight, "standing, the ball bears %.0f N up or down of the towed vehicle's %.0f N", down, weight);
	const auto x_of = [&]() { return double(b2Body_GetPosition(s.trailer(0).chassis()).x); };
	const double behind = chassis_x(s) - x_of();
	NOTE("rig at %.2f, towed at %.2f, %.2f behind; rig speed %.2f", chassis_x(s), x_of(), behind, s.rig.forward_speed());
	s.rig.controls.brake = 0.0;
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	while (s.rig.forward_speed() < 8.0 && s.time() < 30.0) {
		s.step_fixed(12);
		if (g_verbose && int(s.time() * 10) % 5 == 0) NOTE("t %.1f rig %.2f (%.2f m/s, angle %.2f) towed %.2f gap %.3f hitched %d", s.time(), chassis_x(s), s.rig.forward_speed(), b2Rot_GetAngle(b2Body_GetRotation(s.rig.chassis())), x_of(), s.coupling_gap(0), int(s.hitched(0)));
	}
	CHECK(s.hitched(0) && std::fabs(s.trailer(0).forward_speed() - s.rig.forward_speed()) < 1.0 && std::fabs(chassis_x(s) - x_of() - behind) < 0.1,
			"pulled along at %.1f m/s, still %.2f m behind", s.trailer(0).forward_speed(), chassis_x(s) - x_of());
}

static void test_towing_and_trailer_brakes() {
	double pushed_braked = 0.0, pushed_unbraked = 0.0;
	const double braked = stop_from_speed(true, &pushed_braked);
	const double unbraked = stop_from_speed(false, &pushed_unbraked);
	NOTE("from 50 km/h: stops in %.1f m with trailer brakes (pushed %.0f N on the mean), %.1f m without (pushed %.0f N)", braked, pushed_braked, unbraked, pushed_unbraked);
	CHECK(unbraked > braked + 1.0, "an unbraked trailer stops in %.1f m, a braked one %.1f m", unbraked, braked);
	CHECK(pushed_unbraked > 2000.0 && pushed_unbraked > pushed_braked + 2000.0, "an unbraked trailer pushes with %.0f N, a braked one %.0f N", pushed_unbraked, pushed_braked);
}

// Pulled harder than the hitch is made for, it tears off; a trailer with brakes is stopped by its breakaway
// brake, one without rolls on.
static void test_a_hitch_tears_off() {
	for (int braked = 0; braked < 2; braked++) {
		Sim s;
		make_world(s, 0);
		s.place_rig(fixtures::buggy(), 5.0);
		rr::HitchSpec h = fixtures::ball_hitch();
		h.strength = 2500.0;
		h.brakes = braked == 1;
		s.set_trailer(fixtures::box_trailer(), h);
		s.rig.controls.drive.selector = Selector::Drive;
		s.rig.controls.drive.throttle = 1.0;
		s.step_fixed(120 * 3);
		const std::vector<rr::Break> broke = s.take_hitch_breaks();
		CHECK(broke.size() == 1 && broke[0].kind == BreakKind::Hitch && broke[0].load > 2500.0, "%zu breaks", broke.size());
		CHECK(!s.hitched() && s.torn_off(), "still on the hitch");
		s.rig.controls.drive.throttle = 0.0;
		s.step_fixed(120 * 6);
		const b2Vec2 v = b2Body_GetLinearVelocity(s.trailer().chassis());
		NOTE("%s trailer torn off: %.1f m behind the rig, moving %.2f m/s 6 s later", braked ? "braked" : "unbraked", chassis_x(s) - trailer_x(s), std::hypot(v.x, v.y));
		if (braked) CHECK(std::hypot(v.x, v.y) < 0.05, "the breakaway brake has not stopped it: %.2f m/s", std::hypot(v.x, v.y));
	}
}

// Let off the hitch, the trailer stands on its handbrake with its jockey wheel holding its nose up; it goes
// back on only with the ball under its coupling.
static void test_unhitched_and_hitched_again() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::buggy(), 5.0);
	s.set_trailer(fixtures::box_trailer(), fixtures::ball_hitch());
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 2);
	const b2Pos c0 = b2Body_GetWorldPoint(s.trailer().chassis(), { 1.4f, 0.25f });
	s.unhitch();
	CHECK(!s.hitched() && !s.torn_off(), "still on");
	CHECK(s.rehitch(0.05), "it would not go back on where it stood");
	s.unhitch();
	s.rig.controls.handbrake = false;
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 0.3;
	s.step_fixed(120 * 2);
	s.rig.controls.drive.throttle = 0.0;
	s.rig.controls.brake = 1.0;
	s.step_fixed(120 * 2);
	const b2Pos c1 = b2Body_GetWorldPoint(s.trailer().chassis(), { 1.4f, 0.25f });
	NOTE("the rig drove %.2f m off; the coupling moved %.3f m along and %.3f m down; gap %.2f m", chassis_x(s) - 5.0, c1.x - c0.x, c0.y - c1.y, s.coupling_gap());
	CHECK(std::fabs(c1.x - c0.x) < 0.02, "the trailer rolled %.3f m", c1.x - c0.x);
	CHECK(std::fabs(c1.y - c0.y) < 0.03, "its nose sank %.3f m", c0.y - c1.y);
	CHECK(s.coupling_gap() > 1.0 && !s.rehitch(0.3), "went back on from %.2f m away", s.coupling_gap());
}

// Over a ledge's edge the trailer pitches against the rig no further than the hitch lets it.
static void test_the_hitch_binds_past_its_swing() {
	Sim s;
	make_ledge(s, -0.9);
	s.place_rig(fixtures::buggy(), 22.0);
	rr::HitchSpec h = fixtures::ball_hitch();
	h.swing = 0.2;
	h.strength = 0.0;
	s.set_trailer(fixtures::box_trailer(), h);
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 0.25;
	double most = 0.0;
	while (trailer_x(s) < 36.0 && s.time() < 40.0) {
		s.step_fixed(1);
		most = std::max(most, std::fabs(s.hitch_swing()));
	}
	NOTE("down a 0.9 m ledge: the trailer pitched %.1f deg against the rig at most (limit %.1f)", most * 180 / M_PI, h.swing * 180 / M_PI);
	CHECK(trailer_x(s) >= 36.0, "the pair got stuck at %.1f", trailer_x(s));
	CHECK(most > 0.15 && most < h.swing + 0.03, "pitched %.3f rad against a %.3f limit", most, h.swing);
}

static void test_same_inputs_same_result() {
	double xs[2], ys[2];
	for (int run = 0; run < 2; run++) {
		Sim s;
		make_world(s, 1);
		s.place_rig(fixtures::buggy(), 5.0);
		s.rig.controls.drive.selector = Selector::Drive;
		for (int k = 0; k < 120 * 6; k++) {
			s.rig.controls.drive.throttle = (k / 60) % 2 ? 1.0 : 0.3;
			s.step_fixed(1);
		}
		xs[run] = chassis_x(s);
		ys[run] = s.ground.at(Ground::column_at(xs[run]) - 40)->top;
	}
	CHECK(xs[0] == xs[1] && ys[0] == ys[1], "runs differ: %.9f vs %.9f, %.9f vs %.9f", xs[0], xs[1], ys[0], ys[1]);
}

// ---------------------------------------------------------------- crawler tracks
static void track_note(const Sim &s, const char *what) {
	const Rig::Track &t = s.rig.track();
	NOTE("%s: x %.2f y %.3f pitch %.1f deg, %.2f m/s, belt %.2f m/s, load %.0f N, on the ground %.2f m, tension %.0f N, pull %.0f N, slack %.3f m, sunk %.3f m, slip %.2f m/s, %s",
			what, chassis_x(s), chassis_y(s), chassis_angle(s) * 180 / M_PI, s.rig.forward_speed(), t.speed, t.load, t.contact, t.tension, t.pull, t.slack, t.sinkage, t.slip, t.off ? "OFF" : "on");
}

static void test_a_crawler_stands_on_its_track() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::crawler(), 5.0);
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 3);
	double carried = 0.0; // over a second: the rig rests on it, but the share each wheel takes rocks to and fro a little
	for (int k = 0; k < 120; k++) {
		s.step_fixed(1);
		carried += s.rig.track().load / 120.0;
	}
	track_note(s, "on rock, at rest");
	const double weight = s.rig.mass() * 9.81;
	const b2Vec2 v = b2Body_GetLinearVelocity(s.rig.chassis());
	CHECK(std::hypot(v.x, v.y) < 0.02, "still moving at %.3f m/s", std::hypot(v.x, v.y));
	CHECK(std::fabs(carried - weight) / weight < 0.03, "the track carries %.0f N of %.0f N", carried, weight);
	CHECK(std::fabs(chassis_x(s) - 5.0) < 0.03, "crept to %.3f", chassis_x(s));
	CHECK(!s.rig.track().off && s.rig.track().slack == 0.0, "the track is slack or off at rest");
	for (size_t i = 0; i < s.rig.stations().size(); i++) NOTE("  road wheel %zu carries %.0f N, coilover %.3f m", i, s.rig.stations()[i].tyre.load, s.rig.stations()[i].shock_length);
	// the belt is as long as it was fitted and runs round every wheel
	CHECK(s.rig.track().loop.size() > 20, "the loop has %zu corners", s.rig.track().loop.size());
}

// carried (a barge has it, the physics waits), the belt goes with the rig as it was last laid
static void test_a_carried_crawler_takes_its_track() {
	Sim s;
	make_world(s, 0);
	s.place_rig(fixtures::crawler(), 5.0);
	s.step_fixed(120);
	const std::vector<Vec2> was = s.rig.track().drawn;
	const double x0 = chassis_x(s);
	s.carry_rig(3.0, 0.5, false);
	const std::vector<Vec2> &now = s.rig.track().drawn;
	double worst = 0.0;
	for (size_t k = 0; k < was.size() && k < now.size(); k++)
		worst = std::max(worst, std::hypot(now[k].x - was[k].x - 3.0, now[k].y - was[k].y - 0.5));
	CHECK(!was.empty() && now.size() == was.size() && worst < 1e-9 && std::fabs(chassis_x(s) - x0 - 3.0) < 1e-6,
			"the belt was left %.3f m off the carried rig", worst);
}

static void test_a_crawler_drives_and_brakes() {
	Sim s;
	make_world(s, 2, 0.0, -2, 120);
	s.place_rig(fixtures::crawler(), 5.0);
	s.step_fixed(120);
	s.rig.controls.drive.selector = Selector::Drive;
	s.rig.controls.drive.throttle = 1.0;
	s.step_fixed(120 * 10);
	track_note(s, "hardpack, 10 s flat out");
	const double went = chassis_x(s) - 5.0;
	CHECK(went > 60.0, "went only %.1f m in 10 s", went);
	CHECK(std::fabs(s.rig.track().speed - s.rig.forward_speed()) < 0.25 * std::fabs(s.rig.forward_speed()) + 0.2, "belt %.2f m/s against %.2f m/s over the ground", s.rig.track().speed, s.rig.forward_speed());
	CHECK(!s.rig.track().off, "the track came off on flat ground");
	s.rig.controls.drive.throttle = 0.0;
	s.rig.controls.brake = 1.0;
	const double x0 = chassis_x(s), v0 = s.rig.forward_speed();
	s.step_fixed(120 * 8);
	track_note(s, "braked");
	NOTE("stopped from %.1f km/h in %.1f m", v0 * 3.6, chassis_x(s) - x0);
	CHECK(std::fabs(s.rig.forward_speed()) < 0.05, "still going %.2f m/s", s.rig.forward_speed());
	// in reverse it backs up
	s.rig.controls.brake = 0.0;
	s.rig.controls.drive.selector = Selector::Reverse;
	s.rig.controls.drive.throttle = 0.6;
	const double x1 = chassis_x(s);
	s.step_fixed(120 * 4);
	track_note(s, "reverse");
	CHECK(chassis_x(s) < x1 - 3.0, "backed only %.2f m", x1 - chassis_x(s));
}

static void test_a_crawler_holds_on_a_slope() {
	Sim s;
	make_world(s, 2, std::tan(20.0 * M_PI / 180.0));
	s.place_rig(fixtures::crawler(), 5.0);
	s.rig.controls.brake = 1.0;
	s.step_fixed(120 * 3);
	const double x0 = chassis_x(s);
	s.step_fixed(120 * 5);
	track_note(s, "20 deg clay, braked");
	CHECK(std::fabs(chassis_x(s) - x0) < 0.02, "slid %.3f m", chassis_x(s) - x0);
}

// soft ground: the track spreads the rig's weight; the same rig on its bare road wheels sinks and bogs
static void test_a_crawler_floats_over_soft_ground() {
	double sunk[2], went[2];
	for (int tracked = 0; tracked < 2; tracked++) {
		Sim s;
		make_world(s, 4, 0.0, -2, 40);
		RigSpec rig = fixtures::crawler();
		rig.track.off = !tracked;
		if (!tracked) rig.driveline.axles.assign(5, AxleDriveSpec()); // its shafts to every wheel
		s.place_rig(rig, 5.0);
		s.step_fixed(120 * 2);
		s.rig.controls.drive.selector = Selector::First;
		s.rig.controls.drive.low_range = true;
		s.rig.controls.drive.four_wheel_drive = true;
		s.step_fixed(60);
		s.rig.controls.drive.throttle = 1.0;
		s.step_fixed(120 * 8);
		went[tracked] = chassis_x(s) - 5.0;
		sunk[tracked] = 0.0;
		if (tracked) {
			sunk[1] = s.rig.track().sinkage;
			track_note(s, "crawler in the bog soil");
		} else {
			for (const auto &st : s.rig.stations()) sunk[0] = std::max(sunk[0], st.tyre.sinkage);
		}
		NOTE("%s on sandy loam: went %.1f m in 8 s, sunk %.3f m", tracked ? "on its track" : "on bare road wheels, all driven", went[tracked], sunk[tracked]);
	}
	CHECK(sunk[1] < 0.5 * sunk[0], "the track sank %.3f m, the bare wheels %.3f m", sunk[1], sunk[0]);
	CHECK(went[1] > 15.0 && went[1] > 2.0 * went[0], "on its track it went %.1f m, on bare wheels %.1f m", went[1], went[0]);
}

static void test_a_crawler_climbs_a_ledge() {
	Sim s;
	s.ground.set_materials(fixtures::soils());
	for (int c = -4; c <= 20; c++) {
		std::vector<Column> cols(kChunkColumns);
		for (int k = 0; k < kChunkColumns; k++) {
			const double x = (double(c) * kChunkColumns + k) * kColumnWidth;
			cols[k].top = x >= 10.0 ? 0.45 : 0.0;
			cols[k].count = 1;
			cols[k].layers[0] = { 0, 0.0f, 0.0f };
		}
		s.ground.set_chunk(c, cols);
	}
	s.place_rig(fixtures::crawler(), 5.0);
	s.step_fixed(120);
	s.rig.controls.drive.selector = Selector::First;
	s.rig.controls.drive.low_range = true;
	s.step_fixed(60);
	s.rig.controls.drive.throttle = 0.7;
	s.step_fixed(120 * 10);
	track_note(s, "after a 45 cm ledge of rock");
	CHECK(chassis_x(s) > 15.0 && chassis_y(s) > 0.6, "stuck at %.2f, %.2f", chassis_x(s), chassis_y(s));
}

// The idler rides on an arm held out by its recoil spring. Lifted off the ground the road wheels hang in the belt
// and pull it tight: past what the spring holds the arm swings back toward the sprocket, never past its stop, and
// set down again it comes back out.
// The top run hangs on its own weight between the wheels holding it up: set tight it passes over return rollers
// set low under it, let off it sags onto them and rides on them (Jim's F2 report of 10:10 AM 2026-12-09).
static void test_a_slack_top_run_droops_onto_the_rollers() {
	double gaps[2];
	const double tensions[2] = { 20e3, 1e3 };
	for (int k = 0; k < 2; k++) {
		Sim s;
		make_world(s, 0);
		RigSpec rig = fixtures::crawler();
		rig.track.rollers = { { -1.0, -0.2 }, { 1.0, -0.2 } };
		rig.track.tension = tensions[k];
		s.place_rig(rig, 5.0);
		s.rig.controls.handbrake = true;
		s.step_fixed(120 * 2);
		double gap = 1e9;
		for (const Vec2 &roller : rig.track.rollers) {
			const b2Pos c = b2Body_GetWorldPoint(s.rig.chassis(), { float(roller.x), float(roller.y) });
			const double top = double(c.y) + rig.track.roller_radius + rig.track.thickness;
			for (const Vec2 &p : s.rig.track().drawn)
				if (std::fabs(p.x - double(c.x)) < 0.12 && p.y > double(c.y)) gap = std::min(gap, p.y - top);
		}
		gaps[k] = gap;
		NOTE("tension %.0f kN: the top run passes %.3f m over the rollers' tops", tensions[k] / 1000, gap);
		const auto &loop = s.rig.track().drawn;
		bool turns_back = false; // the top runs back from front to rear the whole way: no edge of it faces down
		for (size_t i = 0; i < loop.size(); i++) {
			const Vec2 &a = loop[i], &b = loop[(i + 1) % loop.size()];
			if (a.y > double(b2Body_GetPosition(s.rig.chassis()).y) - 0.1 && b.x - a.x > 0.01 && std::fabs(b.y - a.y) < 4.0 * (b.x - a.x)) turns_back = true;
		}
		CHECK(!turns_back, "the loop doubles back on itself along the top at %.0f kN", tensions[k] / 1000);
	}
	CHECK(gaps[0] > 0.03, "pulled tight the top run sits only %.3f m over the low rollers", gaps[0]);
	CHECK(gaps[1] < 0.02 && gaps[1] > -0.02, "let off the top run sits %.3f m over the low rollers, not on them", gaps[1]);
}

// Track pods on the hubs: the buggy stands on its four pods, drives on them (the hubs turning the belts), the pods
// held level by their anti-torque arms, and in soft ground they sink less than its tyres and get it further.
static void test_track_pods_carry_and_drive() {
	{
		Sim s;
		make_world(s, 2, 0.0, -2, 120);
		s.place_rig(fixtures::podded(), 5.0);
		s.rig.controls.handbrake = true;
		s.step_fixed(120 * 2);
		double carried = 0.0, worst = 0.0; // over a second: the rig rocks a little on its springs
		for (int k = 0; k < 120; k++) {
			s.step_fixed(1);
			for (size_t i = 0; i < s.rig.stations().size(); i++) {
				carried += s.rig.stations()[i].belt.load / 120.0;
				worst = std::max(worst, std::fabs(s.rig.stations()[i].pod_pitch));
			}
		}
		const double weight = s.rig.mass() * 9.81;
		NOTE("standing: the pods carry %.0f N of %.0f N, the most tipped %.1f deg", carried, weight, worst * 180 / M_PI);
		CHECK(std::fabs(carried - weight) < 0.15 * weight, "standing, the pods carry %.0f N of %.0f N", carried, weight);
		CHECK(worst < 0.1, "standing, a pod is tipped %.2f rad", worst);
		s.rig.controls.handbrake = false;
		s.rig.controls.drive.selector = Selector::Drive;
		s.rig.controls.drive.four_wheel_drive = true;
		s.rig.controls.drive.throttle = 1.0;
		double most = 0.0;
		for (int k = 0; k < 80; k++) {
			s.step_fixed(12);
			for (const auto &st : s.rig.stations()) most = std::max(most, std::fabs(st.pod_pitch));
		}
		const double went = chassis_x(s) - 5.0;
		const auto &front = s.rig.stations()[1].belt;
		NOTE("8 s flat out: went %.1f m, %.1f km/h, belt %.2f m/s, pods tipped at most %.1f deg", went, s.rig.forward_speed() * 3.6, front.speed, most * 180 / M_PI);
		CHECK(went > 40.0, "on its pods it went only %.1f m in 8 s", went);
		CHECK(std::fabs(front.speed - s.rig.forward_speed()) < 0.25 * std::fabs(s.rig.forward_speed()) + 0.3, "the belt runs %.2f m/s at %.2f m/s over the ground", front.speed, s.rig.forward_speed());
		CHECK(most < s.rig.spec().stations[0].pod.swing + 0.05, "the drive tipped a pod %.2f rad, past its stops", most);
		CHECK(std::fabs(chassis_angle(s)) < 0.2, "the rig is pitched %.2f rad", chassis_angle(s));
	}
	double sunk[2], went[2];
	for (int pods = 0; pods < 2; pods++) {
		Sim s;
		make_world(s, 4, 0.0, -2, 40);
		RigSpec rig = pods ? fixtures::podded() : fixtures::buggy();
		rig.driveline.axles[1].part_time = false;
		s.place_rig(rig, 5.0);
		s.step_fixed(120 * 2);
		s.rig.controls.drive.selector = Selector::First;
		s.rig.controls.drive.low_range = true;
		s.step_fixed(60);
		s.rig.controls.drive.throttle = 1.0;
		s.step_fixed(120 * 8);
		went[pods] = chassis_x(s) - 5.0;
		sunk[pods] = 0.0;
		for (const auto &st : s.rig.stations()) sunk[pods] = std::max(sunk[pods], pods ? st.belt.sinkage : st.tyre.sinkage);
		NOTE("%s on sandy loam: went %.1f m in 8 s, sunk %.3f m", pods ? "on track pods" : "on its tyres", went[pods], sunk[pods]);
	}
	CHECK(sunk[1] < 0.6 * sunk[0], "the pods sank %.3f m, the tyres %.3f m", sunk[1], sunk[0]);
	CHECK(went[1] > went[0], "on pods it went %.1f m, on tyres %.1f m", went[1], went[0]);
}

static void test_the_idler_arm_gives_and_comes_back() {
	Sim s;
	make_world(s, 0);
	RigSpec rig = fixtures::crawler();
	rig.track.recoil = 1.0;        // the spring holds half as much again as the adjuster sets
	rig.track.recoil_give = 20e3;
	s.place_rig(rig, 5.0);
	s.rig.controls.handbrake = true;
	s.step_fixed(120 * 2);
	const double resting = s.rig.track().recoil;
	double most = 0.0;
	for (int k = 0; k < 60; k++) {
		s.carry_rig(0.0, 0.0, false);
		const b2Vec2 v = b2Body_GetLinearVelocity(s.rig.chassis());
		b2Body_SetLinearVelocity(s.rig.chassis(), { v.x, 0.0f });   // held up in the air
		b2Body_SetTransform(s.rig.chassis(), { b2Body_GetPosition(s.rig.chassis()).x, float(1.5) }, b2Body_GetRotation(s.rig.chassis()));
		s.step_fixed(1);
		most = std::max(most, s.rig.track().recoil);
	}
	track_note(s, "held up off the ground");
	NOTE("idler arm pushed back %.3f m standing, %.3f m hanging", resting, most);
	CHECK(most > resting + 0.005, "hanging, the arm did not give: %.3f m (standing %.3f m)", most, resting);
	CHECK(most <= rig.track.recoil_travel + 1e-9, "the arm went past its stop: %.3f m", most);
	s.step_fixed(120 * 3);
	track_note(s, "set down again");
	CHECK(s.rig.track().recoil < most * 0.5 + 0.002, "set down again the arm stayed back at %.3f m", s.rig.track().recoil);
	// dropped, its road wheels are driven up into the loop: the tensioner pushes the idler out and keeps it tight
	s.carry_rig(0.0, 0.5, false);
	double out = 0.0, slack = 0.0;
	for (int k = 0; k < 240; k++) {
		s.step_fixed(1);
		out = std::min(out, s.rig.track().recoil);
		slack = std::max(slack, s.rig.track().slack);
	}
	NOTE("dropped half a metre: the tensioner pushed the idler out %.3f m, slack at most %.3f m", -out, slack);
	CHECK(out < -0.003 && out >= -rig.track.take_up - 1e-9, "the tensioner did not take up the slack: %.3f m", out);
}

static void test_a_slack_track_comes_off_and_a_tight_one_breaks() {
	{ // backed off at the adjuster until it hangs slack: driven, it climbs off its teeth
		Sim s;
		make_world(s, 2, 0.0, -2, 60);
		RigSpec rig = fixtures::crawler();
		rig.track.tension = -rig.track.give * 0.12;
		s.place_rig(rig, 5.0);
		s.step_fixed(120);
		CHECK(s.rig.track().slack > rig.track.loose_limit, "only %.3f m slack", s.rig.track().slack);
		s.rig.controls.drive.selector = Selector::Drive;
		s.rig.controls.drive.throttle = 0.8;
		s.step_fixed(120 * 4);
		track_note(s, "slack track driven");
		const auto breaks = s.rig.take_breaks();
		CHECK(s.rig.track().off, "a slack track stayed on");
		CHECK(!breaks.empty() && breaks.front().kind == BreakKind::TrackThrown, "no thrown track reported");
		const double x = chassis_x(s);
		s.step_fixed(120 * 3);
		NOTE("track off: rolled on %.2f m in 3 s, belt %.1f m/s", chassis_x(s) - x, s.rig.track().speed);
		s.rig.set_track_off(false);
		CHECK(!s.rig.track().off, "it would not go back on");
	}
	{ // the same slack with tracks set twice as strong in the damage settings: it stays on
		Sim s;
		make_world(s, 2, 0.0, -2, 60);
		RigSpec rig = fixtures::crawler();
		rig.track.tension = -rig.track.give * 0.12;
		s.place_rig(rig, 5.0);
		s.rig.set_break_strength(1.0, 1.0, 1.0, 2.5);
		s.step_fixed(120);
		s.rig.controls.drive.selector = Selector::Drive;
		s.rig.controls.drive.throttle = 0.8;
		s.step_fixed(120 * 4);
		track_note(s, "slack track driven, tracks set 2.5 times as strong");
		CHECK(!s.rig.track().off, "set stronger, the slack track still came off (%.3f m slack)", s.rig.track().slack);
	}
	{ // weak pins: flat out in low against a wall of rock, a pin shears
		Sim s;
		s.ground.set_materials(fixtures::soils());
		for (int c = -4; c <= 20; c++) {
			std::vector<Column> cols(kChunkColumns);
			for (int k = 0; k < kChunkColumns; k++) {
				const double x = (double(c) * kChunkColumns + k) * kColumnWidth;
				cols[k].top = x >= 8.6 ? 2.0 : 0.0;
				cols[k].count = 1;
				cols[k].layers[0] = { 2, 0.0f, 0.0f };
			}
			s.ground.set_chunk(c, cols);
		}
		RigSpec rig = fixtures::crawler();
		rig.track.strength = 40e3;
		s.place_rig(rig, 5.0);
		s.step_fixed(120);
		s.rig.controls.drive.selector = Selector::First;
		s.rig.controls.drive.low_range = true;
		s.step_fixed(60);
		s.rig.controls.drive.throttle = 1.0;
		double most = 0.0;
		for (int k = 0; k < 120 * 6 && !s.rig.track().off; k++) {
			s.step_fixed(1);
			most = std::max(most, s.rig.track().pull);
		}
		track_note(s, "against a wall, weak pins");
		NOTE("hardest pull %.0f N", most);
		const auto breaks = s.rig.take_breaks();
		CHECK(s.rig.track().off, "the pins held %.0f N", most);
		CHECK(!breaks.empty() && breaks.front().kind == BreakKind::TrackSnapped, "no broken track reported");
	}
}

int main(int argc, char **argv) {
	struct Test {
		const char *name;
		std::function<void()> run;
	};
	const Test tests[] = {
		{ "dual-rate coilover", test_dual_rate_coilover },
		{ "soil bookkeeping", test_soil_bookkeeping },
		{ "a pile slumps to its angle of repose", test_pile_slumps_to_repose },
		{ "a bar ploughs soil too soft to stop it, and only that", test_bar_ploughs_soft_soil_only },
		{ "tyre stiffness on rock matches its spec", test_tyre_stiffness_on_rock },
		{ "tyre sinks in sand, and no further on a second pass", test_tyre_sinks_in_sand_and_less_the_second_time },
		{ "fresh snow packs under a wheel, and grips more than packed snow and ice", test_fresh_snow_packs_and_grips_more_than_packed_snow_and_ice },
		{ "studs and chains grip ice, not fresh snow", test_studs_and_chains_grip_ice },
		{ "soft and hard patches: smooth, the same every time, every value physical", test_patches_are_smooth_repeatable_and_bounded },
		{ "a soft patch sinks a tyre deeper and grips it less than a hard one", test_a_soft_patch_sinks_deeper_and_grips_less },
		{ "soil set not to vary is the ground as it was; set to vary, the same every drive", test_no_variation_is_the_ground_as_it_was },
		{ "torque converter stall and idle", test_converter_stall },
		{ "ignition off stops the engine, on starts it again", test_ignition_off_and_on },
		{ "rig settles and carries its weight", test_rig_settles_and_carries_its_weight },
		{ "rig holds on a slope with the brakes on", test_rig_holds_on_a_slope_with_the_handbrake },
		{ "no drive, no motion", test_no_drive_no_motion },
		{ "a shaft out of line turns nothing, and the other axle still drives", test_a_shaft_out_of_line_turns_nothing },
		{ "climbs 30 degrees of rock, not 40", test_climbs_30_degrees_of_rock },
		{ "flat out on hardpack", test_flat_out_on_hardpack },
		{ "wheelspin digs in sand, a light foot drives away", test_wheelspin_digs_in_sand },
		{ "a track driven in fresh snow is packed and smooth", test_a_track_in_fresh_snow_is_packed_smooth },
		{ "a crawl range turns the wheels slowly and throws less sand", test_a_crawl_range_turns_the_wheels_slowly },
		{ "driving into a bog: slowed by the mud, not stopped by a wall", test_driving_into_a_bog },
		{ "a heap pushed ahead runs off round the sides of what pushes it", test_a_pushed_heap_runs_off_round_the_pusher },
		{ "a dropped frame reports the blow it takes", test_a_dropped_frame_reports_the_blow },
		{ "a bent frame keeps its wheels and meets the ground", test_a_bent_frame_keeps_its_wheels_and_meets_the_ground },
		{ "a tyre crushed on its rim goes flat, and the rig sags on it", test_a_tyre_crushed_on_its_rim_goes_flat },
		{ "a coilover driven onto its stop blows, and the rig bounces on", test_a_coilover_driven_onto_its_stop_blows },
		{ "a shaft twisted too hard snaps, and the other axle still drives", test_a_shaft_twisted_too_hard_snaps },
		{ "a winch pulls a rig up what it cannot climb, an anchor lets go, a jerked rope parts", test_a_winch_pulls_a_rig_up_what_it_cannot_climb },
		{ "a rig carried somewhere else stands there as it stood", test_a_carried_rig_stands_as_it_stood },
		{ "a trailer stands on its own wheels with some of its weight on the ball", test_a_trailer_stands_on_its_hitch },
		{ "towing: the hitch pulls, a braked trailer helps stop, an unbraked one pushes", test_towing_and_trailer_brakes },
		{ "two trailers in a chain: pulled together, the pair let off and hitched again", test_a_chain_of_trailers },
		{ "a vehicle towed on a towbar carries its own weight and follows", test_a_vehicle_on_a_towbar },
		{ "a hitch pulled too hard tears off; the breakaway brake stops a braked trailer", test_a_hitch_tears_off },
		{ "let off the hitch a trailer stands on its jockey wheel, and goes back on only at the ball", test_unhitched_and_hitched_again },
		{ "over a ledge the trailer pitches no further than the hitch lets it", test_the_hitch_binds_past_its_swing },
		{ "a crawler stands on its track, the belt carrying its weight", test_a_crawler_stands_on_its_track },
		{ "a carried crawler takes its track with it", test_a_carried_crawler_takes_its_track },
		{ "a crawler drives, brakes and backs up", test_a_crawler_drives_and_brakes },
		{ "a crawler holds on a slope with its brakes", test_a_crawler_holds_on_a_slope },
		{ "a crawler sinks less than tyres in soft ground and gets through", test_a_crawler_floats_over_soft_ground },
		{ "a crawler climbs a ledge", test_a_crawler_climbs_a_ledge },
		{ "the idler's arm gives against its recoil spring and comes back", test_the_idler_arm_gives_and_comes_back },
		{ "a slack top run droops onto the return rollers", test_a_slack_top_run_droops_onto_the_rollers },
		{ "track pods on the hubs carry the rig and drive it", test_track_pods_carry_and_drive },
		{ "a slack track comes off; weak pins shear and the track comes apart", test_a_slack_track_comes_off_and_a_tight_one_breaks },
		{ "same inputs, same result", test_same_inputs_same_result },
	};
	const char *filter = nullptr;
	for (int k = 1; k < argc; k++) {
		if (!std::strcmp(argv[k], "-v")) g_verbose = true;
		else filter = argv[k];
	}
	int ran = 0;
	for (const Test &t : tests) {
		if (filter && !std::strstr(t.name, filter)) continue;
		const int before = g_failed;
		std::printf("%s\n", t.name);
		t.run();
		std::printf("  %s\n", g_failed == before ? "ok" : "FAILED");
		ran++;
	}
	std::printf("\n%d tests, %d failed checks\n", ran, g_failed);
	return g_failed ? 1 : 0;
}
