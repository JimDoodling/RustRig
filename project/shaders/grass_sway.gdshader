shader_type canvas_item;
// Ground dressing (GroundDressing): sways grass tips sideways. UV.y is the sway weight, 0 at roots and on stones.
// Vertices are in world metres (the parent node is scaled by PPM), so the sway amplitude is in metres too.

uniform float time = 0.0;

void vertex() {
	VERTEX.x += sin(time * 1.6 + VERTEX.x * 1.3) * 0.025 * UV.y;
}
