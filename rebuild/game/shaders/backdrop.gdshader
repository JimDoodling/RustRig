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
// A reading that is water (the sea, a lake, a river) says so with R = -1. Water lies level and nothing lies
// on it: near the eye, looked down on, it shows its own colour; far off, looked along, it mirrors the sky,
// and its ripples break the mirror into streaks. That is what makes it read as level water running away
// into the land and not as blue ground.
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

const int PINNED = 6;                 // times at most the eye looks again to find where its line meets the ground between two strips:
const float SETTLED = 0.0004;         // it stops once the place moves less than this share of the way to it (about half a pixel)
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

// The floor: the fine things a kind of country leaves on its ground. Seen from the side the ground is
// squashed many times, so flat marks only show if they are big or run away from the eye; small things
// are stood up as the eye sees them, like the stones.
const int SAND = 1;      // wind ripples, and a few dark bits
const int CLAY = 2;      // cracked into plates
const int SALT = 3;      // a crust in wide polygons with pale raised rims
const int LITTER = 4;    // fallen leaves, bark and sticks
const int GRIT = 5;      // small stones and coarse grit
const int GRASS = 6;     // short tufts
const int CROP = 7;      // stubble in drilled rows
const int MUD = 8;       // wet, with standing water and peg roots
const int ROCK = 9;      // bare sheets, jointed
const int SNOW = 10;     // wind-packed snow in long ridges
const int MOSS = 11;     // a mat of moss and lichen
const int LAVA = 12;     // smooth lava (pahoehoe): billows with a glassy sheen, ropes, cracks with a sprig in them
const int NEEDLES = 14;  // conifer forest: fallen needles in a rusty mat, twigs and a few cones
const int LEAVES = 15;   // broadleaf forest: fallen leaves of many colours, brown, tan, rust and yellow, and sticks
const int JUNGLE = 16;   // tropical forest: big fallen leaves, brown and dark, a few fresh yellow-green ones, sticks
const int CLINKER = 13;  // rubble lava (a'a): sharp blocks and cinders, close packed
const float LEAF_WASH_TO = 40.0;   // metres of ground across a pixel out to which a forest floor takes its leaves' colour
const float LEAF_WASH = 0.8;      // how much of it, where the leaves lie thickest
const float LEAF_WASH_LIGHT = 1.15; // the leaves' colour as they lie in the open (a stand's floor colour is a share of the land's colour, the leaves' in shade)
const float FLOOR_PATCH = 3.0;     // metres across the ragged edge where one floor gives way to another
const int FLOOR_ROWS = 22;         // rows of small things nearer the eye looked through for one standing before a piece of ground
const float FLOOR_ROW = 0.75;      // their rows are this many of their own widths apart

const float MIRROR_LEAST = 0.3;    // the share of what water shows that is the sky, looked straight down on,
const float MIRROR_MOST = 0.8;     // and looked along
const float SKY_MIRRORED = 0.55;   // looked along, it mirrors the sky this far up from its foot to overhead
const float RIPPLE = 0.25;         // metres across the smallest ripple; each coarser one is four times the size
const int RIPPLES = 5;             // (the coarsest are the long streaks of wind and calm that show far water lying flat)
const float RIPPLE_LONG = 8.0;     // a ripple is this many times as long along the route as it is across
const float RIPPLE_TALL = 3.0;     // pixels a ripple must stand tall on the screen to be drawn in full: fewer than the land's grain needs, a ripple being a thin bright line
const float RIPPLE_DEPTH = 1.1;    // how much of a ripple's face is the pale light it catches,
const float RIPPLE_MOST = 0.55;    // and the most of it, where ripples of every size stand on one another
const float STREAK = 0.4;          // the long streaks are this faint beside the ripples
const float RIPPLE_DRIFT = 0.35;   // the smallest ripples run this many of their own widths a second, the coarser ones slower
const float GLINT_FROM = 0.42;     // small ripples standing this high together begin to flash the sun,
const float GLINT = 0.5;           // this bright at their crests
const float OWN_NEAR = 6.0;        // metres out from the drive to which water shows its own colour, the colour of the water the rig wades,
const float OWN_FAR = 140.0;       // and by which it is the mirror of the sky it is far off
const float LAMP_SHOWS_WATER = 0.8;   // silty flood water throws a lamp's light back: in a beam it mirrors this much less of the sky and shows itself, or what stands in it would hang in the dark
const float NIGHT_WATER = 0.62;     // by night still water is this much darker than the sky it mirrors,
const float NIGHT_SHEEN = 3.2;      // and a ripple's lit face this much paler than that sky: a sheet with a sheen on it, not more night air
const float WATER_OWN = 0.8;       // water's own colour, for the map's colour of it: a little darker, for its depth
const float FACE_STEEPEST = 0.15;  // ground of which a pixel covers this share as much going away from the eye as along the route stands up to face the eye: nothing lies on it;
const float FACE_LYING = 0.4;      // from this share on, stones lie on it as on any ground
const float BARE_FROM = 0.02;      // metres the rig must have dug or heaped the ground for the soil to begin to show,
const float BARE_WHOLE = 0.1;      // and for nothing but soil to show
const float SOIL_FROM = 0.25;      // metres down a hole's side from which the soil's own colour begins to show under the land's (ground.gdshader LAND_WHOLE),
const float SOIL_WHOLE = 1.0;      // and by which nothing else does (LAND_GONE)
const float HOLE_SHADE = 0.35;     // how much darker bared soil is at the bottom of a hole
const float HOLE_DARKEST = 1.0;    // metres deep by which it is that dark
const float CHURN_DARK = 0.72;     // how much darker than the land on top ground the rig has churned is: turned over, damp
const float CHURN_SMALL = 0.07;    // metres across the small clods of churned ground,
const float CHURN_BIG = 0.28;      // the big lumps,
const float CHURN_STREAK = 0.9;    // and the streaks the wheels drew along it

uniform sampler2D stones : filter_nearest, repeat_disable;   // rows of stones, then of floors, then of the floors' colours
uniform sampler2D bared : filter_nearest, repeat_disable;    // at each of the shapes' readings, the colour of the soil the rig has laid bare there (a 0: none)
uniform float sun_along = 0.0;   // how much brighter ground gets per unit of fall along the route, while the fall is gentle
uniform float shade = 0.45;      // how bright ground is with no sun on it, where level ground in the sun is 1
uniform float haze_per_m = 0.0001;
uniform float below = 0.0;       // metres the nearer strip's true skyline can lie under its smooth one (its shapes)
global uniform float floor_detail; // 0 to 1: how much of the floor is drawn (the tuning panel's "Ground detail")
global uniform vec3 daylight;     // what the time of day makes of the land's own colour,
global uniform vec3 haze_light;   // and of the haze it is lost in far off
global uniform vec3 sky_foot;     // the sky's colour at the horizon now,
global uniform vec3 sky_top;      // and overhead
global uniform vec3 water_own;
global uniform vec4 fog;          // the weather's fog: its colour, and how much of the view it takes a metre (Weather)    // the colour of the water about the eye, as the water the rig wades shows it (WaterView.own_about)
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

// How much of a strip's ground (`of`: strip or nearer) so far to the side of the eye is dry land, 0 to 1:
// the driven ground's shapes do not reach onto water, which lies level. Asked only of strips that have a
// share (`much`) of the shapes.
float dry_on(vec4 of, float much, float aside_m) {
	return much > 0.0 && of.w >= 0.0 ? 1.0 - smoothstep(0.05, 0.35, -stony((of.z + aside_m) / of.y, int(of.w)).r) : 1.0;
}

// What loose stones do to the look of the ground at `ground`: what the land's colour is multiplied by.
// A stone has a fixed place on the ground and stands proud of it, so it is drawn upright as the eye sees
// it, as wide as it is and most of that tall, however flat the ground behind it is squashed: it hides
// `squash` times its height of ground. thick: 0 to 1, how thick they lie here. tint: a stone's colour as a
// share of the land's. aside: how far to the side the eye looks. along: metres of ground across a pixel.
// snowy: 0 to 1, how deep snow lies on them (the floor is snow): their tops are capped with it, its lower
// edge ragged, the land's own colour (white) as the land around them is, and the small ones half buried.
vec3 strewn(vec2 ground, float aside, float thick, vec3 tint, float along, float squash, float snowy) {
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
				vec3 face = tint * light;
				if (snowy > 0.0) {
					// a cap of snow over its top, down its sides the deeper the snow; in its own shade a little blue
					float cap_to = mix(0.75, -0.35, snowy) + 0.25 * (hash(own + vec2(floor(from.x * 4.0), 3.1)) - 0.5) * snowy;
					float capped = smoothstep(cap_to - 2.0 * edge, cap_to + 2.0 * edge, from.y + 0.15 * from.x * from.x);
					face = mix(face, vec3(0.97, 0.98, 1.0) * mix(0.86, 1.02, smoothstep(-0.5, 0.6, from.y - 0.3 * from.x)), capped);
				}
				paint += more * face;
				cover += more;
				if (cover > 0.98) {
					break;
				}
			}
		}
		// too small to make out: the colour the stones and the ground between them make together
		float rest = (1.0 - shows) * (1.0 - exp(-STONES_COVER * lying * squash)) * (1.0 - cover);
		paint += rest * mix(tint, vec3(1.0), 0.65 * snowy);
		cover += rest;
		size = STONE;
		lying = thick;
		seed = 0.0;
	}
	return vec3((1.0 - shaded) * (1.0 - cover)) + paint;
}

// Small things standing on the ground, each with a fixed place, drawn upright as strewn() draws stones:
// what the land's colour is multiplied by. size: metres across the room each has. tall: how high one
// stands for its width. lying: 0 to 1, how thick they stand. form: 0 a pebble, 1 a tuft of blades, 2 a
// leaf lying nearly flat (some pale, some dark), 3 a peg, 4 a stick, 5 a sharp broken block (one in six rusted),
// 6 a fallen broadleaf leaf of its own colour (brown, tan, rust, yellow, a few red), curled a little, its
// midrib showing, 7 a fallen pine needle, 8 a big tropical leaf (brown or dark, a few fresh yellow-green).
vec3 dotted(vec2 ground, float aside, float lying, vec3 tint, float along, float squash, float size, float tall, int form, float seed) {
	// blades and pegs are thin: they need about three times the pixels a pebble does before they are more than blocks
	float needs = (form == 1 || form == 3 || form == 7) ? 0.35 : 1.0;
	float shows = 1.0 - smoothstep(0.3 * needs, 0.7 * needs, along / size);
	if (shows <= 0.0 || lying <= 0.0) {
		return vec3(1.0);
	}
	// they gather in drifts a few of their own rooms across, and are thin between
	bool leaf = form >= 6;   // fallen leaves and needles lie in deeper drifts, with bare ground between
	lying *= mix(form == 1 ? 0.3 : (leaf ? 0.3 : 0.12), form == 1 ? 1.15 : (leaf ? 2.8 : 1.7), smoothstep(0.3, 0.75, 0.7 * lumps(ground / (size * 14.0) + seed, GRAIN_REPEAT / (size * 14.0))
			+ 0.3 * lumps(ground / (size * 3.5) + seed + 5.0, GRAIN_REPEAT / (size * 3.5))));
	if (leaf) {
		// hollows about a metre across hold some six times what the rises do (Dwyer and Merriam 1981), and the
		// patches under each crown are some 5 to 10 m apart (Muse's leaf litter research, 2026-12-10)
		// (Jim, 2026-12-10: "pack them in denser in some areas, some areas you won't be able to see the ground underneath")
		lying *= mix(0.35, 2.0, smoothstep(0.15, 0.85, lumps(ground / 7.3 + seed + 9.0, GRAIN_REPEAT / 7.3)));
	}
	// no more rows are looked through than FLOOR_ROWS: on ground squashed flatter than that reaches, a thing is
	// drawn shorter rather than cut off, and blades and pegs, which would be left as flat dashes, are not drawn
	float reach = float(FLOOR_ROWS) * FLOOR_ROW / (1.15 * tall);
	if (needs < 1.0) {
		shows *= 1.0 - smoothstep(0.8, 1.25, squash / reach);
		if (shows <= 0.0) {
			return vec3(1.0);
		}
	}
	squash = min(squash, reach);
	float cover = 0.0;
	vec3 paint = vec3(0.0);
	float shaded = 0.0;
	float row_deep = size * FLOOR_ROW;
	float row = floor(ground.y / row_deep);
	int rows = int(1.15 * tall * squash / FLOOR_ROW) + 1;
	for (int back = FLOOR_ROWS + 1; back >= -1; back--) {
		if (back > rows) {
			continue;
		}
		float r = row - float(back);
		vec2 middle = vec2(0.0, (r + 0.5) * row_deep);
		float across = ground.x - aside * (ground.y - middle.y) + hash(vec2(r, seed + 87.0)) * size;   // each row begins at its own place along, so no lines of them run back from the eye
		// a fallen leaf may lie anywhere in its cell and over the cell's edge, so the cell beside on the nearer side
		// is looked at too (Muse's leaf litter research, 2026-12-10: one leaf to a cell, near its middle, makes a lattice)
		float column0 = floor(across / size);
		float beside = fract(across / size) < 0.5 ? -1.0 : 1.0;
		for (int k = 0; k < (leaf ? 2 : 1); k++) {
		float column = column0 + float(k) * beside;
		vec2 own = vec2(mod(column, GRAIN_REPEAT / size), r) + seed;
		middle.y = (r + 0.5) * row_deep;
		if (leaf) {
			// each leaf at its own depth in its row, not all at the row's, so they lie scattered and over one another, not in lines
			middle.y += (hash(own + 19.3) - 0.5) * row_deep * 0.9;
		}
		if (hash(own + 3.7) > lying * FLOOR_ROW) {
			continue;
		}
		float radius = (leaf ? 0.2 + 0.32 * hash(own + 41.1) * hash(own + 43.9) + 0.12 * hash(own + 41.1) : 0.26 + 0.2 * hash(own + 41.1)) * size;   // leaves of all sizes, a few big
		float half_tall = radius * tall * (form == 1 ? 0.45 + 1.1 * hash(own + 67.9) : 0.75 + 0.5 * hash(own + 67.9));   // tufts in a drift are of all heights, or they make a hedge
		middle.x = (column + 0.5) * size + (hash(own + 11.3) - 0.5) * (leaf ? size : size - 2.0 * radius);
		float up = (ground.y - middle.y) / squash / half_tall;   // above its foot on the screen, in its own half heights
		float x = (across - middle.x) / radius;
		if (abs(x) > 1.2 || up > 2.2) {
			continue;
		}
		float edge = along / radius;
		float rise = along / max(half_tall, 1e-6);   // a pixel's height, in half heights
		float fair = hash(own + 57.3);
		float inside = 0.0;
		float light = 1.0;
		vec3 hue = vec3(1.0);
		if (form == 0) {
			vec2 from = vec2(x, up - 0.6);
			inside = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, length(from));
			light = (0.75 + 0.5 * fair) * mix(0.62, 1.34, smoothstep(-0.7, 0.8, from.y - 0.3 * from.x));
			shaded = max(shaded, 0.35 * shows * (1.0 - smoothstep(0.6, 1.25, length(vec2(x - 0.25, up * 2.0 + 0.3)))));
		} else if (form == 5) {
			// a broken block: four-cornered and leaning its own way, one face in the light and one in the shade
			vec2 from = vec2(x - 0.5 * (fair - 0.5) * (up - 0.7), up - 0.7);
			float out_by = abs(from.x) * (0.8 + 0.5 * hash(own + 23.9)) + abs(from.y) * 1.25;
			inside = 1.0 - smoothstep(1.0 - 1.5 * edge, 1.0 + 1.5 * edge, out_by);
			light = (0.7 + 0.5 * fair) * (from.x + 0.4 * from.y > 0.3 * (fair - 0.5) ? 0.62 : 1.3);
			hue = hash(own + 77.7) > 0.84 ? vec3(1.5, 1.0, 0.8) : vec3(1.0);
			shaded = max(shaded, 0.4 * shows * (1.0 - smoothstep(0.6, 1.25, length(vec2(x - 0.25, up * 2.0 + 0.3)))));
		} else if (form == 1) {
			// a fan of blades: tallest in the middle, its top cut into points
			float blades = 2.0 + 2.5 * hash(own + 23.9);
			float point = abs(fract(x * blades + fair) - 0.5) * 2.0;
			float top = 2.0 * sqrt(max(1.0 - x * x, 0.0)) * (0.25 + 0.75 * point);
			inside = smoothstep(-rise, rise, top - up) * (1.0 - smoothstep(1.0 - edge, 1.0 + edge, abs(x)));
			light = (0.7 + 0.6 * fair) * mix(0.72, 1.25, clamp(up * 0.5, 0.0, 1.0));
			shaded = max(shaded, 0.15 * shows * (1.0 - smoothstep(0.5, 1.1, length(vec2(x, up * 3.0 + 0.2)))));
		} else if (form == 6 || form == 8) {
			// a fallen leaf lying at its own slant, a pointed oval with a darker midrib and a curled-up rim catching the light
			// some lie flat, some are curled or propped on others and show more of their face
			// A leaf lies flat at any turn at all (0 to 360 degrees, its own): turned on the ground and seen from low
			// down, one lying across the view is a long low oval, one pointing away a short one, and between them the
			// slant on the screen stays shallow. No set of fixed slants, so no two families of strokes (Jim, 2026-12-10:
			// "an obvious crosshatch pattern"). The ground is drawn 1.7 times deeper than it is seen, as curled and
			// heaped leaves show more of their face than flat ones would.
			float thin = (form == 8 ? 0.42 : 0.5) * mix(0.7, 1.1, hash(own + 5.1));
			float turn = hash(own + 23.9) * TAU;
			vec2 flat_at = vec2(x, (up - 1.0) * 1.7);
			vec2 along_leaf = vec2(cos(turn), sin(turn));
			vec2 from = vec2(dot(flat_at, along_leaf), (flat_at.y * along_leaf.x - flat_at.x * along_leaf.y) / thin);
			// pointed at the tip, broad near the stalk
			float tipward = from.x * (hash(own + 29.1) > 0.5 ? 1.0 : -1.0);
			float pointed = length(vec2(from.x, from.y / max(1.0 - 0.75 * max(tipward, 0.0) * tipward - 0.25 * from.x * from.x, 0.12)));
			float soft = max(edge, rise / thin);
			inside = (1.0 - smoothstep(1.0 - soft, 1.0 + soft, pointed)) * clamp(2.0 * thin / rise, 0.0, 1.0);
			// a soft shadow under its lower edge, where it lies on the ones beneath, so they show as heaped over one another
			vec2 under = flat_at + vec2(0.0, 0.45);
			shaded = max(shaded, 0.3 * shows * (1.0 - smoothstep(0.8, 1.3, length(vec2(dot(under, along_leaf), (under.y * along_leaf.x - under.x * along_leaf.y) / thin)))));
			float rib = 1.0 - smoothstep(0.0, max(0.09, 1.5 * soft), abs(from.y));
			float rim = smoothstep(0.55, 0.95, from.y);
			light = (0.72 + 0.45 * fair) * (1.0 - 0.25 * rib) * (1.0 + 0.3 * rim) * (hash(own + 31.7) < 0.4 ? 1.12 : 1.0);   // some show their paler undersides
			float pick = hash(own + 77.7);
			if (form == 6) {
				hue = pick < 0.34 ? vec3(1.0) : pick < 0.56 ? vec3(1.2, 1.08, 0.85) : pick < 0.76 ? vec3(1.28, 0.98, 0.72) : pick < 0.9 ? vec3(1.4, 1.26, 0.72) : vec3(1.2, 0.8, 0.68);
			} else {
				hue = pick < 0.5 ? vec3(1.0) : pick < 0.78 ? vec3(0.72, 0.7, 0.66) : pick < 0.92 ? vec3(1.3, 1.1, 0.78) : vec3(1.05, 1.35, 0.72);
			}
		} else if (form == 7) {
			// a needle: a fine straight dash at its own slant, rust to straw
			float slant = (hash(own + 23.9) - 0.5) * 2.4;
			float off = up - 1.0 - slant * x;
			float soft = max(rise, 0.5 * edge);
			inside = (1.0 - smoothstep(0.16 - soft, 0.16 + soft, abs(off))) * (1.0 - smoothstep(1.0 - edge, 1.0 + edge, abs(x))) * clamp(0.3 / max(rise, 1e-4), 0.0, 1.0);
			light = 0.85 + 0.5 * fair;
			hue = mix(vec3(1.3, 1.08, 0.82), vec3(1.65, 1.35, 0.9), hash(own + 77.7));   // fresh-fallen rust to old straw
		} else if (form == 2 || form == 4) {
			// a leaf (2), or a stick or strip of bark (4): long and thin, lying at its own slant
			float thin = form == 2 ? 0.5 : 0.1;
			float slant = (hash(own + 23.9) - 0.5) * (form == 4 ? 0.9 : 1.5);   // sticks lie nearly level on the screen, or they hatch
			vec2 from = vec2(x, (up - 1.0 - slant * x) / thin);
			float soft = max(edge, rise / thin);
			inside = (1.0 - smoothstep(1.0 - soft, 1.0 + soft, length(from))) * clamp(2.0 * thin / rise, 0.0, 1.0);
			light = fair > 0.35 ? 0.7 + 0.5 * fair : 0.55;
			hue = form == 2 ? mix(vec3(1.14, 0.9, 0.74), vec3(0.94, 1.0, 1.06), hash(own + 77.7)) : vec3(1.0);   // rust to grey
		} else {
			float wide = 0.2 * (1.0 - 0.3 * up);
			inside = (1.0 - smoothstep(wide - edge, wide + edge, abs(x - 0.15 * (fair - 0.5) * up))) * smoothstep(-rise, rise, 2.0 - up);
			light = 0.7 + 0.5 * fair;
		}
		inside *= smoothstep(-rise, rise, up);
		float more = (1.0 - cover) * inside * shows;
		paint += more * tint * light * hue;
		cover += more;
		}
		if (cover > 0.98) {
			break;
		}
	}
	return vec3((1.0 - shaded) * (1.0 - cover)) + paint;
}

// Ground broken into plates `size` metres across: x is 1 on a line between two plates and 0 off it (the
// lines `line` metres wide), y is the plate's own number, 0 to 1.
vec2 plates(vec2 ground, float size, float line, float along, float deep) {
	vec2 p = ground / size;
	vec2 cell = floor(p);
	float cells = GRAIN_REPEAT / size;
	float nearest = 8.0, next = 8.0;
	vec2 to_nearest = vec2(0.0), to_next = vec2(0.0);
	float number = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 own = vec2(mod(c.x, cells), c.y);
			vec2 to = c + vec2(hash(own + 5.1), hash(own + 9.7)) - p;
			float far = dot(to, to);
			if (far < nearest) {
				next = nearest;
				to_next = to_nearest;
				nearest = far;
				to_nearest = to;
				number = hash(own + 71.3);
			} else if (far < next) {
				next = far;
				to_next = to;
			}
		}
	}
	// how far the line between the two nearest plates is, and how much ground a pixel covers across it
	vec2 over = to_next - to_nearest;
	float long_over = max(length(over), 1e-5);
	float off = dot(0.5 * (to_nearest + to_next), over / long_over) * size;
	vec2 across = abs(over / long_over);
	float pixel = across.x * along + across.y * deep;
	float half_line = 0.5 * line;
	float on = clamp((half_line - off) / max(pixel, 1e-5) + 0.5, 0.0, 1.0) * min(1.0, line / max(pixel, 1e-5));
	return vec2(on, number);
}

// What a kind of floor does to the look of the ground: what the land's colour is multiplied by.
// much: 0 to 1, how strongly this country has it. tint: its things' colour as a share of the land's.
// other: under fallen leaves, the share of the stand's trees that are conifers (needles among the leaves);
// under needles, the share that shed leaves (leaves among the needles).
vec3 floored(int kind, float much, vec3 tint, vec2 ground, float aside, float along, float deep, float other) {
	float squash = clamp(deep / max(along, 1e-6), 1.0, STONE_FLATTEST);
	vec3 look = vec3(1.0);
	if (kind == SAND) {
		// ripples running away from the eye, in patches, their lee sides dark; two sizes
		float patchy = smoothstep(0.4, 0.7, lumps(ground / 4.0 + 61.7, GRAIN_REPEAT / 4.0));   // none in the lee of things, or where the sand is held
		float wave = 0.13;
		vec2 crest = vec2(0.99, -0.14);
		for (int n = 0; n < 2; n++) {
			float shows = 1.0 - smoothstep(0.25, 0.5, (abs(crest.x) * along + abs(crest.y) * deep) / wave);
			if (shows > 0.0) {
				float bend = lumps(ground * vec2(1.6, 1.0) / wave / 6.0 + float(n) * 13.1, GRAIN_REPEAT * 1.6 / wave / 6.0);   // crests wander and run into one another
				float v = fract(dot(ground, crest) / wave + 3.2 * bend);
				// the small ones have a sharp lee edge; the big ones are soft swells
				float lit_by = n == 0 ? (v < 0.72 ? mix(-0.25, 0.55, v / 0.72) : mix(-1.0, -0.25, (v - 0.72) / 0.28)) : 0.5 * sin(v * 6.2832);
				look *= 1.0 + 0.14 * much * shows * lit_by * (n == 0 ? patchy : 0.45);
			}
			wave = 0.5;
			crest = vec2(0.94, 0.34);
		}
		look *= dotted(ground, aside, 0.03 * much, mix(vec3(1.0), tint, 0.6), along, squash, 0.05, 0.6, 4, 29.0);   // a few twigs and seed pods
	} else if (kind == CLAY) {
		// cracks a few centimetres wide round plates half a metre across, and wider ones round the big blocks;
		// the ground is pulled about a little first, so no plate is a neat six-sided tile
		vec2 pulled = ground + 0.5 * (vec2(lumps(ground / 0.9 + 3.3, GRAIN_REPEAT / 0.9), lumps(ground / 0.9 + 47.9, GRAIN_REPEAT / 0.9)) - 0.5);
		float size = 0.5;
		float line = 0.028;
		for (int n = 0; n < 2; n++) {
			float shows = 1.0 - smoothstep(0.2, 0.5, max(along, 0.35 * deep) / size);
			if (shows > 0.0) {
				vec2 plate = plates(pulled * vec2(1.0, 0.8) + float(n) * 37.0, size, line, along, deep);
				look *= mix(vec3(1.0), tint, (n == 0 ? 0.75 : 0.55) * much * shows * plate.x);
				look *= 1.0 + 0.1 * much * shows * (plate.y - 0.5);
			}
			size = 1.7;
			line = 0.05;
		}
	} else if (kind == SALT) {
		// flat pans a little dirty, each its own shade, with ridges of clean salt pushed up between them
		float size = 1.1;
		float shows = 1.0 - smoothstep(0.2, 0.5, max(along, 0.35 * deep) / size);
		if (shows > 0.0) {
			vec2 pulled = ground + 0.35 * (vec2(lumps(ground / 0.7 + 3.3, GRAIN_REPEAT / 0.7), lumps(ground / 0.7 + 47.9, GRAIN_REPEAT / 0.7)) - 0.5);
			vec2 plate = plates(pulled, size, 0.09, along, deep);
			look *= mix(vec3(1.0), vec3(0.9, 0.86, 0.8), much * shows * (1.0 - plate.x) * (0.35 + 0.65 * plate.y));
			look *= mix(vec3(1.0), tint, 0.65 * much * shows * plate.x * smoothstep(0.25, 0.5, lumps(ground / 0.5 + 7.7, GRAIN_REPEAT / 0.5)));   // the ridges are broken, not a net
		}
		look *= dotted(ground, aside, 0.02 * much, tint, along, squash, 0.07, 0.5, 0, 31.0);
	} else if (kind == LITTER) {
		// dark and damp where it lies thick, then sticks and strips of bark, then the leaves
		look *= 1.0 - 0.2 * much * smoothstep(0.35, 0.7, lumps(ground * vec2(1.0, 0.45) / 2.2 + 33.1, GRAIN_REPEAT / 2.2));
		look *= dotted(ground, aside, 0.22 * much, tint * 0.72, along, squash, 0.3, 0.45, 4, 43.0);
		look *= dotted(ground, aside, 0.8 * much, tint, along, squash, 0.13, 0.7, 2, 47.0);
	} else if (kind == NEEDLES) {
		// a rusty mat of needles, darker where it lies deep, twigs and a few cones (pebble-shaped) on it
		look *= 1.0 - 0.18 * much * smoothstep(0.35, 0.7, lumps(ground * vec2(1.0, 0.45) / 1.6 + 13.1, GRAIN_REPEAT / 1.6));
		look *= dotted(ground, aside, 0.12 * much, tint * 0.7, along, squash, 0.35, 0.4, 4, 43.0);
		look *= dotted(ground, aside, 0.05 * much, tint * 0.85, along, squash, 0.12, 0.9, 0, 37.0);
		look *= dotted(ground, aside, 0.95 * much, tint, along, squash, 0.09, 0.5, 7, 47.0);
		look *= dotted(ground, aside, 0.9 * much, tint * 1.1, along, squash, 0.065, 0.5, 7, 41.0);
		if (other > 0.05) {   // broadleaves among the conifers: their leaves on the needles
			look *= dotted(ground, aside, much * other, tint * vec3(1.2, 1.05, 0.75), along, squash, 0.112, 0.6, 6, 49.0);
		}
	} else if (kind == LEAVES) {
		// fallen leaves of every colour in drifts, over darker damp ones, and sticks
		look *= 1.0 - 0.2 * much * smoothstep(0.35, 0.7, lumps(ground * vec2(1.0, 0.45) / 2.2 + 33.1, GRAIN_REPEAT / 2.2));
		look *= dotted(ground, aside, 0.18 * much, tint * 0.72, along, squash, 0.35, 0.4, 4, 43.0);
		// three layers over one another, so where they drift they cover the soil and hide each other's edges
		// three layers over one another, older and darker below, their cells at sizes that never line up
		look *= dotted(ground, aside, 1.0 * much, tint * 0.72, along, squash, 0.153, 0.6, 6, 51.0);
		look *= dotted(ground, aside, 1.0 * much, tint * 0.88, along, squash, 0.112, 0.6, 6, 49.0);
		look *= dotted(ground, aside, 1.0 * much, tint, along, squash, 0.083, 0.6, 6, 47.0);
		// twigs and fallen sticks lying over the leaves (Jim, 2026-12-10: "branches and twigs drawn in with the leaves")
		look *= dotted(ground, aside, 0.12 * much, tint * 0.6, along, squash, 0.5, 0.35, 4, 61.0);
		if (other > 0.05) {   // conifers among the broadleaves: their needles and cones on the leaves
			look *= dotted(ground, aside, 0.9 * much * other, tint * vec3(1.05, 0.82, 0.66), along, squash, 0.065, 0.5, 7, 41.0);
			look *= dotted(ground, aside, 0.06 * much * other, tint * vec3(0.8, 0.62, 0.5), along, squash, 0.12, 0.9, 0, 37.0);
		}
	} else if (kind == JUNGLE) {
		// big leaves, brown and near black, and fallen sticks; under them the dark damp soil
		look *= 1.0 - 0.25 * much * smoothstep(0.3, 0.7, lumps(ground * vec2(1.0, 0.45) / 2.6 + 3.1, GRAIN_REPEAT / 2.6));
		look *= dotted(ground, aside, 0.22 * much, tint * 0.65, along, squash, 0.5, 0.4, 4, 43.0);
		look *= dotted(ground, aside, 0.85 * much, tint, along, squash, 0.24, 0.55, 8, 53.0);
		look *= dotted(ground, aside, 0.8 * much, tint * 0.9, along, squash, 0.13, 0.6, 8, 47.0);
	} else if (kind == GRIT) {
		vec3 stone = mix(vec3(1.0), tint, 0.7);
		look *= dotted(ground, aside, 0.14 * much, stone, along, squash, 0.1, 0.7, 0, 53.0);
		look *= dotted(ground, aside, 0.3 * much, stone, along, squash, 0.045, 0.75, 0, 59.0);
	} else if (kind == GRASS) {
		// a sward: the ground between the tufts takes the grass's colour too, in ragged sheets, so the tufts
		// are not green dots on bare soil; the tufts are of two sizes, the big ones darker
		vec3 blade = mix(vec3(1.0), tint, 0.7);
		float sward = smoothstep(0.25, 0.6, 0.6 * lumps(ground * vec2(1.0, 0.45) / 2.2 + 91.3, GRAIN_REPEAT / 2.2) + 0.4 * lumps(ground / 0.5 + 17.9, GRAIN_REPEAT / 0.5));
		look *= mix(vec3(1.0), blade * 0.92, 0.8 * much * sward);
		look *= dotted(ground, aside, 0.35 * much, blade * 0.93, along, squash, 0.26, 1.3, 1, 61.0);
		look *= dotted(ground, aside, 0.6 * much, blade * 1.04, along, squash, 0.09, 1.7, 1, 67.0);
	} else if (kind == CROP) {
		// drill rows a hand apart running off at a slant, the stubble standing in them
		vec2 drill = vec2(0.9, 0.44);
		float gap = 0.3;
		float shows = 1.0 - smoothstep(0.25, 0.5, (abs(drill.x) * along + abs(drill.y) * deep) / gap);
		float in_row = 1.0 - smoothstep(0.1, 0.6, abs(fract(dot(ground, drill) / gap) - 0.5) * 2.0);
		vec3 straw = mix(vec3(1.0), tint, 0.55);
		look *= mix(vec3(1.0), mix(vec3(0.82), straw, in_row), 0.32 * much * shows);
		look *= dotted(ground, aside, 0.55 * much * mix(0.25, 1.0, in_row), straw * 0.92, along, squash, 0.06, 1.6, 3, 71.0);
	} else if (kind == MUD) {
		// sheets of standing water that take the sky's light, and peg roots standing out of the mud
		float wet = lumps(ground * vec2(1.0, 0.45) / 2.2 + 83.3, GRAIN_REPEAT / 2.2) + 0.3 * lumps(ground / 0.5 + 7.7, GRAIN_REPEAT / 0.5);
		float water = smoothstep(0.7, 0.74, wet) * much;
		look *= mix(vec3(1.0), vec3(0.95, 1.1, 1.3), 0.6 * water);
		look *= 1.0 - 0.25 * much * smoothstep(0.55, 0.7, wet) * (1.0 - water);
		look *= dotted(ground, aside, 0.3 * much * (1.0 - water), tint, along, squash, 0.12, 2.4, 3, 73.0);
	} else if (kind == ROCK) {
		// Long slabs parted by cracks, some of the rock weathered pale and warm. No crack is a ruled line and
		// they make no net of tiles: the ground is pulled about first, at two sizes, so each crack wanders,
		// and a crack is open for a stretch and tight for the next. The weathering lies in soft patches of
		// its own, not slab by slab, so no slab shows as a flat shape where its cracks are tight.
		float size = 2.2;
		float shows = 1.0 - smoothstep(0.2, 0.5, max(along, 0.35 * deep) / size);
		if (shows > 0.0) {
			vec2 pulled = ground + 1.5 * (vec2(lumps(ground / 2.9 + 3.3, GRAIN_REPEAT / 2.9), lumps(ground / 2.9 + 47.9, GRAIN_REPEAT / 2.9)) - 0.5)
					+ 0.35 * (vec2(lumps(ground / 0.55 + 13.3, GRAIN_REPEAT / 0.55), lumps(ground / 0.55 + 27.9, GRAIN_REPEAT / 0.55)) - 0.5);
			vec2 plate = plates(pulled * vec2(0.4, 1.0), size, 0.07, 0.4 * along, deep);
			float open = smoothstep(0.4, 0.6, lumps(ground / 1.7 + 91.7, GRAIN_REPEAT / 1.7));
			look *= mix(vec3(1.0), tint, 0.8 * much * shows * plate.x * open);
			float weathered = 0.6 * lumps(ground * vec2(0.5, 1.0) / 2.3 + 17.1, GRAIN_REPEAT * 0.5 / 2.3) + 0.4 * lumps(ground / 0.6 + 61.3, GRAIN_REPEAT / 0.6);
			look *= mix(vec3(1.0), vec3(1.42, 1.24, 1.0), 0.85 * much * shows * smoothstep(0.5, 0.72, weathered));
			look *= 1.0 - 0.12 * much * shows * smoothstep(0.42, 0.25, weathered);
		}
		look *= dotted(ground, aside, 0.07 * much, mix(vec3(1.0), tint, 0.5), along, squash, 0.07, 0.6, 0, 79.0);
	} else if (kind == SNOW) {
		// wind-packed snow: long ridges cut by the wind, their undercut lee edges in the tint's shade, and
		// small ripples between them
		vec2 crest = vec2(0.97, 0.24);
		float wave = 0.9;
		for (int n = 0; n < 2; n++) {
			float shows = 1.0 - smoothstep(0.25, 0.5, (abs(crest.x) * along + abs(crest.y) * deep) / wave);
			if (shows > 0.0) {
				float bend = lumps(ground * vec2(1.3, 1.0) / wave / 4.0 + float(n) * 19.3, GRAIN_REPEAT * 1.3 / wave / 4.0);
				float v = fract(dot(ground, crest) / wave + 2.6 * bend);
				float lee = smoothstep(0.78, 1.0, v);
				look *= mix(vec3(1.0), tint, (n == 0 ? 0.6 : 0.3) * much * shows * lee);
				look *= 1.0 + 0.05 * much * shows * (1.0 - lee) * (v - 0.4);
			}
			wave = 0.22;
			crest = vec2(0.99, 0.12);
		}
	} else if (kind == MOSS) {
		// a mat of moss and lichen: cushions of the tint in ragged sheets, pale crusts of lichen between them
		vec3 mat = mix(vec3(1.0), tint, 0.75);
		float cushions = smoothstep(0.3, 0.6, 0.55 * lumps(ground * vec2(1.0, 0.5) / 1.6 + 23.9, GRAIN_REPEAT / 1.6) + 0.45 * lumps(ground / 0.35 + 5.3, GRAIN_REPEAT / 0.35));
		look *= mix(vec3(1.0), mat * 0.9, 0.8 * much * cushions);
		float lichen = smoothstep(0.62, 0.75, lumps(ground / 0.6 + 77.1, GRAIN_REPEAT / 0.6)) * (1.0 - cushions);
		look *= mix(vec3(1.0), vec3(1.25, 1.24, 1.12), 0.6 * much * lichen);
		look *= dotted(ground, aside, 0.3 * much, mat * 0.85, along, squash, 0.14, 0.5, 0, 83.0);
	} else if (kind == LAVA) {
		// Billows a metre or two across. Each lobe has its own shade; the glassy ones shine silver on their
		// backs, the weathered ones are dull and a little brown with dust. Dark cracks lie where lobes meet,
		// open for a stretch and tight for the next. Some lobes are roped: finger-thick folds in bent rows
		// across the flow (drawn a hand wide, or they would not show). A green sprig stands in a crack here
		// and there (the tint), and nothing else grows.
		float size = 1.5;
		float shows = 1.0 - smoothstep(0.2, 0.5, max(along, 0.35 * deep) / size);
		if (shows > 0.0) {
			vec2 pulled = ground + 1.1 * (vec2(lumps(ground / 2.3 + 3.3, GRAIN_REPEAT / 2.3), lumps(ground / 2.3 + 47.9, GRAIN_REPEAT / 2.3)) - 0.5)
					+ 0.3 * (vec2(lumps(ground / 0.45 + 13.3, GRAIN_REPEAT / 0.45), lumps(ground / 0.45 + 27.9, GRAIN_REPEAT / 0.45)) - 0.5);
			vec2 lobe = plates(pulled * vec2(0.55, 1.0), size, 0.1, 0.55 * along, deep);
			float open = smoothstep(0.3, 0.55, lumps(ground / 1.3 + 91.7, GRAIN_REPEAT / 1.3));
			look *= 1.0 - 0.78 * much * shows * lobe.x * open;
			float glassy = smoothstep(0.35, 0.65, 0.5 * lobe.y + 0.5 * lumps(ground / 3.1 + 71.3, GRAIN_REPEAT / 3.1));
			look *= 1.0 + 0.2 * much * shows * (lobe.y - 0.5);
			look *= mix(vec3(1.0), vec3(1.3, 1.33, 1.4), 0.7 * much * shows * glassy * (1.0 - lobe.x));
			float dusty = smoothstep(0.6, 0.8, lumps(ground * vec2(0.5, 1.0) / 2.7 + 17.1, GRAIN_REPEAT * 0.5 / 2.7));
			look *= mix(vec3(1.0), vec3(1.12, 1.0, 0.86), 0.6 * much * shows * dusty * (1.0 - glassy));
		}
		float wave = 0.11;
		vec2 crest = vec2(0.97, 0.24);
		float roped = 1.0 - smoothstep(0.25, 0.5, (abs(crest.x) * along + abs(crest.y) * deep) / wave);
		if (roped > 0.0) {
			float patchy = smoothstep(0.5, 0.7, lumps(ground / 2.1 + 61.7, GRAIN_REPEAT / 2.1));
			float bend = lumps(ground * vec2(1.6, 1.0) / wave / 5.0 + 13.1, GRAIN_REPEAT * 1.6 / wave / 5.0);
			look *= 1.0 + 0.22 * much * roped * patchy * sin(6.2832 * (dot(ground, crest) / wave + 4.0 * bend));
		}
		look *= dotted(ground, aside, 0.024 * much, tint, along, squash, 0.16, 1.5, 1, 89.0);
	} else if (kind == CLINKER) {
		// Nothing smooth anywhere: sharp blocks, and cinders between them, standing close, each its own shade
		// and some rusted (the tint is their colour), with black gaps between.
		look *= 1.0 - 0.3 * much * smoothstep(0.3, 0.7, lumps(ground / 0.8 + 33.1, GRAIN_REPEAT / 0.8));
		look *= dotted(ground, aside, 0.55 * much, tint, along, squash, 0.3, 0.85, 5, 97.0);
		look *= dotted(ground, aside, 0.8 * much, tint * 1.12, along, squash, 0.11, 0.9, 5, 101.0);
	}
	return look;
}

void vertex() {
	skyline = UV.x;
	if (UV.y > 0.5) {
		// The strip's lower edge. Nothing of it shows below the skyline of the next strip nearer, so it is
		// drawn down to that and no further, a little lower for what the nearer skyline does between two of
		// this strip's readings: on a hillside a strip drawn down to the lowest land in view would be worked
		// out over most of the screen and then covered.
		float lower = eye.w;
		if (nearer.w >= 0.0) {
			float least = 1e9, most = -1e9;   // the nearer skyline's lowest and highest about here
			for (int n = -2; n <= 2; n++) {
				float aside = (VERTEX.x + 0.5 * float(n) * strip.y - strip.z) / strip.x;
				float height = reading((nearer.z + aside * nearer.x) / nearer.y, int(nearer.w)).r;
				least = min(least, height);
				most = max(most, height);
			}
			least -= 0.5 * (most - least) + below + 0.002 * nearer.x;
			lower = min(lower, (eye.x - least) * strip.x / nearer.x - eye.x);
		}
		VERTEX.y = lower;
	}
	at = VERTEX;
}

void fragment() {
	float down = (eye.x + at.y) / strip.x;   // how steeply the eye looks down at this pixel,
	float aside = (at.x - strip.z) / strip.x; // and how far to the side
	// (how dry the two strips are is read once, where the eye's line crosses each: it changes far more slowly
	// than the place the line is pinned to below)
	float dry = lie.z * dry_on(strip, lie.z, at.x - strip.z);
	float there_dry = lie.w * dry_on(nearer, lie.w, aside * nearer.x);
	vec2 shaped = dry > 0.0 ? shape(at.x - strip.z, strip.x - eye.y) * dry : vec2(0.0);
	float top = skyline + shaped.x;
	// Where the rig has dug the driven ground or heaped it, the land at the drive goes down or up with it,
	// and comes back to itself up the hole's far side (dip()). Only the strip at the drive and the ground
	// from the next one to it are near enough for that; water stays level whatever the bed under it does.
	bool by_drive = nearer.x - eye.y < MOVED_REACH;
	float follows = by_drive ? clamp(nearer.w >= 0.0 ? there_dry : dry, 0.0, 1.0) : 0.0;
	if (follows > 0.0 && strip.x - eye.y < MOVED_REACH) {
		top += dip(moved(at.x - strip.z) * follows, strip.x - eye.y);
	}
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
	vec2 there_shaped = there_dry > 0.0 ? shape(aside * nearer.x, nearer.x - eye.y) * there_dry : vec2(0.0);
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
		// The eye's line is under the ground at this strip and over it at the nearer one, so it meets the
		// ground between: each look says on which side of the place looked at the meeting is, and the next
		// look is where the ground as just read would have it, or halfway if that is not between the two
		// sides known. (Looking only where the last look pointed never settles on steep land seen far to
		// the side: the ground read is then too far along the route from the ground met.)
		float under = 0.0, clear_of = 1.0;   // shares of the way to the nearer strip: the line is under the ground at one, clear of it at the other
		for (int again = 0; again < PINNED; again++) {
			float along_m = aside * (strip.x - share * gap);   // metres along the route from the eye
			here = reading((strip.z + along_m) / strip.y, int(strip.w));
			shaped = dry > 0.0 ? shape(along_m, strip.x - eye.y) * dry : vec2(0.0);
			far_top = here.r + shaped.x;
			there = reading((nearer.z + along_m) / nearer.y, int(nearer.w));
			there_shaped = there_dry > 0.0 ? shape(along_m, nearer.x - eye.y) * there_dry : vec2(0.0);
			there_height = there.r + there_shaped.x;
			float sunk = follows > 0.0 ? moved(along_m) * follows : 0.0;
			if (eye.x - down * (strip.x - share * gap) < mix(far_top, there_height, share) + dip(sunk, strip.x - share * gap - eye.y)) {
				under = share;
			} else {
				clear_of = share;
			}
			over = (there_height - far_top) - down * gap;
			float next = over < -1e-6 ? ((eye.x - far_top) - down * strip.x) / over : -1.0;   // -1: the ground as read here never meets the line
			if (sunk != 0.0) {
				// The far side of a hole is a straight slope too, from where it leaves the land as it lay
				// (`leaves`, as a share) down to the nearer strip. A line that would meet the land nearer
				// than that meets the hole's side instead.
				float leaves = (strip.x - eye.y - abs(sunk) * HOLE_SIDE) / gap;
				if (leaves < 1.0 && (next < 0.0 || next > leaves)) {
					float side_far = far_top + sign(sunk) * (abs(sunk) - (strip.x - eye.y) / HOLE_SIDE);
					float side_near = there_height + sign(sunk) * (abs(sunk) - (nearer.x - eye.y) / HOLE_SIDE);
					float side_over = (side_near - side_far) - down * gap;
					float on_side = side_over < -1e-6 ? ((eye.x - side_far) - down * strip.x) / side_over : -1.0;
					if (on_side >= leaves) {
						next = min(on_side, 1.0);
						over = side_over;     // (what follows wants the slope the line met)
						far_top = side_far;
					}
				}
			}
			if (next < under || next > clear_of) {
				next = 0.5 * (under + clear_of);
			}
			float moved = abs(next - share) * gap;
			share = next;
			if (moved < SETTLED * strip.x) {
				break;   // looking again would find the same place
			}
		}
	}
	float away = strip.x - share * gap;   // metres from the eye
	vec4 stone = stony(at.x / strip.y, int(strip.w));
	if (nearer.w >= 0.0) {
		float along_m = aside * away;
		stone = mix(stony((strip.z + along_m) / strip.y, int(strip.w)), stony((nearer.z + along_m) / nearer.y, int(nearer.w)), share);
	}
	float water = smoothstep(0.05, 0.35, -stone.r);   // 1 on water; its edge falls between a reading that is water and one that is not
	vec3 colour = mix(here.gba, there.gba, share);
	// a hump's face toward the sun is brighter, its far face darker (water has no humps)
	colour *= mix(lit(mix(shaped.y, there_shaped.y, share)), 1.0, water);

	vec2 ground = vec2(eye.z + aside * away, away - eye.y);   // metres along the route and out from it
	// Where the rig has dug the driven ground or heaped it, the land's edge has gone down or up with it
	// (dip()). That ground is bare: the land's colour without its stones and litter, which would be drawn
	// out down a hole's side, then the soil's own colour deeper down, darker the deeper in the hole it lies.
	float bare = 0.0;
	if (follows > 0.0 && ground.y < MOVED_REACH) {
		float sunk = dip(moved(aside * away) * follows, ground.y);
		if (abs(sunk) > BARE_FROM) {
			vec4 soil = texelFetch(bared, ivec2(clamp(int(floor((aside * away - lie.x) / lie.y + 0.5)), 0, textureSize(bared, 0).x - 1), 0), 0);
			bare = soil.a * smoothstep(BARE_FROM, BARE_WHOLE, abs(sunk)) * (1.0 - water);
			// (as the cut face of the driven ground has it: the land's own colour at the top, the soil's deeper down)
			vec3 side = mix(colour, soil.rgb, smoothstep(SOIL_FROM, SOIL_WHOLE, -sunk));
			// churned: darker than the land on top (damp, turned over), mottled with clods and their
			// shadows at two sizes, and streaked along the way the wheels went
			vec2 churn_at = vec2(ground.x, ground.y * 3.0 + sunk * 4.0);
			float churn = lumps(churn_at / CHURN_SMALL, GRAIN_REPEAT / CHURN_SMALL) * 0.55 + lumps(churn_at / CHURN_BIG + 7.1, GRAIN_REPEAT / CHURN_BIG) * 0.45;
			float streak = lumps(vec2(ground.x / CHURN_STREAK, ground.y * 9.0 + sunk * 12.0), GRAIN_REPEAT / CHURN_STREAK);
			float clod_shadow = smoothstep(0.62, 0.8, churn) * 0.35 + smoothstep(0.7, 0.9, streak) * 0.2;
			side *= CHURN_DARK * (0.82 + 0.36 * churn) * (1.0 - clod_shadow);
			colour = mix(colour, side * (1.0 - HOLE_SHADE * smoothstep(0.0, HOLE_DARKEST, -sunk)), bare);
		}
	}
	// Metres of ground a pixel covers along the route, and going away from the eye. Worked out from the
	// eye's line itself, not from the pixels next door: far strips are a pixel or two tall, and next door
	// is then another strip.
	float pixel = abs(dFdy(at.y));   // metres of the strip's own plane in one pixel
	float along = pixel * away / strip.x;
	float deep = over < -1e-6 ? gap * pixel * abs(over + (at.y + far_top) * gap / strip.x) / (over * over) : 0.0;
	// That took the ground to lie the same all along the route. Seen to one side, the eye's line runs along
	// the route as it goes out, and where the ground rises along the route (a ledge's riser, a washout's
	// bank, the side of a hump) it rises along the line too: the side of the step that faces the eye covers
	// more of the screen, its other side less. Left out, stones and litter on a riser seen from the side
	// were drawn as if the ground lay flat, as streaks hanging under the step.
	if (deep > 0.0) {
		float falls = -over / gap;   // how fast the eye's line comes down on the ground going out, were the ground the same all along the route
		deep *= falls / max(abs(falls + aside * mix(shaped.y, there_shaped.y, share)), 0.25 * falls);
	}
	float covers = max(along * GRAIN_WIDE, deep * GRAIN_TALL);
	float size = FINEST_GRAIN;
	float grain = 0.0;
	for (int n = 0; n < GRAINS; n++) {
		if (covers < 2.0 * size) {
			grain += (1.0 - smoothstep(1.0, 2.0, covers / size)) * (lumps(ground / size + float(n) * 17.3, GRAIN_REPEAT / size) - 0.5);
		}
		size *= 4.0;
	}
	float clear = exp(-max(away - eye.y, 0.0) * haze_per_m);   // the haze takes the grain as it takes the land
	colour *= 1.0 + GRAIN_DEPTH * grain * clear * (1.0 - water);

	if (stone.r > 0.004) {
		// patches with ragged edges; the stonier the ground, the more of it they take
		float patch = 0.65 * lumps(ground / STONE_PATCH + 3.1, GRAIN_REPEAT / STONE_PATCH)
				+ 0.35 * lumps(ground * 4.0 / STONE_PATCH + 9.7, GRAIN_REPEAT * 4.0 / STONE_PATCH);
		float thick = smoothstep(-0.08, 0.12, patch - (0.5 + (0.5 - stone.r) * 0.75));
		// (no stones on ground that stands up to face the eye, a step's riser or a strip's own face: every
		// pixel up it is the same place on the ground, or nearly, and a stone there is drawn out into a streak)
		float lying = smoothstep(FACE_STEEPEST, FACE_LYING, deep / max(along, 1e-6));
		if (thick > 0.0 && bare < 1.0 && lying > 0.0) {
			float squash = clamp(deep / max(along, 1e-6), 1.0, STONE_FLATTEST);
			// under lying snow (the floor there is snow: backdrop_slice.gd) the stones are capped with it, and
			// the deeper it lies the more of the small ones it buries
			ivec2 room = textureSize(stones, 0);
			vec4 floor_at = texelFetch(stones, ivec2(clamp(int(floor(at.x / strip.y + 0.5)), 0, room.x - 1), int(strip.w) + room.y / 3), 0);
			float snowy = int(floor_at.r + 0.5) == SNOW ? smoothstep(0.45, 1.0, floor_at.g) : 0.0;
			colour *= mix(vec3(1.0), strewn(ground, aside, thick * (1.0 - 0.45 * snowy), stone.gba, along, squash, snowy), clear * (1.0 - bare) * lying);
		}
	}
	// the floor of whichever kind of country is nearest, the edge between two kinds ragged
	// (not where the eye's line misses the ground between two strips and the pixel is a strip's own face:
	// there every pixel is the same place on the ground, and nothing can be laid out on it)
	if (along < LEAF_WASH_TO && floor_detail > 0.0 && share > 0.002 && share < 0.998 && deep > 0.0 && water <= 0.0 && bare < 1.0) {
		float ragged = lumps(ground / FLOOR_PATCH + 23.9, GRAIN_REPEAT / FLOOR_PATCH);
		bool nearer_one = nearer.w >= 0.0 && share > 0.25 + 0.5 * ragged;
		float place = nearer.w >= 0.0 ? ((nearer_one ? nearer.z : strip.z) + aside * away) / (nearer_one ? nearer.y : strip.y) : at.x / strip.y;
		ivec2 room = textureSize(stones, 0);
		ivec2 reading_at = ivec2(clamp(int(floor(place + lumps(ground / FLOOR_PATCH + 57.1, GRAIN_REPEAT / FLOOR_PATCH))), 0, room.x - 1), int(nearer_one ? nearer.w : strip.w));
		vec4 floor_here = texelFetch(stones, reading_at + ivec2(0, room.y / 3), 0);
		if (floor_here.r > 0.5 && floor_here.g > 0.0) {
			vec3 floor_tint = texelFetch(stones, reading_at + ivec2(0, 2 * (room.y / 3)), 0).rgb;
			int floor_kind = int(floor_here.r + 0.5);
			if (floor_kind == LITTER || floor_kind >= NEEDLES) {
				// A forest's floor is its fallen leaves as far as the eye can see, not the map's green: the
				// ground takes the leaves' colour in drifts, more of it the thicker they lie. Near the eye the
				// leaves themselves are drawn over it (floored()).
				// The leaves drawn near the eye are then given as shares of this washed colour, so they come out
				// their own colour and not twice as dark and red.
				float drifts = 0.55 + 0.45 * lumps(ground / 5.0 + 71.3, GRAIN_REPEAT / 5.0);
				vec3 washed = mix(vec3(1.0), floor_tint * LEAF_WASH_LIGHT * (floor_kind == NEEDLES ? 1.3 : 1.0), clamp(LEAF_WASH * floor_here.g * floor_detail * drifts, 0.0, 1.0) * clear * (1.0 - bare)
						* (1.0 - smoothstep(LEAF_WASH_TO * 0.4, LEAF_WASH_TO, along)));   // (faded out with distance: a hard stop drew a line across the land)
				colour *= washed;
				floor_tint /= max(washed, vec3(0.05));
			}
			if (along < 0.3) {
			colour *= mix(vec3(1.0), floored(int(floor_here.r + 0.5), floor_here.g * floor_detail * (1.0 - smoothstep(0.18, 0.3, along)), floor_tint, ground, aside, along, deep, floor_here.b), clear * (1.0 - bare));
			}
		}
	}
	vec3 light = mix(haze_light, lamplit(daylight, vec3(aside * away, eye.x - down * away, away - eye.y)), clear);   // lamplit: the rig's lamps, on the ground where the eye's line meets it
	vec3 seen = colour * light;
	if (water > 0.0) {
		// how steeply the eye's line meets level water: 0 along it, 1 straight down
		float steep = clamp(down / sqrt(1.0 + down * down + aside * aside), 0.0, 1.0);
		// ripples, long along the route: each shows where it still stands a few pixels tall
		float ripple = 0.0;
		float wave = RIPPLE;
		float fine = 0.0;   // the small ones alone: their crests flash the sun
		float drift = RIPPLE_DRIFT * TIME;
		float stands = max(along * GRAIN_WIDE, deep * RIPPLE_TALL);
		for (int n = 0; n < RIPPLES; n++) {
			if (stands < 2.0 * wave) {
				float one = (1.0 - smoothstep(1.0, 2.0, stands / wave)) * (lumps(ground * vec2(1.0 / RIPPLE_LONG, 1.0) / wave + vec2(0.13 * drift, drift) + float(n) * 29.7, GRAIN_REPEAT / RIPPLE_LONG / wave) - 0.5);
				ripple += n < 3 ? one : STREAK * one;
				fine += n < 2 ? one : 0.0;
			}
			wave *= 4.0;
			drift *= 0.5;
		}
		// looked down on, water shows more of its own colour; looked along, more of the sky, from higher up
		// than the pale foot of it, or far water would be a white sheet; the ripples' near faces catch the
		// pale light and their far faces show the water
		float lamp = lamp_share(vec3(aside * away, eye.x - down * away, away - eye.y)) * clamp(1.0 - dot(daylight, vec3(0.3, 0.6, 0.1)), 0.0, 1.0);   // by day the sun is the brighter
		// by the drive it is the water the rig wades, and shows that water's colour: the two are one water
		float near = 1.0 - smoothstep(OWN_NEAR, OWN_FAR, away - eye.y);
		float mirror = mix(MIRROR_MOST, MIRROR_LEAST, max(steep, near)) * (1.0 - LAMP_SHOWS_WATER * lamp);
		vec3 sky = mix(sky_foot, sky_top, mix(SKY_MIRRORED, 1.0, steep));
		float dark = 1.0 - smoothstep(0.08, 0.3, dot(sky_foot, vec3(0.3, 0.6, 0.1)));   // 1 in the dead of night
		vec3 own = mix(seen * WATER_OWN, water_own * light, mix(0.6, 1.0, near));
		vec3 wet = mix(own, sky * mix(1.0, NIGHT_WATER, dark), mirror);
		wet = mix(wet, ripple > 0.0 ? max(sky_foot * mix(1.0, NIGHT_SHEEN, dark), LAMP_WARM * lamp) : own * 0.85, min(abs(ripple) * RIPPLE_DEPTH, RIPPLE_MOST) * clear);
		wet += GLINT * smoothstep(GLINT_FROM, GLINT_FROM + 0.15, fine) * daylight * clear * (1.0 - dark);   // crests flash the sun
		seen = mix(seen, mix(sky_foot, wet, clear), water);   // and the haze takes it as it takes the land
	}
	seen = mix(seen, fog.rgb, 1.0 - exp(-max(away - eye.y, 0.0) * fog.a));   // the fog takes the land by its distance
	COLOR = vec4(seen, 1.0);
}
