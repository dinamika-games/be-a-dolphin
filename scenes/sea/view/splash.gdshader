shader_type spatial;
// The water flung up by a splash in the sea (Splashes), as on the loading
// screen (loading_splash.gdshader): each piece of water is an instance of a
// small square facing the camera, thrown and pulled down again by its weight.
//
// * the crown: tongues of water thrown out and up all around; the drops of a
//   tongue start together, those at its foot slower, so that it stretches,
//   and the noise tears it into lace and then shreds;
// * the spray: fine drops flung higher, streaked along their flight;
// * the mist: big, soft, faint puffs over the foot, hanging a little longer.
//
// In its own frame the dolphin goes to -Z: the water leans that way.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, skip_vertex_transform;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

// The time since the splash (seconds), and how big it is (1: usual).
uniform float since = 0.0;
uniform float strength = 1.0;
// How fast the water goes along with the dolphin (metres per second).
uniform float lean = 1.6;
// Another splash, other drops.
uniform float seed = 0.0;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;

const int TONGUES = 14;
const int TONGUE_DROPS = 9;
const int SPRAY = 110;
const float GRAVITY = 9.8;

varying vec2 v;
varying flat float mist;
varying flat float shown;
varying flat float bright;
// How far the piece is torn (0 to 1), and where in the noise it lies.
varying flat float torn;
varying flat vec2 patch_at;

float hash(float n) {
	return fract(sin(n * 12.9898 + seed) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID);
	vec3 start;
	vec3 speed;
	float radius;
	float delay = 0.0;
	float gravity = GRAVITY;
	float streak = 0.16;
	mist = 0.0;
	bright = 0.7 + 0.3 * hash(id + 9.1);
	if (INSTANCE_ID < TONGUES * TONGUE_DROPS) {
		float tongue = floor(id / float(TONGUE_DROPS));
		// From the foot of the tongue (0) to its tip (1).
		float along = (id - tongue * float(TONGUE_DROPS)) / float(TONGUE_DROPS - 1);
		float around = (tongue + 0.6 * hash(tongue + 2.0)) / float(TONGUES) * TAU;
		vec3 out_there = vec3(cos(around), 0.0, sin(around));
		float up = 3.6 + 2.4 * hash(tongue + 4.0);
		float away = 1.1 + 1.0 * hash(tongue + 6.0);
		speed = (out_there * away + vec3(0.0, up, 0.0)) * mix(0.4, 1.0, along);
		speed += (vec3(hash(id), hash(id + 1.0), hash(id + 2.0)) - 0.5) * 0.45;
		start = out_there * 0.35;
		radius = mix(0.30, 0.13, along) * (0.75 + 0.5 * hash(id + 5.0));
	} else if (INSTANCE_ID < TONGUES * TONGUE_DROPS + SPRAY) {
		float around = hash(id + 1.0) * TAU;
		vec3 out_there = vec3(cos(around), 0.0, sin(around));
		speed = out_there * (0.4 + 2.6 * hash(id + 2.0)) + vec3(0.0, 3.0 + 4.4 * hash(id + 3.0), 0.0);
		start = out_there * 0.4 * hash(id + 4.0);
		radius = 0.012 + 0.03 * pow(hash(id + 5.0), 2.0);
		mist = 0.5;
		delay = 0.1 * hash(id + 6.0);
		streak = 0.3;
	} else {
		mist = 1.0;
		float around = hash(id + 1.0) * TAU;
		vec3 out_there = vec3(cos(around), 0.0, sin(around));
		speed = out_there * 1.1 * hash(id + 2.0) + vec3(0.0, 1.0 + 1.6 * hash(id + 3.0), 0.0);
		start = out_there * 0.5 * hash(id + 4.0) + vec3(0.0, 0.15, 0.0);
		radius = 0.4 + 0.35 * hash(id + 5.0);
		gravity = 2.6;
		streak = 0.0;
	}
	float t = since - delay;
	speed = speed * sqrt(strength) + vec3(0.0, 0.0, -lean);
	vec3 at = start * strength + speed * t - vec3(0.0, 0.5 * gravity * t * t, 0.0);
	vec3 going = speed - vec3(0.0, gravity * t, 0.0);
	radius *= sqrt(strength);
	torn = clamp(t / 0.95, 0.0, 1.0);
	patch_at = vec2(hash(id + 11.0), hash(id + 12.0));
	if (mist < 0.75) {
		// The drops shrink as they break up; back in the water they are gone.
		radius *= smoothstep(0.0, 0.05, t) * (1.0 - 0.3 * smoothstep(0.2, 1.1, t));
		shown = smoothstep(-0.12, 0.04, at.y) * (1.0 - smoothstep(1.2, 1.45, since));
	} else {
		radius *= 0.6 + 1.3 * t;
		shown = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.15, 1.0, t)) * 0.34;
	}
	if (t <= 0.0 || shown <= 0.0) {
		radius = 0.0;
	}
	// Facing the camera, long along the flight as it is seen.
	vec3 seen = (VIEW_MATRIX * MODEL_MATRIX * vec4(going, 0.0)).xyz;
	float fast = length(seen.xy);
	vec2 ahead = fast > 0.01 ? seen.xy / fast : vec2(0.0, 1.0);
	float longer = 1.0 + min(fast * streak, 1.8);
	v = VERTEX.xy * 2.0;
	vec2 corner = ahead * v.x * radius * longer + vec2(-ahead.y, ahead.x) * v.y * radius;
	VERTEX = (VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0)).xyz + vec3(corner, 0.0);
	// A little towards the camera, so that the water does not cut it off straight.
	VERTEX.z += radius;
}

void fragment() {
	float d = length(v);
	if (mist > 0.75) {
		float soft = max(0.0, 1.0 - d);
		ALBEDO = vec3(0.94, 0.985, 1.0) * scene_light;
		ALPHA = soft * soft * (3.0 - 2.0 * soft) * shown;
	} else if (mist < 0.25) {
		// White water torn by the noise: thick in the middle at first, then
		// lace, then shreds; a little blue where it is thin.
		float n = texture(noise_map, v * vec2(0.10, 0.22) + patch_at).r * 0.6
			+ texture(noise_map, v * 0.5 + patch_at.yx).r * 0.4;
		float body = (1.0 - d) * 1.1 + (n - 0.5) * 2.4 - torn * 1.05 + 0.1;
		float thick = smoothstep(0.0, 0.9, body);
		ALBEDO = mix(vec3(0.62, 0.86, 0.93), vec3(1.0), clamp(thick + bright - 0.6, 0.0, 1.0)) * scene_light;
		ALPHA = smoothstep(0.0, 0.22, body) * smoothstep(1.0, 0.8, d) * mix(0.55, 0.95, thick) * shown;
	} else {
		// White water, a little blue where the light goes through it.
		vec3 colour = mix(vec3(1.0), vec3(0.66, 0.88, 0.95), (1.0 - bright) + 0.25 * d);
		ALBEDO = colour * scene_light;
		ALPHA = smoothstep(1.0, 0.55, d) * shown * 0.92;
	}
}
