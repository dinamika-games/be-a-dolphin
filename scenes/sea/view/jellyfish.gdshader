shader_type spatial;
// The mauve stinger (Pelagia noctiluca). The bell beats, a quick squeeze and a
// slow letting go, and grows taller as it squeezes.
//
// The tentacles of the nearest jellyfish hang on the chains of JellyRig: UV2
// says which chain a vertex hangs on and how far down, and `sim` holds the
// offsets of the chains' particles from hanging straight, a row for each
// (INSTANCE_CUSTOM: x its phase, y its row, z 1 when simulated, w how wide a
// pixel of the screen is there, in the model's units). The others,
// too far to see the difference, move by waves alone: every beat runs down
// the tentacles later the longer they are, and two slow waves run down each.
//
// The tentacles are thinner than a pixel: each is drawn at least this wide on
// the screen (`least_pixels`) and as much fainter, so that it shows as a soft
// line instead of a row of dots (as lines are smoothed).
//
// The edges glow softly, more on each beat. Drawn over the water (which would
// hide them), veiled by the sea in here.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// The light of the time of day on what the renderer does not light (WeatherView).
global uniform vec3 scene_light;

const int SEGMENTS = 10;

#include "res://scenes/sea/view/sea_fog.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D sim : filter_nearest;
uniform float chain_length[12];
// The time of the game, so that the bells beat with the simulation.
uniform float now = 0.0;
// The model's top of the bell, its rim and the tips of its tentacles (metres).
uniform float top_y = 0.024;
uniform float rim_y = -0.018;
uniform float tips_y = -0.161;
// The tentacles of the real ones are long: the model's are stretched by this.
uniform float stretch = 2.4;
uniform float beats = 0.3;
// How thick the thin tentacles are in the model (half), and how wide on the
// screen they are drawn at least.
uniform float thickness = 0.0008;
uniform float least_pixels = 1.5;
uniform vec3 glow : source_color = vec3(1.0, 0.62, 0.9);
uniform vec3 sea : source_color = vec3(0.05, 0.4, 0.58);
uniform float veil = 0.3;

varying float down;
varying float coverage;
varying float beat_here;

// A beat in [0, 1]: a quick squeeze over the first fifth, then a slow letting go.
float beat(float t) {
    float c = fract(t);
    return c < 0.2 ? smoothstep(0.0, 0.2, c) : 1.0 - smoothstep(0.2, 1.0, c);
}

vec3 offset_on(int chain, float d, int row) {
    float s = clamp(d / max(chain_length[chain], 0.01), 0.0, 1.0) * float(SEGMENTS - 1);
    int k = min(int(floor(s)), SEGMENTS - 2);
    vec3 a = texelFetch(sim, ivec2(chain * SEGMENTS + k, row), 0).xyz;
    vec3 b = texelFetch(sim, ivec2(chain * SEGMENTS + k + 1, row), 0).xyz;
    return mix(a, b, s - float(k));
}

void vertex() {
    float phase = INSTANCE_CUSTOM.x;
    float t = now * beats + phase;
    vec3 v = VERTEX;
    float squeeze = beat(t);
    if (v.y >= rim_y || UV2.x < 0.0) {
        // The bell: the rim squeezes most, the bell grows taller as it squeezes.
        float up = clamp((v.y - rim_y) / (top_y - rim_y), 0.0, 1.0);
        v.xz *= 1.0 - squeeze * 0.2 * (1.0 - 0.7 * up);
        v.y = top_y - (top_y - v.y) * (1.0 + squeeze * 0.22);
        down = 0.0;
    } else {
        // How far down the tentacle, 0 at the rim, 1 at the tip.
        float d = clamp((rim_y - v.y) / (rim_y - tips_y), 0.0, 1.0);
        down = d;
        v.y = rim_y - (rim_y - v.y) * stretch;
        if (INSTANCE_CUSTOM.z > 0.5) {
            v += offset_on(int(UV2.x + 0.5), UV2.y, int(INSTANCE_CUSTOM.y + 0.5));
        } else {
            float angle = atan(v.z, v.x);
            float late = beat(t - d * 0.8);
            v.xz *= 1.0 - squeeze * 0.2 - late * 0.3 * d;
            v.y -= late * d * 0.035;
            float flow = d * sqrt(d);
            float w1 = sin(now * 0.65 + phase * 6.283 - d * 6.0 + angle * 3.0);
            float w2 = cos(now * 0.42 + phase * 3.1 - d * 4.5 + angle * 2.0);
            v.x += (w1 * 0.03 + w2 * 0.012) * flow;
            v.z += (w2 * 0.03 - w1 * 0.012) * flow;
        }
    }
    // The whole jellyfish lifts a little on each beat.
    v.y += beat(t - 0.15) * 0.01;
    // A tentacle as wide on the screen as `least_pixels` at least, as much
    // fainter. A pixel there is this wide in the model.
    coverage = 1.0;
    if (down > 0.0) {
        float pixel = INSTANCE_CUSTOM.w;
        float extra = max(least_pixels * 0.5 * pixel - thickness, 0.0);
        v += NORMAL * extra;
        coverage = thickness / (thickness + extra);
    }
    beat_here = squeeze;
    VERTEX = v;
}

void fragment() {
    vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec4 colour = texture(atlas, UV);
    float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
    edge = edge * edge;
    vec3 seen = colour.rgb * 0.9 + glow * (edge * 0.45 + beat_here * 0.12);
    // The tips hang deeper: more of the sea between.
    ALBEDO = mix(seen, sea, veil + down * 0.25) * scene_light;
    ALBEDO = sea_fog(ALBEDO, sea * scene_light, world, CAMERA_POSITION_WORLD);
    // The bell is clearer in the middle and brighter at the edges; the
    // tentacles fade out to their tips.
    ALPHA = clamp(colour.a * 0.85 + edge * 0.35, 0.0, 1.0) * (1.0 - down * down * 0.55)
        * max(coverage, 0.12) * sea_fog_there(world, CAMERA_POSITION_WORLD);
}
