shader_type canvas_item;

// The air behind the dolphin of the loading screen (LoadingCover): bubbles
// puffed out on each beat of the tail, many tiny and a few big, glassy (a
// bright rim, a glint of the sun, the water a little lighter through them),
// wobbling as they rise faster and faster, drifting with the waves, and
// popping at the surface with a sparkle; and a shimmering wake in the water
// behind it. The dolphin's way is the one of LoadingCover._path (kept the
// same here), `now` its clock.

uniform float now = 0.0;
uniform float crossing = 4.5;
uniform float surface = 560.0;
uniform float swim_depth = 720.0;
// How far behind the middle of the dolphin its tail is (pixels).
uniform float tail = 100.0;

const vec2 SCREEN = vec2(1920.0, 1080.0);
const int BUBBLES = 80;
const float LIFE = 2.5;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float path_y(float x) {
	return swim_depth - 400.0 * exp(-pow((x - 960.0) / 230.0, 2.0)) + 22.0 * sin(x / 70.0);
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

// `colour` with `alpha` over what is drawn so far (not darkened where that is clear).
vec4 over(vec4 under, vec3 colour, float alpha) {
	float a = alpha + under.a * (1.0 - alpha);
	vec3 rgb = (colour * alpha + under.rgb * under.a * (1.0 - alpha)) / max(a, 0.0001);
	return vec4(rgb, a);
}

// One bubble at `v` (from its middle, squashed), its radius `r`: rgb, alpha.
vec4 bubble(vec2 v, float r) {
	float d = length(v);
	if (d > r + 1.5) {
		return vec4(0.0);
	}
	float inside = smoothstep(r + 0.8, r - 0.8, d);
	float fresnel = pow(clamp(d / r, 0.0, 1.0), 3.0) * inside;
	float rim = smoothstep(1.4, 0.0, abs(d - r + 0.7));
	float glint = smoothstep(r * 0.3, r * 0.05, length(v - vec2(-0.38, -0.42) * r));
	float alpha = inside * 0.12 + fresnel * 0.4 + rim * 0.75 + glint;
	vec3 colour = mix(vec3(0.7, 0.93, 1.0), vec3(1.0), clamp(glint + rim * 0.4, 0.0, 1.0));
	return vec4(colour, clamp(alpha, 0.0, 1.0));
}

void fragment() {
	vec2 p = SCREEN_UV * SCREEN;
	vec4 result = vec4(0.0);
	float cycle = floor(now / crossing);
	// The wake: a soft streak of shimmering light along the way just swum.
	float x_now = path_x(now);
	float behind = x_now - p.x;
	if (behind > 60.0 && behind < 700.0 && p.y > surface + 8.0) {
		float d = abs(p.y - path_y(p.x));
		float fade = smoothstep(700.0, 120.0, behind) * smoothstep(60.0, 140.0, behind);
		float shimmer = 0.6 + 0.4 * sin(p.x * 0.08 - now * 9.0) * sin(p.x * 0.031 + now * 2.0);
		float wake = exp(-pow(d / (6.0 + behind * 0.03), 2.0)) * fade * shimmer * 0.45;
		result = vec4(vec3(0.85, 1.0, 1.0), wake);
	}
	for (int k = 0; k < BUBBLES; k++) {
		float seed = float(k);
		// Out in puffs, one on each beat of the tail (four a second), a few
		// bubbles each.
		float puff = floor(seed / 8.0);
		float phase = puff * 0.25 + 0.05 * hash(seed);
		float age = mod(now - phase, LIFE);
		float born = now - age;
		// Only from under the water, and not from before the dolphin came back
		// round to the left.
		if (floor(born / crossing) != cycle) {
			continue;
		}
		vec2 from = tail_at(born);
		if (from.y < surface + 20.0) {
			continue;
		}
		float size = hash(seed + 3.7);
		float r = 2.0 + 10.0 * pow(size, 3.0);
		// Rising faster and faster (the big ones faster), drifting with the waves.
		float rise = (18.0 + 26.0 * size) * age + 22.0 * age * age;
		vec2 at = from + vec2(
			(hash(seed + 1.3) - 0.5) * 70.0 * age + 10.0 * sin(age * 2.5 + seed) - 18.0 * age,
			-rise + (hash(seed + 5.1) - 0.5) * 16.0
		);
		float height = from.y - surface;
		// When it reaches the surface: (18 + 26 size) a + 22 a² = height.
		float b = 18.0 + 26.0 * size;
		float pop = (-b + sqrt(b * b + 88.0 * height)) / 44.0;
		if (age > pop) {
			// A sparkle where it popped, for a moment.
			float since = age - pop;
			if (since < 0.25) {
				vec2 q = abs(p - vec2(at.x, surface));
				float star = smoothstep(1.3, 0.0, min(q.x, q.y)) * smoothstep(r * 3.0 + 4.0, 0.0, max(q.x, q.y));
				float a = star * (1.0 - since / 0.25);
				result = over(result, vec3(1.0), a * 0.9);
			}
			continue;
		}
		float squash = 0.12 * sin(now * 11.0 + seed * 2.3) * clamp(r / 6.0, 0.3, 1.0);
		vec2 v = (p - at) / vec2(1.0 + squash, 1.0 - squash);
		vec4 one = bubble(v, r);
		one.a *= smoothstep(0.0, 0.15, age);
		result = over(result, one.rgb, one.a);
	}
	COLOR = result;
}
