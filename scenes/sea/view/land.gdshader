shader_type spatial;
render_mode cull_back;

// The islands (DESIGN.md, section 15): pale karst stone by the sea and on the
// steep slopes, the dark green maquis and pines above, dry grass between.
// The vertex colour carries the mix (r: rock, g: green), set by the island builder.

uniform vec4 stone : source_color = vec4(0.6, 0.57, 0.5, 1.0);
uniform vec4 wet_stone : source_color = vec4(0.45, 0.44, 0.4, 1.0);
uniform vec4 maquis : source_color = vec4(0.25, 0.36, 0.18, 1.0);
uniform vec4 dry : source_color = vec4(0.62, 0.6, 0.38, 1.0);

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float steep = 1.0 - smoothstep(0.55, 0.85, normalize(world_normal).y);
	float green = clamp(COLOR.g + (noise(p * 0.08) - 0.5) * 0.6, 0.0, 1.0) * (1.0 - steep);
	vec3 ground = mix(dry.rgb, maquis.rgb, smoothstep(0.3, 0.7, green));
	vec3 rocky = stone.rgb * (0.85 + 0.25 * noise(p * 0.6));
	float bare = max(COLOR.r * (1.0 - smoothstep(1.0, 5.0, world_position.y)), steep);
	vec3 colour = mix(ground, rocky, clamp(bare, 0.0, 1.0));
	// The wet band just above the water, and the stone below it.
	colour = mix(wet_stone.rgb, colour, smoothstep(-0.2, 0.9, world_position.y));
	// Under the water the stone grows over with algae.
	colour = mix(colour, vec3(0.24, 0.3, 0.22), smoothstep(-0.5, -4.0, world_position.y));
	colour *= 0.85 + 0.3 * noise(p * 1.9);
	ALBEDO = colour;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
}
