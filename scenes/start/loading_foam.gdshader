shader_type canvas_item;

// The surface around a splash of the loading screen (LoadingCover): rings
// running outwards, seen flat from the side, and a patch of foam that breaks
// up into flecks as it fades.

uniform float since = 0.0;
uniform float life = 1.5;
uniform float strength = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float age = clamp(since / life, 0.0, 1.0);
	float rings = 0.0;
	for (int k = 0; k < 3; k++) {
		float t = since - float(k) * 0.16;
		if (t > 0.0) {
			float radius = 0.16 + 0.85 * (1.0 - exp(-t * 1.5)) * (1.0 - 0.16 * float(k));
			float width = 0.035 + 0.05 * t;
			rings += smoothstep(width, 0.0, abs(d - radius)) * (1.0 - age) * (0.75 - 0.18 * float(k));
		}
	}
	float patch_radius = 0.2 + 0.45 * (1.0 - exp(-since * 3.0));
	float flecks = noise(p * vec2(16.0, 7.0) + 3.0) * 0.65 + noise(p * vec2(37.0, 15.0)) * 0.35;
	float foam = smoothstep(0.3 + 0.5 * age, 0.45 + 0.5 * age, flecks)
		* smoothstep(patch_radius, patch_radius * 0.55, d);
	float edge = smoothstep(1.0, 0.85, d);
	COLOR = vec4(0.96, 1.0, 1.0, clamp(rings + foam * 0.9, 0.0, 1.0) * edge * smoothstep(0.0, 0.05, since) * (1.0 - age * age) * min(strength, 1.0));
}
