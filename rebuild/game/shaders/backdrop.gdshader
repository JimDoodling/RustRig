// One strip of the land beside the route: from its skyline down to where the next strip nearer the eye takes
// over. For every pixel it works out where on the real ground the eye is looking (between this strip's
// skyline and the nearer one's), so colour runs smoothly from strip to strip and the ground's own grain lies
// flat on the land and shrinks toward the horizon. Seen at a low angle, ground is squashed top to bottom: a
// grain shows only where it still stands a few pixels tall, so the land has patches lying on it and no
// thin streaks.
// `land` holds every strip's readings: a row for each strip, a pixel for each reading.
//   R: height as seen (m), the map's smooth land   G, B, A: its colour, lit and hazed
// `shapes` is the driven ground's own humps, ledges and dips along the route (m above or below the smooth
// ground, one pixel per reading), without its bumps: the grain stands for those. The land beside the drive lies the same way, less and less with distance,
// and not in straight rows: going out from the drive a hump or a ledge wanders along the route and in
// places dies away, as a real ridge does.
// `stones` is laid out as `land` is and says what loose stones lie on the ground at each reading:
//   R: the share of the ground under them where it is stoniest   G, B, A: their colour, as a share of the land's own
// They are painted on the land in patches (gibber, gravel, rubble, creek cobbles), each stone at its own
// place on the ground and standing proud of it, so it is drawn upright however flat the ground is seen;
// where a stone would be smaller than a pixel the patch shows as the colour the stones and the ground
// between them make together.
// A vertex's UV is (height of the strip's smooth skyline above it, 1 on the strip's lower edge); the mesh
// stands a little higher than that skyline, and what is above the true one is not drawn.
shader_type canvas_item;
render_mode unshaded;

#include "res://shaders/land_shape.gdshaderinc"

const float GRAIN_DEPTH = 0.22;      // how much lighter and darker the grain makes the land, at most
const float FINEST_GRAIN = 0.25;     // metres; each coarser grain is four times the size
const int GRAINS = 7;
const float GRAIN_TALL = 8.0;        // pixels a grain must stand tall on the screen to be drawn in full,
const float GRAIN_WIDE = 2.0;        // and be wide; at half of either it is gone

const int PINNED = 2;                 // times the eye looks again to find where its line meets the ground between two strips
const float STONE = 0.09;            // metres across a stone; one in a few is STONE_BIG times that
const float STONE_BIG = 2.6;
const float STONE_BIG_SHARE = 0.4;   // how thick the big ones lie, to the small
const float STONE_TALL = 0.7;        // a stone stands about this share of its width proud of the ground
const float STONE_ROW = 0.5;         // stones lie in rows this many stone widths apart: close enough that no rows show
const int STONE_ROWS = 19;           // rows nearer the eye looked through for a stone standing before a piece of ground,
const int STONE_SHADES = 3;          // and rows beyond it for one whose shade falls on it
const float STONE_FLATTEST = 16.0;   // ground squashed more than this many times is drawn as if it were this
const float STONE_PATCH = 6.0;       // metres across a patch of stones; a quarter-size raggedness rides on it
const float STONES_COVER = 0.115;   // of far ground squashed once, the share that is stone where they lie thickest

uniform sampler2D stones : filter_nearest, repeat_disable;
uniform float sun_along = 0.0;   // how much brighter ground gets per unit of fall along the route, while the fall is gentle
uniform float shade = 0.45;      // how bright ground is with no sun on it, where level ground in the sun is 1
uniform float haze_per_m = 0.0001;
global uniform vec3 daylight;     // what the time of day makes of the land's own colour,
global uniform vec3 haze_light;   // and of the haze it is lost in far off
#include "res://shaders/lamps.gdshaderinc"   // and the rig's lamps: lamplit()

varying vec2 at;         // where this pixel is in the strip's own metres (y down)
varying float skyline;   // height of the strip's smooth skyline above it

// How bright ground that rises `slope` along the route is, where level ground is 1: as LandLight.lit has it.
float lit(float slope) {
	return shade + max((1.0 - shade) - slope * sun_along, 0.0) / sqrt(1.0 + slope * slope);
}

// A strip's stones at a place along it, as reading() has its land.
vec4 stony(float place, int row) {
	int width = textureSize(stones, 0).x;
	float whole = floor(place);
	int i = clamp(int(whole), 0, width - 2);
	return mix(texelFetch(stones, ivec2(i, row), 0), texelFetch(stones, ivec2(i + 1, row), 0), clamp(place - whole, 0.0, 1.0));
}

// What loose stones do to the look of the ground at `ground`: what the land's colour is multiplied by.
// A stone has a fixed place on the ground and stands proud of it, so it is drawn upright as the eye sees
// it, as wide as it is and most of that tall, however flat the ground behind it is squashed: it hides
// `squash` times its height of ground. thick: 0 to 1, how thick they lie here. tint: a stone's colour as a
// share of the land's. aside: how far to the side the eye looks. along: metres of ground across a pixel.
vec3 strewn(vec2 ground, float aside, float thick, vec3 tint, float along, float squash) {
	float cover = 0.0;       // how much of this pixel is stone,
	vec3 paint = vec3(0.0);  // their colour, as a share of the land's,
	float shaded = 0.0;      // and how much a stone shades the bare ground here
	float size = STONE * STONE_BIG;
	float lying = thick * STONE_BIG_SHARE;
	float seed = 19.0;
	for (int sort = 0; sort < 2; sort++) {   // the big ones, then the small ones behind them
		float shows = 1.0 - smoothstep(0.3, 0.7, along / size);
		if (shows > 0.0) {
			float row_deep = size * STONE_ROW;
			float row = floor(ground.y / row_deep);
			int rows = int(0.74 * STONE_TALL * squash / STONE_ROW) + 1;   // rows nearer the eye whose stones can stand before this ground
			for (int back = STONE_ROWS; back >= -STONE_SHADES; back--) {   // nearest first; then those beyond, for their shade
				if (back > rows) {
					continue;
				}
				// every stone of a row lies at the row's own depth, so which stone the eye's line passes over is known exactly
				float r = row - float(back);
				vec2 middle = vec2(0.0, (r + 0.5) * row_deep);
				float across = ground.x - aside * (ground.y - middle.y);
				float column = floor(across / size);
				vec2 own = vec2(mod(column, GRAIN_REPEAT / size), r) + seed;
				if (hash(own + 3.7) > lying * 0.46 * STONE_ROW) {
					continue;
				}
				float radius = (0.26 + 0.2 * hash(own + 41.1)) * size;
				float half_tall = radius * STONE_TALL * (0.75 + 0.5 * hash(own + 67.9));
				middle.x = (column + 0.5) * size + (hash(own + 11.3) - 0.5) * (size - 2.0 * radius);
				float up = (ground.y - middle.y) / squash / half_tall;   // above its foot on the screen, in its own half heights
				vec2 from = vec2((across - middle.x) / radius, up - 0.6);
				float edge = along / radius;   // a pixel, in the stone's own measure
				float inside = (1.0 - smoothstep(1.0 - edge, 1.0 + edge, length(from))) * smoothstep(-edge, edge, up);
				// lit from above and a little from the left; darker toward its foot
				float light = (0.75 + 0.5 * hash(own + 57.3)) * mix(0.62, 1.34, smoothstep(-0.7, 0.8, from.y - 0.3 * from.x));
				float dark = 0.4 * (1.0 - smoothstep(0.6, 1.25, length(vec2(from.x - 0.25, up * 2.0 + 0.3))));
				shaded = max(shaded, dark * shows);
				float more = (1.0 - cover) * inside * shows;
				paint += more * tint * light;
				cover += more;
				if (cover > 0.98) {
					break;
				}
			}
		}
		// too small to make out: the colour the stones and the ground between them make together
		float rest = (1.0 - shows) * (1.0 - exp(-STONES_COVER * lying * squash)) * (1.0 - cover);
		paint += rest * tint;
		cover += rest;
		size = STONE;
		lying = thick;
		seed = 0.0;
	}
	return vec3((1.0 - shaded) * (1.0 - cover)) + paint;
}

void vertex() {
	skyline = UV.x;
	if (UV.y > 0.5) {
		VERTEX.y = eye.w;
	}
	at = VERTEX;
}

void fragment() {
	float down = (eye.x + at.y) / strip.x;   // how steeply the eye looks down at this pixel,
	float aside = (at.x - strip.z) / strip.x; // and how far to the side
	vec2 shaped = lie.z > 0.0 ? shape(at.x - strip.z, strip.x - eye.y) * lie.z : vec2(0.0);
	float top = skyline + shaped.x;
	if (-at.y > top) {
		discard;   // above this strip's true skyline
	}
	vec4 here = reading(at.x / strip.y, int(strip.w));
	vec4 there = here;
	float there_height = skyline;
	if (nearer.w >= 0.0) {
		there = reading((nearer.z + aside * nearer.x) / nearer.y, int(nearer.w));
		there_height = there.r;
	}
	vec2 there_shaped = lie.w > 0.0 ? shape(aside * nearer.x, nearer.x - eye.y) * lie.w : vec2(0.0);
	there_height += there_shaped.x;
	// the ground runs straight from this skyline to the nearer one; `share` is how far along that the eye's line meets it
	float gap = strip.x - nearer.x;
	float over = (there_height - top) - down * gap;
	float share = over < -1e-6 ? clamp(((eye.x - top) - down * strip.x) / over, 0.0, 1.0) : 1.0;
	// That took the ground to run straight along the eye's own line, which is not a place on the land: it
	// would rise and fall as the eye went by. The ground between two strips is pinned to the land instead: at
	// a place along the route it runs straight from the far strip's height THERE to the nearer strip's height
	// THERE. Where the eye's line meets that is found by looking again from the answer so far.
	float far_top = top;
	if (nearer.w >= 0.0) {
		for (int again = 0; again < PINNED; again++) {
			float along_m = aside * (strip.x - share * gap);   // metres along the route from the eye
			here = reading((strip.z + along_m) / strip.y, int(strip.w));
			shaped = lie.z > 0.0 ? shape(along_m, strip.x - eye.y) * lie.z : vec2(0.0);
			far_top = here.r + shaped.x;
			there = reading((nearer.z + along_m) / nearer.y, int(nearer.w));
			there_shaped = lie.w > 0.0 ? shape(along_m, nearer.x - eye.y) * lie.w : vec2(0.0);
			there_height = there.r + there_shaped.x;
			over = (there_height - far_top) - down * gap;
			share = over < -1e-6 ? clamp(((eye.x - far_top) - down * strip.x) / over, 0.0, 1.0) : 1.0;
		}
	}
	float away = strip.x - share * gap;   // metres from the eye
	vec3 colour = mix(here.gba, there.gba, share);
	// a hump's face toward the sun is brighter, its far face darker
	colour *= lit(mix(shaped.y, there_shaped.y, share));

	vec2 ground = vec2(eye.z + aside * away, away - eye.y);   // metres along the route and out from it
	// Metres of ground a pixel covers along the route, and going away from the eye. Worked out from the
	// eye's line itself, not from the pixels next door: far strips are a pixel or two tall, and next door
	// is then another strip.
	float pixel = abs(dFdy(at.y));   // metres of the strip's own plane in one pixel
	float along = pixel * away / strip.x;
	float deep = over < -1e-6 ? gap * pixel * abs(over + (at.y + far_top) * gap / strip.x) / (over * over) : 0.0;
	float covers = max(along * GRAIN_WIDE, deep * GRAIN_TALL);
	float size = FINEST_GRAIN;
	float grain = 0.0;
	for (int n = 0; n < GRAINS; n++) {
		float shows = 1.0 - smoothstep(1.0, 2.0, covers / size);
		grain += shows * (lumps(ground / size + float(n) * 17.3, GRAIN_REPEAT / size) - 0.5);
		size *= 4.0;
	}
	float clear = exp(-max(away - eye.y, 0.0) * haze_per_m);   // the haze takes the grain as it takes the land
	colour *= 1.0 + GRAIN_DEPTH * grain * clear;

	vec4 stone = stony(at.x / strip.y, int(strip.w));
	if (nearer.w >= 0.0) {
		float along_m = aside * away;
		stone = mix(stony((strip.z + along_m) / strip.y, int(strip.w)), stony((nearer.z + along_m) / nearer.y, int(nearer.w)), share);
	}
	if (stone.r > 0.004) {
		// patches with ragged edges; the stonier the ground, the more of it they take
		float patch = 0.65 * lumps(ground / STONE_PATCH + 3.1, GRAIN_REPEAT / STONE_PATCH)
				+ 0.35 * lumps(ground * 4.0 / STONE_PATCH + 9.7, GRAIN_REPEAT * 4.0 / STONE_PATCH);
		float thick = smoothstep(-0.08, 0.12, patch - (0.5 + (0.5 - stone.r) * 0.75));
		if (thick > 0.0) {
			float squash = clamp(deep / max(along, 1e-6), 1.0, STONE_FLATTEST);
			colour *= mix(vec3(1.0), strewn(ground, aside, thick, stone.gba, along, squash), clear);
		}
	}
	COLOR = vec4(colour * mix(haze_light, lamplit(daylight, vec3(aside * away, eye.x - down * away, away - eye.y)), clear), 1.0);   // lamplit: the rig's lamps, on the ground where the eye's line meets it
}
