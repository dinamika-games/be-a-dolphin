shader_type spatial;
// Cheap on purpose: it covers most of the screen. The waves are two scrolling
// samples of a noise normal map; it is unshaded, with the glitter of the sun
// and the light of the sky worked out here.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// The surface of the sea seen from above (DESIGN.md, section 15): clear
// turquoise over the sand of the bays, deep blue in the open, foam along the
// coasts, small waves, the glitter of the sun; more see-through straight below
// and more of a mirror towards the horizon.

// The signed distance to the coast (metres, positive at sea) over the region.
uniform sampler2D distances : filter_linear, repeat_disable;
uniform vec2 half_size = vec2(2324.0, 3618.0);
uniform vec4 shallow : source_color = vec4(0.1, 0.6, 0.64, 1.0);
uniform vec4 middle : source_color = vec4(0.03, 0.38, 0.56, 1.0);
uniform vec4 deep : source_color = vec4(0.01, 0.16, 0.34, 1.0);
uniform vec4 foam_colour : source_color = vec4(0.95, 0.98, 1.0, 1.0);
uniform float time_scale = 1.0;
// Seamless noise, and the same as a normal map (made in sea.gd).
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float wave_strength = 0.12;
// Towards the sun, in the world, and the colours of the sun and of the sky.
uniform vec3 to_sun = vec3(0.0, 0.7, 0.7);
uniform vec3 sun_colour = vec3(1.0, 0.97, 0.9);
uniform vec3 sky_colour = vec3(0.72, 0.84, 0.95);
// What was drawn before the water (the sea bed, the rocks, the land): how
// deep the water is right there, so that it thins out and foams where it
// meets them instead of lying on them like a sheet of jelly.
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
// The water is this deep (metres) before it shows its full colour.
uniform float clearing = 1.6;
// The boats under way nearest the camera (Sea._draw_wakes): where each is
// and which way it heads (x, z, ahead x, ahead z), its length and how fast
// it goes of its cruise.
uniform int wake_count = 0;
// The legs of the rock arches (x, z, radius at the water; a negative radius
// for none): with the coast, where the water may meet rock. Elsewhere what is
// just below the surface is an animal (Mira herself), not rock.
uniform vec4 arch_legs[8];
// Where the players swim (x, z of each): what is just below the surface
// there is a dolphin, not rock.
uniform vec4 players = vec4(1e9);
uniform vec4 wake_places[6];
uniform vec4 wake_shapes[6];

varying vec3 world_position;

// The foam a boat leaves: the churned trail behind its stern, the two arms
// of its wake opening behind it at some 19 degrees, and the wave along its
// bow, all broken up by the noise (grain) and fading away behind it.
float wake_at(vec2 p, vec4 place, vec4 shape, float grain) {
	vec2 to = p - place.xy;
	float half_length = shape.x * 0.5;
	// From the stern backwards (negative along the hull).
	float behind = -dot(to, place.zw) - half_length;
	float reach = shape.x * (1.5 + 2.5 * shape.y);
	if (behind < -shape.x || behind > reach) {
		return 0.0;
	}
	float aside = abs(place.z * to.y - place.w * to.x);
	float fade = (1.0 - smoothstep(0.0, reach, behind)) * shape.y;
	float broken = smoothstep(0.35, 0.65, grain);
	// The trail, a little narrower than the boat, spreading.
	float beam = shape.x * 0.08 + max(behind, 0.0) * 0.05;
	float trail = (1.0 - smoothstep(beam * 0.4, beam, aside)) * step(0.0, behind);
	trail *= broken * (1.0 - smoothstep(0.0, reach * 0.6, behind));
	// The arms, thin.
	float arm_at = (behind + half_length) * 0.35;
	float arm = (1.0 - smoothstep(0.0, 0.35 + behind * 0.015, abs(aside - arm_at))) * step(-half_length, behind);
	arm *= mix(0.4, 1.0, broken);
	// The bow wave along the fore half of the hull.
	float bow = (1.0 - smoothstep(0.0, 0.5, abs(aside - shape.x * 0.1)))
		* smoothstep(-shape.x, -shape.x * 0.9, behind) * (1.0 - smoothstep(-half_length, -shape.x * 0.25, behind));
	return clamp(max(trail * 0.7, arm * 0.45) * fade + bow * 0.4 * broken * shape.y, 0.0, 1.0);
}

float dist_at(vec2 xz) {
	vec2 uv = vec2((xz.x + half_size.x) / (2.0 * half_size.x), (xz.y + half_size.y) / (2.0 * half_size.y));
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 2000.0;
	}
	return texture(distances, uv).r;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * time_scale;
	// The swell, calmer by the coast, where the rocks and the land would
	// show the water rising and falling against them as one sheet.
	float calm = smoothstep(5.0, 40.0, dist_at(world_position.xz));
	VERTEX.y += (sin(world_position.x * 0.08 + t * 0.9) + sin(world_position.z * 0.06 + t * 0.7)) * 0.08 * calm;
}

void fragment() {
	float t = TIME * time_scale;
	vec2 p = world_position.xz;
	float d = dist_at(p);

	// The normal of the small waves: two layers drifting across each other.
	vec2 n1 = texture(wave_map, p * 0.06 + vec2(t * 0.02, t * 0.011)).xy * 2.0 - 1.0;
	vec2 n2 = texture(wave_map, p * 0.17 - vec2(t * 0.03, -t * 0.024)).xy * 2.0 - 1.0;
	vec2 slope = (n1 + n2 * 0.6) * wave_strength;
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 view = normalize(CAMERA_POSITION_WORLD - world_position);

	// The colour by the depth below.
	float shelf = smoothstep(0.0, 70.0, d);
	float open = smoothstep(60.0, 320.0, d);
	vec3 colour = mix(mix(shallow.rgb, middle.rgb, shelf), deep.rgb, open);

	// How deep the water is below this point, down to what was drawn there.
	float below = 1000.0;
	float scene_depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	if (scene_depth < 1.0) {
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth * 2.0 - 1.0, 1.0);
		behind.xyz /= behind.w;
		vec3 bottom = (INV_VIEW_MATRIX * vec4(behind.xyz, 1.0)).xyz;
		below = max(world_position.y - bottom.y, 0.0);
	}
	float rocky = 1.0 - smoothstep(3.0, 9.0, d);
	for (int k = 0; k < 8; k++) {
		vec4 leg = arch_legs[k];
		if (leg.z > 0.0) {
			rocky = max(rocky, 1.0 - smoothstep(leg.z + 3.0, leg.z + 8.0, distance(p, leg.xy)));
		}
	}
	rocky *= smoothstep(2.5, 4.0, min(distance(p, players.xy), distance(p, players.zw)));
	below = mix(1000.0, below, rocky);
	float thin = 1.0 - smoothstep(0.0, clearing, below);
	// Over rock right under the surface, the water is the clear turquoise
	// of the shallows whatever the depth around it.
	colour = mix(colour, shallow.rgb * 1.15, thin);

	// Foam along the coast, broken by the waves.
	// Only a narrow line of surf at the coast, not over the low land behind it.
	float surf = (1.0 - smoothstep(-0.5, 2.0, d)) * smoothstep(-4.0, -1.5, d);
	float foam = surf * smoothstep(0.45, 0.75, texture(noise_map, p * 0.05 + vec2(t * 0.02, 0.0)).r + 0.2);
	// Where the water laps against rock: a line of foam at the touch,
	// eaten into by the noise and drifting, and bands of it washing in.
	float touch = 1.0 - smoothstep(0.0, 0.35, below);
	float erode = texture(noise_map, p * 0.31 + vec2(t * 0.05, -t * 0.03)).r;
	foam = max(foam, touch * smoothstep(0.25, 0.6, erode + touch * 0.4) * 0.9);
	float washing = fract(below * 1.6 - t * 0.35);
	float wash = (1.0 - smoothstep(0.2, 1.2, below)) * smoothstep(0.75, 0.95, washing) * smoothstep(0.35, 0.65, erode);
	foam = max(foam, wash * 0.6);
	// The wakes, faded out where a pixel grows too large for their thin
	// lines (far off they would only flicker).
	float sharp = 1.0 - smoothstep(0.25, 0.8, length(fwidth(p)));
	if (wake_count > 0) {
		float grain = texture(noise_map, p * 0.45 + vec2(t * 0.04, 0.0)).r;
		for (int k = 0; k < wake_count; k++) {
			foam = max(foam, wake_at(p, wake_places[k], wake_shapes[k], grain) * sharp);
		}
	}
	foam = clamp(foam, 0.0, 0.85);

	// See-through straight below in the shallows, a mirror at a glancing view.
	float facing = clamp(dot(n, view), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 4.0);
	float clear = mix(0.55, 0.8, shelf);
	// Far off, the water is opaque, so nothing has to be drawn below it there.
	float far = smoothstep(250.0, 350.0, length(CAMERA_POSITION_WORLD.xz - world_position.xz));
	ALPHA = clamp(mix(clear, 1.0, max(fresnel, far)) * (1.0 - 0.85 * thin) + foam, 0.0, 1.0);
	// The sky in the water towards the horizon, and the glitter of the sun.
	vec3 lit = mix(colour * (0.55 + 0.45 * max(dot(n, to_sun), 0.0)), sky_colour * 0.9, fresnel * 0.6);
	// Fine sparkles of the sun, not patches.
	float glitter = pow(max(dot(reflect(-to_sun, n), view), 0.0), 300.0);
	// Broken into grains by a fine noise drifting with the waves.
	float grains = smoothstep(0.62, 0.72, texture(noise_map, p * 0.9 + vec2(t * 0.15, -t * 0.1)).r);
	glitter = min(glitter * grains * 2.0, 1.2);
	ALBEDO = mix(lit, foam_colour.rgb * 0.95, foam) + sun_colour * glitter * (1.0 - foam);
}
