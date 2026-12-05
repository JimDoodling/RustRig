// A soil (or rock) as the physics sees it. Every number is in SI units and means what it says.
#pragma once
#include <cmath>
#include <string>

namespace rr {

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

	// Pressure this soil carries after sinking z under a contact b wide.
	double bearing(double z, double b) const {
		if (rigid) return 1e12;
		return (kc / b + kphi) * std::pow(z > 0.0 ? z : 0.0, n);
	}
};

} // namespace rr
