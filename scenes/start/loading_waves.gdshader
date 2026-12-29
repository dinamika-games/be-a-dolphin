shader_type canvas_item;

// The sea of the loading screen (LoadingCover), over the whole screen: the sky
// light above, the surface of layered waves rolling sideways with foam on
// their crests, and below it the water from light turquoise to deep blue with
// the shimmer of the sun (caustics) and soft shafts of light. Moved by
// `flow`, a clock in seconds which a long frame moves on only a little.

// Where the surface is, from the top (0) to the bottom (1) of the screen.
uniform float surface = 0.5185;
uniform float flow = 0.0;
uniform vec4 sky_top : source_color = vec4(0.62, 0.86, 0.95, 1.0);
uniform vec4 sky_low : source_color = vec4(0.86, 0.95, 0.97, 1.0);
uniform vec4 shallow : source_color = vec4(0.27, 0.74, 0.82, 1.0);
uniform vec4 deep : source_color = vec4(0.03, 0.2, 0.36, 1.0);

// The height of the surface at x (in screen heights), up being positive: three
// bands of sine waves of different lengths and speeds, sharpened at the crests.
float wave(float x, float t) {
	float h = 0.0;
	h += 0.012 * sin(x * 7.0 - t * 1.1);
	h += 0.007 * sin(x * 13.0 + t * 1.7 + 1.3);
	h += 0.004 * sin(x * 29.0 - t * 2.6 + 0.4);
	// Peaked crests, flat troughs (a little like Gerstner waves).
	float s = 0.5 + 0.5 * sin(x * 9.0 - t * 1.4 + 2.0);
	h += 0.01 * pow(s, 3.0);
	return h;
}

float caustics(vec2 p, float t) {
	float c = 0.0;
	c += sin(p.x * 21.0 + sin(p.y * 17.0 + t * 1.3) * 1.6 + t);
	c += sin(p.y * 25.0 + sin(p.x * 19.0 - t * 1.1) * 1.4 - t * 0.8);
	c += sin((p.x + p.y) * 15.0 + t * 0.6);
	return pow(clamp(1.0 - abs(c) * 0.5, 0.0, 1.0), 6.0);
}

void fragment() {
	float aspect = 1.0 / SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y;
	vec2 uv = SCREEN_UV;
	float x = uv.x * aspect;
	float t = flow;
	float top = surface - wave(x, t);
	// A second, paler row of waves behind (the far side), slower.
	float far = surface - 0.018 - wave(x * 0.7 + 3.0, t * 0.6) * 0.6;
	vec3 colour;
	if (uv.y < far) {
		colour = mix(sky_top.rgb, sky_low.rgb, uv.y / far);
	} else if (uv.y < top) {
		colour = mix(shallow.rgb, sky_low.rgb, 0.45);
	} else {
		float depth = clamp((uv.y - top) / (1.0 - surface), 0.0, 1.0);
		colour = mix(shallow.rgb, deep.rgb, pow(depth, 0.8));
		// The sun's shimmer, strongest just under the surface.
		float shimmer = caustics(vec2(x, uv.y) * 2.0, t * 0.9);
		colour += vec3(0.9, 1.0, 1.0) * shimmer * 0.16 * pow(1.0 - depth, 2.0);
		// Slanted shafts of light, swaying.
		float sx = x + uv.y * 0.2;
		float shafts = pow(0.5 + 0.5 * sin(sx * 11.0 + t * 0.2), 6.0) * 0.6;
		shafts += pow(0.5 + 0.5 * sin(sx * 19.0 - t * 0.28 + 1.3), 8.0) * 0.4;
		colour += vec3(1.0, 1.0, 0.95) * shafts * 0.12 * pow(1.0 - depth, 1.5);
	}
	// Foam: a white line along the surface, thicker on the crests, and a
	// paler one along the far waves.
	float crest = clamp(wave(x, t) / 0.03, 0.0, 1.0);
	float line = 0.003 + 0.006 * crest;
	float foam = smoothstep(line, 0.0, abs(uv.y - top));
	foam += 0.5 * smoothstep(line, 0.0, abs(uv.y - top - 0.008)) * crest;
	colour = mix(colour, vec3(1.0), clamp(foam, 0.0, 1.0) * 0.92);
	colour = mix(colour, vec3(1.0), smoothstep(0.002, 0.0, abs(uv.y - far)) * 0.35);
	COLOR = vec4(colour, 1.0);
}
