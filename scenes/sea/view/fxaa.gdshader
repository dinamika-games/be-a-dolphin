shader_type canvas_item;
render_mode unshaded;

// Draws the picture of the 3D (the texture of the sea's 3D view) on the
// screen with its jagged edges smoothed (FXAA, after Timothy Lottes; the
// compact form of Matt DesLauriers, MIT): finds the edges by the contrast of
// the brightness around each pixel and blurs along them, not across. A
// handful of lookups a pixel, in the pass that draws the picture anyway: the
// GPU of the game cannot afford multisampling (MSAA) on top of its frame, and
// the Compatibility renderer has no FXAA of its own. It also smooths the
// edges that the shaders draw (the foam, the coast), which multisampling
// would not.

const float REDUCE_MIN = 1.0 / 128.0;
const float REDUCE_MUL = 1.0 / 8.0;
const float SPAN_MAX = 8.0;

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;
	vec3 nw = texture(TEXTURE, uv + vec2(-1.0, -1.0) * px).rgb;
	vec3 ne = texture(TEXTURE, uv + vec2(1.0, -1.0) * px).rgb;
	vec3 sw = texture(TEXTURE, uv + vec2(-1.0, 1.0) * px).rgb;
	vec3 se = texture(TEXTURE, uv + vec2(1.0, 1.0) * px).rgb;
	vec3 m = texture(TEXTURE, uv).rgb;
	float l_nw = luma(nw);
	float l_ne = luma(ne);
	float l_sw = luma(sw);
	float l_se = luma(se);
	float l_m = luma(m);
	float l_min = min(l_m, min(min(l_nw, l_ne), min(l_sw, l_se)));
	float l_max = max(l_m, max(max(l_nw, l_ne), max(l_sw, l_se)));

	// Along the edge: across the steepest change of brightness, turned.
	vec2 dir = vec2(-((l_nw + l_ne) - (l_sw + l_se)), (l_nw + l_sw) - (l_ne + l_se));
	float reduce = max((l_nw + l_ne + l_sw + l_se) * 0.25 * REDUCE_MUL, REDUCE_MIN);
	float scale = 1.0 / (min(abs(dir.x), abs(dir.y)) + reduce);
	dir = clamp(dir * scale, vec2(-SPAN_MAX), vec2(SPAN_MAX)) * px;

	vec3 a = 0.5 * (
		texture(TEXTURE, uv + dir * (1.0 / 3.0 - 0.5)).rgb
		+ texture(TEXTURE, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
	vec3 b = a * 0.5 + 0.25 * (
		texture(TEXTURE, uv + dir * -0.5).rgb
		+ texture(TEXTURE, uv + dir * 0.5).rgb);
	float l_b = luma(b);
	COLOR = vec4((l_b < l_min || l_b > l_max) ? a : b, 1.0);
}
