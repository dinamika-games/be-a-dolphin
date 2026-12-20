shader_type spatial;
// The noble pen shell, standing half in the sand of a meadow. Drawn over the
// water (which would hide it), veiled by as much sea as lies above it
// (INSTANCE_CUSTOM.x, in [0, 1]).
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 sea : source_color = vec3(0.1, 0.55, 0.6);

varying float veil;

void vertex() {
    veil = INSTANCE_CUSTOM.x;
}

void fragment() {
    vec4 colour = texture(atlas, UV);
    ALBEDO = mix(colour.rgb, sea, veil);
    ALPHA = 1.0;
}
