shader_type spatial;
render_mode cull_back;

#include "res://scenes/sea/view/under_water.gdshaderinc"

// The rock of the coasts (CoastRocks and the cliffs of Islands): pale karst
// limestone (a scanned texture, mapped from the three sides so that it never
// stretches, at two scales so that it never repeats, its relief from the
// scanned normals), pitted and layered, with orange lichen on the tops in the sun, the
// dark band of the spray just above the sea (as on the real rocks of the
// Adriatic), wet and shining below it, foam washing around it at the water
// line, and under the water algae with the light of the waves playing on it.
// All from the world position, so that no two rocks look alike. The fine
// relief and the pits fade with the distance, where they would only flicker.

uniform sampler2D stone_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// The texture covers this many metres, and the larger one this many.
uniform float stone_size = 3.0;
uniform float stone_large = 11.0;
uniform vec4 limestone : source_color = vec4(0.8, 0.78, 0.72, 1.0);
uniform vec4 warm : source_color = vec4(0.72, 0.62, 0.5, 1.0);
uniform vec4 grey : source_color = vec4(0.55, 0.55, 0.53, 1.0);
uniform vec4 spray_band : source_color = vec4(0.25, 0.25, 0.24, 1.0);
uniform vec4 algae : source_color = vec4(0.27, 0.32, 0.2, 1.0);
uniform vec4 lichen : source_color = vec4(0.86, 0.52, 0.16, 1.0);
uniform vec4 foam : source_color = vec4(0.94, 0.97, 0.98, 1.0);

varying vec3 world_position;
varying vec3 world_normal;

// Smooth noise of about a unit per cell, four octaves, looked up in a
// seamless volume (CoastRocks.noise_volume, 8 cells across) instead of
// computed: the hashes of a procedural noise cost too much, many times a pixel.
uniform sampler3D noise_volume : filter_linear, repeat_enable;

float noise(vec3 x) {
	return texture(noise_volume, x * 0.125).r;
}

float fbm(vec3 p) {
	return noise(p);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// How much each side's projection counts, for a normal.
vec3 sides(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / (w.x + w.y + w.z);
}

vec3 triplanar_colour(sampler2D image, vec3 p, vec3 w) {
	return texture(image, p.zy).rgb * w.x + texture(image, p.xz).rgb * w.y + texture(image, p.xy).rgb * w.z;
}

// The scanned normals from the three sides, onto the surface (the "whiteout"
// blend of Ben Golus' triplanar mapping).
vec3 triplanar_normal(sampler2D image, vec3 p, vec3 n, vec3 w) {
	vec3 x = texture(image, p.zy).xyz * 2.0 - 1.0;
	vec3 y = texture(image, p.xz).xyz * 2.0 - 1.0;
	vec3 z = texture(image, p.xy).xyz * 2.0 - 1.0;
	x = vec3(x.xy + n.zy, abs(x.z) * n.x);
	y = vec3(y.xy + n.xz, abs(y.z) * n.y);
	z = vec3(z.xy + n.xy, abs(z.z) * n.z);
	return normalize(x.zyx * w.x + y.xzy * w.y + z.xyz * w.z);
}

void fragment() {
	vec3 p = world_position;
	vec3 n = normalize(world_normal);
	// How many world metres a pixel spans here: the details smaller than a
	// few pixels fade out instead of flickering.
	float pixel = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.02, 0.08, pixel);
	float finer = 1.0 - smoothstep(0.006, 0.025, pixel);

	// The scanned limestone, near and large, mixed in patches; then warmer and
	// greyer patches over it.
	vec3 w = sides(n);
	float patches = fbm(p * 0.35);
	// (Each lookup only where it shows: a weak card pays for every lookup of
	// every pixel. Far off, the near scale is gone.)
	vec3 large = triplanar_colour(stone_colour, p / stone_large + 0.37, w);
	vec3 scanned = large;
	if (fine > 0.0) {
		vec3 near = triplanar_colour(stone_colour, p / stone_size, w);
		scanned = mix(near, large, 0.35 + 0.3 * smoothstep(0.3, 0.7, fbm(p * 0.13 + 3.0)));
		scanned = mix(large, scanned, fine);
	}
	vec3 stone = scanned * mix(vec3(1.0), warm.rgb / limestone.rgb, smoothstep(0.5, 0.75, patches) * 0.5);
	stone = mix(stone, stone * grey.rgb / limestone.rgb, smoothstep(0.5, 0.75, fbm(p * 0.9 + 7.0)) * 0.35);
	float layers = sin(p.y * 9.0 + fbm(p * 1.3) * 6.0);
	stone *= 0.92 + 0.08 * layers * fine;
	float pits = finer > 0.0 ? mix(0.5, fbm(p * 6.0), finer) : 0.5;
	stone *= 0.92 + 0.1 * smoothstep(0.25, 0.65, pits);
	// Darker in the hollows and on the sides turned down.
	stone *= 0.75 + 0.25 * smoothstep(-0.6, 0.6, n.y);
	// Orange lichen in spots on the tops, well above the spray.
	if (p.y > 1.2 && n.y > 0.3) {
		float spots = smoothstep(0.62, 0.7, fbm(p * 2.3 + 11.0)) * smoothstep(0.3, 0.8, n.y);
		spots *= smoothstep(1.2, 2.2, p.y);
		stone = mix(stone, lichen.rgb * (0.8 + 0.3 * pits), spots * 0.8);
	}

	// The dark band of the spray, wavy, just above the water; wet below it.
	float wave = 0.0;
	if (abs(p.y) < 1.0) {
		wave = (fbm(vec3(p.x, 0.0, p.z) * 0.4) - 0.5) * 0.35;
	}
	float above = p.y - wave;
	float band = smoothstep(-0.05, 0.1, above) * (1.0 - smoothstep(0.25, 0.6, above));
	vec3 colour = stone;
	if (band > 0.0) {
		colour = mix(stone, spray_band.rgb * (0.8 + 0.4 * pits), band * 0.55 * smoothstep(0.3, 0.6, fbm(p * 1.7)));
	}
	float wet = 1.0 - smoothstep(-0.25, 0.35, above);
	colour = mix(colour, colour * 0.62, wet);

	// Under the water, the algae, and the light of the waves on them.
	float under = smoothstep(-0.2, -1.2, p.y);
	colour = mix(colour, algae.rgb * (0.7 + 0.6 * patches), under);
	if (under > 0.0 && p.y > -4.0) {
		vec2 c = p.xz * 0.9 + vec2(TIME * 0.25, TIME * 0.18);
		float caustic = pow(1.0 - abs(noise(vec3(c, TIME * 0.3)) * 2.0 - 1.0), 6.0);
		colour += vec3(0.5, 0.65, 0.6) * caustic * under * (1.0 - smoothstep(-1.0, -4.0, p.y)) * 0.5;
	}

	// Foam washing up and down around the rock at the water line.
	float swell = sin(TIME * 1.3 + p.x * 0.35 + p.z * 0.27) * 0.12;
	float line = abs(p.y - swell);
	float foamy = 0.0;
	if (line < 0.22) {
		float froth = smoothstep(0.42, 0.62, noise(vec3(p.xz * 2.5, TIME * 0.6)) + noise(vec3(p.xz * 7.0, TIME)) * 0.25);
		foamy = (1.0 - smoothstep(0.0, 0.22, line)) * froth;
		colour = mix(colour, foam.rgb, foamy * mix(0.35, 0.85, fine));
	}

	// The relief of the scan, both scales.
	vec3 far_relief = triplanar_normal(stone_normal, p / stone_large + 0.37, n, w);
	vec3 bumped = far_relief;
	if (fine > 0.0) {
		vec3 near_relief = triplanar_normal(stone_normal, p / stone_size, n, w);
		bumped = normalize(mix(far_relief, near_relief, (0.5 + 0.3 * fine) * fine));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	ALBEDO = under_water(colour, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	// The light of the open sky on the faces turned from the sun, so that a
	// high cliff in its own shade stays pale limestone, not a dark wall.
	EMISSION = colour * 0.45 * (1.0 - under) * (1.0 - max(n.y, 0.0));
	// Wet stone shines; dry stone is rough.
	ROUGHNESS = mix(0.9, 0.28, wet * (1.0 - under)) * (1.0 - foamy * 0.3);
	SPECULAR = mix(0.2, 0.5, wet);
}
