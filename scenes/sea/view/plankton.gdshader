shader_type spatial;
// The glowing plankton of the night (NightLights.plankton): sparks on the
// water where Mira swims, flaring as she passes and fading behind her (its
// share of life left in the instance's custom data, x; its seed in y).
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

global uniform float night;
global uniform float light_gain;
uniform vec3 colour : source_color = vec3(0.3, 0.95, 1.0);

varying float life;
varying float own;

void vertex() {
	life = INSTANCE_CUSTOM.x;
	own = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// A few sparks in each quad, flickering, with a soft glow round them.
	float glow = pow(max(1.0 - length(p), 0.0), 3.0) * 0.35;
	float sparks = 0.0;
	for (int k = 0; k < 3; k++) {
		vec2 at = vec2(fract(own * (13.1 + float(k) * 7.3)), fract(own * (29.7 + float(k) * 3.1))) * 1.4 - 0.7;
		float twinkle = 0.6 + 0.4 * sin(TIME * (6.0 + float(k) * 2.0) + own * 50.0);
		sparks += (1.0 - smoothstep(0.0, 0.12, length(p - at))) * twinkle;
	}
	float shine = (glow + sparks) * life * life;
	ALBEDO = colour * shine * clamp(night * 1.3, 0.0, 1.0) * light_gain;
}
