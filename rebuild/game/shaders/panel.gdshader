shader_type canvas_item;
// A panel cut from sheet: flat colour inside its outline, with paint, wear and the look of its edges worked
// out here from the outline itself, so nothing is painted into a picture.
//
// The edge shading (the folded edge catching the light on the sides that face it and shaded on the sides
// that do not, the sheet a touch darker toward any edge, the dark line of the cut) is one layer:
// `baked_light`, a shader global for the whole game, takes it off and leaves flat paint and wear for real
// lighting to start from.

#include "rust.gdshaderinc"

const int MOST_EDGES = 40;

global uniform float baked_light;
uniform vec4 edges[MOST_EDGES];       // each edge of the outline, end to end, in the panel's own pixels
uniform int edge_count = 0;
uniform vec3 paint : source_color = vec3(0.76, 0.23, 0.13);
uniform float painted = 1.0;          // 0: bare sheet
uniform vec3 bare : source_color = vec3(0.54, 0.56, 0.58);
uniform float rusts = 1.0;            // 0: a metal that does not rust; its paint wears back to bare metal
uniform float wear = 0.0;             // 0: new. 1: paint mostly gone
uniform float px_per_m = 100.0;
uniform float flecks_per_m = 55.0;    // how fine the rust is on the real panel
uniform float fold_m = 0.022;         // how wide the folded edge is
uniform float crown_m = 0.09;         // how far in from an edge the sheet still curves toward it
uniform float rivet_every_m = 0.0;    // a rivet this often along each edge; 0: none
uniform float rivet_m = 0.007;        // how big across half a rivet's head is
uniform float dim = 1.0;              // a panel on the far side of the rig is in the frame's shade
uniform vec2 sun = vec2(-0.47, -0.88);  // toward the light, on the screen (y is down)

varying vec2 at;        // this point in the panel's own pixels
varying vec2 sun_here;  // the way to the light as the panel sees it, however far the rig has pitched

void vertex() {
	at = VERTEX;
	sun_here = sun * mat2(normalize(MODEL_MATRIX[0].xy), normalize(MODEL_MATRIX[1].xy));
}

void fragment() {
	// A screen pixel in the panel's own pixels: far off, the edge work is kept at least this wide so it
	// neither shimmers nor breaks into dashes.
	float pixel = max(length(dFdx(at)), length(dFdy(at)));
	float fold = max(fold_m * px_per_m, 2.0 * pixel);
	float crown = max(crown_m * px_per_m, 4.0 * pixel);
	float rivet = rivet_m * px_per_m;
	float rivet_gap = rivet_every_m * px_per_m;
	float rivet_in = fold + rivet * 1.6;

	// how far in from the outline this point is, and which way out is from here: every edge near enough
	// has its say, so the shading turns a corner without a seam
	float nearest = 1.0e9;
	vec2 folded = vec2(0.0);
	vec2 crowned = vec2(0.0);
	vec2 dome = vec2(0.0);   // from the middle of the nearest rivet head, in rivet heads
	float on_rivet = 0.0;
	for (int i = 0; i < edge_count; i++) {
		vec2 a = edges[i].xy;
		vec2 along = edges[i].zw - a;
		float span = max(length(along), 1.0e-3);
		vec2 way = along / span;
		float run = clamp(dot(at - a, way), 0.0, span);
		vec2 off = at - (a + way * run);
		float away = length(off);
		vec2 out_here = away > 1.0e-4 ? -off / away : vec2(0.0);
		nearest = min(nearest, away);
		folded += out_here * (1.0 - smoothstep(0.0, fold, away));
		crowned += out_here * (1.0 - smoothstep(0.0, crown, away));
		if (rivet_gap > 0.0 && span > rivet_in * 3.0) {
			// rivets evenly along the edge, set in from it and kept clear of its ends
			float room = span - rivet_in * 2.0;
			float count = max(floor(room / rivet_gap), 1.0);
			float step_here = room / count;
			float k = clamp(round((run - rivet_in) / step_here), 0.0, count);
			vec2 inward = vec2(-way.y, way.x);
			inward *= sign(dot(inward, off) + 1.0e-6);
			vec2 from_head = (at - (a + way * (rivet_in + k * step_here) + inward * rivet_in)) / rivet;
			float on_head = 1.0 - smoothstep(0.8, 1.0 + pixel / rivet, length(from_head));
			if (on_head > on_rivet) {
				on_rivet = on_head;
				dome = from_head;
			}
		}
	}
	float inside_m = nearest / px_per_m;
	if (length(folded) > 1.0) {
		folded = normalize(folded);
	}
	if (length(crowned) > 1.0) {
		crowned = normalize(crowned);
	}

	vec3 colour = mix(bare, paint, painted);
	if (wear > 0.0) {
		vec2 spot = at / px_per_m * flecks_per_m;
		// wear starts at the edges and round the rivets, where paint is thin and water sits
		// and a big sheet does not go evenly: whole patches of it are further gone than others
		float through = blotches(spot) + (blotches(spot * 0.13 + 31.0) - 0.5) * 0.3
				+ (1.0 - smoothstep(0.0, 0.09, inside_m)) * 0.3 + on_rivet * 0.25;
		float gone = rusted(through, wear);
		vec3 rust = mix(RUST_DEEP, RUST_BRIGHT, blotches(spot * 3.1 + 5.0));
		vec3 worn = mix(bare * mix(0.8, 1.0, blotches(spot * 3.1 + 5.0)), rust, rusts);
		colour = mix(colour, colour * mix(vec3(0.9), vec3(0.78, 0.6, 0.48), rusts), rust_stained(through, wear) * 0.6 * painted);
		colour = mix(colour, worn, gone * mix(max(rusts, 0.6), 1.0, painted));  // bare metal that does not rust still dulls
	}

	// The removable layer: everything from here to `baked_light` is light and shade.
	float light = 1.0 + dot(folded, sun_here) * 0.4;                  // the folded edge, lit or shaded
	light += dot(crowned, sun_here) * 0.09;                            // the sheet curving gently to its edges
	light -= (1.0 - smoothstep(0.0, crown, nearest)) * 0.05;           // and a touch darker toward any of them
	float cut = max(0.003 * px_per_m, pixel);
	light *= 1.0 - 0.35 * (1.0 - smoothstep(cut * 0.5, cut * 1.5, nearest));  // the cut edge itself
	// rivets: a small dome lit from the same side, and its shadow on the sheet. Too small to see, they fade.
	float seen = on_rivet * smoothstep(0.6, 1.4, rivet / pixel);
	light = mix(light, 1.0 + dot(dome, sun_here) * 0.5 - 0.12 * smoothstep(0.7, 1.0, length(dome)), seen);
	colour *= mix(1.0, light, baked_light);
	COLOR = vec4(colour * dim, COLOR.a);
}
