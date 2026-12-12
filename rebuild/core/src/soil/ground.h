// The ground: a row of narrow columns, each a stack of soil layers. Tyres press it, dig it and pile it;
// loose faces slump. Heights are at column nodes (x = index * kColumnWidth) and the surface runs straight
// between neighbouring nodes.
#pragma once
#include <cmath>
#include "soil_material.h"

#include <cstdint>
#include <unordered_map>
#include <vector>

namespace rr {

constexpr double kColumnWidth = 0.05; // m
constexpr int kChunkColumns = 256;    // 12.8 m of ground per chunk
constexpr int kMaxLayers = 4;

struct Layer {
	uint8_t material = 0;
	float thickness = 0.0f; // m; ignored for a column's lowest layer, which goes on down
	float sink = 0.0f;      // m this layer has already been pressed down (its place on the Bekker curve)
};

struct Column {
	double top = 0.0;  // m, height of the surface here
	uint8_t count = 0; // layers in use, top first
	Layer layers[kMaxLayers];
};

// What came off the top of a column.
struct Removed {
	uint8_t material = 0;
	double height = 0.0;
};

struct Water {
	double x0 = 0.0, x1 = 0.0; // m
	double level = 0.0;        // m, height of the surface
};

class Ground {
public:
	// Laying down soils that vary differently from place to place marks every chunk as changed, for whoever draws them.
	void set_materials(const std::vector<SoilMaterial> &soils);
	const std::vector<SoilMaterial> &materials() const { return soils_; }
	const SoilMaterial &material(uint8_t id) const { return soils_[id]; }
	// Which stretch of country this ground is: the same seed lays the same soft and hard patches every time.
	void set_place_seed(uint32_t seed);
	// How a soil lies at x against its usual self (see SoilMaterial). Each soil has patches of its own.
	Patch patch(uint8_t material, double x) const {
		const SoilMaterial &m = soils_[material];
		return m.varies_by > 0.0 ? m.patch(x, place_seed_ + 7919u * material) : Patch();
	}

	// ---- chunks ----
	static int chunk_of(int64_t column) { return int(column >= 0 ? column / kChunkColumns : -((-column - 1) / kChunkColumns) - 1); }
	void set_chunk(int chunk, const std::vector<Column> &columns);
	void drop_chunk(int chunk);
	bool has_chunk(int chunk) const { return chunks_.count(chunk) != 0; }
	const Column *chunk_columns(int chunk) const;
	uint32_t chunk_version(int chunk) const;
	// Chunks changed since the last call (for whoever draws or collides with them).
	std::vector<int> take_changed();

	// ---- columns ----
	Column *at(int64_t column);
	const Column *at(int64_t column) const;
	static int64_t column_at(double x) { return int64_t(std::floor(x / kColumnWidth)); }
	// Surface height at x, straight between the two nodes around it. False where no ground is loaded.
	bool height(double x, double &out) const;
	uint8_t top_material(int64_t column) const;

	// Where soil has gone since the world began, in m2 of side-on area. Pressed soil is gone from the picture
	// (packed, or squeezed out to the sides of the rut); everything else was only moved.
	struct Ledger {
		double pressed = 0.0, shoved = 0.0, dug = 0.0, deposited = 0.0;
		double spilled = 0.0; // run off round the ends of whatever was pushing it: out of the picture, like pressed soil
	};
	const Ledger &ledger() const { return ledger_; }

	// Press a column's top layer down by up to dh: the soil packs (or squeezes out sideways). Returns what was pressed.
	double press(int64_t column, double dh);
	// Push up to dh of a column's top layer onto its neighbour, as a loaded tyre does to the soil at its
	// flanks. The column ends as far down its own strength curve as if it had been pressed: what gave way
	// under the load was the same soil, whether it packed down or flowed aside. Returns what was pushed.
	// `width` is how wide across the road the thing pushing is, m: the heap ahead of it can stand no taller
	// than soil will lie against its two ends, and what is pushed on top of that runs off round them. That
	// much is added to `spilled` (m of height off one column). Width 0: nothing runs off.
	double shove(int64_t column, double dh, int64_t onto, double width = 0.0, double *spilled = nullptr);

	// How much more soft soil bears under a tyre or track running over it at this speed (m/s) than under one
	// standing: at speed the soil has no time to flow away before the load has rolled on, so a tyre rides
	// higher in mud and soft sand and momentum carries it through, while slowing down lets it bog (Jim's F2
	// of 2026-12-11: "when I move too fast through mud and sand a vertical wall can form suddenly and stop me").
	// Only soil that flows (mud, sand, snow, a creek's silt: sinkage exponent n of 0.5 or more) is helped;
	// firm dirt and loam bear as they do at any speed.
	static double rolling_bears(double speed, const SoilMaterial &m) {
		if (m.n < kRollingFlowsFrom) return 1.0;
		const double s = std::abs(speed);
		return 1.0 + kRollingBearsMost * s / (s + kRollingBearsSpeed);
	}
	static constexpr double kRollingBearsMost = 1.0;   // times more at the very fastest (so at most twice)
	static constexpr double kRollingFlowsFrom = 0.5;
	static constexpr double kRollingBearsSpeed = 10.0; // m/s at which it bears half that much more (36 km/h)
	// Take dh off the top of a column and say what came off. Rock does not come off.
	double lower(int64_t column, double dh, std::vector<Removed> *out);
	// Put loose soil on top of a column.
	void deposit(int64_t column, uint8_t material, double dh);

	// Let faces steeper than their soil's angle of repose run downhill. Call once per physics step.
	void slump(double dt);

	// ---- water ----
	void add_water(const Water &w) { water_.push_back(w); }
	void clear_water() { water_.clear(); }
	const std::vector<Water> &water() const { return water_; }
	// Height of the water surface over x, or a very low number where there is none.
	double water_level(double x) const;

private:
	struct Chunk {
		std::vector<Column> columns;
		uint32_t version = 1;
		bool changed = true;
	};
	struct Active { // a stretch of columns that may still be slumping
		int64_t lo, hi;
		int idle;
	};
	void touch(int64_t column);
	void patches_changed();

	std::vector<SoilMaterial> soils_;
	uint32_t place_seed_ = 0;
	std::unordered_map<int, Chunk> chunks_;
	std::vector<Active> active_;
	std::vector<Water> water_;
	bool sweep_right_ = true;
	Ledger ledger_;
};

} // namespace rr
