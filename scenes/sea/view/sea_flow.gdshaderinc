// The flow of the water over the sea bed, which sways what grows there: the
// seagrass (seagrass.gdshader) and the algae (seabed.gdshader) alike, so that
// a meadow and the plants beside it move as one sea. In the world, so that
// neighbours move together:
// * the waves: under a wave the water goes to and fro, and the leaves with it,
//   all together, the crest of the swell travelling across the bed;
// * the current: a steady lean, and gusts of it, a noise moving with it;
// * each leaf a little on its own (a flutter);
// * Mira: the leaves give way around her and are pushed after her.

uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
// The waves: where they go, their period (s), length (m) and how far they
// lean the leaves (a share of a leaf's length), at the top of the meadow.
uniform vec2 wave_heading = vec2(0.6, -0.8);
uniform float wave_period = 5.0;
uniform float wave_length = 28.0;
uniform float wave_lean = 0.4;
// The current: where it goes and how far it leans the leaves.
uniform vec2 current_heading = vec2(-0.8, -0.6);
uniform float current_lean = 0.12;
uniform float gusts = 0.12;
uniform float flutter = 0.07;
// Mira: where she is (the world), how fast she goes (m/s), and how far the
// leaves give way around her.
uniform vec3 mira = vec3(0.0, 0.0, 1e6);
uniform vec3 mira_velocity = vec3(0.0);
uniform float mira_reach = 3.0;
// Far from Mira, the cheap way: with the waves and the steady current only
// (no gusts, no flutter of each leaf, Mira not felt).
uniform bool simple = false;

// The flow at `at` (the world), on a bed `depth` metres down, for a leaf of
// its own `phase`, at the share `along` of its length; at most about 1.2.
vec2 sea_flow(vec3 at, float depth, float phase, float along, float time) {
	// The to-and-fro of the waves: the orbits of the water flatten near the
	// bed and get smaller with depth.
	float k = 6.2832 / wave_length;
	float swell = sin(6.2832 * time / wave_period - k * dot(wave_heading, at.xz));
	vec2 flow = wave_heading * swell * wave_lean * exp(-depth / 12.0);
	if (simple) {
		return flow + current_heading * current_lean;
	}
	// The current, and its gusts going by with it.
	float gust = textureLod(noise_map, at.xz * 0.02 - current_heading * time * 0.015, 0.0).r;
	flow += current_heading * (current_lean + (gust - 0.5) * 2.0 * gusts);
	// Each leaf its own flutter, across the flow.
	vec2 across = vec2(-current_heading.y, current_heading.x);
	flow += across * sin(time * 2.1 + phase + along * 3.0) * flutter;
	// Mira: the leaves give way around her and follow her a little.
	vec2 from_mira = at.xz - mira.xz;
	float near = 1.0 - smoothstep(0.0, mira_reach, length(from_mira));
	float below = 1.0 - smoothstep(2.0, 7.0, abs(mira.y - at.y));
	near *= near * below;
	flow += (normalize(from_mira + vec2(1e-4)) * 0.7 + mira_velocity.xz * 0.08) * near;
	return flow / max(1.0, length(flow) / 1.2);
}
