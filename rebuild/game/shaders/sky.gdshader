// The sky behind the land: deep overhead, the colour of the far haze at its foot, with the sun, the moon
// and the stars where they stand for the time of day. The game sets the colours and places every frame
// (DayClock).
shader_type canvas_item;

const float SUN = 0.016;        // how big the sun and moon are drawn, in screen heights: twice life size
const float STARS_ACROSS = 70.0; // cells of the sky a screen height holds; one in a hundred or so has a star

uniform vec3 zenith : source_color = vec3(0.24, 0.47, 0.78);
uniform vec3 horizon : source_color = vec3(0.86, 0.82, 0.74);
uniform float horizon_at = 0.6;   // how far down the screen the horizon sits when the camera is level, 0..1
uniform float aspect = 1.7778;    // the screen's width for its height
// where the sun and the moon are on the screen, in screen heights right of the middle and above the
// horizon; far off the screen when they are down
uniform vec2 sun_at = vec2(-99.0);
uniform vec2 moon_at = vec2(-99.0);
uniform vec3 sun_colour = vec3(1.0, 0.96, 0.86);
uniform float glow = 0.0;         // how much the low sun colours the sky about it
uniform float night = 0.0;        // 0: day. 1: the stars are all out

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * aspect, horizon_at - UV.y);
	float up = clamp(at.y / horizon_at, 0.0, 1.0);
	vec3 colour = mix(horizon, zenith, pow(up, 0.7));

	if (night > 0.0 && at.y > 0.0) {
		vec2 cell = floor(at * STARS_ACROSS);
		float star = chance(cell);
		if (star > 0.988) {
			vec2 middle = (cell + 0.25 + 0.5 * vec2(chance(cell + 5.3), chance(cell + 9.1))) / STARS_ACROSS;
			float bright = (star - 0.988) / 0.012;
			float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + 3.0 * chance(cell + 2.2)) + 40.0 * star);
			float near = 1.0 - smoothstep(0.0, (0.6 + bright) / 1080.0, distance(at, middle));
			colour += vec3(0.9, 0.93, 1.0) * near * (0.35 + 0.65 * bright) * twinkle * night * smoothstep(0.0, 0.12, at.y);
		}
	}

	float to_moon = distance(at, moon_at);
	float moonlit = smoothstep(0.0, 0.5, night) * 0.75 + 0.25;
	colour += vec3(0.55, 0.62, 0.8) * 0.12 * exp(-to_moon / 0.06) * moonlit;
	// by night the moon is its own pale white; in a light sky it is a pale ghost of that, never darker than the sky behind it
	vec3 moon = mix(mix(colour, vec3(0.97, 0.97, 0.95), 0.3), vec3(0.93, 0.94, 0.9) * moonlit, smoothstep(0.0, 0.5, night));
	colour = mix(colour, max(moon, colour), 1.0 - smoothstep(SUN * 0.85, SUN, to_moon));

	float to_sun = distance(at, sun_at);
	colour += sun_colour * (0.35 * exp(-to_sun / 0.05) + glow * 0.3 * exp(-to_sun / 0.35));
	colour = mix(colour, sun_colour * 1.1, 1.0 - smoothstep(SUN * 0.85, SUN, to_sun));
	COLOR = vec4(colour, 1.0);
}
