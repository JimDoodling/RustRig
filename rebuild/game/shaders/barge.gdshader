// The side of a steel work barge: plate that has rusted from its seams and its deck edge down, darker and
// slimed about the waterline. The picture's own corner is the deck's edge at the barge's near-bank end.
shader_type canvas_item;

uniform float per_m = 100.0;
uniform float waterline = 0.45;   // metres below the deck's edge
uniform vec3 steel : source_color = vec3(0.42, 0.44, 0.45);
uniform vec3 rust : source_color = vec3(0.47, 0.25, 0.13);
uniform vec3 deep_rust : source_color = vec3(0.28, 0.14, 0.08);
varying vec2 at;   // metres along from the corner, metres below the deck's edge

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return 0.5 * noise(p) + 0.25 * noise(p * 2.1 + 7.0) + 0.125 * noise(p * 4.3 + 3.0) + 0.0625 * noise(p * 8.9);
}

void vertex() {
	at = VERTEX / per_m;
}

void fragment() {
	vec3 colour = steel * (0.86 + 0.28 * fbm(at * vec2(1.5, 3.0)));
	// rust: in blotches, and in streaks that run down from the deck's edge and from each frame's weld
	float blotch = smoothstep(0.42, 0.7, fbm(at * vec2(2.2, 3.4) + 11.0));
	float streak = smoothstep(0.5, 0.8, noise(vec2(at.x * 9.0, 0.0)) * (0.55 + 0.45 * noise(vec2(at.x * 31.0, at.y * 2.0)))) * exp(-at.y * 2.2);
	float frame = smoothstep(0.035, 0.0, abs(fract(at.x / 2.0 + 0.5) - 0.5) * 2.0);   // a welded frame every two metres
	float rusted = clamp(blotch * 0.8 + streak + frame * 0.5, 0.0, 1.0);
	colour = mix(colour, mix(rust, deep_rust, fbm(at * 7.0)), rusted * 0.9);
	colour *= 1.0 - 0.25 * frame;
	// the seam between its two strakes of plate, and rivets along it
	float seam = smoothstep(0.012, 0.0, abs(at.y - 0.24));
	colour *= 1.0 - 0.35 * seam;
	vec2 rivet = vec2(fract(at.x / 0.18) - 0.5, (at.y - 0.3) / 0.18);
	colour *= 1.0 + 0.25 * smoothstep(0.12, 0.05, length(rivet)) - 0.2 * smoothstep(0.1, 0.16, length(rivet + vec2(0.03, 0.03))) * smoothstep(0.22, 0.14, length(rivet));
	// the rubbing strake along the deck's edge: a bar of steel worn bright on top
	float strake = smoothstep(0.09, 0.07, at.y);
	colour = mix(colour, steel * mix(1.25, 0.6, smoothstep(0.0, 0.08, at.y)), strake);
	// wet and weedy about the waterline, and dark below it
	float wet = smoothstep(waterline - 0.16, waterline - 0.02, at.y);
	colour = mix(colour, vec3(0.16, 0.2, 0.13), 0.55 * wet * (0.6 + 0.4 * noise(at * vec2(14.0, 5.0))));
	colour *= 1.0 - 0.3 * smoothstep(waterline, waterline + 0.4, at.y);
	COLOR = vec4(colour, 1.0);
}
