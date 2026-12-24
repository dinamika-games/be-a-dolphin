shader_type spatial;
// Cheap on purpose: it covers most of the screen, under the water. Unshaded,
// with the sun of the morning in its colour, and no shadows.
render_mode unshaded;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

// The sea bed (DESIGN.md, sections 2 and 15): sand in the shallows, patches
// of Posidonia seagrass and rock, darker with depth, the sand rippled, with
// the light patterns of the waves (caustics) on it. Its height comes from the
// distance to the coast.

uniform sampler2D distances : filter_linear, repeat_disable;
uniform vec2 half_size = vec2(2324.0, 3618.0);
uniform float coast_depth = 1.5;
uniform float open_depth = 40.0;
uniform float shelf = 260.0;
uniform vec4 sand : source_color = vec4(0.7, 0.64, 0.48, 1.0);
uniform vec4 grass : source_color = vec4(0.22, 0.42, 0.25, 1.0);
uniform vec4 rock : source_color = vec4(0.55, 0.53, 0.48, 1.0);
uniform vec4 abyss : source_color = vec4(0.04, 0.16, 0.3, 1.0);
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform float light = 0.9;
// The ripples of the sand (the normal map of assets/models/sand_ripples.glb),
// lit by the sun: a tile of them this many metres wide.
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
uniform float ripple_tile = 8.0;
// Towards the sun or the moon, and how much daylight there is (WeatherView).
global uniform vec3 to_sun;
global uniform float daylight;

varying vec3 world_position;
varying float depth;

float dist_at(vec2 xz) {
	vec2 uv = vec2((xz.x + half_size.x) / (2.0 * half_size.x), (xz.y + half_size.y) / (2.0 * half_size.y));
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 2000.0;
	}
	return texture(distances, uv).r;
}

// The noise, from the seamless texture: 0..1, about one blob per 32 metres at a scale of 1.
float noise(vec2 p) {
	return textureLod(noise_map, p * 0.03, 0.0).r;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = max(dist_at(world_position.xz), 0.0);
	depth = mix(coast_depth, open_depth, smoothstep(0.0, shelf, d));
	depth += (noise(world_position.xz * 0.05) - 0.5) * 2.0 * smoothstep(0.0, 30.0, d);
	VERTEX.y = -depth;
	world_position.y = -depth;
}

void fragment() {
	vec2 p = world_position.xz;
	float patches = texture(noise_map, p * 0.0009).r * 0.6 + texture(noise_map, p * 0.0033).r * 0.4;
	vec3 ground = sand.rgb;
	// Seagrass between 3 and 25 m, rock near the coast.
	float meadow = smoothstep(0.5, 0.62, patches) * smoothstep(2.5, 4.0, depth) * (1.0 - smoothstep(18.0, 25.0, depth));
	ground = mix(ground, grass.rgb * (0.8 + 0.4 * texture(noise_map, p * 0.05).r), meadow);
	float rocky = (1.0 - smoothstep(2.0, 4.0, depth)) * smoothstep(0.4, 0.6, texture(noise_map, p * 0.006).r);
	ground = mix(ground, rock.rgb, rocky);
	float speckle = texture(noise_map, p * 0.07).r;
	ground *= 0.85 + 0.3 * speckle;
	// The ripples on the sand, plain in the deep, where the light is dim.
	vec2 slope = texture(ripples, p / ripple_tile).rg * 2.0 - 1.0;
	float sun = dot(vec3(slope.x, 0.0, slope.y), normalize(to_sun));
	float sandy = (1.0 - meadow) * (1.0 - rocky) * (1.0 - smoothstep(4.0, 20.0, depth));
	// (Stronger here, weaker there, so that the tiles do not show.)
	sandy *= smoothstep(0.2, 0.7, texture(noise_map, p * 0.011).r);
	ground *= 1.0 + clamp(sun * 1.1, -0.25, 0.25) * sandy;

	// The caustics: a net of light that moves with the waves.
	float t = TIME;
	vec2 q = p * 0.45;
	float c = abs(sin(q.x + sin(q.y * 1.3 + t) * 0.8) * sin(q.y + sin(q.x * 1.1 - t * 0.8) * 0.8));
	float caustics = pow(1.0 - c, 6.0) * (1.0 - smoothstep(2.0, 18.0, depth)) * daylight;

	// Darker and bluer with depth.
	vec3 colour = mix(ground, abyss.rgb, smoothstep(2.0, 35.0, depth));
	ALBEDO = (colour * light + vec3(0.9, 1.0, 0.9) * caustics * 0.18) * scene_light;
}
