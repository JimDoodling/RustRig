shader_type canvas_item;
// Sunset clouds over the sky gradient (SkyView): two streaky layers of stretched fbm noise, each with its own
// parallax, drifting slowly; lit warm from below and brighter towards the sun, with darker undersides.

uniform float cam_x = 0.0;           // camera x in pixels
uniform float time = 0.0;
uniform vec2 screen = vec2(1600.0, 900.0);
uniform vec2 sun = vec2(0.78, 0.32); // in screen fractions
uniform float night = 0.0;           // 0 dusk .. 1 night: more stars, lower down

// integer hash of the lattice point containing p (exact at any distance, unlike fract-based hashes that go
// blocky once coordinates reach the thousands)
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(1 << 20));
	q = q * 1664525u + 1013904223u;
	q.x += q.y * 1664525u;
	q.y += q.x * 1664525u;
	q ^= (q >> 16u);
	q.x += q.y * 1664525u;
	q.y += q.x * 1664525u;
	q ^= (q >> 16u);
	return float(q.x ^ q.y) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 5; k++) {
		a += amp * vnoise(p);
		p = p * 2.07 + vec2(17.1, 3.7);
		amp *= 0.5;
	}
	return a;
}

// density of one layer at screen uv: horizontal streaks (x stretched), confined to a band around `band_y`
float layer(vec2 uv, float par, float band_y, float seed) {
	float aspect = screen.x / screen.y;
	vec2 p = vec2(uv.x * aspect + cam_x * par / screen.y + time * 0.004 * (1.0 + seed), uv.y);
	float d = fbm(vec2(p.x * 1.6, p.y * 7.5) + seed * 13.0);
	float band = (1.0 - smoothstep(0.0, 0.09, abs(uv.y - band_y) - 0.05));
	return smoothstep(0.48, 0.72, d) * band;
}

// stars in the upper sky: one chance per 14 px grid cell, a soft dot that fades towards the horizon and twinkles
vec4 stars(vec2 uv) {
	vec2 px = uv * screen + vec2(cam_x * 0.004, 0.0);
	vec2 cell = floor(px / 14.0);
	float h = hash(cell);
	float reach = 0.4 + night * 0.3;
	if (h < 0.93 - night * 0.03 || uv.y > reach) {
		return vec4(0.0);
	}
	vec2 centre = (cell + 0.2 + 0.6 * vec2(hash(cell + 7.0), hash(cell + 13.0))) * 14.0;
	float r = 0.7 + 1.1 * hash(cell + 29.0);
	float d = length(px - centre);
	float fade = 1.0 - uv.y / reach;
	float tw = 0.75 + 0.25 * sin(time * (1.0 + 2.0 * hash(cell + 41.0)) + h * 50.0);
	return vec4(1.0, 0.95, 0.88, (1.0 - smoothstep(r - 0.4, r + 0.8, d)) * (0.55 + night * 0.4) * fade * fade * tw);
}

void fragment() {
	vec2 uv = UV;
	float to_sun = 1.0 - clamp(length((uv - sun) * vec2(screen.x / screen.y, 1.0)) * 0.9, 0.0, 1.0);
	// composite premultiplied, back to front: stars, then the far and the near cloud layer over them
	vec4 s = stars(uv);
	vec4 acc = vec4(s.rgb * s.a, s.a);
	// each cloud layer is shaded by how much thicker it gets just above (underside darker)
	for (int k = 0; k < 2; k++) {
		float par = k == 0 ? 0.012 : 0.028;
		float by = k == 0 ? 0.15 : 0.25;
		float d = layer(uv, par, by, float(k));
		float above = layer(uv - vec2(0.0, 0.012), par, by, float(k));
		vec3 lit = mix(vec3(0.62, 0.32, 0.36), vec3(1.0, 0.72, 0.5), to_sun);
		vec3 dark = vec3(0.30, 0.16, 0.22);
		vec3 c = mix(lit, dark, clamp((above - d) * 3.0 + 0.25, 0.0, 1.0));
		float a = d * (k == 0 ? 0.45 : 0.6);
		acc.rgb = acc.rgb * (1.0 - a) + c * a;
		acc.a = acc.a * (1.0 - a) + a;
	}
	COLOR = vec4(acc.rgb / max(acc.a, 0.0001), acc.a);
}
