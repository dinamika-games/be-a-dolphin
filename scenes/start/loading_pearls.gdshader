shader_type canvas_item;

// The row of pearls of the loading screen (LoadingCover): how much of the sea
// is made. Each is a glassy air bubble, wobbling a little: faint and clear
// while empty (a thin rim, a glint of the sun, the water seen through it a
// little lighter); full, it glows like a pearl, turquoise at the start of the
// row and golden at its end. The pearl being filled fills from below, its
// surface rippling and shimmering.

uniform float progress = 0.0;
// The clock of the water (LoadingCover), in seconds.
uniform float flow = 0.0;
uniform int count = 20;
uniform vec2 strip_size = vec2(1080.0, 90.0);
uniform float spacing = 52.0;
uniform float radius = 17.0;
uniform vec4 first : source_color = vec4(0.35, 0.95, 0.9, 1.0);
uniform vec4 last : source_color = vec4(1.0, 0.8, 0.3, 1.0);

// The glow of the full pearls around `p`: of this one and its neighbours, gone
// before the next but one and before the edge of the strip, so that no cut of
// a cell shows.
vec4 glow_at(vec2 p, float k, float margin) {
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (float j = k - 1.0; j <= k + 1.0; j += 1.0) {
		if (j < 0.0 || j > float(count - 1)) {
			continue;
		}
		vec2 centre = vec2(margin + spacing * (j + 0.5), strip_size.y * 0.5);
		centre.y += 2.5 * sin(flow * 1.8 + j * 0.7);
		float out_of = max(length(p - centre) - radius, 0.0);
		float fill = clamp(progress * float(count) - j, 0.0, 1.0);
		float glow = exp(-out_of / 6.0) * smoothstep(24.0, 6.0, out_of) * fill * 0.55;
		sum += mix(first.rgb, last.rgb, j / float(count - 1)) * glow;
		all += glow;
	}
	return vec4(all > 0.0 ? sum / all : first.rgb, min(all, 0.75));
}

void fragment() {
	vec2 p = UV * strip_size;
	float margin = (strip_size.x - spacing * float(count)) * 0.5;
	float k = clamp(floor((p.x - margin) / spacing), 0.0, float(count - 1));
	float t = flow;
	vec2 centre = vec2(margin + spacing * (k + 0.5), strip_size.y * 0.5);
	centre.y += 2.5 * sin(t * 1.8 + k * 0.7);
	// The wobble of a bubble: a little wider, then a little taller.
	float squash = 0.04 * sin(t * 4.0 + k * 1.3);
	vec2 v = (p - centre) / vec2(1.0 + squash, 1.0 - squash);
	float r = radius;
	float d = length(v);
	float fill = clamp(progress * float(count) - k, 0.0, 1.0);
	vec3 colour = mix(first.rgb, last.rgb, k / float(count - 1));

	// The empty bubble: rim (brighter at the edge, as glass), a light inside.
	float inside = smoothstep(r + 0.8, r - 0.8, d);
	float edge = smoothstep(r * 0.55, r, d) * inside;
	float rim = smoothstep(2.0, 0.0, abs(d - r + 1.0));
	vec4 result = vec4(vec3(0.85, 0.97, 1.0), inside * 0.10 + edge * 0.22 + rim * 0.55);

	// The fill: from below up to its level, the level rippling.
	float level = r - 2.0 * r * fill + 1.5 * sin(v.x * 0.5 + t * 6.0) * fill * (1.0 - fill) * 4.0;
	float filled = inside * step(level, v.y) * step(0.001, fill);
	// A pearl: light from above left, a soft dark rim, glowing.
	vec2 light_at = vec2(-0.35, -0.4) * r;
	float shade = 1.0 - 0.45 * smoothstep(0.0, r, length(v - light_at) * 0.75);
	float shimmer = 1.0 + 0.15 * sin(t * 3.0 + k * 0.9) + 0.35 * (1.0 - step(1.0, fill)) * sin(t * 9.0);
	vec3 pearl = colour * shade * shimmer + vec3(1.0) * pow(max(0.0, 1.0 - d / r), 3.0) * 0.25;
	result = mix(result, vec4(pearl, 1.0), filled);
	// The glow around a full one.
	vec4 glow = glow_at(p, k, margin);
	float outside = 1.0 - inside;
	result.rgb = mix(result.rgb, glow.rgb, outside);
	result.a = max(result.a, glow.a * outside);

	// The glint of the sun on the glass, and a small one below.
	float glint = smoothstep(r * 0.28, r * 0.05, length((v - light_at) * vec2(1.0, 1.6)));
	float under = smoothstep(1.5, 0.0, abs(length(v - vec2(0.1, 0.1) * r) - r * 0.72))
		* smoothstep(0.0, 0.6, v.x / r + v.y / r);
	result.rgb = mix(result.rgb, vec3(1.0), clamp(glint * 0.9 + under * 0.35, 0.0, 1.0));
	result.a = max(result.a, (glint * 0.9 + under * 0.35) * inside);
	COLOR = result;
}
