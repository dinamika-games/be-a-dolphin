shader_type canvas_item;

// The water flung up where the dolphin of the loading screen (LoadingCover)
// goes through the surface. Each piece of water is an instance of a small
// square (a MultiMesh), thrown as real water is and pulled down again:
//
// * jets: tongues of water fanning out like a crown; the drops of a jet start
//   together, the ones at its foot slower, so that it stretches and breaks up;
// * spray: fine drops flung out higher and wider, streaked along their flight;
// * mist: big, soft, faint puffs around the foot, hanging a little longer.
//
// It leans the way the dolphin goes. The middle of the surface is at 0.

// The time since the dolphin went through (seconds).
uniform float since = 0.0;
// How strong it is (1: usual), and how far it leans (pixels per second).
uniform float strength = 1.0;
uniform float lean = 120.0;

const int JETS = 11;
const int JET_DROPS = 12;
const int SPRAY = 70;
// (As the leap of the dolphin: LoadingCover.LEAP_GRAVITY.)
const float GRAVITY = 950.0;

varying vec2 v;
varying flat float kind;
varying flat float shown;
varying flat float bright;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	int id = INSTANCE_ID;
	float seed = float(id);
	vec2 start;
	vec2 speed;
	float radius;
	float delay = 0.0;
	float stretch = 0.0;
	float gravity = GRAVITY;
	bright = 0.75 + 0.25 * hash(seed + 9.1);
	if (id < JETS * JET_DROPS) {
		kind = 0.0;
		float jet = float(id / JET_DROPS);
		// From the foot of the jet (0) to its tip (1).
		float along = float(id % JET_DROPS) / float(JET_DROPS - 1);
		float side = (jet + 0.5) / float(JETS) * 2.0 - 1.0 + (hash(jet + 2.0) - 0.5) * 0.12;
		float power = (430.0 + 230.0 * hash(jet + 4.0)) * (1.0 - 0.45 * side * side);
		float angle = side * 0.85;
		speed = vec2(sin(angle), -cos(angle)) * power * mix(0.45, 1.0, along);
		speed += vec2(hash(seed) - 0.5, hash(seed + 1.0) - 0.5) * 34.0;
		start = vec2(side * 38.0, 0.0);
		radius = mix(15.0, 4.0, along) * (0.8 + 0.4 * hash(seed + 5.0));
		stretch = 0.022;
	} else if (id < JETS * JET_DROPS + SPRAY) {
		kind = 1.0;
		float angle = (hash(seed + 1.0) + hash(seed + 2.0) - 1.0) * 1.25;
		speed = vec2(sin(angle), -cos(angle)) * (300.0 + 520.0 * hash(seed + 3.0));
		start = vec2((hash(seed + 4.0) - 0.5) * 70.0, 0.0);
		radius = 1.8 + 3.4 * pow(hash(seed + 5.0), 2.0);
		delay = 0.12 * hash(seed + 6.0);
		stretch = 0.03;
	} else {
		kind = 2.0;
		speed = vec2((hash(seed + 1.0) - 0.5) * 260.0, -120.0 - 170.0 * hash(seed + 2.0));
		start = vec2((hash(seed + 3.0) - 0.5) * 90.0, 6.0);
		radius = 26.0 + 30.0 * hash(seed + 4.0);
		gravity = 330.0;
		delay = 0.05 * hash(seed + 6.0);
	}
	float t = since - delay;
	speed = speed * sqrt(strength) + vec2(lean, 0.0);
	vec2 at = start * strength + speed * t + vec2(0.0, 0.5 * gravity * t * t);
	vec2 going = speed + vec2(0.0, gravity * t);
	float fast = length(going);
	vec2 ahead = going / max(fast, 1.0);
	radius *= strength;
	if (kind < 1.5) {
		// The drops shrink as they break up; back in the water they are gone.
		radius *= smoothstep(0.0, 0.05, t) * (1.0 - 0.35 * smoothstep(0.2, 1.0, t));
		shown = (1.0 - smoothstep(-4.0, 12.0, at.y)) * (1.0 - smoothstep(1.2, 1.45, since));
	} else {
		radius *= 0.6 + 1.3 * t;
		shown = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.15, 0.95, t)) * 0.3;
	}
	if (t <= 0.0 || shown <= 0.0) {
		radius = 0.0;
	}
	// (The square is one pixel wide, around 0.)
	v = VERTEX * 2.0;
	float longer = 1.0 + min(fast * stretch * 0.09, 1.6);
	VERTEX = at + ahead * v.x * radius * longer + vec2(-ahead.y, ahead.x) * v.y * radius;
}

void fragment() {
	float d = length(v);
	if (kind > 1.5) {
		float soft = max(0.0, 1.0 - d);
		COLOR = vec4(0.93, 0.985, 1.0, soft * soft * (3.0 - 2.0 * soft) * shown);
	} else {
		// White water, lit from above left, a little blue in the shade below:
		// on its own a drop, close together a tongue of water.
		float inside = smoothstep(1.0, 0.55, d);
		float shade = smoothstep(-0.2, 1.0, dot(v, vec2(0.45, 0.65)));
		vec3 colour = mix(vec3(1.0), vec3(0.66, 0.88, 0.95), shade * 0.55 + (1.0 - bright) * 0.6);
		COLOR = vec4(colour, inside * shown * 0.92);
	}
}
