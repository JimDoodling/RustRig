shader_type canvas_item;
// The map's picture on the map screen and the mini map. Looked at from far off it is read as any picture
// is (its mipmaps). Closer, past one screen pixel to a picture pixel, it is read through a Catmull-Rom
// curve, which keeps its edges crisp where plain (linear) reading smears them. Closer still the picture's
// own pixels (about 500 m on a continent) are big on the screen, and a Catmull-Rom curve shows up the
// little squares its JPEG packing left in them: there a smooth B-spline takes over, which shows no
// squares and no seams. (The picture holds no finer detail than its pixels: the contour lines drawn over
// it are what stays sharp close up.)

uniform sampler2D picture : filter_linear_mipmap, repeat_disable;
uniform float zoom = 1.0;          // screen pixels to a picture pixel
uniform float smooth_from = 3.0;   // screen pixels to a picture pixel from which the B-spline takes over,
uniform float smooth_full = 6.0;   // all of it from here
uniform float sharpen = 0.6;       // how much a picture looked at about pixel for pixel is sharpened (a satellite picture is soft)

vec3 catmull_rom(vec2 uv) {
	vec2 size = vec2(textureSize(picture, 0));
	vec2 at = uv * size;
	vec2 one = floor(at - 0.5) + 0.5;
	vec2 f = at - one;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
	vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	vec2 w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2;
	vec2 p0 = (one - 1.0) / size;
	vec2 p3 = (one + 2.0) / size;
	vec2 p12 = (one + w2 / w12) / size;
	vec3 c = vec3(0.0);
	c += textureLod(picture, vec2(p0.x, p0.y), 0.0).rgb * w0.x * w0.y;
	c += textureLod(picture, vec2(p12.x, p0.y), 0.0).rgb * w12.x * w0.y;
	c += textureLod(picture, vec2(p3.x, p0.y), 0.0).rgb * w3.x * w0.y;
	c += textureLod(picture, vec2(p0.x, p12.y), 0.0).rgb * w0.x * w12.y;
	c += textureLod(picture, vec2(p12.x, p12.y), 0.0).rgb * w12.x * w12.y;
	c += textureLod(picture, vec2(p3.x, p12.y), 0.0).rgb * w3.x * w12.y;
	c += textureLod(picture, vec2(p0.x, p3.y), 0.0).rgb * w0.x * w3.y;
	c += textureLod(picture, vec2(p12.x, p3.y), 0.0).rgb * w12.x * w3.y;
	c += textureLod(picture, vec2(p3.x, p3.y), 0.0).rgb * w3.x * w3.y;
	return c;
}

// A cubic B-spline through the picture: smooth everywhere, four linear reads.
vec3 b_spline(vec2 uv) {
	vec2 size = vec2(textureSize(picture, 0));
	vec2 at = uv * size - 0.5;
	vec2 i = floor(at);
	vec2 f = at - i;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 s0 = w0 + w1;
	vec2 s1 = w2 + w3;
	vec2 t0 = (i - 0.5 + w1 / s0) / size;
	vec2 t1 = (i + 1.5 + w3 / s1) / size;
	return textureLod(picture, vec2(t0.x, t0.y), 0.0).rgb * s0.x * s0.y + textureLod(picture, vec2(t1.x, t0.y), 0.0).rgb * s1.x * s0.y
			+ textureLod(picture, vec2(t0.x, t1.y), 0.0).rgb * s0.x * s1.y + textureLod(picture, vec2(t1.x, t1.y), 0.0).rgb * s1.x * s1.y;
}

void fragment() {
	if (zoom < 1.0) {
		COLOR = texture(picture, UV);
	} else {
		vec3 c = catmull_rom(UV);
		float smoothing = clamp((zoom - smooth_from) / (smooth_full - smooth_from), 0.0, 1.0);
		if (smoothing > 0.0) {
			c = mix(c, b_spline(UV), smoothing);
		}
		// sharpened (the curve less a blur one picture pixel each way) near pixel for pixel; not closer, where it would bring the JPEG's squares out
		float strength = sharpen * clamp((4.0 - zoom) / 2.0, 0.0, 1.0);
		if (strength > 0.0) {
			vec2 px = 1.0 / vec2(textureSize(picture, 0));
			vec3 blur = (textureLod(picture, UV + vec2(px.x, 0.0), 0.0).rgb + textureLod(picture, UV - vec2(px.x, 0.0), 0.0).rgb
					+ textureLod(picture, UV + vec2(0.0, px.y), 0.0).rgb + textureLod(picture, UV - vec2(0.0, px.y), 0.0).rgb) * 0.25;
			c += (c - blur) * strength;
		}
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
