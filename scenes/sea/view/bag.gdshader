shader_type spatial;
// A plastic bag adrift, moving with the water as thin film does (procedural,
// in layers, as the vegetation of Crysis, GPU Gems 3 ch. 16, and the fish of
// Abzu): its middle nearly still and its edges free (by the distance from the
// middle), it breathes in and out slowly, a billow runs along it like a wave
// along a flag (pulled back along the wave, so that it bunches instead of
// stretching), its handles flutter, and the whole bag rocks. Each bag in its
// own rhythm, by where it floats. The film lets the light through.
render_mode blend_mix, cull_disabled, depth_draw_always;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
// The middle of the bag and its size, as made (metres).
uniform vec3 middle = vec3(0.0, 0.18, 0.0);
uniform float radius = 0.2;
// Its long way: from the bottom to the handles.
uniform float handles_from = 0.27;
uniform float breathe = 0.025;
uniform float billow = 0.04;
uniform float flutter = 0.01;
uniform float rock = 0.2;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xz;
	float own = fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
	float t = TIME * (0.8 + 0.4 * own);
	float phase = own * 6.28318;
	vec3 p = VERTEX;
	vec3 from_middle = p - middle;
	float free = smoothstep(0.15, 1.0, length(from_middle) / radius);
	// Breathing: in and out from the middle (the bag is a crumpled shell).
	vec3 d = normalize(from_middle + vec3(1e-4)) * breathe * free * sin(6.28318 * 0.2 * t + phase);
	// The billow along it, about 0.4 m long, half a wave a second.
	float f = 15.7 * p.y - 6.28318 * 0.5 * t + phase;
	d += NORMAL * billow * free * sin(f);
	d.y -= billow * free * 0.15 * (1.0 - cos(f));
	// The handles and the opening flutter, faster and smaller.
	float loose = smoothstep(handles_from, handles_from + 0.08, p.y) + free * 0.3;
	d += NORMAL * flutter * loose * sin(6.28318 * 1.8 * t + dot(p, vec3(13.7, 7.1, 3.3)));
	p += d;
	// The whole bag rocks slowly about its middle.
	float a = rock * sin(6.28318 * 0.08 * t + phase);
	float b = rock * 0.7 * sin(6.28318 * 0.06 * t + phase * 1.7);
	vec3 q = p - middle;
	q = vec3(q.x, q.y * cos(a) - q.z * sin(a), q.y * sin(a) + q.z * cos(a));
	q = vec3(q.x * cos(b) - q.y * sin(b), q.x * sin(b) + q.y * cos(b), q.z);
	VERTEX = q + middle;
	// The normal turned by the slope of the billow (the smaller layers are left out).
	vec3 n = normalize(NORMAL - vec3(0.0, 1.0, 0.0) * billow * free * 15.7 * cos(f) * 0.7);
	n = vec3(n.x, n.y * cos(a) - n.z * sin(a), n.y * sin(a) + n.z * cos(a));
	NORMAL = vec3(n.x * cos(b) - n.y * sin(b), n.x * sin(b) + n.y * cos(b), n.z);
}

void fragment() {
	vec4 colour = texture(atlas, UV);
	ALBEDO = colour.rgb;
	ALPHA = max(colour.a, 0.35);
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
