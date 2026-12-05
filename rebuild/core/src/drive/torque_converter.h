// A fluid torque converter. Below its coupling point it multiplies torque; above it, it is a fluid
// coupling that carries torque either way, which is what gives engine braking on the overrun.
#pragma once
#include "curve.h"

#include <cmath>

namespace rr {

struct ConverterSpec {
	Curve capacity;      // speed ratio -> K factor, (rad/s) / sqrt(N m): pump torque = (pump speed / K)^2
	Curve torque_ratio;  // speed ratio -> turbine torque / pump torque
	double coupling_ratio = 0.9; // speed ratio where multiplication ends
};

struct ConverterTorques {
	double pump = 0.0;    // N m the converter loads the engine with (negative: it drives the engine)
	double turbine = 0.0; // N m it puts into the gearbox (negative: it holds the gearbox back)
};

inline ConverterTorques converter_torques(const ConverterSpec &spec, double pump_speed, double turbine_speed) {
	ConverterTorques out;
	const double p = std::fabs(pump_speed), t = std::fabs(turbine_speed);
	if (p < 1e-3 && t < 1e-3) return out;
	const double k_couple = spec.capacity.at(spec.coupling_ratio);
	if (t <= p) { // the engine drives
		const double ratio = t / p;
		if (ratio < spec.coupling_ratio) {
			const double k = spec.capacity.at(ratio);
			out.pump = (p / k) * (p / k);
			out.turbine = out.pump * spec.torque_ratio.at(ratio);
		} else {
			const double fade = (1.0 - ratio) / (1.0 - spec.coupling_ratio);
			out.pump = (p / k_couple) * (p / k_couple) * fade;
			out.turbine = out.pump;
		}
	} else { // the wheels drive: a plain fluid coupling run backwards
		const double ratio = p / t;
		const double fade = ratio < spec.coupling_ratio ? 1.0 : (1.0 - ratio) / (1.0 - spec.coupling_ratio);
		out.pump = -(t / k_couple) * (t / k_couple) * fade;
		out.turbine = out.pump;
	}
	return out;
}

} // namespace rr
