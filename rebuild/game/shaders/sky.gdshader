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
// the weather (Weather): how cloudy, how the wind drives the clouds, and the fog that hides the sky
uniform float cloud = 0.0;
uniform float wind = 0.3;
uniform float fog = 0.0;
uniform vec3 fog_colour : source_color = vec3(0.75, 0.77, 0.8);

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float smooth_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(chance(cell), chance(cell + vec2(1.0, 0.0)), f.x), mix(chance(cell + vec2(0.0, 1.0)), chance(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float clouds(vec2 at) {
	float sum = 0.0;
	float weight = 0.5;
	for (int octave = 0; octave < 5; octave++) {
		sum += smooth_noise(at) * weight;
		at = at * 2.03 + vec2(13.1, 7.7);
		weight *= 0.5;
	}
	return sum / 0.97;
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
	// cloud: a grey lid over the whole sky the more overcast it is, and clouds drifting across below it
	float overcast = smoothstep(0.4, 0.95, cloud);
	float shown = 1.0 - overcast;            // how much of the sun, moon and stars still shows
	float brightness = dot(horizon, vec3(0.3, 0.6, 0.1));
	vec3 grey = vec3(brightness) * vec3(0.94, 0.96, 1.0);
	if (cloud > 0.01 && at.y > -0.05) {
		vec2 drift = vec2(TIME * (0.004 + 0.02 * wind), 0.0);
		// flattened toward the horizon, as a sky of clouds is seen
		vec2 where = vec2(at.x / (at.y + 0.18), 1.0 / (at.y + 0.18)) * vec2(0.9, 1.4) + drift;
		float n = clouds(where);
		float puff = smoothstep(1.0 - cloud * 0.75, 1.15 - cloud * 0.75, n) * (1.0 - overcast * 0.6);
		vec3 lit = mix(grey * 1.12 + 0.05, grey * 0.72, smoothstep(0.45, 0.85, n) * cloud);   // light tops, darker bellies the heavier the cloud
		colour = mix(colour, lit, puff);
		shown *= 1.0 - puff;
	}
	colour = mix(colour, mix(grey * 1.02, grey * 0.82, pow(up, 0.6)), overcast);
	colour += shown * sun_colour * (0.35 * exp(-to_sun / 0.05) + glow * 0.3 * exp(-to_sun / 0.35));
	colour = mix(colour, sun_colour * 1.1, shown * (1.0 - smoothstep(SUN * 0.85, SUN, to_sun)));
	colour = mix(colour, fog_colour, fog);
	COLOR = vec4(colour, 1.0);
}
