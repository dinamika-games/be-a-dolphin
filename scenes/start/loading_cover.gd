class_name LoadingCover
extends CanvasLayer

## The screen while the sea is made (after the start screen, and on a journey
## to the next region): a sea of rolling waves (loading_waves.gdshader), a word
## ("Diving in..."), a dolphin swimming across from left to right and leaping
## out of the water through the crests with splashes, again and again, and a
## row of glassy bubbles below that fill with light, pearl by pearl, as the
## sea is made (loading_pearls.gdshader), with a small text beside them of what
## is being made (`stage`).
##
## At the first loading of a voyage, the story of the three pods is told in the
## upper half, in pictures with a line each (STORY), the last of which names the
## player's dolphin. The screen stays until the story is told to its end: a sea
## made sooner waits, standing still (`_hold`), and the bubbles fill with the
## story, as many with each picture.
##
## The dolphin is the 3D one of the game in pictures (DOLPHIN_SHEET).
##
## The sea is made in one long step of the main thread (Sea._ready, mostly the
## land of the islands, Islands.build), with no frames drawn in between: on
## its own the screen would stand still for half a minute. So the making
## calls `tick()` as it goes (every node added to the tree, and the long loops
## of the land): every FRAME a tick moves the dolphin and draws a frame at
## once (RenderingServer.force_draw); the longest steps run on other threads
## meanwhile (`while_ticking`, `all_while_ticking`), the frames going on. How
## much is made is the time against that of the last time the region was made
## (kept in the settings, Languages).
##
## Every frame drawn takes its time from the making, so the frames must be
## cheap: all but the texts is drawn into a picture of its own (`_picture`),
## smaller and smaller while its frames take longer than DEAR (DrawnSize), and
## stretched over the screen; and the bubbles and the splashes are small
## squares moved by their shaders, not looked for at every pixel.
##
## The cover stays over the root (the scene changes under it) and fades out
## on the first frame of the new scene.

## The sheet of the dolphin's pictures (dev/pictures/loading_dolphin_sheet.gd):
## SHEET_FRAMES of one whole beat of its tail, then as many of a leap, seen from
## the side, looking right.
const DOLPHIN_SHEET := preload("res://assets/sprites/loading/dolphin_sheet.png")
const SHEET_FRAMES := 24
const SHEET_COLUMNS := 6
const SHEET_ROWS := 8
## About how many beats of the tail a second (a whole number up to the leap,
## which starts from the first pose of the beat, and after it).
const BEATS := 1.5
## The dolphin's length on the screen (pixels).
const LENGTH := 230.0
## The time between two frames drawn while the main thread makes the sea, and
## while other threads do (seconds).
const FRAME := 1.0 / 30.0
const FREE_FRAME := 1.0 / 60.0
## The drawing takes at most this share of the time of the main thread: when
## its frames are dearer, they come less often (but at least every SLOWEST).
const DRAWING_SHARE := 0.25
const SLOWEST := 1.0 / 12.0
## A frame taking longer than this (seconds, the mean of the last few) is
## drawn smaller.
const DEAR := 0.012
const MEASURED := 6
## Standing still for longer than this is seen as a stutter (seconds).
const STUTTER := 0.08
## The other thread gives way to a frame that is this late, for so long at most
## (milliseconds; `_give_way`).
const LATE := 25
const LONGEST_WAY := 100
## The game's own frames coming slower than this (seconds, on a screen of 60 Hz)
## are too dear, by the middle one of so many.
const SLOW_FRAME := 0.022
const WATCHED := 15
## The dolphin moves on by this much at most in a frame, and stays away between
## two crossings this long at most, counted by such steps (seconds).
const LONGEST_STEP := 0.034
const LONGEST_AWAY := 1.0
## The size of the screen everything is placed on.
const SCREEN := Vector2(1920.0, 1080.0)
## How long the dolphin takes to cross the screen, and how long the cover fades.
const CROSSING := 4.5
const FADE := 0.6
## The pearls of progress: how many, where (pixels).
const PEARLS := 20
const PEARLS_Y := 960.0
const PEARL_SPACING := 52.0
## The small text beside the pearls: its size, and how wide it may be (pixels).
const STAGE_FONT := 24
const STAGE_WIDTH := 380.0
## What is being made (`stage`), in the order it is made.
# i18n: small text beside the progress bubbles while the sea loads: what is being made right now
const STAGES := {
    "missions": "Reading the missions...",
    "map": "Drawing the map...",
    "islands": "Building the islands...",
    "towns": "Building the towns...",
    "shores": "Shaping the shores...",
    "trees": "Planting the trees...",
    "water": "Filling the sea with water...",
    "wrecks": "Sinking the shipwrecks...",
    "fish": "Calling the fish...",
    "seagrass": "Planting the seagrass...",
    "boats": "Calling the boats and the divers...",
}
## The story of the pods (DESIGN.md, section 3), one line to each picture
## (STORY_PICTURES, numbered from 1). Without its pictures only the lines show.
# i18n: the story of the dolphins, one line with each picture, told while the sea loads
const STORY := [
    "Long ago, all the dolphins of these islands were one big pod.",
    "Then came a winter without sardines. The hungry dolphins fought over the last shoal.",
    "While they fought, little Mali swam into a fishing net. He never came home.",
    "The pod broke in three: one in the bays, one by the cliffs, one far out in the open sea.",
    "Now the sardines are few again, and each pod says the others take its fish.",
    "Can {mira} bring the three pods together again?",
]
const STORY_PICTURES := "res://assets/sprites/story/story_%d.png"
## Each stays this long (seconds; longer, all alike, where the sea took longer to
## make last time), and comes and goes in this long.
const STORY_TIME := 7.0
const STORY_FADE := 0.6
## The picture (16:9) and the line beside it, or alone (pixels): clear of the
## dolphin's leap in the middle. Without the story, the word stands there.
const STORY_PICTURE := Rect2(70.0, 40.0, 640.0, 360.0)
const STORY_LINE := Rect2(760.0, 130.0, 1090.0, 180.0)
const STORY_LINE_ALONE := Rect2(260.0, 130.0, 1400.0, 180.0)
const STORY_FONT := 40
const WORD_ALONE := Rect2(260.0, 110.0, 1400.0, 120.0)
## The surface of the water, and the depth the dolphin swims at (pixels).
const SURFACE := 560.0
const SWIM_DEPTH := 720.0
## The leap: how high above the surface (2.5 m for a dolphin of LENGTH), the
## pull of the earth at that scale (pixels per second squared), which gives
## how long and how far it leaps, and the run-up and the dive before and after it.
const LEAP_HEIGHT := 230.0
const LEAP_GRAVITY := 950.0
const RUN_UP := 330.0
## A splash starts as the snout goes through, this much before the middle (seconds).
const SNOUT_AHEAD := 0.08
## How long a splash lasts (seconds), and its pieces of water (the jets, the
## spray and the mist of loading_splash.gdshader).
const SPLASH := 1.5
const SPLASH_PIECES := 11 * 12 + 70 + 16
## The bubbles (loading_bubbles.gdshader).
const BUBBLES := 80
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
## All but the texts, drawn at `_level` of DrawnSize.WIDTHS.
var _picture := SubViewport.new()
var _level := 0
## How long the last frames took to draw (seconds), summed over `_measured`.
var _cost := 0.0
var _measured := 0
## The time to the next frame.
var _wait := FRAME
## For the log (--verbose): the stage being made, since when, its frames, the
## longest time between two of them and the time spent drawing (milliseconds).
var _stage := "start"
var _stage_from := 0
var _stage_frames := 0
var _stage_longest := 0
var _stage_drawing := 0.0
## The frames are the game's own (`leave_the_frames`).
var _left := false
var _maker: SeaMaker = null
## The frame (when it began) that the other thread gave way to last.
var _gave_way_to := -1
## An empty mesh, to ask the graphics card about (`settle`).
var _question := ArrayMesh.new()
## Then the dolphin has a clock of its own (seconds), which no long frame moves
## far, and which stands while the dolphin is out of the picture and `_maker`
## needs that. The water goes on by `_flowed` meanwhile.
var _swum := 0.0
var _flowed := 0.0
var _away := 0.0
## For the bubbles: how long it stood in all, and the last time since when (on
## the clock of the water, `_swum` + `_waited`) and how long.
var _waited := 0.0
var _held_from := -100.0
var _held := 0.0
var _steps: Array[float] = []
var _slow_ones := 0
## The largest size (of DrawnSize.WIDTHS) that may still be tried.
var _largest := 0
var _dolphin := Node2D.new()
var _skin := ShaderMaterial.new()
## Where the leap leaves the water and comes back (x, pixels).
var _leap_from := 0.0
var _leap_to := 0.0
## The bubbles and the wake behind the dolphin, on the dolphin's clock.
var _air := ShaderMaterial.new()
var _wake := ShaderMaterial.new()
var _wake_strip := ColorRect.new()
## A splash where the dolphin goes through the surface: [its materials, when in the crossing].
var _splashes: Array[Array] = []
var _pearls := ShaderMaterial.new()
var _waves := ShaderMaterial.new()
## The texts of the stages (each drawn once, beforehand, and shown by its scale).
var _stages := {}
## The parts of the story (Node2D; none: it is not told), and how long each stays.
var _story: Array[Node2D] = []
var _part_time := STORY_TIME
## How long the new scene took to make (seconds), once it is made.
var _made_in := -1.0
## The scene that waits for the end of the story, and how it was before.
var _held_scene: Node = null
var _held_mode := Node.PROCESS_MODE_INHERIT
var _held_drawing := SubViewport.UPDATE_ALWAYS


## Cover the screen with `text` while a new scene is made: the sea of the
## region `key` (to know how much there is to make, from the last time; ""
## neither knows nor remembers). With `story`, the story is told, all of it.
static func open(tree: SceneTree, text: String, key: String, story: bool = false) -> LoadingCover:
    if _shown != null:
        _shown.queue_free()
    var cover := LoadingCover.new()
    cover._key = key
    cover._from = tree.current_scene
    cover._build(text, story)
    tree.root.add_child(cover)
    tree.node_added.connect(cover._on_node_added)
    _shown = cover
    return cover


## Go to the scene at `path`, read on another thread meanwhile.
static func go_to(tree: SceneTree, path: String) -> void:
    ResourceLoader.load_threaded_request(path)
    while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
        await tree.process_frame
    tree.change_scene_to_packed(ResourceLoader.load_threaded_get(path) as PackedScene)


## Whether the sea is being made now, under the cover.
static func is_making() -> bool:
    return _shown != null


## The making goes on: move the dolphin and draw a frame now if the last one is
## too long ago. Called often (it is cheap when it does not draw). On the other
## thread, it only gives way to a frame that takes too long.
static func tick() -> void:
    if _shown == null:
        return
    if not _by_hand():
        _shown._give_way()
        return
    if Time.get_ticks_msec() - _shown._drawn >= _shown._wait * 1000.0:
        _shown._draw_now(FRAME)


## On the other thread: what it sends to the graphics card keeps the main thread
## busy for as long as more of it comes, so when the frame is late, send nothing
## until the next one begins (but at most once for each frame, and not for long:
## no frames come for a while when the window is not shown).
func _give_way() -> void:
    var frame := _drawn
    if not _left or frame == _gave_way_to or SeaMaker.on_main_thread():
        return
    if Time.get_ticks_msec() - frame < LATE:
        return
    _gave_way_to = frame
    while _drawn == frame and Time.get_ticks_msec() - frame < LATE + LONGEST_WAY:
        OS.delay_usec(500)


## The other thread has just loaded or made something large (a texture, a shader,
## a mesh): wait until the graphics card has it (a question to it is answered
## only then), and give way if the frame is late by it. So no two large things
## stop the same frame.
static func settle() -> void:
    if _shown == null or not _shown._left or SeaMaker.on_main_thread():
        return
    RenderingServer.mesh_get_surface_count(_shown._question.get_rid())
    _shown._give_way()


## Move everything on and draw a frame; the next one at least `frame` seconds later.
func _draw_now(frame: float) -> void:
    var now := Time.get_ticks_msec()
    var step := (now - _drawn) / 1000.0
    _stage_frames += 1
    _stage_longest = maxi(_stage_longest, now - _drawn)
    if step > STUTTER:
        _log_stutter("made", step)
    _drawn = now
    _flowed += minf(step, LONGEST_STEP)
    _move(now)
    var before := Time.get_ticks_usec()
    # (The step moves TIME on for the shader of the waves.)
    RenderingServer.force_draw(true, step)
    var seconds := (Time.get_ticks_usec() - before) / 1e6
    _stage_drawing += seconds * 1000.0
    if seconds > STUTTER:
        _log_stutter("drawn", seconds)
    _measure(seconds, frame)
    # The window's events, for Esc and the closing of the window (Leave).
    DisplayServer.process_events()


## A frame took `seconds` to draw: draw smaller if the frames are too dear.
func _measure(seconds: float, frame: float) -> void:
    _wait = clampf(seconds / DRAWING_SHARE, frame, maxf(frame, SLOWEST))
    _cost += seconds
    _measured += 1
    if _measured < MEASURED:
        return
    if _cost / _measured > DEAR and _level < DrawnSize.LAST:
        _level += 1
        _picture.size = DrawnSize.of(SCREEN, _level)
    _cost = 0.0
    _measured = 0


## From now on, `id` of STAGES is being made: say so beside the pearls, at once.
static func stage(id: String) -> void:
    if _shown == null:
        return
    if _by_hand():
        _shown._show_stage(id)
        _shown._draw_now(FRAME)
    else:
        # (From the other thread: at the end of the frame.)
        _shown._show_stage.call_deferred(id)


func _show_stage(id: String) -> void:
    _log_stage(id)
    for other: String in _stages:
        (_stages[other] as Node2D).scale = Vector2.ONE if other == id else HIDDEN


## Whether the main thread makes the sea now and draws the frames in between.
static func _by_hand() -> bool:
    return not _shown._left and OS.get_thread_caller_id() == OS.get_main_thread_id()


## For the log (--verbose): the animation stood still for `seconds`, and what
## was being made or drawn then.
func _log_stutter(what: String, seconds: float) -> void:
    if not OS.is_stdout_verbose():
        return
    var at := ""
    for one: Dictionary in get_stack().slice(2, 8):
        at += " < %s:%d %s" % [str(one["source"]).get_file(), one["line"], one["function"]]
    print("Stutter: ", roundi(seconds * 1000.0), " ms ", what, at)


func _log_stage(next: String) -> void:
    var now := Time.get_ticks_msec()
    print_verbose(
        (
            "Loading: %s took %d ms, %d frames, at most %d ms apart, %d ms of drawing at %s"
            % [
                _stage,
                now - _stage_from,
                _stage_frames,
                _stage_longest,
                roundi(_stage_drawing),
                _picture.size
            ]
        )
    )
    _stage = next
    _stage_from = now
    _stage_frames = 0
    _stage_longest = 0
    _stage_drawing = 0.0


## The sea is made on another thread from now on (SeaMaker): the frames are the
## game's own, one with each of the screen, and none is drawn by hand.
static func leave_the_frames(maker: SeaMaker) -> void:
    _shown._left = true
    _shown._maker = maker
    DisplayServer.window_set_vsync_mode(_shown._vsync)


## Do `work` (a call that touches nothing of the game, such as a triangulation)
## and give its result; while a cover is shown, on another thread, the frames
## going on meanwhile.
static func while_ticking(work: Callable) -> Variant:
    if _shown == null or not _by_hand():
        return work.call()
    var result := []
    var task := WorkerThreadPool.add_task(func() -> void: result.append(work.call()))
    while not WorkerThreadPool.is_task_completed(task):
        _wait_and_draw()
    WorkerThreadPool.wait_for_task_completion(task)
    return result[0]


## Do `work` for each number from 0 to `count` - 1, on all the cores at once,
## and wait for it (it must touch nothing of the game but what is its own);
## while a cover is shown, the frames go on meanwhile.
static func all_while_ticking(work: Callable, count: int) -> void:
    if count <= 0:
        return
    var group := WorkerThreadPool.add_group_task(work, count)
    while _shown != null and _by_hand() and not WorkerThreadPool.is_group_task_completed(group):
        _wait_and_draw()
    WorkerThreadPool.wait_for_group_task_completion(group)


## The main thread has nothing to do but the frames.
static func _wait_and_draw() -> void:
    if Time.get_ticks_msec() - _shown._drawn >= FREE_FRAME * 1000.0:
        _shown._draw_now(FREE_FRAME)
    else:
        OS.delay_msec(1)


func _pause_camera(paused: bool) -> void:
    var service := get_node_or_null("/root/Vision/Service")
    if service != null:
        service.call("PauseCamera", paused)


func _init() -> void:
    layer = 128
    process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
    _started = Time.get_ticks_msec()
    # NOTE (mristin):
    # With the camera on, a frame forced while the sea is made crashed the
    # game (2026-12-29; the camera's feed is updated in the forced frame,
    # it seems). So the camera rests until the sea is made (`_let_go`).
    _pause_camera(true)
    _drawn = _started
    _stage_from = _started
    if _key != "":
        var settings := ConfigFile.new()
        settings.load(Languages.settings_path)
        _expected = float(settings.get_value(SETTINGS_SECTION, _key, 0.0))
    _part_time = maxf(STORY_TIME, _expected / STORY.size())
    # While the main thread makes the sea, the frames are drawn by hand: no
    # waiting for the screen between them, and nothing of the 3D drawn under
    # the cover (it is made, not yet seen).
    _vsync = DisplayServer.window_get_vsync_mode()
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    get_viewport().disable_3d = true
    # No input reaches the half-made sea (only Leave listens to the window).
    get_tree().root.gui_disable_input = true
    _move(_started)


func _process(delta: float) -> void:
    if _left:
        _swim_on(minf(delta, LONGEST_STEP))
    else:
        _move(Time.get_ticks_msec())
    if _fading < 0.0:
        var scene := get_tree().current_scene
        if scene != null and scene != _from and (scene is not Sea or (scene as Sea).is_made):
            var seconds := (Time.get_ticks_msec() - _started) / 1000.0
            if _made_in < 0.0:
                _made_in = seconds
            if is_told(seconds):
                _done()
            elif _held_scene == null:
                _hold(scene)
        return
    _fading += delta
    for child in get_children():
        if child is CanvasItem:
            (child as CanvasItem).modulate.a = 1.0 - clampf(_fading / FADE, 0.0, 1.0)
    if _fading >= FADE:
        queue_free()


## Whether the story is told to its end `seconds` after the start (or is not told).
func is_told(seconds: float) -> bool:
    return _story.is_empty() or seconds >= _part_time * STORY.size()


## The new scene is made before the story is told: it stands still, and nothing of
## it is drawn under the cover, until `_release`.
func _hold(scene: Node) -> void:
    _held_scene = scene
    _held_mode = scene.process_mode
    scene.process_mode = Node.PROCESS_MODE_DISABLED
    if scene is Sea:
        var view := (scene as Sea).view
        _held_drawing = view.render_target_update_mode
        view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _release() -> void:
    if is_instance_valid(_held_scene):
        _held_scene.process_mode = _held_mode
        if _held_scene is Sea:
            (_held_scene as Sea).view.render_target_update_mode = _held_drawing
    _held_scene = null


## Move on by `step` in one of the game's own frames. Between two crossings the
## dolphin stays away while something has to be done that stops the frames.
func _swim_on(step: float) -> void:
    if _fading < 0.0:
        _watch_frame(Time.get_ticks_msec())
    _flowed += step
    var next := _swum + step
    var at_the_edge := floorf(next / CROSSING) > floorf(_swum / CROSSING) or _swum == 0.0
    if _fading < 0.0 and at_the_edge and _maker.needs_her_away() and _away < LONGEST_AWAY:
        if _away == 0.0:
            _held_from = _swum + _waited
            _held = 0.0
        _away += step
        _held += step
        _waited += step
        _maker.while_away()
    else:
        _away = 0.0
        _swum = next
    _move(_started + roundi(_swum * 1000.0), Time.get_ticks_msec())


## One of the game's own frames: draw smaller only if they cannot keep up with
## the screen, and larger while they do.
func _watch_frame(now: int) -> void:
    var step := (now - _drawn) / 1000.0
    _drawn = now
    _stage_frames += 1
    _stage_longest = maxi(_stage_longest, roundi(step * 1000.0))
    if step > STUTTER:
        _log_stutter("unseen" if _away > 0.0 else "in a frame", step)
    if step > STUTTER or _away > 0.0:
        return
    _steps.append(step)
    if _steps.size() < WATCHED:
        return
    # (The middle one: a single long frame says nothing about the drawing.)
    _steps.sort()
    var middle := _steps[WATCHED / 2]
    _steps.clear()
    var refresh := DisplayServer.screen_get_refresh_rate()
    if middle > SLOW_FRAME * 60.0 / (refresh if refresh > 0.0 else 60.0):
        # Too large to keep up with the screen, twice running: smaller, and
        # never so large again.
        _slow_ones += 1
        if _slow_ones >= 2:
            _slow_ones = 0
            _largest = mini(_level + 1, DrawnSize.LAST)
            _draw_at(_largest)
        return
    _slow_ones = 0
    if _level > _largest:
        _draw_at(_level - 1)


func _draw_at(level: int) -> void:
    if level == _level:
        return
    _level = level
    _picture.size = DrawnSize.of(SCREEN, _level)
    print_verbose("Loading: drawn at ", _picture.size)


func _exit_tree() -> void:
    if _shown == self:
        _shown = null
    _release()
    _let_go()


func _on_node_added(_node: Node) -> void:
    tick()


## The frames are the game's own again.
func _let_go() -> void:
    if get_tree().node_added.is_connected(_on_node_added):
        get_tree().node_added.disconnect(_on_node_added)
    get_viewport().disable_3d = false
    get_tree().root.gui_disable_input = false
    DisplayServer.window_set_vsync_mode(_vsync)
    _pause_camera(false)


## The new scene is made: all pearls full; remember how much it was, and fade.
func _done() -> void:
    _log_stage("")
    _shown = null
    _release()
    _let_go()
    if _level != DrawnSize.remembered("loading"):
        DrawnSize.remember("loading", _level)
    if _key != "":
        var settings := ConfigFile.new()
        settings.load(Languages.settings_path)
        # (Without the wait for the end of the story.)
        settings.set_value(SETTINGS_SECTION, _key, _made_in)
        settings.save(Languages.settings_path)
    _fading = 0.0


## How much of the scene is made (0 to 1) `seconds` after the start: the time
## against the last time's (never quite all until it is done), or a guess the first
## time; with the story, how much of it is told.
func progress(seconds: float) -> float:
    if _fading >= 0.0:
        return 1.0
    if not _story.is_empty():
        return minf(seconds / (_part_time * STORY.size()), 0.97)
    if _expected <= 0.0:
        return 1.0 - exp(-seconds / FIRST_SECONDS)
    return minf(seconds / _expected, 0.97)


# --- The look ---------------------------------------------------------------------------


func _build(text: String, story: bool) -> void:
    _level = DrawnSize.remembered("loading")
    _picture.size = DrawnSize.of(SCREEN, _level)
    # (What is in it is placed as on the whole screen.)
    _picture.size_2d_override = Vector2i(SCREEN)
    _picture.size_2d_override_stretch = true
    _picture.disable_3d = true
    _picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(_picture)
    var stretched := TextureRect.new()
    stretched.texture = _picture.get_texture()
    stretched.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    stretched.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    stretched.size = SCREEN
    stretched.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(stretched)
    var sea := ColorRect.new()
    sea.size = SCREEN
    sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _waves.shader = preload("res://scenes/start/loading_waves.gdshader")
    _waves.set_shader_parameter("surface", SURFACE / 1080.0)
    _waves.set_shader_parameter("deep", StartStyle.DEEP)
    sea.material = _waves
    _picture.add_child(sea)
    var word := Label.new()
    word.text = text
    word.theme = StartStyle.theme()
    word.add_theme_font_size_override("font_size", 56)
    word.add_theme_constant_override("outline_size", 14)
    word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    var beside := ResourceLoader.exists(STORY_PICTURES % 1)
    var line := STORY_LINE if beside else STORY_LINE_ALONE
    word.position = Vector2(line.position.x, 30.0) if story else WORD_ALONE.position
    word.size = Vector2(line.size.x, 90.0) if story else WORD_ALONE.size
    add_child(word)
    if story:
        _build_story(line)
    # The bubbles and the wake behind the dolphin.
    _wake.shader = preload("res://scenes/start/loading_wake.gdshader")
    _wake_strip.size = Vector2(640.0, 240.0)
    _wake_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _wake_strip.material = _wake
    var wake := Node2D.new()
    wake.add_child(_wake_strip)
    _picture.add_child(wake)
    _air.shader = preload("res://scenes/start/loading_bubbles.gdshader")
    _air.set_shader_parameter("crossing", CROSSING)
    _air.set_shader_parameter("tail", LENGTH * 0.45)
    for behind: ShaderMaterial in [_air, _wake]:
        behind.set_shader_parameter("surface", SURFACE)
        behind.set_shader_parameter("swim_depth", SWIM_DEPTH)
        behind.set_shader_parameter("leap_height", LEAP_HEIGHT)
        behind.set_shader_parameter("leap_half", _leap_half())
        behind.set_shader_parameter("run_up", RUN_UP)
    _picture.add_child(_squares(BUBBLES, _air, Rect2(Vector2.ZERO, SCREEN)))
    _build_dolphin()
    _picture.add_child(_dolphin)
    for x in _crossings():
        if x < SCREEN.x * 0.5:
            _leap_from = x
        else:
            _leap_to = x
        # Bigger where it dives back in.
        var diving := _path_at(x + 4.0).y > _path_at(x - 4.0).y
        _build_splash(x, 1.25 if diving else 0.95)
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
    _picture.add_child(pearls)
    for id: String in STAGES:
        _stages[id] = _stage_text(tr(STAGES[id]))
        _stages[id].position = Vector2(pearls.position.x + pearls.size.x + 10.0, PEARLS_Y)
        add_child(_stages[id])


## The parts of the story, all made now and shown one after the other (`_tell`).
func _build_story(line: Rect2) -> void:
    for k in STORY.size():
        var part := Node2D.new()
        var path := STORY_PICTURES % (k + 1)
        if ResourceLoader.exists(path):
            var frame := Panel.new()
            var style := StyleBoxFlat.new()
            style.bg_color = Color.WHITE
            style.set_corner_radius_all(14)
            style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
            style.shadow_size = 14
            frame.add_theme_stylebox_override("panel", style)
            frame.position = STORY_PICTURE.position - Vector2.ONE * 8.0
            frame.size = STORY_PICTURE.size + Vector2.ONE * 16.0
            part.add_child(frame)
            var picture := TextureRect.new()
            picture.texture = load(path)
            picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
            picture.position = STORY_PICTURE.position
            picture.size = STORY_PICTURE.size
            part.add_child(picture)
        var label := Label.new()
        label.text = Grammar.format(tr(STORY[k]), Session.words())
        label.theme = StartStyle.theme()
        label.add_theme_font_size_override("font_size", STORY_FONT)
        label.add_theme_constant_override("outline_size", 10)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        label.position = line.position
        label.size = line.size
        part.add_child(label)
        part.scale = HIDDEN
        add_child(part)
        _story.append(part)


## Which part of the story is told `seconds` after the start: the last one stays
## until the sea is made.
func _part_at(seconds: float) -> int:
    return mini(int(seconds / _part_time), STORY.size() - 1)


func _tell(seconds: float) -> void:
    if _story.is_empty():
        return
    var now := _part_at(seconds)
    var into := seconds - now * _part_time
    for k in _story.size():
        _story[k].scale = Vector2.ONE if k == now else HIDDEN
    var shown := smoothstep(0.0, STORY_FADE, into)
    if now < STORY.size() - 1:
        shown *= 1.0 - smoothstep(_part_time - STORY_FADE, _part_time, into)
    _story[now].modulate.a = shown


## A small text, left and in the middle of its place. (A label moves only when
## it is drawn again, a Node2D at once: hence the node around it.)
func _stage_text(text: String) -> Node2D:
    var place := Node2D.new()
    var label := Label.new()
    label.text = text
    label.theme = StartStyle.theme()
    label.add_theme_font_size_override("font_size", STAGE_FONT)
    label.add_theme_constant_override("outline_size", 6)
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.position = Vector2(0, -45)
    label.size = Vector2(STAGE_WIDTH, 90)
    place.add_child(label)
    place.scale = HIDDEN
    return place


## The dolphin: one picture of the sheet at a time, its middle at 0.
func _build_dolphin() -> void:
    var cell := DOLPHIN_SHEET.get_size() / Vector2(SHEET_COLUMNS, SHEET_ROWS)
    var picture := TextureRect.new()
    picture.texture = DOLPHIN_SHEET
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # (The dolphin fills about two thirds of the width of its cell.)
    picture.size = cell * LENGTH / (cell.x * 0.66)
    picture.position = -picture.size * 0.5
    _skin.shader = preload("res://scenes/start/loading_dolphin.gdshader")
    _skin.set_shader_parameter("cells", Vector2(SHEET_COLUMNS, SHEET_ROWS))
    picture.material = _skin
    _dolphin.add_child(picture)


## Many small squares, which `material` places and draws (within `box`).
func _squares(count: int, material: ShaderMaterial, box: Rect2) -> MultiMeshInstance2D:
    var square := QuadMesh.new()
    var squares := MultiMesh.new()
    squares.mesh = square
    squares.instance_count = count
    for k in count:
        squares.set_instance_transform_2d(k, Transform2D())
    # (Their places are known only to the shader.)
    squares.custom_aabb = AABB(
        Vector3(box.position.x, box.position.y, -1.0), Vector3(box.size.x, box.size.y, 2.0)
    )
    var node := MultiMeshInstance2D.new()
    node.multimesh = squares
    node.material = material
    return node


## The splash where the dolphin goes through the surface at `x`: the foam and
## the rings on the water, and the water flung up.
func _build_splash(x: float, strength: float) -> void:
    var foam := ColorRect.new()
    foam.size = Vector2(460.0, 84.0) * strength
    foam.position = Vector2(x, SURFACE + 4.0) - foam.size * 0.5
    foam.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var on_water := ShaderMaterial.new()
    on_water.shader = preload("res://scenes/start/loading_foam.gdshader")
    foam.material = on_water
    _picture.add_child(foam)
    var flung := ShaderMaterial.new()
    flung.shader = preload("res://scenes/start/loading_splash.gdshader")
    var water := _squares(SPLASH_PIECES, flung, Rect2(-700.0, -700.0, 1400.0, 1000.0))
    water.position = Vector2(x, SURFACE)
    _picture.add_child(water)
    for material: ShaderMaterial in [on_water, flung]:
        material.set_shader_parameter("strength", strength)
    on_water.set_shader_parameter("life", SPLASH)
    _splashes.append([[on_water, flung], (x + 200.0) / 2320.0 * CROSSING - SNOUT_AHEAD])


## Where the dolphin is at `seconds`: it swims across, undulating, comes up
## faster and faster and leaps out of the water in the middle of the screen.
## (The same in loading_path.gdshaderinc.)
static func _path(seconds: float) -> Vector2:
    return _path_at(-200.0 + fposmod(seconds, CROSSING) / CROSSING * 2320.0)


## Half the length of the leap: along at an even speed, for as long as the
## fall from its top takes.
static func _leap_half() -> float:
    return 2320.0 / CROSSING * sqrt(2.0 * LEAP_HEIGHT / LEAP_GRAVITY)


static func _path_at(x: float) -> Vector2:
    var half := _leap_half()
    var from_top := absf(x - 960.0)
    var beyond := from_top - half
    if beyond < 0.0:
        # Thrown up, and pulled down by its weight: a parabola.
        return Vector2(x, SURFACE - LEAP_HEIGHT * (1.0 - pow(from_top / half, 2.0)))
    var wave := 22.0 * sin(x / 70.0) * smoothstep(RUN_UP * 0.5, RUN_UP * 1.6, beyond)
    var u := clampf(1.0 - beyond / RUN_UP, 0.0, 1.0)
    # From the depth, level, to the surface at the slope of the leap (Hermite).
    var slope := 2.0 * LEAP_HEIGHT / half * RUN_UP
    var deep := SWIM_DEPTH - SURFACE
    var rise := deep * u * u * (3.0 - 2.0 * u) + slope * u * u * (u - 1.0)
    return Vector2(x, SWIM_DEPTH - rise + wave)


## Where the dolphin goes through the surface, out and in (x, pixels).
static func _crossings() -> PackedFloat32Array:
    var result := PackedFloat32Array()
    var x := -200.0
    while x < 2120.0:
        if (_path_at(x).y > SURFACE) != (_path_at(x + 4.0).y > SURFACE):
            result.append(x + 2.0)
        x += 4.0
    return result


## Everything where it is at `now` on the dolphin's clock; the story and the bubbles
## of progress at `clock` (else the same), which never stands still.
func _move(now: int, clock: int = -1) -> void:
    var seconds := (now - _started) / 1000.0
    var passed := ((clock if clock >= 0 else now) - _started) / 1000.0
    if _fading < 0.0:
        _tell(passed)
    var at := _path(seconds)
    var ahead := _path(seconds + 0.02)
    _dolphin.position = at
    # Back at the left edge it starts anew: no turning on the way.
    if ahead.x > at.x:
        _dolphin.rotation = (ahead - at).angle()
    _skin.set_shader_parameter("frame", _frame_at(at.x))
    _air.set_shader_parameter("now", seconds + _waited)
    _air.set_shader_parameter("waited", _waited)
    _air.set_shader_parameter("held_from", _held_from)
    _air.set_shader_parameter("held", _held)
    _wake.set_shader_parameter("now", seconds)
    _wake.set_shader_parameter("x_now", at.x)
    (_wake_strip.get_parent() as Node2D).position = Vector2(at.x - 700.0, 568.0)
    var phase := fposmod(seconds, CROSSING)
    for pair in _splashes:
        # (Before the first one, none is left over from an earlier crossing.)
        var since := fposmod(phase - float(pair[1]), CROSSING) if seconds > pair[1] else SPLASH
        for material: ShaderMaterial in pair[0]:
            material.set_shader_parameter("since", minf(since, SPLASH))
    _pearls.set_shader_parameter("progress", progress(passed))
    _pearls.set_shader_parameter("flow", _flowed)
    _waves.set_shader_parameter("flow", _flowed)


## Which picture of the sheet shows with the dolphin at `x`: whole beats of
## the tail up to the leap, the leap, and whole beats after it, so that each
## runs into the next without a jump.
func _frame_at(x: float) -> float:
    if x >= _leap_from and x < _leap_to:
        var f := (x - _leap_from) / (_leap_to - _leap_from)
        return SHEET_FRAMES + minf(floorf(f * SHEET_FRAMES), SHEET_FRAMES - 1)
    var from := -200.0 if x < _leap_from else _leap_to
    var to := _leap_from if x < _leap_from else 2120.0
    var beats := maxf(1.0, roundf((to - from) / 2320.0 * CROSSING * BEATS))
    return floorf(fposmod((x - from) / (to - from) * beats, 1.0) * SHEET_FRAMES)
