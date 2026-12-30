// What the water does to whatever lies under it, seen from above: the
// shaders of the sea bed, its plants and animals, and the fish include it.
// Games do this per object rather than by blurring the picture behind the
// water (the Compatibility renderer gives no blurred copy of it): the light
// loses its red first, then its green, the longer its way through the water
// (after Beer and Lambert, as the absorption of Unreal's single-layer water
// and the depth fog of Crest); colour and contrast fade; the textures soften
// with the depth (a mip bias); the edges thin out; and the shapes waver a
// little, as if seen through the waves. What is drawn only up to a distance
// comes out of the haze of the sea (sea_fog.gdshaderinc).
#include "res://scenes/sea/view/sea_fog.gdshaderinc"

// How much of each colour the water takes per metre of the way (clear water
// of the Adriatic: red goes first).
uniform vec3 water_takes = vec3(0.2, 0.055, 0.04);
// The colour the water itself gives back towards the eye.
uniform vec3 water_glow : source_color = vec3(0.1, 0.55, 0.6);
// How fast that colour fills the way (per metre).
uniform float water_glows = 0.13;
// The light of the time of day on what is not lit by the renderer
// (WeatherView): white by day, warm in the evening, dim and blue at night.
global uniform vec3 scene_light;
// The surf along the coasts (as water.gdshader draws it), laid over what lies
// under the water: these things are drawn after the water, so that it does
// not hide them, and would otherwise show through its foam. The signed
// distance to the coast and the noise of the sea, shared (Sea._build_sea).
global uniform sampler2D sea_distances : filter_linear, repeat_disable;
global uniform sampler2D sea_noise : filter_linear_mipmap, repeat_enable;
global uniform vec2 sea_half_size;
global uniform float night;
global uniform float light_gain;

// How much surf foam covers the water above `world` (0 to 0.85).
float under_water_surf(vec3 world) {
	vec2 uv = (world.xz + sea_half_size) / (2.0 * sea_half_size);
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	float d = texture(sea_distances, uv).r;
	float surf = (1.0 - smoothstep(-0.5, 2.0, d)) * smoothstep(-4.0, -1.5, d);
	if (surf <= 0.0) {
		return 0.0;
	}
	float froth = texture(sea_noise, world.xz * 0.05 + vec2(TIME * 0.02, 0.0)).r + 0.2;
	return min(surf * smoothstep(0.45, 0.75, froth), 0.85);
}

// How deep a point lies (metres; 0 above the water).
float under_water_depth(vec3 world) {
	return max(-world.y, 0.0);
}

// The way of the light from the point up to the surface and on to the eye,
// through the water (metres; capped at a grazing look).
float under_water_way(vec3 world, vec3 camera) {
	float depth = under_water_depth(world);
	vec3 to_eye = normalize(camera - world);
	return depth / max(to_eye.y, 0.2) + depth * 0.5;
}

// A vertex moved a little, as if seen through the waves: more the deeper it
// lies. In the model's own frame, which may be turned and scaled alike.
vec3 under_water_shift(mat4 model, vec3 vertex, float time) {
	vec3 world = (model * vec4(vertex, 1.0)).xyz;
	float depth = min(under_water_depth(world), 6.0);
	vec2 waver = vec2(
		sin(world.z * 0.9 + time * 1.6) + 0.5 * sin(world.x * 2.1 - time * 2.3),
		sin(world.x * 0.8 - time * 1.3) + 0.5 * sin(world.z * 1.9 + time * 2.0)
	) * 0.022 * depth;
	float size = max(length(model[0].xyz), 0.0001);
	return vertex + transpose(mat3(model)) * vec3(waver.x, 0.0, waver.y) / (size * size);
}

// How much softer its textures are (a mip bias), the more water lies between.
float under_water_blur(vec3 world, vec3 camera) {
	return clamp(under_water_way(world, camera) * 0.22, 0.0, 2.5);
}

// Its colour as seen through the water.
vec3 under_water(vec3 seen, vec3 world, vec3 camera) {
	float way = under_water_way(world, camera);
	if (way <= 0.0) {
		return seen;
	}
	vec3 kept = exp(-water_takes * way);
	// Colour and contrast fade with the way.
	float grey = dot(seen, vec3(0.3, 0.59, 0.11));
	float fade = clamp(way / 16.0, 0.0, 0.6);
	seen = mix(seen, vec3(grey), fade * 0.6);
	seen = mix(seen, vec3(grey * 0.6 + 0.12), fade * 0.35);
	// The water lights up the way in front of it: dark things turn sea-green,
	// not black.
	float glow = 1.0 - exp(-way * water_glows);
	// (Lit by the time of day once under the surface.)
	seen = mix(seen * kept, water_glow, glow) * mix(vec3(1.0), scene_light, min(way * 2.0, 1.0));
	seen = sea_fog(seen, water_glow * scene_light, world, camera);
	// Under the surf, the foam over it (at night it glows a little).
	float foam = under_water_surf(world);
	if (foam > 0.0) {
		vec3 froth = mix(vec3(0.9) * scene_light, vec3(0.3, 0.85, 1.0) * light_gain * 0.25, night);
		seen = mix(seen, froth, foam);
	}
	return seen;
}

// Its edges thin out in the water: the less it faces the eye, the more of the
// water shows through (for the shaders that blend).
float under_water_edge(vec3 normal, vec3 view, vec3 world) {
	float deep = clamp(under_water_depth(world) / 2.5, 0.0, 1.0);
	float facing = abs(dot(normalize(normal), normalize(view)));
	return mix(1.0, smoothstep(0.0, 0.45, facing), deep * 0.85);
}
