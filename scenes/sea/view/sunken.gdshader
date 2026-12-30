shader_type spatial;
// Something lying on the sea bed (the Roman wreck): seen through the water
// as the bed around it is (sea_bed.gdshader), darker and bluer with depth and
// lit by the moving caustics, with a soft light from the sun to show its form.
render_mode unshaded, cull_disabled, shadows_disabled;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

#include "res://scenes/sea/view/sea_fog.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec4 abyss : source_color = vec4(0.04, 0.16, 0.3, 1.0);
uniform float light = 0.9;
uniform vec3 to_sun = vec3(0.4, 0.8, 0.45);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (sea_fog_gone(world_position, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
		discard;
	}
	float depth = max(-world_position.y, 0.0);
	vec3 ground = texture(atlas, UV).rgb;
	ground *= 0.55 + 0.45 * max(dot(world_normal, normalize(to_sun)), 0.0);
	vec2 q = world_position.xz * 0.45;
	float t = TIME;
	float c = abs(sin(q.x + sin(q.y * 1.3 + t) * 0.8) * sin(q.y + sin(q.x * 1.1 - t * 0.8) * 0.8));
	float caustics = pow(1.0 - c, 6.0) * (1.0 - smoothstep(2.0, 18.0, depth)) * max(world_normal.y, 0.0);
	vec3 colour = mix(ground, abyss.rgb, smoothstep(2.0, 35.0, depth));
	ALBEDO = (colour * light + vec3(0.9, 1.0, 0.9) * caustics * 0.18) * scene_light;
}
