// One strip of the land beside the route: from its skyline down to where the next strip nearer the eye takes
// over. For every pixel it works out where on the real ground the eye is looking (between this strip's
// skyline and the nearer one's), so colour runs smoothly from strip to strip and the ground's own grain lies
// flat on the land and shrinks toward the horizon. Seen at a low angle, ground is squashed top to bottom, and
// round lumps would show as streaks; so each grain is drawn as long, going away from the eye, as it takes to
// look about as tall as it is wide.
// `land` holds every strip's readings: a row for each strip, a pixel for each reading.
//   R: height as seen (m), the map's smooth land   G, B, A: its colour, lit and hazed
// `shapes` is the driven ground's own humps, ledges and dips along the route (m above or below the smooth
// ground, one pixel per reading), without its bumps: the grain stands for those. The land beside the drive lies the same way, less and less with distance,
// and not in straight rows: going out from the drive a hump or a ledge wanders along the route and in
// places dies away, as a real ridge does.
// A vertex's UV is (height of the strip's smooth skyline above it, 1 on the strip's lower edge); the mesh
// stands a little higher than that skyline, and what is above the true one is not drawn.
shader_type canvas_item;
render_mode unshaded;

const float GRAIN_REPEAT = 4096.0;   // metres along the route before the grain comes round again
const float GRAIN_DEPTH = 0.22;      // how much lighter and darker the grain makes the land, at most
const float FINEST_GRAIN = 0.25;     // metres; each coarser grain is four times the size
const int GRAINS = 7;
const int SLOPE_OVER = 4;            // the driven shapes' slope is taken over this many readings each way
const float WANDER_SIZE = 16.0;      // metres across one swing of a ridge's wandering; a quarter-size wobble rides on it
const float FADE_SIZE = 8.0;         // metres across a patch where the shapes die away
const float DRIFT_BY = 16.0;         // metres out from the drive by which the wandering and the patches are whole,
                                     // so the land right behind the drive still lies as the drive does
const float LONGEST_GRAIN = 6.0;     // a grain can be up to 4 to this power times as long as it is wide

uniform sampler2D land : filter_nearest, repeat_disable;
uniform sampler2D shapes : filter_nearest, repeat_disable;
uniform vec4 strip;    // x: metres from the eye   y: metres between readings   z: the eye's x from the first reading   w: its row
uniform vec4 nearer;   // the same for the next strip nearer the eye; w < 0 for the nearest, whose "nearer strip" is the drive itself
uniform vec4 eye;      // x: its height (m)   y: metres it stands back from the drive   z: its x in the grain   w: the strip's lower edge (m, y down)
uniform vec4 lie;      // x: the first shape reading's x from the eye   y: metres between them   z: share of the shapes this strip has   w: and the nearer one
uniform float wander = 0.5;      // metres a shape can wander along the route for each metre out from the drive
uniform float sun_along = 0.0;   // how much brighter ground gets per unit of fall along the route, while the fall is gentle
uniform float shade = 0.45;      // how bright ground is with no sun on it, where level ground in the sun is 1
uniform float haze_per_m = 0.0001;

varying vec2 at;         // where this pixel is in the strip's own metres (y down)
varying float skyline;   // height of the strip's smooth skyline above it

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

// Smooth lumps one cell across; along the route they come round again after `cells`.
float lumps(vec2 p, float cells) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, cells), x1 = mod(i.x + 1.0, cells);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

// A strip's reading at a place along it (in readings from its first), run straight between two readings.
vec4 reading(float place, int row) {
	int width = textureSize(land, 0).x;
	float whole = floor(place);
	int i = clamp(int(whole), 0, width - 2);
	return mix(texelFetch(land, ivec2(i, row), 0), texelFetch(land, ivec2(i + 1, row), 0), clamp(place - whole, 0.0, 1.0));
}

// What becomes of the driven ground's shapes `off` metres out from the drive, at x along the route in the
// grain: x is how far along the route they have wandered, y the share of their height they keep.
// On the drive itself they are as driven.
vec2 drift(float x, float off) {
	vec2 p = vec2(x, off);
	float swing = (lumps(p / WANDER_SIZE + 5.3, GRAIN_REPEAT / WANDER_SIZE) - 0.5) * 2.0
			+ (lumps(p * 4.0 / WANDER_SIZE + 31.7, GRAIN_REPEAT * 4.0 / WANDER_SIZE) - 0.5) * 0.5;
	float patch = smoothstep(0.2, 0.7, lumps(p / FADE_SIZE + 71.1, GRAIN_REPEAT / FADE_SIZE));
	float whole = smoothstep(0.0, DRIFT_BY, off);
	return vec2(wander * off * swing * whole, mix(1.0, patch, whole));
}

// How bright ground that rises `slope` along the route is, where level ground is 1: as LandLight.lit has it.
float lit(float slope) {
	return shade + max((1.0 - shade) - slope * sun_along, 0.0) / sqrt(1.0 + slope * slope);
}

// One size of grain at a place on the ground (metres along the route, metres out), each lump `size` wide and
// `size` times 4 to the power `longer` long.
float grain_of(vec2 ground, float size, float longer, float n) {
	float level = floor(longer);
	vec2 near = vec2(size, size * pow(4.0, level));
	float short_ones = lumps(ground / near + n * 17.3 + level * 7.1, GRAIN_REPEAT / size);
	float long_ones = lumps(ground / vec2(near.x, near.y * 4.0) + n * 17.3 + (level + 1.0) * 7.1, GRAIN_REPEAT / size);
	return mix(short_ones, long_ones, smoothstep(0.0, 1.0, longer - level)) - 0.5;
}

// The driven ground's shape so far to the side of the eye and `off` metres out from the drive:
// x its height, y its slope along the route.
vec2 shape(float aside_m, float off) {
	vec2 drifted = drift(eye.z + aside_m, off);
	int width = textureSize(shapes, 0).x;
	float place = (aside_m + drifted.x - lie.x) / lie.y;
	float whole = floor(place);
	int i = clamp(int(whole), 0, width - 2);
	float part = clamp(place - whole, 0.0, 1.0);
	float height = mix(texelFetch(shapes, ivec2(i, 0), 0).r, texelFetch(shapes, ivec2(i + 1, 0), 0).r, part);
	int before = max(i - SLOPE_OVER, 0), after = min(i + SLOPE_OVER, width - 2);
	float behind = mix(texelFetch(shapes, ivec2(before, 0), 0).r, texelFetch(shapes, ivec2(before + 1, 0), 0).r, part);
	float ahead = mix(texelFetch(shapes, ivec2(after, 0), 0).r, texelFetch(shapes, ivec2(after + 1, 0), 0).r, part);
	float slope = (ahead - behind) / (float(max(after - before, 1)) * lie.y);
	return vec2(height, slope) * drifted.y;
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
	float away = strip.x - share * gap;   // metres from the eye
	vec3 colour = mix(here.gba, there.gba, share);
	// a hump's face toward the sun is brighter, its far face darker
	colour *= lit(mix(shaped.y, there_shaped.y, share));

	vec2 ground = vec2(eye.z + aside * away, away - eye.y);   // metres along the route and out from it
	vec2 pixel = fwidth(ground);
	// how many times more ground a pixel covers going away than going along, as a power of 4
	float longer = clamp(log2(max(pixel.y, 1e-6) / max(pixel.x, 1e-6)) * 0.5, 0.0, LONGEST_GRAIN);
	float size = FINEST_GRAIN;
	float grain = 0.0;
	for (int n = 0; n < GRAINS; n++) {
		float shows = 1.0 - smoothstep(0.3, 0.7, max(pixel.x, pixel.y * pow(4.0, -longer)) / size);   // a lump smaller than a pixel is not drawn
		grain += shows * grain_of(ground, size, longer, float(n));
		size *= 4.0;
	}
	float clear = exp(-max(away - eye.y, 0.0) * haze_per_m);   // the haze takes the grain as it takes the land
	COLOR = vec4(colour * (1.0 + GRAIN_DEPTH * grain * clear), 1.0);
}
