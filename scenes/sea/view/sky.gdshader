shader_type sky;

// The sky over the Adriatic: deep blue above, pale at the horizon, a soft
// glow around the sun; golden in the evening, dark with stars and the moon
// at night, grey under the jugo (the colours come from WeatherView). Simple on
// purpose: it is drawn behind everything, every frame, and the procedural
// sky of Godot costs a weak card several milliseconds.

uniform vec3 top : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 horizon : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 below : source_color = vec3(0.1, 0.3, 0.45);
// How many stars show (none under clouds), and how covered the sky is.
uniform float stars = 0.0;
uniform float clouds = 0.0;
// Towards the sun (the moon at night), its colour, and the night (WeatherView).
global uniform vec3 to_sun;
global uniform vec3 sun_colour;
global uniform float night;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	float up = EYEDIR.y;
	vec3 colour = mix(horizon, top, sqrt(clamp(up, 0.0, 1.0)));
	colour = mix(colour, below, clamp(-up * 4.0, 0.0, 1.0));
	float sun = max(dot(EYEDIR, to_sun), 0.0);
	// The sun, or the smaller, paler moon; both veiled by the clouds.
	float disc = pow(sun, mix(600.0, 4000.0, night)) * mix(2.0, 1.4, night);
	float glow = pow(sun, 12.0) * mix(0.15, 0.05, night);
	colour += normalize(sun_colour + vec3(0.01)) * (disc + glow) * (1.0 - clouds * 0.9);
	// The stars: a few bright points in cells of the sky.
	if (stars > 0.0 && up > 0.0) {
		vec3 cell = floor(EYEDIR * 160.0);
		float h = hash(cell);
		if (h > 0.992) {
			float point = 1.0 - smoothstep(0.05, 0.35, length(fract(EYEDIR * 160.0) - 0.5));
			colour += vec3(0.9, 0.95, 1.0) * point * stars * (h - 0.992) * 120.0 * smoothstep(0.0, 0.2, up);
		}
	}
	COLOR = colour;
}
