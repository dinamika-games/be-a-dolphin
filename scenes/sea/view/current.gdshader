shader_type spatial;
// A current on the water (CurrentViews, Currents): a ribbon laid along the
// lane, just above the water, with chevrons and streaks streaming the way the
// water flows, a foam line at each edge, and both ends fading in. By day it
// takes the light of the time of day (`scene_light`); at night it glows
// faintly, as the plankton stirred by the stream (`night`, `light_gain`).
// UV.x runs across the lane (0 to 1), UV.y along it, in metres.
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

global uniform vec3 scene_light;
global uniform float night;
global uniform float light_gain;
uniform vec3 colour : source_color = vec3(0.78, 0.97, 1.0);
// How fast the pattern streams (metres per second), and the lane's length.
uniform float speed = 4.5;
uniform float length_ = 400.0;
// The chevrons' spacing (metres).
uniform float spacing = 9.0;

void fragment() {
	float across = UV.x - 0.5;
	float along = UV.y;
	// The chevrons, pointing downstream.
	// (The middle of a chevron lies farther downstream than its arms.)
	float v = (along + abs(across) * 8.0) / spacing - TIME * speed / spacing;
	float chevron = smoothstep(0.0, 0.08, fract(v)) * (1.0 - smoothstep(0.12, 0.24, fract(v)));
	chevron *= 1.0 - smoothstep(0.32, 0.46, abs(across));
	// Streaks, long and thin, at a few speeds.
	float streak = 0.0;
	for (int k = 0; k < 3; k++) {
		float lane = fract(UV.x * (5.0 + float(k) * 2.0) + float(k) * 0.37);
		float thin = 1.0 - smoothstep(0.0, 0.08, abs(lane - 0.5));
		float dash = smoothstep(0.55, 0.9, sin((along - TIME * speed * (1.1 + 0.25 * float(k))) * 0.35 + float(k) * 2.0));
		streak += thin * dash * 0.5;
	}
	// The foam at the edges, breathing.
	float edge = smoothstep(0.38, 0.5, abs(across)) * (0.6 + 0.4 * sin(along * 0.7 - TIME * speed * 0.8 + sign(across) * 2.0));
	float ends = smoothstep(0.0, 25.0, along) * (1.0 - smoothstep(length_ - 25.0, length_, along));
	float shine = clamp(chevron * 0.5 + streak * 0.7 + edge * 0.5, 0.0, 1.0) * ends;
	vec3 day = colour * scene_light;
	vec3 glow = vec3(0.35, 0.85, 1.0) * light_gain;
	ALBEDO = mix(day, glow, clamp(night, 0.0, 1.0));
	ALPHA = shine * mix(0.75, 0.85, clamp(night, 0.0, 1.0)) * (1.0 - smoothstep(0.47, 0.5, abs(across)));
}
