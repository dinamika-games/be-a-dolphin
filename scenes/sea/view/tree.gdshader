shader_type spatial;
render_mode cull_disabled;

// The trees and the shrubs of the islands near the camera, as their models
// (assets/models/<kind>.glb: the bark and the foliage on alpha cards), many in
// one MultiMesh. Farther than `near` a tree is drawn as its picture instead
// (tree_impostor.gdshader); here it is then folded away to nothing, so that
// every tree is drawn exactly once. The foliage sways a little in the wind,
// more at the top.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The cards of the foliage are cut out where the atlas is more see-through than this.
uniform float alpha_cut = 0.35;
// The foliage lets a little light through (the models give it as emission).
uniform float glow = 0.0;
// How far the foliage sways at the top, and how tall the model is (metres).
uniform float sway = 0.0;
uniform float height = 10.0;
// The trees farther than this are drawn as pictures (tree_impostor.gdshader).
uniform float near = 70.0;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec2 away = origin.xz - CAMERA_POSITION_WORLD.xz;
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
	ALBEDO = texel.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	EMISSION = texel.rgb * glow;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
