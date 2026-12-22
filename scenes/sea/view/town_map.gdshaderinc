// The map of the towns seen from above (Towns.ground_map): one atlas, each
// town in its own rectangle; red where a house stands, green as tall as it is
// (of Towns.MAP_HEIGHT). Its mipmaps are the blur: read a few levels down, it
// says how near and how crowded the houses are.

uniform sampler2D town_map : filter_linear_mipmap, repeat_disable;
// The height of the ground around the houses (world metres), in the same
// atlas.
uniform sampler2D town_ground : filter_linear, repeat_disable;
uniform int town_count = 0;
// Each town's rectangle in the world (min x, min z, max x, max z) and where it
// is in the atlas (offset, size).
uniform vec4 town_rect[8];
uniform vec4 town_uv[8];

// Where a point of the world's plane (x, z) is in the atlas, or -1 outside
// the towns.
vec2 town_place(vec2 xz) {
	for (int k = 0; k < town_count; k++) {
		vec4 rect = town_rect[k];
		if (xz.x > rect.x && xz.y > rect.y && xz.x < rect.z && xz.y < rect.w) {
			vec2 inside = (xz - rect.xy) / (rect.zw - rect.xy);
			return town_uv[k].xy + inside * town_uv[k].zw;
		}
	}
	return vec2(-1.0);
}

// The map at a place in the atlas (town_place), this many mipmap levels down
// (each level doubles the blur from 1 m); zero outside the towns.
vec2 town_at(vec2 place, float level) {
	return place.x < 0.0 ? vec2(0.0) : textureLod(town_map, place, level).rg;
}

// How high the ground is at a place in the atlas (town_place), or the given
// height outside the towns.
float town_ground_at(vec2 place, float otherwise) {
	return place.x < 0.0 ? otherwise : textureLod(town_ground, place, 0.0).r;
}
