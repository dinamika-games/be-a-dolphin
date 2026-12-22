shader_type spatial;
// A house or a landmark of the towns (Towns). Its atlas is a grid of 5 x 5
// swatches, one per material (the plasters, the stone, the roof, the shutters,
// the glass...): which swatch a pixel takes says what it is made of, and the
// detail comes from photographed textures laid on at the scale of the world
// (the plaster, the dressed limestone, the curved tiles of the roofs), with
// the grime of the weather: damp and dirt at the foot of the walls, streaks
// of rain, blotches, darker corners, a little difference from house to house.
// The plaster (white in the mask) is painted in the colour of the house, which
// comes with each instance of the multimesh (its alpha: how much; 0 keeps the
// atlas).

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D plaster : hint_default_black, filter_linear_mipmap, repeat_disable;
// The textures of the detail, their mean colour, and how many metres of a
// wall or a roof each covers.
uniform sampler2D plaster_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 plaster_mean = vec3(0.66, 0.55, 0.46);
uniform vec3 stone_mean = vec3(0.39, 0.31, 0.24);
uniform vec3 roof_mean = vec3(0.29, 0.09, 0.03);
uniform vec2 plaster_size = vec2(2.5);
uniform vec2 stone_size = vec2(2.2);
uniform vec2 roof_size = vec2(5.2, 2.3);
// The box of the model (its own metres), for the darker corners.
uniform vec3 low = vec3(-4.0, -0.5, -4.0);
uniform vec3 high = vec3(4.0, 10.0, 4.0);
// How light the plaster of the atlases is on the whole.
uniform float plaster_light = 0.62;
// How much of the colour of the plaster is kept (the rest is its grey): the
// lime paints of the islands are faded by the sun and the salt.
uniform float saturation = 0.5;
// The atlases are lighter than the scans of the land: the lighter a colour,
// the more it is toned down, so that it does not glare white in the sun.
uniform float highlight = 0.5;

varying vec4 paint;
varying vec3 local;
varying vec3 local_normal;
varying float seed;

void vertex() {
	paint = COLOR;
	local = VERTEX;
	local_normal = NORMAL;
	vec2 origin = MODEL_MATRIX[3].xz;
	seed = fract(sin(dot(origin, vec2(12.9898, 78.233))) * 43758.5453);
}

// A texel of a detail against the texture's mean: its lightness, and a little
// of its own colour (all of it would turn grey stones blue on warm walls).
vec3 toned(vec3 seen, vec3 mean) {
	float light = dot(seen, LUMA) / dot(mean, LUMA);
	return light * mix(vec3(1.0), seen / max(mean * light, vec3(0.01)), 0.2);
}

void fragment() {
	vec3 made = texture(atlas, UV).rgb;
	float cell = floor(float(textureSize(atlas, 0).x) / 5.0);
	vec2 at = min(floor(UV * float(textureSize(atlas, 0).x) / cell), vec2(4.0));
	int kind = int(at.x + at.y * 5.0);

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
	vec3 plaster_seen = toned(texture(plaster_detail, wall / plaster_size + shift).rgb, plaster_mean);
	vec3 stone_seen = toned(texture(stone_detail, wall / stone_size + shift).rgb, stone_mean);
	vec3 roof_seen = texture(roof_detail, on_roof / roof_size + shift).rgb / roof_mean;
	float blotch = dot(texture(plaster_detail, wall / (plaster_size * 5.0) + shift.yx).rgb, LUMA);
	float rain = dot(texture(plaster_detail, vec2(wall.x / plaster_size.x * 1.7, wall.y * 0.05) + shift).rgb, LUMA);
	float grain = dot(plaster_seen, LUMA);

	vec3 colour = made;
	float rough = 0.9;
	float specular = 0.3;
	bool weathers = true;
	if (kind <= 7) {
		// The plaster: the colour of the house, the relief of the photograph.
		float mask = texture(plaster, UV).r * paint.a;
		float light = dot(made, LUMA);
		vec3 painted = paint.rgb * clamp(light / plaster_light, 0.7, 1.1);
		colour = mix(made, painted, mask);
		colour = mix(vec3(dot(colour, LUMA)), colour, saturation) * vec3(1.0, 0.98, 0.94);
		colour *= mix(vec3(1.0), plaster_seen, 0.4);
		// Faded to a dusty white where the sun and the rain wear it most.
		float faded = smoothstep(0.45, 0.85, blotch) * 0.3;
		colour = mix(colour, vec3(dot(colour, LUMA) * 1.08), faded);
	} else if (kind == 8 || kind == 18 || kind == 22 || kind == 23) {
		// Dressed limestone: the stone, the paving, the terraces, the plinths.
		colour = made * mix(vec3(1.0), stone_seen, 0.9);
	} else if (kind == 9 || kind == 16) {
		// The smooth stone of the frames, the sills and the cornices.
		colour = made * mix(1.0, dot(stone_seen, LUMA), 0.4);
	} else if (kind == 10) {
		// The curved tiles of the roofs, a little sun-bleached or darker
		// from house to house, with lichen.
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
		rough = 0.15;
		specular = 0.6;
		weathers = false;
	} else if (kind == 11 || kind == 12 || kind == 20 || kind == 21) {
		// The painted wood of the shutters and the doors, faded.
		colour = mix(vec3(dot(made, LUMA)), made, 0.75) * mix(1.0, rain * 1.25, 0.4);
		colour *= mix(vec3(1.0), plaster_seen, 0.3);
		rough = 0.75;
	} else {
		colour = made * mix(1.0, grain, 0.3);
	}

	if (weathers) {
		float up = local.y;
		// Damp and dirt splashed up the foot of the wall.
		float foot = 1.0 - smoothstep(-0.5, 1.3, up + (blotch - 0.5) * 0.6);
		colour = mix(colour, colour * vec3(0.66, 0.64, 0.58), foot);
		// Streaks of rain and large faded blotches.
		colour *= 1.0 - smoothstep(0.78, 0.95, rain) * 0.12;
		colour *= mix(0.9, 1.05, smoothstep(0.3, 0.9, blotch));
		// Darker into the corners of the walls.
		float along = abs(n.x) > abs(n.z)
			? min(local.z - low.z, high.z - local.z)
			: min(local.x - low.x, high.x - local.x);
		colour *= mix(0.72, 1.0, smoothstep(0.0, 0.9, along));
	}
	// A little difference from house to house.
	colour *= mix(0.93, 1.04, fract(seed * 13.7));
	ALBEDO = colour / (1.0 + highlight * dot(colour, LUMA));
	ROUGHNESS = rough;
	SPECULAR = specular;
}
