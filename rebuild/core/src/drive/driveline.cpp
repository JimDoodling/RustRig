#include "driveline.h"

#include <algorithm>
#include <cmath>

namespace rr {

void Driveline::set_spec(const DrivelineSpec &spec) {
	spec_ = spec;
	engine = Engine();
	engine.spec = spec.engine;
	engine.speed = spec.has_engine ? spec.engine.idle : 0.0;
	twist_.assign(spec.axles.size(), 0.0);
	output_speed = 0.0;
	ratio = 0.0;
	transfer_ratio = spec.transfer.high;
	gear = 0;
	since_shift_ = 10.0;
}

int Driveline::choose_gear(const DriveControls &controls, double dt) {
	since_shift_ += dt;
	const GearboxSpec &box = spec_.gearbox;
	if (controls.selector == Selector::Reverse && spec_.has_gearbox) return -1;
	if (controls.selector == Selector::Neutral || !spec_.has_gearbox) return 0;
	const int top = controls.selector == Selector::First ? 1 : controls.selector == Selector::Second ? std::min(2, int(box.ratios.size())) : int(box.ratios.size());
	int g = gear < 1 ? 1 : gear;
	if (g > top) g = top;
	if (g == gear && since_shift_ < box.shift_gap) return g;
	const double out = std::fabs(output_speed);
	if (g < top && out * box.ratios[g - 1] > box.upshift.at(controls.throttle)) g++;
	else if (g > 1 && out * box.ratios[g - 2] < box.downshift.at(controls.throttle)) g--;
	return g;
}

void Driveline::step(const DriveControls &controls, const std::vector<double> &wheel_speeds, double dt, std::vector<double> &torques) {
	const GearboxSpec &box = spec_.gearbox;
	torques.assign(spec_.axles.size(), 0.0);
	if (!spec_.has_engine) return;

	// which gear, and ease the ratio toward it (the clutches inside an automatic overlap)
	const int wanted = choose_gear(controls, dt);
	if (wanted != gear) {
		gear = wanted;
		since_shift_ = 0.0;
	}
	const double target = gear > 0 ? box.ratios[gear - 1] : gear < 0 ? -box.reverse : 0.0;
	const double ratio_rate = box.ratios[0] / box.shift_time;
	ratio += std::max(-ratio_rate * dt, std::min(ratio_rate * dt, target - ratio));
	const bool crawling = controls.crawl_range && spec_.transfer.crawl > 0.0;
	const double range_target = crawling ? spec_.transfer.crawl : controls.low_range ? spec_.transfer.low : spec_.transfer.high;
	const double range_rate = std::fabs(std::max(spec_.transfer.low, spec_.transfer.crawl) - spec_.transfer.high) / spec_.transfer.shift_time;
	transfer_ratio += std::max(-range_rate * dt, std::min(range_rate * dt, range_target - transfer_ratio));

	// converter: engine on one side, gearbox input on the other
	const bool engaged = std::fabs(ratio) > 0.05;
	turbine_speed = engaged ? std::max(0.0, output_speed * ratio) : engine.speed;
	ConverterTorques conv;
	if (engaged) conv = converter_torques(spec_.converter, engine.speed, turbine_speed);
	engine.step(controls.throttle, conv.pump, dt, controls.ignition);

	// shafts: each driven axle hangs off the output shaft through its gears and a shaft that winds up
	double load = 0.0;
	for (size_t i = 0; i < spec_.axles.size(); i++) {
		const AxleDriveSpec &axle = spec_.axles[i];
		if (!axle.connected || (axle.part_time && !controls.four_wheel_drive)) {
			twist_[i] = 0.0;
			continue;
		}
		const double reduction = transfer_ratio * axle.final_drive;
		const double rate = output_speed / reduction - wheel_speeds[i];
		torques[i] = axle.shaft_stiffness * twist_[i] + axle.shaft_damping * rate;
		load += torques[i] / reduction;
	}
	const double inertia = box.input_inertia * ratio * ratio + box.output_inertia;
	const double drive = conv.turbine * ratio * box.efficiency;
	output_speed += (drive - load) / inertia * dt;
	for (size_t i = 0; i < spec_.axles.size(); i++) {
		const AxleDriveSpec &axle = spec_.axles[i];
		if (!axle.connected || (axle.part_time && !controls.four_wheel_drive)) continue;
		twist_[i] += (output_speed / (transfer_ratio * axle.final_drive) - wheel_speeds[i]) * dt;
	}
}

} // namespace rr
