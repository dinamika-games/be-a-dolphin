shader_type spatial;
// The shadow of what swims on the sea bed below it (BedShadows): a soft dark
// oval, cast along the sun bent steeper by the water, fainter and wider the
// higher above the bed the swimmer is. Drawn before the water
// (render_priority -1), which then veils it as it veils the bed, its surf
// and all. Gone at night and under the clouds of the jugo (`daylight`).
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled, cull_disabled, world_vertex_coords;

global uniform vec3 to_sun;
global uniform float daylight;
uniform float strength = 0.38;

varying float above;

void vertex() {
	// The quad is 1 x 1 on (x, z), along the swimmer (-z its head); its
	// middle is the swimmer; INSTANCE_CUSTOM.r is how high the bed is there.
	vec3 origin = MODEL_MATRIX[3].xyz;
	float bed = INSTANCE_CUSTOM.r;
	above = max(origin.y - bed, 0.0);
	// The sun's rays bend down entering the water (about 3/4 as slanted).
	vec3 sun = normalize(to_sun);
	vec2 slant = sun.xz / max(sun.y, 0.25) * 0.75;
	// Wider the higher (the light comes from all of the sky, not a point).
	vec3 middle = vec3(origin.x, 0.0, origin.z);
	VERTEX.xz = middle.xz + (VERTEX.xz - middle.xz) * (1.0 + above * 0.12) - slant * above;
	VERTEX.y = bed + 0.12;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float shape = 1.0 - smoothstep(0.3, 1.0, length(p));
	float fade = 1.0 - smoothstep(2.0, 12.0, above);
	ALBEDO = vec3(0.0, 0.06, 0.08);
	ALPHA = shape * fade * strength * daylight;
}
