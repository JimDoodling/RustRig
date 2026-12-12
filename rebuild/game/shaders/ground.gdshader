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
// The rocks and logs lying on this chunk (Rubble), each its own outline: one row of PIECE_TEXELS texels each.
//   0: its middle across from the chunk's left (m), its middle's height (m above the sea), how far its outline
//      reaches from its middle at most (m), its form (Rubble.FORMS: 0 round, 1 blocky, 2 angular, 3 slab,
//      4 dome, 5 spiky, 6 log, 7 root)
//   1: its light colour, and a random number of its own   2: its dark colour, and the height of its foot (m above the sea)
//   3: lichen, moss, varnish, speckle   4: bands, holes, hollow, bark (each 0 to 1)
//   5 on: its outline: RADII radii, shares of its reach, from straight along the ground going round upward
uniform sampler2D pieces : filter_nearest, repeat_disable;
uniform int piece_count = 0;
const int PIECE_TEXELS = 17;
const float RADII = 48.0;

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

float piece_radius(int row, float a) {
	float at = a / 6.2831853 * RADII;
	int i0 = int(floor(at)) % int(RADII);
	int i1 = (i0 + 1) % int(RADII);
	float r0 = texelFetch(pieces, ivec2(5 + i0 / 4, row), 0)[i0 % 4];
	float r1 = texelFetch(pieces, ivec2(5 + i1 / 4, row), 0)[i1 % 4];
	return mix(r0, r1, fract(at));
}

// A rock or a log, painted where p (m from its middle) lies in it. s: how far out it is (0 middle, 1 edge).
vec3 paint_piece(int row, vec2 p, float s, float reach, float form_f) {
	vec4 a1 = texelFetch(pieces, ivec2(1, row), 0);
	vec4 a2 = texelFetch(pieces, ivec2(2, row), 0);
	vec4 marks = texelFetch(pieces, ivec2(3, row), 0);   // lichen, moss, varnish, speckle
	vec4 more = texelFetch(pieces, ivec2(4, row), 0);    // bands, holes, hollow, bark
	vec3 light = a1.rgb, dark = a2.rgb;
	float id = a1.a;
	int form = int(form_f + 0.5);
	vec2 own = p + vec2(id * 53.0, id * 31.0);            // its own place in every pattern
	float angle = atan(p.y, p.x);
	vec3 colour;
	if (form >= 6) {
		// a log or a root seen end on: bark round a face of wood with its growth rings, split by checks
		// that run in from the bark, and an old one's heart rotted or eaten out
		float bark_band = (form == 7 ? 0.35 : clamp(0.025 / max(reach, 0.05) + 0.05, 0.06, 0.16));
		float rings = sin((s * reach / 0.018 + 0.6 * noise(vec2(angle * 3.0, id * 9.0))) * 6.2831853);
		vec3 wood = mix(light, light * 0.82, 0.5 + 0.5 * rings);
		wood = mix(wood, dark * 1.3, 0.35 * smoothstep(0.2, 0.0, s));             // the heart is darker
		wood = mix(wood, light * 1.12, 0.3 * smoothstep(1.0 - bark_band - 0.08, 1.0 - bark_band, s));   // and the sapwood paler
		float check = 0.0;
		for (int c = 0; c < 4; c++) {
			float way = hash(vec2(id * 17.0, float(c))) * 6.2831853;
			float off = abs(sin(angle - way)) * s * reach;
			float open = 0.004 + 0.01 * hash(vec2(id, float(c) + 3.0));
			check = max(check, (1.0 - smoothstep(open * 0.5, open, off)) * step(0.0, cos(angle - way)) * smoothstep(0.15, 0.5, s) * step(hash(vec2(id * 5.0, float(c))), 0.7));
		}
		wood *= 1.0 - 0.6 * check;
		float furrows = noise(vec2(angle * 22.0, s * 4.0 + id * 7.0));
		vec3 bark = mix(dark * 0.75, dark * 1.35, furrows);
		bool has_bark = noise(vec2(angle * 1.7 + id * 11.0, 2.0)) < more.w * 1.15;
		colour = (s > 1.0 - bark_band && has_bark) ? bark : wood;
		if (s > 1.0 - bark_band && !has_bark) {
			colour = mix(wood, light * 0.9, 0.5);   // bare weathered wood, grey at the edge
		}
		if (hash(vec2(id * 3.1, 9.0)) < more.z) {   // hollow: rotted or eaten out, ragged
			float hole = (0.16 + 0.3 * hash(vec2(id, 21.0))) * (1.0 + 0.5 * (noise(vec2(angle * 3.0, id * 3.0)) - 0.5));
			vec3 rot = mix(dark * 0.3, dark * 0.75, smoothstep(hole * 0.4, hole, s) * noise(p * 60.0));   // crumbled rotten wood, dark at the bottom of the hole
			colour = mix(colour, rot, 1.0 - smoothstep(hole - 0.04, hole, s));
		}
		// it is round: lit from above and the left, darker underneath
		colour *= 0.85 + 0.3 * clamp(0.5 + 0.5 * (0.75 * p.y - 0.4 * p.x) / max(reach, 0.01), 0.0, 1.0) * smoothstep(0.6, 1.0, s) + 0.15 * (1.0 - smoothstep(0.6, 1.0, s));
		float mossy = marks.y * smoothstep(0.1, 0.7, sin(angle)) * smoothstep(0.75, 0.95, s) * step(0.45, noise(own * 30.0));
		colour = mix(colour, vec3(0.28, 0.4, 0.14) * (0.8 + 0.4 * noise(own * 60.0)), mossy);
		return colour;
	}
	// rock: its shape lit as a solid, broken into faces (more for broken rock, few for rounded), with the
	// marks of its kind: crystals, bedding, gas holes, desert varnish, lichen and moss
	float bulge = (form == 1 || form == 3) ? pow(s, 4.0) : (form == 4 ? s * s * 0.6 : s * s);
	vec2 out_way = normalize(p + vec2(0.0, 1e-4));
	vec3 n = normalize(vec3(out_way * bulge, sqrt(max(1.0 - bulge * bulge, 0.02)) + (form == 4 ? 0.6 : 0.0)));
	float face_size = (form == 2 || form == 5) ? 0.35 : (form == 1 || form == 3 ? 0.55 : 0.8);
	vec2 fq = own / max(reach * face_size, 0.05);
	fq += 0.35 * vec2(noise(fq * 1.3 + 4.1) - 0.5, noise(fq * 1.3 + 21.3) - 0.5);
	vec3 face = cells(fq);
	float faceted = (form == 2 || form == 5) ? 0.55 : (form == 1 || form == 3 ? 0.35 : (form == 4 ? 0.1 : 0.22));
	vec2 tilt_way = vec2(hash(vec2(face.z, 3.3)), hash(vec2(face.z, 7.7))) - 0.5;
	n = normalize(n + vec3(tilt_way * faceted, 0.0));
	vec3 sun = normalize(vec3(-0.45, 0.7, 0.55));
	float lit = clamp(dot(n, sun), 0.0, 1.0);
	float tone = 0.15 + 0.85 * lit;
	colour = mix(dark, light, clamp(tone * (0.85 + 0.3 * fbm(own * 3.0 / max(reach, 0.1))), 0.0, 1.15));
	colour *= 0.92 + 0.16 * face.z;
	// edges between faces: a fine dark crease, wider where the rock is cracked
	float crease = 1.0 - smoothstep(0.0, 0.04, face.y);
	colour *= 1.0 - (0.15 + 0.35 * step(0.7, face.z)) * crease * faceted * 2.0;
	if (marks.w > 0.0) {   // crystals: black mica and pale feldspar, a few millimetres each
		float grain = hash(floor(own * 140.0));
		colour = mix(colour, colour * 0.45, marks.w * 0.6 * step(0.82, grain));
		colour = mix(colour, colour * 1.25, marks.w * 0.5 * step(grain, 0.1));
	}
	if (more.x > 0.0) {   // bedding: fine lines across it, the way it was laid
		float bed = sin((p.y + 0.04 * noise(own * 4.0)) / 0.035 * 6.2831853 * 0.25);
		colour *= 1.0 - more.x * 0.12 * smoothstep(0.6, 1.0, bed);
		colour *= 1.0 - more.x * 0.1 * smoothstep(0.85, 1.0, abs(sin(p.y / 0.13 + id * 9.0)));
	}
	if (more.y > 0.0) {   // gas holes and pits
		vec4 hole = cobbles(own * 18.0, 0.25 * more.y);
		colour = mix(colour, dark * 0.35, hole.z * 0.85);
	}
	if (marks.z > 0.0) {  // desert varnish: dark and glossy over its top, streaked down its sides
		float streak = noise(vec2(own.x * 12.0, own.y * 1.5));
		float over = smoothstep(-0.2, 0.6, out_way.y) * smoothstep(0.35, 0.65, streak + 0.3 * out_way.y);
		colour = mix(colour, vec3(0.16, 0.09, 0.06) + 0.2 * colour, marks.z * 0.75 * over);
	}
	if (marks.x > 0.0) {  // lichen: rosettes of pale grey-green, and orange here and there
		vec4 spot = cobbles(own * 16.0 + vec2(noise(own * 5.0) * 2.0, 0.0), marks.x * 0.45);
		vec3 kind = hash(vec2(spot.w, 4.0)) < 0.3 ? vec3(0.82, 0.52, 0.18) : vec3(0.72, 0.75, 0.62);
		colour = mix(colour, kind * (0.7 + 0.3 * lit), spot.z * 0.8 * smoothstep(-0.4, 0.3, out_way.y));
	}
	if (marks.y > 0.0) {  // moss over its top, thick and soft
		float cap = smoothstep(0.1, 0.6, out_way.y) * smoothstep(0.35, 0.6, noise(own * 6.0) + 0.3 * out_way.y);
		colour = mix(colour, vec3(0.24, 0.36, 0.12) * (0.75 + 0.45 * noise(own * 45.0)) * (0.7 + 0.5 * lit), marks.y * cap);
	}
	// darker into the hollows round its edge
	colour *= 1.0 - 0.25 * smoothstep(0.8, 1.0, s) * (1.0 - lit);
	return colour;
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

	// rocks and logs lying here, over whatever soil is about them (the last listed is the nearest)
	vec2 here_m = vec2(column * column_width, UV.y);
	float shade = 1.0;
	for (int i = 0; i < piece_count; i++) {
		vec4 a0 = texelFetch(pieces, ivec2(0, i), 0);
		vec2 d = here_m - vec2(a0.x, a0.y - pattern_origin.y);
		float reach = a0.z;
		if (abs(d.x) > reach * 1.25 || abs(d.y) > reach * 1.25) {
			continue;
		}
		float a = atan(d.y, d.x);
		a = a < 0.0 ? a + 6.2831853 : a;
		float r = piece_radius(i, a) * reach;
		float dist = length(d);
		float soft = max(fwidth(dist), 1e-4);
		float inside = 1.0 - smoothstep(r - soft, r + soft, dist);
		float foot = texelFetch(pieces, ivec2(2, i), 0).a - pattern_origin.y;
		if (inside > 0.0) {
			vec3 piece = paint_piece(i, d, dist / max(r, 1e-4), reach, a0.w);
			// what is under the ground is seen cut through, in the dark of the earth about it
			float under = smoothstep(0.0, 0.12, (foot - here_m.y) + (noise(here_m * 9.0) - 0.5) * 0.06);
			piece = mix(piece, piece * 0.55 * mix(vec3(1.0), colour / max(max(colour.r, colour.g), 0.05), 0.3), under);
			colour = mix(colour, piece, inside);
		} else if (dist < r + 0.12 * reach + 0.04 && here_m.y < foot + 0.15 * reach && here_m.y > foot - 0.1) {
			shade = min(shade, 0.65 + 0.35 * smoothstep(0.0, 0.12 * reach + 0.04, dist - r));   // its shadow on the ground at its foot
		}
	}
	colour *= shade;

	float edge = max(fwidth(depth), 1e-5);
	lamp_depth = depth;
	// pattern 5 is not ground at all (a barge's deck, which has its own picture): nothing is drawn of it
	COLOR = vec4(colour, pattern == 5 ? 0.0 : clamp(depth / edge + 0.5, 0.0, 1.0));
}
