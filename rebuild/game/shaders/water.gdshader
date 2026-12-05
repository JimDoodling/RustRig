// Standing water seen side-on. UV.y is depth below the surface in metres.
shader_type canvas_item;

uniform vec3 shallow : source_color = vec3(0.42, 0.55, 0.50);
uniform vec3 deep : source_color = vec3(0.16, 0.26, 0.26);

void fragment() {
	float depth = UV.y;
	float glint = 1.0 - smoothstep(0.0, 0.03, depth);
	vec3 colour = mix(shallow, deep, smoothstep(0.0, 1.2, depth));
	colour = mix(colour, vec3(0.85, 0.92, 0.95), glint * (0.6 + 0.4 * sin(UV.x * 9.0 + TIME * 1.7)));
	COLOR = vec4(colour, mix(0.55, 0.8, smoothstep(0.0, 0.8, depth)));
}
