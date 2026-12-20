shader_type spatial;
// The Posidonia seagrass of the meadows (assets/models/posidonia_patch.glb),
// swaying with the sea, as grass is made to sway in games, cheaply: in the
// vertex shader, each vertex goes with the flow of the water by the square
// of how far along its leaf it is (its second UV: 0 at the root, 1 at the
// tip), and as much lower, so that the leaves hardly stretch (GPU Gems,
// "Rendering Countless Blades of Waving Grass"; GPU Gems 3, chapter 16).
//
// What moves the leaves, in the world (so that neighbouring patches move as
// one meadow):
// * the waves: under a wave the water goes to and fro, and the leaves with it,
//   all together, the crest of the swell travelling across the meadow;
// * the current: a steady lean, and gusts of it, a noise moving with it;
// * each leaf a little on its own (a flutter);
// * Mira: the leaves give way around her and are pushed after her.
//
// INSTANCE_CUSTOM.x: how much sea lies above the patch (0..1, to veil it: it
// is drawn over the water, which would hide it). INSTANCE_CUSTOM.y: the
// depth (metres), the deeper, the less the waves move it.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec3 sea : source_color = vec3(0.08, 0.45, 0.56);
uniform float alpha_cut = 0.34;
// The root of a leaf, as CUSTOM0 has it (see rig_posidonia.py).
uniform float extent = 2.5;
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
// How far the tip of a leaf goes with the flow (metres, at a flow of 1).
uniform float reach = 0.8;
// The patches far from Mira sway the cheap way: with the waves and the steady
// current only (no gusts, no flutter of each leaf, Mira not felt).
uniform bool simple = false;

varying float veil;
varying float along;

void vertex() {
	veil = INSTANCE_CUSTOM.x;
	float depth = INSTANCE_CUSTOM.y;
	along = UV2.x;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Each leaf its own phase, from where it lies in the atlas.
	float phase = fract(UV.x * 17.3 + UV.y * 0.7) * 6.2832;

	// The to-and-fro of the waves: the orbits of the water flatten near the
	// bed and get smaller with depth.
	float k = 6.2832 / wave_length;
	float swell = sin(6.2832 * TIME / wave_period - k * dot(wave_heading, at.xz));
	vec2 flow = wave_heading * swell * wave_lean * exp(-depth / 12.0);
	if (simple) {
		// Far away: only the waves and the steady current, no more.
		flow += current_heading * current_lean;
	} else {
	// The current, and its gusts going by with it.
	float gust = textureLod(noise_map, at.xz * 0.02 - current_heading * TIME * 0.015, 0.0).r;
	flow += current_heading * (current_lean + (gust - 0.5) * 2.0 * gusts);
	// Each leaf its own flutter, across the flow.
	vec2 across = vec2(-current_heading.y, current_heading.x);
	flow += across * sin(TIME * 2.1 + phase + along * 3.0) * flutter;
	// Mira: the leaves give way around her and follow her a little.
	vec2 from_mira = at.xz - mira.xz;
	float near = 1.0 - smoothstep(0.0, mira_reach, length(from_mira));
	float below = 1.0 - smoothstep(2.0, 7.0, abs(mira.y - at.y));
	near *= near * below;
	flow += (normalize(from_mira + vec2(1e-4)) * 0.7 + mira_velocity.xz * 0.08) * near;
	flow /= max(1.0, length(flow) / 1.2);
	}

	// Bend: the farther along the leaf, the more it goes with the flow (the
	// tip of a leaf a metre long by up to `reach` metres), and as much lower,
	// so that it hardly stretches.
	float s = along * along;
	vec2 push = flow * s * reach;
	vec3 moved = vec3(push.x, -dot(push, push) * 0.45 / max(reach, 0.01), push.y);
	// Into the patch's own frame (turned and scaled alike on every side).
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX += transpose(mat3(MODEL_MATRIX)) * moved / (size * size);
}

void fragment() {
	vec4 colour = texture(atlas, UV);
	if (colour.a < alpha_cut) {
		discard;
	}
	// Darker down in the meadow, where the light hardly comes.
	vec3 lit = colour.rgb * mix(0.5, 1.1, along);
	ALBEDO = mix(lit, sea, veil);
	ALPHA = 1.0;
}
