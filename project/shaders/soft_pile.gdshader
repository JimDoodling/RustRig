shader_type canvas_item;
// Mud, snow or sand piled round a tyre's foot (scripts/soft_pile.gd draws one quad per wheel standing in soft ground).
//   UV.x: across the quad in tyre radii, 0 under the hub (about -1.6..1.6)
//   UV.y: up the quad in tyre radii from the drawn tyre's bottom; the tyre circle is centred at (0, 1)
//   COLOR.rgb: the ground's colour; COLOR.a: the pile's height at the tyre in tyre radii
// The pile is a mound squeezed up either side of the tread with a dip under it, its top edge lumpy with clumps from
// noise in world metres (so the pile stays put with the ground while the tyre turns). Below the edge: grain, a darker
// packed body and a lit rim; a wet sheen on mud, sparkle on snow, speckle on sand. Above it, on the tyre only: a
// dirty band and the odd clump stuck to the rubber.

uniform float ppm = 34.0;
varying vec2 world_m;

void vertex() {
	vec2 c = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	world_m = vec2(c.x, -c.y) / ppm;
}

float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(1 << 20));
	q = q * 1664525u + 1013904223u;
	q.x += q.y * 1664525u;
	q.y += q.x * 1664525u;
	q ^= (q >> 16u);
	q.x += q.y * 1664525u;
	q.y += q.x * 1664525u;
	q ^= (q >> 16u);
	return float(q.x ^ q.y) * (1.0 / 4294967295.0);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 3; k++) {
		a += amp * vnoise(p);
		p = p * 2.07 + 7.3;
		amp *= 0.5;
	}
	return a / 0.875;
}

void fragment() {
	vec2 p = UV;
	float line = COLOR.a;
	vec3 base = COLOR.rgb;
	float lum = dot(base, vec3(0.333));
	float ax = abs(p.x);
	// the mound: shoulders just outside the tread, a dip under it, tapering to nothing at the quad's ends
	float taper = 1.0 - smoothstep(0.75, 1.55, ax);
	float h = line * (0.72 + 0.55 * smoothstep(0.15, 0.85, ax)) * taper;
	// lumpy top edge: clumps along it (world x, so they stay with the ground), finer crumbs on top
	float lumps = fbm(vec2(world_m.x * 7.0, 3.1)) - 0.5;
	float crumbs = vnoise(vec2(world_m.x * 26.0, 9.7)) - 0.5;
	h += (lumps * 0.32 + crumbs * 0.1) * line * taper;
	float in_tyre = 1.0 - step(1.0, length(p - vec2(0.0, 1.0)));
	if (p.y > h) {
		// above the pile: on the tyre only, a dirty band just over the line and the odd clump stuck to the rubber
		float band = in_tyre * (1.0 - smoothstep(h, h + 0.2, p.y));
		float clump = in_tyre * step(0.8, vnoise(world_m * 13.0)) * (1.0 - smoothstep(h, h + 0.45, p.y));
		float a = max(band * 0.4, clump * 0.95);
		if (a < 0.01) {
			discard;
		}
		COLOR = vec4(mix(base * 0.45, base, clump), a);
	} else {
		float below = h - p.y;                                   // tyre radii under the pile's surface
		vec3 col = base * (1.0 + (vnoise(world_m * 38.0) - 0.5) * 0.28 + (fbm(world_m * 5.0) - 0.5) * 0.18);
		float rim = 1.0 - smoothstep(0.0, 0.09, below);
		col = mix(col * 0.8, col * 1.12, rim);                   // packed and shaded below, lit along the top
		if (lum < 0.4) {
			// wet mud: glints where the surface is smooth
			col += vec3(0.22, 0.2, 0.17) * step(0.88, vnoise(world_m * vec2(20.0, 34.0) + 5.0)) * rim;
		} else if (lum > 0.75) {
			// snow: sparkle
			col += vec3(0.3) * step(0.95, hash(floor(world_m * 55.0)));
		} else {
			// sand: darker and lighter grains
			col *= 1.0 + (step(0.9, hash(floor(world_m * 60.0))) - step(0.92, hash(floor(world_m * 60.0) + 3.0))) * 0.2;
		}
		col *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.04, below));  // a dark outline along the top edge
		COLOR = vec4(col, 1.0);
	}
}
