shader_type spatial;
// The small life of the sea bed (SeabedLife): the algae, the sea stars, the
// sea urchins and the sea cucumbers (assets/models/seabed/). The algae sway
// with the sea as the seagrass does (seagrass.gdshader, the same flow): each
// vertex goes with the flow by the square of how high up the plant it is,
// and as much lower, so that the plant hardly stretches; the animals do not.
// A soft light from above gives them their shape, and the sea above veils
// them.
//
// INSTANCE_CUSTOM.x: how much sea lies above (0..1, to veil it: it is drawn
// over the water, which would hide it). INSTANCE_CUSTOM.y: the depth
// (metres), the deeper, the less the waves move it. INSTANCE_CUSTOM.z: a
// number of its own (0..1), so that no two plants sway alike.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

#include "res://scenes/sea/view/sea_flow.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec3 sea : source_color = vec3(0.08, 0.45, 0.56);
uniform float alpha_cut = 0.3;
// A tint of the model's own colours.
uniform vec3 tint = vec3(1.0);
// The height of the model (in its own metres), and how far its top goes
// with the flow (a share of its height, at a flow of 1; 0: it does not sway).
uniform float height = 1.0;
uniform float sway = 0.0;
// Where the light comes from (the sun through the water).
uniform vec3 light = vec3(0.3, 1.0, 0.2);

varying float veil;
varying float along;
varying vec3 normal_in_world;

void vertex() {
	VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
	veil = INSTANCE_CUSTOM.x;
	along = clamp(VERTEX.y / height, 0.0, 1.0);
	normal_in_world = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (sway > 0.0) {
		float depth = INSTANCE_CUSTOM.y;
		vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		// Each frond a little on its own: by the plant, and by which side of
		// it the vertex is.
		float phase = INSTANCE_CUSTOM.z * 6.2832 + atan(VERTEX.z, VERTEX.x);
		vec2 flow = sea_flow(at, depth, phase, along, TIME);
		float size = length(MODEL_MATRIX[0].xyz);
		float reach = sway * height * size;
		vec2 push = flow * along * along * reach;
		vec3 moved = vec3(push.x, -dot(push, push) * 0.45 / max(reach, 0.01), push.y);
		// Into the model's own frame (turned and scaled alike on every side).
		VERTEX += transpose(mat3(MODEL_MATRIX)) * moved / (size * size);
	}
}

void fragment() {
	vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
	vec4 colour = texture(albedo_texture, UV, under_blur);
	if (colour.a < alpha_cut) {
		discard;
	}
	// The blades are seen from both sides: the side towards the eye.
	vec3 n = FRONT_FACING ? normal_in_world : -normal_in_world;
	float lit = 0.62 + 0.5 * max(dot(n, normalize(light)), 0.0);
	// Darker low down, where the light hardly comes.
	lit *= mix(0.8, 1.05, along);
	ALBEDO = mix(colour.rgb * tint * lit, sea, veil);
	ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
	float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
	// (Gone, it must not hide what lies behind.)
	if (there < 0.01) {
		discard;
	}
	ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
