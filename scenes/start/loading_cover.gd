class_name LoadingCover
extends CanvasLayer

## The screen while the sea is made (after the start screen, and on a journey
## to the next region): a sea of rolling waves (loading_waves.gdshader), a word
## ("Diving in..."), a dolphin swimming across from left to right and leaping
## out of the water through the crests with splashes, again and again, and a
## row of glassy bubbles below that fill with light, pearl by pearl, as the
## sea is made (loading_pearls.gdshader).
##
## The dolphin is the 3D one of the game in pictures (DOLPHIN_SHEET) if the
## game has them; else one drawn here.
##
## The sea is made in one long step of the main thread (Sea._ready, mostly the
## land of the islands, Islands.build), with no frames drawn in between: on
## its own the screen would stand still for half a minute. So the making
## calls `tick()` as it goes (every node added to the tree, and the long loops
## of the land): every FRAME a tick moves the dolphin and draws a frame at
## once (RenderingServer.force_draw); the longest single steps run on another
## thread meanwhile (`while_ticking`). How much is made is the time against
## that of the last time the region was made (kept in the settings, Languages).
##
## The cover stays over the root (the scene changes under it) and fades out
## on the first frame of the new scene.

## The sheet of the dolphin's pictures (dev/pictures/loading_dolphin_sheet.gd):
## two rows of SHEET_FRAMES, swimming (a beat of the tail) and leaping
## (arched), seen from the side, looking right; the swimming at SHEET_FPS.
const DOLPHIN_SHEET := "res://assets/sprites/loading/dolphin_sheet.png"
const SHEET_FRAMES := 12
const SHEET_FPS := 12.0
## The dolphin's length on the screen (pixels).
const LENGTH := 230.0
## The longest time between two frames drawn while the sea is made (seconds).
const FRAME := 1.0 / 20.0
## How long the dolphin takes to cross the screen, and how long the cover fades.
const CROSSING := 4.5
const FADE := 0.6
## The pearls of progress: how many, where (pixels).
const PEARLS := 20
const PEARLS_Y := 960.0
const PEARL_SPACING := 52.0
## The surface of the water, and the depth the dolphin swims at (pixels).
const SURFACE := 560.0
const SWIM_DEPTH := 720.0
## How long a splash lasts (seconds), its drops and the spikes of its crown.
const SPLASH := 0.8
const DROPS := 14
const CROWN := 7
## About how long a region takes the first time.
const FIRST_SECONDS := 20.0
const SETTINGS_SECTION := "loading"
## The scale of what is not shown. (While the sea is made, a frame drawn by hand
## shows the new places and sizes of things at once, but not their `visible`.)
const HIDDEN := Vector2(0.0001, 0.0001)

## The cover shown now (null: nothing is loading, `tick()` does nothing).
static var _shown: LoadingCover = null

var _key := ""
var _from: Node = null
var _started := 0
var _drawn := 0
var _expected := 0.0
var _fading := -1.0
var _vsync := DisplayServer.VSYNC_ENABLED
var _dolphin := Node2D.new()
## The frames of the sheet (swimming, then leaping), empty without it.
var _frames: Array[Sprite2D] = []
var _frame_scale := 1.0
## Where the leap leaves the water and comes back (x, pixels).
var _leap_from := 0.0
var _leap_to := 0.0
## The bubbles behind the dolphin (loading_bubbles.gdshader, on the dolphin's clock).
var _air := ShaderMaterial.new()
## A splash where the dolphin goes through the surface: [node, when in the crossing, size].
var _splashes: Array[Array] = []
var _pearls := ShaderMaterial.new()


## Cover the screen with `text` while a new scene is made: the sea of the
## region `key` (to know how much there is to make, from the last time; ""
## neither knows nor remembers).
static func open(tree: SceneTree, text: String, key: String) -> LoadingCover:
    if _shown != null:
        _shown.queue_free()
    var cover := LoadingCover.new()
    cover._key = key
    cover._from = tree.current_scene
    cover._build(text)
    tree.root.add_child(cover)
    tree.node_added.connect(cover._on_node_added)
    _shown = cover
    return cover


## The making goes on: move the dolphin and draw a frame now if the last one is
## too long ago. Called often (it is cheap when it does not draw).
static func tick() -> void:
    if _shown == null:
        return
    var now := Time.get_ticks_msec()
    if now - _shown._drawn < FRAME * 1000.0:
        return
    var step := (now - _shown._drawn) / 1000.0
    _shown._drawn = now
    _shown._move(now)
    # (The step moves TIME on for the shader of the waves.)
    RenderingServer.force_draw(true, step)


## Do `work` (a call that touches nothing of the game, such as a triangulation)
## and give its result; while a cover is shown, on another thread, the frames
## going on meanwhile.
static func while_ticking(work: Callable) -> Variant:
    if _shown == null:
        return work.call()
    var result := []
    var task := WorkerThreadPool.add_task(func() -> void: result.append(work.call()))
    while not WorkerThreadPool.is_task_completed(task):
        tick()
        OS.delay_msec(4)
    WorkerThreadPool.wait_for_task_completion(task)
    return result[0]


func _init() -> void:
    layer = 128
    process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
    _started = Time.get_ticks_msec()
    _drawn = _started
    if _key != "":
        var settings := ConfigFile.new()
        settings.load(Languages.settings_path)
        _expected = float(settings.get_value(SETTINGS_SECTION, _key, 0.0))
    # While the main thread makes the sea, the frames are drawn by hand: no
    # waiting for the screen between them, and nothing of the 3D drawn under
    # the cover (it is made, not yet seen).
    _vsync = DisplayServer.window_get_vsync_mode()
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    get_viewport().disable_3d = true
    _move(_started)


func _process(delta: float) -> void:
    _move(Time.get_ticks_msec())
    if _fading < 0.0:
        var scene := get_tree().current_scene
        if scene != null and scene != _from:
            _done()
        return
    _fading += delta
    for child in get_children():
        (child as CanvasItem).modulate.a = 1.0 - clampf(_fading / FADE, 0.0, 1.0)
    if _fading >= FADE:
        queue_free()


func _exit_tree() -> void:
    if _shown == self:
        _shown = null
    _let_go()


func _on_node_added(_node: Node) -> void:
    tick()


## The frames are the game's own again.
func _let_go() -> void:
    if get_tree().node_added.is_connected(_on_node_added):
        get_tree().node_added.disconnect(_on_node_added)
    get_viewport().disable_3d = false
    DisplayServer.window_set_vsync_mode(_vsync)


## The new scene is made: all pearls full; remember how much it was, and fade.
func _done() -> void:
    _shown = null
    _let_go()
    if _key != "":
        var settings := ConfigFile.new()
        settings.load(Languages.settings_path)
        settings.set_value(SETTINGS_SECTION, _key, (Time.get_ticks_msec() - _started) / 1000.0)
        settings.save(Languages.settings_path)
    _fading = 0.0


## How much of the scene is made (0 to 1): the time against the last time's
## (never quite all until it is done), or a guess the first time.
func progress() -> float:
    if _fading >= 0.0:
        return 1.0
    var seconds := (Time.get_ticks_msec() - _started) / 1000.0
    if _expected <= 0.0:
        return 1.0 - exp(-seconds / FIRST_SECONDS)
    return minf(seconds / _expected, 0.97)


# --- The look ---------------------------------------------------------------------------


func _build(text: String) -> void:
    var sea := ColorRect.new()
    sea.set_anchors_preset(Control.PRESET_FULL_RECT)
    sea.size = Vector2(1920, 1080)
    sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/start/loading_waves.gdshader")
    material.set_shader_parameter("surface", SURFACE / 1080.0)
    material.set_shader_parameter("deep", StartStyle.DEEP)
    sea.material = material
    add_child(sea)
    var word := Label.new()
    word.text = text
    word.theme = StartStyle.theme()
    word.add_theme_font_size_override("font_size", 72)
    word.add_theme_constant_override("outline_size", 14)
    word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    word.position = Vector2(120, 120)
    word.size = Vector2(1680, 200)
    add_child(word)
    # The bubbles and the wake behind the dolphin: drawn by their shader.
    # (Only under the water and just above it, where they are.)
    var air := ColorRect.new()
    air.position = Vector2(0, SURFACE - 60.0)
    air.size = Vector2(1920, 1080 - air.position.y)
    air.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _air.shader = preload("res://scenes/start/loading_bubbles.gdshader")
    _air.set_shader_parameter("crossing", CROSSING)
    _air.set_shader_parameter("surface", SURFACE)
    _air.set_shader_parameter("swim_depth", SWIM_DEPTH)
    _air.set_shader_parameter("tail", LENGTH * 0.45)
    air.material = _air
    add_child(air)
    _build_dolphin()
    add_child(_dolphin)
    for x in _crossings():
        var splash := _splash()
        splash.position = Vector2(x, SURFACE)
        # Bigger where it dives back in (as the sea's splash of a leap).
        var diving := _path_at(x + 4.0).y > _path_at(x - 4.0).y
        _splashes.append([splash, (x + 200.0) / 2320.0 * CROSSING, 1.4 if diving else 1.0])
        add_child(splash)
        if x < 960.0:
            _leap_from = x
        elif _leap_to == 0.0:
            _leap_to = x
    # The pearls: one strip drawn by the shader.
    var pearls := ColorRect.new()
    pearls.size = Vector2(PEARLS * PEARL_SPACING + 40.0, 90.0)
    pearls.position = Vector2(960.0 - pearls.size.x * 0.5, PEARLS_Y - 45.0)
    pearls.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _pearls.shader = preload("res://scenes/start/loading_pearls.gdshader")
    _pearls.set_shader_parameter("count", PEARLS)
    _pearls.set_shader_parameter("strip_size", pearls.size)
    _pearls.set_shader_parameter("spacing", PEARL_SPACING)
    pearls.material = _pearls
    add_child(pearls)


## The dolphin: the frames of the sheet if the game has it (each a sprite of
## its own, shown in turn: showing one is at once, drawing again is not), else
## drawn.
func _build_dolphin() -> void:
    if not ResourceLoader.exists(DOLPHIN_SHEET):
        _dolphin.draw.connect(_draw_dolphin)
        return
    var sheet: Texture2D = load(DOLPHIN_SHEET)
    var size := Vector2(sheet.get_width() / SHEET_FRAMES, sheet.get_height() / 2.0)
    for row in 2:
        for k in SHEET_FRAMES:
            var frame := Sprite2D.new()
            frame.texture = sheet
            frame.region_enabled = true
            frame.region_rect = Rect2(Vector2(k, row) * size, size)
            # (The dolphin fills about two thirds of the width of its frame.)
            _frame_scale = LENGTH / (size.x * 0.66)
            frame.scale = HIDDEN
            _dolphin.add_child(frame)
            _frames.append(frame)


## A splash (as the rings on the water in the sea, Sea._splash): a ring of foam
## spreading on the surface, a crown of spray, and drops flung up in arcs.
## Moved and faded in `_move`, never drawn again.
func _splash() -> Node2D:
    var splash := Node2D.new()
    var ring := Node2D.new()
    ring.draw.connect(
        func() -> void: ring.draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 32, StartStyle.FOAM, 7.0, true)
    )
    splash.add_child(ring)
    # The spikes of the crown: one pixel high, stretched up by their scale.
    for k in CROWN:
        var spike := Node2D.new()
        var width := 7.0 + (k % 2) * 4.0
        spike.draw.connect(
            func() -> void:
                spike.draw_colored_polygon(
                    PackedVector2Array([Vector2(-width, 0), Vector2(0, -1), Vector2(width, 0)]),
                    Color(0.88, 0.97, 1.0, 0.9)
                )
        )
        spike.position.x = (k - (CROWN - 1) * 0.5) * 11.0
        spike.rotation = (k - (CROWN - 1) * 0.5) * 0.16
        splash.add_child(spike)
    for k in DROPS:
        var drop := Node2D.new()
        var radius := 3.5 + (k % 3) * 2.5
        var colour := StartStyle.FOAM if k % 2 == 0 else Color(0.75, 0.93, 0.98, 0.9)
        drop.draw.connect(func() -> void: drop.draw_circle(Vector2.ZERO, radius, colour))
        splash.add_child(drop)
    splash.scale = HIDDEN
    return splash


## Where the dolphin is at `seconds`: it swims across, undulating, and leaps
## out of the water in the middle of the screen. (The same in
## loading_bubbles.gdshader.)
static func _path(seconds: float) -> Vector2:
    return _path_at(-200.0 + fposmod(seconds, CROSSING) / CROSSING * 2320.0)


static func _path_at(x: float) -> Vector2:
    var leap := 400.0 * exp(-pow((x - 960.0) / 230.0, 2.0))
    return Vector2(x, SWIM_DEPTH - leap + 22.0 * sin(x / 70.0))


## Where the dolphin goes through the surface, out and in (x, pixels).
static func _crossings() -> PackedFloat32Array:
    var result := PackedFloat32Array()
    var x := -200.0
    while x < 2120.0:
        if (_path_at(x).y > SURFACE) != (_path_at(x + 4.0).y > SURFACE):
            result.append(x + 2.0)
        x += 4.0
    return result


func _move(now: int) -> void:
    var seconds := (now - _started) / 1000.0
    var at := _path(seconds)
    var ahead := _path(seconds + 0.02)
    _dolphin.position = at
    # Back at the left edge it starts anew: no turning on the way.
    if ahead.x > at.x:
        _dolphin.rotation = (ahead - at).angle()
    if not _frames.is_empty():
        # The tail beats while it swims; out of the water it arches.
        var shown := int(seconds * SHEET_FPS) % SHEET_FRAMES
        if at.x > _leap_from and at.x < _leap_to:
            var f := (at.x - _leap_from) / (_leap_to - _leap_from)
            shown = SHEET_FRAMES + mini(SHEET_FRAMES - 1, int(f * SHEET_FRAMES))
        for k in _frames.size():
            _frames[k].scale = Vector2.ONE * _frame_scale if k == shown else HIDDEN
    _air.set_shader_parameter("now", seconds)
    var phase := fposmod(seconds, CROSSING)
    for pair in _splashes:
        _animate_splash(pair, fposmod(phase - float(pair[1]), CROSSING))
    _pearls.set_shader_parameter("progress", progress())


func _animate_splash(pair: Array, since: float) -> void:
    var splash: Node2D = pair[0]
    splash.scale = Vector2.ONE * float(pair[2]) if since < SPLASH else HIDDEN
    if since >= SPLASH:
        return
    var f := since / SPLASH
    splash.modulate.a = 1.0 - f * f
    # The ring spreads flat on the water (Sea._draw_splashes).
    var ring := 1.0 + f * 3.0
    (splash.get_child(0) as Node2D).scale = Vector2(ring, ring * 0.22)
    # The crown rises and falls back.
    for k in CROWN:
        var high := (70.0 + 30.0 * float((k * 5) % 3)) * sin(minf(f * 1.6, 1.0) * PI)
        (splash.get_child(1 + k) as Node2D).scale = Vector2(1.0 - f * 0.5, maxf(high, 0.01))
    for k in DROPS:
        var side := (k - (DROPS - 1) * 0.5) / DROPS
        var speed := Vector2(side * 700.0, -380.0 - 140.0 * float((k * 7) % 4))
        var drop := splash.get_child(1 + CROWN + k) as Node2D
        drop.position = speed * since + Vector2(0, 1500.0) * since * since
        # Back in the water, it is gone.
        drop.scale = Vector2.ONE if drop.position.y < 4.0 else HIDDEN


## A dolphin seen from the side, looking right, LENGTH long, its middle at 0.
func _draw_dolphin() -> void:
    var body := PackedVector2Array(
        [
            Vector2(100, 6),
            Vector2(86, 0),
            Vector2(70, -14),
            Vector2(50, -24),
            Vector2(10, -28),
            Vector2(-30, -22),
            Vector2(-62, -11),
            Vector2(-86, -4),
            Vector2(-86, 4),
            Vector2(-62, 9),
            Vector2(-30, 17),
            Vector2(10, 22),
            Vector2(50, 18),
            Vector2(72, 12),
            Vector2(88, 9),
        ]
    )
    var fin := PackedVector2Array(
        [
            Vector2(18, -27),
            Vector2(2, -46),
            Vector2(-14, -58),
            Vector2(-10, -42),
            Vector2(-24, -23),
        ]
    )
    var flukes := PackedVector2Array(
        [
            Vector2(-82, -4),
            Vector2(-102, -24),
            Vector2(-112, -22),
            Vector2(-98, 0),
            Vector2(-112, 22),
            Vector2(-102, 24),
            Vector2(-82, 4),
        ]
    )
    var flipper := PackedVector2Array(
        [
            Vector2(42, 12),
            Vector2(22, 34),
            Vector2(14, 32),
            Vector2(26, 12),
        ]
    )
    var belly := PackedVector2Array(
        [
            Vector2(88, 9),
            Vector2(60, 4),
            Vector2(20, 8),
            Vector2(-30, 8),
            Vector2(-62, 6),
            Vector2(-30, 17),
            Vector2(10, 22),
            Vector2(50, 18),
            Vector2(72, 12),
        ]
    )
    _dolphin.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * LENGTH / 212.0)
    var grey := Color(0.5, 0.64, 0.76)
    for part: PackedVector2Array in [fin, flukes, body]:
        _dolphin.draw_colored_polygon(part, grey)
    _dolphin.draw_colored_polygon(belly, Color(0.86, 0.9, 0.92))
    _dolphin.draw_colored_polygon(flipper, grey.darkened(0.2))
    for part: PackedVector2Array in [fin, flukes, body]:
        var outline := part.duplicate()
        outline.append(outline[0])
        _dolphin.draw_polyline(outline, StartStyle.INK, 3.0, true)
    _dolphin.draw_circle(Vector2(62, -7), 4.5, StartStyle.INK)
    _dolphin.draw_circle(Vector2(63, -8.5), 1.5, Color.WHITE)
    # The smile.
    _dolphin.draw_arc(Vector2(84, -6), 12.0, 0.9, 1.9, 8, StartStyle.INK, 2.5, true)
