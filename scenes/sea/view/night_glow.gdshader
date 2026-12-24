shader_type spatial;
// A light of the night seen from afar (NightLights): a lamp of a waterfront,
// the lantern of a lighthouse, the lights of a boat. A soft round glow on a
// quad turned to the camera, added to the picture; past the haze it still
// shows, as lights do at night. Only the night lights it (`night`), and
// `light_gain` makes up for the low exposure of the night.
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

global uniform float night;
global uniform float light_gain;
uniform vec3 colour : source_color = vec3(1.0, 0.78, 0.45);
uniform float strength = 1.0;
// Lit already this much before the night (the lighthouses at dusk).
uniform float early = 0.0;
// A slow flicker of its own (a lamp in the wind, a boat on the waves).
uniform float flicker = 0.08;

varying float own;

void vertex() {
	own = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	// Drawn a little in front of what holds it, so that its own lamp does not hide it.
	MODELVIEW_MATRIX[3].z += 0.6;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.0, 0.18, r);
	float halo = pow(max(1.0 - r, 0.0), 2.5);
	float lit = clamp(max(night, early) * 1.2, 0.0, 1.0);
	float wave = 1.0 - flicker + flicker * sin(TIME * (1.3 + own * 2.0) + own * 40.0);
	ALBEDO = (colour * halo * 0.9 + vec3(1.0, 0.97, 0.9) * core) * strength * lit * wave * light_gain;
}
