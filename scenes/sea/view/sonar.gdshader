shader_type canvas_item;

// The cave as Mira's sonar shows it (CaveView): black and white only, dark
// everywhere, the walls soft white where the echoes of her clicks come back
// from them, and nothing behind them. One pass over the picture, from the
// rules' cave itself: the passages are capsules (Cave), melted together, so
// that the walls are where their distance is zero.
//
// After how echolocation is drawn in games (the echo pulse of Perception,
// the sonar of Ecco the Dolphin): an expanding ring, a bright front where it
// meets the walls, an afterglow that fades, and a faint memory of the walls
// once heard. Here the ring runs along the passages (round corners, never
// through the rock): each capsule knows where a click's echo comes into it
// and how far it ran by then (Caves.click).
//
// The rules plane: x east, y north. The picture turns with Mira: she swims up.

const int CAPSULES = 40;
const int CLICKS = 3;
const int LIGHTS = 8;
const int FINDS = 4;
const float MELT = 3.0;

// Each capsule: from (xy), to (zw); its radius, whether its walls were heard,
// whether it is on the glowing way out.
uniform vec4 capsules[CAPSULES];
uniform vec4 capsule_info[CAPSULES];
uniform int capsule_count = 0;
// Each click: where (xy), how long ago (z), and whether there is one (w);
// for each of its capsules: where the echo comes in (xy), how far it ran (z).
uniform vec4 clicks[CLICKS];
uniform vec4 click_entries[120];
uniform float echo_speed = 45.0;
uniform float echo_reach = 60.0;
// The light falling in: where (xy), how far it reaches (z), how bright (w;
// above 0.5 a mouth, which glows when she turns back).
uniform vec4 lights[LIGHTS];
uniform int light_count = 0;
// What the cave holds: where (xy), what (z: 0 conger, 1 lobsters, 2 lost
// thing, 3 air), and which way it lies (w, radians).
uniform vec4 finds[FINDS];
uniform int find_count = 0;

// The picture: its middle in the rules plane, which way is up (radians from
// the north, clockwise), how many metres it is high, and its width / height.
uniform vec2 eye = vec2(0.0);
uniform float eye_heading = 0.0;
uniform float view_height = 55.0;
uniform float aspect = 1.7778;
// Mira: where, which way, how far her tail beats, how much bigger than in
// life she is drawn, her breath, and whether she turns back (1).
uniform vec2 mira = vec2(0.0);
uniform float mira_heading = 0.0;
uniform float tail = 0.0;
uniform float mira_size = 2.2;
uniform float breath = 1.0;
uniform float breath_low = 0.0;
// From black (0) to the full sonar (1).
uniform float fade = 1.0;
// Smooth noise, seamless, 32 metres across at 1.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;

float n2(vec2 p) {
	return texture(noise, p * 0.03125).r;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
	return length(pa - ba * h);
}

float melt(float a, float b) {
	float h = max(MELT - abs(a - b), 0.0) / MELT;
	return min(a, b) - h * h * MELT * 0.25;
}

// From a frame turned to `heading` (clockwise from the north; y ahead, x to
// the right) into the rules plane.
vec2 from_frame(vec2 q, float heading) {
	vec2 ahead = vec2(sin(heading), cos(heading));
	vec2 right = vec2(ahead.y, -ahead.x);
	return right * q.x + ahead * q.y;
}

vec2 to_frame(vec2 v, float heading) {
	vec2 ahead = vec2(sin(heading), cos(heading));
	vec2 right = vec2(ahead.y, -ahead.x);
	return vec2(dot(v, right), dot(v, ahead));
}

// Mira from above, in her own frame (y ahead, x right), in metres.
float dolphin(vec2 q) {
	q /= mira_size;
	// The body: thickest before the middle, slim to the tail and to the
	// head (round about its middle line, as wide as at the nearest point).
	float along = clamp(q.y, -0.95, 1.0);
	float width = mix(0.07, 0.22, smoothstep(-1.0, 0.1, along));
	width *= 1.0 - smoothstep(0.5, 1.05, along) * 0.6;
	float body = length(q - vec2(0.0, along)) - width;
	// The beak.
	float beak = segment(q, vec2(0.0, 0.9), vec2(0.0, 1.18)) - 0.045;
	// The flippers, swept back.
	vec2 f = vec2(abs(q.x), q.y);
	float flipper = segment(f, vec2(0.16, 0.4), vec2(0.42, 0.1)) - 0.05;
	// The flukes, beating to the sides.
	vec2 t = q - vec2(0.0, -0.95);
	t.x -= tail * 0.12;
	vec2 tf = vec2(abs(t.x), t.y);
	float fluke = segment(tf, vec2(0.0, 0.02), vec2(0.3, -0.16)) - 0.06;
	float shape = min(min(body, beak), min(flipper, fluke));
	return shape * mira_size;
}

void fragment() {
	// Where this pixel is in the rules plane.
	vec2 local = (UV - 0.5) * vec2(aspect, 1.0) * view_height;
	local.y = -local.y;
	vec2 p = eye + from_frame(local, eye_heading);
	float pixel = view_height * SCREEN_PIXEL_SIZE.y;

	// The rock: the melted capsules, roughened (the rules keep Mira off the
	// smooth walls; the roughness is about a metre).
	// How far each click's echo ran to here, by the passages: the least
	// over the capsules of where it came into each and on from there (inside
	// the rock, the farther capsules count less), so that it has no seams.
	float d = 1e5;
	float nearest = 1e5;
	int near = 0;
	vec3 far = vec3(1e5);
	for (int k = 0; k < CAPSULES; k++) {
		if (k >= capsule_count) {
			break;
		}
		vec4 c = capsules[k];
		float dk = segment(p, c.xy, c.zw) - capsule_info[k].x;
		d = k == 0 ? dk : melt(d, dk);
		if (dk < nearest) {
			nearest = dk;
			near = k;
		}
		float aside = max(dk, 0.0) * 2.0;
		for (int j = 0; j < CLICKS; j++) {
			if (clicks[j].w > 0.5) {
				vec4 entry = click_entries[j * CAPSULES + k];
				far[j] = min(far[j], entry.z + length(p - entry.xy) + aside);
			}
		}
	}
	d += (n2(p * 0.7) - 0.5) * 1.6 + (n2(p * 2.3 + 17.0) - 0.5) * 0.6;

	// The wall: a soft band where the water meets the rock, and a short glow
	// into the rock (the sound goes no farther).
	float wall = d < 0.0 ? exp(-(d * d) / 0.9) : exp(-d / 1.3);
	// The grain of the echoes off the rough rock.
	float grain = 0.5 + 1.0 * n2(p * 5.0 + 3.0);

	// The clicks: how lit the wall is here, and the ring in the water.
	float lit = 0.0;
	float ring = 0.0;
	for (int j = 0; j < CLICKS; j++) {
		vec4 click = clicks[j];
		if (click.w < 0.5) {
			continue;
		}
		float behind = click.z * echo_speed - far[j];
		float reach = 1.0 - smoothstep(echo_reach * 0.55, echo_reach, far[j]);
		// A bright front, soft on both sides, then an afterglow that fades.
		float front = exp(-(behind * behind) / 6.0);
		float glow = smoothstep(-1.0, 4.0, behind) * exp(-max(behind, 0.0) / (echo_speed * 0.8));
		lit = max(lit, (front * 0.9 + glow * 0.7) * reach);
		// The ring in the open water, thin and faint, fading as it goes.
		float r = exp(-(behind * behind) / 1.5) * reach * (1.0 - click.z / 3.0);
		ring = max(ring, r * smoothstep(0.0, -2.5, d) * 0.22);
	}
	float heard = capsule_info[near].y;
	float way = capsule_info[near].z;
	float pulse = 0.5 + 0.5 * sin(TIME * 3.2);
	float brightness = wall * grain * (lit * 1.25 + heard * 0.16);
	// The way out glows when her breath runs low.
	brightness += wall * way * breath_low * (0.25 + 0.35 * pulse);
	brightness += ring;

	// The light falling in through the mouths and the cracks in the roof:
	// soft pools in the water, shimmering.
	float water = smoothstep(1.5, -1.0, d);
	for (int k = 0; k < LIGHTS; k++) {
		if (k >= light_count) {
			break;
		}
		vec4 l = lights[k];
		float r = length(p - l.xy) / l.z;
		float shimmer = 0.7 + 0.6 * n2(p * 0.9 + vec2(TIME * 0.6, TIME * 0.4));
		float pool = exp(-r * r * 2.2) * l.w * shimmer;
		brightness += pool * mix(0.3, 1.0, water) * (1.0 + breath_low * pulse * step(0.5, l.w));
	}

	// What the cave holds, seen by the echoes (and faintly without them).
	for (int k = 0; k < FINDS; k++) {
		if (k >= find_count) {
			break;
		}
		vec4 f = finds[k];
		vec2 q = to_frame(p - f.xy, f.w);
		float shape = 1e5;
		if (f.z < 0.5) {
			// A conger asleep, curled.
			float s = q.x;
			float y = q.y - sin(s * 1.3) * 0.5;
			float thick = mix(0.3, 0.1, smoothstep(-2.4, 2.4, s));
			shape = (abs(s) < 2.4 ? abs(y) : length(vec2(abs(s) - 2.4, y))) - thick;
		} else if (f.z < 1.5) {
			// Lobsters: bodies and long feelers.
			for (int m = 0; m < 3; m++) {
				vec2 r = q - vec2(float(m) * 1.4 - 1.4, float(m % 2) * 0.9);
				float lobster = (length(vec2(r.x / 0.25, r.y / 0.6)) - 1.0) * 0.25;
				float feelers = min(
						segment(r, vec2(0.1, 0.5), vec2(0.6, 1.7)),
						segment(r, vec2(-0.1, 0.5), vec2(-0.6, 1.7))) - 0.03;
				shape = min(shape, min(lobster, feelers));
			}
		} else if (f.z < 2.5) {
			// A lost lantern, glinting now and then.
			vec2 b = abs(q) - vec2(0.35, 0.5);
			shape = length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.08;
			float glint = pow(max(0.0, sin(TIME * 1.7)), 12.0);
			float star = exp(-length(q) * 1.2) * (exp(-abs(q.x) * 8.0) + exp(-abs(q.y) * 8.0));
			brightness += star * glint * 0.9;
		} else {
			// A pocket of air under the roof: a silver light, rippling.
			float r = length(q);
			float rings = 0.5 + 0.5 * sin(r * 3.0 - TIME * 2.0);
			brightness += exp(-r * r / 14.0) * (0.4 + 0.3 * rings);
			continue;
		}
		float body = exp(-max(shape, 0.0) * max(shape, 0.0) / 0.03);
		brightness += body * (lit * 1.2 + 0.08);
	}

	// Mira, white, with a soft halo, and her breath as an arc around her.
	vec2 m = to_frame(p - mira, mira_heading);
	float dm = dolphin(m);
	brightness += smoothstep(pixel * 1.5, -pixel, dm) * 1.2 + exp(-max(dm, 0.0) / 0.5) * 0.2;
	float around = length(m);
	float angle = atan(m.x, m.y) / 6.2831853;
	angle = angle < 0.0 ? angle + 1.0 : angle;
	float band = exp(-((around - 5.6) / 0.18) * ((around - 5.6) / 0.18));
	float full = step(angle, breath);
	brightness += band * (full * mix(0.3, 0.3 + 0.6 * pulse, breath_low) + 0.06);

	// Soft, and darker to the edges; a fine grain over all, as on a screen.
	float v = 1.0 - exp(-brightness * 1.3);
	vec2 c = UV - 0.5;
	v *= 1.0 - dot(c, c) * 0.9;
	v += (n2(UV * vec2(480.0, 270.0) + TIME * 37.0) - 0.5) * 0.03;
	COLOR = vec4(vec3(clamp(v, 0.0, 1.0) * fade), 1.0);
}
