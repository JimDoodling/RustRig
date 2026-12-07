// One chunk of ground seen side-on, drawn straight from the physics' own layer data.
// TEXTURE is the chunk as a small float image: one pixel per soil column across, one row per layer.
//   R: height of that layer's top above the chunk's base (m)   G: soil number   B: how far it is pressed (m)
//   A: 0 if there is no such layer, else how firm its soil lies there against its usual self (1 as usual, under 1 on a soft patch, over 1 on a hard one)
// UV is (column, metres above the chunk's base).
shader_type canvas_item;

const int MAX_SOILS = 8;
const int MAX_LAYERS = 4;

uniform vec3 soil_light[MAX_SOILS];
uniform vec3 soil_dark[MAX_SOILS];
uniform vec2 soil_style[MAX_SOILS];   // x: pattern (0 packed, 1 blocks, 2 grains, 3 wet, 4 pebbles)   y: grain size in metres
uniform float soil_soft_paler[MAX_SOILS];  // 1 where a soil's soft patches are its pale ones (loose dry sand, fresh snow); 0 where they are its damp, dark ones
uniform float column_width = 0.05;
uniform vec2 pattern_origin;          // where this chunk's bottom-left corner sits in the pattern (m), kept small

#include "res://shaders/lamp_skin.gdshaderinc"

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return 0.55 * noise(p) + 0.3 * noise(p * 2.03 + 7.1) + 0.15 * noise(p * 4.1 + 3.7);
}

// x: distance to the nearest cell centre, y: distance to the nearest cell wall, z: a random number for the cell
vec3 cells(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float nearest = 8.0, second = 8.0, id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 centre = g + vec2(hash(i + g), hash(i + g + 19.7)) - f;
			float d = dot(centre, centre);
			if (d < nearest) {
				second = nearest;
				nearest = d;
				id = hash(i + g + 5.3);
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec3(sqrt(nearest), sqrt(second) - sqrt(nearest), id);
}

void fragment() {
	float column = clamp(UV.x, 0.0, 255.999);
	int k = int(floor(column));
	float t = column - float(k);
	float surface = mix(texelFetch(TEXTURE, ivec2(k, 0), 0).r, texelFetch(TEXTURE, ivec2(k + 1, 0), 0).r, t);
	float depth = surface - UV.y;
	vec2 p = pattern_origin + vec2(column * column_width, UV.y);

	// Layers belong to whole columns; a little noise decides which neighbour a pixel takes them from,
	// so seams between soils are ragged instead of stepped.
	int c = t + (noise(p * 23.0) - 0.5) * 0.8 > 0.5 ? k + 1 : k;
	float c_top = texelFetch(TEXTURE, ivec2(c, 0), 0).r;
	float ragged = depth + (noise(p * 17.0) - 0.5) * 0.03;
	int soil = 0;
	float pressed = 0.0;
	float firm = 1.0;
	float into = depth;        // metres below the top of the layer this pixel is in
	int layer = 0;
	for (int l = 0; l < MAX_LAYERS; l++) {
		vec4 s = texelFetch(TEXTURE, ivec2(c, l), 0);
		if (s.a < 0.25) {
			break;
		}
		float layer_top = c_top - s.r;
		if (l == 0 || ragged >= layer_top) {
			soil = int(s.g + 0.5);
			pressed = s.b;
			firm = s.a;
			into = depth - layer_top;
			layer = l;
		}
	}

	vec3 light = soil_light[soil], dark = soil_dark[soil];
	int pattern = int(soil_style[soil].x + 0.5);
	float grain = soil_style[soil].y;
	float patch = fbm(p / grain);
	vec3 colour = mix(dark, light, smoothstep(0.25, 0.75, patch));
	float speck = hash(floor(p * 90.0));

	if (pattern == 1) {            // blocks: jointed rock with bedding
		vec2 q = vec2(p.x * 0.55, p.y + 0.12 * noise(p * 0.7)) / grain;
		vec3 cell = cells(q);
		colour = mix(dark, light, 0.25 + 0.75 * cell.z) * (0.9 + 0.2 * patch);
		colour *= mix(0.55, 1.0, smoothstep(0.0, 0.05, cell.y));
		colour *= 0.94 + 0.06 * sin((p.y + 0.3 * noise(p * 0.4)) * 34.0);
	} else if (pattern == 2) {     // grains: loose sand, wind-laid
		colour = mix(colour, light * 1.06, 0.35 * step(0.6, speck));
		colour *= 0.96 + 0.04 * sin((p.y + 0.08 * noise(p * 1.5)) * 70.0);
	} else if (pattern == 3) {     // wet: dark and smeared
		colour = mix(dark, light, smoothstep(0.3, 0.7, fbm(vec2(p.x * 1.2, p.y * 4.0) / grain)));
		colour *= 0.92 + 0.08 * speck;
	} else if (pattern == 4) {     // pebbles
		vec3 cell = cells(p / grain * vec2(1.0, 1.5));
		vec3 stone = mix(dark, light * 1.15, cell.z);
		colour = mix(colour * 0.8, stone, smoothstep(0.05, 0.14, cell.y) * step(0.3, cell.z));
	} else {                        // packed: hard dirt with faint bedding and a few stones
		colour *= 0.95 + 0.05 * sin((p.y + 0.15 * noise(p * 0.8)) * 26.0);
		colour = mix(colour, light * 1.1, 0.5 * step(0.975, speck));
	}

	// deeper is darker; pressed soil is darker and smoother at its top
	colour *= mix(1.0, 0.6, smoothstep(0.0, 5.0, depth));
	float packed = clamp(pressed / 0.06, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.1, into)) * float(layer == 0);
	colour *= 1.0 - 0.28 * packed;
	// the sunlit skin of the surface
	float skin = 1.0 - smoothstep(0.0, 0.035, depth);
	colour = mix(colour, light * (pattern == 3 ? 1.5 : 1.22), skin * 0.6);
	// A driver can read the ground ahead: most soils lie damp and dark where they are soft and dry and pale
	// where they are hard; sand and snow the other way about, loose and pale or packed and dark.
	float damp = firm < 1.0 ? (1.0 - firm) * 2.0 : 1.0 - firm;   // 1 on the softest patch there can be, -1 on the hardest
	damp = soil_soft_paler[soil] > 0.5 ? -damp : damp;
	colour *= 1.0 - 0.5 * clamp(damp, 0.0, 1.0);
	colour = mix(colour, light * 1.1, 0.8 * clamp(-damp, 0.0, 1.0));

	float edge = max(fwidth(depth), 1e-5);
	lamp_depth = depth;
	COLOR = vec4(colour, clamp(depth / edge + 0.5, 0.0, 1.0));
}
