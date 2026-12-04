shader_type canvas_item;
// Sub-cell detail for the terrain. The sim hands over one pixel per 0.25 m cell (chunk sprites) plus flat-coloured
// triangles for the smooth boundary cells (fill meshes); this adds everything finer than a cell, from noise in world
// metres so it lines up across chunks and both node kinds:
//   - organic cell edges: the sprite is sampled through a small noise warp, so whole cells lose their square outline
//   - grain (~5 cm) and mottling (~0.7 m), scattered pebbles, faint strata, and cracks in rock (grey, unsaturated cells)
// Rendering only: collision and digging still use the cells.

uniform float ppm = 34.0;            // pixels per metre of the world node (main.gd PPM)
uniform bool warp_cells = false;     // chunk sprites only: warp the cell lookup
uniform float strength = 1.0;        // 0 turns all detail off

varying vec2 world_m;
varying vec4 vtint;                  // the node's modulate (a biome's ground tint), kept through the cell warp

void vertex() {
	vec2 c = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	world_m = vec2(c.x, -c.y) / ppm;   // the world node is scaled (PPM, -PPM): back to metres, y up
	vtint = COLOR;
}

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

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + 17.17));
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
	for (int k = 0; k < 3; k++) {
		a += amp * vnoise(p);
		p = p * 2.03 + 11.7;
		amp *= 0.5;
	}
	return a / 0.875;
}

// cellular noise: x = distance to the nearest feature point, y = to the second nearest, z = that cell's random value
vec3 cells(vec2 p, out vec2 rel) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	rel = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + hash2(i + o) * 0.85 - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				rel = r;
				id = hash(i + o + 3.1);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(sqrt(d1), sqrt(d2), id);
}

void fragment() {
	vec4 col = COLOR;
	if (warp_cells) {
		// look the cell up through a warp of up to ~0.4 cell, but never pull air into solid ground (or the reverse)
		vec2 w = vec2(vnoise(world_m * 5.0), vnoise(world_m * 5.0 + 31.0)) - 0.5;
		vec4 alt = texture(TEXTURE, UV + w * TEXTURE_PIXEL_SIZE * 0.8);
		if (alt.a > 0.99 && col.a > 0.99) {
			col.rgb = alt.rgb * vtint.rgb;
		}
	}
	if (col.a > 0.01 && strength > 0.0) {
		float mx = max(col.r, max(col.g, col.b));
		float sat = mx - min(col.r, min(col.g, col.b));
		float rock = (1.0 - smoothstep(0.03, 0.10, sat)) * step(0.08, mx);   // grey stone, not black bedrock or air
		float grain = fbm(world_m * 20.0) - 0.5;
		float mottle = fbm(world_m * 1.4 + 5.0) - 0.5;
		float strata = sin(world_m.y * 3.3 + fbm(vec2(world_m.x * 0.25, world_m.y * 0.4)) * 7.0);
		float shade = 1.0 + grain * 0.24 + mottle * 0.14 + strata * 0.035;
		// pebbles: some cellular cells hold a small stone (radius ~5-8 cm), shaded as a dome lit from the upper left,
		// sitting in a soft contact shadow
		vec2 rel;
		vec3 pc = cells(world_m * 3.4, rel);
		float has = step(0.8, pc.z);
		float pr = 0.1 + (pc.z - 0.8) * 1.0;                             // 3-9 cm, the rarer the bigger
		float peb = has * (1.0 - smoothstep(pr - 0.03, pr, pc.x));
		float rim = has * (1.0 - smoothstep(pr, pr + 0.07, pc.x)) * (1.0 - peb);
		vec2 nrm = -rel / pr;                                            // dome normal (xy), centre -> this point
		float light = 0.72 + 0.55 * clamp(dot(nrm, normalize(vec2(-0.55, 1.0))), -1.0, 1.0);
		vec3 stone = mix(col.rgb, vec3(dot(col.rgb, vec3(0.33))) * 1.45 + 0.1, 0.6) * light;
		// cracks: where the two nearest feature points are almost equally far, in rock only
		vec2 crel;
		vec3 cr = cells(world_m * 2.2 + 40.0, crel);
		float crack = rock * (1.0 - smoothstep(0.0, 0.06, cr.y - cr.x)) * 0.55;
		vec3 c = col.rgb * shade;
		c = mix(c, stone * (1.0 + (fbm(world_m * 40.0) - 0.5) * 0.25), peb * 0.85 * strength);
		c *= 1.0 - rim * 0.18 * strength;
		c *= 1.0 - crack * strength;
		col.rgb = mix(col.rgb, c, strength);
	}
	COLOR = col;
}
