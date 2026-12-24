shader_type spatial;
// The shadow of a bird on the water (BirdShadows): a soft dark shape of a
// bird with spread wings, laid on the surface where the sun casts it (along
// `to_sun`, from the bird's height). Faint by day, gone at night and under
// the clouds of the jugo (`daylight`). Drawn after the water and what lies
// under it (render_priority 2), over them.
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled, world_vertex_coords;

global uniform vec3 to_sun;
global uniform float daylight;
uniform float strength = 0.32;

varying float high;

void vertex() {
	// The quad is 1 x 1 on (x, z): x across the wings, -z towards the head;
	// its middle is the bird, at its height.
	vec3 origin = MODEL_MATRIX[3].xyz;
	high = max(origin.y, 0.0);
	vec3 sun = normalize(to_sun);
	VERTEX.xz -= sun.xz * high / max(sun.y, 0.2);
	VERTEX.y = 0.08;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// The body, along the quad, and the wings across it, swept back and
	// tapering to their tips.
	float body = 1.0 - smoothstep(0.7, 1.0, length(vec2(p.x * 6.0, p.y * 1.25)));
	float tip = abs(p.x);
	float sweep = p.y + 0.1 - tip * 0.35;
	float wing = (1.0 - smoothstep(0.1, 0.24 * (1.0 - tip * 0.7) + 0.02, abs(sweep))) * (1.0 - smoothstep(0.85, 1.0, tip));
	// Softer the higher the bird (the sun is not a point).
	float soft = clamp(high / 60.0, 0.0, 0.6);
	float shape = clamp(max(body, wing), 0.0, 1.0) * (1.0 - soft * 0.6);
	ALBEDO = vec3(0.0, 0.05, 0.08);
	ALPHA = shape * strength * daylight;
}
