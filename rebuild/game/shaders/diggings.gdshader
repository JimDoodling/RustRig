// One chunk of the diggings, drawn over the ground's cut face: the wall behind wherever earth has been dug
// out, and the loose dirt lying in the holes and heaped on the ground.
// TEXTURE holds one texel per cell of the dig grid, with a border of one cell all round.
//   R: 1 where the earth is dug out   G: 1 where loose dirt lies   B: that dirt's soil number / 255
// UV is (cells from the texture's left edge, cells up from its bottom edge).
shader_type canvas_item;

const int MAX_SOILS = 16;   // (12 in use since fresh snow was added)

uniform vec3 soil_light[MAX_SOILS];
uniform vec3 soil_dark[MAX_SOILS];
uniform sampler2D ground : filter_nearest, repeat_disable;  // the driven ground's picture of this chunk (see ground.gdshader)
uniform float bottom;                 // height of the texture's bottom edge above the ground chunk's base (m)
uniform float cell = 0.2;             // metres
uniform float column_width = 0.05;    // metres, of the driven ground's columns
uniform vec2 pattern_origin;          // where the texture's bottom-left corner sits in the pattern (m), kept small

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

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec4 here = texture(TEXTURE, UV / size);
	vec2 p = pattern_origin + UV * cell;
	// a cut edge is rough, not square
	float rough = (noise(p * 6.0) - 0.5) * 0.34 + (noise(p * 19.0) - 0.5) * 0.14;
	float dug = smoothstep(0.44, 0.56, here.r + here.g + rough);
	float loose = smoothstep(0.44, 0.56, here.g + rough);

	// the wall behind is the driven ground's own earth, which stands no higher than its surface
	float column = clamp((UV.x - 1.0) * cell / column_width, 0.0, 255.999);
	int k = int(floor(column));
	float surface = mix(texelFetch(ground, ivec2(k, 0), 0).r, texelFetch(ground, ivec2(k + 1, 0), 0).r, column - float(k));
	float depth = surface - (bottom + UV.y * cell);
	float under = clamp(depth / max(fwidth(depth), 1e-5) + 0.5, 0.0, 1.0);
	// in shadow, darkest close under an edge, with the marks of the tools
	float shade = 0.56 + 0.2 * (1.0 - smoothstep(0.5, 1.0, here.r + here.g));
	shade *= 0.93 + 0.07 * noise(vec2(p.x * 4.0 + p.y * 11.0, p.y * 3.0));
	float wall = dug * under * shade;

	// loose dirt: the soil of the nearest cell that holds any
	ivec2 corner = ivec2(floor(UV - 0.5));
	int soil = 0;
	float most = -1.0;
	for (int j = 0; j <= 1; j++) {
		for (int i = 0; i <= 1; i++) {
			ivec2 at = clamp(corner + ivec2(i, j), ivec2(0), ivec2(size) - 1);
			vec4 s = texelFetch(TEXTURE, at, 0);
			vec2 share = 1.0 - abs(UV - 0.5 - vec2(corner + ivec2(i, j)));
			if (share.x * share.y * s.g > most) {
				most = share.x * share.y * s.g;
				soil = int(s.b * 255.0 + 0.5);
			}
		}
	}
	float clods = noise(p * 8.0) * 0.55 + noise(p * 21.0) * 0.3 + noise(p * 47.0) * 0.15;
	vec3 dirt = mix(soil_dark[soil], soil_light[soil] * 1.08, smoothstep(0.15, 0.85, clods));
	dirt *= 0.9 + 0.1 * noise(p * 55.0);
	// lit along its top, where there is no more dirt above
	float above = texture(TEXTURE, (UV + vec2(0.0, 0.7)) / size).g;
	dirt *= mix(1.18, 0.9, smoothstep(0.3, 0.9, above));

	float alpha = loose + wall * (1.0 - loose);
	lamp_depth = depth;
	COLOR = vec4((dirt * loose + vec3(0.035, 0.025, 0.02) * wall * (1.0 - loose)) / max(alpha, 1e-4), alpha);
}
