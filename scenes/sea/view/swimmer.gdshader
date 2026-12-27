shader_type spatial;
// A made animal of one piece (the grouper, the tuna, the fin whale: only a
// `body`), swimming with it: a wave runs down the body from the head and
// grows to the tail, side to side (a fish) or up and down (a whale, whose
// flukes beat so). Its colours are the atlas as made. The models face +Z:
// `head` and `tail` are their ends (metres, as made).
render_mode cull_back;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float head = 0.5;
uniform float tail = -0.5;
uniform bool up_and_down = false;
// Its own moment in the stroke, and how often it beats (per second).
uniform float phase = 0.0;
uniform float beat = 0.6;
// How far the tip of the tail goes, of the length.
uniform float sweep = 0.07;

void vertex() {
	float span = max(head - tail, 0.001);
	// 0 at the head, 1 at the tip of the tail.
	float back = clamp((head - VERTEX.z) / span, 0.0, 1.0);
	float bend = back * back;
	float stroke = TIME * beat * 6.28318 + phase;
	float wave = sin(back * 4.0 - stroke);
	float amount = span * sweep * bend;
	// The slope of the wave, to turn the normals with the body.
	float slope = cos(back * 4.0 - stroke) * 4.0 * amount / span + wave * sweep * 2.0 * back;
	if (up_and_down) {
		VERTEX.y += wave * amount;
		NORMAL = normalize(NORMAL + vec3(0.0, 0.0, slope * NORMAL.y));
	} else {
		VERTEX.x += wave * amount;
		// The head turns a little against the tail.
		VERTEX.x -= sin(-stroke) * span * 0.01 * (1.0 - back);
		NORMAL = normalize(NORMAL + vec3(0.0, 0.0, slope * NORMAL.x));
	}
}

void fragment() {
	ALBEDO = texture(atlas, UV).rgb;
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
}
