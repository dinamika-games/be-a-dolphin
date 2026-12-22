shader_type spatial;
render_mode cull_back;

#include "res://scenes/sea/view/town_map.gdshaderinc"

// The islands (DESIGN.md, section 15), from scanned textures as terrain
// shaders do: dry stony ground, the green of the maquis and grass over it, and
// the pale karst limestone along the coast and on the steep slopes, blended by
// the slope, the height and the distance to the coast. The vertex colour
// carries the mix (r: rock, g: green, which also grows from 0 at the coast to
// 1 60 m inland), set by the island builder. The ground and the green are seen
// from above (planar); the limestone from the three sides, as on the rocks.
// Each texture is sampled at two scales, mixed in patches, so that it never
// repeats; the smaller one fades out with the distance, where it would only
// flicker.

uniform sampler2D ground_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D green_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// The textures cover this many metres, and the larger ones this many.
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float ground_size = 9.0;
uniform float ground_large = 37.0;
uniform float stone_size = 4.0;
// The scanned grass is a yellow meadow; the maquis of Lošinj is darker and
// bluer, so the green is tinted towards it in patches.
uniform vec4 maquis : source_color = vec4(0.2, 0.3, 0.14, 1.0);

varying vec3 world_position;
varying vec3 world_normal;

// Smooth noise in a seamless texture (one fetch instead of many hashes), five
// of its patches across.
float fbm(vec2 p) {
	return texture(noise_map, p * 0.2).r;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// The relief of a texture seen from above, onto the surface (the "whiteout"
// blend of Ben Golus).
vec3 from_above(vec3 relief, vec3 n) {
	vec3 y = vec3(relief.xy + n.xz, abs(relief.z) * n.y);
	return y.xzy;
}

vec3 unpack(vec4 texel) {
	return texel.xyz * 2.0 - 1.0;
}

void fragment() {
	vec3 p = world_position;
	vec3 n = normalize(world_normal);
	vec2 plan = p.xz;
	float pixel = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.03, 0.12, pixel);
	// Where the larger scale shows more than the near one.
	float far = clamp(0.3 + 0.4 * smoothstep(0.3, 0.7, fbm(plan * 0.011 + 4.0)) + 0.3 * (1.0 - fine), 0.0, 1.0);

	// The dry stony ground.
	vec2 g1 = plan / ground_size;
	vec2 g2 = plan / ground_large + 0.37;
	vec3 ground = mix(texture(ground_colour, g1).rgb, texture(ground_colour, g2).rgb, far);
	// The scan is of a browner earth than the grey karst of the islands.
	ground = mix(ground, vec3(dot(ground, vec3(0.3, 0.59, 0.11))) * vec3(1.02, 1.0, 0.95), 0.45);
	// The relief only at the near scale: from afar it hardly shows.
	vec3 ground_relief = unpack(texture(ground_normal, g1));

	// The green, other scales so that it doesn't line up with the ground.
	vec2 v1 = plan / (ground_size * 0.8) + 0.61;
	vec2 v2 = plan / (ground_large * 1.3) + 0.13;
	vec3 green_near = texture(green_colour, v1).rgb;
	vec3 green = mix(green_near, texture(green_colour, v2).rgb, far);
	vec3 green_relief = unpack(texture(green_normal, v1));
	float shade = dot(green, vec3(0.3, 0.59, 0.11));
	float bushes = smoothstep(0.35, 0.65, fbm(plan * 0.05 + 9.0));
	green = mix(green, maquis.rgb * shade * 2.6, 0.45 + 0.4 * bushes);

	// The towns (Towns.ground_map): the ground between the houses trodden
	// and dusty, darker and dirtier at the foot of their walls, and shaded
	// by them the more, the taller and the more crowded they stand.
	vec2 town = town_place(plan);
	vec2 by_wall = town_at(town, 1.0);
	vec2 around = town_at(town, 3.0);
	float trodden = smoothstep(0.02, 0.2, town_at(town, 5.0).r);

	// How steep, how green, how bare.
	float steep = 1.0 - smoothstep(0.55, 0.85, n.y);
	float greenness = clamp(COLOR.g * 1.4 + 0.08 + (fbm(plan * 0.03) - 0.5) * 0.9, 0.0, 1.0) * (1.0 - steep);
	// The grass doesn't end along a line but in tufts.
	float covered = smoothstep(0.35, 0.6, greenness + (green_near.g - 0.4) * 0.5);
	covered *= 1.0 - 0.8 * trodden;
	vec3 soil = mix(ground, green, covered);
	vec3 soil_relief = mix(ground_relief, green_relief, covered);

	// Bare limestone: along the shore (ragged at its inner edge, with tufts of
	// maquis on it), on the steep slopes and where the builder says so.
	float shore = 1.0 - smoothstep(0.1, 0.28, COLOR.g + (fbm(plan * 0.12) - 0.5) * 0.3);
	shore *= 1.0 - smoothstep(0.6, 0.72, fbm(plan * 0.4 + 2.0)) * 0.8;
	float bare = clamp(max(max(COLOR.r * (1.0 - smoothstep(1.0, 5.0, p.y)), steep), shore), 0.0, 1.0);
	vec3 colour = soil;
	vec3 relief_n = normalize(from_above(soil_relief, n));
	if (bare > 0.01) {
		vec3 w = pow(abs(n), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec3 s = p / stone_size;
		vec3 stone = texture(stone_colour, s.zy).rgb * w.x + texture(stone_colour, s.xz).rgb * w.y
				+ texture(stone_colour, s.xy).rgb * w.z;
		// Not as white as the cliffs: weathered and dusty on top.
		stone *= mix(vec3(0.92, 0.9, 0.86), ground / max(dot(ground, vec3(0.33)), 0.05) * 0.85, 0.3);
		vec3 x = unpack(texture(stone_normal, s.zy));
		vec3 y = unpack(texture(stone_normal, s.xz));
		vec3 z = unpack(texture(stone_normal, s.xy));
		x = vec3(x.xy + n.zy, abs(x.z) * n.x);
		y = vec3(y.xy + n.xz, abs(y.z) * n.y);
		z = vec3(z.xy + n.xy, abs(z.z) * n.z);
		vec3 stone_n = normalize(x.zyx * w.x + y.xzy * w.y + z.xyz * w.z);
		// The stone shows through the soil first where the soil is dark (in
		// the hollows of the scan), so the edge follows the texture.
		float edge = smoothstep(0.0, 1.0, bare + (0.35 - dot(soil, vec3(0.33))) * 0.8);
		colour = mix(soil, stone, edge);
		relief_n = normalize(mix(relief_n, stone_n, edge));
	}
	// The wet band just above the water, and the algae below it.
	colour = mix(colour * 0.62, colour, smoothstep(-0.2, 0.9, p.y));
	colour = mix(colour, vec3(0.24, 0.3, 0.22), smoothstep(-0.5, -4.0, p.y));
	// Trodden ground in the towns, pale with the dust of the limestone; and
	// the dirt and the shade at the foot of the houses.
	float dust = trodden * (1.0 - bare) * 0.55;
	colour = mix(colour, vec3(dot(colour, vec3(0.3, 0.59, 0.11))) * vec3(1.12, 1.06, 0.95), dust);
	float at_wall = smoothstep(0.04, 0.5, by_wall.r);
	colour = mix(colour, colour * vec3(0.5, 0.46, 0.4), at_wall);
	colour *= 1.0 - 0.3 * clamp(around.r * (0.6 + around.g * 1.5), 0.0, 1.0);
	AO = 1.0 - 0.6 * clamp(at_wall + around.r, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
	// Large patches lighter and darker, so that the hills aren't one colour.
	colour *= 0.86 + 0.28 * fbm(plan * 0.006 + 2.0);
	// The relief fades out with the distance.
	vec3 bumped = normalize(mix(n, relief_n, 0.35 + 0.65 * fine));
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	ALBEDO = colour;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}
