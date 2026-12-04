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

enum Mat : uint8_t { AIR = 0, TOPSOIL = 1, DIRT = 2, SANDSTONE = 3, IRONSTONE = 4, BASALT = 5, BEDROCK = 6, DEEP = 7, BOULDER = 8,
	MUD = 9, SAND = 10, SNOW = 11, CLAY = 12, GRAVEL = 13, LIMESTONE = 14, GRANITE = 15, SHALE = 16, TUFF = 17, SALT = 18, PERMAFROST = 19, ICE = 20, TAR = 21 };

// materials: ids below ORE_BASE are the generated ground layers (yield dirt, sand, clay or stone); ids from ORE_BASE are catalog resources,
// registered at runtime from the content database (see set_ore_table)
struct MatInfo { std::string name; float hard; uint32_t col[3]; std::string item; };
constexpr int ORE_BASE = 24;
bool mat_loose(int m);       // sand, snow, mud, gravel: slump into holes, take ruts
float mat_friction(int m);   // tyre grip on this ground
const MatInfo &mat_info(int m);
int mat_count();
// Earth biomes, as bits for ore tables
enum Biome { B_GRASSLAND, B_FOREST, B_JUNGLE, B_DESERT, B_SALT_FLATS, B_TUNDRA, B_MOUNTAINS, B_VOLCANIC, B_OCEAN_SHELF, B_DEEP_CRUST, B_WRECK_FIELDS, B_HIGHWAY, B_TOWN, B_RUINS, B_COUNT };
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
	// shape userData on the ground's own segments (parts use 1.., raiders negative ids): the sim tells real ground from props by it
	static inline void *const GROUND_TAG = (void *)(intptr_t)0x47524E44;
	void init(b2WorldId world, int seed);
	void clear();
	float surface_h(float x) const;          // ground height (metres) at x
	int zone_of(float x) const;              // 0 plains, 1 rolling, 2 mountain, 3 badlands
	Chunk &chunk(int cx);
	int mat_at(int gx, int gy);              // 0 if empty
	int raw_mat(int gx, int gy);             // the cell's material even where it is open (caves, dug holes)
	int mat_at_point(float x, float y);
	// soft ground: loose cells in the box fall into open cells below (after digging)
	void settle(float x, float y, float rx, float ry);
	// ruts (MudRunner-style soft ground): a loaded tyre presses the soft cells under it down, cell densities and all, so
	// the ground itself takes the rut and keeps it. depth: how far below the column's first-pressed surface the tyre's
	// foot should end up (the caller works it out from the ground, its wetness, the load, the tyre and the spin);
	// step: the most it lowers any column this call. Each press churns the ground, and churned ground is softer and
	// slicker next time over. Returns the rut depth under the tyre's centre now
	float press(float x, float y, float r, float depth, float step, float churn_add, float ahead = 0);   // ahead: -1/+1, the way the tyre pushes (its front gives way, bulldozed flatter)
	// thrown mud: scoop takes `cells` (a fraction of a cell) of soft ground off the top of the column at x, at or below
	// y_from, and returns its material (0 where the top isn't soft); deposit puts it back where a clod lands
	int scoop(float x, float y_from, float cells);
	void deposit(float x, float y, float cells, int m);
	float crater(float x, float y, float R, float depth, float tier, int *mat_out = nullptr);   // a blast's bowl or a bullet's pock (see terrain.cpp)
	float churn_at(float x) const;           // 0..1: how churned up the ground at x is
	float rut_depth(float x) const;          // how far the ground at x has been pressed down (m)
	static bool mat_deform(int m);
	float column_top_at(int gx, float y_from, int &gm) { return column_top(gx, y_from, gm); }           // mud, sand, snow and soil take ruts
	void clear_ruts() { ruts_.clear(); }
	// burned ground (wildfires): the top layer of the ground between x0 and x1 is drawn charred
	void scorch(float x0, float x1);
	bool scorched(float x) const;
	std::vector<std::pair<float, float>> scorch_;
	float wetness(float x) const;            // 0..1: how wet the ground is (tyres sink deeper in wet ground)
	float weather_wet_ = 0;                  // 0..1: how soaked the ground is by rain (main sets it from the weather)
	float hfield(float x) const;             // the generated height field (before overhang warp)
	int density_at(int gx, int gy);
	int sdensity_at(int gx, int gy);      // smoothed, for tracing the ground's edge
	void smooth_grid(int x0, std::vector<int> &sd);   // a chunk's smoothed corner densities, in one pass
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
	// a graded road (a fork's old highway): between x0 and x1 the ground is smoothed toward its own running average,
	// cuts and fills easing in over the ends; lakes are left as they are
	void add_grade(float x0, float x1);
	void clear_grades();
	float grade_at(float x) const;        // 0..1: how graded the ground at x is
	float base_surface(float x) const { return raw_surface(x); }
	int biome_of(float x) const;          // main biome at x
	// lakes: smooth basins carved into the ground with a flat water surface; deterministic per seed
	// x0..x1 is the carved basin; fx0..fx1 the water's reach, wider once digging opens channels below the water line
	struct Lake { bool ok = false, frozen = false; float x0 = 0, x1 = 0, xc = 0, w = 0, depth = 0, level = 0, r0 = 0, r1 = 0, fx0 = 0, fx1 = 0; int rev = 0; };
	static constexpr float LAKE_SLOT = 420.f;
	const Lake &lake_in_slot(long s) const;
	const Lake *lake_at(float x) const;   // the lake whose water reaches x, or null
	const Lake *basin_at(float x) const;  // the lake whose carved basin holds x, or null
	// after digging at x: let a nearby lake run into any open cells below its surface that connect to it
	void flood_from(float x);
	void flush_floods();                  // run the pending flood fills (at most a few a step)
	std::vector<float> flood_pending_;
	float water_level(float x) const;     // water surface height at x, or -1e9 where there is no water
	bool wreck_field(float x) const;      // overlay band rich in scrap
	void set_ores(const std::vector<OreDef> &ores) { ores_ = ores; }
	// save games: raw cell data (material, density, reveal) of the chunks play has changed
	std::vector<int> touched_chunks() const;
	// forget the land behind x for good, dug or not (the world behind the frontier isn't kept): chunks wholly west of x
	// are dropped with their dig damage, and regenerate fresh from the seed if the rig ever goes back. Returns how many
	int forget_before(float x);
	bool has_chunk(int cx) const { return chunks_.count(cx) > 0; }
	static constexpr float EVICT_M = 1500.f;   // untouched chunks this far from every focus are dropped
	int evict_tick_ = 0;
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
	float pre_surface(float x) const;     // the ground before lakes are carved in
	float lake_offset(float x, float pre) const;
	mutable std::unordered_map<long, Lake> lakes_;
	int layer_mat(float x, float y, float d) const;
	int layer_mat_col(const Column &col, float y, float d) const;
	float cell_density(const Column &col, float y) const;
	float hcol(int gx) const;
	float top_col(int gx) const;
	float lean_amp(float x) const;
	float lake_dist(float x, float far) const;
	mutable std::unordered_map<int, float> tcache_;
	std::vector<float> settle_;
	struct Rut { float base = 0, top = 0, churn = 0; };   // the column's surface before any rut, now, and how churned it is
	std::unordered_map<int, Rut> ruts_;
	float column_top(int gx, float y_from, int &gm);      // the top of the solid at or below y_from (m, between cells), its material

	b2WorldId world_{};
	int seed_ = 1;
	std::unordered_map<int, Chunk> chunks_;
	std::unordered_map<int, std::unordered_map<int, float>> damage_; // gx -> gy -> accumulated dig damage
	mutable std::unordered_map<int, float> hcache_;
	struct Gate { float x, H; };
	struct Cavity { float x, cy, rx, ry; };
	std::vector<Gate> gates_;
	std::vector<OreDef> ores_;
	std::vector<Cavity> cavities_;
	struct Grade { float x0, x1; };
	std::vector<Grade> grades_;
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
