shader_type canvas_item;
// The thick dark outline round the whole painted body (a CanvasGroup of its pieces), so joints between the
// pieces show no seam: only the body's outer edge is inked.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float width = 3.0;      // screen pixels
uniform vec4 ink : source_color = vec4(0.18, 0.125, 0.08, 1.0);

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	float around = 0.0;
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 6.2831853 / 16.0;
		vec2 off = vec2(cos(a), sin(a)) * width * SCREEN_PIXEL_SIZE;
		around = max(around, textureLod(screen_texture, SCREEN_UV + off, 0.0).a);
		around = max(around, textureLod(screen_texture, SCREEN_UV + off * 0.5, 0.0).a);
	}
	vec4 edge = vec4(ink.rgb, around);
	COLOR = vec4(mix(edge.rgb, c.rgb, c.a), max(c.a, around));
}
