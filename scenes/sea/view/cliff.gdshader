shader_type spatial;
// The high cliffs (Cliffs): the made blocks' own colour and relief (two
// looks, where rock.gdshader takes some twenty on these large faces), turned
// to the pale limestone of the rest of the coast, with its dark band of the
// spray, the wet stone and the foam at the water line, and the light of the
// open sky on the faces in their own shade.
render_mode cull_back;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform vec4 limestone : source_color = vec4(0.8, 0.78, 0.72, 1.0);
uniform vec4 spray_band : source_color = vec4(0.25, 0.25, 0.24, 1.0);
uniform vec4 foam : source_color = vec4(0.94, 0.97, 0.98, 1.0);
// How much of the made colour is kept over the limestone.
uniform float own = 0.4;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = world_position;
	vec3 made = texture(atlas, UV).rgb;
	float light = dot(made, vec3(0.3, 0.59, 0.11));
	vec3 stone = mix(limestone.rgb * light * 1.45, made, own);
	// Warmer and greyer in large patches, so that the blocks are not alike.
	float patches = texture(noise_map, p.xz * 0.004 + p.y * 0.002).r;
	stone *= mix(vec3(1.0), vec3(1.04, 0.97, 0.9), smoothstep(0.45, 0.7, patches));

	float wave = (texture(noise_map, p.xz * 0.012).r - 0.5) * 0.35;
	float above = p.y - wave;
	float band = smoothstep(-0.05, 0.1, above) * (1.0 - smoothstep(0.25, 0.6, above));
	vec3 colour = mix(stone, spray_band.rgb, band * 0.5);
	float wet = 1.0 - smoothstep(-0.25, 0.35, above);
	colour = mix(colour, colour * 0.62, wet);
	float swell = sin(TIME * 1.3 + p.x * 0.35 + p.z * 0.27) * 0.12;
	float froth = smoothstep(0.42, 0.62, texture(noise_map, p.xz * 0.08 + TIME * 0.02).r);
	float foamy = (1.0 - smoothstep(0.0, 0.22, abs(p.y - swell))) * froth;
	colour = mix(colour, foam.rgb, foamy * 0.8);

	NORMAL_MAP = texture(relief, UV).rgb;
	ALBEDO = colour;
	EMISSION = colour * 0.45 * (1.0 - max(world_normal.y, 0.0));
	ROUGHNESS = mix(0.9, 0.28, wet);
	SPECULAR = mix(0.2, 0.5, wet);
}
