// The haze of the sea: a thing under the water comes out of the blue as it
// gets nearer, instead of being there all at once at the distance from which
// it is drawn. Of what is near, nothing changes; then its colour goes over
// into that of the water, and at the last it is gone.
//
// A view sets one of the two (metres; 0: no haze), no farther than it draws:
// `seen_to`, from the eye (what is cut by its `visibility_range_end`), or
// `seen_from_mira`, from Mira (what is gathered round her).
uniform float seen_to = 0.0;
uniform float seen_from_mira = 0.0;
global uniform vec3 mira_at;

// From this share of the distance on the haze begins ...
const float HAZE_FROM = 0.35;
// ... and from this share on the thing itself fades.
const float FADES_FROM = 0.65;

// How far off a point is: 0 near, 1 where it is no longer drawn.
float sea_fog_off(vec3 world, vec3 camera) {
	float off = 0.0;
	if (seen_to > 0.0) {
		off = distance(world, camera) / seen_to;
	}
	if (seen_from_mira > 0.0) {
		off = max(off, distance(world.xz, mira_at.xz) / seen_from_mira);
	}
	return off;
}

// Its colour in the haze of the colour `water`.
vec3 sea_fog(vec3 seen, vec3 water, vec3 world, vec3 camera) {
	return mix(seen, water, smoothstep(HAZE_FROM, 1.0, sea_fog_off(world, camera)) * 0.9);
}

// How much of it is there (1 near, 0 gone), for the shaders that blend.
float sea_fog_there(vec3 world, vec3 camera) {
	return 1.0 - smoothstep(FADES_FROM, 1.0, sea_fog_off(world, camera));
}

// Whether a pixel of it is left out, for the shaders that do not blend: more
// and more of them, spread evenly (interleaved gradient noise).
bool sea_fog_gone(vec3 world, vec3 camera, vec2 pixel) {
	float grain = fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
	return sea_fog_there(world, camera) <= grain * 0.98 + 0.01;
}
