shader_type spatial;
// A boost floating at sea and the light around it (BoostViews, Boosts): a
// bubble in its colour, bright at its rim, a column of light rising out of it
// to be seen from afar, the boost's sign inside, the rings of the sonar on
// the water. Drawn over the water (render_priority) and bright by day and by
// night (`light_gain` makes up for the low exposure of the night).
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

global uniform float light_gain;
uniform vec3 colour : source_color = vec3(1.0, 0.78, 0.3);
uniform float strength = 1.0;
// 0: a bubble (bright at its rim); 1: a column (fading upwards, UV.y up);
// 2: solid (a sign, a spark); 3: a ring on the water.
uniform int look = 0;

void fragment() {
	float alpha = 1.0;
	vec3 tint = colour;
	if (look == 0) {
		float rim = 1.0 - abs(dot(NORMAL, VIEW));
		alpha = 0.35 + 0.6 * pow(rim, 1.5);
		alpha *= 0.85 + 0.15 * sin(TIME * 4.0);
		tint = mix(colour, vec3(1.0), pow(rim, 3.0) * 0.6);
	} else if (look == 1) {
		alpha = (1.0 - UV.y) * 0.45 * (0.8 + 0.2 * sin(TIME * 2.0 + UV.y * 8.0));
	} else if (look == 3) {
		alpha = 0.8;
	}
	ALBEDO = tint * light_gain;
	ALPHA = clamp(alpha * strength, 0.0, 1.0);
}
