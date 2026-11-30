// IRONROAD sim core: procedural, destructible terrain (density grid + marching squares).
// Ported from the browser prototype; deterministic for a given seed.
#pragma once
#include <string>
#include <cstdint>
#include <unordered_map>
#include <vector>
#include <cmath>
#include "box2d/box2d.h"

namespace iron {

constexpr float CELL = 0.25f;   // metres per cell
constexpr int CW = 32;          // cells per chunk (x)
constexpr int ROWS = 320;       // cells per chunk (y), top row at y = TOP
constexpr float TOP = 24.0f;

enum Mat : uint8_t { AIR = 0, TOPSOIL = 1, DIRT = 2, SAND = 3, IRONSTONE = 4, BASALT = 5, BEDROCK = 6, DEEP = 7, BOULDER = 8,
	COAL = 10, COPPER = 11, IRON = 12, GOLD = 13, CRYSTAL = 14 };

// materials: ids 1-9 are the rock layers (yield dirt or stone); ids from ORE_BASE are catalog resources,
// registered at runtime from the content database (see set_ore_table)
struct MatInfo { std::string name; float hard; uint32_t col[3]; std::string item; };
constexpr int ORE_BASE = 10;
const MatInfo &mat_info(int m);
int mat_count();
// Earth biomes, as bits for ore tables
enum Biome { B_GRASSLAND, B_FOREST, B_JUNGLE, B_DESERT, B_SALT_FLATS, B_TUNDRA, B_MOUNTAINS, B_VOLCANIC, B_OCEAN_SHELF, B_DEEP_CRUST, B_WRECK_FIELDS, B_COUNT };
struct OreDef { int mat; float dmin, dmax; uint32_t biomes; float thresh, scale; int seed; };

struct Chunk {
	int cx = 0;
	std::vector<uint8_t> mat, dens, rev;
	b2BodyId body = b2_nullBodyId;
	bool has_body = false;
	bool visual_dirty = true;
	bool body_dirty = false;
	bool touched = false; // dug, filled or revealed by play: these chunks go into save games
};

class Terrain {
public:
	void init(b2WorldId world, int seed);
	void clear();
	float surface_h(float x) const;          // ground height (metres) at x
	int zone_of(float x) const;              // 0 plains, 1 rolling, 2 rock garden, 3 badlands
	Chunk &chunk(int cx);
	int mat_at(int gx, int gy);              // 0 if empty
	int density_at(int gx, int gy);
	bool solid_at(float x, float y);
	void cell_of(float x, float y, int &gx, int &gy) const { gx = (int)std::floor(x / CELL); gy = (int)std::floor((TOP - y) / CELL); }
	static float cx_of(int gx) { return (gx + 0.5f) * CELL; }
	static float cy_of(int gy) { return TOP - (gy + 0.5f) * CELL; }

	// keep collision bodies for chunks within `radius` chunks of each focus x; rebuild dirty ones
	void update_physics(const std::vector<float> &focus_x, int radius);
	// dig a smooth round hole; returns material counts removed (index = Mat)
	std::vector<int> dig(float x, float y, float r, float amount, float tier);
	void place(float x, float y, float r, int m);
	void reveal(float x, float y, float r);
	bool cell_visible(int gx, int gy);
	// terrain director: ridge walls of height H starting at x; hidden caverns carved into the rock
	void add_gate(float x, float H);
	void add_cavity(float x, float cy, float rx, float ry);
	float base_surface(float x) const { return raw_surface(x); }
	int biome_of(float x) const;          // main biome at x
	bool wreck_field(float x) const;      // overlay band rich in scrap
	void set_ores(const std::vector<OreDef> &ores) { ores_ = ores; }
	// save games: raw cell data (material, density, reveal) of the chunks play has changed
	std::vector<int> touched_chunks() const;
	bool has_chunk(int cx) const { return chunks_.count(cx) > 0; }
	void ensure_chunk(int cx) { chunk(cx); }
	void chunk_bytes(int cx, std::vector<uint8_t> &out);
	void load_chunk_bytes(int cx, const uint8_t *data, size_t n);
	float deepest_reveal(int cx); // debug: max depth below surface of any revealed cell in a chunk

	// visual mesh for one chunk: triangles (vertex + color per vertex) and outline segments
	// visual for one chunk: a CW x (ROWS-1) RGBA image of whole cells (pixel (i,j) spans from cell centre (x0+i, j) to
	// (x0+i+1, j+1)), plus triangles for the smooth marching-squares boundary cells and ore sparkles, and outline segments
	void build_mesh(int cx, std::vector<float> &tri_xy, std::vector<uint32_t> &tri_rgba, std::vector<float> &line_xy, std::vector<uint8_t> &img);
	std::vector<int> take_dirty_visuals();

private:
	void gen_chunk(Chunk &c);
	struct Column;   // per-column values shared by every cell in it (surface, biome mask, nearby rocks)
	void gen_cell(int gx, int gy, uint8_t &m, uint8_t &d) const;
	void gen_cell_col(const Column &col, int gy, uint8_t &m, uint8_t &d) const;
	void make_column(int gx, Column &col) const;
	void set_density(int gx, int gy, int v, int m = -1);
	void build_body(Chunk &c);
	void mark(int gx);
	float raw_surface(float x) const;
	int layer_mat(float x, float y, float d) const;
	int layer_mat_mask(float x, float y, float d, uint32_t here) const;

	b2WorldId world_{};
	int seed_ = 1;
	std::unordered_map<int, Chunk> chunks_;
	std::unordered_map<int, std::unordered_map<int, float>> damage_; // gx -> gy -> accumulated dig damage
	mutable std::unordered_map<int64_t, float> hcache_;
	struct Gate { float x, H; };
	struct Cavity { float x, cy, rx, ry; };
	std::vector<Gate> gates_;
	std::vector<OreDef> ores_;
	std::vector<Cavity> cavities_;
	float gate_offset(float x) const;
	void regen_range(float x0, float x1);
};

// deterministic value noise (same as prototype)
double h1(double i, double s);
double h2(double i, double j, double s);
double vn1(double x, double s);
double vn2(double x, double y, double s);
double fbm1(double x, double s, int oct = 4);

} // namespace iron
