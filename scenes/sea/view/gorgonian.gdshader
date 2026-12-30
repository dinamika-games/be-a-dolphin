shader_type spatial;
// The red sea fan (Paramuricea clavata), the made model, but no two alike.
// Each (INSTANCE_CUSTOM.x, its seed) has its own outline: a wavy line round
// the foot of the fan cuts what grows beyond it, so a fan is lopsided,
// notched or rounder (the branches grow out from the foot, so nothing is
// left floating), and the new ends turn yellow as the tips do. It is curved
// like a bowl or twisted a little, and sways in the current. Its form
// (INSTANCE_CUSTOM.y) is red, purple, red with yellow tips, or all yellow, as
// they grow in the Adriatic.
//
// The model stands on Y, its fan across Z. INSTANCE_CUSTOM.z is how much sea
// lies above it (to veil it): drawn over the water, which would hide it.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 sea : source_color = vec3(0.08, 0.45, 0.56);
uniform float height = 0.6;

varying float seed;
varying float form;
varying float veil;
varying vec2 fan;

float wave(float a, float s) {
    return 0.5 + 0.22 * sin(a * 2.0 + s * 17.0) + 0.17 * sin(a * 3.7 + s * 41.0)
        + 0.11 * sin(a * 6.3 + s * 73.0);
}

void vertex() {
    VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
    seed = INSTANCE_CUSTOM.x;
    form = INSTANCE_CUSTOM.y;
    veil = INSTANCE_CUSTOM.z;
    vec3 v = VERTEX;
    fan = vec2(v.z, v.y);
    float up = clamp(v.y / height, 0.0, 1.0);
    // A bowl, or a twist, by the seed.
    float bowl = (fract(seed * 7.13) - 0.5) * 0.3;
    v.x += bowl * (up * up) * height;
    float twist = (fract(seed * 3.31) - 0.5) * 0.5 * up;
    v.xz = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * v.xz;
    // The current sways it, the top most.
    v.x += sin(TIME * 0.6 + seed * 6.283 + v.y * 4.0) * 0.025 * up * up;
    VERTEX = v;
}

void fragment() {
    vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
    // The outline of this one, round its foot.
    float angle = atan(fan.x, fan.y);
    float reach = mix(0.3, 0.64, wave(angle, seed)) * height / 0.6;
    float r = length(fan);
    if (r > reach) {
        discard;
    }
    vec4 colour = texture(atlas, UV, under_blur);
    float luma = dot(colour.rgb, vec3(0.3, 0.55, 0.15));
    vec3 red = colour.rgb;
    vec3 purple = vec3(luma) * vec3(1.35, 0.45, 1.05);
    vec3 yellow = vec3(luma) * vec3(1.55, 1.2, 0.35);
    vec3 tinted = form < 0.25 ? red : (form < 0.5 ? purple : (form < 0.8 ? red : yellow));
    // Yellow tips at the ends, the new ones too, on the red with yellow tips.
    float tip = smoothstep(reach - 0.05, reach, r) + smoothstep(0.42, 0.6, r);
    if (form >= 0.5 && form < 0.8) {
        tinted = mix(tinted, yellow, clamp(tip, 0.0, 1.0));
    }
    ALBEDO = mix(tinted, sea, veil);
    ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
    float there = sea_fog_there(under_at, CAMERA_POSITION_WORLD);
    // (Gone, it must not hide what lies behind.)
    if (there < 0.01) {
        discard;
    }
    ALPHA = under_water_edge(NORMAL, VIEW, under_at) * there;
}
