shader_type canvas_item;
render_mode blend_mix, unshaded;
// Smoke banks (BrushFireSystem). Each smoky cell is a tall quad from just under the ground (UV.y 0) to the top of the
// bank (UV.y 1); UV.x is world metres; COLOR.a is the cell's smoke density (interpolated between cells, so the bank is
// smooth). Billows: noise drifting downwind and rising; thick low down, ragged and thin toward the top. What the AI
// treats as cover (BrushFireSystem.get_smoke_density_at_point) follows the same height profile.

uniform float wind = 0.0;              // -1..1, set each frame by the fire system
uniform vec4 smoke_dark : source_color = vec4(0.10, 0.09, 0.09, 1.0);
uniform vec4 smoke_light : source_color = vec4(0.38, 0.35, 0.33, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * vnoise(p);
		p = p * 2.1 + vec2(5.2, 1.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float d = COLOR.a;
	float y = UV.y;
	// metres across, bank height (14 m) up: billows a few metres wide, drifting with the wind and slowly rising
	vec2 p = vec2(UV.x * 0.22 - TIME * wind * 0.25, y * 3.0 - TIME * 0.08);
	float n = fbm(p);
	float n2 = fbm(p * 2.3 + vec2(TIME * 0.05, 0.0));
	// the same height profile the AI reads: rises out of the ground, thickest a few metres up, thins to the top
	// fades in from nothing at the foot (no seam along the ground), thickest low down, thinning to the top
	float prof = smoothstep(0.0, 0.14, y) * clamp((1.0 - y) * 2.0, 0.0, 1.0);
	// billows: puffy, high-contrast blobs (dense cores, clear gaps) rather than an even veil
	float puff = smoothstep(0.32, 0.62, n + (n2 - 0.5) * 0.35);
	float a = clamp(d * prof * (0.25 + 1.1 * puff), 0.0, 0.95);
	// a billowing top, not a flat lid: the noise eats down into the upper part of the bank
	a *= smoothstep(1.0, 0.6, y + (n2 - 0.5) * 0.5);
	// lit from above: lighter tops of the billows
	vec3 col = mix(smoke_dark.rgb, smoke_light.rgb, clamp(n * 0.8 + y * 0.4, 0.0, 1.0));
	COLOR = vec4(col, a);
}
