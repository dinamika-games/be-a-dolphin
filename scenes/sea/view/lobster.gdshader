shader_type spatial;
// The spiny lobster, rigged by LobsterRig: UV2 says which part a vertex
// belongs to (a leg or a feeler by number, -2 the fan of the tail, -1 the
// body) and how far along it.
//
// * The legs walk: each foot pushes back on the sand for three fifths of its
//   step, then lifts, folding at the knee, and swings forward. The steps run
//   in a wave from the back legs to the front, the two sides in opposite
//   step (`steps`). Standing, the legs only shift a little.
// * The antennae and antennules sway, bending more towards their tips.
// * In a tail flip the abdomen and the fan curl under at once.
//
// INSTANCE_CUSTOM: x where it is in its gait (a cycle a step), y how much it
// walks (0 to 1), z how far its tail is flipped (0 to 1), w its own phase.
// Drawn over the water (which would hide it), veiled by the sea above it.
render_mode blend_mix, depth_draw_always, cull_disabled, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

const int LEGS = 10;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 roots[16];
uniform vec3 tips[16];
uniform float steps[16];
uniform float swing = 0.5;
uniform float lift = 0.6;
uniform float knee = 0.45;
uniform float abdomen_from = 0.03;
uniform float flip = 1.5;
uniform vec3 sea : source_color = vec3(0.1, 0.5, 0.58);
uniform float veil = 0.35;

mat3 turn(vec3 axis, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    vec3 a = normalize(axis);
    return mat3(
        vec3(c + a.x * a.x * (1.0 - c), a.y * a.x * (1.0 - c) + a.z * s, a.z * a.x * (1.0 - c) - a.y * s),
        vec3(a.x * a.y * (1.0 - c) - a.z * s, c + a.y * a.y * (1.0 - c), a.z * a.y * (1.0 - c) + a.x * s),
        vec3(a.x * a.z * (1.0 - c) + a.y * s, a.y * a.z * (1.0 - c) - a.x * s, c + a.z * a.z * (1.0 - c)));
}

void vertex() {
    VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
    vec3 v = VERTEX;
    int part = int(floor(UV2.x + 0.5));
    float along = UV2.y;
    float gait = INSTANCE_CUSTOM.x;
    float walking = INSTANCE_CUSTOM.y;
    float flipped = INSTANCE_CUSTOM.z;
    float own = INSTANCE_CUSTOM.w;
    if (part >= 0 && part < LEGS) {
        vec3 hip = roots[part];
        vec3 foot = tips[part];
        float side = sign(hip.x);
        float c = fract(gait + steps[part]);
        // Pushing back on the sand, then lifted and swung forward.
        float sweep;
        float raised;
        if (c < 0.6) {
            sweep = mix(1.0, -1.0, c / 0.6);
            raised = 0.0;
        } else {
            float u = (c - 0.6) / 0.4;
            sweep = mix(-1.0, 1.0, smoothstep(0.0, 1.0, u));
            raised = sin(u * PI);
        }
        float idle = 0.06 * sin(TIME * 0.9 + float(part) * 1.7 + own * 6.283);
        // Turning about the up by a positive angle moves a right foot back.
        float forward = -(sweep * swing * walking + idle) * side;
        float up = raised * lift * walking;
        // The knee folds while the leg is lifted.
        vec3 bend = mix(hip, foot, knee);
        vec3 out_axis = vec3(0.0, 0.0, 1.0);
        if (along > knee) {
            v = bend + turn(out_axis, side * up * 0.9) * (v - bend);
        }
        // The hip lifts the leg (about the length of the body) and swings it
        // (about the up).
        v = hip + turn(out_axis, side * up) * (v - hip);
        v = hip + turn(vec3(0.0, 1.0, 0.0), forward) * (v - hip);
    } else if (part >= LEGS) {
        vec3 root = roots[part];
        float t = along * along;
        float yaw = t * 0.35 * sin(TIME * 0.8 + steps[part] * 4.0 + own * 6.283);
        float pitch = t * 0.2 * sin(TIME * 1.15 + steps[part] * 3.0 + own * 3.0);
        v = root + turn(vec3(0.0, 1.0, 0.0), yaw) * turn(vec3(1.0, 0.0, 0.0), pitch) * (v - root);
    }
    if ((part == -1 && v.z < abdomen_from) || part == -2) {
        // The abdomen curls under, more towards the fan.
        float w = clamp((abdomen_from - v.z) / 0.23, 0.0, 1.0);
        float curl = -flipped * flip * w + 0.05 * sin(TIME * 0.7 + own * 6.283) * w;
        vec3 pivot = vec3(0.0, -0.01, abdomen_from);
        v = pivot + turn(vec3(1.0, 0.0, 0.0), curl) * (v - pivot);
    }
    VERTEX = v;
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
