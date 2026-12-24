shader_type spatial;
// The light of a lamp on the water at night (NightLights): a long wavering
// streak from the foot of the lamp towards the camera, as lights on a
// harbour do; or, for a boat, a pool of its light on the water ahead. A flat
// quad laid on the water, turned to the camera here, added to the picture.
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled, world_vertex_coords;

global uniform float night;
global uniform float light_gain;
uniform vec3 colour : source_color = vec3(1.0, 0.7, 0.4);
uniform float strength = 0.6;
// A pool (round, under a boat's lamp) rather than a streak.
uniform bool pool = false;

varying vec2 along;
varying float own;

void vertex() {
	// The quad is 1 x 1 on the plane (x, z), its middle on the instance.
	vec3 origin = MODEL_MATRIX[3].xyz;
	own = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float width = length(MODEL_MATRIX[0].xyz);
	float length_ = length(MODEL_MATRIX[2].xyz);
	vec3 local = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
	along = vec2(local.x, local.z) + 0.5;
	if (!pool) {
		vec2 to_camera = normalize(CAMERA_POSITION_WORLD.xz - origin.xz + vec2(1e-4));
		vec2 across = vec2(-to_camera.y, to_camera.x);
		vec2 at = origin.xz + across * local.x * width + to_camera * (local.z + 0.5) * length_;
		VERTEX = vec3(at.x, 0.07, at.y);
	} else {
		VERTEX.y = 0.07;
	}
}

void fragment() {
	float lit = clamp(night * 1.2, 0.0, 1.0);
	float shine;
	if (pool) {
		float r = length(along - 0.5) * 2.0;
		shine = pow(max(1.0 - r, 0.0), 2.0);
	} else {
		// Brightest at the foot of the lamp, thinning towards the camera,
		// broken into the moving bands of the small waves.
		float side = 1.0 - smoothstep(0.0, 0.5, abs(along.x - 0.5) * (1.6 - along.y));
		float fade = (1.0 - along.y) * (1.0 - along.y);
		float bands = 0.55 + 0.45 * sin(along.y * 60.0 - TIME * 2.3 + own * 30.0) * sin(along.x * 9.0 + TIME * 1.7);
		shine = side * fade * bands;
	}
	ALBEDO = colour * shine * strength * lit * light_gain;
}
