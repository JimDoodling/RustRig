// Standing water seen side-on, cut away as the ground is. A pool has two sheets of this, one behind the rig
// and one before it (WaterView): the far one is the body of the water, the near one the water between the
// eye and what wades in it, with the cut surface, its ripples and what the wader pushes up, the silt it
// stirs, the specks that hang in the water and the shafts of light through it.
// The sheet's own corner is the pool's near end, `rise` above its still surface.
shader_type canvas_item;

uniform float per_m = 100.0;   // the sheet's own units to a metre
varying vec2 at;               // metres along the pool, metres below the still surface

uniform vec3 shallow : source_color = vec3(0.3, 0.68, 0.72);   // its colour just under the surface,
uniform vec3 deep : source_color = vec3(0.08, 0.33, 0.42);      // and a few metres down
uniform float cloudy = 0.35;   // 0 clear as glass to 1 thick with silt: how soon what is in it is lost to sight
uniform float far = 0.0;       // 1 for the sheet behind the rig: the body of the water, which nothing shows through
uniform float rise = 0.6;      // metres of sheet above the still surface, for what stands above it
uniform float long = 1.0e6;    // metres from the pool's near end to its far one. The sheet reaches EDGE_PAST past
                               // each, where its face bends down into the bank, so no end shows as a wall of water
// Its still surface eases from one pool's level to another's where they meet: metres under the highest, by
// still_cell from still_from metres along it (WaterView, GroundSource.water_surface).
uniform sampler2D still : filter_linear;
uniform float still_from = 0.0;
uniform float still_cell = 0.5;
uniform int still_count = 1;
const float EDGE_PAST = 0.8;
const float EDGE_STILL = 0.7;  // metres in from an end over which the ripples and waves die down to the still surface
const float EDGE_FALLS = 0.7;  // metres the face falls for each metre past an end
// What wades in it, each as: metres along the pool, how fast it goes (m/s, signed), how deep it reaches
// below the still surface (m), how much of a wader it is (0 none to 1 a wheel well in).
uniform vec4 waders[6];
// The light through it: how far a shaft goes along for each metre it goes down (the sun's side of the sky,
// bent as water bends it), and how strong the shafts are (0 none: the sun is down and so is the moon).
uniform vec2 shafts = vec2(0.3, 1.0);

// The swell: what the waders have let go of, rolling on along the water (WaterView keeps it). A row of
// heights above the still surface, one to each SWELL_CELL metres of ground, the ground's places wrapped
// round it; swell_from: where in that round the pool's near end lies, in metres.
uniform sampler2D swell : filter_nearest;
uniform float swell_from = 0.0;
const int SWELL_CELLS = 512;     // as WaterView's
const float SWELL_CELL = 0.25;

const float PUSH_UP = 0.06;      // metres a wader piles up before it for each (m/s) squared: a little over v squared / 2g
const float PUSH_MOST = 0.36;    // and the most it piles up
const float WAKE_LONG = 0.64;    // metres of wave behind it for each (m/s) squared: 2 pi v squared / g
const float LAMP_SOAKS = 2.6;    // metres down by which a lamp's light is gone in clear water,
const float LAMP_SOAKS_THICK = 0.7;   // and in water thick with silt

varying float lamp_depth;        // metres below the surface, for light()

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise1(float x) {
	float cell = floor(x);
	float part = fract(x);
	return mix(hash(cell), hash(cell + 1.0), part * part * (3.0 - 2.0 * part));
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(hash2(cell), hash2(cell + vec2(1.0, 0.0)), part.x), mix(hash2(cell + vec2(0.0, 1.0)), hash2(cell + vec2(1.0, 1.0)), part.x), part.y);
}

// The wind's ripples: metres above the still surface at x. They are drawn no smaller than the screen can
// show, so from far off the surface still moves.
float ripples(float x, float pixel) {
	float tall = max(0.024, 1.2 * pixel) * (0.55 + 0.9 * noise1(x * 0.13 + TIME * 0.16));   // the wind comes over it in gusts
	float wide = max(1.0, 26.0 * pixel);
	x /= wide;
	return tall * (0.7 * sin(x * 2.3 + TIME * 1.1) + 0.5 * sin(x * 6.1 - TIME * 2.3 + 1.3) + 0.3 * sin(x * 10.7 + TIME * 3.1 + 4.0));
}

// The swell at x: metres above the still surface.
float swelled(float x) {
	float place = (x + swell_from) / SWELL_CELL - 0.5;
	float whole = floor(place);
	int slot = int(whole) % SWELL_CELLS;
	slot += slot < 0 ? SWELL_CELLS : 0;
	float part = place - whole;
	return mix(texelFetch(swell, ivec2(slot, 0), 0).r, texelFetch(swell, ivec2((slot + 1) % SWELL_CELLS, 0), 0).r, part * part * (3.0 - 2.0 * part));
}

// What the waders push up and leave behind them: a wave piled before each, a hollow after it and a train of
// waves trailing, the faster the taller and the longer. x: how much the water is broken there (foam), y: metres up.
vec2 pushed(float x) {
	float up = 0.0;
	float broken = 0.0;
	for (int n = 0; n < 6; n++) {
		vec4 wader = waders[n];
		float pace = abs(wader.y);
		if (wader.w <= 0.0 || pace < 0.05) {
			continue;
		}
		float ahead = (x - wader.x) * sign(wader.y);
		float tall = min(PUSH_UP * pace * pace, PUSH_MOST) * wader.w;
		float bow = exp(-max(ahead - 0.45, 0.0) / (0.3 + 0.14 * pace)) * smoothstep(-0.15, 0.45, ahead);
		float behind = max(-ahead, 0.0);
		float wave = clamp(WAKE_LONG * pace * pace, 0.45, 3.2);
		float trail = -0.5 * exp(-behind / (1.6 + 1.3 * pace)) * cos(6.2832 * behind / wave) * smoothstep(-0.1, 0.5, behind);
		float chop = 0.2 * (noise1(x * 5.0 - sign(wader.y) * TIME * 6.0 + 7.0 * float(n)) - 0.5) * exp(-abs(ahead) / (0.8 + 0.5 * pace));
		up += tall * (bow + trail + chop);
		broken += smoothstep(0.02, 0.16, tall) * (bow + 0.6 * exp(-behind / (0.7 + 0.5 * pace)) * smoothstep(0.0, 0.3, behind));
	}
	return vec2(min(broken, 1.0), up);
}

// The silt the waders stir from the bed and leave hanging behind them: 0 none to 1 thick.
float stirred(vec2 here) {
	float silt = 0.0;
	for (int n = 0; n < 6; n++) {
		vec4 wader = waders[n];
		float pace = abs(wader.y);
		if (wader.w <= 0.0 || pace < 0.05) {
			continue;
		}
		float behind = (wader.x - here.x) * sign(wader.y) + 0.3;
		if (behind < -0.6) {
			continue;
		}
		float trails = 1.2 + 1.6 * pace;
		float spread = 0.22 + 0.16 * max(behind, 0.0);
		float off = (here.y - (wader.z - 0.12 - 0.1 * max(behind, 0.0))) / spread;
		silt += wader.w * min(pace * 0.6, 1.0) * smoothstep(-0.6, 0.2, behind) * exp(-max(behind, 0.0) / trails) * exp(-off * off);
	}
	return min(silt, 1.0) * (0.45 + 0.55 * noise2(vec2(here.x * 3.1 - TIME * 0.4, here.y * 4.3 + TIME * 0.3)));
}

void vertex() {
	at = VERTEX / per_m - vec2(0.0, rise);
}

void fragment() {
	float pixel = max(fwidth(at.y), 1e-5);
	vec2 push = pushed(at.x);
	float inside = min(at.x, long - at.x);           // metres in from the nearer end: under 0 past it
	float settled = texture(still, vec2(clamp((at.x - still_from) / still_cell, 0.0, float(still_count - 1)) + 0.5, 0.5) / vec2(float(still_count), 1.0)).r;
	float surface = settled + (ripples(at.x, pixel) + push.y + swelled(at.x)) * smoothstep(0.0, EDGE_STILL, inside)
			- EDGE_FALLS * max(-inside, 0.0);           // metres above the still surface
	float depth = at.y + surface;                    // metres below the water's face here
	if (depth < 0.0) {
		discard;
	}
	lamp_depth = depth * mix(1.0 / LAMP_SOAKS, 1.0 / LAMP_SOAKS_THICK, cloudy);
	// its own colour, darker the deeper, in slow clouds where it carries silt
	vec3 colour = mix(shallow, deep, smoothstep(0.0, mix(4.0, 1.2, cloudy), depth));
	float cloud = noise2(vec2(at.x * 0.55 - TIME * 0.05, depth * 1.5 + TIME * 0.02)) * 0.65 + noise2(vec2(at.x * 1.7 + TIME * 0.07, depth * 3.9)) * 0.35;
	colour *= 1.0 + (cloud - 0.5) * mix(0.08, 0.34, cloudy);
	// shafts of light slanting down from the surface, of all widths, swaying as the surface does; silt shows
	// them up and soon puts them out
	float along = at.x - depth * shafts.x;
	float shaft = smoothstep(0.5, 0.82, 0.6 * noise1(along * 0.8 + 0.3 * sin(TIME * 0.35)) + 0.4 * noise1(along * 2.6 - TIME * 0.22));
	float lit = shafts.y * shaft * smoothstep(0.0, 0.12, depth) * exp(-depth * mix(0.4, 1.5, cloudy));
	colour += mix(0.1, 0.17, cloudy) * lit * mix(vec3(1.0, 0.98, 0.9), shallow, 0.35);
	// the light caught under the surface, shifting as the ripples pass
	colour += (0.07 + 0.05 * sin(at.x * 7.0 / max(1.0, 26.0 * pixel) + TIME * 1.7 + 2.0 * sin(at.x * 2.1 - TIME * 0.8))) * exp(-depth * 7.0);
	if (far > 0.5) {
		COLOR = vec4(colour, 1.0);
	} else {
		// how much of the water's own colour lies over what is in it: little near the top, where a wheel shows
		// through, and more with every metre down
		float alpha = mix(mix(0.16, 0.6, cloudy), mix(0.8, 0.97, cloudy), smoothstep(0.0, mix(3.5, 0.85, cloudy), depth));
		alpha = clamp(alpha + (cloud - 0.5) * 0.3 * cloudy, 0.0, 1.0);
		// silt stirred from the bed
		float silt = stirred(vec2(at.x, depth));
		colour = mix(colour, mix(deep, vec3(0.5, 0.4, 0.28), 0.45) * 1.05, 0.7 * silt);
		alpha = mix(alpha, 1.0, 0.75 * silt);
		// specks hanging in the water, drifting, the brighter where a shaft finds them
		vec2 grid = vec2(at.x + TIME * 0.03, depth - TIME * 0.008) / max(0.22, 9.0 * pixel);
		vec2 cell = floor(grid);
		vec2 speck = vec2(hash2(cell), hash2(cell + 17.0));
		speck += 0.12 * vec2(sin(TIME * 0.7 + 40.0 * speck.y), cos(TIME * 0.5 + 40.0 * speck.x));
		float mote = step(0.55, hash2(cell + 5.0)) * (1.0 - smoothstep(0.03, 0.09, length(fract(grid) - 0.15 - 0.7 * speck)));
		colour += mote * (0.07 + 0.3 * lit) * exp(-depth * 0.5);
		// where the water is broken: foam on what is pushed up, and in what trails
		float foam = push.x * (1.0 - smoothstep(0.0, 0.04 + 0.3 * abs(push.y), depth)) * smoothstep(0.3, 0.62, noise2(vec2(at.x * 17.0 - TIME * 2.0, depth * 21.0 + TIME * 3.0)));
		colour = mix(colour, vec3(0.94, 0.97, 1.0), 0.85 * foam);
		alpha = max(alpha, 0.9 * foam);
		// the cut surface: a line of light, brighter on the faces the ripples turn up
		float slope = (ripples(at.x + pixel, pixel) - ripples(at.x - pixel, pixel)) / (2.0 * pixel);
		float line = 1.0 - smoothstep(1.0, 2.5, depth / pixel);
		colour = mix(colour, mix(vec3(0.72, 0.86, 0.94), vec3(1.0), clamp(0.55 + 6.0 * slope, 0.0, 1.0)), line * 0.95);
		COLOR = vec4(colour, max(alpha, line));
	}
}

// A lamp's light (a Light2D) lies on the water's face and soaks down through it, further the clearer.
void light() {
	float reached = exp(-3.0 * lamp_depth);
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a * reached);
}
