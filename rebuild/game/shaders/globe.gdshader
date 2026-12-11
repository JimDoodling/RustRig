shader_type canvas_item;
// The world as a ball, seen from far off (straight-on, no perspective): every pixel of the rect inside the
// ball's outline looks up the world picture (plain longitude and latitude) at the point of the ball behind
// it. Lit from the side by a soft sun, darker towards the rim, with a thin blue haze of air round the edge.

uniform sampler2D world : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 middle = vec2(960.0, 540.0);  // the ball's middle on the rect, in pixels
uniform float radius = 400.0;              // and its radius
uniform float centre_lon = 135.0;          // degrees: the place in the middle of the ball
uniform float centre_lat = -25.0;
uniform vec3 sun = vec3(-0.45, 0.4, 0.8);  // the way to the sun, seen from the viewer (x right, y up, z out of the screen)
uniform float world_width = 8192.0;        // pixels across the world picture

varying vec2 pixel;

void vertex() {
	pixel = VERTEX;
}

void fragment() {
	vec2 p = (pixel - middle) / radius;
	float r2 = dot(p, p);
	if (r2 > 1.0) {
		// space: deep blue-black, a few faint stars, and the air as a haze that fades out a little beyond the rim
		vec3 space = mix(vec3(0.015, 0.025, 0.06), vec3(0.04, 0.06, 0.12), clamp(1.0 - length(p) * 0.35, 0.0, 1.0));
		vec2 cell = floor(pixel / 3.0);
		float star = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		space += vec3(0.75, 0.8, 0.9) * step(0.9975, star) * fract(star * 977.0);
		float out_by = sqrt(r2) - 1.0;
		float haze = exp(-out_by * 26.0) * 0.55;
		COLOR = vec4(mix(space, vec3(0.45, 0.7, 1.0), haze), 1.0);
	} else {
		float z = sqrt(1.0 - r2);
		vec3 v = vec3(p.x, -p.y, z);   // on the ball, as seen
		// turn it back to the world: undo the tilt by the middle's latitude, then the spin by its longitude
		float la = radians(centre_lat);
		float lo = radians(centre_lon);
		vec3 w;
		w.x = v.x;
		w.y = v.y * cos(la) + v.z * sin(la);
		w.z = -v.y * sin(la) + v.z * cos(la);
		float lat = asin(clamp(w.y, -1.0, 1.0));
		float lon = atan(w.x, w.z) + lo;
		vec2 uv = vec2(lon / (2.0 * PI) + 0.5, 0.5 - lat / PI);
		// how many picture pixels fall in a screen pixel here: the mip level to read at (worked out by hand,
		// so the seam where longitude wraps round does not pick the smallest mip)
		float across = world_width / (2.0 * PI) / radius;
		float squeeze = 1.0 / max(z, 0.08);
		float lod = log2(max(across * sqrt(squeeze), 1.0));
		vec3 ground = textureLod(world, uv, lod).rgb;
		float light = clamp(dot(normalize(v), normalize(sun)), 0.0, 1.0);
		float shade = 0.42 + 0.68 * light;
		vec3 colour = ground * shade;
		// the air seen edge-on near the rim
		float rim = pow(1.0 - z, 3.0);
		colour = mix(colour, vec3(0.55, 0.75, 1.0), rim * 0.55);
		// a soft edge one pixel wide
		float edge = clamp((1.0 - sqrt(r2)) * radius, 0.0, 1.0);
		COLOR = vec4(mix(vec3(0.45, 0.7, 1.0) * 0.55, colour, edge), 1.0);
	}
}
