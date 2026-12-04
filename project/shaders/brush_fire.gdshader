shader_type canvas_item;
render_mode blend_mix, unshaded;
// Brush fire flame ribbon (BrushFireSystem). Each burning cell is a quad from the ground (UV.y 0) to the flame top
// (UV.y 1); UV.x is world metres, so the tongues stay put on the ground as the view moves. COLOR.a is the cell's
// intensity. Tongues: scrolling value noise against a threshold that rises with height, so the base is solid and the
// top breaks into separate licks. Mixed (not added) so it reads against a bright sky as well as at night.

uniform float tongue_scale = 1.6;      // tongues per metre
uniform float rise_speed = 1.7;        // how fast the noise climbs
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.72, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.42, 0.05, 1.0);
uniform vec4 edge_color : source_color = vec4(0.78, 0.16, 0.03, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	float a = 0.55;
	for (int k = 0; k < 4; k++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float I = COLOR.a;
	float y = UV.y;
	// the noise field climbs, with a sideways wobble so neighbouring tongues don't move in step
	vec2 p = vec2(UV.x * tongue_scale, y * 2.2 - TIME * rise_speed);
	p.x += sin(TIME * 2.3 + UV.x * 3.1) * 0.12;
	float n = fbm(p) * (0.75 + 0.45 * I);
	// fire where the noise beats a bar that rises with height: solid low down, licks above, rare tips at the top
	float bar = 0.08 + y * 0.85;
	float m = n - bar;
	float a = smoothstep(0.0, 0.025, m);   // crisp licks, to match the illustrated art
	a *= smoothstep(1.0, 0.72, y);           // never clipped flat against the quad's top
	// colour by how far inside the flame: dark red rim, orange body, yellow-white core near the base
	vec3 col = mix(edge_color.rgb, mid_color.rgb, smoothstep(0.0, 0.12, m));
	col = mix(col, core_color.rgb, smoothstep(0.18, 0.4, m) * (1.0 - y * 0.6));
	COLOR = vec4(col, a * (0.7 + 0.3 * I));
}
