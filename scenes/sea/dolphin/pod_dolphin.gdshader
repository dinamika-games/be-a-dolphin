shader_type spatial;

// The skin of a dolphin of the pods (dev/rig/pod_dolphins.py): its painted
// texture, made each dolphin's own by a few traits drawn from its seed, as
// the researchers tell the bottlenoses of Lošinj apart: the shade of its grey,
// a darker cape, the mottling of the older ones, the rake marks other
// dolphins' teeth leave on the flanks (thin pale lines in sets), a pinkish
// belly. Below the water line the sea veils it as it veils Mira.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;

// The traits of this dolphin.
uniform vec3 tint = vec3(1.0);
uniform float lightness = 1.0;
uniform float cape = 0.2;
uniform float mottle = 0.1;
uniform float rakes = 0.3;
uniform float blush = 0.0;
uniform float seed = 0.0;
// The nicks in the dorsal fin (DESIGN.md, section 8): bites out of its
// trailing edge, each a ball (its middle in the model, its radius) cut away.
uniform vec4 nick_a = vec4(0.0);
uniform vec4 nick_b = vec4(0.0);

uniform vec4 sky : source_color = vec4(0.78, 0.9, 1.0, 1.0);
uniform float water_level = 0.0;
uniform vec4 water_colour : source_color = vec4(0.1, 0.45, 0.6, 1.0);
uniform float veil_near = 0.22;
uniform float veil_deep = 0.62;
uniform float wet_line = 0.035;

varying float depth;
varying vec3 model_normal;
varying vec3 model_position;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419) + seed * 0.0137);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void vertex() {
	model_normal = NORMAL;
	model_position = VERTEX;  // the snout at -2.7, the flukes at +3.1
	depth = water_level - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (distance(model_position, nick_a.xyz) < nick_a.w
			|| distance(model_position, nick_b.xyz) < nick_b.w) {
		discard;
	}
	vec3 skin = texture(albedo_texture, UV).rgb * tint * lightness;
	float up = normalize(model_normal).y;
	// The cape: darker where the skin faces the sky, most behind the head.
	float on_back = smoothstep(0.1, 0.8, up) * smoothstep(-2.2, -1.2, model_position.x);
	skin *= 1.0 - cape * on_back;
	// The mottling: soft blotches, lighter and darker.
	float blotch = noise(model_position * 3.2) * 0.65 + noise(model_position * 8.0) * 0.35;
	skin *= 1.0 + mottle * (blotch - 0.5) * 1.6;
	// The rake marks: a few patches of thin parallel lines on the flanks.
	float flank = 1.0 - abs(up);
	float patch = smoothstep(0.7, 0.85, noise(model_position * vec3(1.4, 2.6, 2.6) + vec3(seed)));
	float turn = seed * 2.3 + noise(model_position * 0.8) * 1.5;
	vec2 slant = vec2(cos(turn), sin(turn));
	float lines = abs(sin(dot(model_position.xy, slant) * 55.0));
	float rake = smoothstep(0.96, 1.0, lines) * patch * flank;
	skin = mix(skin, vec3(0.86, 0.88, 0.9), rake * rakes * 0.7);
	// The belly, pinkish in some.
	float belly = smoothstep(-0.2, -0.75, up);
	skin = mix(skin, skin * vec3(1.12, 0.94, 0.94), belly * blush);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float veil = 0.0;
	if (depth > 0.0) {
		veil = mix(veil_near, veil_deep, clamp(depth / 0.8, 0.0, 1.0));
	}
	float wet = 1.0 - smoothstep(0.0, wet_line, abs(depth));
	ALBEDO = mix(clamp(skin, 0.0, 1.0), water_colour.rgb, veil);
	ROUGHNESS = depth > 0.0 ? 0.45 : 0.22;
	METALLIC = 0.0;
	SPECULAR = depth > 0.0 ? 0.25 : 0.65;
	EMISSION = sky.rgb * (fresnel * (depth > 0.0 ? 0.05 : 0.22) + wet * 0.45);
}
