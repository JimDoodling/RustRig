#include <cstdio>
#include "terrain.h"
#include <algorithm>

namespace iron {

static inline double fract(double v) { return v - std::floor(v); }
static inline double sm(double t) { return t * t * (3 - 2 * t); }
static inline double lerp(double a, double b, double t) { return a + (b - a) * t; }
static inline double clampd(double v, double a, double b) { return v < a ? a : (v > b ? b : v); }
static inline double sat(double v) { return clampd(v, 0, 1); }

static double g_seed_off = 0;   // set from the world seed in Terrain::init: every noise below shifts with it
double h1(double i, double s) { s += g_seed_off; return fract(std::sin(i * 127.1 + s * 311.7) * 43758.5453); }
double h2(double i, double j, double s) { s += g_seed_off; return fract(std::sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453); }
double vn1(double x, double s) { double i = std::floor(x), f = sm(x - i); return lerp(h1(i, s), h1(i + 1, s), f); }
double vn2(double x, double y, double s) {
	double i = std::floor(x), j = std::floor(y), fx = sm(x - i), fy = sm(y - j);
	return lerp(lerp(h2(i, j, s), h2(i + 1, j, s), fx), lerp(h2(i, j + 1, s), h2(i + 1, j + 1, s), fx), fy);
}
double fbm1(double x, double s, int o) {
	double a = 0, amp = 1, n = 0, f = 1;
	for (int k = 0; k < o; k++) { a += amp * vn1(x * f, s + k * 13); n += amp; amp *= .5; f *= 2; }
	return a / n;
}
static double fbm2(double x, double y, double s, int o) {
	double a = 0, amp = 1, n = 0, f = 1;
	for (int k = 0; k < o; k++) { a += amp * vn2(x * f + k * 5.3, y * f - k * 3.1, s + k * 13); n += amp; amp *= .5; f *= 2.03; }
	return a / n;
}
// ridged multifractal: sharp crests where the noise crosses its middle, each octave weighted by the one before, so
// detail gathers on the ridges and the valleys between stay smooth
static double ridged1(double x, double s, int o) {
	double a = 0, amp = 1, n = 0, f = 1, w = 1;
	for (int k = 0; k < o; k++) {
		double v = 1 - std::fabs(2 * vn1(x * f, s + k * 13) - 1); v *= v * w;
		w = sat(v * 1.6); a += amp * v; n += amp; amp *= .5; f *= 2.1;
	}
	return a / n;
}

// ---------------- materials ----------------
// ids below ORE_BASE are the generated layers (they yield only dirt or stone: mining is off); "hard" is the dig tier needed (hand tools dig <= 2). soft ones (mud,
// sand, snow, gravel) are loose: they slump into holes dug beneath them and wheels press ruts into them.
static std::vector<MatInfo> &mats() {
	static std::vector<MatInfo> M = {
		{"Air", 0, {0, 0, 0}, ""},
		{"Topsoil", 1, {0xa8743f, 0x9f6c3a, 0xb07b44}, "dirt"},
		{"Dirt", 1, {0x8a5a36, 0x835433, 0x90603a}, "dirt"},
		{"Sandstone", 1, {0xb08a5a, 0xa88254, 0xb89262}, "stone"},
		{"Ironstone", 2, {0x8f4a2e, 0x87452b, 0x974f31}, "stone"},
		{"Basalt", 3, {0x55515a, 0x4e4a53, 0x5a5660}, "stone"},
		{"Bedrock", 99, {0x1c1a20, 0x1a181e, 0x201e24}, ""},
		{"Deep basalt", 4, {0x3d3845, 0x38333f, 0x423d4a}, "stone"},
		{"Boulder", 2, {0x8d8780, 0x7f7973, 0x99938b}, "stone"},
		{"Mud", .5f, {0x4f3d2b, 0x473726, 0x574430}, "dirt"},
		{"Sand", .5f, {0xd6b474, 0xcdaa6a, 0xdfbf80}, "dirt"},
		{"Snow", .3f, {0xdae6f4, 0xd2e0f0, 0xe2ecf8}, ""},
		{"Clay", 1, {0xa8623e, 0xa05c3a, 0xb06a44}, "dirt"},
		{"Gravel", .8f, {0x8a8276, 0x7e776c, 0x968e80}, "stone"},
		{"Limestone", 2, {0xc6bc9e, 0xbcb294, 0xd0c6a8}, "stone"},
		{"Granite", 3, {0x9a8a86, 0x8e7e7a, 0xa69692}, "stone"},
		{"Shale", 1.5f, {0x50545a, 0x4a4e54, 0x585c62}, "stone"},
		{"Tuff", 1.5f, {0x8c7864, 0x82705c, 0x96826c}, "stone"},
		{"Salt crust", 1, {0xece0c4, 0xe4d8bc, 0xf2e8ce}, "stone"},
		{"Permafrost", 2, {0x6e6a68, 0x666260, 0x76726e}, "dirt"},
		{"Ice", .8f, {0xb4d2e4, 0xaacbe0, 0xbedaea}, ""},
		{"Tar", .4f, {0x1e1a18, 0x262120, 0x15120f}, ""},
	};
	static bool padded = false;
	if (!padded) { padded = true; while ((int)M.size() < ORE_BASE) M.push_back({"", 0, {0, 0, 0}, ""}); }
	return M;
}
const MatInfo &mat_info(int m) { auto &M = mats(); return M[(m >= 0 && m < (int)M.size()) ? m : 0]; }
int mat_count() { return (int)mats().size(); }
int register_mat(const MatInfo &mi) {
	auto &M = mats();
	for (size_t i = ORE_BASE; i < M.size(); i++) if (M[i].item == mi.item) { M[i] = mi; return (int)i; }
	M.push_back(mi); return (int)M.size() - 1;
}
bool mat_loose(int m) { return m == MUD || m == SAND || m == SNOW || m == GRAVEL; }
float mat_friction(int m) {
	switch (m) {
		case MUD: return .38f; case SNOW: return .45f; case SAND: return .6f; case GRAVEL: return .7f; case CLAY: return .75f;
		case SALT: return .8f; case ICE: return .1f; case TAR: return .3f; default: return .9f;
	}
}

// ---------------- climate: slow fields that wander across the world ----------------
// No fixed sequence of zones: ruggedness, temperature and moisture drift independently, so flats, hills, mountains,
// dunes, marshes and snowfields turn up wherever the seed puts them. Ruggedness grows a little with distance.
// The fields are stretched out so a biome lasts about five minutes of driving on average (around 1.8 km; random,
// from a few hundred metres to several km), and mountain country comes in long ranges with long flats between them.
static const double CLIMATE_STRETCH = 7.0, RUGGED_STRETCH = 4.0;
// what people left behind: now and then a stretch of a kilometre or two (from about 2 km out) where the old world
// shows through, on ground that was levelled for it: an abandoned highway, a rural town, or further out a ruined
// city. civ() is 0..1 how much of that stretch is here; civ_kind() which it is (it changes only from stretch to stretch)
static inline double civ(double x) {
	double c = fbm1(x * .00032 + 91.3, 81, 2);
	return sm(sat((c - .64) / .06)) * sm(sat((std::fabs(x) - 2200) / 600));
}
static inline int civ_kind(double x) {
	double k = fbm1(x * .00006 + 17.1, 83, 1);
	if (k < .45) return 0;                                  // highway
	if (k < .72 || std::fabs(x) < 8000) return 1;           // town
	return 2;                                               // ruined city
}
static inline double rugged(double x) {
	double grow = .55 + .45 * clampd((std::fabs(x) - 150) / 2500, 0, 1);
	return sm(clampd((fbm1(x * .0016 / RUGGED_STRETCH, 41, 3) - .33) / .42, 0, 1)) * grow * (1 - .85 * civ(x));
}
// the road starts in mild, firm grassland on every world (no sand or snow to bog a new rig before it has learned low
// range); the climate wanders off on its own from about a kilometre out
static inline double start_mild(double x, double v) { double k = sm(clampd((std::fabs(x) - 900) / 1200, 0, 1)); return .46 + (v - .46) * k; }
static inline double temperature(double x) { return start_mild(x, fbm1(x * .0009 / CLIMATE_STRETCH + 13.7, 61, 2)); }
static inline double moisture(double x) { return start_mild(x, fbm1(x * .0013 / CLIMATE_STRETCH + 51.3, 71, 2)); }

// smooth weights of the land types at x, all 0..1, so the ground blends instead of switching at a border
struct Climate { double r, te, mo, dry, wet, cold, hot, sandy, salt, volc; };
static void climate(double x, Climate &c) {
	c.r = rugged(x); c.te = temperature(x); c.mo = moisture(x);
	c.dry = sat((.45 - c.mo) / .15 + .5);
	c.wet = sm(sat((c.mo - .55) / .12));
	c.cold = sm(sat((.40 - c.te) / .09));
	c.hot = sm(sat((c.te - .50) / .10));
	c.sandy = c.hot * sm(sat((.48 - c.mo) / .08)) * (1 - sm(sat((c.r - .48) / .12)));
	c.salt = sm(sat((c.te - .55) / .05)) * sm(sat((.33 - c.mo) / .05)) * (1 - sm(sat((c.r - .24) / .1)));
	c.volc = sm(sat((c.r - .5) / .07)) * sm(sat((c.te - .56) / .05)) * sm(sat((.45 - c.mo) / .04));
}

// weights of the four ground types at x (flat, rolling, mountain, badland), for lakes and the HUD
static void zone_w(double x, double w[4]) {
	double r = rugged(x), dry = clampd((.45 - moisture(x)) / .15 + .5, 0, 1);
	w[0] = clampd(1 - r / .3, 0, 1);
	w[1] = clampd(1 - std::fabs(r - .42) / .2, 0, 1);
	double hi = clampd((r - .45) / .2, 0, 1);
	w[2] = hi * (1 - dry);
	w[3] = hi * dry;
	double t = w[0] + w[1] + w[2] + w[3]; if (t <= 0) t = 1;
	for (int i = 0; i < 4; i++) w[i] /= t;
}

int Terrain::zone_of(float x) const { double w[4]; zone_w(x, w); return (int)(std::max_element(w, w + 4) - w); }
// biomes from climate and ruggedness
int Terrain::biome_of(float x) const {
	if (civ(x) > .5) { int k = civ_kind(x); return k == 0 ? B_HIGHWAY : (k == 1 ? B_TOWN : B_RUINS); }
	double r = rugged(x), te = temperature(x), mo = moisture(x);
	if (r > .55) return (te > .6 && mo < .42) ? B_VOLCANIC : B_MOUNTAINS;
	if (te > .58 && mo < .3 && r < .3) return B_SALT_FLATS;
	if (te > .56 && mo < .44) return B_DESERT;
	if (te < .34) return B_TUNDRA;
	if (te > .54 && mo > .6) return B_JUNGLE;
	if (mo > .5) return B_FOREST;
	return B_GRASSLAND;
}
bool Terrain::wreck_field(float x) const { return vn1(x * .006, 91) > .74; }

// ---------------- the height field ----------------
// Layered noise, every layer domain-warped (the sample point itself is pushed around by slower noise, so nothing
// repeats at a fixed wavelength): continental swells, rolling fBm hills, ridged-multifractal mountain chains where it
// is rugged, sharp-floored valleys where a slow field crosses its middle, wind-built dunes in hot dry country (gentle
// windward slope, steep lee face), mesas with steep risers in dry rugged country, low hummocky ground where it is
// wet, and near-dead flat salt pans. Cliffs lean and overhang through a 2D warp applied per cell (see cell_density).
float Terrain::pre_surface(float xf) const {
	double x = xf; Climate c; climate(x, c);
	double r = c.r;
	double xw = x + (fbm1(x * .006, 7, 3) - .5) * 90 + (fbm1(x * .031, 17, 2) - .5) * 10;   // two-scale domain warp
	double swell = (fbm1(xw * .0011, 11, 3) - .5) * 40;                                        // continental swells
	double hills = (fbm1(xw * .006, 1, 4) - .5) * (7 + 24 * r) * (1 - .85 * c.salt) * (1 - .45 * c.wet);
	double rid = ridged1(xw * .0085, 4, 5);
	double peaks = rid * rid * 30 * r * r;                                                     // ridged mountain chains
	double vv = 1 - std::fabs(2 * fbm1(xw * .0031, 23, 3) - 1);
	double valley = -std::pow(vv, 7) * (4 + 11 * r) * (1 - c.salt) * (1 - .6 * c.sandy);       // carved valleys
	double detail = (fbm1(x * .06, 3, 3) - .5) * (.7 + 3.0 * r) + (fbm1(x * .25, 12, 2) - .5) * (.12 + .45 * r);
	detail *= 1 - .8 * c.salt;
	// the start is easy country: the sharp features (valleys, escarpments, crags) come in over the first few hundred metres
	double wild = sm(sat((std::fabs(x) - 150) / 300));
	// and the land roughens as the road goes on: the first few km are kinder to a starter rig (steps grow with distance)
	double grow = .45 + .55 * sm(sat((std::fabs(x) - 500) / 5500));
	valley *= wild;
	double h = swell + hills + peaks + valley + detail;
	// escarpments: where a slow field crosses its middle the land steps up or down a few metres over a short face
	double en = fbm1(xw * .0045, 103, 2) - .5;
	h += (sm(sat(en / .014 + .5)) - .5) * wild * grow * (1 + 4.5 * r * r) * (1 - c.salt) * (1 - .6 * c.sandy) * (1 - .5 * c.wet);
	// crags and tors: steep-sided knobs of rock where a faster noise peaks; rugged ground has more and taller ones
	double cn = fbm1(xw * .045, 101, 3), cth = .72 - .16 * r;
	{ double ct = sat((cn - cth) / (1 - cth)); h += std::pow(ct, .5) * (1 - .3 * ct) * 1.3 * wild * grow * (1.2 + 4.5 * r) * (1 - c.salt) * (1 - .7 * c.wet) * (1 - .8 * c.sandy); }
	// dunes: two trains of asymmetric sand waves, their wavelength and height drifting
	if (c.sandy > .01) {
		auto dune = [&](double ph, double lee) { double f = fract(ph); return sm(f < lee ? f / lee : (1 - f) / (1 - lee)); };
		double d1 = dune(xw * .028 + fbm1(x * .004, 29, 2) * 4, .78) * (1.6 + 3.6 * fbm1(x * .011, 31, 2));
		double d2 = dune(xw * .09 + fbm1(x * .013, 33, 2) * 3, .72) * (.35 + .8 * fbm1(x * .03, 35, 2));
		h += (d1 + d2) * c.sandy * (.25 + .75 * wild);
	}
	// wet lowlands: sunk a little, with hummocks and hollows that hold mud
	if (c.wet > .01) h += (-2.5 + (fbm1(x * .07, 37, 3) - .5) * 1.6) * c.wet * (1 - r);
	// dry rugged country: mesas and buttes. a terrace function with steep, noise-varied risers
	double mesa = c.dry * sm(sat((r - .3) / .25)) * (1 - c.sandy * .5);
	if (mesa > .01) {
		double step = 2.5 + 2.8 * fbm1(x * .002, 43, 2), q = h / step, fq = q - std::floor(q);
		double sharp = .3 + .3 * fbm1(x * .01, 45, 2);                                        // riser width
		double t = (std::floor(q) + sm(sat((fq - (1 - sharp) * .5) / sharp))) * step;
		h = lerp(h, t, mesa * .55);
	}
	// volcanic country: cinder cones with a dip at the summit
	if (c.volc > .01) {
		double cv = fbm1(xw * .012, 47, 2), cone = sm(sat((cv - .55) / .25));
		h += (cone * 11 - sm(sat((cv - .76) / .1)) * 4) * c.volc * wild;
	}
	// salt pans: everything flattened toward a gentle swell
	h = lerp(h, swell * .3 + (fbm1(x * .02, 49, 2) - .5) * .4, c.salt * .9);
	// keep the land inside the cell grid's band: lows and highs ease off instead of running into bedrock or the sky
	if (h < -12) h = -12 - 12 * std::tanh((-12 - h) / 12);
	if (h > 11) h = 11 + 8 * std::tanh((h - 11) / 8);
	double f = clampd((std::fabs(x) - 12) / 30, 0, 1);
	return (float)lerp(2, h, sm(f));
}

float Terrain::raw_surface(float x) const { float pre = pre_surface(x); return pre + lake_offset(x, pre); }

// one lake candidate per LAKE_SLOT metres: plains and rolling country get them most often, badlands least;
// none near the start. The basin blends the ground toward a straight line between its rims, then sinks a
// smooth bowl (zero slope at the rims) below it; the water stands a little under the lower rim.
const Terrain::Lake &Terrain::lake_in_slot(long s) const {
	auto it = lakes_.find(s); if (it != lakes_.end()) return it->second;
	Lake L; double sd = 900 + seed_ * .137;
	float x0s = s * LAKE_SLOT, mid = x0s + LAKE_SLOT * .5f;
	static const double P[4] = {.6, .55, .3, .2};
	int z = zone_of(mid);
	if (std::fabs(mid) > 520 && h1(s, sd) < P[z]) {
		float w = 18.f + (float)h1(s, sd + 1) * 24.f;
		float xc = x0s + w + 12.f + (float)h1(s, sd + 2) * (LAKE_SLOT - 2 * w - 24.f);
		float D = std::min(w * .2f, 3.4f + (float)h1(s, sd + 3) * 3.f);
		// near the start a lake is a ford the first rig can wade (about 0.6-0.75 m of water over the middle);
		// they deepen to full lakes, that want floats or a bridge, by 3.5 km
		float ford = std::clamp((std::fabs(xc) - 1500.f) / 2000.f, 0.f, 1.f);
		D = 1.1f + (D - 1.1f) * ford;
		float r0 = pre_surface(xc - w), r1 = pre_surface(xc + w);
		if (std::fabs(r0 - r1) < std::max(D * .8f, .3f) && (ford > 0.f || std::fabs(r0 - r1) < .3f) && std::fabs(xc) - w > 420) {
			L.ok = true; L.x0 = xc - w; L.x1 = xc + w; L.xc = xc; L.w = w; L.depth = D; L.r0 = r0; L.r1 = r1;
			L.level = std::min(r0, r1) - .35f; L.fx0 = L.x0; L.fx1 = L.x1;
			Climate c; climate(xc, c); L.frozen = c.cold > .5;   // cold country: the lake is frozen over
		}
	}
	// no lake here: in wet country a creek may cross the slot instead, a narrow, shallow ford a rig wades through
	if (!L.ok && std::fabs(mid) > 520) {
		Climate cm; climate(mid, cm);
		if (cm.wet > .3 && h1(s, sd + 5) < .6) {
			float w = 6.f + (float)h1(s, sd + 6) * 8.f;
			float xc = x0s + w + 20.f + (float)h1(s, sd + 7) * (LAKE_SLOT - 2 * w - 40.f);
			float D = 1.f + (float)h1(s, sd + 8) * .6f;
			float r0 = pre_surface(xc - w), r1 = pre_surface(xc + w);
			// the water stands at the lower bank but the bed is cut from the banks' average: keep the bed well under it
			if (D - .2f - std::fabs(r0 - r1) * .5f > .7f && std::fabs(xc) - w > 420) {
				L.ok = true; L.x0 = xc - w; L.x1 = xc + w; L.xc = xc; L.w = w; L.depth = D; L.r0 = r0; L.r1 = r1;
				L.level = std::min(r0, r1) - .2f; L.fx0 = L.x0; L.fx1 = L.x1;
				Climate c; climate(xc, c); L.frozen = c.cold > .5;
			}
		}
	}
	return lakes_[s] = L;
}
const Terrain::Lake *Terrain::basin_at(float x) const {
	const Lake &L = lake_in_slot((long)std::floor(x / LAKE_SLOT));
	return (L.ok && x > L.x0 && x < L.x1) ? &L : nullptr;
}
const Terrain::Lake *Terrain::lake_at(float x) const {
	long s = (long)std::floor(x / LAKE_SLOT);
	for (long k = s - 1; k <= s + 1; k++) { const Lake &L = lake_in_slot(k); if (L.ok && x > L.fx0 && x < L.fx1) return &L; }
	return nullptr;
}
// distance from x to the nearest lake basin's rim (0 inside one), up to `far`
float Terrain::lake_dist(float x, float far) const {
	long s = (long)std::floor(x / LAKE_SLOT); float best = far;
	for (long k = s - 1; k <= s + 1; k++) {
		const Lake &L = lake_in_slot(k); if (!L.ok) continue;
		float d = x < L.x0 ? L.x0 - x : (x > L.x1 ? x - L.x1 : 0.f); best = std::min(best, d);
	}
	return best;
}
void Terrain::flood_from(float x) {
	long s = (long)std::floor(x / LAKE_SLOT);
	for (long k = s - 1; k <= s + 1; k++) {
		const Lake &L = lake_in_slot(k);
		if (L.ok && x > L.x0 - 70 && x < L.x1 + 70) {
			for (float p : flood_pending_) if (std::fabs(p - L.xc) < 1) return;
			flood_pending_.push_back(L.xc); return;
		}
	}
}
// flood fill over open cells below the surface, from the basin's open water, up to 70 m past the basin
void Terrain::flush_floods() {
	if (flood_pending_.empty()) return;
	float xc = flood_pending_.back(); flood_pending_.pop_back();
	Lake &L = lakes_[(long)std::floor(xc / LAKE_SLOT)];
	if (!L.ok) return;
	int gx0, gy0, gx1, gy1; cell_of(L.x0 - 70, L.level, gx0, gy0); cell_of(L.x1 + 70, L.level - L.depth - 14, gx1, gy1);
	int W = gx1 - gx0 + 1, H = gy1 - gy0 + 1; if (W <= 0 || H <= 0) return;
	std::vector<uint8_t> seen((size_t)W * H, 0); std::vector<int> q;
	int bx0, bx1, by; cell_of(L.x0 + 1, L.level, bx0, by); cell_of(L.x1 - 1, L.level, bx1, by);
	for (int gx = bx0; gx <= bx1; gx++) for (int gy = gy0; gy <= gy1; gy++)
		if (mat_at(gx, gy) == 0 && cy_of(gy) < L.level) { size_t i = (size_t)(gy - gy0) * W + (gx - gx0); if (!seen[i]) { seen[i] = 1; q.push_back((int)i); } break; }
	int minx = bx0, maxx = bx1;
	while (!q.empty()) {
		int i = q.back(); q.pop_back(); int gx = gx0 + i % W, gy = gy0 + i / W;
		minx = std::min(minx, gx); maxx = std::max(maxx, gx);
		const int D[4][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
		for (auto &d : D) {
			int nx = gx + d[0], ny = gy + d[1]; if (nx < gx0 || nx > gx1 || ny < gy0 || ny > gy1) continue;
			size_t j = (size_t)(ny - gy0) * W + (nx - gx0); if (seen[j]) continue;
			if (cy_of(ny) >= L.level || mat_at(nx, ny) != 0) continue;
			seen[j] = 1; q.push_back((int)j);
		}
	}
	float fx0 = std::min(L.x0, (float)(minx * CELL)), fx1 = std::max(L.x1, (float)((maxx + 1) * CELL));
	L.fx0 = fx0; L.fx1 = fx1; L.rev++;
}
float Terrain::lake_offset(float x, float pre) const {
	const Lake *L = basin_at(x); if (!L) return 0;
	double t = (x - L->xc) / L->w, b = (1 - t * t) * (1 - t * t);
	double line = L->r0 + (L->r1 - L->r0) * (x - L->x0) / (L->x1 - L->x0);
	return (float)((line - pre) * std::min(1.0, b * 2.2) - L->depth * b);
}
float Terrain::water_level(float x) const { const Lake *L = lake_at(x); return L ? L->level : -1e9f; }

struct Terrain::Column {
	float x, hs, hmin, hmax, lean, soil, cover_d, slope, top = 0, undercut = 0, ice = -1e9f;   // ice: a frozen lake's surface here
	uint8_t cover, sub; int palette, pal_l, pal_r; float xb, sandy, coldw;
	uint32_t here;
};

// the height field (with lakes and any gates) at cell column gx, memoised: the per-cell warp samples it a lot
float Terrain::hcol(int gx) const {
	auto it = hcache_.find(gx); if (it != hcache_.end()) return it->second;
	float x = cx_of(gx), h = raw_surface(x) + gate_offset(x);
	float gw = grades_.empty() ? 0.f : grade_at(x);
	if (gw > 0.f) {
		float avg = 0.f;   // the ground's running average over 64 m: hills cut down, hollows filled, the line kept
		for (int k = -4; k <= 4; k++) avg += raw_surface(x + k * 8.f);
		h += (avg / 9.f - raw_surface(x)) * gw * .9f;
	}
	if (hcache_.size() > 400000) hcache_.clear();
	return hcache_[gx] = h;
}
float Terrain::hfield(float x) const {
	float u = x / CELL - .5f; int g = (int)std::floor(u); float t = u - g;
	return hcol(g) + (hcol(g + 1) - hcol(g)) * t;
}
// how far (m) the ground at x may lean sideways: cliffs in rugged rock, none on flats, dunes, marsh, lakes or the start
float Terrain::lean_amp(float x) const {
	Climate c; climate(x, c);
	double a = 5.0 * sm(sat((c.r - .15) / .4)) * (1 - .8 * c.wet) * (1 - c.salt) * (1 - .85 * c.sandy);
	a *= sat((std::fabs(x) - 60) / 60) * sat(lake_dist(x, 30.f) / 30.f);
	return (float)a;
}

// ground height used everywhere outside the cell grid: the top of the generated solid at x (it follows overhang lips
// and outcrops, unlike the plain height field), between cell columns linearly
float Terrain::surface_h(float x) const {
	float u = x / CELL - .5f; int g = (int)std::floor(u); float t = u - g;
	float a = top_col(g), b = top_col(g + 1);
	return a + (b - a) * t;
}
float Terrain::top_col(int gx) const {
	auto it = tcache_.find(gx); if (it != tcache_.end()) return it->second;
	Column col; make_column(gx, col);
	float top = col.hs;
	int g0 = std::max(0, (int)std::floor((TOP - (col.hmax + 1.f)) / CELL)), g1 = std::min(ROWS - 3, (int)std::ceil((TOP - (col.hmin - 1.f)) / CELL));
	float prev = 0;
	for (int gy = g0; gy <= g1; gy++) {
		float v = cell_density(col, cy_of(gy));
		if (v >= 128) { top = gy == g0 ? cy_of(gy) : cy_of(gy) + CELL * (v - 128) / std::max(1.f, v - prev); break; }
		prev = v; top = cy_of(gy) - CELL;
	}
	if (col.ice > top) top = col.ice;   // over a frozen lake the ground is the ice
	if (tcache_.size() > 400000) tcache_.clear();
	return tcache_[gx] = top;
}

// a gate ramps up over 3.5 m, holds its height for 36 m, then eases back down over 34 m (prototype shape; only old
// saves still carry gates)
float Terrain::gate_offset(float x) const {
	float o = 0;
	for (const Gate &g : gates_) {
		float d = x - g.x; if (d < -3.5f || d > 70) continue;
		if (d < 0) o += g.H * (float)sm((d + 3.5) / 3.5); else if (d < 36) o += g.H; else o += g.H * (1 - (float)sm((d - 36) / 34));
	}
	return o;
}
void Terrain::regen_range(float x0, float x1) {
	// forget only the columns this can change (and a margin for the lean and soil probes), not the whole world's
	for (int g = (int)std::floor(x0 / CELL) - 120, g1 = (int)std::ceil(x1 / CELL) + 120; g <= g1; g++) { hcache_.erase(g); tcache_.erase(g); }
	int c0 = (int)std::floor(x0 / (CW * CELL)) - 1, c1 = (int)std::floor(x1 / (CW * CELL)) + 1;
	for (int cx = c0; cx <= c1; cx++) {
		auto it = chunks_.find(cx); if (it == chunks_.end()) continue;
		Chunk &c = it->second; std::vector<uint8_t> rev = c.rev; gen_chunk(c);
		for (size_t i = 0; i < rev.size() && i < c.rev.size(); i++) c.rev[i] |= rev[i];
		c.visual_dirty = true; c.body_dirty = true;
	}
}
int Terrain::forget_before(float x) {
	int cut = (int)std::floor(x / (CW * CELL)), n = 0;   // chunk indices below this lie wholly west of x
	std::vector<int> drop;
	for (auto &kv : chunks_) if (kv.first < cut && !kv.second.has_body) drop.push_back(kv.first);
	for (int cx : drop) { chunks_.erase(cx); n++; }
	int gcut = cut * CW;
	for (auto it = damage_.begin(); it != damage_.end();) { if (it->first < gcut) it = damage_.erase(it); else ++it; }
	for (auto it = ruts_.begin(); it != ruts_.end();) { if (it->first < gcut) it = ruts_.erase(it); else ++it; }
	return n;
}
std::vector<int> Terrain::touched_chunks() const { std::vector<int> v; for (auto &kv : chunks_) if (kv.second.touched) v.push_back(kv.first); return v; }
void Terrain::chunk_bytes(int cx, std::vector<uint8_t> &out) {
	Chunk &c = chunk(cx); out.clear(); out.insert(out.end(), c.mat.begin(), c.mat.end()); out.insert(out.end(), c.dens.begin(), c.dens.end()); out.insert(out.end(), c.rev.begin(), c.rev.end());
}
void Terrain::load_chunk_bytes(int cx, const uint8_t *data, size_t n) {
	const size_t N = (size_t)CW * ROWS; if (n != N * 3) return;
	Chunk &c = chunk(cx);
	c.mat.assign(data, data + N); c.dens.assign(data + N, data + 2 * N); c.rev.assign(data + 2 * N, data + 3 * N);
	c.touched = true; c.visual_dirty = true; c.body_dirty = true;
	auto it = chunks_.find(cx - 1); if (it != chunks_.end()) it->second.visual_dirty = true;
	flood_from((cx + .5f) * CW * CELL);
}
void Terrain::add_grade(float x0, float x1) { grades_.push_back({x0, x1}); regen_range(x0 - 4, x1 + 4); }
void Terrain::clear_grades() { if (grades_.empty()) return; float a = 1e30f, b = -1e30f; for (auto &g : grades_) { a = std::min(a, g.x0); b = std::max(b, g.x1); } grades_.clear(); regen_range(a - 4, b + 4); }
float Terrain::grade_at(float x) const {
	float w = 0.f;
	for (const Grade &g : grades_) {
		if (x < g.x0 || x > g.x1) continue;
		w = std::max(w, (float)(sm(sat((x - g.x0) / 40.0)) * sm(sat((g.x1 - x) / 40.0))));
	}
	if (w > 0.f) w *= (float)sat(lake_dist(x, 30.f) / 30.f);   // no road across a lake: the water keeps its basin
	return w;
}
void Terrain::add_gate(float x, float H) { gates_.push_back({x, H}); regen_range(x - 4, x + 71); }
void Terrain::add_cavity(float x, float cy, float rx, float ry) { cavities_.push_back({x, cy, rx, ry}); regen_range(x - rx * 1.3f, x + rx * 1.3f); }

// ---------------- columns and cells ----------------
// Per column: the height field around it, how far cliffs may lean, the climate, and the layer stack: a cover
// (snow, sand, mud, salt, ash or topsoil) over subsoil (dirt with clay lenses and gravel pockets, sand in deserts,
// permafrost in the cold) down to rock. The rock is bedded strata, warped and broken into fault blocks, each block's
// beds drawn from the stones that suit the land (sandstone and ironstone in dry country, granite and shale in the
// mountains, basalt and tuff around volcanoes, limestone and shale elsewhere). Soil is thin on steep ground, so
// slopes and cliffs show bare rock; deep down it all gives way to basalt and bedrock.

void Terrain::make_column(int gx, Column &col) const {
	col.x = cx_of(gx); col.hs = hcol(gx);
	{ const Lake *L = basin_at(col.x); if (L && L->frozen) col.ice = L->level; }
	col.lean = lean_amp(col.x);
	int reach = (int)std::ceil(col.lean / CELL) + 1;
	col.hmin = col.hmax = col.hs;
	for (int k = -reach; k <= reach; k += std::max(1, reach / 6)) { float h = hcol(gx + k); col.hmin = std::min(col.hmin, h); col.hmax = std::max(col.hmax, h); }
	col.hmin = std::min(col.hmin, hcol(gx + reach)); col.hmax = std::max(col.hmax, hcol(gx + reach));
	col.here = 0;
	if (!ores_.empty()) { col.here = 1u << biome_of(col.x); if (wreck_field(col.x)) col.here |= 1u << B_WRECK_FIELDS; }
	double x = col.x; Climate c; climate(x, c);
	col.slope = (hcol(gx + 4) - hcol(gx - 4)) / (8 * CELL);
	double steep = sat((std::fabs(col.slope) - .35) / .8);
	if (col.lean > .15f) col.undercut = (float)(std::min((double)col.lean * .8, 3.2) * sat((std::fabs(col.slope) - .28) / .4) * sm(sat((fbm1(x * .015, 105, 2) - .42) / .12)));
	// how far down the soil goes: deep in valleys and flats, thin on ridges and steep ground
	float hollow = col.hs - (hfield(col.x - 18) + hfield(col.x + 18)) * .5f;   // < 0 in a hollow
	col.soil = (float)((1.5 + 5.5 * (1 - c.r) + (fbm1(x * .03, 81, 2) - .5) * 3 - hollow * .25) * (1 - .85 * steep));
	col.soil = std::max(col.soil, .15f);
	// cover
	double snowline = 4 + 30 * c.te + (fbm1(x * .02, 83, 2) - .5) * 6;
	double wet_here = c.wet * (hollow < -.4f ? 1.0 : .5) + (lake_dist(col.x, 25.f) < 25.f ? sat(1 - lake_dist(col.x, 25.f) / 25.f) * .8 : 0);
	double n = fbm1(x * .045, 85, 2);
	if ((c.cold > .55 || col.hs > snowline) && steep < .9) { col.cover = SNOW; col.cover_d = (float)((.35 + 1.2 * n + .8 * c.cold) * (col.hs > snowline ? 1.0 : sat((c.cold - .45) / .3))); }
	else if (c.hot > .5 && c.mo < .46 && hollow < -.5f && fbm1(x * .012, 107, 2) > .6 && std::fabs(x) > 600) { col.cover = TAR; col.cover_d = (float)(.8 + .9 * n); }   // tar pits in hot dry hollows
	else if (c.salt > .5) { col.cover = SALT; col.cover_d = (float)((.25 + .3 * n) * sat((c.salt - .4) / .3)); }
	else if (c.sandy > .3) { col.cover = SAND; col.cover_d = (float)((1.2 + 3.5 * n + 4 * c.sandy) * sat((c.sandy - .25) / .35)); col.soil = std::max(col.soil, col.cover_d + 1.f); }
	else if (wet_here > .5 && c.cold < .3) { col.cover = MUD; col.cover_d = (float)((.5 + 1.8 * n * wet_here + .6 * wet_here) * sat((wet_here - .45) / .25)); }
	else if (c.volc > .35) { col.cover = TUFF; col.cover_d = (float)(.4 + 1.2 * n); }
	else if (steep > .6) { col.cover = GRAVEL; col.cover_d = (float)(.15 + .3 * n); }
	else { col.cover = TOPSOIL; col.cover_d = (float)(.25 + .45 * n); }
	if (col.cover_d < .2f && col.cover != GRAVEL && col.cover != TOPSOIL) { col.cover = TOPSOIL; col.cover_d = (float)(.25 + .45 * n); }   // a thinned-out cover gives way to soil
	col.sub = DIRT; col.sandy = (float)c.sandy; col.coldw = (float)c.cold;   // subsoil picked per cell (layer_mat_col)
	// which stones: by the land, chosen per fault block so neighbouring blocks can differ
	auto pal = [](const Climate &k) { return k.volc > .4 ? 3 : (k.r > .55 ? 2 : (k.dry > .62 && k.hot > .4 ? 1 : 0)); };
	col.palette = pal(c);
	{ Climate cl, cr; climate(x - 40, cl); climate(x + 40, cr); col.pal_l = pal(cl); col.pal_r = pal(cr); }   // to interfinger with
	col.xb = (float)(x + (fbm1(x * .002, 87, 2) - .5) * 400);
}

// solid-ness of the ground at height y in a column, in the cell grid's 0..255 density (>= 128 is solid). The height
// field is sampled through a 2D warp, so where the ground is steep a cliff face bends into overhangs and ledges and
// rock juts out, always attached to the land around it; flat ground is left as it is. A little 2D roughness on top.
float Terrain::cell_density(const Column &col, float y) const {
	float x = col.x, d;
	if (col.lean > .05f && y < col.hmax + .5f && y > col.hmin - 1.5f) {
		double w = (fbm2(x * .07, y * .42, 51, 3) - .5) * 2.0 * col.lean;
		// cap rock: on steep rugged slopes a band 1-3 m under the top weathers back (the sample slides downhill),
		// leaving a lip of rock over a hollow; patchy, so some faces have it and some don't
		if (col.undercut > 0) {
			double u = (col.hs - y - .8) / 2.2;
			if (u > 0 && u < 1) w += (col.slope < 0 ? 1 : -1) * col.undercut * std::sin(u * 3.14159) * (.7 + .6 * vn2(x * .3, y * .5, 59));
		}
		d = hfield(x + (float)w) - y;
	} else d = col.hs - y;
	if (std::fabs(d) < 1.5f) d += (float)((vn2(x * .8, y * .8, 57) - .5) * (.12 + .3 * col.lean / 5.0));
	return (float)clampd(128 + d / CELL * 128, 0, 255);
}

static const uint8_t PALETTES[4][4] = {
	{LIMESTONE, SHALE, SANDSTONE, LIMESTONE},     // temperate
	{SANDSTONE, IRONSTONE, SANDSTONE, LIMESTONE}, // dry
	{GRANITE, SHALE, LIMESTONE, SHALE},           // mountains (granite needs a better drill)
	{TUFF, BASALT, TUFF, TUFF},                   // volcanic
};

int Terrain::layer_mat(float xf, float yf, float d) const {
	Column col; int gx = (int)std::floor(xf / CELL); make_column(gx, col);
	return layer_mat_col(col, yf, d);
}
int Terrain::layer_mat_col(const Column &col, float yf, float d) const {
	double x = col.x, y = yf;
	if (!ores_.empty()) {
		for (const OreDef &o : ores_) {
			if (d < o.dmin || d > o.dmax || !(o.biomes & col.here)) continue;
			if (vn2(x * o.scale, y * o.scale * 1.9, o.seed) > o.thresh) return o.mat;
		}
	}
	double dd = d + (vn2(x * .3, y * .3, 9) - .5) * .5;
	if (dd < col.cover_d) return col.cover;
	double sd = col.soil + (vn2(x * .2, y * .35, 91) - .5) * 1.4;
	if (dd < sd) {
		// sand or permafrost below the cover where the land calls for it, with a ragged, noisy edge
		double edge = (vn2(x * .12, y * .3, 101) - .5) * .25;
		uint8_t sub = col.sandy + edge > .32 ? SAND : (col.coldw + edge > .5 ? PERMAFROST : DIRT);
		if (sub == DIRT) {
			if (vn2(x * .5, y * .7, 31) > .88) return BOULDER;
			if (fbm2(x * .09, y * .22, 93, 2) > .68) return CLAY;
			if (vn2(x * .35, y * .5, 95) > .84) return GRAVEL;
			if (dd > col.soil * .5 && col.palette == 2 && vn2(x * .3, y * .4, 97) > .6) return GRAVEL;
		}
		return sub;
	}
	// deep: basalt, then deep basalt
	double deep = (-y - 16) + d * .3 + (fbm2(x * .02, y * .03, 99, 2) - .5) * 10;
	if (deep > 28) return DEEP;
	if (deep > 15) return col.palette == 1 ? IRONSTONE : BASALT;
	// strata: beds ~2-5 m thick, warped, dipping, offset at faults
	long block = (long)std::floor((col.xb + y * .8) / 520);   // fault planes lean, so the breaks run slantwise
	double fault = (h1(block, 89) - .5) * 14;
	double ys = y + fault + (fbm1(x * .006, 71, 3) - .5) * 40 + (vn2(x * .05, y * .05, 73) - .5) * 2.2 + x * .012 * (h1(block, 75) - .5);
	double thick = 3.2 + 1.6 * h1(block, 77);
	long bed = (long)std::floor(ys / thick);
	int pick = (int)(h2((double)bed, (double)block, 79) * 4) & 3;
	// where the land changes, the rock types of the country either side interfinger instead of meeting at a wall
	double t = vn2(x * .03, y * .07, 103);
	int p = t < .3 ? col.pal_l : (t > .7 ? col.pal_r : col.palette);
	int m = PALETTES[p][pick];
	if (vn2(x * .5, y * .7, 31) > .9) return BOULDER;
	return m;
}

void Terrain::gen_cell(int gx, int gy, uint8_t &m, uint8_t &dn) const { Column col; make_column(gx, col); col.top = top_col(gx); gen_cell_col(col, gy, m, dn); }

void Terrain::gen_cell_col(const Column &col, int gy, uint8_t &m, uint8_t &dn) const {
	if (gy >= ROWS - 2) { m = BEDROCK; dn = 255; return; }
	float x = col.x, y = cy_of(gy);
	// a frozen lake: a sheet of ice 0.6 m thick at the water line, over the water
	if (y <= col.ice && y > col.ice - .6f && cell_density(col, y) < 128) { m = ICE; dn = 255; return; }
	if (y > col.hmax + 1.6f && cavities_.empty()) { m = AIR; dn = 0; return; } // open sky: nothing to compute
	double dens = cell_density(col, y);
	// depth for the layers: below the top of this column's solid (so a jutting ledge is rock, not topsoil on air)
	float top = col.top;
	float d = std::max(0.f, top - y);
	// cliff faces: measured sideways too, so the face of a bluff is the rock behind it, not a skin of topsoil
	if (col.lean > .5f && d < col.soil && std::fabs(col.slope) > .9f) d = std::max(d, col.soil + .5f);
	int mat = layer_mat_col(col, y, d);
	if (d > 4) {
		// caves: blobby chambers, and long winding tunnels along the zero line of a warped 2D noise
		double n = vn2(x * .09, y * .15, 5) * .62 + vn2(x * .27, y * .33, 6) * .38;
		dens = std::min(dens, clampd(128 - (n - .68) * 2600, 0, 255));
		double fade = sat((d - 4) / 4);
		double t = std::fabs(fbm2(x * .03 + 7, y * .055, 61, 3) - .5);
		double width = (.012 + .02 * vn1(x * .01, 63)) * fade;
		if (vn1(x * .004, 65) > .35) dens = std::min(dens, clampd(128 + (t - width) * 5200, 0, 255));
	}
	for (const Cavity &cv : cavities_) {
		double dx = (x - cv.x) / cv.rx, dy = (y - cv.cy) / cv.ry, q = dx * dx + dy * dy;
		if (q < 1.4) dens = std::min(dens, clampd(128 - (1 - q) * 700, 0, 255));
	}
	if (dens <= 0 && y > top) { m = AIR; dn = 0; return; }
	m = (uint8_t)mat; dn = (uint8_t)std::lround(dens);
}

void Terrain::init(b2WorldId world, int seed) { world_ = world; seed_ = seed; g_seed_off = (seed % 100003) * 0.731; clear(); }
void Terrain::clear() {
	for (auto &kv : chunks_) if (kv.second.has_body && b2Body_IsValid(kv.second.body)) b2DestroyBody(kv.second.body);
	chunks_.clear(); damage_.clear(); ruts_.clear(); scorch_.clear(); gates_.clear(); grades_.clear(); cavities_.clear(); hcache_.clear(); tcache_.clear(); lakes_.clear(); settle_.clear(); flood_pending_.clear();
}

void Terrain::gen_chunk(Chunk &c) {
	c.mat.assign(CW * ROWS, 0); c.dens.assign(CW * ROWS, 0); c.rev.assign(CW * ROWS, 0);
	std::vector<Column> cols(CW);
	for (int i = 0; i < CW; i++) {
		int gx = c.cx * CW + i;
		Column &col = cols[i]; make_column(gx, col); col.top = top_col(gx);
		for (int j = 0; j < ROWS; j++) {
			int k = j * CW + i; gen_cell_col(col, j, c.mat[k], c.dens[k]);
			// air left by the surface itself (not a cave): marked as such, so open sky under a ledge draws as sky
			if (c.dens[k] < 128 && c.mat[k] != AIR && cell_density(col, cy_of(j)) < 128) c.mat[k] = AIR;
		}
	}
	// surface air must reach the sky. Flood from the open air above each column over a window reaching M cells past
	// both chunk edges (wider than any lean), so neighbouring chunks agree on every pocket; pockets the warp left
	// sealed inside rock are filled back in
	const int M = 24, EW = CW + 2 * M;
	std::vector<Column> ext(EW);
	std::vector<uint8_t> air((size_t)EW * ROWS, 0);   // 1 open sky, 2 surface air under the top, 0 solid
	for (int e = 0; e < EW; e++) {
		int i = e - M;
		Column &col = ext[e];
		if (i >= 0 && i < CW) col = cols[i]; else { make_column(c.cx * CW + i, col); col.top = top_col(c.cx * CW + i); }
		for (int j = 0; j < ROWS - 2; j++) {
			float y = cy_of(j);
			if (y > col.top || (col.ice > -1e8f && y < col.ice - .6f && cell_density(col, y) < 128)) air[(size_t)j * EW + e] = 1;   // sky, or the water under a frozen lake
			else if (y > col.hmin - 2.f && col.lean > .05f && cell_density(col, y) < 128) air[(size_t)j * EW + e] = 2;
			else if (y <= col.hmin - 2.f) break;
		}
	}
	std::vector<uint8_t> seen((size_t)EW * ROWS, 0); std::vector<int> q;
	for (size_t k = 0; k < air.size(); k++) if (air[k] == 1) { seen[k] = 1; q.push_back((int)k); }
	while (!q.empty()) {
		int k = q.back(); q.pop_back(); int e = k % EW, j = k / EW;
		const int D[4][2] = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}};
		for (auto &d : D) {
			int ne = e + d[0], nj = j + d[1]; if (ne < 0 || ne >= EW || nj < 0 || nj >= ROWS) continue;
			int nk = nj * EW + ne; if (seen[nk] || !air[nk]) continue;
			seen[nk] = 1; q.push_back(nk);
		}
	}
	for (int i = 0; i < CW; i++) for (int j = 0; j < ROWS; j++) {
		int k = j * CW + i; if (c.mat[k] != AIR || c.dens[k] >= 128) continue;
		float y = cy_of(j);
		if (!seen[(size_t)j * EW + i + M]) { c.dens[k] = 170; c.mat[k] = (uint8_t)layer_mat_col(cols[i], y, std::max(0.f, cols[i].top - y)); continue; }
		// open air under an overhang: show it and the rock faces around it
		if (y < cols[i].top - 1.0f)
			for (int dj = -2; dj <= 2; dj++) for (int di = -2; di <= 2; di++) {
				int ii = i + di, jj = j + dj; if (ii >= 0 && ii < CW && jj >= 0 && jj < ROWS) c.rev[jj * CW + ii] = 1;
			}
	}
}

Chunk &Terrain::chunk(int cx) {
	auto it = chunks_.find(cx);
	if (it != chunks_.end()) return it->second;
	Chunk &c = chunks_[cx]; c.cx = cx; gen_chunk(c); return c;
}

static inline int floordiv(int a, int b) { return (int)std::floor((double)a / b); }
int Terrain::density_at(int gx, int gy) { if (gy < 0) return 0; if (gy >= ROWS) return 255; int cx = floordiv(gx, CW); return chunk(cx).dens[gy * CW + (gx - cx * CW)]; }
// the density the ground's edge is traced from (drawn mesh and collision alike): a light 3x3 blur (centre 4, sides 2,
// corners 1) of the stored densities, so dug holes, ruts and slumps read as smooth curves instead of the small
// stair-steps of single 25 cm cells; solid rock and open air (all 255 or all 0 around) are unchanged
// the smoothed densities for the corners of one chunk's cells (columns x0..x0+CW, all rows), in one pass: each raw
// column is read once (one chunk lookup per column, not nine per corner)
void Terrain::smooth_grid(int x0, std::vector<int> &sd) {
	const int NC = CW + 3;                     // raw columns x0-1 .. x0+CW+1
	static thread_local std::vector<int> raw;
	raw.assign((size_t)NC * (ROWS + 2), 0);
	for (int c = 0; c < NC; c++) {
		int gx = x0 - 1 + c, cx = floordiv(gx, CW); const Chunk &ch = chunk(cx); int li = gx - cx * CW;
		raw[(size_t)c * (ROWS + 2) + 0] = 0;                       // above the top: air
		for (int j = 0; j < ROWS; j++) raw[(size_t)c * (ROWS + 2) + j + 1] = ch.dens[j * CW + li];
		raw[(size_t)c * (ROWS + 2) + ROWS + 1] = 255;              // below the bottom: solid
	}
	sd.assign((size_t)(CW + 1) * ROWS, 0);
	for (int i = 0; i <= CW; i++) for (int j = 0; j < ROWS; j++) {
		const int *L = &raw[(size_t)i * (ROWS + 2) + j + 1], *M = &raw[(size_t)(i + 1) * (ROWS + 2) + j + 1], *R = &raw[(size_t)(i + 2) * (ROWS + 2) + j + 1];
		int v = M[0] * 4 + (L[0] + R[0] + M[-1] + M[1]) * 2 + L[-1] + L[1] + R[-1] + R[1];
		sd[(size_t)j * (CW + 1) + i] = v / 16;
	}
}

int Terrain::sdensity_at(int gx, int gy) {
	int c = density_at(gx, gy);
	int s = density_at(gx - 1, gy) + density_at(gx + 1, gy) + density_at(gx, gy - 1) + density_at(gx, gy + 1);
	int d = density_at(gx - 1, gy - 1) + density_at(gx + 1, gy - 1) + density_at(gx - 1, gy + 1) + density_at(gx + 1, gy + 1);
	return (c * 4 + s * 2 + d) / 16;
}
int Terrain::mat_at(int gx, int gy) { if (gy < 0) return 0; if (gy >= ROWS) return BEDROCK; int cx = floordiv(gx, CW); Chunk &c = chunk(cx); int k = gy * CW + (gx - cx * CW); return c.dens[k] >= 128 ? c.mat[k] : 0; }
int Terrain::raw_mat(int gx, int gy) { if (gy < 0) return 0; if (gy >= ROWS) return BEDROCK; int cx = floordiv(gx, CW); Chunk &c = chunk(cx); return c.mat[gy * CW + (gx - cx * CW)]; }
bool Terrain::solid_at(float x, float y) { int gx, gy; cell_of(x, y, gx, gy); return mat_at(gx, gy) != 0; }
int Terrain::mat_at_point(float x, float y) { int gx, gy; cell_of(x, y, gx, gy); return mat_at(gx, gy); }

void Terrain::mark(int gx) {
	int cx = floordiv(gx, CW);
	Chunk &c = chunk(cx); c.visual_dirty = true; c.body_dirty = true;
	// the contour is smoothed over a cell each side and a chunk's grid reaches one column into the next: an edit near
	// either seam changes the neighbour's outline too
	int local = gx - cx * CW;
	auto dirty = [&](int n) { auto it = chunks_.find(n); if (it != chunks_.end()) { it->second.visual_dirty = true; it->second.body_dirty = true; } };
	if (local <= 1) dirty(cx - 1);
	if (local >= CW - 2) dirty(cx + 1);
}

void Terrain::set_density(int gx, int gy, int v, int m) {
	if (gy < 0 || gy >= ROWS) return;
	int cx = floordiv(gx, CW); Chunk &c = chunk(cx); int k = gy * CW + (gx - cx * CW);
	v = std::max(0, std::min(255, v));
	if (c.dens[k] == v && (m < 0 || c.mat[k] == m)) return;
	c.dens[k] = (uint8_t)v; if (m > 0) c.mat[k] = (uint8_t)m; c.touched = true; mark(gx);
}

// ---------------- soft ground ----------------
// loose cells (sand, snow, gravel) with an open cell under them fall, or slide down to an open cell beside and
// below; run over the box around a dig until nothing moves (a few passes a call)
void Terrain::settle(float x, float y, float rx, float ry) {
	int gx0, gy0, gx1, gy1; cell_of(x - rx, y + ry, gx0, gy0); cell_of(x + rx, y - ry, gx1, gy1);
	gy0 = std::max(1, gy0); gy1 = std::min(ROWS - 3, gy1);
	const bool wet = wetness(x) > .55f;
	for (int pass = 0; pass < 8; pass++) {
		bool moved = false;
		for (int gy = gy1; gy >= gy0; gy--) for (int gx = gx0; gx <= gx1; gx++) {
			int m = mat_at(gx, gy);
			// cohesive soil (topsoil, dirt, mud, clay) holds a short cut, but a wall taller than it can stand slumps:
			// a cell with open ground beside it and a drop deeper than K cells below that slides down and out into
			// the hole, so a dug wall eases back to a slope; soil left hanging with an open side drops
			if (m == TOPSOIL || m == DIRT || m == MUD || m == CLAY) {
				int K = (m == CLAY ? 5 : m == MUD ? 2 : 3) - (wet ? 1 : 0);
				int dv = density_at(gx, gy);
				int tx = 0, ty = gy + 1;
				bool go = false;
				if (mat_at(gx, gy + 1) == 0) {
					if (mat_at(gx - 1, gy) == 0 || mat_at(gx + 1, gy) == 0) { tx = gx; go = true; }   // hanging: it falls
				} else {
					int s0 = ((gx + gy + pass) & 1) ? 1 : -1;
					for (int t = 0; t < 2 && !go; t++) {
						int sd = t == 0 ? s0 : -s0;
						if (mat_at(gx + sd, gy) != 0) continue;
						bool deep = true;
						for (int k = 1; k <= K; k++) if (mat_at(gx + sd, gy + k) != 0) { deep = false; break; }
						if (deep) { tx = gx + sd; go = true; }
					}
				}
				if (!go || density_at(tx, ty) >= 128 || raw_mat(tx, ty) == BEDROCK) continue;
				set_density(tx, ty, std::max(200, dv), m); set_density(gx, gy, 0); moved = true;
				continue;
			}
			if (m != SAND && m != SNOW && m != GRAVEL) continue;
			int dv = density_at(gx, gy);
			int tx = gx, ty = gy + 1;
			if (mat_at(tx, ty) != 0) {
				int s = ((gx + gy + pass) & 1) ? 1 : -1;
				if (mat_at(gx + s, gy + 1) == 0 && mat_at(gx + s, gy) == 0) tx = gx + s;
				else if (mat_at(gx - s, gy + 1) == 0 && mat_at(gx - s, gy) == 0) tx = gx - s;
				else continue;
			}
			if (density_at(tx, ty) >= 128 || raw_mat(tx, ty) == BEDROCK) continue;
			set_density(tx, ty, std::max(200, dv), m); set_density(gx, gy, 0); moved = true;
		}
		if (!moved) break;
	}
}

// ---------------- ruts ----------------
bool Terrain::mat_deform(int m) { return m == MUD || m == SAND || m == SNOW || m == TOPSOIL || m == DIRT || m == CLAY; }

float Terrain::column_top(int gx, float y_from, int &gm) {
	int gy0 = std::max(0, (int)std::floor((TOP - y_from) / CELL)), gy1 = std::min(ROWS - 1, gy0 + 16);
	int prev = gy0 > 0 ? density_at(gx, gy0 - 1) : 0;
	for (int gy = gy0; gy <= gy1; gy++) {
		int v = density_at(gx, gy);
		if (v >= 128) {
			gm = raw_mat(gx, gy);
			if (gy == gy0 && prev >= 128) return y_from;
			return cy_of(gy) + CELL * (v - 128) / std::max(1.f, (float)(v - prev));
		}
		prev = v;
	}
	gm = 0; return -1e9f;
}

float Terrain::press(float x, float y, float r, float depth, float step, float churn_add, float ahead) {
	const float half = r * .95f;
	int g0 = (int)std::floor((x - half) / CELL), g1 = (int)std::floor((x + half) / CELL), gc = (int)std::floor(x / CELL);
	float at_centre = 0;
	for (int gx = g0; gx <= g1; gx++) {
		float dx = cx_of(gx) - x; if (std::fabs(dx) > half) continue;
		int gm; float top = column_top(gx, y, gm);
		if (top < -1e8f || !mat_deform(gm)) continue;
		auto it = ruts_.find(gx);
		if (it == ruts_.end()) it = ruts_.emplace(gx, Rut{top, top, 0}).first;
		Rut &rt = it->second;
		if (top > rt.base + .05f) { rt.base = top; }            // filled in or built up since: start over from here
		rt.churn = std::min(1.f, rt.churn + churn_add * (1.f - .6f * std::fabs(dx) / half));
		// the tyre's curve: the ground under its sides needn't go as deep as under its foot
		float lift = r - std::sqrt(std::max(0.f, r * r - dx * dx));
		if (dx * ahead > 0) lift *= .35f;   // the soft ground in front of a pushing tyre gives way to it, so it never climbs a wall of its own making
		float want = std::max(rt.base - depth + lift, top - step);
		if (want > top - .012f) { rt.top = top; if (gx == gc) at_centre = rt.base - top; continue; }
		// lower the soft cells of this column to `want`: each cell's density from its centre's height above or below
		// the new top (128 is the edge), never raised; firm ground (stone, gravel, ice) under the soft stops it there
		int gs = std::max(0, (int)std::floor((TOP - (top + CELL)) / CELL));
		for (int gy = gs; gy < std::min(ROWS, gs + 12); gy++) {
			int v = density_at(gx, gy), m = raw_mat(gx, gy);
			if (v >= 128 && !mat_deform(m)) break;
			float cy = cy_of(gy);
			if (cy < want - CELL) break;
			int dv = (int)std::lround(std::clamp(128.f + (want - cy) / CELL * 128.f, 0.f, 255.f));
			if (dv < v) set_density(gx, gy, dv);
		}
		rt.top = want;
		if (gx == gc) at_centre = rt.base - want;
	}
	return std::max(0.f, at_centre);
}

int Terrain::scoop(float x, float y_from, float cells) {
	int gx = (int)std::floor(x / CELL), gm;
	float top = column_top(gx, y_from, gm);
	if (top < -1e8f || !mat_deform(gm)) return 0;
	int gy = std::max(0, (int)std::floor((TOP - top) / CELL));
	float take = cells * 255.f;
	for (int k = 0; k < 3 && take > .5f && gy + k < ROWS; k++) {
		int v = density_at(gx, gy + k), m = raw_mat(gx, gy + k);
		if (v <= 0) continue;
		if (!mat_deform(m)) break;
		int nv = std::max(0, (int)std::lround(v - take)); take -= v - nv;
		set_density(gx, gy + k, nv);
	}
	auto it = ruts_.find(gx); if (it != ruts_.end()) it->second.top = std::min(it->second.top, top - cells * CELL);
	return gm;
}

void Terrain::deposit(float x, float y, float cells, int m) {
	int gx, gy; cell_of(x, y, gx, gy);
	// the first open (or part-open) cell at or above where it landed, climbing out of solid ground
	for (int k = 0; k < 6 && gy > 0 && density_at(gx, gy) >= 250; k++) gy--;
	float add = cells * 255.f;
	for (int k = 0; k < 3 && add > .5f && gy >= 0; k++, gy--) {
		int v = density_at(gx, gy);
		if (v >= 255) continue;
		int nv = std::min(255, (int)std::lround(v + add)); add -= nv - v;
		int rm = raw_mat(gx, gy);
		set_density(gx, gy, nv, (v < 128 || rm == AIR) ? m : -1);
	}
}

// blast craters and bullet pocks: a bowl pressed into the ground, measured from the ground as it was before anything
// hit it (the column's first-hit surface, kept with the ruts), so a second blast on the same spot doesn't dig deeper;
// it only makes the bowl whole. Stone takes it as well as soil, up to the blast's tier; the ground under the bowl
// stays (nothing is removed but what the bowl's shape takes). A blast inside the ground blows a pocket instead
static inline float clampf_t(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }
float Terrain::crater(float x, float y, float R, float depth, float tier, int *mat_out) {
	float removed = 0; int mat_main = 0;
	int gm0; int gxc = (int)std::floor(x / CELL);
	const float scan = y + std::max(R, 1.f);                                   // a bullet is a little way into the ground when it hits
	float top_c = column_top(gxc, scan, gm0);
	if (top_c < -1e8f || top_c < y - R * .9f) return 0;                        // in the air, well above the ground
	if (R >= .8f && top_c >= scan - .01f) { dig(x, y, R * .7f, 99.f, tier); return 0; }   // a blast deep inside the ground: a pocket
	// a blast above the ground makes a shallower bowl: full depth at ground level, fading to nothing a radius up
	depth *= clampf_t(1.f - std::max(0.f, y - top_c) / R, 0.f, 1.f);
	if (depth < .02f) return 0;
	flood_from(x);
	int g0 = (int)std::floor((x - R) / CELL), g1 = (int)std::floor((x + R) / CELL);
	for (int gx = g0; gx <= g1; gx++) {
		float dx = (cx_of(gx) - x) / R; if (std::fabs(dx) > 1.f) continue;
		int gm; float top = column_top(gx, scan, gm);
		if (top < -1e8f || gm == BEDROCK || mat_info(gm).hard > tier) continue;
		auto it = ruts_.find(gx);
		if (it == ruts_.end()) it = ruts_.emplace(gx, Rut{top, top, 0}).first;
		Rut &rt = it->second;
		if (top > rt.base + .05f) rt.base = top;
		float bowl = (1.f - dx * dx); bowl *= bowl;   // rounded rim: the walls ease out, so a wheel can climb out
		float want = rt.base - depth * bowl;
		if (want > top - .01f) continue;
		int gs = std::max(0, (int)std::floor((TOP - (top + CELL)) / CELL));
		for (int gy = gs; gy < std::min(ROWS, gs + 16); gy++) {
			int v = density_at(gx, gy), m = raw_mat(gx, gy);
			if (v >= 128 && (m == BEDROCK || mat_info(m).hard > tier)) break;
			float cy = cy_of(gy);
			if (cy < want - CELL) break;
			int dv = (int)std::lround(std::clamp(128.f + (want - cy) / CELL * 128.f, 0.f, 255.f));
			if (dv < v) { removed += (v - dv) / 255.f; if (v >= 128) mat_main = m; set_density(gx, gy, dv); }
		}
		rt.top = std::min(rt.top, want);
		rt.churn = std::min(1.f, rt.churn + .3f);   // blasted ground is loose
	}
	reveal(x, y, R + 1.f);
	if (mat_out) *mat_out = mat_main ? mat_main : gm0;
	return removed;   // cells of ground the bowl took (the sim throws them)
}

float Terrain::churn_at(float x) const {
	auto it = ruts_.find((int)std::floor(x / CELL)); return it == ruts_.end() ? 0.f : it->second.churn;
}
float Terrain::rut_depth(float x) const {
	auto it = ruts_.find((int)std::floor(x / CELL)); return it == ruts_.end() ? 0.f : std::max(0.f, it->second.base - it->second.top);
}

// how wet the ground is at x, 0..1: the wet climate, more near a lake (soft ground sinks deeper when wet)
float Terrain::wetness(float x) const {
	Climate c; climate(x, c);
	return (float)sat(c.wet * .7 + (c.mo - .45) * .6 + sat(1 - lake_dist(x, 30.f) / 30.f) * .6 + weather_wet_ * .8);
}

// ---------------- marching squares ----------------
// corners TL, TR, BR, BL (y down in cell space); edge k runs corner k -> k+1
struct MSCase { int n = 0; int item[8][2]; int nseg = 0; int seg[2][2]; };
static MSCase MS[16];
static const float CCX[4] = {0, 1, 1, 0}, CCY[4] = {0, 0, 1, 1};
static bool ms_ready = false;
static void ms_init() {
	if (ms_ready) return; ms_ready = true;
	for (int idx = 0; idx < 16; idx++) {
		int f[4] = {idx >> 3 & 1, idx >> 2 & 1, idx >> 1 & 1, idx & 1};
		MSCase &c = MS[idx];
		for (int k = 0; k < 4; k++) { int n = (k + 1) % 4; if (f[k]) { c.item[c.n][0] = 0; c.item[c.n][1] = k; c.n++; } if (f[k] != f[n]) { c.item[c.n][0] = 1; c.item[c.n][1] = k; c.n++; } }
		for (int k = 0; k < c.n; k++) { int n = (k + 1) % c.n; if (c.item[k][0] && c.item[n][0]) { c.seg[c.nseg][0] = c.item[k][1]; c.seg[c.nseg][1] = c.item[n][1]; c.nseg++; } }
	}
}
static inline void edge_pt(int k, const int v[4], float &ex, float &ey) {
	int n = (k + 1) % 4; float dv = (float)(v[n] - v[k]);
	float t = dv != 0 ? std::max(.02f, std::min(.98f, (128.f - v[k]) / dv)) : .5f;
	ex = CCX[k] + (CCX[n] - CCX[k]) * t; ey = CCY[k] + (CCY[n] - CCY[k]) * t;
}

void Terrain::build_body(Chunk &c) {
	ms_init();
	if (c.has_body && b2Body_IsValid(c.body)) b2DestroyBody(c.body);
	b2BodyDef bd = b2DefaultBodyDef(); bd.type = b2_staticBody;
	c.body = b2CreateBody(world_, &bd); c.has_body = true; c.body_dirty = false;
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = .9f; sd.userData = GROUND_TAG;
	int x0 = c.cx * CW;
	std::vector<int> sgrid; smooth_grid(x0, sgrid);
	auto S = [&](int i, int j) { return sgrid[(size_t)j * (CW + 1) + i]; };
	for (int j = 0; j < ROWS - 1; j++) for (int i = 0; i < CW; i++) {
		int gx = x0 + i, v[4] = {S(i, j), S(i + 1, j), S(i + 1, j + 1), S(i, j + 1)};
		int idx = ((v[0] >= 128) << 3) | ((v[1] >= 128) << 2) | ((v[2] >= 128) << 1) | (v[3] >= 128);
		if (idx == 0 || idx == 15) continue;
		float bx = cx_of(gx), by = cy_of(j);
		// grip of the ground here: from the first solid corner's material (mud and snow are slick, sand gives a little)
		const int cxy[4][2] = {{gx, j}, {gx + 1, j}, {gx + 1, j + 1}, {gx, j + 1}};
		int gm = DIRT; for (int k = 0; k < 4; k++) if (v[k] >= 128) { gm = raw_mat(cxy[k][0], cxy[k][1]); break; }
		sd.material.friction = mat_friction(gm);
		for (int s = 0; s < MS[idx].nseg; s++) {
			float ax, ay, ex, ey; edge_pt(MS[idx].seg[s][0], v, ax, ay); edge_pt(MS[idx].seg[s][1], v, ex, ey);
			b2Segment seg{{bx + ax * CELL, by - ay * CELL}, {bx + ex * CELL, by - ey * CELL}};
			if (std::hypot(seg.point1.x - seg.point2.x, seg.point1.y - seg.point2.y) < .01f) continue;
			b2CreateSegmentShape(c.body, &sd, &seg);
		}
	}
}

void Terrain::update_physics(const std::vector<float> &focus, int radius) {
	std::vector<int> need;
	for (float fx : focus) { int c0 = (int)std::floor(fx / (CW * CELL)); for (int k = -radius; k <= radius; k++) need.push_back(c0 + k); }
	for (int cx : need) { Chunk &c = chunk(cx); if (!c.has_body || c.body_dirty) build_body(c); }
	for (auto &kv : chunks_) {
		Chunk &c = kv.second;
		if (c.has_body && std::find(need.begin(), need.end(), c.cx) == need.end()) { b2DestroyBody(c.body); c.has_body = false; }
	}
	// forget far chunks nothing has changed: they regenerate the same from the seed if the rig comes back (dug or
	// built-on ones stay, the save game needs them); keeps memory flat however far the road goes
	if (++evict_tick_ % 240 == 0 && !focus.empty()) {
		std::vector<int> drop;
		for (auto &kv : chunks_) {
			const Chunk &c = kv.second;
			if (c.touched || c.has_body) continue;
			float cxm = (c.cx + .5f) * CW * CELL, best = 1e9f;
			for (float fx : focus) best = std::min(best, std::fabs(cxm - fx));
			if (best > EVICT_M) drop.push_back(kv.first);
		}
		for (int cx : drop) chunks_.erase(cx);
	}
}

std::vector<int> Terrain::dig(float x, float y, float r, float amount, float tier) {
	flood_from(x);
	std::vector<int> got(mat_count(), 0);
	int gx0, gy0, gx1, gy1; cell_of(x - r, y + r, gx0, gy0); cell_of(x + r, y - r, gx1, gy1);
	std::vector<std::pair<int, int>> removed;
	for (int gx = gx0; gx <= gx1; gx++) for (int gy = gy0; gy <= gy1; gy++) {
		int m = mat_at(gx, gy); if (!m) continue;
		float dx = cx_of(gx) - x, dy = cy_of(gy) - y; if (dx * dx + dy * dy > r * r) continue;
		float hd = mat_info(m).hard; if (hd > tier) continue;
		float &dmg = damage_[gx][gy]; dmg += amount;
		if (dmg >= (hd + 1) * 1.2f) { damage_[gx].erase(gy); set_density(gx, gy, 0); removed.push_back({gx, gy}); got[m]++; }
	}
	if (!removed.empty()) {
		for (auto &p : removed) { float d = std::hypot(cx_of(p.first) - x, cy_of(p.second) - y); set_density(p.first, p.second, std::min(density_at(p.first, p.second), (int)(127 * std::min(1.f, d / r)))); }
		float band = CELL * 1.6f;
		for (int gx = gx0 - 2; gx <= gx1 + 2; gx++) for (int gy = gy0 - 2; gy <= gy1 + 2; gy++) {
			int dv = density_at(gx, gy); if (dv < 128 || mat_at(gx, gy) == BEDROCK) continue;
			float d = std::hypot(cx_of(gx) - x, cy_of(gy) - y); if (d < r || d > r + band) continue;
			set_density(gx, gy, std::max(128, std::min(dv, (int)(128 + (d - r) / band * 127))));
		}
		reveal(x, y, r + 1.1f);
		settle(x, y + r + 2.f, r + 2.f, r + 4.f);   // loose sand, snow, mud and gravel above slump into the hole
	}
	return got;
}

void Terrain::place(float x, float y, float r, int m) {
	flood_from(x);
	int gx0, gy0, gx1, gy1; cell_of(x - r, y + r, gx0, gy0); cell_of(x + r, y - r, gx1, gy1);
	for (int gx = gx0; gx <= gx1; gx++) for (int gy = gy0; gy <= gy1; gy++) {
		float dx = cx_of(gx) - x, dy = cy_of(gy) - y; if (dx * dx + dy * dy > r * r) continue;
		if (!mat_at(gx, gy)) set_density(gx, gy, 255, m);
	}
}

void Terrain::reveal(float x, float y, float r) {
	if (!std::isfinite(x) || !std::isfinite(y) || !(r > 0) || r > 64) { fprintf(stderr, "REVEALBAD %f %f %f\n", x, y, r); return; }
	int gx0, gy0, gx1, gy1; cell_of(x - r, y + r, gx0, gy0); cell_of(x + r, y - r, gx1, gy1);
	for (int gx = gx0; gx <= gx1; gx++) {
		int cx = floordiv(gx, CW); Chunk &c = chunk(cx); bool any = false;
		float seen_above = surface_h(cx_of(gx)) - 1.3f;   // cells above this always show (cell_visible): no need to mark them
		for (int gy = std::max(0, gy0); gy <= std::min(ROWS - 1, gy1); gy++) {
			int k = gy * CW + (gx - cx * CW); if (c.rev[k] || cy_of(gy) > seen_above) continue;
			float dx = cx_of(gx) - x, dy = cy_of(gy) - y; if (dx * dx + dy * dy > r * r) continue;
			c.rev[k] = 1; any = true;
			if (cy_of(gy) < seen_above - 1.2f) c.touched = true;   // only real discoveries (well below the surface) go into the save
		}
		if (any) {
			c.visual_dirty = true; int local = gx - cx * CW;
			if (local <= 1) { auto it = chunks_.find(cx - 1); if (it != chunks_.end()) it->second.visual_dirty = true; }
			if (local >= CW - 2) { auto it = chunks_.find(cx + 1); if (it != chunks_.end()) it->second.visual_dirty = true; }
		}
	}
}

float Terrain::deepest_reveal(int cx) {
	Chunk &c = chunk(cx); float d = 0;
	for (int j = 0; j < ROWS; j++) for (int i = 0; i < CW; i++) if (c.rev[j * CW + i]) { int gx = cx * CW + i; d = std::max(d, surface_h(cx_of(gx)) - cy_of(j)); }
	return d;
}

bool Terrain::cell_visible(int gx, int gy) {
	int cx = floordiv(gx, CW); Chunk &c = chunk(cx);
	if (gy >= 0 && gy < ROWS && c.rev[gy * CW + (gx - cx * CW)]) return true;
	return cy_of(gy) > surface_h(cx_of(gx)) - 1.3f;
}

std::vector<int> Terrain::take_dirty_visuals() {
	std::vector<int> out;
	for (auto &kv : chunks_) if (kv.second.visual_dirty) { out.push_back(kv.first); }
	return out;
}

static inline bool v0_open(const Chunk &c, int i, int j) { return c.dens[j * CW + i] < 128; }
static inline uint32_t shade(uint32_t rgb, float k) {
	int r = (int)(((rgb >> 16) & 255) * k), g = (int)(((rgb >> 8) & 255) * k), b = (int)((rgb & 255) * k);
	return (uint32_t)(std::min(r, 255) << 24 | std::min(g, 255) << 16 | std::min(b, 255) << 8 | 255);
}

void Terrain::build_mesh(int cx, std::vector<float> &tri, std::vector<uint32_t> &col, std::vector<float> &lines, std::vector<uint8_t> &img) {
	ms_init();
	Chunk &c = chunk(cx); c.visual_dirty = false;
	int x0 = cx * CW;
	std::vector<int> sgrid; smooth_grid(x0, sgrid);
	auto S = [&](int i, int j) { return sgrid[(size_t)j * (CW + 1) + i]; };
	img.assign((size_t)CW * (ROWS - 1) * 4, 0);
	int pi = 0, pj = 0;
	auto pix = [&](uint32_t rgba) { size_t o = ((size_t)pj * CW + pi) * 4; img[o] = rgba >> 24; img[o + 1] = (rgba >> 16) & 255; img[o + 2] = (rgba >> 8) & 255; img[o + 3] = rgba & 255; };
	auto quad = [&](float x, float y, uint32_t rgba) { // x,y = top-left in world, size one cell
		float x1 = x + CELL, y1 = y - CELL;
		float v[12] = {x, y, x1, y, x1, y1, x, y, x1, y1, x, y1};
		tri.insert(tri.end(), v, v + 12); for (int i = 0; i < 6; i++) col.push_back(rgba);
	};
	for (int j = 0; j < ROWS - 1; j++) for (int i = 0; i < CW; i++) {
		pi = i; pj = j;
		int gx = x0 + i; float bx = cx_of(gx), by = cy_of(j);
		float surf = surface_h(bx);
		bool vis = cell_visible(gx, j) || cell_visible(gx + 1, j + 1) || by > surf - .6f;
		if (!vis && c.mat[j * CW + i] == AIR && v0_open(c, i, j)) continue;   // sky under a ledge
		if (!vis) { // unknown rock: plain strata colour, darkened, no ore and no caves
			int m = c.mat[j * CW + i];
			if (m == AIR || m >= ORE_BASE) m = surf - by < 4 ? DIRT : BASALT;
			pix(shade(mat_info(m).col[(int)(h2(gx, j, 3) * 3)], .68f));
			continue;
		}
		int v[4] = {S(i, j), S(i + 1, j), S(i + 1, j + 1), S(i, j + 1)};
		int idx = ((v[0] >= 128) << 3) | ((v[1] >= 128) << 2) | ((v[2] >= 128) << 1) | (v[3] >= 128);
		int om = c.mat[j * CW + i];
		// a tyre's rut is open sky over the pressed ground, not a trough with a far wall: no wall drawn above it (it read
		// as holes in the mud)
		// (only a rut at the land's top: a blast down in a tunnel or a cave leaves one on the tunnel floor, and the hole
		// around it is underground, with a far wall like any dug hole, not a window onto the sky)
		if (idx != 15) { auto rt = ruts_.find(gx); if (rt != ruts_.end() && rt->second.base > surf - 1.f && by > rt->second.top - CELL * 1.5f && by < rt->second.base + CELL) surf = by - 1.f; }
		if (by < surf - .1f && idx != 15 && mat_loose(om) && surf - by < 1.f) pix(shade(mat_info(om).col[(int)(h2(gx, j, 3) * 3)], .66f));   // a rut or slump: the trough's far wall, in shadow
		else if (by < surf - .1f && idx != 15 && om != AIR) {
			// a dug hole's far wall: the same ground it was cut from (its strata and colours carry on behind the hole),
			// in shadow that deepens with depth, with a scraped, speckled face so it reads as the wall of the dugout
			int wm = om >= ORE_BASE ? DIRT : om;
			float depth = std::min(1.f, (surf - by) / 30.f);
			// two layers that follow the hole as it grows: next to the cut edge, the hole's side walls (lit faces
			// receding inward); further in, the back wall in deeper shadow. Distance to the nearest solid ground, in
			// cells, picks the layer, so the side-wall band moves with the edges as the hole is dug wider
			int dmin = 5;
			for (int r = 1; r <= 4 && dmin == 5; r++)
				for (int d = 0; d < 8; d++) {
					static const int DX[8] = {1, -1, 0, 0, 1, 1, -1, -1}, DY[8] = {0, 0, 1, -1, 1, -1, 1, -1};
					if (mat_at(gx + DX[d] * r, j + DY[d] * r) != 0) { dmin = r; break; }
				}
			float face = dmin <= 4 ? (1.f - (dmin - 1) / 4.f) : 0.f;     // 1 right at the edge, 0 a metre in
			float k = .5f - depth * .26f + face * .22f;
			if (face > 0.f && dmin == 1) k += .06f;                       // the lip itself catches the light
			k += (h2(gx, j, 7) - .5f) * .10f;                        // speckle: grit and pebbles
			k -= ((gx + (j >> 1)) % 3 == 0 ? .05f : 0.f);             // faint diagonal scrapes from the digging
			pix(shade(mat_info(wm).col[(int)(h2(gx, j, 3) * 3)], std::max(.12f, k)));
		}
		if (!idx) continue;
		int ms[4] = {c.mat[0], 0, 0, 0}; // material: ore wins, then boulder, else first solid corner
		int mm = 0;
		int cxy[4][2] = {{gx, j}, {gx + 1, j}, {gx + 1, j + 1}, {gx, j + 1}};
		for (int k = 0; k < 4; k++) {
			if (v[k] < 128) continue;
			int ccx = floordiv(cxy[k][0], CW); Chunk &cc = chunk(ccx); int q = cy_of(cxy[k][1]) < -1e9 ? 0 : cc.mat[std::min(ROWS - 1, cxy[k][1]) * CW + (cxy[k][0] - ccx * CW)];
			if (!mm || q >= ORE_BASE || (q == BOULDER && mm < ORE_BASE)) mm = q;
		}
		(void)ms;
		if (!mm) mm = DIRT;
		const MatInfo &mi = mat_info(mm);
		bool stone = mm == SANDSTONE || mm == BOULDER || mm == BEDROCK || mm == GRAVEL || (mm < ORE_BASE && mi.hard >= 1.5f);
		int sh = stone ? (int)(std::max(0.0, std::min(.999, vn2(gx * .45, j * .45, mm) * 1.15 + h2(gx, j, 3) * .25 - .2)) * 3) : (int)(h2(gx, j, 3) * 3);
		uint32_t rgba = shade(mi.col[sh], 1.f);
		if (idx == 15) { pix(rgba); }
		else {
			float px[8], py[8]; int n = MS[idx].n;
			for (int k = 0; k < n; k++) {
				float ex, ey; if (MS[idx].item[k][0]) edge_pt(MS[idx].item[k][1], v, ex, ey); else { ex = CCX[MS[idx].item[k][1]]; ey = CCY[MS[idx].item[k][1]]; }
				px[k] = bx + ex * CELL; py[k] = by - ey * CELL;
			}
			for (int k = 1; k + 1 < n; k++) { float t[6] = {px[0], py[0], px[k], py[k], px[k + 1], py[k + 1]}; tri.insert(tri.end(), t, t + 6); col.push_back(rgba); col.push_back(rgba); col.push_back(rgba); }
			for (int s = 0; s < MS[idx].nseg; s++) {
				float ax, ay, ex, ey; edge_pt(MS[idx].seg[s][0], v, ax, ay); edge_pt(MS[idx].seg[s][1], v, ex, ey);
				float l[4] = {bx + ax * CELL, by - ay * CELL, bx + ex * CELL, by - ey * CELL}; lines.insert(lines.end(), l, l + 4);
			}
		}
		if (mm >= ORE_BASE && h2(gx, j, 5) < .35) { // ore sparkle
			uint32_t sp = mi.item == "coal" ? shade(0x5a5550, 1) : mi.item == "crystal" ? shade(0xe8d0ff, 1) : shade(0xfff0c8, .9f);
			float sx = bx + CELL * .3f, sy = by - CELL * .3f, s = CELL * .25f;
			float t[12] = {sx, sy, sx + s, sy, sx + s, sy - s, sx, sy, sx + s, sy - s, sx, sy - s}; tri.insert(tri.end(), t, t + 12); for (int q = 0; q < 6; q++) col.push_back(sp);
		}
	}
	// burned ground: a wildfire chars the top of the ground it ran over, so the ground's own top layer turns black
	// (darkest at the top, fading out ~60 cm down), in the cells and the smooth edge alike
	if (!scorch_.empty()) {
		const float D = .6f;
		auto charred = [&](uint32_t rgba, float k) -> uint32_t {
			auto ch = [&](int sh) { float v = (float)((rgba >> sh) & 255); float t = sh == 24 ? 26.f : sh == 16 ? 22.f : 19.f; return (uint32_t)std::lround(v + (t - v) * k); };
			return (ch(24) << 24) | (ch(16) << 16) | (ch(8) << 8) | (rgba & 255);
		};
		auto amount = [&](float x, float y) -> float {
			if (!scorched(x)) return 0.f;
			float d = surface_h(x) - y;
			return d < -.3f || d > D ? 0.f : .95f * (1.f - std::max(0.f, d) / D * .55f);
		};
		for (int j = 0; j < ROWS - 1; j++) for (int i = 0; i < CW; i++) {
			size_t o = ((size_t)j * CW + i) * 4; if (img[o + 3] == 0) continue;
			float k = amount(cx_of(x0 + i) + CELL * .5f, cy_of(j) - CELL * .5f); if (k <= 0) continue;
			uint32_t v = ((uint32_t)img[o] << 24) | ((uint32_t)img[o + 1] << 16) | ((uint32_t)img[o + 2] << 8) | img[o + 3];
			v = charred(v, k); img[o] = v >> 24; img[o + 1] = (v >> 16) & 255; img[o + 2] = (v >> 8) & 255;
		}
		for (size_t q = 0; q < col.size() && q * 2 + 1 < tri.size(); q++) {
			float k = amount(tri[q * 2], tri[q * 2 + 1]); if (k > 0) col[q] = charred(col[q], k);
		}
	}
}

void Terrain::scorch(float x0, float x1) {
	if (!(x1 > x0)) return;
	for (auto &r : scorch_) if (x0 <= r.second + .5f && x1 >= r.first - .5f) {   // grows an existing burn
		float n0 = std::min(r.first, x0), n1 = std::max(r.second, x1);
		if (n0 >= r.first && n1 <= r.second) return;
		auto dirty = [&](float a, float b) { if (!(b > a)) return; for (int cx = (int)std::floor(a / (CW * CELL)); cx <= (int)std::floor(b / (CW * CELL)); cx++) { auto it = chunks_.find(cx); if (it != chunks_.end()) it->second.visual_dirty = true; } };
		dirty(n0, r.first); dirty(r.second, n1);   // only the chunks the burn grew into redraw
		r.first = n0; r.second = n1; return;
	}
	scorch_.push_back({x0, x1});
	for (int cx = (int)std::floor(x0 / (CW * CELL)); cx <= (int)std::floor(x1 / (CW * CELL)); cx++) { auto it = chunks_.find(cx); if (it != chunks_.end()) it->second.visual_dirty = true; }
}
bool Terrain::scorched(float x) const { for (auto &r : scorch_) if (x >= r.first && x <= r.second) return true; return false; }

} // namespace iron
