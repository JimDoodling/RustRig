shader_type canvas_item;
// A stencil painted on a panel: a white shape shown in the colour it was sprayed, wearing away with the
// panel it is on (the same blotches in the same places, so rust that comes through the panel comes through
// the stencil too).

#include "rust.gdshaderinc"

uniform vec3 colour : source_color = vec3(1.0);
uniform float wear = 0.0;
uniform float flecks_per_px = 0.5;   // the panel's rust flecks for each of its own pixels
uniform float dim = 1.0;
uniform mat3 onto_panel = mat3(1.0); // from this picture's own pixels to the panel's

varying vec2 at;  // this point in the panel's own pixels

void vertex() {
	at = (onto_panel * vec3(VERTEX, 1.0)).xy;
}

void fragment() {
	float shape = texture(TEXTURE, UV).a;
	vec2 spot = at * flecks_per_px;
	float through = blotches(spot) + (blotches(spot * 0.13 + 31.0) - 0.5) * 0.3;
	// sprayed paint is thin: it goes a little before the panel's own
	float left = 1.0 - rusted(through + 0.06, wear);
	vec3 shown = mix(colour, colour * vec3(0.8, 0.68, 0.58), rust_stained(through, wear) * 0.5);
	COLOR = vec4(shown * dim, shape * left);
}
