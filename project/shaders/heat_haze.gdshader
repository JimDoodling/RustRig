shader_type canvas_item;
// Heat shimmer over hot country: bends what is already drawn behind it (the sky and the painted distance) with a
// slow, rising ripple that is strongest in a band just above the horizon and fades out above and below it.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float time = 0.0;
uniform float amount = 0.0;          // 0..1
uniform float band_y = 0.62;         // the band's centre, share of the screen's height
uniform float band_h = 0.22;         // its half height
uniform vec2 screen = vec2(1600.0, 900.0);

void fragment() {
	float d = abs(SCREEN_UV.y - band_y) / band_h;
	float w = clamp(1.0 - d, 0.0, 1.0);
	w = w * w * amount;
	float px = SCREEN_UV.x * screen.x;
	float py = SCREEN_UV.y * screen.y;
	float ox = sin(py * 0.21 + time * 3.1) * 0.6 + sin(py * 0.077 - time * 1.7 + px * 0.01) * 0.9;
	float oy = sin(px * 0.05 + py * 0.13 - time * 4.0) * 0.5;
	vec2 uv = SCREEN_UV + vec2(ox, oy) * w * 1.6 / screen;
	COLOR = texture(screen_tex, uv);
	COLOR.a = step(0.001, w);
}
