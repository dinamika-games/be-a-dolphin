shader_type spatial;
// A flat piece of litter adrift on the water (a snack wrapper, a torn bag,
// the rings of a six-pack), moving as thin film does, procedurally and in
// layers (as bag.gdshader): it lies on the swell and rides it (the swell
// read where each part of it is, so that it drapes over the waves); a
// billow runs along its length like a wave along a flag, growing to its
// free edges, pulled back along the wave so that it bunches instead of
// stretching; its corners and torn edges flutter, faster and smaller; and
// it turns slowly about its middle. Each piece in its own rhythm, by where
// it floats. The heights are in metres of the world (the piece is scaled).
render_mode blend_mix, cull_disabled, depth_draw_always;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
// How far the piece reaches from its middle (as made, metres), and along
// which of its axes it is long (x: 0, z: 1).
uniform float radius = 0.1;
uniform float lengthwise = 0.0;
// The swell it rides: its height, length and period.
uniform float swell = 0.02;
uniform float swell_length = 4.0;
uniform float swell_period = 3.2;
// The billow along it: its height, its length (as made) and how fast it runs.
uniform float billow = 0.035;
uniform float billow_length = 0.12;
uniform float billow_speed = 0.6;
// The flutter of the edges, and the slow turn (radians).
uniform float flutter = 0.015;
uniform float turn = 0.25;
uniform float opacity = 1.0;

varying float lift;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	float own = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
	float t = TIME * (0.85 + 0.3 * own);
	float phase = own * 6.28318;
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 p = VERTEX;
	// The slow turn about the middle.
	float a = turn * sin(6.28318 * 0.05 * t + phase);
	p.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p.xz;
	float along = mix(p.x, p.z, lengthwise);
	float free = smoothstep(0.2, 1.0, length(p.xz) / radius);
	// The billow along it, bunching the film.
	float f = 6.28318 * (along / billow_length - billow_speed * t) + phase;
	// Mostly up from the water (which does not move with it, so it must not sink).
	float up = billow * free * (0.6 + 0.4 * sin(f));
	float back = billow * 0.5 * free * (1.0 - cos(f)) / max(scale, 0.001);
	if (lengthwise > 0.5) {
		p.z -= back * sign(p.z) * 0.3;
	} else {
		p.x -= back * sign(p.x) * 0.3;
	}
	// The corners and edges flutter.
	up += flutter * free * free * (0.5 + 0.5 * sin(6.28318 * 1.6 * t + dot(p, vec3(41.0, 0.0, 29.0)) + phase));
	// The swell under each part of it.
	vec3 world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	float s = 6.28318 * (dot(world.xz, vec2(0.8, 0.6)) / swell_length - t / swell_period);
	float s2 = 6.28318 * (dot(world.xz, vec2(-0.5, 0.86)) / (swell_length * 0.37) - t / (swell_period * 0.61));
	up += swell * sin(s) + swell * 0.3 * sin(s2);
	lift = up;
	p.y += up / max(scale, 0.001);
	VERTEX = p;
	// The normal tilted by the slope of the billow and the swell (roughly).
	float slope = 0.4 * billow * free * cos(f) * 6.28318 / (billow_length * scale);
	vec3 n = NORMAL;
	if (lengthwise > 0.5) {
		n.z -= slope;
	} else {
		n.x -= slope;
	}
	n.xz -= vec2(0.8, 0.6) * swell * cos(s) * 6.28318 / swell_length;
	NORMAL = normalize(n);
}

void fragment() {
	vec4 colour = texture(atlas, UV);
	ALBEDO = colour.rgb;
	ALPHA = colour.a * opacity;
	ROUGHNESS = 0.4;
	SPECULAR = 0.6;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
