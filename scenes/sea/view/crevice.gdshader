shader_type spatial;
// A crevice on the rocky bottom: lit as sunken.gdshader lights what lies on
// the sea bed, but drawn over the water, which would hide it, and veiled by
// the sea above it instead (as the lobsters and the sea fans are).
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 sea : source_color = vec3(0.1, 0.5, 0.58);
// The veil of the sea: this much at the surface, more by this much a metre.
uniform float veil = 0.25;
uniform float veil_per_metre = 0.06;
uniform vec3 to_sun = vec3(0.4, 0.8, 0.45);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
	float depth = max(-world_position.y, 0.0);
	vec3 ground = texture(atlas, UV, under_blur).rgb;
	ground *= 0.55 + 0.45 * max(dot(world_normal, normalize(to_sun)), 0.0);
	vec2 q = world_position.xz * 0.45;
	float t = TIME;
	float c = abs(sin(q.x + sin(q.y * 1.3 + t) * 0.8) * sin(q.y + sin(q.x * 1.1 - t * 0.8) * 0.8));
	float caustics = pow(1.0 - c, 6.0) * max(world_normal.y, 0.0);
	vec3 lit = ground + vec3(0.9, 1.0, 0.9) * caustics * 0.15;
	ALBEDO = mix(lit, sea, clamp(veil + depth * veil_per_metre, 0.0, 0.8));
	ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
	float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
	// (Gone, it must not hide what lies behind.)
	if (there < 0.01) {
		discard;
	}
	ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
