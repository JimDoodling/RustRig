// Rain, snow and the near fog over the whole view (Weather): drawn over the rig and the road and under the
// dash. Rain falls as thin streaks in three depths, slanted by the wind; snow as soft flakes that drift and
// sway; fog is a pale veil even on the nearest things (the land behind takes it by distance in its own shader).
// The streaks and flakes keep to the world as the camera moves (scroll), each depth by its own share.
shader_type canvas_item;

uniform float rain = 0.0;      // 0..1
uniform float snow = 0.0;      // 0..1, falling
uniform float fog = 0.0;       // 0..1
uniform float wind = 0.0;      // 0..1
uniform vec3 fog_colour : source_color = vec3(0.75, 0.77, 0.8);
uniform vec3 light = vec3(1.0);    // the daylight (the drops are lit by it)
uniform vec2 scroll = vec2(0.0);   // the camera's place, in screen pixels
uniform vec2 screen = vec2(1920.0, 1080.0);

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

// One depth of rain: `near` 0.4 far .. 1 near. Returns how much of a streak covers this pixel.
float rain_layer(vec2 px, float near, float seed) {
	float slant = 0.08 + 0.55 * wind;
	vec2 at = px + scroll * near;
	float fall = TIME * (1700.0 + 900.0 * near);
	at.y -= fall;
	at.x -= slant * at.y;
	vec2 size = vec2(26.0, 150.0) * near;
	vec2 cell = floor(at / size);
	float c = chance(cell + seed);
	if (c > rain * 0.9 + 0.02) {
		return 0.0;
	}
	vec2 inside = at - cell * size;
	float x = (0.15 + 0.7 * chance(cell + seed + 3.1)) * size.x;
	float top = chance(cell + seed + 7.7) * size.y * 0.4;
	float length = size.y * (0.35 + 0.3 * near);
	float width = 0.6 + 0.9 * near;
	float across = 1.0 - smoothstep(width * 0.5, width * 0.5 + 0.8, abs(inside.x - x));
	float along = smoothstep(top, top + length * 0.3, inside.y) * (1.0 - smoothstep(top + length * 0.6, top + length, inside.y));
	return across * along * (0.35 + 0.45 * near);
}

// One depth of snow.
float snow_layer(vec2 px, float near, float seed) {
	vec2 at = px + scroll * near;
	float fall = TIME * (40.0 + 70.0 * near);
	at.y -= fall;
	at.x -= TIME * (20.0 + 260.0 * wind) * near;
	vec2 size = vec2(46.0, 46.0) * near;
	vec2 cell = floor(at / size);
	float c = chance(cell + seed);
	if (c > snow * 0.8 + 0.03) {
		return 0.0;
	}
	vec2 inside = at - cell * size;
	vec2 middle = (0.2 + 0.6 * vec2(chance(cell + seed + 1.3), chance(cell + seed + 4.9))) * size;
	middle.x += sin(TIME * (0.8 + chance(cell + 2.0)) + c * 40.0) * size.x * 0.18;
	float radius = (1.3 + 3.0 * near) * (0.6 + 0.6 * chance(cell + seed + 8.4));
	return (1.0 - smoothstep(radius * 0.4, radius, distance(inside, middle))) * (0.55 + 0.45 * near);
}

void fragment() {
	vec2 px = UV * screen;
	float lit = dot(light, vec3(0.3, 0.6, 0.1));
	vec3 colour = fog_colour;
	float cover = fog * 0.28;   // the near veil
	if (rain > 0.01) {
		float drops = rain_layer(px, 0.45, 0.0) + rain_layer(px, 0.7, 17.0) + rain_layer(px, 1.0, 41.0);
		drops = clamp(drops, 0.0, 1.0) * clamp(rain * 1.6, 0.0, 1.0);
		colour = mix(colour, vec3(0.78, 0.82, 0.88) * (0.35 + 0.65 * lit), drops / max(cover + drops, 0.001));
		cover = max(cover, drops * 0.55) + rain * 0.06;   // and a grey wash in a downpour
	}
	if (snow > 0.01) {
		float flakes = snow_layer(px, 0.4, 5.0) + snow_layer(px, 0.65, 23.0) + snow_layer(px, 1.0, 61.0);
		flakes = clamp(flakes, 0.0, 1.0) * clamp(snow * 1.8, 0.0, 1.0);
		colour = mix(colour, vec3(0.97, 0.98, 1.0) * (0.3 + 0.7 * lit), flakes / max(cover + flakes, 0.001));
		cover = max(cover, flakes * 0.9) + snow * 0.05;
	}
	COLOR = vec4(colour, clamp(cover, 0.0, 0.85));
}
