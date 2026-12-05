// A clear outback sky: deep blue overhead, pale and dusty at the horizon.
shader_type canvas_item;

uniform vec3 zenith : source_color = vec3(0.24, 0.47, 0.78);
uniform vec3 horizon : source_color = vec3(0.86, 0.82, 0.74);
uniform float horizon_at = 0.6;   // how far down the screen the horizon sits when the camera is level, 0..1

void fragment() {
	float up = clamp((horizon_at - UV.y) / horizon_at, 0.0, 1.0);
	COLOR = vec4(mix(horizon, zenith, pow(up, 0.7)), 1.0);
}
