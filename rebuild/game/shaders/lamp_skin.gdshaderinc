// How a lamp's light (a Light2D) falls on ground seen cut through. The cut face stands for the ground on
// this side of the drive, so the light lies on the ground's skin and soaks a little way down the face;
// deeper, the earth is in the dark however the beam points. fragment() sets lamp_depth.

const float LAMP_SOAKS = 0.9;   // metres down the cut face by which a lamp's light is gone

varying float lamp_depth;       // metres below the ground's surface; under 0 is above it, in full light

void light() {
	float reached = 1.0 - smoothstep(0.0, LAMP_SOAKS, lamp_depth);
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a * reached * reached);
}
