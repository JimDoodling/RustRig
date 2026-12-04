shader_type canvas_item;
render_mode blend_add, unshaded;
// Additive glow under the brush fire flames (same mesh as the flame ribbon: UV.y 0 at the ground, 1 at the flame top;
// COLOR.a the intensity). A warm wash, strongest at the base, gone by the top, so no quad edge shows.
uniform vec4 glow_color : source_color = vec4(1.0, 0.42, 0.08, 1.0);
uniform float strength = 0.32;

void fragment() {
	float I = COLOR.a;
	float y = UV.y;
	float f = (1.0 - y) * (1.0 - y) * (0.8 + 0.2 * sin(TIME * 9.0 + UV.x * 2.0));
	COLOR = vec4(glow_color.rgb * strength * I * f, 1.0);
}
