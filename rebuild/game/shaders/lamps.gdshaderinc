// The light of the rig's lamps on the land beside the route and on what stands on it. The rig's beams
// (see RigLamps: lamps of a kind pointing one way are one beam) come as shader globals, set each frame by
// LampLight. The sums are RigLamps' own: candela along the beam's middle, falling away to the sides, over
// the square of the metres to the thing, is the lux on it; lux lift its colour from what the time of day
// makes of it toward full lamplight, and never past that. Nothing stands in a beam's way: it shines
// through a rise in the ground.

const float LAMP_HALF_LUX = 20.0;   // as RigLamps.HALF_LUX
const float LAMP_NEAREST = 0.3;     // and NEAREST
const vec3 LAMP_WARM = vec3(1.0, 0.94, 0.82);   // and WARM

global uniform vec4 lamp_1;       // a beam. xy: where it shines from, metres along the route from the eye and metres high
global uniform vec4 lamp_2;       // zw: the way it shines (along the route, up), as long as its candela; none: no beam, or switched off
global uniform vec4 lamp_3;
global uniform vec3 lamp_tight;   // how tight each beam is: see RigLamps.tightness

// Lux from one beam on a thing at `place`: metres along the route from the eye, metres high, metres out
// from the route.
float lamp_lux(vec4 lamp, float tight, vec3 place) {
	float candela = length(lamp.zw);
	if (candela <= 0.0) {
		return 0.0;
	}
	vec3 to = vec3(place.xy - lamp.xy, place.z);
	float ahead = dot(to.xy, lamp.zw) / candela;   // metres along the beam
	if (ahead <= 0.0) {
		return 0.0;   // behind the glass
	}
	float away = dot(to, to);   // metres, squared
	return candela * exp(-tight * (away - ahead * ahead) / (ahead * ahead)) / max(away, LAMP_NEAREST * LAMP_NEAREST);
}

// How far the beams lift a thing at `place` toward full lamplight: 0 none of the way, 1 all of it.
float lamp_share(vec3 place) {
	float lux = lamp_lux(lamp_1, lamp_tight.x, place) + lamp_lux(lamp_2, lamp_tight.y, place) + lamp_lux(lamp_3, lamp_tight.z, place);
	return 1.0 - exp2(-lux / LAMP_HALF_LUX);
}

// What the light makes of a thing's own colour at `place`, where the time of day alone makes `day` of it.
vec3 lamplit(vec3 day, vec3 place) {
	return mix(day, max(LAMP_WARM, day), lamp_share(place));   // as RigLamps.full: by day the sun is the brighter
}
