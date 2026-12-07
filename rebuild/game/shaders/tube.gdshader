shader_type canvas_item;
// Painted steel tube that can rust. The frame is drawn in plain strokes of its paint (body, shade, shine);
// here rust comes through them in blotches that stay put on the frame.

#include "rust.gdshaderinc"

uniform vec3 paint : source_color = vec3(0.76, 0.23, 0.13);
uniform float wear = 0.0;            // 0: new paint. 1: mostly rust
uniform float flecks_per_px = 0.25;  // how fine the rust is, in blotches for each pixel the frame is drawn at

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 colour = COLOR.rgb;
	if (wear > 0.0) {
		float through = blotches(at * flecks_per_px);
		// a stroke lighter or darker than the paint is the tube's shine or shade: the rust keeps it
		float shade = clamp(dot(colour, vec3(0.3, 0.5, 0.2)) / max(dot(paint, vec3(0.3, 0.5, 0.2)), 0.04), 0.35, 1.5);
		vec3 rust = mix(RUST_DEEP, RUST_BRIGHT, blotches(at * flecks_per_px * 3.1 + 5.0)) * mix(1.0, shade, 0.8);
		colour = mix(colour, colour * vec3(0.78, 0.6, 0.48), rust_stained(through, wear) * 0.6);
		colour = mix(colour, rust, rusted(through, wear));
	}
	COLOR = vec4(colour, COLOR.a);
}
