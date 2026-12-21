class_name Sea
extends Node3D

## The open sea (DESIGN.md, sections 2 and 13): a region in 3D, Mira in it
## seen from high above and behind, everyone who lives there, and the HUD.
## The rules are the World (scenes/rules/); this scene only feeds it what the
## player does and draws what it holds.
##
## Run with `-- --no-camera` to swim with the keyboard. The test scenes
## (scenes/tests/) instance this scene with the settings below: a new voyage,
## the bot at the fins, or Mira right in front of something to look at.

const REGION := "res://data/regions/losinj/region.tres"
const SAVE := "user://voyage.json"
## Things farther than this are not drawn.
const DRAW_REACH := 450.0
## The detailed dolphin model is used this near; farther, the light one, posed less often.
const CLOSE_REACH := 90.0
## Fish are drawn this near only.
const FISH_REACH := 160.0
const FISH_COLOURS := {
    "mullet": Color(0.62, 0.66, 0.7),
    "sea_bream": Color(0.78, 0.8, 0.78),
    "sardine": Color(0.45, 0.62, 0.75),
    "garfish": Color(0.4, 0.65, 0.55),
    "flatfish": Color(0.72, 0.65, 0.5),
    "hake": Color(0.55, 0.56, 0.6),
}
## The game is drawn at 1920 x 1080 and scaled up to the screen as a whole
## (project.godot, window/stretch/mode="viewport"), in one copy: a 4K screen
## would cost four times as much to fill. When the frame rate drops anyway, the
## 3D is drawn with fewer lines still, down to this share.
const LEAST_SHARE := 0.6
## The set nets of the fishermen: off these places, this far out (metres).
const NETS := ["south_cape", "krivica"]
const NETS_OUT := 45.0
## The length of a set net (net.glb), with a marker buoy at each end.
const NET_LENGTH := 20.0
## The wrecks: the model, off which place, how far from the coast (so deep
## that the wreck stays under the water), and turned how much from along it.
const WRECKS := [
    ["roman_wreck", "outer_coast", 75.0, 0.5],
    ["steamship_wreck", "srakane", 110.0, -0.4],
]
## What lies beside a wreck on the bed: the model, where (in the wreck's own
## metres), its size and how it lies (its turn about x, y and z).
const BESIDE_WRECKS := {
    "roman_wreck": [["anchor", Vector3(4.2, 0.3, -5.0), 1.0, Vector3(0.0, 0.8, 1.45)]],
    "steamship_wreck": [["sailor_box", Vector3(-5.5, 0.6, 8.0), 2.5, Vector3(0.1, 0.5, 0.15)]],
}
## How deep the wrecks are sunk into the sand.
const WRECK_SUNK := 0.8
## The haze begins this far from the camera and hides everything at the end.
const FOG_BEGIN := 220.0
const FOG_END := 800.0
## The animals and the boats are drawn only this near; the haze hides them past it.
const CREATURES_DRAWN_TO := 320.0

## The summer sun of the morning, from the south-east.
const SUN_ROTATION := Vector3(-0.8378, 2.618, 0.0)
## The griffon vultures of Cres circle high over their cliffs (DESIGN.md,
## sections 1 and 2): a landmark seen from afar, with no part in the rules.
const VULTURES := 3
## Oki sits on the rocks this far below the surface, drawn this many times
## its size (as the small life is).
const OCTOPUS_DEPTH := -0.8
const OCTOPUS_SIZE := 2.0
## Jegi is drawn this many times its size (as the octopuses are).
const EEL_SIZE := 2.0
const OCTOPUS_SHADER := preload("res://scenes/sea/view/octopus.gdshader")

## Start a new voyage instead of going on with the saved one.
@export var new_voyage := false
## Keep the voyage in user://voyage.json (the test scenes leave it alone).
@export var saves := true
## The bot plays by itself (and never saves), at this pace: few, typical or
## many supermans.
@export var autopilot := false
@export_enum("few", "typical", "many") var pace := "typical"
## Start right in front of something to look at: a place, a character, one
## of the small life (jelly, seahorse, pen_shell, lobster, gorgonian,
## crevice, octopus), litter, castaway for a child just fallen off a sailing boat,
## coast:<place> for the coast nearest to the place, pier:<n> for the side of
## the n-th pier, or lighthouse:<n> for the n-th lighthouse
## (Islands.LIGHTHOUSES).
@export var start_at := ""
## Show the HUD (the test scenes of the views hide it, to see the sea).
@export var shows_hud := true

var world: World = null
var controls: SwimControls = null
var bot: Bot = null
var camera := Camera3D.new()
## The 3D is drawn here (with the camera), smaller than the screen when the
## frames come too slowly, and shown on the screen with its edges smoothed
## (_build_smoothing).
var view := SubViewport.new()
var mira: DolphinModel = null

var _views: Dictionary = {}  # Creature -> Node3D
var _thing_views: Array[Node3D] = []
var _water := MeshInstance3D.new()
var _sea_bed := MeshInstance3D.new()
## Where the camera is (ChaseCamera: kept out of the land and the cliffs).
var _chase: ChaseCamera = null
var _splashes: Array[Node3D] = []
var _hud: Hud = null
var _frame := 0

## The share of the screen's lines that the 3D is drawn with (see LEAST_SHARE).
var _quality := 1.0
var _slow := 0.0
var _fast := 0.0
## Towards the sun: the light shines along the sun's -Z.
var _to_sun := Basis.from_euler(SUN_ROTATION) * Vector3(0, 0, 1)

var _noises := {}

var _vultures: Array[Node3D] = []
var _vulture_centre := Vector3.ZERO
## The fish of each kind are drawn together, as one multimesh: by their model
## (assets/models/<kind>.glb, see Models.fish_mesh) or, until it exists, as a
## tinted shape.
var _fish_views := {}
var _small_life: SmallLife
## The rigged octopuses among the characters (Oki), by creature.
var _octopuses: Dictionary = {}


func _ready() -> void:
    _set_up_resolution()
    var data: RegionData = load(REGION)
    world = World.new(data, MissionRunner.load_catalog(), int(Time.get_unix_time_from_system()))
    if saves and not new_voyage and FileAccess.file_exists(SAVE):
        var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
        if saved is Dictionary:
            world.from_dict(saved)
    world.begin()
    if start_at != "":
        _start_at(start_at)
    if autopilot:
        bot = Bot.new(pace)
    controls = SwimControls.new(get_node_or_null("/root/Vision/Service"))

    _build_environment()
    var islands := Islands.new()
    add_child(islands)
    islands.build(world.region)
    islands.trees.camera = camera
    var rocks := CoastRocks.new()
    add_child(rocks)
    rocks.build(world.region, islands)
    _build_sea()
    _build_vultures()
    _build_nets()
    _build_wrecks()
    mira = DolphinModel.new(Swimmer.LENGTH, true, Color(0.44, 0.52, 0.6))
    add_child(mira)
    _chase = ChaseCamera.new(world.region, islands.cliffs, world.swimmer.heading)
    camera.fov = 58.0
    # Nothing past the fog is drawn.
    camera.far = FOG_END + 150.0
    camera.near = 0.3
    _build_view()
    view.add_child(camera)
    camera.make_current()
    _build_fish()
    var seagrass := Seagrass.new()
    add_child(seagrass)
    seagrass.build(world, _noise(false))
    _small_life = SmallLife.new()
    _small_life.camera = camera
    add_child(_small_life)
    _small_life.build(world)
    for id: String in _small_life.homes:
        seagrass.clear.append(_small_life.homes[id]["at"])
    var vets := Vets.new()
    add_child(vets)
    vets.build(world, islands, camera)
    # The crevices are only known once the small life is built.
    if start_at in ["crevice", "octopus", "jegi", "oki"]:
        _start_at(start_at)

    _build_smoothing()
    var layer := CanvasLayer.new()
    add_child(layer)
    _hud = Hud.new()
    _hud.sea = self
    layer.add_child(_hud)
    _hud.visible = shows_hud


## For screenshots: Mira starts a few metres from a place, a character, the
## first jellyfish ("jelly"), seahorse ("seahorse"), pen shell ("pen_shell")
## lobster ("lobster") or sea fan ("gorgonian"), or a child just fallen off a
## sailing boat ("castaway"), facing it; or fainted ("vet").
func _start_at(what: String) -> void:
    if what == "vet":  # Hurt too badly at once: the nearest veterinarian treats her.
        world.care.hurt(world, Care.HEALTH)
        return
    # coast:<place>: off the coast nearest to the place, facing it.
    if what.begins_with("coast:") and world.region.has_place(what.substr(6)):
        var at := world.region.place(what.substr(6))
        for k in 400:
            if world.region.distance(at) < 18.0:
                break
            at -= world.region.away_from_coast(at) * 2.0
        world.swimmer.position = at
        var toward := -world.region.away_from_coast(at)
        world.swimmer.heading = atan2(toward.x, toward.y)
        world.swimmer.speed = 0.0
        return
    var target := Vector2.INF
    # Far enough to see the whole of somebody big (the ferry).
    var away := 6.0
    # pier:<n>: off its side, looking at it and at the harbour behind.
    if what.begins_with("pier:") and int(what.substr(5)) < world.region.piers.size():
        var pier: Dictionary = world.region.piers[int(what.substr(5))]
        var out: Vector2 = pier["out"]
        var middle: Vector2 = pier["root"] + out * 14.0
        var from := middle + Vector2(-out.y, out.x) * 24.0 + out * 10.0
        if world.region.is_land(from):
            from = middle - Vector2(-out.y, out.x) * 24.0 + out * 10.0
        world.swimmer.position = from
        var to := middle - from
        world.swimmer.heading = atan2(to.x, to.y)
        world.swimmer.speed = 0.0
        return
    if what.begins_with("lighthouse:") and int(what.substr(11)) < Islands.LIGHTHOUSES.size():
        target = (
            Islands
            . lighthouse_spot(world.region, Islands.LIGHTHOUSES[int(what.substr(11))][1], 4.0)[0]
        )
        away = 40.0
    if what == "jelly" and not world.drifters.jellies.is_empty():
        target = world.drifters.jellies[0]
    elif what == "seahorse" and not world.drifters.seahorses.is_empty():
        target = world.drifters.seahorses[0]
    elif what == "pen_shell" and not world.drifters.pen_shells.is_empty():
        target = world.drifters.pen_shells[0]
    elif what == "lobster" and not world.drifters.lobsters.is_empty():
        target = world.drifters.lobsters[0]
    elif what == "crevice" and _small_life != null and not _small_life.crevices.is_empty():
        # The one farthest out, clear of the cliffs.
        target = _small_life.crevices[0]
        for crevice in _small_life.crevices:
            if world.region.distance(crevice) > world.region.distance(target):
                target = crevice
        away = 5.0
    elif what == "octopus" and _small_life != null and not _small_life.octopuses.is_empty():
        target = _small_life.octopuses[0].position
        away = 4.0
    elif what == "litter":
        # The nearest piece of litter (strewn ahead of Mira when there is none).
        if not world.things.any(func(thing: Dictionary) -> bool: return thing["kind"] == "litter"):
            world.scatter(
                "litter", world.swimmer.position + world.swimmer.forward() * 14.0, 14, 9.0
            )
        for thing in world.things:
            var at: Vector2 = thing["position"]
            var nearer := (
                at.distance_to(world.swimmer.position) < target.distance_to(world.swimmer.position)
            )
            if thing["kind"] == "litter" and (target == Vector2.INF or nearer):
                target = at
        away = 5.0
    elif what in ["crevice", "octopus"]:
        return
    elif what == "gorgonian" and not world.drifters.gorgonians.is_empty():
        target = world.drifters.gorgonians[0]
    elif what == "castaway":
        target = world.fall_overboard(world.character("sailing_1")).position
        # Not so near that she takes hold of Mira at once.
        away = 8.0
    elif world.characters.has(what):
        target = world.character(what).position
        away = maxf(away, world.character(what).length * 0.8)
        if _small_life != null and _small_life.homes.has(what):
            target = _small_life.homes[what]["at"]
    elif world.region.has_place(what):
        target = world.region.place(what)
    if target == Vector2.INF:
        push_error("No place, character, jelly or seahorse called %s" % what)
        return
    for angle in range(0, 360, 30):
        var from := target - Vector2.from_angle(deg_to_rad(angle)) * away
        if not world.region.is_land(from):
            world.swimmer.position = from
            var to := target - from
            world.swimmer.heading = atan2(to.x, to.y)
            world.swimmer.speed = 0.0
            return


func _unhandled_input(event: InputEvent) -> void:
    controls.on_input(event)
    if event.is_action_pressed("ui_cancel"):
        _save()
        get_tree().quit()


## The game is drawn at 1920 x 1080 (see LEAST_SHARE).
func _set_up_resolution() -> void:
    _apply_resolution()


func _apply_resolution() -> void:
    var screen := get_viewport().get_visible_rect().size
    view.size = Vector2i(roundi(screen.x * _quality), roundi(screen.y * _quality))


## The 3D view: the same world as the screen's, drawn by the camera into a
## picture of its own, which _build_smoothing puts on the screen. The edges
## are smoothed by FXAA there, not by multisampling: on the weak graphics card
## the game is made for, MSAA costs a fifth to a third of a frame.
func _build_view() -> void:
    view.world_3d = get_viewport().find_world_3d()
    view.msaa_3d = Viewport.MSAA_DISABLED
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    view.audio_listener_enable_3d = true
    add_child(view)
    _apply_resolution()
    # The screen itself draws no 3D: only the picture and the HUD.
    get_viewport().disable_3d = true


## The picture of the 3D on the screen, under the HUD, its jagged edges
## smoothed (FXAA, fxaa.gdshader) as it is stretched over the screen: one
## pass that draws it anyway, and it smooths the edges the shaders draw too
## (the foam, the coast), which multisampling would not.
func _build_smoothing() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 0
    add_child(layer)
    var picture := TextureRect.new()
    picture.texture = view.get_texture()
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_SCALE
    picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    picture.set_anchors_preset(Control.PRESET_FULL_RECT)
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/sea/view/fxaa.gdshader")
    picture.material = material
    layer.add_child(picture)


## Where a point of the world shows on the screen (the 3D view may be drawn
## smaller than the screen).
func to_screen(point: Vector3) -> Vector2:
    var screen := get_viewport().get_visible_rect().size
    return camera.unproject_position(point) * screen / Vector2(view.size)


## When the frames come too slowly for a few seconds (under 30 a second, the
## least the game needs), the 3D is drawn with fewer lines; when they come fast
## again for a long while, with more.
func _keep_frame_rate(delta: float) -> void:
    if delta > 1.0 / 28.0:
        _slow += delta
        _fast = 0.0
    else:
        _fast += delta
        _slow = maxf(0.0, _slow - delta * 0.5)
    if _slow > 2.0 and _quality > LEAST_SHARE:
        _quality = maxf(LEAST_SHARE, _quality - 0.1)
        _slow = 0.0
        _apply_resolution()
    elif _fast > 20.0 and _quality < 1.0 and delta < 1.0 / 45.0:
        _quality = minf(1.0, _quality + 0.1)
        _fast = 0.0
        _apply_resolution()


func _process(delta: float) -> void:
    _keep_frame_rate(delta)
    var dt := minf(delta, 0.1)
    var supermans := controls.take_supermans()
    var bank := controls.bank()
    var holding := controls.holding()
    if bot != null:
        bot.decide(world, dt)
        supermans += bot.supermans
        bank = bot.bank
        holding = bot.holding
    world.step(dt, supermans, bank, holding)
    for event in world.take_events():
        _on_event(event)
    _draw_mira(dt)
    _draw_creatures(dt)
    _draw_fish()
    _small_life.draw(dt)
    _draw_things()
    _draw_splashes(dt)
    _follow(dt)
    _circle_vultures(dt)


func _on_event(event: Dictionary) -> void:
    _hud.on_event(event)
    match str(event["kind"]):
        "stroke":
            mira.stroke()
        "leap", "splash", "caught", "ram", "tagged":
            _splash(
                event.get("at", world.swimmer.position), 1.0 if event["kind"] != "splash" else 1.6
            )
        "mission_done", "rest", "level", "rescued":
            _save()


func _save() -> void:
    if not saves or autopilot:
        return
    # Written whole to a new file first, then moved over the old one.
    var temporary := SAVE + ".new"
    var file := FileAccess.open(temporary, FileAccess.WRITE)
    if file == null:
        push_warning("Cannot write the voyage to %s" % temporary)
        return
    file.store_string(JSON.stringify(world.to_dict(), "  "))
    file.close()
    DirAccess.rename_absolute(
        ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(SAVE)
    )


func _build_environment() -> void:
    var sky_material := ShaderMaterial.new()
    sky_material.shader = preload("res://scenes/sea/view/sky.gdshader")
    sky_material.set_shader_parameter("to_sun", _to_sun)
    var sky := Sky.new()
    sky.sky_material = sky_material
    # The light from the sky changes never: a small map of it is enough.
    sky.radiance_size = Sky.RADIANCE_SIZE_32
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = sky
    # The light of the sky as one colour, and no reflections of it: keeping a
    # map of the sky up to date costs a weak graphics card a fifth of a frame.
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.74, 0.88)
    environment.ambient_light_energy = 0.6
    environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled = true
    environment.fog_mode = Environment.FOG_MODE_DEPTH
    environment.fog_light_color = Color(0.72, 0.84, 0.95)
    # The haze of a summer morning hides the far sea, so that it need not be drawn.
    environment.fog_depth_begin = FOG_BEGIN
    environment.fog_depth_end = FOG_END
    environment.fog_density = 1.0
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    add_child(world_environment)
    # The summer sun of the morning, from the south-east.
    var sun := DirectionalLight3D.new()
    sun.rotation = SUN_ROTATION
    sun.light_energy = 1.05
    sun.light_color = Color(1.0, 0.97, 0.9)
    sun.shadow_enabled = true
    # One split near Mira only: the shadows are a dear part of a frame, and
    # only the trees, the houses and the animals take them (not the sea).
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.directional_shadow_max_distance = 45.0
    add_child(sun)


func _build_sea() -> void:
    var region := world.region
    var image := Image.create_from_data(
        region.grid_size.x,
        region.grid_size.y,
        false,
        Image.FORMAT_RF,
        region.distances.to_byte_array()
    )
    image.convert(Image.FORMAT_RH)
    var distances := ImageTexture.create_from_image(image)

    var water_mesh := PlaneMesh.new()
    water_mesh.size = Vector2(2400.0, 2400.0)
    water_mesh.subdivide_width = 120
    water_mesh.subdivide_depth = 120
    var water_material := ShaderMaterial.new()
    water_material.shader = preload("res://scenes/sea/view/water.gdshader")
    water_material.set_shader_parameter("distances", distances)
    water_material.set_shader_parameter("half_size", region.half_size)
    water_material.set_shader_parameter("noise_map", _noise(false))
    water_material.set_shader_parameter("wave_map", _noise(true))
    water_material.set_shader_parameter("to_sun", _to_sun)
    water_mesh.material = water_material
    _water.mesh = water_mesh
    _water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_water)

    var bed_mesh := PlaneMesh.new()
    bed_mesh.size = Vector2(800.0, 800.0)
    bed_mesh.subdivide_width = 130
    bed_mesh.subdivide_depth = 130
    var bed_material := ShaderMaterial.new()
    bed_material.shader = preload("res://scenes/sea/view/sea_bed.gdshader")
    bed_material.set_shader_parameter("distances", distances)
    bed_material.set_shader_parameter("half_size", region.half_size)
    bed_material.set_shader_parameter("noise_map", _noise(false))
    bed_material.set_shader_parameter("coast_depth", Region.COAST_DEPTH)
    bed_material.set_shader_parameter("open_depth", Region.OPEN_DEPTH)
    bed_material.set_shader_parameter("shelf", Region.SHELF)
    bed_material.set_shader_parameter(
        "ripples", load("res://assets/models/sand_ripples_sand_ripples_normal.png")
    )
    bed_material.set_shader_parameter("to_sun", _to_sun)
    bed_mesh.material = bed_material
    _sea_bed.mesh = bed_mesh
    _sea_bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _sea_bed.extra_cull_margin = 60.0
    add_child(_sea_bed)

    # The deep beyond the sea bed near Mira.
    var deep := MeshInstance3D.new()
    var deep_mesh := PlaneMesh.new()
    deep_mesh.size = region.half_size * 2.0 + Vector2(4000.0, 4000.0)
    var deep_material := StandardMaterial3D.new()
    deep_material.albedo_color = Color(0.03, 0.16, 0.3)
    deep_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    deep_mesh.material = deep_material
    deep.mesh = deep_mesh
    deep.position.y = -Region.OPEN_DEPTH - 1.0
    deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Seen only through the water beyond the sea bed, where the water is opaque.
    deep.visible = false
    add_child(deep)


## A seamless noise for the shaders of the sea, or the same as a normal map for
## the waves; made once.
func _noise(as_normal_map: bool) -> NoiseTexture2D:
    if not _noises.has(as_normal_map):
        var noise := FastNoiseLite.new()
        noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
        noise.frequency = 0.02
        noise.fractal_octaves = 3
        var texture := NoiseTexture2D.new()
        texture.width = 256
        texture.height = 256
        texture.seamless = true
        texture.generate_mipmaps = true
        texture.noise = noise
        texture.as_normal_map = as_normal_map
        texture.bump_strength = 6.0
        _noises[as_normal_map] = texture
    return _noises[as_normal_map]


## The set nets of the fishermen, off the places where the fishing boat goes
## (NETS): along the coast, this far out at sea, moving with the water.
func _build_nets() -> void:
    for place: String in NETS:
        if not world.region.has_place(place):
            continue
        var at := world.region.place(place)
        # Out to sea, until the water is deep enough.
        for step in 40:
            if world.region.distance(at) >= NETS_OUT:
                break
            at += world.region.away_from_coast(at) * 5.0
        var out := world.region.away_from_coast(at)
        var net := Models.fishing_net()
        if net == null:
            return
        net.position = Vector3(at.x, 0.0, -at.y)
        # Its length along the coast: across the way out to sea.
        net.rotation.y = atan2(out.x, -out.y)
        add_child(net)
        # A marker buoy at each end, as the fishermen mark their nets.
        var along := Vector2(-out.y, out.x) * (NET_LENGTH * 0.5 + 1.0)
        for end: Vector2 in [at + along, at - along]:
            var buoy := Models.marker_buoy()
            if buoy != null:
                buoy.position += Vector3(end.x, 0.0, -end.y)
                add_child(buoy)


## The wrecks lie on the sea bed off their places (WRECKS), each where the
## water is deep enough for it, under a marker buoy for divers.
func _build_wrecks() -> void:
    for wreck_of: Array in WRECKS:
        var place: String = wreck_of[1]
        var wreck := Models.sunken(wreck_of[0])
        if wreck == null or not world.region.has_place(place):
            continue
        var at := world.region.place(place)
        var off_coast: float = wreck_of[2]
        # In from the open sea or out from the shore, to its distance.
        for step in 20:
            var off := world.region.distance(at) - off_coast
            if absf(off) < 2.0:
                break
            at -= world.region.away_from_coast(at) * off
        var out := world.region.away_from_coast(at)
        # The depth of the bed there, as sea_bed.gdshader has it (without its
        # small noise, which the sand that half buries the wreck covers).
        var depth := lerpf(
            Region.COAST_DEPTH,
            Region.OPEN_DEPTH,
            smoothstep(0.0, Region.SHELF, world.region.distance(at))
        )
        wreck.position = Vector3(at.x, -depth - WRECK_SUNK, -at.y)
        # Along the coast, askew, as it came to rest.
        wreck.rotation.y = atan2(out.x, -out.y) + float(wreck_of[3])
        add_child(wreck)
        for beside: Array in BESIDE_WRECKS.get(wreck_of[0], []):
            var thing := Models.sunken(beside[0])
            if thing != null:
                thing.position = beside[1]
                thing.scale = Vector3.ONE * float(beside[2])
                thing.rotation = beside[3]
                wreck.add_child(thing)
        var buoy := Models.marker_buoy()
        if buoy != null:
            buoy.position += Vector3(at.x + 4.0, 0.0, -at.y)
            add_child(buoy)


## The griffon vultures circle over the cliffs of Cres (see VULTURES).
func _build_vultures() -> void:
    var path := "%s/%s.glb" % [Models.DIRECTORY, Models.FILES["vulture"]]
    if not world.region.has_place("cres_cliffs") or not ResourceLoader.exists(path):
        return
    var cliffs := world.region.place("cres_cliffs")
    # Over the land above the cliffs, not over the sea in front of them.
    var over := cliffs - world.region.away_from_coast(cliffs) * 70.0
    _vulture_centre = Vector3(over.x, 0.0, -over.y)
    for k in VULTURES:
        var vulture := Models.make("vulture", "", 1.15, Color.WHITE)
        vulture.set_meta("angle", TAU * k / VULTURES)
        vulture.set_meta("radius", 45.0 + 18.0 * k)
        vulture.set_meta("height", 45.0 + 12.0 * k)
        _limit_range(vulture, FOG_END)
        add_child(vulture)
        _vultures.append(vulture)


func _circle_vultures(dt: float) -> void:
    var time := Time.get_ticks_msec() / 1000.0
    for vulture in _vultures:
        var radius: float = vulture.get_meta("radius")
        # About 12 metres a second, around and around, slowly rising and sinking.
        var angle: float = vulture.get_meta("angle") + dt * 12.0 / radius
        vulture.set_meta("angle", angle)
        var height: float = vulture.get_meta("height") + sin(time * 0.1 + radius) * 6.0
        vulture.position = (
            _vulture_centre + Vector3(cos(angle) * radius, height, sin(angle) * radius)
        )
        # Along the circle, leaning into it.
        vulture.look_at(vulture.position + Vector3(-sin(angle), 0.0, cos(angle)), Vector3.UP)
        vulture.rotate_object_local(Vector3.FORWARD, -0.35)
        Models.swim(vulture, "vulture", time, 0.0)


func _build_fish() -> void:
    for kind: String in Fish.KINDS:
        var made := Models.fish_mesh(kind)
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_colors = made == null
        multimesh.use_custom_data = made != null
        multimesh.mesh = made if made != null else _fish_shape()
        multimesh.instance_count = 200
        multimesh.visible_instance_count = 0
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        view.set_meta("made", made != null)
        if made != null:
            view.set_meta("length", Models.length_of_mesh(made))
            # Each swims with its body and has its own look (fish.gdshader).
            var material := ShaderMaterial.new()
            material.shader = load("res://scenes/sea/view/fish.gdshader")
            material.set_shader_parameter("atlas", Models.made_texture(made))
            material.set_shader_parameter("head", made.get_aabb().end.z)
            material.set_shader_parameter("tail", made.get_aabb().position.z)
            material.set_shader_parameter("flatfish", kind == "flatfish")
            material.set_shader_parameter("to_sun", _to_sun)
            view.material_override = material
        add_child(view)
        _fish_views[kind] = view


func _fish_shape() -> Mesh:
    var body := SphereMesh.new()
    body.radius = 0.5
    body.height = 1.0
    body.radial_segments = 8
    body.rings = 4
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.3
    material.metallic_specular = 0.8
    body.material = material
    return body


func _draw_mira(dt: float) -> void:
    var swimmer := world.swimmer
    mira.scale = Vector3.ONE * world.experience.growth()
    mira.pose(
        swimmer.position,
        swimmer.heading,
        swimmer.bank,
        swimmer.height,
        swimmer.metres_per_second(),
        dt
    )


func _draw_creatures(dt: float) -> void:
    var at := world.swimmer.position
    for creature in world.creatures:
        var near := creature.present and creature.position.distance_to(at) < DRAW_REACH
        if near and not _views.has(creature):
            _views[creature] = _make_view(creature)
        elif not near and _views.has(creature):
            (_views[creature] as Node3D).queue_free()
            _views.erase(creature)
            _octopuses.erase(creature)
    for creature: Creature in _views.keys():
        var view: Node3D = _views[creature]
        if not world.creatures.has(creature):
            view.queue_free()
            _views.erase(creature)
            _octopuses.erase(creature)
            continue
        # A dolphin swaps between the detailed and the light model as it comes near or goes.
        if creature.kind == "dolphin" and _needs_swap(creature, view):
            view.queue_free()
            view = _make_view(creature)
            _views[creature] = view
        _pose_view(creature, view, dt)
    _frame += 1


func _make_view(creature: Creature) -> Node3D:
    var view := Node3D.new()
    var model: Node3D = null
    if creature.kind == "dolphin":
        # The characters near Mira get the detailed model.
        model = DolphinModel.new(creature.length, _is_close(creature), creature.colour)
    elif (
        creature.kind == "octopus"
        and ResourceLoader.exists("%s/%s.glb" % [Models.DIRECTORY, Models.FILES["octopus"]])
    ):
        # The rigged octopus, moved arm by arm (OctopusMotion).
        var motion := OctopusMotion.new(
            Models.FILES["octopus"], creature.length * OCTOPUS_SIZE, creature.id.hash()
        )
        motion.use_shader(OCTOPUS_SHADER)
        _octopuses[creature] = motion
        model = motion.node
    else:
        model = Models.make(creature.kind, creature.id, creature.length, creature.colour)
        if creature.kind == "eel":
            # On the bottom: drawn over the water, veiled by it, as the crevices
            # are, and larger, as the small life is.
            Models.over_water(model, SmallLife.CREVICE_SHADER)
            model.scale *= EEL_SIZE
    view.set_meta("close", creature.kind != "dolphin" or _is_close(creature))
    model.name = "Model"
    view.add_child(model)
    if creature.id != "" or creature.kind == "person":
        var label := Label3D.new()
        label.name = "Label"
        label.text = tr(creature.name)
        label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        label.no_depth_test = true
        label.font_size = 64
        label.outline_size = 14
        label.pixel_size = 0.012
        label.position.y = 2.6 + creature.length * 0.25
        view.add_child(label)
    for story: bool in [true, false]:
        var shell := Models.shell(story)
        shell.name = "Shell" if story else "Errand"
        shell.scale = Vector3.ONE * 0.9
        shell.visible = false
        view.add_child(shell)
    if creature.kind == "shark":
        # The flanks glow softly where a ram counts.
        for side: float in [-1.0, 1.0]:
            var glow := MeshInstance3D.new()
            var mesh := SphereMesh.new()
            mesh.radius = 0.5
            mesh.height = 1.0
            glow.mesh = mesh
            var lit := Models.material(Color(1.0, 0.95, 0.6, 0.45))
            lit.emission_enabled = true
            lit.emission = Color(1.0, 0.9, 0.5)
            glow.material_override = lit
            glow.scale = Vector3(0.8, 0.6, creature.length * 0.5)
            glow.position = Vector3(side * 0.45, 0.0, 0.0)
            glow.name = "Flank" + ("Right" if side > 0.0 else "Left")
            view.add_child(glow)
    add_child(view)
    _limit_range(view, CREATURES_DRAWN_TO)
    return view


## Every drawn part of `node` is drawn only `reach` metres near the camera; the
## shells of the missions farther, out to the haze, since they show the way.
func _limit_range(node: Node, reach: float) -> void:
    if node is GeometryInstance3D:
        var far := FOG_END if node.name in ["Shell", "Errand"] else reach
        (node as GeometryInstance3D).visibility_range_end = far
    for child in node.get_children():
        _limit_range(child, reach)


func _needs_swap(creature: Creature, view: Node3D) -> bool:
    var d := creature.position.distance_to(world.swimmer.position)
    if bool(view.get_meta("close")):
        return d > CLOSE_REACH + 15.0
    return d < CLOSE_REACH


func _is_close(creature: Creature) -> bool:
    return creature.position.distance_to(world.swimmer.position) < CLOSE_REACH


func _pose_view(creature: Creature, view: Node3D, dt: float) -> void:
    var model := view.get_node("Model") as Node3D
    # The far dolphins move their bodies every fourth frame only.
    var due := bool(view.get_meta("close", true)) or (_frame + view.get_instance_id()) % 4 == 0
    if model is DolphinModel and due:
        var dolphin := model as DolphinModel
        if int(view.get_meta("strokes", 0)) != creature.strokes:
            view.set_meta("strokes", creature.strokes)
            dolphin.stroke()
        var step := dt if bool(view.get_meta("close", true)) else dt * 4.0
        dolphin.pose(Vector2.ZERO, 0.0, creature.bank, 0.0, creature.speed, step)
        dolphin.position.x = 0.0
        dolphin.position.z = 0.0
        dolphin.rotation.y = 0.0
    var y := 0.0
    if creature.kind in ["shark", "turtle"]:
        y = -0.35
    elif creature.kind == "boat":
        y = sin(world.time * 1.3 + creature.length) * 0.08
    elif creature.kind == "octopus":
        y = OCTOPUS_DEPTH
    var at := creature.position
    view.rotation.y = -creature.heading
    if _small_life != null and _small_life.homes.has(creature.id):
        # At home on the bottom: in its cave, on its rock.
        var home: Dictionary = _small_life.homes[creature.id]
        at = home["at"]
        y = home["y"]
        view.rotation.y = home["yaw"]
    view.position = Vector3(at.x, y, -at.y)
    if _octopuses.has(creature):
        var near := creature.position.distance_to(world.swimmer.position) < 40.0
        (_octopuses[creature] as OctopusMotion).follow(creature.hiding > 0.0, near, _frame, dt)
    elif creature.kind in ["turtle", "eel", "shark", "gull", "octopus", "person"]:
        Models.swim(model, creature.kind, Time.get_ticks_msec() / 1000.0, creature.speed)
    if creature.kind == "boat":
        Models.rock(view, creature, world.time)
        if creature.id.begins_with("sailing"):
            Models.swim(model, "boat", Time.get_ticks_msec() / 1000.0, creature.speed)
    var shell := view.get_node("Shell") as Node3D
    var errand := view.get_node("Errand") as Node3D
    for marker: Node3D in [shell, errand]:
        marker.position.y = 3.6 + creature.length * 0.25 + sin(world.time * 2.5) * 0.25
        marker.rotation.y += dt * 1.5
    shell.visible = creature.shell == "story"
    errand.visible = creature.shell == "errand"
    if creature.kind == "shark":
        var to_mira := world.swimmer.position - creature.position
        var near := to_mira.length() < World.LUNGE_REACH + world.experience.lunge_reach() + 3.0
        var aside := creature.forward().dot(to_mira.normalized()) < 0.5
        var right := creature.forward().cross(to_mira) < 0.0
        (view.get_node("FlankRight") as Node3D).visible = near and aside and right
        (view.get_node("FlankLeft") as Node3D).visible = near and aside and not right


func _draw_fish() -> void:
    var at := world.swimmer.position
    var counts := {}
    for one in world.fish:
        if not one.alive or one.position.distance_to(at) > FISH_REACH:
            continue
        var view: MultiMeshInstance3D = _fish_views[one.kind]
        var multimesh := view.multimesh
        var count: int = counts.get(one.kind, 0)
        if count >= multimesh.instance_count:
            continue
        var size: float = Fish.KINDS[one.kind]["length"]
        var flat := one.kind == "flatfish"
        var depth := -1.6 if flat else -0.5 - 0.3 * sin(one.phase * 3.0)
        var basis: Basis
        if bool(view.get_meta("made")):
            # A made model faces +Z, ours -Z; scaled to the length of its kind,
            # give or take, and swimming with its body (fish.gdshader).
            var own := fposmod(one.get_instance_id() * 0.6180339, 1.0)
            var scale := size / maxf(float(view.get_meta("length")), 0.01) * (0.85 + 0.3 * own)
            basis = Basis(Vector3.UP, PI - one.heading).scaled_local(Vector3.ONE * scale)
            var top: float = Fish.KINDS[one.kind]["speed"]
            multimesh.set_instance_custom_data(count, Color(own, one.speed / top, 0, 0))
        else:
            basis = Basis(Vector3.UP, -one.heading).scaled_local(
                Vector3(size * (0.6 if flat else 0.25), size * (0.1 if flat else 0.3), size) * 1.6
            )
            multimesh.set_instance_color(count, FISH_COLOURS.get(one.kind, Color.SILVER))
        multimesh.set_instance_transform(
            count, Transform3D(basis, Vector3(one.position.x, depth, -one.position.y))
        )
        counts[one.kind] = count + 1
    for kind: String in _fish_views:
        (_fish_views[kind] as MultiMeshInstance3D).multimesh.visible_instance_count = counts.get(
            kind, 0
        )


func _draw_things() -> void:
    var things := world.things
    while _thing_views.size() > things.size():
        _thing_views.pop_back().queue_free()
    for k in things.size():
        var kind := str(things[k]["kind"])
        var id := str(things[k].get("id", ""))
        if kind == "litter":
            # Litter has no name of its own: which piece it is, by its place in the list.
            id = str(k)
        if k >= _thing_views.size() or str(_thing_views[k].get_meta("kind", "")) != kind + id:
            var view := Models.thing(kind, id)
            view.set_meta("kind", kind + id)
            add_child(view)
            if k < _thing_views.size():
                _thing_views[k].queue_free()
                _thing_views[k] = view
            else:
                _thing_views.append(view)
        var at: Vector2 = things[k]["position"]
        var visible := true
        if kind == "treasure":
            visible = world.reputation.step() >= _treasure_step(str(things[k]["id"]))
        _thing_views[k].visible = visible
        _thing_views[k].position = Vector3(at.x, sin(world.time * 1.5 + k) * 0.08, -at.y)


func _treasure_step(id: String) -> int:
    for treasure in world.data.treasures:
        if treasure.id == id:
            return treasure.reputation
    return 99


## A white ring on the water where something splashed.
func _splash(at: Vector2, size: float) -> void:
    var ring := MeshInstance3D.new()
    var mesh := TorusMesh.new()
    mesh.inner_radius = 0.8
    mesh.outer_radius = 1.0
    mesh.rings = 24
    mesh.ring_segments = 6
    ring.mesh = mesh
    ring.material_override = Models.material(Color(1, 1, 1, 0.8), 0.3)
    ring.position = Vector3(at.x, 0.05, -at.y)
    ring.scale = Vector3(size, 0.15, size)
    ring.set_meta("age", 0.0)
    ring.set_meta("size", size)
    add_child(ring)
    _splashes.append(ring)


func _draw_splashes(dt: float) -> void:
    for ring: Node3D in _splashes.duplicate():
        var age := float(ring.get_meta("age")) + dt
        ring.set_meta("age", age)
        var size := float(ring.get_meta("size")) * (1.0 + age * 3.0)
        ring.scale = Vector3(size, 0.15, size)
        var material := (ring as MeshInstance3D).material_override as StandardMaterial3D
        material.albedo_color.a = clampf(0.8 - age, 0.0, 1.0)
        if age > 0.8:
            _splashes.erase(ring)
            ring.queue_free()


## The camera follows Mira from high above and behind, turning after her,
## out of the land and the cliffs (ChaseCamera).
func _follow(dt: float) -> void:
    var swimmer := world.swimmer
    _chase.follow(
        swimmer.position, swimmer.heading, swimmer.forward() * swimmer.metres_per_second(), dt
    )
    camera.position = _chase.position
    camera.look_at(_chase.looks_at, Vector3.UP)
    var at := Vector3(swimmer.position.x, 0.0, -swimmer.position.y)
    # The water and the sea bed move with the camera, in steps of their grid.
    var step := 20.0
    _water.position = Vector3(snappedf(at.x, step), 0.0, snappedf(at.z, step))
    _sea_bed.position = Vector3(snappedf(at.x, 4.0), 0.0, snappedf(at.z, 4.0))
