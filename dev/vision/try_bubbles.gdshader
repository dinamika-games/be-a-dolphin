shader_type canvas_item;

// Bubbles rising through the water of dev/vision/try_controls.gd, more and
// brighter the harder the player swims: three layers of cells, each with a
// glassy bubble swaying in it.

uniform float effort = 0.0;
// A clock that runs faster while swimming (seconds).
uniform float flow = 0.0;
uniform float aspect = 1.7778;
// The surface of the water, from the top (0) to the bottom (1).
uniform float surface = 0.12;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float light = 0.0;
	for (int layer = 0; layer < 3; layer++) {
		float scale = 7.0 + 5.0 * float(layer);
		vec2 q = p * scale + vec2(float(layer) * 3.7, flow * (0.5 + 0.25 * float(layer)));
		vec2 cell = floor(q);
		float chance = hash(cell + float(layer) * 17.0);
		if (chance > 0.16 + 0.5 * effort) {
			continue;
		}
		float r = mix(0.05, 0.17, hash(cell + 5.3));
		vec2 middle = vec2(0.5 + 0.22 * sin(flow * 1.6 + chance * 40.0), 0.3 + 0.4 * hash(cell + 9.1));
		vec2 d = fract(q) - middle;
		float away = length(d);
		float rim = smoothstep(r, r * 0.82, away) * smoothstep(r * 0.45, r, away);
		float glint = smoothstep(r * 0.3, 0.0, length(d + vec2(r * 0.35)));
		light += (rim * 0.55 + glint * 0.9) * (1.0 - 0.22 * float(layer));
	}
	float in_water = smoothstep(surface + 0.02, surface + 0.12, UV.y);
	COLOR = vec4(0.85, 0.98, 1.0, clamp(light, 0.0, 1.0) * in_water * (0.35 + 0.4 * effort));
}
