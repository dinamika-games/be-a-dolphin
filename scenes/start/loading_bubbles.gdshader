shader_type canvas_item;

// The bubbles behind the dolphin of the loading screen (LoadingCover): puffed
// out on each beat of the tail, many tiny and a few big, glassy (a bright rim,
// a glint of the sun, the water a little lighter through them), wobbling as
// they rise faster and faster, drifting with the waves, and popping at the
// surface with a sparkle. The dolphin's way is the one of LoadingCover._path
// (kept the same here), `now` its clock and
// the time it was away.
//
// Each bubble is an instance of a small square (a MultiMesh), placed by the
// vertex shader: a weak graphics card fills only the pixels of the bubbles.
// (Looking for all 80 bubbles at every pixel of the screen took it longer than
// the making of the sea itself.)

#include "res://scenes/start/loading_path.gdshaderinc"

uniform float now = 0.0;
uniform float crossing = 4.5;
// Between two crossings the dolphin may stay away for a while, and the bubbles
// go on: how long it waited until now in all, and the last (or present) time:
// since when, and how long.
uniform float waited = 0.0;
uniform float held_from = -100.0;
uniform float held = 0.0;
// How far behind the middle of the dolphin its tail is (pixels).
uniform float tail = 100.0;

const float LIFE = 2.5;

// Where in the bubble (pixels from its middle), its radius, how much of it
// shows, and how long ago it popped (less than 0: not yet).
varying vec2 v;
varying flat float r;
varying flat float shown;
varying flat float since;
varying flat vec2 squashed;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// The time on the dolphin's own clock, which stands while it is away.
float swum(float seconds) {
	if (seconds >= held_from + held) {
		return seconds - waited;
	}
	return min(seconds, held_from) - (waited - held);
}

float path_x(float seconds) {
	return -200.0 + fract(seconds / crossing) * 2320.0;
}

// The tail at `seconds`: behind the dolphin along its way.
vec2 tail_at(float seconds) {
	float x = path_x(seconds);
	vec2 at = vec2(x, path_y(x));
	vec2 ahead = vec2(x + 8.0, path_y(x + 8.0));
	return at - normalize(ahead - at) * tail;
}

// One bubble at `q` (from its middle, squashed), its radius `size`: rgb, alpha.
vec4 bubble(vec2 q, float size) {
	float d = length(q);
	if (d > size + 1.5) {
		return vec4(0.0);
	}
	float inside = smoothstep(size + 0.8, size - 0.8, d);
	float fresnel = pow(clamp(d / size, 0.0, 1.0), 3.0) * inside;
	float rim = smoothstep(1.4, 0.0, abs(d - size + 0.7));
	float glint = smoothstep(size * 0.3, size * 0.05, length(q - vec2(-0.38, -0.42) * size));
	float alpha = inside * 0.12 + fresnel * 0.4 + rim * 0.75 + glint;
	vec3 colour = mix(vec3(0.7, 0.93, 1.0), vec3(1.0), clamp(glint + rim * 0.4, 0.0, 1.0));
	return vec4(colour, clamp(alpha, 0.0, 1.0));
}

void vertex() {
	float seed = float(INSTANCE_ID);
	// Out in puffs, one on each beat of the tail, a few bubbles each.
	float phase = floor(seed / 8.0) * 0.25 + 0.05 * hash(seed);
	float age = mod(now - phase, LIFE);
	float born = now - age;
	vec2 from = tail_at(swum(born));
	float size = hash(seed + 3.7);
	r = 2.0 + 10.0 * pow(size, 3.0);
	// Rising faster and faster (the big ones faster), drifting with the waves.
	float rise = (18.0 + 26.0 * size) * age + 22.0 * age * age;
	vec2 at = from + vec2(
		(hash(seed + 1.3) - 0.5) * 70.0 * age + 10.0 * sin(age * 2.5 + seed) - 18.0 * age,
		-rise + (hash(seed + 5.1) - 0.5) * 16.0
	);
	// When it reaches the surface: (18 + 26 size) a + 22 a^2 = height.
	float height = max(from.y - surface, 0.0);
	float b = 18.0 + 26.0 * size;
	float pop = (-b + sqrt(b * b + 88.0 * height)) / 44.0;
	since = age - pop;
	shown = smoothstep(0.0, 0.15, age);
	float reach = r + 2.0;
	squashed = vec2(1.0);
	if (since > 0.0) {
		at.y = surface;
		reach = r * 3.0 + 4.0;
		shown = 0.9 * max(0.0, 1.0 - since / 0.25);
	} else {
		float squash = 0.12 * sin(now * 11.0 + seed * 2.3) * clamp(r / 6.0, 0.3, 1.0);
		squashed = vec2(1.0 + squash, 1.0 - squash);
		reach *= 1.15;
	}
	// Only from under the water, and none from before the start or from while the
	// dolphin is away. (Those it left behind stay until they pop.)
	bool away = born >= held_from && born < held_from + held;
	if (born < 0.0 || away || from.y < surface + 20.0 || shown <= 0.0) {
		reach = 0.0;
	}
	// (The square is one pixel wide, around 0.)
	v = VERTEX * 2.0 * reach;
	VERTEX = at + v;
}

void fragment() {
	if (since > 0.0) {
		// A sparkle where it popped, for a moment.
		vec2 q = abs(v);
		float star = smoothstep(1.6, 0.0, min(q.x, q.y))
			* smoothstep(r * 3.0 + 4.0, 0.0, max(q.x, q.y));
		COLOR = vec4(1.0, 1.0, 1.0, star * shown);
	} else {
		COLOR = bubble(v / squashed, r);
		COLOR.a *= shown;
	}
}
