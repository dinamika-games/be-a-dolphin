shader_type spatial;
// The seahorse: it hangs upright in the seagrass, its tail curling and
// uncurling slowly, and its little dorsal fin beats so fast that it shimmers.
// Drawn over the water (which would hide it), veiled by the sea in here.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
// Below this height is the tail; behind this depth (to -Z) the dorsal fin.
uniform float tail_y = -0.02;
uniform float fin_z = -0.014;
uniform vec3 sea : source_color = vec3(0.1, 0.55, 0.6);
uniform float veil = 0.3;

void vertex() {
    VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
    float phase = INSTANCE_CUSTOM.x;
    vec3 v = VERTEX;
    if (v.y < tail_y) {
        // The tail curls forward, more towards its tip.
        float d = (tail_y - v.y) / 0.04;
        float curl = (0.6 + 0.4 * sin(TIME * 0.6 + phase * 6.283)) * d * d * 0.02;
        v.z += curl;
        v.y += curl * 0.4;
    }
    if (v.z < fin_z && abs(v.y) < 0.025) {
        v.x += sin(TIME * 40.0 + v.y * 400.0) * 0.0025 * ((fin_z - v.z) / 0.012);
    }
    VERTEX = v;
}

void fragment() {
    vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
    vec4 colour = texture(atlas, UV, under_blur);
    ALBEDO = mix(colour.rgb * 1.05, sea, veil);
    ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
    float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
    // (Gone, it must not hide what lies behind.)
    if (there < 0.01) {
        discard;
    }
    ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
