shader_type spatial;
// The Posidonia seagrass of the meadows (assets/models/posidonia_patch.glb),
// swaying with the sea, as grass is made to sway in games, cheaply: in the
// vertex shader, each vertex goes with the flow of the water by the square
// of how far along its leaf it is (its second UV: 0 at the root, 1 at the
// tip), and as much lower, so that the leaves hardly stretch (GPU Gems,
// "Rendering Countless Blades of Waving Grass"; GPU Gems 3, chapter 16).
//
// What moves the leaves is the flow of the sea (sea_flow.gdshaderinc).
//
// INSTANCE_CUSTOM.x: how much sea lies above the patch (0..1, to veil it: it
// is drawn over the water, which would hide it). INSTANCE_CUSTOM.y: the
// depth (metres), the deeper, the less the waves move it.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

#include "res://scenes/sea/view/sea_flow.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 sea : source_color = vec3(0.08, 0.45, 0.56);
uniform float alpha_cut = 0.34;
// The root of a leaf, as CUSTOM0 has it (see rig_posidonia.py).
uniform float extent = 2.5;
// How far the tip of a leaf goes with the flow (metres, at a flow of 1).
uniform float reach = 0.8;

varying float veil;
varying float along;

void vertex() {
	VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
	veil = INSTANCE_CUSTOM.x;
	float depth = INSTANCE_CUSTOM.y;
	along = UV2.x;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Each leaf its own phase, from where it lies in the atlas.
	float phase = fract(UV.x * 17.3 + UV.y * 0.7) * 6.2832;

	vec2 flow = sea_flow(at, depth, phase, along, TIME);

	// Bend: the farther along the leaf, the more it goes with the flow (the
	// tip of a leaf a metre long by up to `reach` metres), and as much lower,
	// so that it hardly stretches.
	float s = along * along;
	vec2 push = flow * s * reach;
	vec3 moved = vec3(push.x, -dot(push, push) * 0.45 / max(reach, 0.01), push.y);
	// Into the patch's own frame (turned and scaled alike on every side).
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX += transpose(mat3(MODEL_MATRIX)) * moved / (size * size);
}

void fragment() {
	vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
	vec4 colour = texture(atlas, UV, under_blur);
	if (colour.a < alpha_cut) {
		discard;
	}
	// Darker down in the meadow, where the light hardly comes.
	vec3 lit = colour.rgb * mix(0.5, 1.1, along);
	ALBEDO = mix(lit, sea, veil);
	ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
	float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
	// (Gone, it must not hide what lies behind.)
	if (there < 0.01) {
		discard;
	}
	ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
