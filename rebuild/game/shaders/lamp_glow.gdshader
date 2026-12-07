// What a lit lamp looks like from the side: its glass glowing, and the dust in the air before it lit by
// the beam. Drawn on a square with the glass at `glass_at` (0 to 1 across the square) shining to the right;
// the square is `span` metres across. The dust takes a small share of the light that passes through it,
// worked out as the lamp's own light is (see lamps.gdshaderinc).
shader_type canvas_item;
render_mode unshaded, blend_add;

const float HALF_LUX = 20.0;       // as RigLamps.HALF_LUX
const float DUST_SHARE = 0.001;    // of the light passing, the share the dust sends to the eye
const float DUST_MOST = 0.2;       // the brightest the lit dust gets

uniform float span = 1.0;
uniform vec2 glass_at = vec2(0.5);
uniform float candela = 0.0;       // 0: only the glass glows
uniform float tight = 1.0;
uniform float glass = 0.0;         // metres tall; 0: only the dust
uniform vec3 warm = vec3(1.0, 0.94, 0.82);
uniform float dark = 1.0;          // 0 by day, when no beam shows in the air; 1 in the dead of night

void fragment() {
	vec2 from = (UV - glass_at) * span;   // metres from the glass: x along the beam, y down
	float away = length(from);
	float shows = 0.0;
	if (candela > 0.0 && from.x > 0.0) {
		float lux = candela * exp(-tight * from.y * from.y / (from.x * from.x)) / max(away * away, 0.01);
		float edge = 1.0 - smoothstep(0.35, 0.5, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));   // gone by the square's edge
		shows = DUST_MOST * (1.0 - exp2(-lux * DUST_SHARE / HALF_LUX)) * edge * dark;
	}
	if (glass > 0.0) {
		// the glass itself, bright, and the glare round it
		vec2 on = from / glass;
		shows += (1.0 - smoothstep(0.3, 0.6, length(on * vec2(2.2, 1.0)))) + 0.5 * exp(-dot(on, on) * 1.6) * mix(0.35, 1.0, dark);
	}
	COLOR = vec4(warm * min(shows, 1.0), 1.0);
}
