// The plants, rocks and mounds standing on one band of the land beside the route: the ground between one
// strip of the backdrop and the next strip nearer the eye. Every one is a picture standing upright on the
// ground at its own place, drawn at its real size as the backdrop's eye sees it: a tree twice as far away
// is half as tall on the screen. Where the ground is, is worked out exactly as backdrop.gdshader draws it,
// and not only under its middle: a thing is set on the lowest ground under the whole of its foot, and a
// rock, log or mound is leant to the slope between the two ends of it, so no end hangs in the air.
//
// One of these is one instance of a MultiMesh of unit squares. What it is and where, is in its transform:
//   origin          metres along the route from the batch's own start, and metres out from the route
//   first axis      how many times its picture's own size it is, and which picture (a place in `pictures`)
//   second axis     1 if the picture is turned to face the other way (plus twice the thing's season: see
//                   below), and how far a rock, log or mound is
//                   sunk in the ground: a share of sink_most of its height. What is under the ground is not drawn.
//                   From 1 up that number is something else: 1 and the metres of flood water standing over the
//                   thing's foot. The ground found for it is then the water, and it is let down to the ground under
//                   the water and cut off at the water's face: a flood stands over what grows, it does not lift it.
// and its custom data: a tint (r, g, b) and where it is in its sway (a).
// The batch's node is moved along x each frame to where the batch starts, in metres from the eye.
//
// `pictures` has six pixels for each picture, one under another:
//   pixels to a metre, the column of the plant's middle, the row of the ground it stands on, its layer in the sheet
//   its left, top, right and bottom edges within its cell
//   which sheet, the cell's width and height, how much it sways in the wind (share of its height)
//   the columns between which it meets the ground, and 1 if it lies on the ground and takes its slope
//   the layer of its bare twin (the same tree with its leaves left off; -1 none), how its kind keeps its leaves
//   the colour its leaves turn in autumn
//
// The season on a thing (ScatterField.season_code) is a whole number: its share of its leaves (0..31), how far
// they have turned to autumn colour (0..31, times 32), how deep snow lies on it (0..15, times 1024) and how frozen
// the water is (0..3, times 16384). Where a tree has a bare twin, its leaves are the pixels where the two differ:
// they turn to the kind's autumn colour, keeping their light and shade, and thin away in clumps until only the
// twin's branches are left. Snow lies along the upper edges of whatever is solid (where the picture is clear just
// above a pixel) and, deeper, over everything that faces the sky (the sunlit tops the painter made lighter).
shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;

#include "res://shaders/land_shape.gdshaderinc"

const float SMALLEST = 1.5;   // pixels tall on the screen at which a plant has faded out; at twice this it is whole
const float SWAY_PER_S = 1.3; // how fast things sway (radians a second, about)
const float SWAY_FROM = 20.0; // pixels tall at which a plant begins to sway; at three times this it sways in full
const float STEEPEST = 0.5;   // the most a thing lying on a slope is leant to it (rise for run); on steeper ground it is sunk in at the high end
const float FOOT_PX = 3.0;    // a foot narrower than this on the screen is on one piece of ground
const float SINKS_FROM = 0.03; // a thing sunk less than this share of its height is left standing on the ground, shadow and all
const float BURIED_SHADE = 0.55; // how dark a sunk thing is where it meets the ground,
const float BURIED_BAND = 0.07;  // fading out this share of its height above that
const float WET_BAND = 0.045;    // (and above the face of flood water it stands in,
const float WET_SHADE = 0.42;    // where it is wet and darker still)
const float MIRRORED = 4.0;      // what stands in flood water is mirrored in it this many times the water's depth down the screen from its face,
const float MIRRORED_LEAST = 0.8;    // and no less than this (metres),
const float MIRRORED_MOST = 3.5;     // nor more than this, nor than it stands above the water: the water it stands in may not reach far
const float MIRROR_DARK = 0.42;   // how dark the thing is in the water's mirror, of its own colour,
const float MIRROR_SOLID = 0.7;  // and how much of the water it hides there, at the foot of the thing
const float IN_SKY = 3.0;     // a thing whose foot is twice this many pixels above the land drawn there is left out
const float FIRMEST = 1.6;    // the most a small picture's thin edges are firmed up: more makes hard-edged blocks of them

uniform sampler2DArray sheet_t : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray sheet_w : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray sheet_m : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray sheet_s : filter_linear_mipmap, repeat_disable;
uniform sampler2D pictures : filter_nearest, repeat_disable;
uniform sampler2DArray glow_sheet : filter_linear_mipmap, repeat_disable;   // the light a picture gives off at night (a town's lit windows and signs)
uniform float glows = 0.0;   // 1 where there is a glow_sheet
uniform vec2 screen = vec2(1920.0, 1080.0);  // pixels
uniform float per_m = 100.0;                 // pixels to a metre at the drive itself
uniform vec3 haze = vec3(0.86, 0.82, 0.74);
uniform float haze_per_m = 0.0001;
uniform float wind = 1.0;
global uniform vec3 daylight;     // what the time of day makes of a thing's own colour,
global uniform vec3 haze_light;   // and of the haze it is lost in far off
global uniform vec4 fog;          // the weather's fog: its colour, how much of the view it takes a metre (Weather)
global uniform float gust;        // the weather's wind: the sway is this many times the calm's
#include "res://shaders/lamps.gdshaderinc"   // and the rig's lamps: lamplit()
uniform float sink_most = 0.95;   // the most of its height a rock, log or mound is sunk in the ground
const vec3 SNOW = vec3(0.93, 0.95, 0.99);     // lying snow (as Seasons.SNOW_WHITE),
const vec3 SNOW_SHADE = vec3(0.70, 0.76, 0.88); // and in its own shade
const vec3 FROST = vec3(0.80, 0.86, 0.93);    // hoar frost and glaze on stone and wood in the frozen months
const vec3 FRESH = vec3(0.62, 0.86, 0.30);    // new spring leaves
const float CLUMP_PX = 7.0;   // picture pixels across a clump of leaves that falls as one
const float LEAF_TONE = 0.36; // the brightness of a leaf drawn in its kind's autumn colour as it is

varying vec3 where;          // where in the sheet this pixel is: x, y within the layer (0..1), the layer
varying flat float sheet;
varying flat vec4 look;      // tint (rgb) and how solid (a)
varying flat float lost;     // share of its colour gone to the haze
varying flat float fogged;   // and to the fog
varying flat vec3 cut;       // where the ground cuts a sunk thing off, down the sheet's layer (over 1: nowhere); a screen pixel in that measure; the shaded band
varying flat vec3 mirror;    // for what stands in flood water: 1, how far down the layer its mirrored self reaches below the water's face, a screen pixel across the layer
varying flat float firm;     // how much to firm up thin edges: small far pictures would fade to nothing otherwise
varying vec3 lamp_place;     // where this pixel of the thing is, as lamplit() wants it
varying flat vec4 leafing;   // share of its leaves, how far turned, its bare twin's layer (-1 none), its own number (0..1)
varying flat vec4 turns_to;  // the autumn colour, and 1 for a thing that lies on the ground (rock, log, mound)
varying flat vec4 wintry;    // how deep snow lies (0..1), how frozen (0..1), picture pixels to a screen pixel, a picture pixel down its layer

float foot_lies(int picture) {
	return texelFetch(pictures, ivec2(picture, 3), 0).z;
}

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

// Smooth noise 0..1 over picture pixels, in clumps CLUMP_PX across.
float clumps(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(speck(cell), speck(cell + vec2(1.0, 0.0)), f.x), mix(speck(cell + vec2(0.0, 1.0)), speck(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Height of the ground `from_eye` metres along the route from the eye and `away` metres from it,
// between this band's far strip and its near one: at that place along the route it runs straight from
// the far strip's height there to the near strip's height there, so it is the same wherever the eye is.
float ground_at(float from_eye, float away) {
	float far_height = reading((strip.z + from_eye) / strip.y, int(strip.w)).r;
	if (lie.z > 0.0) {
		far_height += shape(from_eye, strip.x - eye.y).x * lie.z;
	}
	float near_height = reading((nearer.z + from_eye) / nearer.y, int(nearer.w)).r;
	if (lie.w > 0.0) {
		near_height += shape(from_eye, nearer.x - eye.y).x * lie.w;
	}
	float height = mix(far_height, near_height, clamp((strip.x - away) / (strip.x - nearer.x), 0.0, 1.0));
	if (away - eye.y < MOVED_REACH) {   // on the far side of a hole the rig has dug, or of a heap
		height += dip(moved(from_eye), away - eye.y);
	}
	return height;
}

// How steeply the eye looks down at a strip's skyline, at the place on it that the eye sees `aside` to the side
// (metres along the route for each metre away). its: the strip. shaped: the share of the driven ground's shapes it has.
float skyline_down(vec4 its, float shaped, float aside) {
	float height = reading((its.z + aside * its.x) / its.y, int(its.w)).r;
	if (shaped > 0.0) {
		height += shape(aside * its.x, its.x - eye.y).x * shaped;
	}
	if (its.x - eye.y < MOVED_REACH) {
		height += dip(moved(aside * its.x), its.x - eye.y);
	}
	return (eye.x - height) / its.x;
}

void vertex() {
	float from_eye = MODEL_MATRIX[3].x;
	float away = eye.y + MODEL_MATRIX[3].y;
	float size = MODEL_MATRIX[0].x;
	int picture = int(MODEL_MATRIX[0].y + 0.5);
	vec4 stands = texelFetch(pictures, ivec2(picture, 0), 0);
	vec4 edges = texelFetch(pictures, ivec2(picture, 1), 0);
	vec4 kind = texelFetch(pictures, ivec2(picture, 2), 0);

	float pixels = per_m * eye.y / away;   // screen pixels to a metre at this distance
	vec2 corner = VERTEX;                  // 0 or 1 each way: left or right, top or bottom
	// The square drawn is the plant's own edges and a little more, so no soft edge is ever cut: a picture
	// drawn small is read from a coarser copy of itself, whose edge spreads further, so it gets more room.
	float shrunk = max(stands.x / max(pixels * size, 0.0001), 1.0);   // picture pixels to a screen pixel
	float room = 1.0 + 1.5 * shrunk;
	vec2 in_cell = vec2(mix(edges.x - room, edges.z + room, corner.x), mix(edges.y - room, edges.w + room, corner.y));
	in_cell = clamp(in_cell, vec2(0.0), kind.yz);
	// what stands in flood water is mirrored in it: its square goes on down the screen from the water's face
	float flood = MODEL_MATRIX[1].y >= 1.0 ? MODEL_MATRIX[1].y - 1.0 : 0.0;   // metres of water over its foot
	float stands_tall = (stands.z - edges.y) / stands.x * size;
	float mirrored = flood > 0.0 ? min(clamp(MIRRORED * flood, MIRRORED_LEAST, MIRRORED_MOST), max(stands_tall - flood, 0.0)) : 0.0;
	if (mirrored > 0.0 && corner.y > 0.5) {
		in_cell.y = max(in_cell.y, stands.z + (mirrored - flood) * stands.x / size);
	}
	mirror = vec3(mirrored > 0.0 ? 1.0 : 0.0, mirrored * stands.x / size / kind.z, shrunk / kind.y);
	float turned_season = MODEL_MATRIX[1].x;
	float code = floor(turned_season * 0.5 + 0.01);   // the season on it (see the top)
	float side = turned_season - 2.0 * code > 0.5 ? -1.0 : 1.0;   // -1: turned to face the other way
	vec4 twin = texelFetch(pictures, ivec2(picture, 4), 0);
	vec4 turn = texelFetch(pictures, ivec2(picture, 5), 0);
	float frost = floor(code / 16384.0 + 0.001);
	code -= frost * 16384.0;
	float snow = floor(code / 1024.0 + 0.001);
	code -= snow * 1024.0;
	float coloured = floor(code / 32.0 + 0.001);
	float leafy = code - coloured * 32.0;
	leafing = vec4(leafy / 31.0, coloured / 31.0, twin.x, fract(INSTANCE_CUSTOM.a * 13.7));
	turns_to = vec4(turn.rgb, foot_lies(picture));
	wintry = vec4(snow / 15.0, frost / 3.0, shrunk, 1.0 / kind.z);
	vec2 from_foot = vec2((in_cell.x - stands.y) * side, stands.z - in_cell.y) / stands.x * size;   // metres right and up
	float across = from_foot.x;
	float tall = (stands.z - edges.y) / stands.x * size;
	// the wind: the higher up a plant, the further it moves
	float up = clamp(from_foot.y / max(tall, 0.001), 0.0, 1.0);
	// (a plant drawn only a few pixels tall stands still: its sway would be a shimmer)
	float moves = smoothstep(SWAY_FROM, SWAY_FROM * 3.0, tall * pixels);
	from_foot.x += sin(TIME * SWAY_PER_S * (0.8 + 0.4 * fract(INSTANCE_CUSTOM.a * 7.0)) + INSTANCE_CUSTOM.a * 6.283) * kind.w * tall * up * up * wind * gust * moves;

	float ground = ground_at(from_eye, away);
	vec4 foot = texelFetch(pictures, ivec2(picture, 3), 0);
	float foot_left = (foot.x - stands.y) / stands.x * size;    // metres from its middle: under 0
	float foot_right = (foot.y - stands.y) / stands.x * size;
	if (side < 0.0) {
		float was_left = foot_left;
		foot_left = -foot_right;
		foot_right = -was_left;
	}
	if ((foot_right - foot_left) * pixels > FOOT_PX) {
		float ground_left = ground_at(from_eye + foot_left, away);
		float ground_right = ground_at(from_eye + foot_right, away);
		if (foot.z > 0.5) {
			// it leans as the ground does from one end of its foot to the other, and is let down until
			// neither end nor its middle is off the ground
			float slope = clamp((ground_right - ground_left) / (foot_right - foot_left), -STEEPEST, STEEPEST);
			ground = min(ground, min(ground_left - slope * foot_left, ground_right - slope * foot_right)) + slope * across;
		} else {
			ground = min(ground, min(ground_left, ground_right));
		}
	}
	// Steep land seen far to the side can stand, between the two strips, above both their skylines as the
	// eye sees them. No land is drawn there, and a thing standing on it would hang in the sky: it is left out.
	float in_sky = (min(skyline_down(strip, lie.z, from_eye / away), skyline_down(nearer, lie.w, from_eye / away)) - (eye.x - ground) / away) * per_m * eye.y;
	// what lies on the ground can be part buried: it is let down, and cut off where the ground now meets it
	float drowned = MODEL_MATRIX[1].y >= 1.0 ? MODEL_MATRIX[1].y - 1.0 : 0.0;   // metres of flood water over its foot
	float sunk = foot.z > 0.5 && drowned <= 0.0 ? MODEL_MATRIX[1].y * sink_most : 0.0;
	cut = vec3(2.0, 0.0001, 1.0);
	if (drowned > 0.0) {
		float above = stands.z - edges.y;
		cut = vec3((stands.z - min(drowned / max(tall, 0.001), 1.0) * above) / kind.z, shrunk / kind.z, WET_BAND * above / kind.z);
		ground -= drowned;
	} else if (sunk >= SINKS_FROM) {
		float above = stands.z - edges.y;   // picture pixels from its top to the ground it was painted on
		cut = vec3((stands.z - sunk * above) / kind.z, shrunk / kind.z, BURIED_BAND * above / kind.z);
		ground -= sunk * tall;
	}
	VERTEX = vec2(screen.x * 0.5 + (from_eye + from_foot.x) * pixels, screen.y * 0.5 + (eye.x - ground - from_foot.y) * pixels);

	where = vec3(in_cell / kind.yz, stands.w);
	sheet = kind.x;
	float shown = tall * pixels;   // pixels tall on the screen
	look = vec4(INSTANCE_CUSTOM.rgb, smoothstep(SMALLEST, SMALLEST * 2.0, shown) * (1.0 - smoothstep(IN_SKY * 2.0 - 0.5, IN_SKY * 2.0 + 0.5, in_sky)));   // left out whole: faded part way it drew as a ghost you could see through (Jim, 2026-12-11)
	lost = 1.0 - exp(-max(away - eye.y, 0.0) * haze_per_m);
	fogged = 1.0 - exp(-max(away - eye.y, 0.0) * fog.a);
	firm = min(1.0 + 0.3 * log2(shrunk), FIRMEST);
	lamp_place = vec3(from_eye + from_foot.x, ground + from_foot.y, away - eye.y);
}

// The picture's paint at a place in its sheet.
vec4 painted(vec3 at) {
	if (sheet < 0.5) {
		return texture(sheet_t, at);
	} else if (sheet < 1.5) {
		return texture(sheet_w, at);
	} else if (sheet < 2.5) {
		return texture(sheet_m, at);
	}
	return texture(sheet_s, at);
}

// The picture's paint at a place in its sheet as the season has it: leaves turned, thinned or gone, snow on
// its tops, frost on stone.
vec4 seasoned(vec3 at) {
	vec4 paint = painted(at);
	float lum = dot(paint.rgb, vec3(0.3, 0.59, 0.11));
	bool bared = false;
	if (leafing.z >= 0.0 && (leafing.x < 0.999 || leafing.y > 0.001)) {
		vec4 bare = painted(vec3(at.xy, leafing.z));
		// the leaves are what the leafy picture has and its twin has not
		float leaf = clamp((paint.a - bare.a) * 3.0 + length(paint.rgb - bare.rgb) * 3.0 * min(paint.a, bare.a), 0.0, 1.0);
		// each tree turns and drops its leaves a little before or after its neighbours
		float own = (leafing.w - 0.5) * 0.24;
		float left = clamp(leafing.x + own, 0.0, 1.0);
		float turned = clamp(leafing.y * 1.15 + own, 0.0, 1.0);
		vec3 colour = paint.rgb;
		if (turned > 0.0) {
			// the autumn colour keeps the leaf's own light and shade; one tree a little redder, the next yellower
			vec3 autumn = turns_to.rgb * vec3(1.0 + 0.18 * (leafing.w - 0.5), 1.0 - 0.25 * (leafing.w - 0.5), 1.0);
			// (lit leaves are not pushed past a little over the colour itself: brighter would burn to a flat neon)
			vec3 shone = autumn * clamp(lum / LEAF_TONE, 0.25, 1.15);
			shone = mix(shone, vec3(dot(shone, vec3(0.3, 0.59, 0.11))), 0.12);
			colour = mix(colour, clamp(shone, 0.0, 1.0), turned * leaf);
		} else if (left < 0.999) {
			colour = mix(colour, FRESH * (lum / 0.42), 0.45 * leaf);   // spring's new leaves: light yellow-green
		}
		// the leaves fall in clumps; small far trees in bigger ones, so they thin evenly and do not sparkle
		vec2 px = at.xy * vec2(textureSize(sheet_m, 0).xy);   // (any sheet: only the pattern's scale matters)
		float clump = CLUMP_PX * max(1.0, wintry.z * 0.6);
		float n = clumps(px / clump + leafing.w * 91.0);
		// (a clump is there or gone, with a narrow edge: a wide one left the last clumps of a near, magnified tree
		// as half-clear smudges)
		float keep = smoothstep(n - 0.025, n + 0.025, left * 1.08 - 0.04);
		paint = mix(bare, vec4(colour, paint.a), keep);
		bared = left < 0.5;
		lum = dot(paint.rgb, vec3(0.3, 0.59, 0.11));
	}
	if (wintry.y > 0.0 && turns_to.w > 0.5) {
		// frost on stone, wood and mounds: their sunlit faces go pale and bluish
		paint.rgb = mix(paint.rgb, FROST * min(lum * 1.6 + 0.15, 1.05), wintry.y * 0.3 * smoothstep(0.15, 0.55, lum));
	}
	if (wintry.x > 0.0 && paint.a > 0.01) {
		// snow on the upper edges: clear just above, solid here. Deeper snow is a thicker cap.
		float depth = wintry.x;
		float cap = (1.5 + 5.0 * depth) * max(wintry.z, 1.0);   // picture pixels of cap
		vec3 above_at = vec3(at.x, at.y - cap * wintry.w, at.z);
		float above = bared ? painted(vec3(above_at.xy, leafing.z)).a : painted(above_at).a;
		float top = clamp(paint.a - above, 0.0, 1.0);
		// and, deeper, over every face the sun lights from above: on a rock or a log's back, on the boughs of
		// a green tree, but not down a standing trunk or a dead snag's bark (snow does not stick up a pole)
		float lit = smoothstep(0.62 - 0.35 * depth, 0.85 - 0.3 * depth, lum + 0.25 * depth);
		lit *= turns_to.w > 0.5 ? 1.0 : smoothstep(0.03, 0.09, paint.g - max(paint.r, paint.b));
		float cover = clamp(top * (0.85 + 0.4 * depth) + lit * smoothstep(0.25, 0.9, depth) * 0.9, 0.0, 1.0);
		// a dusting is broken, in specks; moderate and heavy lie whole
		vec2 px = at.xy * vec2(textureSize(sheet_m, 0).xy);
		cover *= mix(step(0.3, speck(floor(px / max(wintry.z, 1.0)))), 1.0, smoothstep(0.2, 0.45, depth));
		paint.rgb = mix(paint.rgb, mix(SNOW_SHADE, SNOW, smoothstep(0.15, 0.6, lum + 0.3 * top)), cover);
	}
	return paint;
}

void fragment() {
	float above_ground = cut.x - where.y;   // down the layer: under 0 is below the ground
	if (mirror.x > 0.5 && above_ground < -cut.y) {
		// under the face of the flood water it stands in: itself the other way up, dark, broken by the ripples
		// and soon lost. It is this that sets it in the water: without it a trunk ends at a ruled line and floats.
		float below = -above_ground;
		float rows = below / cut.y;   // screen pixels under the water's face
		vec3 there = vec3(where.x + mirror.z * (0.6 + 0.08 * rows) * sin(rows * 0.9 + TIME * 2.2), cut.x - below, where.z);
		vec4 paint = seasoned(there);
		float left = clamp(1.0 - below / max(mirror.y, 1e-5), 0.0, 1.0);
		float solid = clamp(paint.a * firm, 0.0, 1.0) * look.a * MIRROR_SOLID * left * (0.72 + 0.28 * sin(rows * 1.7 - TIME * 3.1)) * step(0.0, there.y);
		COLOR = vec4(mix(mix(paint.rgb * look.rgb * MIRROR_DARK * lamplit(daylight, lamp_place), haze * haze_light, lost), fog.rgb, fogged), solid);
	} else {
		vec4 paint = seasoned(where);
		float shown = smoothstep(-cut.y, cut.y, above_ground);
		float shade = mix(mirror.x > 0.5 ? WET_SHADE : BURIED_SHADE, 1.0, smoothstep(0.0, cut.z, above_ground));
		vec3 colour = mix(paint.rgb * look.rgb * shade * lamplit(daylight, lamp_place), haze * haze_light, lost);
		if (glows > 0.5) {
			// lights come on as the day goes: from dusk they shine through the haze as well as the dark
			float dark = 1.0 - smoothstep(0.35, 0.8, daylight.g);
			colour += texture(glow_sheet, where).rgb * dark * (1.0 - 0.7 * lost);
		}
		colour = mix(colour, fog.rgb, fogged);
		COLOR = vec4(colour, clamp(paint.a * firm, 0.0, 1.0) * look.a * shown);
	}
}
