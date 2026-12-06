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

uniform float sun_along = 0.0;   // how much brighter ground gets per unit of fall along the route, while the fall is gentle
uniform float shade = 0.45;      // how bright ground is with no sun on it, where level ground in the sun is 1
uniform float haze_per_m = 0.0001;

varying vec2 at;         // where this pixel is in the strip's own metres (y down)
varying float skyline;   // height of the strip's smooth skyline above it

// How bright ground that rises `slope` along the route is, where level ground is 1: as LandLight.lit has it.
float lit(float slope) {
	return shade + max((1.0 - shade) - slope * sun_along, 0.0) / sqrt(1.0 + slope * slope);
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
	// Metres of ground a pixel covers along the route, and going away from the eye. Worked out from the
	// eye's line itself, not from the pixels next door: far strips are a pixel or two tall, and next door
	// is then another strip.
	float pixel = abs(dFdy(at.y));   // metres of the strip's own plane in one pixel
	float along = pixel * away / strip.x;
	float deep = over < -1e-6 ? gap * pixel * abs(over + (at.y + top) * gap / strip.x) / (over * over) : 0.0;
	float covers = max(along * GRAIN_WIDE, deep * GRAIN_TALL);
	float size = FINEST_GRAIN;
	float grain = 0.0;
	for (int n = 0; n < GRAINS; n++) {
		float shows = 1.0 - smoothstep(1.0, 2.0, covers / size);
		grain += shows * (lumps(ground / size + float(n) * 17.3, GRAIN_REPEAT / size) - 0.5);
		size *= 4.0;
	}
	float clear = exp(-max(away - eye.y, 0.0) * haze_per_m);   // the haze takes the grain as it takes the land
	COLOR = vec4(colour * (1.0 + GRAIN_DEPTH * grain * clear), 1.0);
}
