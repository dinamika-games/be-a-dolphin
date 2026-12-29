shader_type spatial;
// The water around a splash in the sea (Splashes), on a quad laid over it: a
// patch of foam that spreads and breaks up into flecks, and ragged rings
// running outwards and fading.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float since = 0.0;
uniform float life = 2.2;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float age = clamp(since / life, 0.0, 1.0);
	float coarse = texture(noise_map, p * 0.35 + seed).r;
	float fine = texture(noise_map, p * 1.1 - seed * 1.7).r;
	// Not round: the noise pushes the edges in and out.
	float d = length(p) + (coarse - 0.5) * 0.28;
	float rings = 0.0;
	for (int k = 0; k < 3; k++) {
		float t = since - float(k) * 0.22;
		if (t > 0.0) {
			float radius = 0.12 + 0.8 * (1.0 - exp(-t * 1.3)) * (1.0 - 0.18 * float(k));
			float width = 0.03 + 0.05 * t;
			rings += smoothstep(width, 0.0, abs(d - radius)) * (0.55 - 0.13 * float(k));
		}
	}
	rings *= smoothstep(0.3, 0.6, fine) * (1.0 - age);
	float reach = 0.2 + 0.5 * (1.0 - exp(-since * 2.5));
	float flecks = coarse * 0.45 + fine * 0.55;
	float foam = smoothstep(0.32 + 0.4 * age, 0.46 + 0.4 * age, flecks) * smoothstep(reach, reach * 0.45, d);
	float alpha = clamp(rings + foam * 0.95, 0.0, 1.0) * smoothstep(0.0, 0.06, since);
	alpha *= (1.0 - age * age) * smoothstep(1.0, 0.85, length(p));
	if (alpha < 0.01) {
		discard;
	}
	ALBEDO = vec3(0.95, 0.985, 1.0) * scene_light;
	ALPHA = alpha * 0.9;
}
