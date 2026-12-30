shader_type spatial;
// A snorkeller or a scuba diver (Divers): each part in the colours of its
// vertices as made (the pack has one material, coloured per vertex), lit
// softly by the sun and, under the water, by the caustics, and drawn over the
// water (which would hide what is under it) veiled by the sea above it, as
// the octopus is. Above the water (a snorkeller's back, a child's head) it is
// lit as on land, by the light of the time of day.
render_mode blend_mix, depth_draw_always, cull_back, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform vec4 colour : source_color = vec4(1.0);
// Towards the sun or the moon (WeatherView).
global uniform vec3 to_sun;

varying vec3 world_position;
varying vec3 world_normal;
varying vec3 tint;

void vertex() {
	VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tint = COLOR.rgb;
}

void fragment() {
	vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth = max(-world_position.y, 0.0);
	vec3 base = colour.rgb * tint;
	float sun = max(dot(world_normal, normalize(to_sun)), 0.0);
	base *= 0.55 + 0.45 * sun;
	if (depth > 0.0) {
		vec2 q = world_position.xz * 1.3;
		float c = abs(sin(q.x + sin(q.y * 1.3 + TIME) * 0.8) * sin(q.y + sin(q.x * 1.1 - TIME * 0.8) * 0.8));
		float caustics = pow(1.0 - c, 6.0) * max(world_normal.y, 0.0) * (1.0 - smoothstep(1.0, 12.0, depth));
		base += vec3(0.9, 1.0, 0.9) * caustics * 0.15;
		ALBEDO = under_water(base, under_at, CAMERA_POSITION_WORLD);
		float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
		// (Gone, it must not hide what lies behind.)
		if (there < 0.01) {
			discard;
		}
		ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
	} else {
		ALBEDO = base * scene_light;
		ALPHA = 1.0;
	}
}
