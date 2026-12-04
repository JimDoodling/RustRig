shader_type canvas_item;
render_mode unshaded;
// One backdrop theme's layers (far, mid, near) composited as a group (a CanvasGroup, like a Photoshop layer group),
// then masked as one: a theme change sweeps the incoming group in from the right, the way the rig drives, behind a
// soft band (wipe_feather each side, a share of the screen width) whose edge is eroded by multi-octave noise. The
// outgoing group gets exactly 1 - the incoming mask, so the two always add up to one whole picture: no see-through
// band and no step where one layer's rect ends and another's doesn't.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float wipe = 1.0;                // 0..1 how far the incoming theme has swept in
uniform bool incoming = true;            // this group is the incoming theme (false: the outgoing one)
uniform float wipe_feather = 0.2;
uniform float noise_amp = 0.15;
uniform float noise_scale = 3.0;
uniform float wipe_x = 0.0;              // slides the noise with the land a little, so the edge isn't a fixed pattern
uniform vec2 screen = vec2(1600.0, 900.0);

// a sin-free hash (Dave Hoskins' hash12): sin() of big arguments loses precision on the GPU and shows as blocks
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 4; k++) {
		a += amp * vnoise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return a / 0.9375;
}

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	float m = 1.0;
	if (wipe < 1.0) {
		vec2 sp = vec2(SCREEN_UV.x * screen.x + wipe_x, SCREEN_UV.y * screen.y) / screen.y;
		float wn = fbm(sp * noise_scale * vec2(1.0, 1.6)) - 0.5;
		float x = 1.0 - SCREEN_UV.x + wn * noise_amp * 2.0;   // 0 at the right edge
		float e = mix(-wipe_feather - noise_amp, 1.0 + wipe_feather + noise_amp, wipe);
		float mask_in = 1.0 - smoothstep(e - wipe_feather, e + wipe_feather, x);
		m = incoming ? mask_in : 1.0 - mask_in;
	}
	COLOR *= vec4(c.rgb, c.a * m);
}
