shader_type spatial;
// A house or a landmark of the towns (Towns). Its atlas is a grid of 5 x 5
// swatches, one per material (the plasters, the stone, the roof, the shutters,
// the glass...): which swatch a pixel takes says what it is made of, and the
// detail comes from photographed textures laid on at the scale of the world
// (the plaster, the dressed limestone, the curved tiles of the roofs), with
// the grime of the weather: damp and dirt at the foot of the walls, streaks
// of rain, blotches, the shade under the eaves, stone quoins on the corners of
// some, a little difference from house to house.
// The plaster (white in the mask) is painted in the colour of the house, which
// comes with each instance of the multimesh (its alpha: how much; 0 keeps the
// atlas). An atlas painted as it is (`swatches` off: the kits of Istria,
// Dalmatia and Korčula) keeps its own colours, the plaster of its mask painted;
// only the weather and the shade are laid on it.

#include "res://scenes/sea/view/town_map.gdshaderinc"

// The time of day (WeatherView): the warm light the sunlit ground throws back
// up fades with the daylight; at night the windows light up, some of them,
// in warm colours (`light_gain` makes up for the low exposure of the night).
global uniform float daylight;
global uniform float night;
global uniform float light_gain;

// The light of a window at night: lit or dark by its own chance, warm or a
// little cooler. `cell` names the window (its place on the wall).
vec3 window_light(vec2 cell, float seed) {
	float chance = fract(sin(dot(cell + seed * 17.0, vec2(41.3, 289.1))) * 15731.743);
	if (chance > 0.55) {
		return vec3(0.0);
	}
	vec3 warm = mix(vec3(1.0, 0.62, 0.28), vec3(1.0, 0.85, 0.6), fract(chance * 7.3));
	return warm * (0.5 + chance) * night * light_gain;
}

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D plaster : hint_default_black, filter_linear_mipmap, repeat_disable;
// Whether the atlas is the grid of swatches (or painted as it is).
uniform bool swatches = true;
// The textures of the detail, their mean colour, and how many metres of a
// wall or a roof each covers.
uniform sampler2D plaster_detail : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_detail : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D roof_detail : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 plaster_mean = vec3(0.66, 0.55, 0.46);
uniform vec3 stone_mean = vec3(0.39, 0.31, 0.24);
uniform vec3 roof_mean = vec3(0.29, 0.09, 0.03);
uniform vec2 plaster_size = vec2(2.5);
uniform vec2 stone_size = vec2(2.2);
uniform vec2 roof_size = vec2(5.2, 2.3);
// The box of the model (its own metres), for the quoins on its corners, and
// how high its roof comes down (Towns._eave), for the shade under it.
uniform vec3 low = vec3(-4.0, -0.5, -4.0);
uniform vec3 high = vec3(4.0, 10.0, 4.0);
uniform float eave = 100.0;
// Beyond this far (metres), a house is drawn with its colours alone.
uniform float far_from = 150.0;
// The share of the houses with stone quoins on their corners.
uniform float quoined = 0.45;
uniform vec3 quoin_colour = vec3(0.84, 0.74, 0.58);
// How light the plaster of the atlases is on the whole.
uniform float plaster_light = 0.62;
// How much of the colour of the plaster is kept (the rest is its grey): the
// lime paints of the islands are faded by the sun and the salt, a little.
uniform float saturation = 0.72;
// The atlases are lighter than the scans of the land: the lighter a colour,
// the more it is toned down, so that it does not glare white in the sun.
uniform float highlight = 0.5;

varying vec4 paint;
varying vec3 local;
varying vec3 local_normal;
varying float seed;
varying vec3 world_at;

void vertex() {
	paint = COLOR;
	local = VERTEX;
	local_normal = NORMAL;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 origin = MODEL_MATRIX[3].xz;
	seed = fract(sin(dot(origin, vec2(12.9898, 78.233))) * 43758.5453);
}

// A texel of a detail against the texture's mean: its lightness, and a little
// of its own colour (all of it would turn grey stones blue on warm walls).
vec3 toned(vec3 seen, vec3 mean) {
	float light = dot(seen, LUMA) / dot(mean, LUMA);
	return light * mix(vec3(1.0), seen / max(mean * light, vec3(0.01)), 0.2);
}

// 1 below a height, 0 above it, with a sharp but smooth edge.
float up_low(float y, float top) {
	return 1.0 - smoothstep(top - 0.015, top + 0.015, y);
}

void fragment() {
	vec3 made = texture(atlas, UV).rgb;
	float cell = floor(float(textureSize(atlas, 0).x) / 5.0);
	vec2 at = min(floor(UV * float(textureSize(atlas, 0).x) / cell), vec2(4.0));
	int kind = int(at.x + at.y * 5.0);
	if (!swatches) {
		// The plaster, or what the atlas paints (none of the kinds below).
		kind = texture(plaster, UV).r > 0.5 ? 0 : 99;
	}

	// Far off, where its detail would be a pixel or less, a house keeps only
	// its colours (a weak card pays for every lookup of every pixel).
	if (length(world_at - CAMERA_POSITION_WORLD) > far_from) {
		vec3 seen = made;
		if (kind <= 7) {
			float mask = texture(plaster, UV).r * paint.a;
			vec3 painted = paint.rgb * clamp(dot(made, LUMA) / plaster_light, 0.7, 1.1);
			seen = mix(made, painted, mask);
			seen = mix(vec3(dot(seen, LUMA)), seen, saturation) * vec3(1.0, 0.98, 0.94) * 0.95;
		} else if (kind == 10) {
			seen = roof_mean * mix(0.85, 1.08, seed);
		} else if (kind == 13) {
			seen = vec3(0.08, 0.1, 0.11);
		}
		seen *= mix(0.93, 1.04, fract(seed * 13.7));
		ALBEDO = seen / (1.0 + highlight * dot(seen, LUMA));
		EMISSION = ALBEDO * vec3(0.16, 0.11, 0.06) * 0.5 * daylight;
		if (kind == 13 && night > 0.0) {
			EMISSION += window_light(floor(world_at.xz / 1.4) + floor(world_at.y / 2.8), seed);
		}
		ROUGHNESS = 0.9;
		SPECULAR = 0.3;
	} else {

	// Where on its wall or its roof, in metres.
	vec3 n = normalize(local_normal);
	vec2 wall = abs(n.x) > abs(n.z)
		? vec2(local.z * (n.x < 0.0 ? -1.0 : 1.0), local.y)
		: vec2(local.x * (n.z < 0.0 ? 1.0 : -1.0), local.y);
	vec2 slope = n.xz;
	vec2 on_roof = local.xz;
	if (length(slope) > 0.05) {
		vec2 down = normalize(slope);
		on_roof = vec2(dot(local.xz, vec2(-down.y, down.x)), -dot(local.xz, down) / max(n.y, 0.3));
	}
	vec2 shift = vec2(seed * 7.31, seed * 3.17);
	// How high above the ground where the wall meets it (Towns.ground_map):
	// a house on a slope is sunk deeper on its upper side.
	vec2 town = town_place(world_at.xz);
	float above = world_at.y - town_ground_at(town, world_at.y - local.y);
	// How far along the wall from the corner of the box.
	float along = abs(n.x) > abs(n.z)
		? min(local.z - low.z, high.z - local.z)
		: min(local.x - low.x, high.x - local.x);
	// Each detail is looked up only where it is used (a weak card pays for
	// every lookup of every pixel), with the slopes of its place taken here,
	// outside the branches, where they are sound.
	vec2 wall_dx = dFdx(wall);
	vec2 wall_dy = dFdy(wall);
	vec2 roof_dx = dFdx(on_roof);
	vec2 roof_dy = dFdy(on_roof);
	vec2 uv_dx = dFdx(UV);
	vec2 uv_dy = dFdy(UV);
	float blotch = dot(texture(plaster_detail, wall / (plaster_size * 5.0) + shift.yx).rgb, LUMA);
	float rain = dot(texture(plaster_detail, vec2(wall.x / plaster_size.x * 1.7, wall.y * 0.05) + shift).rgb, LUMA);

	vec3 colour = made;
	vec3 glow = vec3(0.0);
	float rough = 0.9;
	float specular = 0.3;
	bool weathers = true;
	if (kind <= 7) {
		// The plaster: the colour of the house, the relief of the photograph.
		float mask = textureGrad(plaster, UV, uv_dx, uv_dy).r * paint.a;
		float light = dot(made, LUMA);
		vec3 painted = paint.rgb * clamp(light / plaster_light, 0.7, 1.1);
		colour = mix(made, painted, mask);
		colour = mix(vec3(dot(colour, LUMA)), colour, saturation) * vec3(1.0, 0.98, 0.94);
		vec3 plaster_seen = toned(textureGrad(plaster_detail, wall / plaster_size + shift, wall_dx / plaster_size, wall_dy / plaster_size).rgb, plaster_mean);
		colour *= mix(vec3(1.0), plaster_seen, 0.4);
		// Faded to a dusty white where the sun and the rain wear it most.
		float faded = smoothstep(0.45, 0.85, blotch) * 0.3;
		colour = mix(colour, vec3(dot(colour, LUMA) * 1.08), faded);
		// A plinth along the foot, painted darker or left in grey render, on
		// most of the houses, a finger proud of the wall (a lighter edge).
		float plinth_top = mix(0.45, 0.85, fract(seed * 3.3));
		if (fract(seed * 2.9) < 0.7 && up_low(above, plinth_top) > 0.0) {
			float grey = step(0.5, fract(seed * 7.7));
			vec3 render = mix(colour * 0.8, vec3(0.42, 0.4, 0.36) * mix(vec3(1.0), plaster_seen, 0.5), grey);
			colour = mix(colour, render, up_low(above, plinth_top));
			colour *= 1.0 + 0.12 * (smoothstep(plinth_top - 0.06, plinth_top - 0.02, above) - smoothstep(plinth_top - 0.02, plinth_top, above));
		}
		// Quoins of dressed stone up the corners, long and short by turns,
		// on some of the houses, below the eaves.
		if (fract(seed * 5.71) < quoined && along < 0.6 && local.y > 0.0 && local.y < eave) {
			float course = local.y / 0.3;
			float reach = mod(floor(course), 2.0) < 1.0 ? 0.52 : 0.34;
			float quoin = 1.0 - smoothstep(reach - 0.02, reach + 0.01, along);
			float joint = smoothstep(0.0, 0.06, fract(course)) * smoothstep(1.0, 0.94, fract(course));
			vec3 stone_seen = toned(textureGrad(stone_detail, wall / stone_size + shift, wall_dx / stone_size, wall_dy / stone_size).rgb, stone_mean);
			vec3 stone = quoin_colour * mix(1.0, dot(stone_seen, LUMA), 0.6) * mix(0.75, 1.0, joint);
			colour = mix(colour, stone, quoin * 0.9);
		}
	} else if (kind == 8 || kind == 18 || kind == 22 || kind == 23) {
		// Dressed limestone: the stone, the paving, the terraces, the plinths.
		vec3 stone_seen = toned(textureGrad(stone_detail, wall / stone_size + shift, wall_dx / stone_size, wall_dy / stone_size).rgb, stone_mean);
		colour = made * mix(vec3(1.0), stone_seen, 0.9);
	} else if (kind == 9 || kind == 16) {
		// The smooth stone of the frames, the sills and the cornices.
		vec3 stone_seen = toned(textureGrad(stone_detail, wall / stone_size + shift, wall_dx / stone_size, wall_dy / stone_size).rgb, stone_mean);
		colour = made * mix(1.0, dot(stone_seen, LUMA), 0.4);
	} else if (kind == 10) {
		// The curved tiles of the roofs, a little sun-bleached or darker
		// from house to house, with lichen.
		vec3 roof_seen = textureGrad(roof_detail, on_roof / roof_size + shift, roof_dx / roof_size, roof_dy / roof_size).rgb / roof_mean;
		colour = roof_mean * roof_seen * mix(0.85, 1.08, seed);
		colour = mix(colour, colour * vec3(0.78, 0.8, 0.72), smoothstep(0.55, 0.9, blotch) * 0.6);
		weathers = false;
	} else if (kind == 13) {
		// The glass: dark, smooth, the sky in it.
		// (Its reflection drawn here: the sky is not reflected by the light
		// of the scene.)
		float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		colour = mix(vec3(0.05, 0.06, 0.065), vec3(0.32, 0.4, 0.46), 0.18 + 0.6 * glance);
		colour *= mix(0.8, 1.15, blotch);
		if (night > 0.0) {
			// Lit from within: the room behind, brighter in the middle of the pane.
			glow = window_light(floor(wall / vec2(1.4, 2.8)), seed);
		}
		rough = 0.15;
		specular = 0.6;
		weathers = false;
	} else if (kind == 11 || kind == 12 || kind == 20 || kind == 21) {
		// The painted wood of the shutters and the doors, faded.
		colour = mix(vec3(dot(made, LUMA)), made, 0.75) * mix(1.0, rain * 1.25, 0.4);
		vec3 plaster_seen = toned(textureGrad(plaster_detail, wall / plaster_size + shift, wall_dx / plaster_size, wall_dy / plaster_size).rgb, plaster_mean);
		colour *= mix(vec3(1.0), plaster_seen, 0.3);
		rough = 0.75;
	} else {
		vec3 plaster_seen = toned(textureGrad(plaster_detail, wall / plaster_size + shift, wall_dx / plaster_size, wall_dy / plaster_size).rgb, plaster_mean);
		colour = made * mix(1.0, dot(plaster_seen, LUMA), 0.3);
	}

	if (weathers) {
		float up = local.y;
		// Damp and dirt splashed up the foot of the wall.
		float foot = 1.0 - smoothstep(0.0, 1.0, above + (blotch - 0.5) * 0.6);
		colour = mix(colour, colour * vec3(0.66, 0.64, 0.58), foot);
		// Streaks of rain and large faded blotches.
		colour *= 1.0 - smoothstep(0.78, 0.95, rain) * 0.12;
		colour *= mix(0.9, 1.05, smoothstep(0.3, 0.9, blotch));
		// The shade of the eaves, darkest right under them.
		float under = smoothstep(eave - 1.2, eave - 0.05, up) * (1.0 - smoothstep(eave + 0.05, eave + 0.4, up));
		colour *= 1.0 - 0.55 * under * (1.0 - abs(n.y));
		// Whatever faces down sees the ground, not the sky.
		colour *= 1.0 - 0.3 * max(-n.y, 0.0);
		// Shaded low down where the houses stand close (Towns.ground_map):
		// the deeper into a narrow lane, and the taller its houses, the
		// higher up the wall.
		vec2 around = town_at(town, 3.0);
		float crowded = smoothstep(0.3, 0.75, around.r);
		float low_down = 1.0 - smoothstep(0.0, 2.0 + around.g * 10.0, above);
		colour *= 1.0 - 0.4 * crowded * low_down;
		AO = 1.0 - 0.5 * crowded * low_down;
	}
	// A little difference from house to house.
	colour *= mix(0.93, 1.04, fract(seed * 13.7));
	ALBEDO = colour / (1.0 + highlight * dot(colour, LUMA));
	// The light of the sky is one cold colour (Sea._build_environment); the
	// sunlit ground throws a warm light back up onto the walls, the more the
	// lower they are, which shows in their shade.
	if (weathers) {
		float bounce = mix(0.3, 1.0, 1.0 - smoothstep(0.0, 6.0, above)) * (1.0 - max(n.y, 0.0));
		EMISSION = ALBEDO * vec3(0.16, 0.11, 0.06) * bounce * daylight;
	}
	EMISSION += glow;
	ROUGHNESS = rough;
	SPECULAR = specular;
	}
}
