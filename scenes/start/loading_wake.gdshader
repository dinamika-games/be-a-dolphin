shader_type canvas_item;

// The wake behind the dolphin of the loading screen (LoadingCover): a soft
// streak of shimmering light along the way just swum. Its strip moves with the
// dolphin; `x_now` is where the dolphin is.

#include "res://scenes/start/loading_path.gdshaderinc"

uniform float now = 0.0;
uniform float x_now = 0.0;
// The strip: its size and its top.
uniform vec2 strip = vec2(640.0, 240.0);
uniform float top = 568.0;

void fragment() {
	float behind = 60.0 + (1.0 - UV.x) * strip.x;
	float x = x_now - behind;
	float y = top + UV.y * strip.y;
	float d = abs(y - path_y(x));
	float fade = smoothstep(700.0, 120.0, behind) * smoothstep(60.0, 140.0, behind);
	// It fades as the dolphin leaves the screen (1920 pixels wide).
	fade *= smoothstep(2110.0, 1900.0, x_now);
	float shimmer = 0.6 + 0.4 * sin(x * 0.08 - now * 9.0) * sin(x * 0.031 + now * 2.0);
	float wake = exp(-pow(d / (6.0 + behind * 0.03), 2.0)) * fade * shimmer * 0.45;
	COLOR = vec4(0.85, 1.0, 1.0, wake);
}
