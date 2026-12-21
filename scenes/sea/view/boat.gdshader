shader_type spatial;
// A small wooden boat moored on the swell: it heaves, rolls about its length
// and pitches a little, each in its own rhythm by where it floats (so that
// one multimesh holds them all). Painted wood, matt.

uniform sampler2D atlas : source_color, filter_linear_mipmap;
// Where it floats on the water, as made (metres), and its length (along X).
uniform vec3 middle = vec3(0.0, 0.25, 0.0);
uniform float length = 5.0;
uniform float heave = 0.07;
uniform float roll = 0.09;
uniform float pitch = 0.025;
uniform float period = 3.6;

vec3 turned(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	float own = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
	float t = 6.28318 * TIME * (0.85 + 0.3 * own) / period + own * 6.28318;
	// A longer boat rocks less.
	float steady = clamp(4.0 / max(length, 1.0), 0.5, 1.2);
	float a = roll * steady * sin(t);
	float b = pitch * steady * sin(t * 0.73 + own * 3.0);
	VERTEX = turned(turned(VERTEX - middle, vec3(1.0, 0.0, 0.0), a), vec3(0.0, 0.0, 1.0), b) + middle;
	VERTEX.y += heave * sin(t * 0.9 + 1.3);
	NORMAL = turned(turned(NORMAL, vec3(1.0, 0.0, 0.0), a), vec3(0.0, 0.0, 1.0), b);
}

void fragment() {
	ALBEDO = texture(atlas, UV).rgb;
	ROUGHNESS = 0.8;
}
