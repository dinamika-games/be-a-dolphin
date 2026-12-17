shader_type spatial;

// The skin of a bottlenose dolphin at the surface.
//
// The countershading of a real bottlenose follows the way the skin faces: a
// slate cape where it faces the sky, lighter grey flanks, a pale belly, the
// line between the flank and the belly rising towards the head. The texture
// of the model adds the detail of the head (the eyes, the mouth, the melon), the skin shines wet, and the sky glints on
// its edges. Below the water line the sea veils it, thicker the deeper, and
// along the line itself the skin is bright with wet.

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_disable;
// The mean brightness of the texture, so that it adds only its detail.
uniform float texture_mean = 0.66;

uniform vec4 cape : source_color = vec4(0.24, 0.31, 0.39, 1.0);
uniform vec4 flank : source_color = vec4(0.53, 0.61, 0.68, 1.0);
uniform vec4 belly : source_color = vec4(0.88, 0.9, 0.92, 1.0);
uniform vec4 sky : source_color = vec4(0.78, 0.9, 1.0, 1.0);

// The water surface, in world units, and the colour of the water.
uniform float water_level = 0.0;
uniform vec4 water_colour : source_color = vec4(0.1, 0.45, 0.6, 1.0);
// How much the water veils the skin just below the surface, and at a metre down.
uniform float veil_near = 0.22;
uniform float veil_deep = 0.62;
// How far from the water line the wet line reaches, in world units.
uniform float wet_line = 0.035;

varying float depth;
varying vec3 model_normal;
varying float along;

void vertex() {
	model_normal = NORMAL;
	along = VERTEX.x;  // the snout at -2.7, the flukes at +3.1
	depth = water_level - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	// The countershading: 0 on the cape, 0.5 on the flanks, 1 on the belly.
	float up = normalize(model_normal).y;
	float rise = clamp((-along - 0.5) * 0.12, -0.15, 0.25);  // the belly reaches higher at the head
	float shade = 1.0 - smoothstep(-0.55 - rise, 0.6, up);
	vec3 skin = shade < 0.5
		? mix(cape.rgb, flank.rgb, smoothstep(0.0, 0.5, shade))
		: mix(flank.rgb, belly.rgb, smoothstep(0.5, 1.0, shade));
	// The detail of the texture: darker where it is darker than its mean (the eyes, the mouth).
	vec4 painted = texture(albedo_texture, UV);
	float detail = clamp(dot(painted.rgb, vec3(0.3, 0.5, 0.2)) / texture_mean, 0.0, 1.0);
	skin *= mix(1.0, detail, 0.85);

	// The sky glints on the edges that turn away from us.
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);

	float veil = 0.0;
	if (depth > 0.0) {
		veil = mix(veil_near, veil_deep, clamp(depth / 0.8, 0.0, 1.0));
	}
	float wet = 1.0 - smoothstep(0.0, wet_line, abs(depth));
	ALBEDO = mix(skin, water_colour.rgb, veil);
	ROUGHNESS = depth > 0.0 ? 0.45 : 0.22;
	METALLIC = 0.0;
	SPECULAR = depth > 0.0 ? 0.25 : 0.65;
	EMISSION = sky.rgb * (fresnel * (depth > 0.0 ? 0.05 : 0.22) + wet * 0.45);
}
