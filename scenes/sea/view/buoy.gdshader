shader_type spatial;
// A marker buoy riding the waves: it bobs and rocks about its waterline, each
// buoy in its own rhythm (by where it floats), the flag on its pole with it.
render_mode cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
// The height of the waterline in the model, about which it rocks.
uniform float waterline = 0.4;
uniform float bob = 0.08;
uniform float rock = 0.12;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	float own = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453) * 6.28318;
	float t = TIME * 1.25 + own;
	// Tilted by the slope of the passing wave, about the waterline.
	float ax = sin(t) * rock;
	float az = sin(t * 0.8 + 1.7) * rock * 0.7;
	vec3 v = VERTEX - vec3(0.0, waterline, 0.0);
	v = vec3(v.x, v.y * cos(ax) - v.z * sin(ax), v.y * sin(ax) + v.z * cos(ax));
	v = vec3(v.x * cos(az) - v.y * sin(az), v.x * sin(az) + v.y * cos(az), v.z);
	VERTEX = v + vec3(0.0, waterline + sin(t + 0.6) * bob, 0.0);
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y * cos(ax) - NORMAL.z * sin(ax), NORMAL.y * sin(ax) + NORMAL.z * cos(ax)));
}

void fragment() {
	vec4 colour = texture(atlas, UV);
	ALBEDO = colour.rgb;
	ROUGHNESS = 0.6;
}
