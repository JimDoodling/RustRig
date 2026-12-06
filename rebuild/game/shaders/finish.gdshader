shader_type canvas_item;
// The finish of a part drawn by the art maker: its plain picture (what it is made of, evenly lit) with
// paint, wear and light laid over it here, so each can be changed without the picture being made again.
//
// finish: red is where paint goes, green where wear starts first, blue the shading that needs no light
// (hollows darker, raised edges brighter; mid grey leaves the picture as it is).
// bumps: which way each point of the surface faces (red right, green down, blue toward the eye).

uniform sampler2D finish : filter_linear_mipmap, repeat_disable;
uniform sampler2D bumps : filter_linear_mipmap, repeat_disable;
uniform vec3 paint : source_color = vec3(0.5);
uniform float painted = 0.0;    // 0: bare metal, 1: painted wherever the finish says paint goes
uniform float wear = 0.0;       // 0: new. 1: paint mostly gone to rust
uniform float grain = 60.0;     // how many flecks of rust across the picture
uniform float baked = 1.0;      // the shading and the light from above; 0 leaves only the plain picture,
                                // which is what real lighting would want to start from
uniform vec2 sun = vec2(-0.47, -0.88);  // toward the light, on the screen (y is down)

const vec3 RUST_DEEP = vec3(0.17, 0.075, 0.04);
const vec3 RUST_BRIGHT = vec3(0.52, 0.24, 0.09);

varying vec2 sun_here;  // the way to the light as this picture sees it, however far it has turned
varying vec4 tint;      // the node's own colour and fade (by fragment() COLOR has the picture mixed into it)

void vertex() {
	tint = COLOR;
	sun_here = sun * mat2(normalize(MODEL_MATRIX[0].xy), normalize(MODEL_MATRIX[1].xy));
}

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

void fragment() {
	vec4 plain = texture(TEXTURE, UV);
	vec3 layers = texture(finish, UV).rgb;
	vec3 colour = mix(plain.rgb, paint, layers.r * painted);
	if (wear > 0.0) {
		// rust comes through where the finish says wear starts, in blotches, and spreads as wear grows;
		// round each patch the paint is stained before it is gone
		float through = blotches(UV * grain) + (layers.g - 0.5) * 0.7;
		float gone = smoothstep(1.02 - wear * 0.95, 1.14 - wear * 0.95, through) * step(0.02, layers.r + layers.g);
		float stained = smoothstep(0.82 - wear * 0.95, 1.08 - wear * 0.95, through) * layers.r;
		vec3 rust = mix(RUST_DEEP, RUST_BRIGHT, blotches(UV * grain * 3.1 + 5.0));
		colour = mix(colour, colour * vec3(0.78, 0.6, 0.48), stained * 0.6);
		colour = mix(colour, rust, gone * max(layers.r, 0.0));
		colour = mix(colour, mix(colour, rust, 0.55), gone * (1.0 - layers.r) * layers.g);
	}
	vec3 facing = texture(bumps, UV).rgb * 2.0 - 1.0;
	float light = layers.b * 2.0 * (1.0 + dot(facing.xy, sun_here) * 0.75);
	colour *= mix(1.0, light, baked);
	COLOR = vec4(colour, plain.a) * tint;
}
