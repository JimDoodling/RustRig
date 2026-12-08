// How the land beside the route lies, shared by everything drawn on it: the strips of land themselves
// (backdrop.gdshader) and the plants and rocks that stand on them (scatter.gdshader), so that both agree to
// the pixel on where the ground is.
// `land` holds every strip's readings: a row for each strip, a pixel for each reading.
//   R: height as seen (m), the map's smooth land   G, B, A: its colour, lit and hazed
// `shapes` is the driven ground's own humps, ledges and dips along the route (m above or below the smooth
// ground, one pixel per reading), without its bumps. The land beside the drive lies the same way, less and
// less with distance, and not in straight rows: going out from the drive a hump or a ledge wanders along
// the route and in places dies away, as a real ridge does.
// Its second row is how far the driven ground has been dug or heaped since it was laid (m, a hole is under
// 0): the land at the drive's edge goes down into a hole and up over a heap with it, and climbs back to
// itself up the hole's far side: see moved() and dip().

const float GRAIN_REPEAT = 4096.0;   // metres along the route before the grain comes round again
const int SLOPE_OVER = 4;            // the driven shapes' slope is taken over this many readings each way
const float WANDER_SIZE = 16.0;      // metres across one swing of a ridge's wandering; a quarter-size wobble rides on it
const float FADE_SIZE = 8.0;         // metres across a patch where the shapes die away
const float HOLE_SIDE = 0.75;        // metres out the far side of a dug hole (or of a heap) runs for each metre it is deep
const float MOVED_REACH = 1.5;       // metres out from the drive by which the deepest hole's side is back at the land as it lay (Backdrop.MOVED_MOST deep)
const float DRIFT_BY = 16.0;         // metres out from the drive by which the wandering and the patches are whole,
                                     // so the land right behind the drive still lies as the drive does

uniform sampler2D land : filter_nearest, repeat_disable;
uniform sampler2D shapes : filter_nearest, repeat_disable;
uniform vec4 strip;    // x: metres from the eye   y: metres between readings   z: the eye's x from the first reading   w: its row
uniform vec4 nearer;   // the same for the next strip nearer the eye; w < 0 for the nearest, which stands at the drive itself
uniform vec4 eye;      // x: its height (m)   y: metres it stands back from the drive   z: its x in the grain   w: the strip's lower edge (m, y down)
uniform vec4 lie;      // x: the first shape reading's x from the eye   y: metres between them   z: share of the shapes this strip has   w: and the nearer one
uniform float wander = 0.5;      // metres a shape can wander along the route for each metre out from the drive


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


// How far the driven ground has been dug (under 0) or heaped since it was laid, so far to the side of the eye (m).
float moved(float aside_m) {
	float place = (aside_m - lie.x) / lie.y;
	float whole = floor(place);
	int i = clamp(int(whole), 0, textureSize(shapes, 0).x - 2);
	return mix(texelFetch(shapes, ivec2(i, 1), 0).r, texelFetch(shapes, ivec2(i + 1, 1), 0).r, clamp(place - whole, 0.0, 1.0));
}

// How far the land `off` metres out from the drive lies under (or over) where it lay, where the driven
// ground has moved `by`: the far side of the hole or heap, a straight slope back to the land as it lay.
float dip(float by, float off) {
	return sign(by) * max(abs(by) - max(off, 0.0) / HOLE_SIDE, 0.0);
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
