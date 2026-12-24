shader_type spatial;
// The wake of a boat under way (Sea._draw_wakes), on a quad of its own laid
// over the water behind it, so that only the pixels of the wake pay for it
// (the water working it out for every pixel of the sea cost the weak card
// 4 ms): the churned trail behind the stern, the two arms opening behind it at
// some 19 degrees, and the wave along the bow, broken up by the noise and
// fading away behind it. In the quad's own frame the boat heads to -Z, its
// middle at the origin.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec4 foam_colour : source_color = vec4(0.95, 0.98, 1.0, 1.0);
// The boat's length, and how fast it goes of its cruise.
uniform float boat_length = 10.0;
uniform float pace = 1.0;

varying vec3 local;
varying vec3 world_position;

void vertex() {
	local = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 p = world_position.xz;
	float half_length = boat_length * 0.5;
	// From the stern backwards (negative along the hull).
	float behind = local.z - half_length;
	float reach = boat_length * (1.5 + 2.5 * pace);
	float aside = abs(local.x);
	float fade = (1.0 - smoothstep(0.0, reach, behind)) * pace;
	float grain = texture(noise_map, p * 0.45 + vec2(t * 0.04, 0.0)).r;
	float broken = smoothstep(0.35, 0.65, grain);
	// The trail, a little narrower than the boat, spreading.
	float beam = boat_length * 0.08 + max(behind, 0.0) * 0.05;
	float trail = (1.0 - smoothstep(beam * 0.4, beam, aside)) * step(0.0, behind);
	trail *= broken * (1.0 - smoothstep(0.0, reach * 0.6, behind));
	// The arms, thin.
	float arm_at = (behind + half_length) * 0.35;
	float arm = (1.0 - smoothstep(0.0, 0.35 + behind * 0.015, abs(aside - arm_at))) * step(-half_length, behind);
	arm *= mix(0.4, 1.0, broken);
	// The bow wave along the fore half of the hull.
	float bow = (1.0 - smoothstep(0.0, 0.5, abs(aside - boat_length * 0.1)))
		* smoothstep(-boat_length, -boat_length * 0.9, behind) * (1.0 - smoothstep(-half_length, -boat_length * 0.25, behind));
	float foam = clamp(max(trail * 0.7, arm * 0.45) * fade + bow * 0.4 * broken * pace, 0.0, 1.0);
	// Faded out where a pixel grows too large for its thin lines (far off
	// they would only flicker).
	foam *= 1.0 - smoothstep(0.25, 0.8, length(fwidth(p)));
	if (foam < 0.01) {
		discard;
	}
	ALBEDO = foam_colour.rgb * 0.95 * scene_light;
	ALPHA = foam * 0.85;
}
