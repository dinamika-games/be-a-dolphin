// The way of the dolphin of the loading screen, the same as in
// LoadingCover._path_at: along at an even speed, undulating in the depth, a
// run-up to the surface, a leap thrown up and pulled down by its weight (a
// parabola), and a dive back into the depth.

uniform float surface = 560.0;
uniform float swim_depth = 720.0;
uniform float leap_height = 230.0;
// Half the length of the leap, and of the run-up before it (pixels).
uniform float leap_half = 358.0;
uniform float run_up = 330.0;

float path_y(float x) {
	float from_top = abs(x - 960.0);
	float beyond = from_top - leap_half;
	if (beyond < 0.0) {
		float f = from_top / leap_half;
		return surface - leap_height * (1.0 - f * f);
	}
	float wave = 22.0 * sin(x / 70.0) * smoothstep(run_up * 0.5, run_up * 1.6, beyond);
	float u = clamp(1.0 - beyond / run_up, 0.0, 1.0);
	// From the depth, level, to the surface at the slope of the leap (Hermite).
	float slope = 2.0 * leap_height / leap_half * run_up;
	float deep = swim_depth - surface;
	return swim_depth - deep * u * u * (3.0 - 2.0 * u) - slope * u * u * (u - 1.0) + wave;
}
