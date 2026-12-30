extends Control

## Try the camera controls without the game: it starts in a few seconds.
##
##   godot --path . dev/vision/try_controls.tscn
##
## The very same vision runs as in the game (the autoload Vision), shown in the
## game's own camera panel, large, and Mira does beside it what the player
## does. Over the picture is also what the game passes over:
##
## * a coral ring: a hand found, but not (yet) surely one, with its score;
## * a grey ring: a hand too small to be hers (far away), or something too large.
##
## A hand that is not found rests: only a raised one steers. X tries shorter
## exposures of the camera (less blur in dim light); Esc closes. It writes the
## same log as the game (user://vision, dev/vision/read_vision_log.py), and no
## pictures.

const TryStage := preload("res://dev/vision/try_stage.gd")
const PANEL := Rect2(56.0, 176.0, 1120.0, 840.0)
const STAGE := Rect2(1210.0, 150.0, 660.0, 430.0)
const CARDS: Array[Rect2] = [Rect2(1216.0, 600.0, 312.0, 190.0), Rect2(1548.0, 600.0, 312.0, 190.0)]
const SWIM_CARD := Rect2(1216.0, 810.0, 644.0, 206.0)
const SURFACE := 0.12
const PEARLS := 11
const PEARL_SPACING := 52.0
## The exposures to try with X: the time (milliseconds; 0: the camera chooses) and the gain.
const EXPOSURES: Array[Vector2i] = [
    Vector2i(0, 1),
    Vector2i(-1, 1),
    Vector2i(30, 4),
    Vector2i(20, 1),
    Vector2i(10, 2),
    Vector2i(10, 4),
    Vector2i(5, 8)
]
const AQUA := Color(0.7, 0.95, 1.0)
const THING := Color(0.75, 0.78, 0.82)

var _service: Node = null
var _font: Font = ThemeDB.fallback_font
var _controls: Array[SwimControls] = []
var _panel := CameraPanel.new()
var _stage := TryStage.new(Vector2i(STAGE.size))
var _over := Control.new()
var _waves := ShaderMaterial.new()
var _bubbles := ShaderMaterial.new()
var _pearls := ShaderMaterial.new()
var _clock := 0.0
var _exposure := 0
var _flow := 0.0
var _effort := 0.0
var _supermans := 0
var _jumps := 0
## How far each hand's card is lit (0 to 1): the left one, the right one.
var _raised := Vector2.ZERO


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if _service == null:
        _service = get_node("/root/Vision").get("service")
    _controls = [SwimControls.new(_service)]
    _waves.shader = preload("res://scenes/start/loading_waves.gdshader")
    _waves.set_shader_parameter("surface", SURFACE)
    _waves.set_shader_parameter("deep", StartStyle.DEEP)
    _add_water(_waves)
    var rays := ShaderMaterial.new()
    rays.shader = preload("res://scenes/start/rays.gdshader")
    _add_water(rays)
    _bubbles.shader = preload("res://dev/vision/try_bubbles.gdshader")
    _bubbles.set_shader_parameter("surface", SURFACE)
    _add_water(_bubbles)
    _stage.position = STAGE.position
    _stage.size = STAGE.size
    add_child(_stage)
    _stage.show_players([{"look": DolphinLook.starting(0), "nick": 0}])
    _panel.position = PANEL.position
    _panel.enlarge(PANEL.size)
    add_child(_panel)
    _add_pearls()
    _over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _over.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _over.draw.connect(_draw_over)
    add_child(_over)


func _add_water(material_of_it: ShaderMaterial) -> void:
    var water := ColorRect.new()
    water.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    water.mouse_filter = Control.MOUSE_FILTER_IGNORE
    water.material = material_of_it
    add_child(water)


## How hard the player swims, as the pearls of the loading screen.
func _add_pearls() -> void:
    var strip := ColorRect.new()
    strip.size = Vector2(PEARLS * PEARL_SPACING + 40.0, 90.0)
    strip.position = Vector2(
        SWIM_CARD.get_center().x - strip.size.x * 0.5, SWIM_CARD.position.y + 56.0
    )
    strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _pearls.shader = preload("res://scenes/start/loading_pearls.gdshader")
    _pearls.set_shader_parameter("count", PEARLS)
    _pearls.set_shader_parameter("strip_size", strip.size)
    _pearls.set_shader_parameter("spacing", PEARL_SPACING)
    strip.material = _pearls
    # Over the card, under the words.
    var card := Panel.new()
    card.position = SWIM_CARD.position
    card.size = SWIM_CARD.size
    card.add_theme_stylebox_override("panel", _glass(0.0, AQUA))
    add_child(card)
    add_child(strip)


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()
        return
    var key := event as InputEventKey
    if key != null and key.pressed and not key.echo and key.keycode == KEY_X:
        var next := (_exposure + 1) % EXPOSURES.size()
        if bool(_service.call("SetExposure", float(EXPOSURES[next].x), EXPOSURES[next].y)):
            _exposure = next
    _controls[0].on_input(event)


## (The camera keeps its exposure, for other programs too: give it back.)
func _exit_tree() -> void:
    if _exposure != 0:
        _service.call("SetExposure", 0.0, 1)


func _process(delta: float) -> void:
    var controls := _controls[0]
    var bank := controls.bank()
    var fade := 1.0 - exp(-delta * 7.0)
    var effort := float(_service.call("GetEffort", 0)) if controls.sees_player() else 0.0
    _effort = lerpf(_effort, effort, fade)
    _clock += delta
    _flow += delta * (0.6 + 2.4 * _effort)
    # (As in the game: the left hand up turns right.)
    _raised = _raised.lerp(Vector2(maxf(bank, 0.0), maxf(-bank, 0.0)), fade)
    var supermans := controls.take_supermans()
    var jumps := controls.take_jumps()
    _supermans += supermans
    _jumps += jumps
    if supermans > 0:
        _stage.stroke()
    if jumps > 0:
        _stage.leap()
    _stage.bank = bank
    _stage.effort = _effort
    _waves.set_shader_parameter("flow", _clock)
    _bubbles.set_shader_parameter("flow", _flow)
    _bubbles.set_shader_parameter("effort", _effort)
    _pearls.set_shader_parameter("progress", _effort)
    _panel.refresh(delta, _service, _controls)
    _over.queue_redraw()


func _draw_over() -> void:
    _write(Vector2(60.0, 92.0), "Try the controls", 60, Color.WHITE)
    var running := controls_run()
    if running:
        _draw_passed_over()
    _draw_hand(0, "Left hand", running)
    _draw_hand(1, "Right hand", running)
    var at := SWIM_CARD.position
    _write(at + Vector2(26.0, 44.0), "Swimming %d%%" % roundi(_effort * 100.0), 28, Color.WHITE)
    var counts := "supermans %d      jumps %d" % [_supermans, _jumps]
    _write(at + Vector2(26.0, 182.0), counts, 26, StartStyle.GOLD)
    _draw_foot(running)


func controls_run() -> bool:
    return _controls[0].vision_running()


func _draw_foot(running: bool) -> void:
    var words := "Esc closes"
    if running:
        var one := EXPOSURES[_exposure]
        var exposure := "%d ms, gain %d" % [one.x, one.y]
        if one.x <= 0:
            exposure = "automatic" if one.x == 0 else "as in Bird Dog"
        words = (
            "%.0f a second, %.0f ms  ·  X: exposure %s  ·  Esc"
            % [
                _service.call("GetPoseRate"),
                _service.call("GetInferenceMs"),
                exposure,
            ]
        )
    _write(Vector2(60.0, 1056.0), words, 22, Color(AQUA, 0.9))


## The card of a hand: lit in gold while it steers, with an arrow the way she turns.
func _draw_hand(side: int, title: String, running: bool) -> void:
    var card := CARDS[side]
    var lit := _raised[side]
    _over.draw_style_box(_glass(lit, StartStyle.GOLD), card)
    _write(card.position + Vector2(24.0, 44.0), title, 28, Color.WHITE)
    var boxes: Dictionary = _service.call("GetBoxes", 0) if running else {}
    var state := "resting"
    if lit > 0.05:
        state = "turns %s" % ("right" if side == 0 else "left")
    elif boxes.has("left" if side == 0 else "right"):
        state = "seen, low"
    _write(
        card.position + Vector2(24.0, 164.0),
        state,
        26,
        Color(AQUA, 0.75).lerp(StartStyle.GOLD, minf(lit * 3.0, 1.0))
    )
    var middle := card.position + Vector2(card.size.x * 0.5, 94.0)
    var push := (10.0 * lit + 4.0 * lit * sin(_clock * 8.0)) * (1.0 if side == 0 else -1.0)
    var colour := Color(AQUA, 0.3).lerp(StartStyle.GOLD, minf(lit * 2.0, 1.0))
    for ring in 3:
        _over.draw_circle(middle, 34.0 + ring * 9.0, Color(StartStyle.GOLD, 0.1 * lit))
    StartStyle.draw_symbol(
        _over,
        "right" if side == 0 else "left",
        middle + Vector2(push, 0.0),
        24.0 + 8.0 * lit,
        colour
    )


## The hands found that are none, or not surely.
func _draw_passed_over() -> void:
    var boxes: Dictionary = _service.call("GetBoxes", 0)
    for one: Dictionary in _service.call("GetFound"):
        var box: Rect2 = one["box"]
        var used := false
        for key: String in boxes:
            used = used or box.is_equal_approx(boxes[key] as Rect2)
        if used or str(one["kind"]) != "hand":
            continue
        var at := _place(box.get_center())
        var from := _place(box.position)
        var radius := clampf((_place(box.end) - from).abs().y * 0.5, 18.0, 90.0)
        var colour := THING if bool(one["passed_over"]) else StartStyle.CORAL
        var word := "no hand" if bool(one["passed_over"]) else "%.2f" % float(one["score"])
        # A dashed ring, turning slowly.
        for dash in 12:
            var angle := dash * TAU / 12.0 + _clock * 0.5
            _over.draw_arc(at, radius, angle, angle + TAU / 20.0, 6, Color(colour, 0.95), 4.0, true)
        _over.draw_circle(at, radius, Color(colour, 0.1))
        _write(at + Vector2(-26.0, radius + 26.0), word, 20, colour)


## A place in the mirrored picture (0 to 1) on the screen, kept within the panel.
func _place(at: Vector2) -> Vector2:
    return PANEL.position + _panel.to_panel(at).clamp(Vector2.ZERO, PANEL.size)


## A pane of dark glass, its rim in `colour`, glowing as it is lit.
func _glass(lit: float, colour: Color) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color(StartStyle.DEEP, 0.62)
    box.set_corner_radius_all(28)
    box.border_color = Color(AQUA, 0.35).lerp(colour, lit)
    box.set_border_width_all(3)
    box.shadow_color = Color(0, 0, 0, 0.3).lerp(Color(colour, 0.5), lit)
    box.shadow_size = roundi(12.0 + 16.0 * lit)
    return box


func _write(at: Vector2, text: String, font_size: int, colour: Color) -> void:
    var edge := Color(StartStyle.DEEP, 0.75 * colour.a)
    _over.draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, edge)
    _over.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
