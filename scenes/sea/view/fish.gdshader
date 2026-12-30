shader_type spatial;
// The made fish, no two alike, swimming with their bodies.
//
// * A wave runs down the body from the head and grows to the tail, quicker
//   and wider the faster the fish swims; a flatfish ripples up and down.
// * Each fish (INSTANCE_CUSTOM.x, its own number in [0, 1)) has its own
//   shade, brightness and mottling.
// * Dark backs and pale bellies, as real fish have, and a silver flash when
//   one turns its side to the sun, which makes a shoal glitter.
//
// INSTANCE_CUSTOM.y is how fast it swims (0 to 1 of its top speed). The
// models face +Z: `head` and `tail` are their ends.
render_mode cull_back, unshaded, shadows_disabled;

#include "res://scenes/sea/view/under_water.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float head = 0.15;
uniform float tail = -0.15;
uniform bool flatfish = false;
// Towards the sun or the moon (WeatherView).
global uniform vec3 to_sun;
uniform float flash = 0.55;

varying float own;
varying vec3 at;

float hash(vec3 p) {
    return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float mottle(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(hash(i), hash(i + vec3(1, 0, 0)), f.x);
    float b = mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x);
    float c = mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x);
    float d = mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x);
    return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

void vertex() {
    VERTEX = under_water_shift(MODEL_MATRIX, VERTEX, TIME);
    own = INSTANCE_CUSTOM.x;
    float swim = clamp(INSTANCE_CUSTOM.y, 0.0, 1.2);
    float span = head - tail;
    // 0 at the head, 1 at the tip of the tail.
    float back = clamp((head - VERTEX.z) / span, 0.0, 1.0);
    float bend = back * back;
    float wave = sin(back * 5.0 - TIME * (7.0 + 9.0 * swim) - own * 6.283);
    float amount = span * (0.035 + 0.075 * swim) * bend;
    if (flatfish) {
        VERTEX.y += wave * amount * 0.8;
    } else {
        VERTEX.x += wave * amount;
        // The head turns a little against the tail.
        VERTEX.x -= sin(-TIME * (7.0 + 9.0 * swim) - own * 6.283) * span * 0.01 * (1.0 - back);
    }
    at = VERTEX / span;
}

void fragment() {
    vec3 under_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    if (sea_fog_gone(under_at, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) {
        discard;
    }
    float under_blur = under_water_blur(under_at, CAMERA_POSITION_WORLD);
    vec3 colour = texture(atlas, UV, under_blur).rgb;
    // Its own shade and brightness.
    float shade = (fract(own * 7.31) - 0.5) * 0.16;
    colour = mix(colour, colour.gbr, max(shade, 0.0)) * (0.86 + 0.28 * fract(own * 3.17));
    colour = mix(colour, colour.brg, max(-shade, 0.0));
    // Its own mottling.
    colour *= 0.88 + 0.24 * mottle(at * 9.0 + own * 31.0);
    // Dark back, pale belly; the sun on it, and a flash of silver.
    vec3 normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
    vec3 view = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
    float up = normal.y;
    colour *= mix(1.12, 0.78, smoothstep(-0.5, 0.8, up));
    float sun = max(dot(normal, to_sun), 0.0);
    colour *= 0.62 + 0.5 * sun;
    float glint = pow(max(dot(reflect(-view, normal), to_sun), 0.0), 18.0);
    ALBEDO = colour + vec3(0.85, 0.92, 1.0) * glint * flash;
    ALBEDO = under_water(ALBEDO, under_at, CAMERA_POSITION_WORLD);
}
