// Rust, shared by everything that can wear: its colours and the blotches it comes through in.

const vec3 RUST_DEEP = vec3(0.17, 0.075, 0.04);
const vec3 RUST_BRIGHT = vec3(0.52, 0.24, 0.09);

float fleck(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

// Smooth blotches 0..1, a few sizes laid over each other.
float blotches(vec2 at) {
	float sum = 0.0;
	float share = 0.5;
	for (int n = 0; n < 4; n++) {
		vec2 cell = floor(at);
		vec2 part = fract(at);
		part = part * part * (3.0 - 2.0 * part);
		sum += share * mix(mix(fleck(cell), fleck(cell + vec2(1.0, 0.0)), part.x),
				mix(fleck(cell + vec2(0.0, 1.0)), fleck(cell + vec2(1.0, 1.0)), part.x), part.y);
		at = at * 2.03 + 17.0;
		share *= 0.5;
	}
	return sum / 0.9375;
}

// How far gone a point is, 0..1: `through` is blotches() there plus whatever makes that spot go early.
float rusted(float through, float wear) {
	return smoothstep(1.02 - wear * 0.95, 1.14 - wear * 0.95, through);
}

// The paint round a patch of rust is stained before it is gone.
float rust_stained(float through, float wear) {
	return smoothstep(0.82 - wear * 0.95, 1.08 - wear * 0.95, through);
}
