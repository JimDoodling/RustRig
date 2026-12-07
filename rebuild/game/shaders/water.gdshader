// Standing water seen side-on, cut away as the ground is: a bright level line where its surface is cut,
// and under it water one can see the wheels and the bed through, clearer or cloudier by the country.
// The sheet's own corner is the pool's near end at the surface.
shader_type canvas_item;

uniform float per_m = 100.0;   // the sheet's own units to a metre
varying vec2 at;               // metres along the pool, metres below the surface

uniform vec3 shallow : source_color = vec3(0.3, 0.68, 0.72);   // its colour just under the surface,
uniform vec3 deep : source_color = vec3(0.08, 0.33, 0.42);      // and a few metres down
uniform float cloudy = 0.35;   // 0 clear as glass to 1 thick with silt: how soon what is in it is lost to sight

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	at = VERTEX / per_m;
}

void fragment() {
	float depth = at.y;
	float pixel = max(fwidth(at.y), 1e-5);
	vec3 colour = mix(shallow, deep, smoothstep(0.0, mix(4.0, 1.2, cloudy), depth));
	// shafts of light slanting down from the surface, fewer and fainter the deeper and the cloudier
	float along = at.x + depth * 0.35;
	float cell = floor(along / 0.9);
	float shaft = smoothstep(0.25, 0.0, abs(fract(along / 0.9) - 0.5 + 0.3 * sin(TIME * 0.6 + cell * 2.4))) * step(0.45, hash(cell));
	colour += 0.12 * shaft * (1.0 - cloudy) * exp(-depth * 0.9);
	float seen = mix(0.34, 0.9, cloudy);   // how much of the water's own colour lies over what is in it, near the top
	float alpha = mix(seen, mix(0.82, 0.97, cloudy), smoothstep(0.0, mix(3.5, 0.9, cloudy), depth));
	// the cut surface: a line of light two pixels thick, and a little glow under it
	float line = 1.0 - smoothstep(1.0, 2.5, depth / pixel);
	colour = mix(colour, vec3(0.93, 0.98, 1.0), line * 0.95);
	colour += 0.1 * exp(-depth * 9.0);
	COLOR = vec4(colour, max(alpha, line));
}
