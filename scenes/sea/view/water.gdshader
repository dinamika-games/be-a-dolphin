shader_type spatial;
// Cheap on purpose: it covers most of the screen. The waves are two scrolling
// samples of a noise normal map; it is unshaded, with the glitter of the sun
// and the light of the sky worked out here.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// The surface of the sea seen from above (DESIGN.md, section 15): clear
// turquoise over the sand of the bays, deep blue in the open, foam along the
// coasts, small waves, the glitter of the sun; more see-through straight below
// and more of a mirror towards the horizon.

// The signed distance to the coast (metres, positive at sea) over the region.
uniform sampler2D distances : filter_linear, repeat_disable;
uniform vec2 half_size = vec2(2324.0, 3618.0);
uniform vec4 shallow : source_color = vec4(0.1, 0.6, 0.64, 1.0);
uniform vec4 middle : source_color = vec4(0.03, 0.38, 0.56, 1.0);
uniform vec4 deep : source_color = vec4(0.01, 0.16, 0.34, 1.0);
uniform vec4 foam_colour : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float time_scale = 1.0;
// Seamless noise, and the same as a normal map (made in sea.gd).
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float wave_strength = 0.12;
// Towards the sun (or the moon at night), in the world, and the colours of
// its light and of the sky: the time of day (WeatherView).
global uniform vec3 to_sun;
global uniform vec3 sun_colour;
global uniform vec3 sky_colour;
// The weather (WeatherView): the colour of the sea in it, the height of the
// long swell of the jugo (metres), the whitecaps of the bura (0 to 1), where
// the wind blows to (x, z of the world), and the night (0 to 1) with the gain
// that keeps its lights bright under the low exposure of the night.
global uniform vec3 sea_tint;
global uniform float swell;
global uniform float whitecaps;
global uniform vec2 wind;
global uniform float night;
global uniform float light_gain;
// Where Mira is, and how much the water clears round her (in the murk of
// the jugo and at night, so that the player always sees her).
global uniform vec3 mira_at;
global uniform float mira_clear;
// The long swell: its length (metres) and period (seconds).
uniform float swell_length = 90.0;
uniform float swell_period = 7.0;
// The glow of the plankton in the surf at night.
uniform vec3 plankton : source_color = vec3(0.3, 0.85, 1.0);
// Within this far of the coast (metres), the water thins out to the clear
// turquoise of the shallows, so that it does not lie on the rock like a
// sheet of jelly; round the legs of the arches it foams. (Not from the depth of what lies below:
// reading it costs the weak card 5 ms.)
uniform float clearing = 3.0;
// The rock arches (x, z of the middle, how far round it their legs reach)
// and their legs (x, z, radius at the water; a negative radius for none):
// two legs to an arch, in order.
uniform vec4 arches[4];
uniform vec4 arch_legs[8];

varying vec3 world_position;

float dist_at(vec2 xz) {
	vec2 uv = vec2((xz.x + half_size.x) / (2.0 * half_size.x), (xz.y + half_size.y) / (2.0 * half_size.y));
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 2000.0;
	}
	return texture(distances, uv).r;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * time_scale;
	// The swell, calmer by the coast, where the rocks and the land would
	// show the water rising and falling against them as one sheet.
	float calm = smoothstep(5.0, 40.0, dist_at(world_position.xz));
	VERTEX.y += (sin(world_position.x * 0.08 + t * 0.9) + sin(world_position.z * 0.06 + t * 0.7)) * 0.08 * calm;
	// The long swell of the jugo, rolling in downwind.
	if (swell > 0.0) {
		vec2 heading = normalize(wind + vec2(1e-4));
		float phase = dot(world_position.xz, heading) * 6.2832 / swell_length - t * 6.2832 / swell_period;
		VERTEX.y += sin(phase) * swell * calm;
	}
}

void fragment() {
	float t = TIME * time_scale;
	vec2 p = world_position.xz;
	float d = dist_at(p);

	// The normal of the small waves: two layers drifting across each other.
	vec2 n1 = texture(wave_map, p * 0.06 + vec2(t * 0.02, t * 0.011)).xy * 2.0 - 1.0;
	vec2 n2 = texture(wave_map, p * 0.17 - vec2(t * 0.03, -t * 0.024)).xy * 2.0 - 1.0;
	vec2 slope = (n1 + n2 * 0.6) * wave_strength * (1.0 + whitecaps * 0.6);
	// The long swell shades the sea in broad bands as it rolls (its slope
	// worked out here: the grid of the water is too coarse to show it).
	vec2 heading = normalize(wind + vec2(1e-4));
	if (swell > 0.0) {
		float k = 6.2832 / swell_length;
		float phase = dot(p, heading) * k - t * 6.2832 / swell_period;
		slope -= heading * cos(phase) * swell * k * 5.0 * smoothstep(5.0, 40.0, d);
	}
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 view = normalize(CAMERA_POSITION_WORLD - world_position);

	// The colour by the depth below.
	float shelf = smoothstep(0.0, 70.0, d);
	float open = smoothstep(60.0, 320.0, d);
	vec3 colour = mix(mix(shallow.rgb, middle.rgb, shelf), deep.rgb, open) * sea_tint;

	// How near the rock: the coast, or the legs of an arch (looked for only
	// round an arch).
	float edge = d;
	for (int a = 0; a < 4; a++) {
		if (arches[a].z > 0.0 && distance(p, arches[a].xy) < arches[a].z) {
			for (int k = a * 2; k < a * 2 + 2; k++) {
				edge = min(edge, distance(p, arch_legs[k].xy) - arch_legs[k].z);
			}
		}
	}
	// The water clears along the coast (round the legs it would show the sand
	// below as a halo).
	float thin = (1.0 - smoothstep(0.0, clearing, d)) * smoothstep(-1.0, 0.0, d);
	colour = mix(colour, shallow.rgb, thin * 0.5);

	// Foam along the coast, broken by the waves.
	// Only a narrow line of surf at the coast, not over the low land behind it.
	float surf = (1.0 - smoothstep(-0.5, 2.0, d)) * smoothstep(-4.0, -1.5, d);
	// (Each lookup only where it shows: the water covers the screen.)
	float foam = 0.0;
	if (surf > 0.0) {
		foam = surf * smoothstep(0.45, 0.75, texture(noise_map, p * 0.05 + vec2(t * 0.02, 0.0)).r + 0.2);
	}
	// A ring of foam round the legs of the arches, at the water line.
	if (edge < d) {
		float ring = 1.0 - smoothstep(0.0, 0.45, edge);
		float froth = texture(noise_map, p * 0.45 + vec2(t * 0.06, -t * 0.04)).r;
		foam = max(foam, ring * smoothstep(0.45, 0.65, froth + ring * 0.15) * 0.7);
	}
	// The bura: dark gusts racing over the water, small ragged crests drawn
	// out along the wind, and faint broken streaks of spray, out where the
	// sea is open.
	if (whitecaps > 0.0 && d > 6.0) {
		float out_there = smoothstep(6.0, 40.0, d) * whitecaps;
		vec2 across = vec2(-heading.y, heading.x);
		vec2 q = vec2(dot(p, heading), dot(p, across));
		float gust = texture(noise_map, p * 0.005 - heading * t * 0.015).r;
		colour *= 1.0 - 0.35 * out_there * smoothstep(0.45, 0.72, gust);
		// The crests: a few metres long, a metre or two wide, moving downwind,
		// more of them in the gusts; their edges broken by a finer noise.
		float crest = texture(noise_map, vec2(q.x * 0.09 - t * 0.12, q.y * 0.2)).r;
		float grain = texture(noise_map, p * 0.7 + vec2(t * 0.05, 0.0)).r;
		float caps = smoothstep(0.76, 0.84, crest + (gust - 0.5) * 0.3) * smoothstep(0.3, 0.6, grain);
		// The streaks: thin, wavering, a few tens of metres long.
		float warp = texture(noise_map, p * 0.02).r * 6.0;
		float streak = smoothstep(0.66, 0.8, texture(noise_map, vec2(q.x * 0.035 - t * 0.03, q.y * 0.45 + warp)).r);
		foam = max(foam, out_there * (caps * 0.7 + streak * 0.14 * smoothstep(0.4, 0.7, gust)));
	}
	foam = clamp(foam, 0.0, 0.85);

	// See-through straight below in the shallows, a mirror at a glancing view.
	float facing = clamp(dot(n, view), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 4.0);
	float clear = mix(0.55, 0.8, shelf);
	// Far off, the water is opaque, so nothing has to be drawn below it there.
	float far = smoothstep(250.0, 350.0, length(CAMERA_POSITION_WORLD.xz - world_position.xz));
	ALPHA = clamp(mix(clear, 1.0, max(fresnel, far)) * (1.0 - 0.6 * thin) + foam, 0.0, 1.0);
	if (mira_clear > 0.0) {
		float round_mira = 1.0 - smoothstep(1.5, 5.0, distance(p, mira_at.xz));
		ALPHA *= 1.0 - mira_clear * round_mira;
	}
	// The sky in the water towards the horizon, and the glitter of the sun.
	vec3 lit = mix(colour * (0.55 + 0.45 * max(dot(n, to_sun), 0.0)), sky_colour * 0.9, fresnel * 0.6);
	// Fine sparkles of the sun, not patches.
	float glitter = pow(max(dot(reflect(-to_sun, n), view), 0.0), 300.0);
	// Broken into grains by a fine noise drifting with the waves.
	if (glitter > 0.002) {
		float grains = smoothstep(0.62, 0.72, texture(noise_map, p * 0.9 + vec2(t * 0.15, -t * 0.1)).r);
		glitter = min(glitter * grains * 2.0, 1.2);
	} else {
		glitter = 0.0;
	}
	// At night the surf and the crests glow with the plankton they stir.
	vec3 froth = foam_colour.rgb * 0.95;
	if (night > 0.0 && foam > 0.0) {
		float sparks = smoothstep(0.55, 0.8, texture(noise_map, p * 0.6 + vec2(t * 0.2, -t * 0.13)).r);
		froth = mix(froth * 0.35, plankton * light_gain * (0.15 + 0.5 * sparks), night);
	}
	ALBEDO = mix(lit, froth, foam) + sun_colour * glitter * (1.0 - foam);
}
