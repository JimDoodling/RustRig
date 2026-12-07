shader_type canvas_item;
// The finish of a part: its picture with paint, wear and light laid over it here, so each can be changed
// without the picture being made again.
//
// finish: red is where paint goes, green where wear starts first, blue the shading that needs no light
// (hollows darker, raised edges brighter; mid grey leaves the picture as it is).
// bumps: which way each point of the surface faces (red right, green down, blue toward the eye).
//
// Two kinds of picture come here. One the art maker drew in layers is plain and evenly lit: all its
// shading is in the finish and the bumps, and `baked_light` takes it off. A finished painting (lit = 1) has its
// light painted in: it is shown as it is, and the finish's blue only gives the paint and the rust put over
// it the painting's own light and shade.

#include "rust.gdshaderinc"

uniform sampler2D finish : filter_linear_mipmap, repeat_disable;
uniform sampler2D bumps : filter_linear_mipmap, repeat_disable;
uniform vec3 paint : source_color = vec3(0.5);
uniform float painted = 0.0;    // 0: as it is, 1: painted wherever the finish says paint goes
uniform float wear = 0.0;       // 0: new. 1: paint mostly gone to rust
uniform float grain = 60.0;     // how many flecks of rust across the picture
uniform float lit = 0.0;        // 1: a finished painting with its light already in it
global uniform float baked_light;  // the shading and the light from above, for the whole game at once (a
                                   // shader global in the project's settings); 0 leaves only the plain
                                   // picture, which is what real lighting would want to start from
uniform vec2 sun = vec2(-0.47, -0.88);  // toward the light, on the screen (y is down)

varying vec2 sun_here;  // the way to the light as this picture sees it, however far it has turned
varying vec4 tint;      // the node's own colour and fade (by fragment() COLOR has the picture mixed into it)

void vertex() {
	tint = COLOR;
	sun_here = sun * mat2(normalize(MODEL_MATRIX[0].xy), normalize(MODEL_MATRIX[1].xy));
}

void fragment() {
	vec4 plain = texture(TEXTURE, UV);
	vec3 layers = texture(finish, UV).rgb;
	float shade = layers.b * 2.0;
	float own_light = mix(1.0, shade, lit);  // on a finished painting what is put over it takes its light
	vec3 colour = mix(plain.rgb, paint * own_light, layers.r * painted);
	if (wear > 0.0) {
		// rust comes through where the finish says wear starts, in blotches, and spreads as wear grows
		float through = blotches(UV * grain) + (layers.g - 0.5) * 0.7;
		float gone = rusted(through, wear) * step(0.02, layers.r + layers.g);
		float stained = rust_stained(through, wear) * layers.r;
		vec3 rust = mix(RUST_DEEP, RUST_BRIGHT, blotches(UV * grain * 3.1 + 5.0)) * own_light;
		colour = mix(colour, colour * vec3(0.78, 0.6, 0.48), stained * 0.6);
		colour = mix(colour, rust, gone * max(layers.r, 0.0));
		colour = mix(colour, mix(colour, rust, 0.55), gone * (1.0 - layers.r) * layers.g);
	}
	vec3 facing = texture(bumps, UV).rgb * 2.0 - 1.0;
	float light = mix(shade * (1.0 + dot(facing.xy, sun_here) * 0.75), 1.0, lit);
	colour *= mix(1.0, light, baked_light);
	COLOR = vec4(colour, plain.a) * tint;
}
