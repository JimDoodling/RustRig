#include "ground.h"

#include <algorithm>

namespace rr {

namespace {
const double kLooseSink = 0.005;  // m: a top layer pressed less than this still counts as loose
const double kGone = 1e-5;        // m: a layer thinner than this is gone
const int kPackedWith = 6;       // columns to either side of one packed under a tyre that are packed with it (0.3 m: a tyre's footprint)
const double kSlumpSpeed = 0.5;   // m/s: how fast a failing face can drop
const int kSlumpIdleSteps = 30;   // steps with nothing moving before a stretch is left alone
const int64_t kJoinGap = 16;      // columns: disturbed stretches this close are handled as one
const int64_t kShoveReach = 64;   // columns: how far ahead a shoved bank can run in one go
const int kShoveSweeps = 12;      // passes over the bank to let it find its slope

// The raw edits. They change one column and nothing else.
double press_raw(Column &c, double dh) {
	if (c.count == 0 || dh <= 0.0) return 0.0;
	Layer &l = c.layers[0];
	double take = dh;
	if (c.count > 1) take = std::min(dh, double(l.thickness));
	c.top -= take;
	l.sink += float(take);
	if (c.count > 1) {
		l.thickness -= float(take);
		if (l.thickness < kGone) {
			for (int k = 1; k < c.count; k++) c.layers[k - 1] = c.layers[k];
			c.count--;
		}
	}
	return take;
}

double lower_raw(Column &c, double dh, const std::vector<SoilMaterial> &soils, std::vector<Removed> *out) {
	double left = dh;
	while (left > 0.0 && c.count > 0) {
		Layer &l = c.layers[0];
		if (soils[l.material].rigid) break;
		double take = left;
		if (c.count > 1) take = std::min(left, double(l.thickness));
		c.top -= take;
		left -= take;
		if (out && take > 0.0) out->push_back({ l.material, take });
		if (c.count > 1) {
			l.thickness -= float(take);
			if (l.thickness < kGone) {
				for (int k = 1; k < c.count; k++) c.layers[k - 1] = c.layers[k];
				c.count--;
			}
		}
	}
	return dh - left;
}

void deposit_raw(Column &c, uint8_t material, double dh) {
	if (dh <= 0.0 || c.count == 0) return;
	Layer &l = c.layers[0];
	if (l.material == material && l.sink < kLooseSink) {
		if (c.count > 1) l.thickness += float(dh);
		c.top += dh;
		return;
	}
	if (c.count == kMaxLayers) {
		// No room for another layer: the two on top become one, as the thicker of them.
		Layer &a = c.layers[0], &b = c.layers[1];
		Layer merged = a.thickness >= b.thickness ? a : b;
		merged.thickness = a.thickness + b.thickness;
		c.layers[1] = merged;
		for (int k = 1; k < c.count; k++) c.layers[k - 1] = c.layers[k];
		c.count--;
	}
	for (int k = c.count; k > 0; k--) c.layers[k] = c.layers[k - 1];
	c.layers[0] = { material, float(dh), 0.0f };
	c.count++;
	c.top += dh;
}
} // namespace

void Ground::set_materials(const std::vector<SoilMaterial> &soils) {
	bool patches_differ = soils.size() != soils_.size();
	for (size_t k = 0; k < soils.size() && !patches_differ; k++)
		patches_differ = soils[k].varies_by != soils_[k].varies_by || soils[k].varies_over != soils_[k].varies_over;
	soils_ = soils;
	if (patches_differ) patches_changed();
}

void Ground::set_place_seed(uint32_t seed) {
	if (seed == place_seed_) return;
	place_seed_ = seed;
	patches_changed();
}

// The ground's shape is as it was, but its picture (which shows the soft and hard patches) is not.
void Ground::patches_changed() {
	for (auto &chunk : chunks_) chunk.second.changed = true;
}

void Ground::set_chunk(int chunk, const std::vector<Column> &columns) {
	Chunk &c = chunks_[chunk];
	c.columns = columns;
	c.columns.resize(kChunkColumns);
	c.version++;
	c.changed = true;
}

void Ground::drop_chunk(int chunk) {
	chunks_.erase(chunk);
	const int64_t lo = int64_t(chunk) * kChunkColumns, hi = lo + kChunkColumns - 1;
	active_.erase(std::remove_if(active_.begin(), active_.end(), [&](const Active &a) { return a.hi >= lo && a.lo <= hi; }), active_.end());
}

const Column *Ground::chunk_columns(int chunk) const {
	auto it = chunks_.find(chunk);
	return it == chunks_.end() ? nullptr : it->second.columns.data();
}

uint32_t Ground::chunk_version(int chunk) const {
	auto it = chunks_.find(chunk);
	return it == chunks_.end() ? 0 : it->second.version;
}

std::vector<int> Ground::take_changed() {
	std::vector<int> out;
	for (auto &kv : chunks_) {
		if (kv.second.changed) {
			out.push_back(kv.first);
			kv.second.changed = false;
		}
	}
	std::sort(out.begin(), out.end());
	return out;
}

Column *Ground::at(int64_t column) {
	const int ci = chunk_of(column);
	auto it = chunks_.find(ci);
	if (it == chunks_.end()) return nullptr;
	return &it->second.columns[size_t(column - int64_t(ci) * kChunkColumns)];
}

const Column *Ground::at(int64_t column) const {
	return const_cast<Ground *>(this)->at(column);
}

bool Ground::height(double x, double &out) const {
	const int64_t i = column_at(x);
	const Column *a = at(i), *b = at(i + 1);
	if (!a || !b) return false;
	const double t = x / kColumnWidth - double(i);
	out = a->top + (b->top - a->top) * t;
	return true;
}

uint8_t Ground::top_material(int64_t column) const {
	const Column *c = at(column);
	return c && c->count > 0 ? c->layers[0].material : 0;
}

void Ground::touch(int64_t column) {
	auto it = chunks_.find(chunk_of(column));
	if (it != chunks_.end()) {
		it->second.version++;
		it->second.changed = true;
	}
	for (Active &a : active_) {
		if (column >= a.lo - kJoinGap && column <= a.hi + kJoinGap) {
			a.lo = std::min(a.lo, column);
			a.hi = std::max(a.hi, column);
			a.idle = 0;
			return;
		}
	}
	active_.push_back({ column, column, 0 });
}

double Ground::press(int64_t column, double dh) {
	Column *c = at(column);
	if (!c) return 0.0;
	const double done = press_raw(*c, dh);
	if (done > 0.0) {
		touch(column);
		// fresh snow pressed down in a wheel's track is packed snow from then on
		Layer &top = c->layers[0];
		const SoilMaterial &m = soils_[top.material];
		if (c->count > 0 && m.packs_into >= 0 && m.packs_into < int(soils_.size()) && top.sink >= m.packs_after) {
			const uint8_t loose = top.material, packed = uint8_t(m.packs_into);
			top.material = packed;   // (its sink stays: the lugs that bit in to pack it are still in it)
			// The tyre packs the snow under all of it, not column by column: the columns beside it that the
			// same tyre has pressed are packed with it. (Packed alone, a column took the tyre's weight off the
			// ones beside it, so they stayed fresh: a track of packed and fresh snow by turns, its floor a comb.)
			for (int dir : { -1, 1 }) {
				for (int64_t k = column + dir; std::abs(k - column) <= kPackedWith; k += dir) {
					Column *n = at(k);
					if (!n || n->count == 0) break;
					Layer &nt = n->layers[0];
					if (nt.material == packed) continue;
					if (nt.material != loose || nt.sink < 0.5 * m.packs_after) break;
					nt.material = packed;
					touch(k);
				}
			}
		}
	}
	ledger_.pressed += done * kColumnWidth;
	return done;
}

double Ground::lower(int64_t column, double dh, std::vector<Removed> *out) {
	Column *c = at(column);
	if (!c) return 0.0;
	const double done = lower_raw(*c, dh, soils_, out);
	if (done > 0.0) touch(column);
	ledger_.dug += done * kColumnWidth;
	return done;
}

double Ground::shove(int64_t column, double dh, int64_t onto, double width, double *spilled) {
	Column *c = at(column);
	if (!c || c->count == 0 || dh <= 0.0) return 0.0;
	const Layer top = c->layers[0];
	const SoilMaterial &m = soils_[top.material];
	if (m.rigid) return 0.0;
	// Only the top layer flows: what lies under it has its own strength and has not been asked yet.
	const double done = c->count > 1 ? std::min(dh, double(top.thickness)) : dh;
	lower_raw(*c, done, soils_, nullptr);
	if (c->count > 0 && c->layers[0].material == top.material) c->layers[0].sink += float(done);
	touch(column);
	ledger_.shoved += done * kColumnWidth;
	ledger_.deposited -= done * kColumnWidth; // counted under "shoved", not as a deposit
	deposit(onto, top.material, done);
	// The bank is being pushed along by whatever shoved it, so it does not wait to slump: what stands
	// steeper than the soil can lie runs on ahead at once.
	// Shoved soil is loose: however steep it stood where it was, it lies no steeper than one in one.
	const int64_t dir = onto > column ? 1 : -1;
	const double lie = std::min(m.repose_tan, 1.0);
	const double step = kColumnWidth * lie;
	int64_t reach = 1; // columns of the bank, counted from `onto`
	for (int sweep = 0; sweep < kShoveSweeps; sweep++) {
		bool ran = false;
		for (int64_t k = 0; k < reach && k < kShoveReach; k++) {
			Column *from = at(onto + dir * k), *to = at(onto + dir * (k + 1));
			if (!from || !to || to->count == 0 || from->layers[0].material != top.material) break;
			double run = 0.5 * (from->top - to->top - step);
			if (from->count > 1) run = std::min(run, double(from->layers[0].thickness));
			if (run <= 1e-4) continue;
			lower_raw(*from, run, soils_, nullptr);
			deposit_raw(*to, top.material, run);
			touch(onto + dir * (k + 1));
			reach = std::max(reach, k + 2);
			ran = true;
		}
		if (!ran) break;
	}
	if (width <= 0.0) return done;
	// The heap is a pile with the pusher at its back: ahead it runs down to the ground it lies on, and to
	// either side it runs off round the pusher's ends. So it stands no taller over its own toe than soil
	// can lie across half the pusher's width. A tyre is narrow and keeps only a low wave of soil ahead of
	// it; a frame's cross tube is a blade and heaps more.
	int64_t toe = 0;
	while (toe < kShoveReach) {
		const Column *a = at(onto + dir * toe), *b = at(onto + dir * (toe + 1));
		if (!a || !b || b->count == 0 || a->top - b->top < 0.9 * kColumnWidth * lie) break;
		toe++;
	}
	const double tallest = at(onto + dir * toe)->top + 0.5 * width * lie;
	double left = done; // no more runs off than was pushed on: the ground the heap lies on is not carried away
	for (int64_t k = 0; k < toe && left > 1e-6; k++) {
		Column *heap = at(onto + dir * k);
		const double over = std::min(heap->top - tallest, left);
		if (over <= 1e-6) break;
		const double off = lower_raw(*heap, over, soils_, nullptr);
		touch(onto + dir * k);
		ledger_.spilled += off * kColumnWidth;
		if (spilled) *spilled += off;
		left -= off;
	}
	return done;
}

void Ground::deposit(int64_t column, uint8_t material, double dh) {
	Column *c = at(column);
	if (!c || dh <= 0.0) return;
	deposit_raw(*c, material, dh);
	touch(column);
	ledger_.deposited += dh * kColumnWidth;
}

void Ground::slump(double dt) {
	if (active_.empty()) return;
	const double max_move = kSlumpSpeed * dt;
	std::vector<Removed> moved_soil;
	sweep_right_ = !sweep_right_;

	for (Active &a : active_) {
		bool moved = false;
		const int64_t lo = a.lo - 2, hi = a.hi + 1;
		for (int64_t s = 0; s <= hi - lo; s++) {
			const int64_t i = sweep_right_ ? lo + s : hi - s;
			Column *p = at(i), *q = at(i + 1);
			if (!p || !q || p->count == 0 || q->count == 0) continue;
			const double diff = p->top - q->top;
			Column *from = diff > 0.0 ? p : q, *to = diff > 0.0 ? q : p;
			const SoilMaterial &m = soils_[from->layers[0].material];
			if (m.rigid) continue;
			const double excess = std::fabs(diff) - kColumnWidth * m.repose_tan;
			if (excess <= 1e-4) continue;
			moved_soil.clear();
			lower_raw(*from, std::min(0.25 * excess, max_move), soils_, &moved_soil);
			for (const Removed &r : moved_soil) deposit_raw(*to, r.material, r.height);
			if (!moved_soil.empty()) {
				moved = true;
				for (int64_t k : { i, i + 1 }) {
					auto it = chunks_.find(chunk_of(k));
					if (it != chunks_.end()) {
						it->second.version++;
						it->second.changed = true;
					}
				}
			}
		}
		if (moved) {
			a.lo -= 2;
			a.hi += 2;
			a.idle = 0;
		} else {
			a.idle++;
		}
	}

	// Drop the stretches that have come to rest, and join the ones that have grown into each other.
	active_.erase(std::remove_if(active_.begin(), active_.end(), [](const Active &a) { return a.idle > kSlumpIdleSteps; }), active_.end());
	std::sort(active_.begin(), active_.end(), [](const Active &x, const Active &y) { return x.lo < y.lo; });
	std::vector<Active> joined;
	for (const Active &a : active_) {
		if (!joined.empty() && a.lo <= joined.back().hi + kJoinGap) {
			joined.back().hi = std::max(joined.back().hi, a.hi);
			joined.back().idle = std::min(joined.back().idle, a.idle);
		} else {
			joined.push_back(a);
		}
	}
	active_.swap(joined);
}

double Ground::water_level(double x) const {
	double level = -1e9;
	for (const Water &w : water_)
		if (x >= w.x0 && x <= w.x1) level = std::max(level, w.level);
	return level;
}

} // namespace rr
