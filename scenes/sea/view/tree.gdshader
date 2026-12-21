shader_type spatial;
render_mode cull_disabled;

// The trees and the shrubs of the islands near the camera, as their models
// (assets/models/<kind>.glb: the bark and the foliage on alpha cards), many in
// one MultiMesh. Farther than `near` a tree is drawn as its picture instead
// (tree_impostor.gdshader); here it is then folded away to nothing, so that
// every tree is drawn exactly once. The foliage sways a little in the wind,
// more at the top.
//
// So that a crown looks as full and round as the model in an offline render,
// and not as a heap of flat cards (see CONTRIBUTING.md, "The trees"):
// - the cards are lit as the crown would be, a smooth ball: their normals bend
//   to the ellipsoid of the crown (spherical normals);
// - deep in the crown and under it the light is shut out (occlusion by the
//   depth in the crown, in place of a baked one);
// - the leaves let the sun through from behind (backlight) and hardly shine;
// - the cards are cut out more fully in the smaller mipmaps, so that a crown
//   does not thin out with distance (B. Golus, 2017);
// - each tree is a little lighter or darker, greener or drier.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The cards of the foliage are cut out where the atlas is more see-through than this.
uniform float alpha_cut = 0.35;
// How much more of a card is kept for each mipmap level smaller.
uniform float alpha_per_mip = 0.15;
// The foliage lets a little light through (the models give it as emission).
uniform float glow = 0.0;
// How far the foliage sways at the top, and how tall the model is (metres).
uniform float sway = 0.0;
uniform float height = 10.0;
// The trees farther than this are drawn as pictures (tree_impostor.gdshader).
uniform float near = 70.0;
// 1 for the foliage, 0 for the bark; the crown as an ellipsoid (the model's
// metres), and how far the normals of the foliage bend to it.
uniform float leaves = 0.0;
uniform vec3 crown_middle = vec3(0.0, 5.0, 0.0);
uniform vec3 crown_radii = vec3(3.0, 3.0, 3.0);
uniform float round_normals = 0.5;

varying vec3 in_crown;
varying float own;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec2 away = origin.xz - CAMERA_POSITION_WORLD.xz;
	own = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	in_crown = (VERTEX - crown_middle) / crown_radii;
	if (leaves > 0.5) {
		// The normal of the ellipsoid there; mostly up and out, so that the
		// underside is not black.
		vec3 round = normalize(in_crown / crown_radii + vec3(0.0, 0.25, 0.0));
		NORMAL = normalize(mix(NORMAL, round, round_normals));
	}
	if (dot(away, away) > near * near) {
		VERTEX = vec3(0.0);
	} else if (sway > 0.0) {
		float up = clamp(VERTEX.y / height, 0.0, 1.0);
		float phase = TIME * 1.1 + origin.x * 0.21 + origin.z * 0.17;
		VERTEX.x += sin(phase) * sway * up * up;
		VERTEX.z += sin(phase * 0.83 + 1.3) * sway * 0.6 * up * up;
	}
}

void fragment() {
	vec4 texel = texture(atlas, UV);
	// The mipmap level drawn (textureQueryLod is not on every renderer).
	vec2 texels = UV * vec2(textureSize(atlas, 0));
	float mip = 0.5 * log2(max(dot(dFdx(texels), dFdx(texels)), dot(dFdy(texels), dFdy(texels))));
	ALBEDO = texel.rgb;
	if (leaves > 0.5) {
		ALPHA = texel.a * (1.0 + max(mip, 0.0) * alpha_per_mip);
		ALPHA_SCISSOR_THRESHOLD = alpha_cut;
		// Lit as the crown: the same normal on both sides of a card.
		if (!FRONT_FACING) {
			NORMAL = -NORMAL;
		}
	}
	// Dark deep in the crown and under it.
	float depth = clamp(length(in_crown), 0.0, 1.0);
	float shut = mix(0.35, 1.0, smoothstep(0.15, 1.0, depth));
	shut *= mix(0.65, 1.0, clamp(in_crown.y * 0.5 + 0.5, 0.0, 1.0));
	AO = shut;
	AO_LIGHT_AFFECT = 0.35;
	ALBEDO *= 0.85 * mix(0.45, 1.0, shut) * mix(vec3(0.88, 0.92, 0.85), vec3(1.06, 1.05, 0.95), own);
	BACKLIGHT = leaves * ALBEDO * vec3(0.85, 1.0, 0.5) * 0.15 * shut;
	EMISSION = texel.rgb * glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
}
