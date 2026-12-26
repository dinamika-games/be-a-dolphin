shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

// The trees and the shrubs of the islands far from the camera, each as a
// picture of its model (assets/models/tree_impostors.png, baked by
// dev/rig/bake_impostors.gd, lit as by the summer sun): one quad a tree,
// turned to face the camera about the upright. Nearer than `near` the tree is
// drawn as its model (tree.gdshader), and the quad is folded away.
//
// The quad is a unit wide, from -0.5 to 0.5, and a unit tall from 0 up; the
// transform of each tree stretches it to the picture's size. The custom data
// of each tree gives the column of its kind in the pictures (red) and how far
// its picture is off its trunk, sideways (green, in units of its width).

uniform sampler2D pictures : source_color, filter_linear_mipmap, repeat_disable;
uniform float columns = 4.0;
uniform float alpha_cut = 0.5;
uniform float near = 70.0;

varying float column;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec2 away = origin.xz - CAMERA_POSITION_WORLD.xz;
	column = INSTANCE_CUSTOM.r;
	if (dot(away, away) <= near * near) {
		// Outside the screen: nothing is drawn.
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		float wide = length(MODEL_MATRIX[0].xyz);
		float tall = length(MODEL_MATRIX[1].xyz);
		vec2 facing = normalize(-away);
		vec3 right = vec3(facing.y, 0.0, -facing.x);
		vec3 world = origin + right * (VERTEX.x + INSTANCE_CUSTOM.g) * wide + vec3(0.0, VERTEX.y * tall, 0.0);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	}
}

void fragment() {
	vec4 texel = texture(pictures, vec2((UV.x + column) / columns, UV.y));
	if (texel.a < alpha_cut) {
		discard;
	}
	ALBEDO = texel.rgb * scene_light;
}
