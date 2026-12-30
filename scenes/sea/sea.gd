class_name Sea
extends Node3D

## The open sea (DESIGN.md, sections 2 and 13): a region in 3D, Mira in it
## seen from high above and behind, everyone who lives there, and the HUD.
## The rules are the World (scenes/rules/); this scene only feeds it what the
## player does and draws what it holds.
##
## It plays the session chosen on the start screen (Session.current, scenes/
## start/): its dolphins, their names and looks, one player or two (then the
## screen is split, SplitScreen), and it saves into it. Run on its own, it
## goes on with the session played last. Two players' game (Session.pair,
## TwoPlayerGame: a race or a mission together) is played in the same sea,
## and nothing of it is saved.
##
## Run with `-- --no-camera` to swim with the keyboard. The test scenes
## (scenes/tests/) instance this scene with the settings below: a new voyage,
## the bot at the fins, or Mira right in front of something to look at.

const START := "res://scenes/start/start.tscn"
const SAVE_EVERY := 15.0
## Things farther than this are not drawn.
const DRAW_REACH := 450.0
## The detailed dolphin model is used this near; farther, the light one, posed less often.
const CLOSE_REACH := 90.0
## Fish are drawn this near only.
## The set nets of the fishermen: off these places, this far out (metres).
const NETS := ["south_cape", "krivica"]
const NETS_OUT := 45.0
## The length of a set net (net.glb), with a marker buoy at each end.
const NET_LENGTH := 20.0
## (The wrecks lie where Dives.spots puts them: divers go to them.)
## What lies beside a wreck on the bed: the model, where (in the wreck's own
## metres), its size and how it lies (its turn about x, y and z).
const BESIDE_WRECKS := {
    "roman_wreck": [["anchor", Vector3(4.2, 0.3, -5.0), 1.0, Vector3(0.0, 0.8, 1.45)]],
    "steamship_wreck": [["sailor_box", Vector3(-5.5, 0.6, 8.0), 2.5, Vector3(0.1, 0.5, 0.15)]],
}
## The haze begins this far from the camera and hides everything at the end.
const FOG_BEGIN := 220.0
const FOG_END := 800.0
## The animals and the boats are drawn only this near; the haze hides them past it.
const CREATURES_DRAWN_TO := 320.0
## This many rock arches at most foam the water round their legs (water.gdshader).
const ARCHES := 4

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
const WAKE_SHADER := preload("res://scenes/sea/view/wake.gdshader")

## Start a new voyage instead of going on with the saved one.
@export var new_voyage := false
## Save into the session (the test scenes leave the sessions alone).
@export var saves := true
## How many play: 1 or 2, or 0 for as many as chose to swim on the start screen.
@export_range(0, 2) var players := 0
## The bot plays by itself (and never saves), at this pace: few, typical or
## many supermans.
@export var autopilot := false
@export_enum("few", "typical", "many") var pace := "typical"
## Start right in front of something to look at: a place, a character, one
## of the small life (jelly, seahorse, pen_shell, lobster, weever, gorgonian,
## crevice, octopus), litter, castaway for a child just fallen off a sailing boat,
## coast:<place> for the coast nearest to the place, pier:<n> for the side of
## the n-th pier, lighthouse:<n> for the n-th lighthouse
## (RegionData.lighthouses), or wreck:<place> before the wreck off the place.
@export var start_at := ""
## Show the HUD (the test scenes of the views hide it, to see the sea).
@export var shows_hud := true
## Hold the time of day here (a share of the day from midnight: 0.5 noon,
## 0.8 the evening, 0.0 midnight), or -1 to let it pass (Weather).
@export_range(-1.0, 1.0) var clock := -1.0
## Hold this weather at its full strength ("calm", "bura", "jugo"), or "" to
## let it come and go (Weather).
@export var weather := ""

var world: World = null
var controls: SwimControls = null
var bot: Bot = null
var camera := Camera3D.new()
## Whether all is made (the loading screen waits for it).
var is_made := false
## The 3D is drawn here (with the camera), smaller than the screen when the
## frames come too slowly, and shown on the screen with its edges smoothed
## (_build_smoothing).
var view := SubViewport.new()
var mira: DolphinModel = null
## The session played (Session.current), and the second player's half (or null).
var session: Session = null
var split: SplitScreen = null

var _views: Dictionary = {}  # Creature -> Node3D
var _thing_views: Array[Node3D] = []
## The rings of the activities (TODO.md, item 3).
var _activity_rings := ActivityRings.new()
## The secrets on the water and the finds of the wrecks (TODO.md, item 4).
var _finds := FindViews.new()
## The currents to ride and the boosts to pick up (TODO.md, item 9).
var _currents := CurrentViews.new()
var _boosts := BoostViews.new()
var _water := MeshInstance3D.new()
var _sea_bed := MeshInstance3D.new()
## Where the camera is (ChaseCamera: kept out of the land and the cliffs).
var _chase: ChaseCamera = null
var _splashes := Splashes.new()
var _maker := SeaMaker.new(self)
## Made beforehand for `_finish`: the map of the HUD.
var _map_picture: Image = null
var _cliffs: Cliffs = null
var _cave_view: CaveView = null
## The wake of each boat that has been under way (_draw_wakes).
var _wakes := {}
var _hud: Hud = null
var _frame := 0

## How big the 3D is drawn (smaller on a slow computer).
var _keeper: FrameKeeper = null
## The time of day and the weather as they look, and the lights of the night.
## The time since the voyage was saved (seconds).
var _unsaved := 0.0
var _weather := WeatherView.new()
var _night := NightLights.new()
## The birds' shadows on the water, the swimmers' on the sea bed.
var _shadows := Shadows.new()
## What the sea sounds like (the beds, the effects of the events, the music).
var _sounds := SeaSounds.new()

var _noises := {}

var _vultures: Array[Node3D] = []
var _vulture_centre := Vector3.ZERO
## The fish (FishViews).
var _fish := FishViews.new()
var _watersports := Watersports.new()
var _divers := Divers.new()
var _small_life: SmallLife
## The rigged octopuses among the characters (Oki), by creature.
var _octopuses: Dictionary = {}


func _ready() -> void:
    _take_session()
    _set_up_resolution()
    # The region of the session, or the one a journey arrives in (Journey).
    var arriving := Journey.pending
    Journey.pending = {}
    var vision := get_node_or_null("/root/Vision/Service")
    if vision != null:
        vision.call("SetPlayerCount", session.swimming_count())
    controls = SwimControls.new(vision, 0, session.swimming_count())
    camera.fov = 58.0 if split == null else SplitScreen.FOV
    # Nothing past the fog is drawn.
    camera.far = FOG_END + 150.0
    camera.near = 0.3
    _build_view()
    view.add_child(camera)
    camera.make_current()
    # While the loading screen is shown, on another thread (SeaMaker).
    await _maker.make(_make.bind(arriving))
    _finish(arriving, vision)
    is_made = true


## Make the world and all that is in the sea. This may run on another thread
## while the frames go on: it touches nothing in the tree (`_maker.put` brings
## the nodes there), nor the screen.
func _make(arriving: Dictionary) -> void:
    world = JourneyView.make_world(self, arriving)
    world.begin()
    if start_at != "" and arriving.is_empty():
        StartAt.place(world, start_at, _small_life)
    if autopilot:
        bot = Bot.new(pace)
    _hold_weather()
    _weather.draw(world.weather, 0.0)
    # (First, for its light on all the rest.)
    _maker.put_now(_weather)
    var islands := Islands.new()
    islands.more_stairs = Vets.stairs_of(world.care)
    islands.more_clear = RegionSights.clear_of(world.data, world.region)
    _maker.put(islands)
    islands.build(world.region)
    _maker.put(_night)
    _night.build(islands)
    islands.trees.camera = camera
    LoadingCover.stage("shores")
    var rocks := CoastRocks.new()
    _maker.put(rocks)
    rocks.build(world.region, islands, islands.sights.stairs + islands.more_stairs)
    LoadingCover.stage("water")
    _maker.note_looks()
    _maker.do_unseen(_build_sea)
    _maker.note_looks()
    _build_vultures()
    _build_nets()
    LoadingCover.stage("wrecks")
    _build_wrecks()
    var sights := RegionSights.new()
    _maker.put(sights)
    sights.build(world.data, islands)
    mira = DolphinLook.model(session.players[0], Swimmer.LENGTH)
    _maker.put(mira)
    _cliffs = islands.cliffs
    _chase = ChaseCamera.new(world.region, islands.cliffs, world.swimmer.heading)
    LoadingCover.stage("fish")
    _maker.put(_fish)
    _fish.build()
    LoadingCover.stage("seagrass")
    var seagrass := Seagrass.new()
    _maker.put(seagrass)
    seagrass.build(world, _noise(false))
    _maker.put(_splashes)
    _splashes.build(_noise(false))
    _maker.put(_shadows)
    _shadows.build(seagrass)
    _small_life = SmallLife.new()
    _small_life.camera = camera
    _maker.put(_small_life)
    _small_life.build(world)
    for id: String in _small_life.homes:
        seagrass.clear.append(_small_life.homes[id]["at"])
    seagrass.clear_wrecks(world.region)
    _maker.note_looks()
    LoadingCover.stage("boats")
    _maker.put(_watersports)
    _maker.put(_divers)
    _maker.put(_activity_rings)
    _maker.put(_finds)
    _maker.put(_currents)
    _maker.put(_boosts)
    _currents.build(world)
    _boosts.build(world)
    _watersports.build(world)
    _divers.build(world)
    var vets := Vets.new()
    _maker.put(vets)
    vets.build(world, islands, camera)
    _cave_view = CaveView.new(self)
    # The crevices are only known once the small life is built.
    if start_at in ["crevice", "octopus", "jegi", "oki"] and arriving.is_empty():
        StartAt.place(world, start_at, _small_life)

    _map_picture = Hud.make_map(world.region)


## What needs the screen, once all is in the tree.
func _finish(arriving: Dictionary, vision: Node) -> void:
    add_child(_cave_view)
    if split != null:
        add_child(split)
        split.build(self, session.players[1], _cliffs, vision)
        if not arriving.is_empty() or not new_voyage:
            split.partner.from_dict(world, arriving.get("partner", session.partner))
        _apply_resolution()

    _build_smoothing()
    var layer := CanvasLayer.new()
    add_child(layer)
    _hud = Hud.new()
    _hud.sea = self
    _hud.map_picture = _map_picture
    layer.add_child(_hud)
    _hud.visible = shows_hud
    if split != null and shows_hud:
        split.show_overlay(layer)
    add_child(_sounds)
    _sounds.build(self)
    if not arriving.is_empty():
        var journey := JourneyView.new()
        journey.clear(tr(world.data.title))
        add_child(journey)


## The session to play: the one chosen on the start screen, or else the one
## played last (or a new one of Mira, kept only if it saves), with as many
## players as asked.
func _take_session() -> void:
    session = Session.current
    if session == null:
        var sessions: Array[Session] = []
        if saves:
            sessions = Session.all()
        if not sessions.is_empty():
            session = sessions[0]
        else:
            var mira_alone: Array[Dictionary] = [Session.new_player(0)]
            session = Session.make(mira_alone)
        Session.current = session
    # A test scene's `players`: as many swim (a second dolphin is kept, not dropped).
    if players > 0:
        session.swim(players)
    for k in session.player_count():
        if (session.players[k]["look"] as Dictionary).is_empty():
            session.players[k]["look"] = DolphinLook.starting(k)
    if session.swimming_count() > 1:
        split = SplitScreen.new()


func _unhandled_input(event: InputEvent) -> void:
    controls.on_input(event)
    if split != null:
        split.on_input(event)
    if event.is_action_pressed("ui_cancel"):
        save_voyage()
        # Back to the sessions, if the game started there; a test scene ends.
        if StartScreen.opened:
            get_tree().change_scene_to_file(START)
        else:
            get_tree().quit()


## The game is drawn at 1920 x 1080 and scaled up to the screen as a whole
## (project.godot, window/stretch/mode="viewport"), in one copy: a 4K screen
## would cost four times as much to fill. On a slow computer the 3D is drawn
## smaller still (FrameKeeper).
func _set_up_resolution() -> void:
    _keeper = FrameKeeper.new(saves and not autopilot)
    _apply_resolution()


func _apply_resolution() -> void:
    var screen := get_viewport().get_visible_rect().size
    # Two players: each half the height of the screen.
    var high := screen.y * (0.5 if split != null else 1.0)
    view.size = DrawnSize.of(Vector2(screen.x, high), _keeper.level)
    if split != null:
        split.view.size = view.size


## The 3D view: the same world as the screen's, drawn by the camera into a
## picture of its own, which _build_smoothing puts on the screen. The edges
## are smoothed by FXAA there, not by multisampling: on the weak graphics card
## the game is made for, MSAA costs a fifth to a third of a frame.
func _build_view() -> void:
    view.world_3d = get_viewport().find_world_3d()
    view.msaa_3d = Viewport.MSAA_DISABLED
    # The levels of detail a little coarser than one pixel of error: the weak
    # card is short of time, not of sharpness.
    view.mesh_lod_threshold = 2.0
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
    if split != null:
        picture.anchor_bottom = 0.5
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/sea/view/fxaa.gdshader")
    picture.material = material
    layer.add_child(picture)
    _weather.add_rain(layer)
    if split != null:
        split.show_picture(layer, material)


## Where a point of the world shows on the screen (the 3D view may be drawn
## smaller than the screen).
func to_screen(point: Vector3) -> Vector2:
    var screen := get_viewport().get_visible_rect().size
    if split != null:
        screen.y *= 0.5
    return camera.unproject_position(point) * screen / Vector2(view.size)


func _process(delta: float) -> void:
    if _keeper.step(delta):
        _apply_resolution()
    _unsaved += delta
    if _unsaved >= SAVE_EVERY:
        save_voyage()
    var dt := minf(delta, 0.1)
    var supermans := controls.take_supermans(world.conversation)
    var bank := controls.bank()
    var holding := controls.holding()
    if bot != null:
        bot.decide(world, dt)
        supermans += bot.supermans
        bank = bot.bank
        holding = bot.holding
    _hold_weather()
    controls.drive(world.swimmer)
    world.step(dt, supermans, bank, holding, controls.take_jumps())
    if split != null:
        split.step(dt)
    _draw_weather(dt)
    for event in world.take_events():
        _on_event(event)
    # Swimming out on a migration route: the journey to the next region.
    if Journey.pending.is_empty() and Journey.due(world) != "":
        JourneyView.depart(self, Journey.due(world))
    _draw_mira(dt)
    if split != null:
        split.draw(dt)
    _draw_creatures(dt)
    _watersports.draw(dt, _views, camera)
    _divers.draw(dt, camera)
    _fish.draw(world.fish, world.swimmer.position)
    _small_life.draw(dt)
    _draw_things()
    _activity_rings.draw(world)
    _finds.draw(world)
    _currents.draw(world)
    _boosts.draw(world)
    _splashes.draw(dt)
    _draw_wakes()
    _follow(dt)
    _circle_vultures(dt)
    _shadows.draw(world, mira, _views, _vultures)
    _sounds.draw(dt)


func _on_event(event: Dictionary) -> void:
    _hud.on_event(event)
    _sounds.on_event(event)
    var swimmer := world.swimmer
    match str(event["kind"]):
        "stroke":
            mira.stroke()
            _night.burst(world.swimmer.position)
        "partner_stroke":
            split.stroke()
            _night.burst(event.get("at", world.swimmer.position))
        "leap", "splash", "caught", "ram", "tagged":
            # Back in the water from a leap it splashes most; a catch, a ram
            # or a tag is not hidden by its splash.
            var strength: float = {"splash": 1.6, "leap": 1.0}.get(event["kind"], 0.5)
            _splashes.splash(event.get("at", swimmer.position), strength, swimmer.heading)
        "fish_tossed":
            # The fish lands by her with a splash.
            _splashes.splash(swimmer.position + swimmer.forward() * 2.0, 0.5, swimmer.heading)
        "mission_done", "rest", "level", "rescued", "fond", "show_over":
            save_voyage()


## Saves the voyage as it is now: after a mission, a rest and a level, every
## SAVE_EVERY seconds, and on leaving the game (Leave).
func save_voyage() -> void:
    _unsaved = 0.0
    # (Two players play a game of their own: nothing of it is kept.)
    if not saves or autopilot or session.two_players:
        return
    # (Leaving for another region, the voyage is saved there: JourneyView.)
    if not Journey.pending.is_empty():
        return
    session.world = world.to_dict()
    if split != null:
        session.partner = split.partner.to_dict()
    session.save()


## A test scene holds the time of day and the weather (`clock`, `weather`).
func _hold_weather() -> void:
    if clock >= 0.0:
        world.weather.clock = clock
    if weather != "":
        world.weather.kind = weather
        world.weather.strength = 1.0 if weather != "calm" else 0.0


## The light, the sky and the sea of the time and the weather, and the
## lights of the night with the plankton behind the dolphins of the players.
func _draw_weather(dt: float) -> void:
    var at := world.swimmer.position
    _weather.draw(world.weather, dt, Vector3(at.x, 0.0, -at.y))
    var swimmers: Array[Swimmer] = [world.swimmer]
    if split != null:
        swimmers.append(split.partner.swimmer)
    _night.draw(WeatherView.darkness(world.weather.clock), swimmers, dt)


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
    # Shared with what lies under the water, for the surf over it
    # (under_water.gdshaderinc).
    RenderingServer.global_shader_parameter_set("sea_distances", distances)
    RenderingServer.global_shader_parameter_set("sea_noise", _noise(false))
    RenderingServer.global_shader_parameter_set("sea_half_size", region.half_size)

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
    # The rock arches, which stand in the open water, for its foam and its
    # clearing where it meets their legs (water.gdshader: ARCHES at most).
    var centres: Array[Vector4] = []
    var legs: Array[Vector4] = []
    var arches := world.caves.arches
    for k in ARCHES:
        if arches != null and k < arches.centres.size():
            var at := arches.centres[k]
            var reach := arches.spans[k] * 0.5 + RockArches.LEG * 2.0 + 6.0
            centres.append(Vector4(at.x, -at.y, reach, 0.0))
            for leg: Vector2 in [arches.legs[2 * k], arches.legs[2 * k + 1]]:
                legs.append(Vector4(leg.x, -leg.y, RockArches.LEG, 0.0))
        else:
            centres.append(Vector4(0.0, 0.0, -1.0, 0.0))
            legs.append(Vector4(0.0, 0.0, -1.0, 0.0))
            legs.append(Vector4(0.0, 0.0, -1.0, 0.0))
    water_material.set_shader_parameter("arches", centres)
    water_material.set_shader_parameter("arch_legs", legs)
    water_mesh.material = water_material
    _water.mesh = water_mesh
    _water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _maker.put(_water)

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
    bed_mesh.material = bed_material
    _sea_bed.mesh = bed_mesh
    _sea_bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _sea_bed.extra_cull_margin = 60.0
    _maker.put(_sea_bed)

    # The deep beyond the sea bed near Mira.
    var deep := MeshInstance3D.new()
    var deep_mesh := PlaneMesh.new()
    deep_mesh.size = region.half_size * 2.0 + Vector2(4000.0, 4000.0)
    var deep_material := StandardMaterial3D.new()
    deep_material.albedo_color = Color(0.03, 0.29, 0.5)
    deep_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    deep_mesh.material = deep_material
    deep.mesh = deep_mesh
    deep.position.y = -Region.OPEN_DEPTH - 1.0
    deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Seen only through the water beyond the sea bed, where the water is opaque.
    deep.visible = false
    _maker.put(deep)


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
        var net := WaterModels.fishing_net()
        if net == null:
            return
        net.position = Vector3(at.x, 0.0, -at.y)
        # Its length along the coast: across the way out to sea.
        net.rotation.y = atan2(out.x, -out.y)
        _maker.put(net)
        # A marker buoy at each end, as the fishermen mark their nets.
        var along := Vector2(-out.y, out.x) * (NET_LENGTH * 0.5 + 1.0)
        for end: Vector2 in [at + along, at - along]:
            var buoy := WaterModels.marker_buoy()
            if buoy != null:
                buoy.position += Vector3(end.x, 0.0, -end.y)
                _maker.put(buoy)


## The wrecks lie on the sea bed off their places (Dives.WRECKS), each on the
## bed as drawn, tilted with its slope (WaterModels.wreck_frame), under a
## marker buoy for divers; their finds lie on them (FindViews). The bed is
## known once its noise is made.
func _build_wrecks() -> void:
    var noise := _noise(false)
    if not SeaMaker.wait_for(noise):
        await noise.changed
    var image := noise.get_image()
    image.decompress()
    var spots := Dives.spots(world.region)
    for k in spots.size():
        var spot := spots[k]
        var frame := WaterModels.wreck_frame(world.region, image, spot)
        _finds.wreck_frames[k] = frame
        var wreck := WaterModels.sunken(spot["model"])
        if wreck == null:
            continue
        # (Drawn larger than made as Dives.SCALES says; the frame of the finds
        # is not scaled: they lie on it at the metres of the sea.)
        wreck.transform = frame.scaled_local(Vector3.ONE * Dives.scale_of(spot["model"]))
        _maker.put(wreck)
        for beside: Array in BESIDE_WRECKS.get(spot["model"], []):
            var thing := WaterModels.sunken(beside[0])
            if thing != null:
                thing.position = beside[1]
                thing.scale = Vector3.ONE * float(beside[2])
                thing.rotation = beside[3]
                wreck.add_child(thing)
        var at: Vector2 = spot["at"]
        var buoy := WaterModels.marker_buoy()
        if buoy != null:
            buoy.position += Vector3(at.x + 4.0, 0.0, -at.y)
            _maker.put(buoy)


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
        _maker.put(vulture)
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
        CreatureMotion.swim(vulture, "vulture", time, 0.0)


func _draw_mira(dt: float) -> void:
    var swimmer := world.swimmer
    mira.scale = Vector3.ONE * world.experience.growth()
    mira.body.follow(controls.head_lift(), dt)
    (
        mira
        . pose(
            swimmer.position,
            swimmer.heading,
            swimmer.bank,
            # Down at a wreck (Dives).
            swimmer.height - world.dives.depth,
            swimmer.metres_per_second(),
            dt
        )
    )


func _draw_creatures(dt: float) -> void:
    var at := world.swimmer.position
    for creature in world.creatures:
        # (The bathers and the divers of the traffic are Divers' to draw.)
        var near := (
            creature.present
            and creature.position.distance_to(at) < DRAW_REACH
            and not Divers.draws(creature)
        )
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
        model = PodLooks.dolphin(creature, _is_close(creature))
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
            WaterModels.over_water(model, SmallLife.CREVICE_SHADER)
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
    if creature.kind == "boat":
        NightLights.add_to_boat(view, creature.length, not creature.id.begins_with("sailing"))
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
    elif creature.kind in ["turtle", "eel", "shark", "gull", "octopus", "person", "fish"]:
        CreatureMotion.swim(model, creature.kind, Time.get_ticks_msec() / 1000.0, creature.speed)
    if creature.kind == "boat":
        CreatureMotion.rock(view, creature, world.time)
        if creature.id.begins_with("sailing"):
            CreatureMotion.swim(model, "boat", Time.get_ticks_msec() / 1000.0, creature.speed)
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


## The wakes of the boats under way within reach (wake.gdshader): a quad of
## its own behind each, laid over the water.
func _draw_wakes() -> void:
    var from := Vector2(camera.global_position.x, -camera.global_position.z)
    for creature in world.creatures:
        if creature.kind != "boat":
            continue
        var under_way := (
            creature.speed > 0.3 and creature.position.distance_to(from) < CREATURES_DRAWN_TO
        )
        if not _wakes.has(creature):
            if not under_way:
                continue
            _wakes[creature] = _wake(creature)
        var wake: MeshInstance3D = _wakes[creature]
        wake.visible = under_way
        if not under_way:
            continue
        wake.position = Vector3(creature.position.x, 0.05, -creature.position.y)
        wake.rotation.y = -creature.heading
        var pace := clampf(creature.speed / maxf(creature.cruise, 0.1), 0.0, 1.0)
        (wake.material_override as ShaderMaterial).set_shader_parameter("pace", pace)


## The quad of a boat's wake: from its bow back as far as the wake reaches at
## its cruise, wide enough for the arms (wake.gdshader).
func _wake(boat: Creature) -> MeshInstance3D:
    var reach := boat.length * 4.0
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(2.0 * (0.35 * (reach + boat.length * 0.5) + 2.0), reach + boat.length)
    mesh.center_offset = Vector3(0.0, 0.0, reach * 0.5)
    var material := ShaderMaterial.new()
    material.shader = WAKE_SHADER
    material.render_priority = 1
    material.set_shader_parameter("noise_map", _noise(false))
    material.set_shader_parameter("boat_length", boat.length)
    var wake := MeshInstance3D.new()
    wake.mesh = mesh
    wake.material_override = material
    wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(wake)
    return wake


func _draw_things() -> void:
    var things := world.things
    while _thing_views.size() > things.size():
        _free_thing(_thing_views.pop_back())
    for k in things.size():
        var kind := things[k].kind
        var id := things[k].id
        if kind == "litter":
            # Litter has no name of its own: which piece it is, by its place in the list.
            id = str(k)
        if k >= _thing_views.size() or str(_thing_views[k].get_meta("kind", "")) != kind + id:
            var view := ThingModels.thing(kind, id)
            view.set_meta("kind", kind + id)
            add_child(view)
            if k < _thing_views.size():
                _free_thing(_thing_views[k])
                _thing_views[k] = view
            else:
                _thing_views.append(view)
        var at := things[k].position
        var visible := true
        if kind == "treasure":
            visible = world.reputation.step() >= _treasure_step(things[k].id)
        _thing_views[k].visible = visible
        _thing_views[k].position = Vector3(at.x, sin(world.time * 1.5 + k) * 0.08, -at.y)


## Frees the view of a thing, its materials taken off first: freed with the
## node, a material went before the part that drew it, which then asked for it
## (an error in the headless runs).
func _free_thing(view: Node3D) -> void:
    for found in view.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        part.material_override = null
        for surface in part.get_surface_override_material_count():
            part.set_surface_override_material(surface, null)
    view.queue_free()


func _treasure_step(id: String) -> int:
    for treasure in world.data.treasures:
        if treasure.id == id:
            return treasure.reputation
    return 99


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
