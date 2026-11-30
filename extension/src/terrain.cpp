#include <cstdio>
#include "terrain.h"
#include <algorithm>

namespace iron {

static inline double fract(double v) { return v - std::floor(v); }
static inline double sm(double t) { return t * t * (3 - 2 * t); }
static inline double lerp(double a, double b, double t) { return a + (b - a) * t; }
static inline double clampd(double v, double a, double b) { return v < a ? a : (v > b ? b : v); }

double h1(double i, double s) { return fract(std::sin(i * 127.1 + s * 311.7) * 43758.5453); }
double h2(double i, double j, double s) { return fract(std::sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453); }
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
		{"", 0, {0, 0, 0}, ""},
	};
	return M;
}
const MatInfo &mat_info(int m) { auto &M = mats(); return M[(m >= 0 && m < (int)M.size()) ? m : 0]; }
int mat_count() { return (int)mats().size(); }
int register_mat(const MatInfo &mi) {
	auto &M = mats();
	for (size_t i = ORE_BASE; i < M.size(); i++) if (M[i].item == mi.item) { M[i] = mi; return (int)i; }
	M.push_back(mi); return (int)M.size() - 1;
}

// ---------------- surface: zones blend along the road ----------------
static void zone_w(double x, double w[4]) {
	double s = vn1(x * .0042 + .3, 41), C[4] = {.15, .4, .63, .87}, t = 0;
	for (int i = 0; i < 4; i++) { w[i] = std::max(0.0, 1 - std::fabs(s - C[i]) / .2); t += w[i]; }
	if (t <= 0) t = 1;
	double f = clampd((x - 150) / 80, 0, 1);
	for (int i = 0; i < 4; i++) w[i] = lerp(i == 0 ? 1 : 0, w[i] / t, f);
}

int Terrain::zone_of(float x) const { double w[4]; zone_w(x, w); return (int)(std::max_element(w, w + 4) - w); }
// each terrain zone hosts one or two Earth biomes; a slow second noise picks between them
int Terrain::biome_of(float x) const {
	int z = zone_of(x); double h = vn1(x * .0025, 77);
	switch (z) {
		case 0: return h < .55 ? B_GRASSLAND : B_JUNGLE;
		case 1: return h < .78 ? B_FOREST : B_TUNDRA;
		case 2: return h < .7 ? B_MOUNTAINS : B_VOLCANIC;
		default: return h < .75 ? B_DESERT : B_SALT_FLATS;
	}
}
bool Terrain::wreck_field(float x) const { return vn1(x * .006, 91) > .74; }

float Terrain::raw_surface(float xf) const {
	double x = xf, xw = x + (fbm1(x * .008, 7, 3) - .5) * 70, W[4]; zone_w(x, W);
	double macro = (fbm1(xw * .0045, 1, 4) - .5) * 46 * (.35 * W[0] + .8 * W[1] + .7 * W[2] + W[3]) + (fbm1(xw * .0012, 11, 2) - .5) * 30;
	double plains = (fbm1(x * .02, 2, 2) - .5) * 1.4;
	double rolling = (fbm1(xw * .035, 3, 3) - .5) * 10 + (fbm1(x * .11, 12, 2) - .5) * .8;
	double ramp = clampd((x - 150) / 1800, 0, 1), ledge = .4 + .4 * ramp;
	double ridged = 1 - std::fabs(2 * fbm1(x * .21, 4, 3) - 1), t = fbm1(x * .07, 5, 2) * 7, fr = t - std::floor(t);
	double rock = (std::floor(t) + sm(clampd((fr - .72) / .28, 0, 1)) - 3.5) * ledge + ridged * (.6 + .6 * ramp) + (fbm1(x * .9, 9, 2) - .5) * .3;
	double step = 1 + 1.7 * ramp, tw = .4 - .2 * ramp, tb = fbm1(xw * .022, 6, 3) * 8, fb = tb - std::floor(tb);
	double bad = (std::floor(tb) + sm(clampd((fb - (1 - tw)) / tw, 0, 1)) - 4) * step + (fbm1(x * .15, 13, 2) - .5) * .6;
	double h = macro + W[0] * plains + W[1] * rolling + W[2] * rock + W[3] * bad;
	double f = clampd((std::fabs(x) - 12) / 30, 0, 1);
	return (float)lerp(2, h, sm(f));
}

float Terrain::surface_h(float x) const {
	int64_t key = (int64_t)std::llround(x * 512.0);
	auto it = hcache_.find(key);
	if (it != hcache_.end()) return it->second;
	float h = raw_surface(x) + gate_offset(x);
	if (hcache_.size() > 400000) hcache_.clear();
	hcache_[key] = h;
	return h;
}

// a gate ramps up over 3.5 m, holds its height for 36 m, then eases back down over 34 m (prototype shape)
float Terrain::gate_offset(float x) const {
	float o = 0;
	for (const Gate &g : gates_) {
		float d = x - g.x; if (d < -3.5f || d > 70) continue;
		if (d < 0) o += g.H * (float)sm((d + 3.5) / 3.5); else if (d < 36) o += g.H; else o += g.H * (1 - (float)sm((d - 36) / 34));
	}
	return o;
}
void Terrain::regen_range(float x0, float x1) {
	hcache_.clear();
	int c0 = (int)std::floor(x0 / (CW * CELL)) - 1, c1 = (int)std::floor(x1 / (CW * CELL)) + 1;
	for (int cx = c0; cx <= c1; cx++) {
		auto it = chunks_.find(cx); if (it == chunks_.end()) continue;
		Chunk &c = it->second; std::vector<uint8_t> rev = c.rev; gen_chunk(c); c.rev = rev; c.visual_dirty = true; c.body_dirty = true;
	}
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
}
void Terrain::add_gate(float x, float H) { gates_.push_back({x, H}); regen_range(x - 4, x + 71); }
void Terrain::add_cavity(float x, float cy, float rx, float ry) { cavities_.push_back({x, cy, rx, ry}); regen_range(x - rx * 1.3f, x + rx * 1.3f); }

struct Rock { double x, y, r, sq, seed; };
static bool boulder_at(const Terrain &T, long b, Rock &out) {
	double W[4]; zone_w((b + .5) * 5, W);
	double rp = .45 + .55 * clampd(((b + .5) * 5 - 150) / 1500, 0, 1);
	if (h1(b, 77) > (.08 + .55 * W[2] + .18 * W[3] + .06 * W[1]) * rp) return false;
	double bx = (b + .15 + h1(b, 78) * .7) * 5; if (std::fabs(bx) < 14) return false;
	double r = .35 + h1(b, 79) * .6;
	out = {bx, T.surface_h(bx) - r * (.35 + h1(b, 80) * .3), r, .8 + h1(b, 81) * .35, (double)b};
	return true;
}
static bool rocklet_at(const Terrain &T, long b, Rock &out) {
	double W[4]; zone_w((b + .5) * 2, W);
	double rp = .45 + .55 * clampd(((b + .5) * 2 - 150) / 1500, 0, 1);
	if (h1(b, 177) > .75 * W[2] * rp) return false;
	double bx = (b + .2 + h1(b, 178) * .6) * 2; if (std::fabs(bx) < 14) return false;
	double r = .22 + h1(b, 179) * .35;
	out = {bx, T.surface_h(bx) - r * (.3 + h1(b, 180) * .3), r, .75 + h1(b, 181) * .5, b + .5};
	return true;
}

int Terrain::layer_mat(float xf, float yf, float d) const {
	uint32_t here = 0;
	if (!ores_.empty()) { here = 1u << biome_of(xf); if (wreck_field(xf)) here |= 1u << B_WRECK_FIELDS; }
	return layer_mat_mask(xf, yf, d, here);
}
int Terrain::layer_mat_mask(float xf, float yf, float d, uint32_t here) const {
	double x = xf, y = yf;
	if (!ores_.empty()) {
		for (const OreDef &o : ores_) {
			if (d < o.dmin || d > o.dmax || !(o.biomes & here)) continue;
			if (vn2(x * o.scale, y * o.scale * 1.9, o.seed) > o.thresh) return o.mat;
		}
	}
	if (d > 2 && d < 16 && vn2(x * .5, y * .7, 31) > .87) return BOULDER;
	double dd = d + (vn2(x * .3, y * .3, 9) - .5) * 2;
	if (dd < .5) return TOPSOIL; if (dd < 3.5) return DIRT; if (dd < 9) return SAND; if (dd < 18) return IRONSTONE; if (dd < 34) return BASALT; return DEEP;
}

struct Terrain::Column { float x, hs; uint32_t here; Rock rocks[6]; int nrocks; };

void Terrain::make_column(int gx, Column &col) const {
	col.x = cx_of(gx); col.hs = surface_h(col.x); col.here = 0;
	if (!ores_.empty()) { col.here = 1u << biome_of(col.x); if (wreck_field(col.x)) col.here |= 1u << B_WRECK_FIELDS; }
	col.nrocks = 0; Rock B;
	long b0 = (long)std::floor(col.x / 5);
	for (long b = b0 - 1; b <= b0 + 1; b++) if (boulder_at(*this, b, B)) col.rocks[col.nrocks++] = B;
	long c0 = (long)std::floor(col.x / 2);
	for (long b = c0 - 1; b <= c0 + 1; b++) if (rocklet_at(*this, b, B)) col.rocks[col.nrocks++] = B;
}

void Terrain::gen_cell(int gx, int gy, uint8_t &m, uint8_t &dn) const { Column col; make_column(gx, col); gen_cell_col(col, gy, m, dn); }

void Terrain::gen_cell_col(const Column &col, int gy, uint8_t &m, uint8_t &dn) const {
	if (gy >= ROWS - 2) { m = BEDROCK; dn = 255; return; }
	float x = col.x, y = cy_of(gy), hs = col.hs, d = hs - y;
	double dens = clampd(128 + d / CELL * 128, 0, 255);
	if (d < -1.5f && col.nrocks == 0 && cavities_.empty()) { m = AIR; dn = 0; return; } // open sky: nothing to compute
	int mat = layer_mat_mask(x, y, std::max(d, 0.f), col.here);
	if (d > 5) { double n = vn2(x * .09, y * .15, 5) * .62 + vn2(x * .27, y * .33, 6) * .38; dens = std::min(dens, clampd(128 - (n - .66) * 2600, 0, 255)); }
	for (int k = 0; k < col.nrocks; k++) {
		const Rock &B = col.rocks[k];
		double dx = (x - B.x) / B.sq, dy = (y - B.y) * B.sq;
		if (std::fabs(dy) > B.r * 2 + .6 || std::fabs(dx) > B.r * 2 + .6) continue; // far from this rock
		double dist = std::hypot(dx, dy) + (vn2(std::atan2(dy, dx) * 2 + B.seed, B.seed, 5) - .5) * .25;
		double bd = clampd(128 + (B.r - dist) / CELL * 128, 0, 255);
		if (bd > dens || (bd >= 128 && d > 0)) { if (bd >= dens) dens = bd; if (bd >= 128) mat = BOULDER; }
	}
	for (const Cavity &cv : cavities_) {
		double dx = (x - cv.x) / cv.rx, dy = (y - cv.cy) / cv.ry, q = dx * dx + dy * dy;
		if (q < 1.4) dens = std::min(dens, clampd(128 - (1 - q) * 700, 0, 255));
	}
	m = (uint8_t)mat; dn = (uint8_t)std::lround(dens);
}

void Terrain::init(b2WorldId world, int seed) { world_ = world; seed_ = seed; clear(); }
void Terrain::clear() {
	for (auto &kv : chunks_) if (kv.second.has_body && b2Body_IsValid(kv.second.body)) b2DestroyBody(kv.second.body);
	chunks_.clear(); damage_.clear(); gates_.clear(); cavities_.clear(); hcache_.clear();
}

void Terrain::gen_chunk(Chunk &c) {
	c.mat.assign(CW * ROWS, 0); c.dens.assign(CW * ROWS, 0); c.rev.assign(CW * ROWS, 0);
	for (int i = 0; i < CW; i++)
		{ Column col; make_column(c.cx * CW + i, col); for (int j = 0; j < ROWS; j++) gen_cell_col(col, j, c.mat[j * CW + i], c.dens[j * CW + i]); }
}

Chunk &Terrain::chunk(int cx) {
	auto it = chunks_.find(cx);
	if (it != chunks_.end()) return it->second;
	Chunk &c = chunks_[cx]; c.cx = cx; gen_chunk(c); return c;
}

static inline int floordiv(int a, int b) { return (int)std::floor((double)a / b); }
int Terrain::density_at(int gx, int gy) { if (gy < 0) return 0; if (gy >= ROWS) return 255; int cx = floordiv(gx, CW); return chunk(cx).dens[gy * CW + (gx - cx * CW)]; }
int Terrain::mat_at(int gx, int gy) { if (gy < 0) return 0; if (gy >= ROWS) return BEDROCK; int cx = floordiv(gx, CW); Chunk &c = chunk(cx); int k = gy * CW + (gx - cx * CW); return c.dens[k] >= 128 ? c.mat[k] : 0; }
bool Terrain::solid_at(float x, float y) { int gx, gy; cell_of(x, y, gx, gy); return mat_at(gx, gy) != 0; }

void Terrain::mark(int gx) {
	int cx = floordiv(gx, CW);
	Chunk &c = chunk(cx); c.visual_dirty = true; c.body_dirty = true;
	if (gx - cx * CW == 0) { auto it = chunks_.find(cx - 1); if (it != chunks_.end()) { it->second.visual_dirty = true; it->second.body_dirty = true; } }
}

void Terrain::set_density(int gx, int gy, int v, int m) {
	if (gy < 0 || gy >= ROWS) return;
	int cx = floordiv(gx, CW); Chunk &c = chunk(cx); int k = gy * CW + (gx - cx * CW);
	v = std::max(0, std::min(255, v));
	if (c.dens[k] == v && (m < 0 || c.mat[k] == m)) return;
	c.dens[k] = (uint8_t)v; if (m > 0) c.mat[k] = (uint8_t)m; c.touched = true; mark(gx);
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
	b2ShapeDef sd = b2DefaultShapeDef(); sd.material.friction = .9f;
	int x0 = c.cx * CW;
	for (int j = 0; j < ROWS - 1; j++) for (int i = 0; i < CW; i++) {
		int gx = x0 + i, v[4] = {density_at(gx, j), density_at(gx + 1, j), density_at(gx + 1, j + 1), density_at(gx, j + 1)};
		int idx = ((v[0] >= 128) << 3) | ((v[1] >= 128) << 2) | ((v[2] >= 128) << 1) | (v[3] >= 128);
		if (idx == 0 || idx == 15) continue;
		float bx = cx_of(gx), by = cy_of(j);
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
}

std::vector<int> Terrain::dig(float x, float y, float r, float amount, float tier) {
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
	}
	return got;
}

void Terrain::place(float x, float y, float r, int m) {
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
		for (int gy = std::max(0, gy0); gy <= std::min(ROWS - 1, gy1); gy++) {
			int k = gy * CW + (gx - cx * CW); if (c.rev[k]) continue;
			float dx = cx_of(gx) - x, dy = cy_of(gy) - y; if (dx * dx + dy * dy > r * r) continue;
			c.rev[k] = 1; any = true; c.touched = true;
		}
		if (any) { c.visual_dirty = true; if (gx - cx * CW == 0) { auto it = chunks_.find(cx - 1); if (it != chunks_.end()) it->second.visual_dirty = true; } }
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

static inline uint32_t shade(uint32_t rgb, float k) {
	int r = (int)(((rgb >> 16) & 255) * k), g = (int)(((rgb >> 8) & 255) * k), b = (int)((rgb & 255) * k);
	return (uint32_t)(std::min(r, 255) << 24 | std::min(g, 255) << 16 | std::min(b, 255) << 8 | 255);
}

void Terrain::build_mesh(int cx, std::vector<float> &tri, std::vector<uint32_t> &col, std::vector<float> &lines, std::vector<uint8_t> &img) {
	ms_init();
	Chunk &c = chunk(cx); c.visual_dirty = false;
	int x0 = cx * CW;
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
		if (!vis) { // unknown rock: plain strata colour, darkened, no ore and no caves
			float d = surf - by, dd = d + (float)(vn2(bx * .3, by * .3, 9) - .5) * 2;
			int m = dd < .5 ? TOPSOIL : dd < 3.5 ? DIRT : dd < 9 ? SAND : dd < 18 ? IRONSTONE : dd < 34 ? BASALT : DEEP;
			pix(shade(mat_info(m).col[(int)(h2(gx, j, 3) * 3)], .68f));
			continue;
		}
		int v[4] = {density_at(gx, j), density_at(gx + 1, j), density_at(gx + 1, j + 1), density_at(gx, j + 1)};
		int idx = ((v[0] >= 128) << 3) | ((v[1] >= 128) << 2) | ((v[2] >= 128) << 1) | (v[3] >= 128);
		if (by < surf - .1f && idx != 15) { float depth = std::min(1.f, (surf - by) / 40.f); pix(shade(0x3d2a1d, 1.f - depth * .7f)); }
		if (!idx) continue;
		int ms[4] = {c.mat[0], 0, 0, 0}; // material: ore wins, then boulder, else first solid corner
		int mm = 0;
		int cxy[4][2] = {{gx, j}, {gx + 1, j}, {gx + 1, j + 1}, {gx, j + 1}};
		for (int k = 0; k < 4; k++) {
			if (v[k] < 128) continue;
			int ccx = floordiv(cxy[k][0], CW); Chunk &cc = chunk(ccx); int q = cy_of(cxy[k][1]) < -1e9 ? 0 : cc.mat[std::min(ROWS - 1, cxy[k][1]) * CW + (cxy[k][0] - ccx * CW)];
			if (!mm || q >= 10 || (q == BOULDER && mm < 10)) mm = q;
		}
		(void)ms;
		if (!mm) mm = DIRT;
		const MatInfo &mi = mat_info(mm);
		bool stone = mm == SAND || mm == IRONSTONE || mm == BASALT || mm == DEEP || mm == BOULDER || mm == BEDROCK;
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
		if (mm >= 10 && h2(gx, j, 5) < .35) { // ore sparkle
			uint32_t sp = mm == COAL ? shade(0x5a5550, 1) : mm == CRYSTAL ? shade(0xe8d0ff, 1) : shade(0xfff0c8, .9f);
			float sx = bx + CELL * .3f, sy = by - CELL * .3f, s = CELL * .25f;
			float t[12] = {sx, sy, sx + s, sy, sx + s, sy - s, sx, sy, sx + s, sy - s, sx, sy - s}; tri.insert(tri.end(), t, t + 12); for (int q = 0; q < 6; q++) col.push_back(sp);
		}
	}
}

} // namespace iron
