// A soil (or rock) as the physics sees it. Every number is in SI units and means what it says.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <string>

namespace rr {

// Smooth random noise of a place along the ground, from -1 to +1, with one new value per unit of x and an
// eased run between them. The same x and seed always give the same number.
inline double place_noise(double x, uint32_t seed) {
	const auto value = [seed](int64_t cell) {
		uint64_t h = uint64_t(cell) * 0x9E3779B97F4A7C15ull + (uint64_t(seed) << 1 | 1u) * 0xBF58476D1CE4E5B9ull;
		h ^= h >> 31;
		h *= 0x94D049BB133111EBull;
		h ^= h >> 29;
		return double(h >> 11) * (2.0 / 9007199254740992.0) - 1.0;
	};
	const double cell = std::floor(x);
	double t = x - cell;
	t = t * t * (3.0 - 2.0 * t);
	const double a = value(int64_t(cell)), b = value(int64_t(cell) + 1);
	return a + (b - a) * t;
}

// Patches along the ground, -1..+1 at x, each about `length` metres long: long patches with shorter,
// fainter ones laid over them, so they do not come round like a wave.
inline double patch_noise(double x, double length, uint32_t seed) {
	const double patches = x / length;
	return 0.7 * place_noise(patches, seed) + 0.3 * place_noise(patches * 3.23 + 0.5, seed ^ 0x5bd1e995u);
}

// A value that swings by `by` at a place whose noise is `at` (-1..+1): up to (1 + by) times itself, down to
// that many times less. Never nothing and never negative, however far it swings.
inline double swing(double by, double at) {
	return at >= 0.0 ? 1.0 + by * at : 1.0 / (1.0 - by * at);
}

// A soil as it lies at one place, against its usual self. Everything is 1 (and packing 0) where it does not vary.
struct Patch {
	double packing = 0.0; // -1 the loosest it gets .. +1 the hardest packed
	double firm = 1.0;    // multiplier on its strengths: what it bears (kc, kphi) and its cohesion
	double grip = 1.0;    // multiplier on its two friction values: tan_phi and rubber_mu
};

const double kSteepestFriction = 1.0; // tan(45 degrees): no patch of soil is given a steeper friction angle than this
const double kMostRubberGrip = 1.3;   // nor more grip under rubber than this

struct SoilMaterial {
	std::string id;

	// Rock: carries any pressure without yielding. Only rubber_mu matters for grip.
	bool rigid = false;

	// Bekker pressure-sinkage: the pressure a plate of width b needs to sink z metres,
	//   p = (kc / b + kphi) * z^n      [Pa]
	double n = 1.0;
	double kc = 0.0;    // N / m^(n+1)
	double kphi = 0.0;  // N / m^(n+2)

	// Mohr-Coulomb shear strength: tau_max = cohesion + sigma * tan_phi   [Pa]
	double cohesion = 0.0;
	double tan_phi = 0.0;

	// Janosi-Hanamoto shear deformation modulus: how far the soil must shear before it gives its strength [m]
	double shear_k = 0.01;

	// Tyre rubber sliding on this surface. On firm ground this, not the soil's own strength, limits grip.
	double rubber_mu = 0.8;

	// tan(angle of repose): a face steeper than this slumps.
	double repose_tan = 1e9;

	// 0..1: how much of a tread groove this soil fills and leaves with when the tread shears it.
	double tread_fill = 0.0;

	// Bulk density, kg/m3.
	double density = 1600.0;

	// Soil that packs into another when a tyre presses it: fresh snow pressed down this far (m) is packed snow,
	// harder to sink into and slicker under rubber. -1: it stays itself however hard it is pressed.
	int packs_into = -1;
	double packs_after = 0.0;

	// No soil is the same from place to place: here it is packed hard by sun and traffic, there it lies loose
	// or damp. One smooth random number of the place, the packing, moves its strengths together: a hard patch
	// bears more, sticks more and grips more, a soft patch less of all three. varies_by is how far the
	// strengths swing: at 0.25 the hardest patch is 1.25 times as strong as the values above and the softest
	// 1.25 times weaker. The two friction values swing half as far, as they do in the field (a soil's bearing
	// strength changes several-fold between loose and packed, its friction angle by a few degrees).
	// varies_over is the length of a patch in metres. 0 and the soil is the same everywhere.
	double varies_by = 0.0;
	double varies_over = 50.0;

	Patch patch(double x, uint32_t seed) const {
		Patch here;
		if (varies_by <= 0.0) return here;
		here.packing = patch_noise(x, varies_over, seed);
		here.firm = swing(varies_by, here.packing);
		here.grip = swing(0.5 * varies_by, here.packing);
		return here;
	}
	// The strengths at a patch. A value already set beyond its bound is left where it was set.
	double cohesion_at(const Patch &here) const { return cohesion * here.firm; }
	double tan_phi_at(const Patch &here) const { return std::min(tan_phi * here.grip, std::max(tan_phi, kSteepestFriction)); }
	double rubber_mu_at(const Patch &here) const { return std::min(rubber_mu * here.grip, std::max(rubber_mu, kMostRubberGrip)); }

	// Pressure this soil carries after sinking z under a contact b wide.
	double bearing(double z, double b) const {
		if (rigid) return 1e12;
		return (kc / b + kphi) * std::pow(z > 0.0 ? z : 0.0, n);
	}
};

} // namespace rr
