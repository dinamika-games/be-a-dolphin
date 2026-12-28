shader_type canvas_item;

// The camera panel (CameraPanel): the mirrored camera picture, cropped to
// cover the panel, with rounded corners; graded a little towards the sea's
// teal, with light rippling over it as under water, and a vignette. With two
// players, the picture is parted by a line of light that ripples like a water
// surface, with bubbles rising along it, and each half glows at its rim in its
// player's colour, brighter during a superman; a half nobody lies in is dim
// and grey and its rim breathes, inviting. Without a camera: the deep sea.

uniform sampler2D camera : filter_linear, hint_default_black;
uniform bool has_camera = false;
// The panel's size and the camera frame's, in pixels.
uniform vec2 size = vec2(512.0, 384.0);
uniform vec2 frame = vec2(640.0, 480.0);
uniform int players = 1;
uniform vec4 colour_a : source_color = vec4(0.98, 0.62, 0.3, 1.0);
uniform vec4 colour_b : source_color = vec4(0.45, 0.82, 0.62, 1.0);
// Per player, smoothed from 0 to 1: seen by the camera; up in a superman.
uniform vec2 seen = vec2(1.0);
uniform vec2 up = vec2(0.0);
uniform float radius = 22.0;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Light rippling as on the floor of shallow water: warped sines.
float caustic(vec2 p, float t) {
	vec2 q = p;
	float c = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		q += vec2(sin(q.y * 1.7 + t * 0.9 + fi), cos(q.x * 1.3 - t * 0.7 + fi * 1.7)) * 0.6;
		c += abs(sin(q.x + q.y));
	}
	return pow(1.0 - c / 3.0, 3.0);
}

void fragment() {
	vec2 px = UV * size;
	float t = TIME;
	float d = rounded_box(px - size * 0.5, size * 0.5, radius);
	float inside = 1.0 - smoothstep(-1.0, 0.5, d);

	vec3 col;
	if (has_camera) {
		float scale = max(size.x / frame.x, size.y / frame.y);
		vec2 crop = (frame - size / scale) * 0.5;
		vec2 mirrored = (crop + px / scale) / frame;
		col = texture(camera, vec2(1.0 - mirrored.x, mirrored.y)).rgb;
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(lum), col, 0.85);
		col = col * vec3(0.86, 1.0, 1.06) + vec3(0.0, 0.025, 0.05);
		col = (col - 0.5) * 1.08 + 0.5;
	} else {
		col = mix(vec3(0.05, 0.3, 0.42), vec3(0.01, 0.08, 0.16), UV.y);
	}
	float light = caustic(px / 38.0, t) * (has_camera ? 0.05 : 0.18) * (1.0 - UV.y * 0.6);
	col += vec3(0.55, 0.85, 1.0) * light;

	// Whose half this is.
	bool two = players > 1;
	int who = (two && UV.x > 0.5) ? 1 : 0;
	vec3 tint = two ? (who == 0 ? colour_a.rgb : colour_b.rgb) : vec3(0.7, 0.95, 1.0);
	float is_seen = who == 0 ? seen.x : seen.y;
	float is_up = who == 0 ? up.x : up.y;
	float breath = 0.5 + 0.5 * sin(t * 2.4 + float(who) * 1.6);

	// Nobody lies there: grey, dim, a breath of the player's colour.
	float grey = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 empty = vec3(grey) * 0.5 + tint * (0.05 + 0.07 * breath);
	col = mix(empty, col, is_seen);

	vec2 v = UV - 0.5;
	col *= 1.0 - dot(v, v) * 1.2;

	// The rim of the half glows in its colour.
	float edge = -d;
	if (two) {
		edge = min(edge, abs(px.x - size.x * 0.5));
	}
	float width = 7.0 + 12.0 * is_up;
	float strength = 0.16 + 0.6 * is_up + (1.0 - is_seen) * 0.3 * breath;
	float rim = exp(-max(edge, 0.0) / width);
	// Darken just inside the glow first, so that it reads on a bright picture too.
	col *= 1.0 - 0.25 * exp(-max(edge, 0.0) / (width * 2.5));
	col += tint * rim * strength;
	float border = 1.0 - smoothstep(1.5, 3.0, -d);
	col = mix(col, mix(tint, vec3(1.0), 0.3), border * 0.9);

	// The line between the halves, rippling, with bubbles rising along it.
	if (two) {
		float wave = sin(px.y * 0.045 - t * 2.2) * 2.2 + sin(px.y * 0.11 + t * 1.3) * 0.8;
		float middle = size.x * 0.5 + wave;
		float dx = abs(px.x - middle);
		col = mix(col, vec3(0.02, 0.07, 0.12), smoothstep(5.5, 3.5, dx) * 0.9);
		col += vec3(0.75, 0.95, 1.0) * exp(-dx / 7.0) * 0.35;
		col = mix(col, vec3(0.98, 0.97, 0.9), smoothstep(1.8, 0.6, dx));
		for (int i = 0; i < 7; i++) {
			float fi = float(i);
			float speed = 28.0 + fi * 9.0;
			float y = size.y + 20.0 - mod(t * speed + fi * 97.0, size.y + 40.0);
			float x = middle + sin(t * 1.7 + fi * 2.3) * 7.0;
			float r = 2.0 + mod(fi * 1.7, 3.0);
			float ring = smoothstep(1.2, 0.0, abs(length(px - vec2(x, y)) - r));
			col += vec3(0.9, 1.0, 1.0) * ring * 0.7;
		}
	}
	COLOR = vec4(col, inside);
}
