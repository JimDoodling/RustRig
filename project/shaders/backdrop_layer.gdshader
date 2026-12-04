shader_type canvas_item;
// One painted parallax backdrop layer, drawn as a single screen-wide rect (SkyView._layer_node). The rect starts at the
// layer's top and runs to the screen's bottom edge: the strip repeats across it, and below the strip's foot the layer
// carries on in its own ground colour. Four compositing passes take the hard edges out:
//  1. feathered masks: the silhouette's top fades into the sky haze (the theme change's soft, noise-eroded wipe is done
//     on each theme's whole layer group: shaders/backdrop_group.gdshader);
//  2. frequency-separation healing: within heal_px of the strip's wrap column the low-frequency colour (a wide blur
//     that runs across the wrap) replaces the local low frequency, and the high-frequency grain stays as painted;
//  3. atmospheric perspective and grading: mix(colour, horizon haze, depth) deeper towards the layer's top, then a
//     Soft Light pass of the sky gradient at grade_amount;
//  4. noise-eroded edges: the wipe's edge, the haze fade and the strip-to-fill join all wobble with multi-octave noise,
//     so no boundary is a straight line.
// SkyView sets every uniform each frame; the defaults are what it uses.

render_mode blend_mix;

// placement (pixels)
uniform vec2 rect_size = vec2(1600.0, 600.0);     // the drawn rect
uniform vec2 tile_size = vec2(1600.0, 400.0);     // one copy of the strip on screen
uniform float shift = 0.0;                        // the strip's scroll at the rect's left edge
uniform vec2 tex_px = vec2(1600.0, 400.0);        // the texture's own size
uniform bool fill_below = false;
uniform vec4 foot_col : source_color = vec4(0.0);
uniform float foot_blend_px = 10.0;               // the strip's foot dissolves into the fill over this many px
// 1. feathered top edge
uniform float top_feather_px = 6.0;               // silhouette top: how far down the fade into the haze reaches
uniform float top_feather_amt = 0.5;              // 0 = hard cutout, 1 = fully faded
// 2. healing
uniform float heal_px = 48.0;                     // texture px either side of the wrap column that get healed
uniform float heal_radius = 40.0;                 // texture px: the wide low-pass the healed colour comes from
// 3. atmosphere
uniform vec4 haze_col : source_color = vec4(0.95, 0.68, 0.40, 1.0);
uniform float depth = 0.3;                        // 0 near .. 1 lost in the haze
uniform vec4 sky_top : source_color = vec4(0.16, 0.11, 0.22, 1.0);
uniform vec4 sky_bot : source_color = vec4(0.95, 0.68, 0.40, 1.0);
uniform float screen_h = 900.0;
uniform float rect_top = 0.0;                     // the rect's top in screen px (for the sky gradient)
uniform float grade_amount = 0.22;                // Soft Light opacity
// 4. noise
uniform float noise_amp = 0.15;
uniform float noise_scale = 3.0;
uniform float world_x = 0.0;                      // keeps the edge noise pinned to the land, not the screen

varying vec4 vcol;
void vertex() {
	vcol = COLOR;   // the node's modulate and the draw call's colour (COLOR in fragment() already holds the texture)
}

// a sin-free hash (Dave Hoskins' hash12): sin() of big arguments loses precision on the GPU and shows as blocks
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 4; k++) {
		a += amp * vnoise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return a / 0.9375;   // 0..1
}

// premultiplied sample, so transparent sky never bleeds into a blur
vec4 pm(sampler2D t, vec2 uv) {
	vec4 c = texture(t, uv);
	return vec4(c.rgb * c.a, c.a);
}
vec4 hblur(sampler2D t, vec2 uv, float r_px, int n) {
	vec4 acc = vec4(0.0);
	for (int k = -n; k <= n; k++) {
		acc += pm(t, uv + vec2(float(k) * r_px / float(n) / tex_px.x, 0.0));
	}
	return acc / float(2 * n + 1);
}

vec3 soft_light(vec3 b, vec3 s) {
	// the W3C / Photoshop Soft Light formula
	vec3 d = mix(sqrt(b), ((16.0 * b - 12.0) * b + 4.0) * b, step(b, vec3(0.25)));
	return mix(b - (1.0 - 2.0 * s) * b * (1.0 - b), b + (2.0 * s - 1.0) * (d - b), step(vec3(0.5), s));
}

void fragment() {
	vec2 p = UV * rect_size;                               // px inside the rect
	float u = (p.x + shift) / tile_size.x;                 // strip coordinate: repeats every 1
	float v = p.y / tile_size.y;                           // 0 top .. 1 the strip's foot
	vec2 tuv = vec2(fract(u), clamp(v, 0.5 / tex_px.y, 1.0 - 0.5 / tex_px.y));   // repeat wraps both ways: keep v off the top/bottom join
	vec2 nq = vec2((p.x + world_x) / rect_size.x * noise_scale, p.y / rect_size.y * noise_scale * 0.6);
	float n = fbm(nq) - 0.5;                               // -0.5..0.5, pinned to the land

	vec4 c = pm(TEXTURE, tuv);

	// 2. heal the wrap: swap the local low frequency for a wide one that runs across the column
	float dw = min(tuv.x, 1.0 - tuv.x) * tex_px.x;         // texture px to the wrap column
	if (heal_px > 0.0 && dw < heal_px) {
		vec4 lo_local = hblur(TEXTURE, tuv, heal_radius * 0.15, 2);
		vec4 lo_wide = hblur(TEXTURE, tuv, heal_radius, 6);
		float w = 1.0 - smoothstep(0.0, heal_px, dw);
		c = max(c + w * (lo_wide - lo_local), vec4(0.0));
		c.a = min(c.a, 1.0);
		c.rgb = min(c.rgb, vec3(c.a));
	}

	// the foot: the strip dissolves into its ground colour along a wobbling line
	if (fill_below) {
		float foot_px = tile_size.y - p.y + n * foot_blend_px * 1.5;
		float into_fill = 1.0 - smoothstep(-foot_blend_px, foot_blend_px, foot_px);
		vec4 fc = vec4(foot_col.rgb * foot_col.a, foot_col.a);
		c = mix(c, fc, into_fill);
	} else if (v > 1.0) {
		c = vec4(0.0);
	}

	// 1b. silhouette top: sample the alpha a few px above; where it thins out the paint fades into the haze
	if (top_feather_amt > 0.0 && top_feather_px > 0.0 && c.a > 0.0) {
		float up = 0.0;
		float reach = top_feather_px * (1.0 + n * 0.8) / tile_size.y;
		for (int k = 1; k <= 4; k++) {
			up += texture(TEXTURE, vec2(tuv.x, max(tuv.y - reach * float(k) / 4.0, 0.5 / tex_px.y))).a;
		}
		up = (tuv.y - reach < 0.0) ? 1.0 : up / 4.0;
		float edge = (1.0 - up) * top_feather_amt;
		c.rgb = mix(c.rgb, haze_col.rgb * c.a, edge * 0.6);
		c *= 1.0 - edge * 0.5;
	}

	// 3. atmospheric perspective (deeper towards the layer's top) and the sky's Soft Light grade
	if (c.a > 0.0) {
		vec3 col = c.rgb / c.a;
		float d = clamp(depth * mix(1.25, 0.75, clamp(v, 0.0, 1.0)), 0.0, 1.0);
		col = mix(col, haze_col.rgb, d);
		float sy = clamp((rect_top + p.y) / screen_h, 0.0, 1.0);
		vec3 grad = mix(sky_top.rgb, sky_bot.rgb, smoothstep(0.0, 0.85, sy));
		col = mix(col, soft_light(col, grad), grade_amount);
		c.rgb = col * c.a;
	}

	COLOR = vec4(c.a > 0.0 ? c.rgb / c.a : vec3(0.0), c.a) * vcol;
}
