shader_type spatial;
// A rigid piece of litter afloat (a bottle on its side, a cup, a piece of a
// crate, a cap): it rolls and pitches as the swell passes under it, about
// its middle, each in its own rhythm by where it floats (its bobbing up and
// down is the swell's, given to its node). Worn plastic, a little shiny; the
// clear bottles let the light through.
render_mode blend_mix, cull_disabled, depth_draw_always;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
// Its middle, as made (metres), the axes it rolls and pitches about (as
// made: a bottle rolls about its length) and how far (radians).
uniform vec3 middle = vec3(0.0, 0.1, 0.0);
uniform vec3 roll_axis = vec3(0.0, 1.0, 0.0);
uniform vec3 pitch_axis = vec3(1.0, 0.0, 0.0);
uniform float roll = 0.3;
uniform float pitch = 0.12;
uniform float period = 3.2;

// Turns v by `a` about the unit axis k (Rodrigues).
vec3 turned(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	float own = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
	float t = TIME * (0.85 + 0.3 * own);
	float phase = own * 6.28318;
	float a = roll * sin(6.28318 * t / period + phase);
	float b = pitch * sin(6.28318 * t / (period * 1.37) + phase * 1.9);
	VERTEX = turned(turned(VERTEX - middle, roll_axis, a), pitch_axis, b) + middle;
	NORMAL = turned(turned(NORMAL, roll_axis, a), pitch_axis, b);
}

void fragment() {
	vec4 colour = texture(atlas, UV);
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
	ROUGHNESS = 0.45;
	SPECULAR = 0.55;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
