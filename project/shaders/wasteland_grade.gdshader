shader_type canvas_item;
// One palette for everything made of metal: rigs, wrecks, raiders and the build-menu thumbnails. Colours are pulled
// toward a shared dust-and-rust scale: oily near-black shadows, rust-brown mid-tones, dusty tan highlights, with
// saturation knocked back so no part looks freshly painted. Strong signal colours (lamp glow, hazard stripes, fire)
// keep most of their punch so they still read.
uniform float strength : hint_range(0.0, 1.0) = 1.0;

const vec3 OIL = vec3(0.075, 0.062, 0.050);
const vec3 RUST = vec3(0.42, 0.27, 0.17);
const vec3 DUST = vec3(0.78, 0.70, 0.56);

void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
	vec3 grade = l < 0.45 ? mix(OIL, RUST, l / 0.45) : mix(RUST, DUST, clamp((l - 0.45) / 0.55, 0.0, 1.0));
	vec3 muted = mix(c.rgb, vec3(l), 0.5);
	vec3 graded = mix(muted, grade * (0.55 + 0.9 * l) + muted * 0.25, 0.45);
	// bright, saturated colours are signals: keep most of them
	float keep = smoothstep(0.55, 0.9, sat) * smoothstep(0.45, 0.8, mx);
	COLOR = vec4(mix(c.rgb, mix(graded, c.rgb, keep * 0.75), strength), c.a);
}
