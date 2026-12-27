shader_type spatial;
render_mode cull_disabled;

// The nets of the sea, from their models (assets/models/net.glb and
// ghost_net.glb: the floats and the ropes, and the netting on alpha cards),
// moved by the water in the vertex shader, cheaply: by the position of the
// vertex alone, a few waves of sines.
//
// * A fishing net (`hanging`) hangs from its line of floats at the top: the
//   farther down, the more it goes with the water (its weighted line at the
//   bottom a little less), less at its ends, where it is tied. It flutters
//   like a flag: waves run along it, and it bellies out with the current; the
//   whole net rises and falls with the swell.
// * A ghost net (not `hanging`) is a heap, tangled and lost: it stirs a
//   little, its top the most.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float alpha_cut = 0.0;
// The netting lets light through (the models give it as emission).
uniform float glow = 0.0;
uniform bool hanging = true;
// The top of the net (the floats), its bottom and its half length, in the
// model's metres.
uniform float top = 4.3;
uniform float bottom = 0.0;
uniform float half_length = 10.0;
// How far the netting flutters and bellies out, at its most (metres).
uniform float flutter = 0.6;
uniform float belly = 1.0;
// A ghost net: how high it is, and how far it stirs (metres).
uniform float height = 0.95;
uniform float stir = 0.1;

void vertex() {
	vec3 v = VERTEX;
	float t = TIME;
	// Each net its own time, by where it is.
	float own = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.23;
	if (hanging) {
		float down = clamp((top - v.y) / max(top - bottom, 0.01), 0.0, 1.0);
		float weight = down * (1.0 - 0.3 * down);
		float along = clamp(v.x / half_length, -1.0, 1.0);
		float tied = 0.35 + 0.65 * (1.0 - along * along);
		float wave = sin(v.x * 0.55 - t * 1.6 + own) + 0.45 * sin(v.x * 1.7 + v.y * 1.2 - t * 2.6 + own);
		v.z += (wave * flutter + belly * (1.0 - along * along)) * weight * tied;
		// It is pulled up a little where it bellies out (it hardly stretches).
		v.y += abs(wave) * flutter * 0.25 * weight * tied;
		v.y += 0.06 * sin(t * 1.2 + v.x * 0.15 + own);
	} else {
		float up = clamp(v.y / height, 0.0, 1.0);
		float amount = stir * (0.3 + 0.7 * up);
		v.x += sin(t * 0.9 + v.y * 2.3 + v.z * 0.8 + own) * amount;
		v.z += sin(t * 0.8 + v.x * 1.1 + v.y * 1.7 + own) * amount;
		v.y += sin(t * 0.7 + v.x * 1.3 + own) * amount * 0.4 * up;
	}
	VERTEX = v;
}

void fragment() {
	vec4 texel = texture(atlas, UV);
	ALBEDO = texel.rgb;
	if (alpha_cut > 0.0) {
		ALPHA = texel.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	}
	EMISSION = texel.rgb * glow;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
