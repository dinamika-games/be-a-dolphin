shader_type spatial;
// The rock of the arches below the water (RockArchViews), drawn a second time
// over the water (render_priority 1), as the life of the sea bed is: under
// the half see-through surface of the sea alone the stone showed as a pale
// sheet of glass. Here it stays stone, its grain and its pits, greener and
// darker the deeper it goes, with the light of the waves playing on it and
// the sea veiling it more and more, until its foot melts into the blue. Above
// the water nothing is drawn (rock.gdshader has drawn it).
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform sampler2D stone_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler3D noise_volume : filter_linear, repeat_enable;
uniform float stone_size = 3.0;
// The stone under the water: greener and darker; algae on it in tufts.
uniform vec3 tint = vec3(0.55, 0.68, 0.6);
uniform vec3 algae : source_color = vec3(0.2, 0.3, 0.14);
// The colour of the sea that veils it (as the sea bed's life: seagrass.gd).
uniform vec3 sea : source_color = vec3(0.08, 0.45, 0.56);
uniform vec3 light = vec3(0.3, 1.0, 0.2);

varying vec3 world_position;
varying vec3 world_normal;

float noise(vec3 x) {
	return texture(noise_volume, x * 0.125).r;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = world_position;
	// Just below the swell of the surface (water.gdshader moves it ±0.16 m).
	float depth = -p.y - 0.1;
	if (depth < 0.0) {
		discard;
	}
	vec3 n = normalize(world_normal);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float blur = under_water_blur(p, CAMERA_POSITION_WORLD);
	vec3 stone = texture(stone_colour, p.zy / stone_size, blur).rgb * w.x
		+ texture(stone_colour, p.xz / stone_size, blur).rgb * w.y
		+ texture(stone_colour, p.xy / stone_size, blur).rgb * w.z;
	float tufts = smoothstep(0.42, 0.62, noise(p * 1.6 + 5.0)) * smoothstep(-0.3, 0.5, n.y);
	vec3 colour = mix(stone * tint, algae * (0.8 + 0.5 * noise(p * 4.0)), tufts * 0.75);
	// Lit from above, through the water; the faces turned down in the shade.
	colour *= 0.35 + 0.8 * max(dot(n, normalize(light)), 0.0);
	// Its pits and hollows darker: the grain shows through the water.
	colour *= 0.7 + 0.6 * smoothstep(0.3, 0.7, noise(p * 3.0));
	vec2 c = p.xz * 0.9 + vec2(TIME * 0.25, TIME * 0.18);
	float caustic = pow(1.0 - abs(noise(vec3(c, TIME * 0.3)) * 2.0 - 1.0), 6.0);
	colour += vec3(0.4, 0.55, 0.5) * caustic * max(n.y, 0.0) * (1.0 - smoothstep(0.5, 4.0, depth)) * 0.6;
	colour = under_water(colour, p, CAMERA_POSITION_WORLD);
	// The sea in front of it: a little just below the surface, all of it at
	// the foot of a leg 4–5 m down.
	float veil = mix(0.0, 0.55, smoothstep(0.5, 5.0, depth));
	ALBEDO = mix(colour, sea, veil);
	// It comes out of the surface softly, and its edges thin out in the water.
	// Its foot fades into the water rather than ending on a line.
	ALPHA = smoothstep(0.0, 0.15, depth) * (1.0 - smoothstep(2.0, 6.0, depth)) * under_water_edge(NORMAL, VIEW, p);
}
