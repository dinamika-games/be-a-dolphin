shader_type spatial;
// The noble pen shell, standing half in the sand of a meadow. Drawn over the
// water (which would hide it), veiled by as much sea as lies above it
// (INSTANCE_CUSTOM.x, in [0, 1]).
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 sea : source_color = vec3(0.1, 0.55, 0.6);

varying float veil;

void vertex() {
    VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
    veil = INSTANCE_CUSTOM.x;
}

void fragment() {
    vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
    vec4 colour = texture(atlas, UV, under_blur);
    ALBEDO = mix(colour.rgb, sea, veil);
    ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
    float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
    // (Gone, it must not hide what lies behind.)
    if (there < 0.01) {
        discard;
    }
    ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
