// One chunk of ground seen side-on, drawn straight from the physics' own layer data.
// TEXTURE is the chunk as a small float image: one pixel per soil column across, one row per layer.
//   R: height of that layer's top above the chunk's base (m)   G: soil number   B: how far it is pressed (m)
//   A: 0 if there is no such layer, else how firm its soil lies there against its usual self (1 as usual, under 1 on a soft patch, over 1 on a hard one)
// UV is (column, metres above the chunk's base).
shader_type canvas_item;

const int MAX_SOILS = 16;   // (12 in use since fresh snow was added)
const int MAX_LAYERS = 4;

uniform vec3 soil_light[MAX_SOILS];
uniform vec3 soil_dark[MAX_SOILS];
uniform vec2 soil_style[MAX_SOILS];   // x: pattern (0 packed, 1 blocks, 2 grains, 3 wet, 4 pebbles, 5 none, 6 ropes, 7 clinker)   y: grain size in metres
uniform float soil_soft_paler[MAX_SOILS];  // 1 where a soil's soft patches are its pale ones (loose dry sand, fresh snow); 0 where they are its damp, dark ones
uniform float column_width = 0.05;
uniform vec2 pattern_origin;          // where this chunk's bottom-left corner sits in the pattern (m), kept small
// The top of the ground is the colour the map has for the land there, as the land behind the drive is: one
// country, not a strip of some other stuff laid through it. A soil keeps its pattern, its soft and hard
// patches and its light and shade, about that colour. Its own colour shows deeper down, under where the
// ground was laid: in the side of a cutting, and in a hole dug into it.
uniform sampler2D land_tint : filter_nearest, repeat_disable;   // for each column: the land's colour (r under 0: none here), and in a how high the ground was laid, above land_from; second row, r: how much of that colour the ground takes there (0 to 1)
uniform float land_from = 0.0;        // metres
uniform float land_share = 0.0;       // 0: this ground is on no map
const float LAND_WHOLE = 0.25;        // metres below where the ground was laid down to which it is all the land's colour,
const float LAND_GONE = 1.0;          // and from which it is all its soil's own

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

// Rounded stones scattered over cells: `share` of the cells have one, each of its own size (most small, a few
// large), lying flat (wider than tall, each by its own amount) and off its cell's middle. xy: where p is on
// the nearest stone (-1 to 1 across it, y up), z how much of the pixel is that stone, w a random number for it.
vec4 cobbles(vec2 p, float share) {
	vec2 i = floor(p), f = fract(p);
	vec4 found = vec4(0.0);
	float soft = max(fwidth(p.y), 1e-4);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			if (hash(i + g + 71.3) > share) {
				continue;
			}
			float id = hash(i + g + 5.3);
			float size = hash(i + g + 31.9);
			float radius = 0.2 + 0.32 * size * size;
			float flat_by = 0.58 + 0.36 * hash(i + g + 47.1);
			vec2 from = f - g - 0.5 - (vec2(hash(i + g), hash(i + g + 19.7)) - 0.5) * (1.0 - 2.0 * radius);
			from.y /= flat_by;
			float inside = 1.0 - smoothstep(radius - soft, radius + soft, length(from));
			if (inside > found.z) {
				found = vec4(from / radius, inside, id);
			}
		}
	}
	return found;
}

// A cobble's own colour: most grey-brown, some slate blue, some pale; round, lit from above and a little from
// the left, and darker round its edge.
vec3 cobble_colour(vec4 cobble, vec3 light, vec3 dark) {
	vec3 stone = mix(dark, light * 1.15, fract(cobble.w * 7.3));
	stone = mix(stone, vec3(0.42, 0.5, 0.56), 0.55 * step(0.72, cobble.w));
	stone = mix(stone, light * 1.3, 0.5 * step(cobble.w, 0.12));
	stone *= 0.84 + 0.3 * clamp(0.5 + 0.9 * cobble.y - 0.35 * cobble.x, 0.0, 1.0);
	// a stone is not a glass marble: freckled and blotched across its face
	stone *= 0.82 + 0.3 * noise(cobble.xy * 2.6 + cobble.w * 91.0) + 0.08 * (noise(cobble.xy * 9.0 + cobble.w * 37.0) - 0.5);
	return stone * (1.0 - 0.3 * smoothstep(0.55, 1.0, length(cobble.xy)));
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
	// A barge's deck (pattern 5, which is not drawn) ends square: the ground beside it is its own column,
	// no higher than that stands, and does not run up the deck's end as a sliver of soil.
	bool deck_here = int(soil_style[int(texelFetch(TEXTURE, ivec2(k, 0), 0).g + 0.5)].x + 0.5) == 5;
	bool deck_next = int(soil_style[int(texelFetch(TEXTURE, ivec2(k + 1, 0), 0).g + 0.5)].x + 0.5) == 5;
	bool beside_deck = deck_here != deck_next;
	if (beside_deck) {
		c = deck_here ? k + 1 : k;
	}
	float c_top = texelFetch(TEXTURE, ivec2(c, 0), 0).r;
	if (beside_deck) {
		surface = c_top;
		depth = surface - UV.y;
	}
	// (and the deeper a seam lies, the more it wanders: no layer under the ground ends along a ruled line)
	float ragged = depth + (noise(p * 17.0) - 0.5) * 0.03 + ((noise(p * 1.9 + 3.3) - 0.5) * 0.5 + (noise(p * 0.45 + 8.1) - 0.5) * 0.9) * smoothstep(0.25, 2.5, depth);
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
		// No joint is a ruled line and the blocks are no neat tiles: the rock is pulled about first, at two
		// sizes, so each joint wanders; a joint is open for a stretch and tight for the next; and a block's
		// own shade is only part of its colour, so where its joints are tight it is no flat shape.
		vec2 q = vec2(p.x * 0.55, p.y + 0.12 * noise(p * 0.7)) / grain;
		q += 0.5 * vec2(noise(q * 1.3 + 4.1) - 0.5, noise(q * 1.3 + 21.3) - 0.5) + 0.12 * vec2(noise(q * 5.7 + 9.2) - 0.5, noise(q * 5.7 + 33.7) - 0.5);
		vec3 cell = cells(q);
		colour = mix(dark, light, 0.35 + 0.3 * cell.z + 0.35 * fbm(q * 1.9 + 13.0)) * (0.9 + 0.2 * patch);
		float joint = (1.0 - smoothstep(0.0, 0.05, cell.y)) * smoothstep(0.32, 0.55, noise(q * 2.1 + 57.0));
		colour *= 1.0 - 0.45 * joint;
		colour *= 0.94 + 0.06 * sin((p.y + 0.3 * noise(p * 0.4)) * 34.0);
	} else if (pattern == 2) {     // grains: loose sand, wind-laid
		colour = mix(colour, light * 1.06, 0.35 * step(0.6, speck));
		colour *= 0.96 + 0.04 * sin((p.y + 0.08 * noise(p * 1.5)) * 70.0);
	} else if (pattern == 3) {     // wet: dark and smeared
		colour = mix(dark, light, smoothstep(0.3, 0.7, fbm(vec2(p.x * 1.2, p.y * 4.0) / grain)));
		colour *= 0.92 + 0.08 * speck;
	} else if (pattern == 4) {     // pebbles: water-rounded cobbles as a stream leaves them, packed in grit
		// no two alike and none in a row: the bed they lie in is bent this way and that, a few big stones lie
		// among the many middling ones, and small pebbles fill between
		// (the bed is only shifted, never bent within a stone: a bend that runs through a stone shears it into a
		// leaning, smeared egg, which is what Jim saw as "warped". Each size sits on its own grid, a
		// little squashed so stones lie flat as water left them, the same squash everywhere so none leans)
		vec2 q = p / grain;
		q.y += 0.6 * noise(vec2(q.x * 0.045, 3.1));
		colour *= 0.6;
		vec4 pebble = cobbles(q * vec2(2.6, 3.6) + vec2(5.7, 1.3), 0.55);
		colour = mix(colour, cobble_colour(pebble, light, dark) * 0.9, pebble.z);
		vec4 cobble = cobbles(q * vec2(1.15, 1.6) + vec2(0.4, 7.9), 0.62);
		colour = mix(colour, cobble_colour(cobble, light, dark), cobble.z);
		vec4 boulder = cobbles(q * vec2(0.55, 0.76) + 11.3, 0.22);
		colour = mix(colour, cobble_colour(boulder, light, dark), boulder.z);
	} else if (pattern == 6) {     // ropes: smooth lava (pahoehoe), cut through: flow lobe lying on flow lobe
		// each lobe a flattened pillow with a thin dark glassy rind, a paler chilled band inside that and a
		// grey heart pocked with gas holes
		// (long and thin, draped over the ones below: the cells are pulled about at three sizes, so no edge is straight)
		vec2 q = vec2(p.x * 0.26, p.y + 0.25 * noise(vec2(p.x * 0.35, 7.7))) / grain;
		q += 0.55 * vec2(noise(q * 0.8 + 4.1) - 0.5, noise(q * 0.8 + 21.3) - 0.5) + 0.22 * vec2(noise(q * 2.9 + 9.2) - 0.5, noise(q * 2.9 + 33.7) - 0.5)
				+ 0.07 * vec2(noise(q * 8.3 + 2.2) - 0.5, noise(q * 8.3 + 41.0) - 0.5);
		vec3 cell = cells(q);
		colour = mix(dark, light, 0.26 + 0.16 * cell.z + 0.32 * fbm(q * 2.3 + 13.0));
		colour = mix(colour, light, 0.22 * smoothstep(0.03, 0.07, cell.y) * (1.0 - smoothstep(0.07, 0.2, cell.y)));
		colour *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.035, cell.y)) * smoothstep(0.2, 0.5, noise(q * 1.7 + 57.0));
		colour *= 1.0 - 0.22 * step(0.94, hash(floor(p * 55.0))) * smoothstep(0.08, 0.2, cell.y);
	} else if (pattern == 7) {     // clinker: rubble lava (a'a): sharp broken pieces of every size, black gaps between
		vec2 q = p / grain;
		q += 0.3 * vec2(noise(q * 1.7 + 4.1) - 0.5, noise(q * 1.7 + 21.3) - 0.5);
		vec3 big = cells(q);
		vec3 small = cells(q * 2.7 + 9.1);
		float fine = smoothstep(0.42, 0.5, noise(q * 0.8 + 31.0));   // here big blocks, there small cinders
		float shade = fract(mix(big.z, small.z, fine) * 7.3);
		colour = mix(dark, light, 0.12 + 0.88 * shade * shade);
		colour = mix(colour, vec3(0.36, 0.21, 0.15), 0.6 * step(0.84, mix(big.z, small.z, fine)));   // a rusted piece here and there
		colour *= 1.0 - 0.75 * (1.0 - smoothstep(0.0, 0.07, mix(big.y, small.y, fine)));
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

	if (land_share > 0.0) {
		vec4 here = texelFetch(land_tint, ivec2(k, 0), 0), next = texelFetch(land_tint, ivec2(k + 1, 0), 0);
		if (here.r >= 0.0 && next.r >= 0.0 && pattern != 5) {
			vec4 land = mix(here, next, t);
			float below = land_from + land.a - p.y + (noise(p * 6.0) - 0.5) * 0.16;   // (the seam is ragged)
			float fades = mix(texelFetch(land_tint, ivec2(k, 1), 0).r, texelFetch(land_tint, ivec2(k + 1, 1), 0).r, t);   // (it fades out toward where it ends)
			float share = land_share * fades * (1.0 - smoothstep(LAND_WHOLE, LAND_GONE, below));
			colour *= mix(vec3(1.0), clamp(land.rgb / max(0.5 * (light + dark), vec3(0.02)), 0.25, 4.0), share);
		}
	}

	if (pattern == 6) {
		// smooth lava's glassy skin shines silver, brightest along the backs of its ropes (finger-thick folds)
		float ropes = 0.5 + 0.5 * sin(p.x * 140.0 + 5.0 * noise(vec2(p.x * 1.3, 2.7)));
		ropes = mix(0.6, ropes, clamp(1.0 - fwidth(p.x) * 60.0, 0.0, 1.0));
		colour = mix(colour, vec3(0.6, 0.62, 0.66), 0.5 * (1.0 - smoothstep(0.0, 0.07, depth)) * ropes * float(layer == 0));
	}

	float edge = max(fwidth(depth), 1e-5);
	lamp_depth = depth;
	// pattern 5 is not ground at all (a barge's deck, which has its own picture): nothing is drawn of it
	COLOR = vec4(colour, pattern == 5 ? 0.0 : clamp(depth / edge + 0.5, 0.0, 1.0));
}
