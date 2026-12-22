shader_type canvas_item;

// The light of the sun in the sea, over the start screen: soft shafts from
// the surface that slowly sway and fade with the depth, and the glitter of
// the waves along the top.

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.12;
	// Slanted shafts: a few sines across, swaying.
	float x = uv.x + uv.y * 0.18;
	float shafts = 0.0;
	shafts += pow(0.5 + 0.5 * sin(x * 9.0 + t * 1.7), 6.0) * 0.6;
	shafts += pow(0.5 + 0.5 * sin(x * 17.0 - t * 2.3 + 1.3), 8.0) * 0.4;
	shafts += pow(0.5 + 0.5 * sin(x * 5.0 + t * 0.9 + 2.1), 4.0) * 0.5;
	float fade = pow(1.0 - uv.y, 1.6);
	float glitter = smoothstep(0.06, 0.0, uv.y) * (0.5 + 0.5 * sin(uv.x * 90.0 + TIME * 2.0));
	COLOR = vec4(1.0, 1.0, 0.95, clamp(shafts * fade * 0.22 + glitter * 0.12, 0.0, 1.0));
}
