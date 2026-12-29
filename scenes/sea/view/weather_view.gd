class_name WeatherView
extends Node3D

## The time of day and the weather as they look (Weather, scenes/rules/):
## the sun crossing the sky from the east, a golden evening, a night under
## the moon with the stars; the bura clear and cold, the sea dark with gusts
## and white with crests; the jugo grey, with its long swell and the rain.
## It sets the sun, the sky, the haze and the exposure, and the shader
## globals that the water, the sea bed, the fish, the houses and the lights
## of the night read (project.godot, [shader_globals]). The lights of the
## night are NightLights.
##
## The night is dark by the exposure (it darkens every shader alike, the
## unshaded ones of the sea too); the lights make up for it with `light_gain`.

## The sun is this high at noon (radians).
const NOON := deg_to_rad(62.0)
## The moon stands here at night: towards the south-south-west, this high.
const MOON_AZIMUTH := deg_to_rad(200.0)
const MOON_HEIGHT := deg_to_rad(42.0)
## The exposure of the deepest night (of the day: 1).
const NIGHT_EXPOSURE := 0.6

const DAY_LIGHT := Color(1.0, 0.97, 0.9)
const LOW_SUN := Color(1.0, 0.6, 0.36)
const MOON_LIGHT := Color(0.62, 0.72, 1.0)
const DAY_AMBIENT := Color(0.62, 0.74, 0.88)
const EVENING_AMBIENT := Color(0.78, 0.62, 0.62)
const NIGHT_AMBIENT := Color(0.3, 0.38, 0.62)
const OVERCAST_AMBIENT := Color(0.66, 0.7, 0.74)
const DAY_HAZE := Color(0.72, 0.84, 0.95)
const EVENING_HAZE := Color(0.96, 0.7, 0.55)
const NIGHT_HAZE := Color(0.035, 0.06, 0.13)
const OVERCAST_HAZE := Color(0.56, 0.61, 0.64)
const BURA_HAZE := Color(0.78, 0.88, 0.99)

var environment := Environment.new()
var sun := DirectionalLight3D.new()
var sky_material := ShaderMaterial.new()
## The rain over the picture (a ColorRect of the screen, under the HUD).
var rain: ColorRect = null

var _shadows := true
var _sky_wait := 0.0


func _init() -> void:
    sky_material.shader = preload("res://scenes/sea/view/sky.gdshader")
    var sky := Sky.new()
    sky.sky_material = sky_material
    # The light from the sky is never read (the ambient light is one colour):
    # a small map of it is enough.
    sky.radiance_size = Sky.RADIANCE_SIZE_32
    environment.background_mode = Environment.BG_SKY
    environment.sky = sky
    # The light of the sky as one colour, and no reflections of it: keeping a
    # map of the sky up to date costs a weak graphics card a fifth of a frame.
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled = true
    environment.fog_mode = Environment.FOG_MODE_DEPTH
    environment.fog_depth_end = Sea.FOG_END
    environment.fog_density = 1.0
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    add_child(world_environment)
    sun.shadow_enabled = true
    # One split near Mira only: the shadows are a dear part of a frame, and
    # only the trees, the houses and the animals take them (not the sea).
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.directional_shadow_max_distance = 35.0
    add_child(sun)


## The rain, laid over the screen in `layer` (above the picture of the 3D).
func add_rain(layer: CanvasLayer) -> void:
    rain = ColorRect.new()
    rain.set_anchors_preset(Control.PRESET_FULL_RECT)
    rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/sea/view/rain.gdshader")
    rain.material = material
    rain.visible = false
    layer.add_child(rain)


## Where the sun is at this time of day: towards it, in the world (north is
## -z, east +x); it rises in the east, stands in the south at noon.
static func sun_direction(clock: float) -> Vector3:
    var angle := (clock - Weather.SUNRISE) * TAU
    var height := sin(angle) * NOON
    var azimuth := PI * 0.5 + angle
    return Vector3(cos(height) * sin(azimuth), sin(height), -cos(height) * cos(azimuth))


static func moon_direction() -> Vector3:
    return Vector3(
        cos(MOON_HEIGHT) * sin(MOON_AZIMUTH),
        sin(MOON_HEIGHT),
        -cos(MOON_HEIGHT) * cos(MOON_AZIMUTH)
    )


## How dark it is (0 by day, 1 in the deep night), from the clock.
static func darkness(clock: float) -> float:
    var up := sin((clock - Weather.SUNRISE) * TAU)
    return 1.0 - smoothstep(-0.25, 0.0, up)


## Sets the light, the sky, the haze and the globals for the clock and the
## weather now; `mira` is where she is (the world), for the water to clear
## round her in the murk.
func draw(weather: Weather, dt: float, mira := Vector3(0.0, 0.0, 1.0e5)) -> void:
    var up := sin((weather.clock - Weather.SUNRISE) * TAU)
    var daylight := smoothstep(-0.08, 0.25, up)
    var night := darkness(weather.clock)
    # Golden while the sun is low, both in the morning and in the evening.
    var golden := (1.0 - smoothstep(0.05, 0.45, up)) * smoothstep(-0.12, 0.04, up)
    var bura := weather.strength if weather.kind == "bura" else 0.0
    var jugo := weather.strength if weather.kind == "jugo" else 0.0

    # The light: the sun while it is up, the moon after.
    var to_light := sun_direction(weather.clock)
    var light := DAY_LIGHT.lerp(LOW_SUN, golden)
    var energy := 1.05 * smoothstep(-0.04, 0.2, up)
    if up < -0.04:
        to_light = moon_direction()
        light = MOON_LIGHT
        energy = 0.7 * night
    light = light.lerp(Color(0.92, 0.96, 1.0), bura * 0.5 * daylight)
    # Overcast, but Mira must stay easy to see under the water.
    energy *= 1.0 - 0.4 * jugo
    sun.light_color = light
    sun.light_energy = energy
    sun.look_at_from_position(Vector3.ZERO, -to_light, Vector3.UP)
    # No shadows by night or under the clouds (and a frame cheaper then).
    var shadows := energy > (0.3 if _shadows else 0.4) and jugo < (0.6 if _shadows else 0.5)
    if shadows != _shadows:
        _shadows = shadows
        sun.shadow_enabled = shadows

    var ambient := DAY_AMBIENT.lerp(EVENING_AMBIENT, golden * 0.6).lerp(NIGHT_AMBIENT, night)
    ambient = ambient.lerp(OVERCAST_AMBIENT * lerpf(1.0, 0.35, night), jugo)
    environment.ambient_light_color = ambient
    environment.ambient_light_energy = lerpf(0.6 + 0.6 * golden, 1.3, night) + 0.4 * jugo * daylight
    var haze := DAY_HAZE.lerp(EVENING_HAZE, golden * 0.7).lerp(NIGHT_HAZE, night)
    haze = haze.lerp(BURA_HAZE * lerpf(1.0, 0.1, night), bura * 0.6)
    haze = haze.lerp(OVERCAST_HAZE * lerpf(1.0, 0.08, night), jugo)
    environment.fog_light_color = haze
    # The jugo's mist closes in; the bura blows the air clear.
    environment.fog_depth_begin = Sea.FOG_BEGIN - 130.0 * jugo + 60.0 * bura - 60.0 * night
    var exposure := lerpf(1.0, NIGHT_EXPOSURE, night)
    environment.tonemap_exposure = exposure

    # The sky changes slowly: every quarter of a second is plenty.
    _sky_wait -= dt
    if _sky_wait <= 0.0:
        _sky_wait = 0.25
        var top := Color(0.3, 0.55, 0.85).lerp(Color(0.32, 0.36, 0.6), golden * 0.6)
        top = top.lerp(Color(0.01, 0.02, 0.06), night).lerp(haze * 0.8, jugo)
        sky_material.set_shader_parameter("top", top)
        sky_material.set_shader_parameter("horizon", haze)
        sky_material.set_shader_parameter("below", haze * Color(0.3, 0.45, 0.55))
        sky_material.set_shader_parameter("stars", night * (1.0 - jugo))
        sky_material.set_shader_parameter("clouds", jugo)

    var tint := Color(1, 1, 1).lerp(Color(1.06, 0.95, 0.88), golden * 0.7)
    tint = tint.lerp(Color(0.85, 0.95, 1.05), bura).lerp(Color(0.68, 0.8, 0.78), jugo)
    tint = tint.lerp(Color(0.8, 0.88, 1.0), night)
    # What the renderer does not light (the sea bed, the life under the water,
    # the far trees) takes the light of the time of day here.
    var lit := Color(1, 1, 1).lerp(Color(1.0, 0.86, 0.72), golden * 0.8)
    lit = lit.lerp(Color(0.9, 0.93, 0.96), jugo).lerp(Color(0.5, 0.62, 0.95), night)
    var wind: Vector2 = Weather.WINDS.get(weather.kind, Vector2(0.0, 1.0))
    RenderingServer.global_shader_parameter_set("to_sun", to_light)
    RenderingServer.global_shader_parameter_set(
        "sun_colour", Vector3(light.r, light.g, light.b) * clampf(energy / 1.05, 0.15, 1.0)
    )
    RenderingServer.global_shader_parameter_set("sky_colour", Vector3(haze.r, haze.g, haze.b))
    RenderingServer.global_shader_parameter_set("daylight", daylight * (1.0 - 0.7 * jugo))
    RenderingServer.global_shader_parameter_set("night", night)
    RenderingServer.global_shader_parameter_set("light_gain", 1.0 / exposure)
    RenderingServer.global_shader_parameter_set("sea_tint", Vector3(tint.r, tint.g, tint.b))
    RenderingServer.global_shader_parameter_set("scene_light", Vector3(lit.r, lit.g, lit.b))
    RenderingServer.global_shader_parameter_set("mira_at", mira)
    RenderingServer.global_shader_parameter_set(
        "mira_clear", 0.5 * maxf(jugo, 0.6 * maxf(night, golden))
    )
    RenderingServer.global_shader_parameter_set("swell", 0.45 * jugo)
    RenderingServer.global_shader_parameter_set("whitecaps", bura + 0.3 * jugo)
    # (x, z of the world: the rules' y is north, the world's -z.)
    RenderingServer.global_shader_parameter_set("wind", Vector2(wind.x, -wind.y))

    if rain != null:
        rain.visible = jugo > 0.02
        if rain.visible:
            var material := rain.material as ShaderMaterial
            material.set_shader_parameter("amount", jugo)
