shader_type spatial;
// The beam of a lighthouse sweeping round at night (NightLights): a long
// quad from the lantern out to sea (along -z), brightest at the lantern,
// fading with the distance and at its edges, added to the picture. Two of
// them crossed (flat and upright) look like a beam of light from above.
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

global uniform float night;
global uniform float light_gain;
uniform vec3 colour : source_color = vec3(1.0, 0.93, 0.75);
uniform float strength = 0.35;
// Lit already this much before the night (at dusk).
uniform float early = 0.4;

void fragment() {
	// UV.y runs from the lantern (1) out to the end of the beam (0).
	float out_to = 1.0 - UV.y;
	float edge = 1.0 - smoothstep(0.15, 0.5, abs(UV.x - 0.5));
	float fade = pow(1.0 - out_to, 1.6) * smoothstep(0.0, 0.04, out_to);
	float lit = clamp(max(night, early * smoothstep(0.0, 0.3, night + 0.1)) * 1.2, 0.0, 1.0);
	ALBEDO = colour * edge * fade * strength * lit * light_gain;
}
