// A curve given as points, read by straight lines between them and held flat past the ends.
#pragma once
#include <utility>
#include <vector>

namespace rr {

struct Curve {
	std::vector<std::pair<double, double>> points; // (x, y), x rising

	double at(double x) const {
		if (points.empty()) return 0.0;
		if (x <= points.front().first) return points.front().second;
		if (x >= points.back().first) return points.back().second;
		for (size_t k = 1; k < points.size(); k++) {
			if (x <= points[k].first) {
				const auto &a = points[k - 1], &b = points[k];
				return a.second + (b.second - a.second) * (x - a.first) / (b.first - a.first);
			}
		}
		return points.back().second;
	}
};

} // namespace rr
