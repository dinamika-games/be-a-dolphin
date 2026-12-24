shader_type canvas_item;

// The rain of the jugo, over the picture of the sea: streaks falling slant
// with the wind, in three layers (near ones larger, faster and fainter), and
// the light dimmed a little. Drawn in 2D over the whole screen, as the old
// top-down games did: one cheap pass, nothing in the 3D.

uniform float amount = 0.0;
// The slant of the streaks (the wind across the screen) and their speed.
uniform float slant = 0.25;
uniform float speed = 1.6;
uniform vec4 tint : source_color = vec4(0.75, 0.8, 0.85, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// One layer of streaks: `columns` across the screen, each a drop of its own.
float streaks(vec2 uv, float columns, float length, float time) {
	vec2 p = vec2(uv.x * columns + uv.y * slant * columns, uv.y);
	float column = floor(p.x);
	float h = hash(vec2(column, columns));
	// Each column has a drop falling at its own speed and phase.
	float y = fract(uv.y * 1.3 - time * speed * (0.8 + 0.4 * h) + h * 7.0);
	float drop = smoothstep(0.0, length * 0.3, y) * (1.0 - smoothstep(length * 0.3, length, y));
	float thin = 1.0 - smoothstep(0.0, 0.12, abs(fract(p.x) - 0.5));
	return drop * thin * step(0.35, h);
}

void fragment() {
	float rain = 0.0;
	vec2 uv = SCREEN_UV * vec2(1.0, 1.0);
	rain += streaks(uv, 90.0, 0.09, TIME) * 0.35;
	rain += streaks(uv + vec2(0.37, 0.11), 55.0, 0.14, TIME * 1.25) * 0.28;
	rain += streaks(uv + vec2(0.71, 0.53), 32.0, 0.2, TIME * 1.6) * 0.2;
	COLOR = vec4(tint.rgb, clamp(rain * amount + 0.08 * amount, 0.0, 1.0));
}
