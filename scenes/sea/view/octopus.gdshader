shader_type spatial;
// An octopus on the sea floor (OctopusMotion): each part in the colour and
// texture it was made with, lit softly from the sun and by the caustics, and
// drawn over the water (which would hide it) veiled by the sea above it, as
// the lobsters and the crevices are. It goes pale (to the grey of the rock)
// when it hides.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform bool textured = false;
uniform vec4 colour : source_color = vec4(1.0);
uniform vec3 sea : source_color = vec3(0.1, 0.5, 0.58);
uniform vec3 rock : source_color = vec3(0.52, 0.5, 0.46);
// The veil of the sea: this much at the surface, more by this much a metre.
uniform float veil = 0.2;
uniform float veil_per_metre = 0.06;
uniform vec3 to_sun = vec3(0.4, 0.8, 0.45);
instance uniform float pale = 0.0;

#include "res://scenes/sea/view/under_water.gdshaderinc"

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
	vec3 base = colour.rgb;
	if (textured) {
		base *= texture(atlas, UV, under_blur).rgb;
	}
	base = mix(base, rock * (0.85 + 0.3 * base.g), pale * 0.85);
	base *= 0.6 + 0.4 * max(dot(world_normal, normalize(to_sun)), 0.0);
	vec2 q = world_position.xz * 1.3;
	float c = abs(sin(q.x + sin(q.y * 1.3 + TIME) * 0.8) * sin(q.y + sin(q.x * 1.1 - TIME * 0.8) * 0.8));
	float caustics = pow(1.0 - c, 6.0) * max(world_normal.y, 0.0);
	vec3 lit = base + vec3(0.9, 1.0, 0.9) * caustics * 0.12;
	ALBEDO = mix(lit, sea, clamp(veil + depth * veil_per_metre, 0.0, 0.8));
	ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
	float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
	// (Gone, it must not hide what lies behind.)
	if (there < 0.01) {
		discard;
	}
	ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
