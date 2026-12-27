class_name Hud
extends Control

## What the player sees over the sea (DESIGN.md, section 13): Mira's portrait
## with the ring of her hunger, her experience and her reputation in the upper
## left with the map of the sea around her below them; the camera panel with
## a fin on each elbow in the upper right; the missions at the top; the
## conversations, the cards of a new level, the arrow to the target, and the
## rest. The HUD never covers Mira (the lower middle), and the lower corners
## stay free (the guidelines 10).

const PANEL := Rect2(1920.0 - 512.0 - 24.0, 24.0, 512.0, 384.0)
const PORTRAIT := Vector2(96.0, 96.0)
const MAP := Rect2(24.0, 200.0, 280.0, 280.0)
## The map shows this many metres across.
const MAP_SPAN := 1400.0
const TALK := Rect2(520.0, 150.0, 880.0, 150.0)
const INK := Color(0.05, 0.12, 0.2)
const PAPER := Color(0.97, 0.95, 0.88, 0.95)
const GOLD := Color(0.98, 0.76, 0.18)
## The colours of the cliff pod and the far pod.
const POD_COLOURS := {"cliff": Color(0.96, 0.84, 0.62), "far": Color(0.55, 0.8, 1.0)}
const SKY := Color(0.55, 0.85, 1.0)
const HEALTHY := Color(0.45, 0.9, 0.55)
const LEFT_ELBOW := 7
const RIGHT_ELBOW := 8
const BONES := [[5, 6], [5, 7], [6, 8], [7, 9], [8, 10], [0, 1], [0, 2], [1, 3], [2, 4]]
const STEP_LINES := {
    "glide": "Glide: you go farther on each superman. Luna teaches it.",
    "leap": "Leap: higher, longer leaps. Iva teaches it.",
    "breath": "Breath: longer dives. Jegi teaches it.",
    "lunge": "Lunge: you reach farther for fish, tags and rams. Brko teaches it.",
}

var sea: Sea = null

var _font: Font = ThemeDB.fallback_font
var _picture := TextureRect.new()
var _map := ImageTexture.new()
## The toasts: {"text", "colour", "age"}.
var _toasts: Array[Dictionary] = []
## The leaderboard of the last activity run (its "activity_over" event), and
## how long it has shown.
var _board := {}
var _board_age := 0.0
## What hurt Mira, shown as she faints.
var _faint_card := FaintCard.new()


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _picture.position = PANEL.position
    _picture.size = PANEL.size
    _picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    _picture.flip_h = true
    _picture.modulate = Color(1, 1, 1, 0.85)
    _picture.clip_contents = true
    add_child(_picture)
    add_child(_faint_card)
    # The map: the land of the region, sand on blue.
    var land := sea.world.region.land.duplicate() as Image
    land.convert(Image.FORMAT_RGBA8)
    var tinted := Image.create_empty(land.get_width(), land.get_height(), false, Image.FORMAT_RGBA8)
    tinted.fill(Color(0.12, 0.42, 0.62, 0.85))
    var sand := Image.create_empty(land.get_width(), land.get_height(), false, Image.FORMAT_RGBA8)
    sand.fill(Color(0.88, 0.82, 0.62, 1.0))
    var mask := sea.world.region.land.duplicate() as Image
    mask.convert(Image.FORMAT_LA8)
    for y in mask.get_height():
        for x in mask.get_width():
            var v := mask.get_pixel(x, y).r
            mask.set_pixel(x, y, Color(1, 1, 1, v))
    tinted.blend_rect_mask(sand, mask, Rect2i(Vector2i.ZERO, land.get_size()), Vector2i.ZERO)
    _map = ImageTexture.create_from_image(tinted)


func on_event(event: Dictionary) -> void:
    var world := sea.world
    match str(event["kind"]):
        "xp":
            _toast(tr("+{xp} experience").format({"xp": event["amount"]}), SKY)
        "reputation":
            var line := (
                tr("+{points} reputation, kept for the next story mission")
                if event.get("saved", false)
                else tr("+{points} reputation")
            )
            _toast(line.format({"points": event["amount"]}), GOLD)
        "reputation_step":
            _toast(
                tr("The pod calls you {name}!").format({"name": tr(str(event["name"]))}), GOLD, 2.0
            )
        "level":
            _toast(tr("Level {level}!").format({"level": event["level"]}), SKY, 2.0)
        "mission_done":
            _toast(tr("Done: {title}").format({"title": tr(str(event["title"]))}), GOLD, 2.0)
        "fed_by_pod":
            _toast(tr("The pod fed you. Reputation sinks."), Color(1.0, 0.6, 0.5))
        "found":
            _toast(tr("A new place!"), SKY)
        "chased":
            _toast(tr("The shark turns back to the open sea!"), GOLD)
        "standing":
            _toast(
                tr("+{points} with {pod}").format(
                    {"points": event["amount"], "pod": tr(Pods.TITLES[event["pod"]]).to_lower()}
                ),
                POD_COLOURS[event["pod"]]
            )
        "standing_step":
            _toast(
                tr("{pod}: {name}!").format(
                    {"pod": tr(Pods.TITLES[event["pod"]]), "name": tr(str(event["name"]))}
                ),
                POD_COLOURS[event["pod"]],
                2.0
            )
        "peace":
            _toast(tr("The three pods are one again!"), GOLD, 2.5)
        "show":
            if int(event["combo"]) >= 2:
                _toast(
                    tr("Show x{combo}: {score}").format(
                        {"combo": event["combo"], "score": event["score"]}
                    ),
                    GOLD,
                    1.0 + 0.15 * minf(float(event["combo"]), 5.0)
                )
        "show_over":
            if event.get("record", false):
                _toast(tr("Best show: {score}!").format({"score": event["score"]}), GOLD, 2.0)
        "fond":
            var group := tr("The sailors")
            if event["group"] == Harbour.FISHERMEN:
                group = tr("The fishermen")
            elif event["group"] == Rangers.ID:
                group = tr("The rangers")
            _toast(tr("{group} like you!").format({"group": group}), SKY, 1.5)
        "fish_tossed":
            _toast(tr("A fish from the fishermen!"), SKY)
        "secret":
            _toast(
                tr("A secret! {found} / {total}").format(
                    {"found": event["found"], "total": event["total"]}
                ),
                GOLD
            )
        "bathers_leave":
            _toast(tr("A shark! The swimmers get out of the water."), Color(1.0, 0.6, 0.5))
        "secret_bonus":
            _toast(tr("Explorer bonus!"), GOLD, 2.0)
        "dive":
            _toast(tr("Down to the wreck!"), SKY)
        "dive_find":
            _toast(tr("A find in the wreck!"), GOLD, 1.5)
        "activity_ready":
            _toast(
                tr("{title}: stay in the ring to start!").format(
                    {"title": tr(str(event["title"]))}
                ),
                GOLD
            )
        "activity_start":
            _toast(tr("Go!"), GOLD, 2.0)
        "activity_over":
            _board = event
            _board_age = 0.0
            if event.get("record", false):
                _toast(tr("A new record!"), GOLD, 2.0)
        "activity_given_up":
            _toast(tr("The race is over. Try again!"), SKY)
        "ring":
            if int(event["left"]) > 0:
                _toast(tr("{left} rings to go").format({"left": event["left"]}), SKY)
        "frenzy_catch":
            if int(event["combo"]) >= 2:
                _toast(tr("Combo x{combo}!").format({"combo": event["combo"]}), GOLD)
        "pod_mood":
            if int(event["face"]) > 0:
                _toast(tr("The pod is glad!"), SKY, 1.5)
            elif int(event["face"]) < 0:
                _toast(tr("The pod is sad."), Color(1.0, 0.6, 0.5))
        "pod_leap":
            _toast(tr("The pod leaps with you!"), GOLD)
        "gulls_gather":
            _toast(tr("Gulls! They saw the fish."), SKY)
        "boat_to_gulls":
            _toast(tr("A fishing boat follows the gulls."), SKY)
        "pod_scattered":
            _toast(tr("A fast boat scared the pod!"), Color(1.0, 0.6, 0.5))
        "storm_litter":
            _toast(tr("The bura blew litter into the sea."), SKY)
        "ranger_badge":
            _toast(tr("A badge from the rangers!"), SKY)
        "rangers_slow":
            _toast(tr("The rangers slow the boat down."), SKY)
        "town_step":
            _toast(
                tr("{town}: {name}!").format(
                    {"town": Townsfolk.title_of(str(event["town"])), "name": tr(str(event["name"]))}
                ),
                GOLD,
                1.5
            )
        "town_cheer":
            _toast(
                tr("{town} cheers!").format({"town": Townsfolk.title_of(str(event["town"]))}), SKY
            )
    if world == null:
        return


func _toast(text: String, colour: Color, size: float = 1.0) -> void:
    _toasts.append({"text": text, "colour": colour, "age": 0.0, "size": size})
    if _toasts.size() > 6:
        _toasts.pop_front()


func _process(delta: float) -> void:
    var controls := sea.controls
    if controls != null and controls.vision_running():
        _picture.texture = get_node("/root/Vision/Service").call("GetCameraTexture")
        _picture.visible = true
    else:
        _picture.visible = false
    _board_age += delta
    for toast in _toasts:
        toast["age"] = float(toast["age"]) + delta
    _toasts = _toasts.filter(func(t: Dictionary) -> bool: return float(t["age"]) < 4.0)
    if sea != null and sea.world != null:
        var world := sea.world
        var light := 0.0
        if world.phase == World.Phase.FAINT:
            light = 1.0 - world.rest_left / world.care.faint_time
        _faint_card.show_cause(world.care.cause, light, delta)
    queue_redraw()


func _draw() -> void:
    if sea == null or sea.world == null:
        return
    var world := sea.world
    # (Under the rest of the HUD: the dark covers the sea, not what is said.)
    _draw_faint(world)
    _draw_arrow(world)
    _draw_portrait(world)
    HudSystems.draw_pod_mood(self, world.pod_mood)
    _draw_map(world)
    _draw_harbour(world.harbour)
    HudSystems.draw_activity(self, world.activities)
    HudSystems.draw_finds(self, world)
    HudSystems.draw_job_board(self, world)
    _draw_missions(world)
    _draw_panel()
    _draw_toasts()
    if world.phase == World.Phase.REST:
        _draw_rest(world)
    if world.conversation != null:
        _draw_conversation(world.conversation)
    elif world.remark_left > 0.0:
        _draw_remark(world)


# --- Text ------------------------------------------------------------------------


func write(
    at: Vector2,
    text: String,
    size: int,
    colour: Color,
    width: float = -1.0,
    align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
    draw_string_outline(_font, at, text, align, width, size, 6, Color(0, 0, 0, 0.55))
    draw_string(_font, at, text, align, width, size, colour)


func _paragraph(rect: Rect2, text: String, size: int, colour: Color) -> void:
    draw_multiline_string(
        _font,
        rect.position + Vector2(0.0, size),
        text,
        HORIZONTAL_ALIGNMENT_LEFT,
        rect.size.x,
        size,
        4,
        colour
    )


# --- Mira: hunger, experience, reputation -------------------------------------------


func _draw_portrait(world: World) -> void:
    var at := PORTRAIT
    draw_circle(at, 62.0, Color(0, 0, 0, 0.35))
    draw_circle(at, 52.0, Color(0.12, 0.42, 0.62))
    # Mira from the side, simply.
    var body := PackedVector2Array()
    for k in 24:
        var u := k / 23.0
        body.append(at + Vector2(lerpf(-40, 40, u), -sin(PI * u) * 12.0 * (1.0 - 0.4 * u)))
    for k in range(23, -1, -1):
        var u := k / 23.0
        body.append(at + Vector2(lerpf(-40, 40, u), sin(PI * u) * 9.0 * (1.0 - 0.4 * u)))
    draw_colored_polygon(body, Color(0.5, 0.58, 0.66))
    draw_colored_polygon(
        PackedVector2Array([at + Vector2(-2, -11), at + Vector2(10, -26), at + Vector2(12, -9)]),
        Color(0.4, 0.47, 0.55)
    )
    draw_circle(at + Vector2(-30, -2), 2.5, INK)
    # The ring of her hunger: fish around her, the eaten ones faint.
    var full := world.hunger.full
    var blink := world.hunger.is_hungry() and fmod(world.time, 0.8) < 0.4
    var ring := Color(1.0, 0.55, 0.4) if world.hunger.is_hungry() else Color(0.95, 0.92, 0.8)
    for k in 12:
        var a := -PI * 0.5 + k * TAU / 12.0
        var p := at + Vector2(cos(a), sin(a)) * 74.0
        var lit := float(k) / 12.0 < full
        var colour := ring if lit and not blink else Color(1, 1, 1, 0.2)
        var along := Vector2(-sin(a), cos(a)) * 9.0
        draw_line(p - along, p + along, colour, 7.0)
        draw_colored_polygon(
            PackedVector2Array(
                [
                    p + along,
                    p + along * 1.6 + Vector2(cos(a), sin(a)) * 5,
                    p + along * 1.6 - Vector2(cos(a), sin(a)) * 5
                ]
            ),
            colour
        )
    # The experience and the reputation, as bars.
    var left := 190.0
    write(
        Vector2(left, 58.0),
        tr("{name}, level {level}").format(
            {"name": Talk.names()["mira"], "level": world.experience.level}
        ),
        30,
        Color.WHITE
    )
    _bar(Rect2(left, 68.0, 300.0, 16.0), world.experience.bar(), SKY)
    write(Vector2(left, 122.0), tr(world.reputation.step_name()), 30, GOLD)
    _bar(Rect2(left, 132.0, 300.0, 16.0), world.reputation.bar(), GOLD)
    write(
        Vector2(left + 310.0, 147.0),
        tr("{step} of 15").format({"step": world.reputation.step()}),
        20,
        Color(1, 1, 1, 0.8)
    )
    # The points kept for when the story goes on: nothing she earns is lost.
    if world.reputation.saved() > 0:
        write(
            Vector2(left + 310.0, 126.0),
            tr("+{points} kept").format({"points": world.reputation.saved()}),
            20,
            GOLD
        )
    # Her health: red when low.
    var share := world.care.health / Care.HEALTH
    _bar(Rect2(left, 160.0, 300.0, 10.0), share, Color(1.0, 0.35, 0.3) if share < 0.35 else HEALTHY)
    # Her standing with the other pods, once she has met them.
    var y := 196.0
    for pod: String in Pods.OTHERS:
        if int(world.pods.points.get(pod, 0)) <= 0:
            continue
        var colour: Color = POD_COLOURS[pod]
        write(
            Vector2(left, y),
            tr("{pod}: {name}").format(
                {"pod": tr(Pods.TITLES[pod]), "name": tr(world.pods.step_name(pod))}
            ),
            20,
            colour
        )
        _bar(Rect2(left, y + 6.0, 300.0, 8.0), world.pods.bar(pod), colour)
        y += 36.0
    if world.carrying != "":
        write(Vector2(left, y + 4.0), tr("Carrying a treasure"), 22, GOLD)


## The screen goes dark as Mira faints, and light again by the veterinarian;
## what hurt her, if it is told, shown on a pool of light over the dark
## (FaintCard, the remark says what happened).
func _draw_faint(world: World) -> void:
    var dark := 0.0
    if world.phase == World.Phase.FAINT:
        dark = 1.0 - world.rest_left / world.care.faint_time
    elif world.phase == World.Phase.TREAT:
        dark = 1.0 - (Care.TREAT_TIME - world.rest_left) / 1.4
    if dark > 0.0:
        draw_rect(get_viewport_rect(), Color(0.0, 0.03, 0.06, clampf(dark, 0.0, 1.0)))
    if world.phase == World.Phase.FAINT and world.care.cause != "":
        var light := clampf(dark * 1.6, 0.0, 1.0)
        var middle := FaintCard.AT.get_center()
        for k in 6:
            var r := 240.0 - k * 30.0
            draw_circle(middle, r, Color(0.16, 0.42, 0.58, 0.12 * light))
        # What happened, under it, over everything said before.
        var lines: Array = Care.CAUSES[world.care.cause]
        var below := FaintCard.AT.end.y + 40.0
        write(
            Vector2(0.0, below),
            tr(lines[0]).format(Talk.names()),
            40,
            Color(1, 1, 1, light),
            1920.0,
            HORIZONTAL_ALIGNMENT_CENTER
        )
        write(
            Vector2(0.0, below + 56.0),
            tr(lines[1]).format(Talk.names()),
            30,
            Color(GOLD, light),
            1920.0,
            HORIZONTAL_ALIGNMENT_CENTER
        )


func _bar(rect: Rect2, share: float, colour: Color) -> void:
    draw_rect(rect.grow(3.0), Color(0, 0, 0, 0.4))
    draw_rect(rect, Color(1, 1, 1, 0.18))
    draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0, 1), rect.size.y)), colour)


# --- The map --------------------------------------------------------------------------


func _draw_map(world: World) -> void:
    var region := world.region
    var mira := world.swimmer.position
    var cells := MAP_SPAN / Region.CELL
    var source := Rect2(
        (mira.x + region.half_size.x) / Region.CELL - cells * 0.5,
        (region.half_size.y - mira.y) / Region.CELL - cells * 0.5,
        cells,
        cells
    )
    draw_rect(MAP.grow(4.0), Color(0, 0, 0, 0.45))
    draw_rect(MAP, Color(0.12, 0.42, 0.62, 0.85))
    draw_texture_rect_region(_map, MAP, source)
    var scale := MAP.size.x / MAP_SPAN
    var middle := MAP.get_center()
    # The characters with a shell, and the target.
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        if creature.shell == "" or not creature.present:
            continue
        var p := _on_map(creature.position, mira, middle, scale)
        if MAP.has_point(p):
            draw_circle(p, 7.0, GOLD if creature.shell == "story" else Color.WHITE)
            draw_arc(p, 7.0, 0, TAU, 12, INK, 2.0)
    var target := world.target()
    if target != Vector2.INF and not world.is_target_vague():
        var p := _on_map(target, mira, middle, scale).clamp(
            MAP.position + Vector2(6, 6), MAP.end - Vector2(6, 6)
        )
        draw_arc(p, 9.0, 0, TAU, 16, Color(1.0, 0.35, 0.3), 3.0)
    # Mira, pointing where she swims (north is up).
    var f := Vector2(sin(world.swimmer.heading), -cos(world.swimmer.heading))
    var side := Vector2(-f.y, f.x)
    draw_colored_polygon(
        PackedVector2Array(
            [middle + f * 12.0, middle - f * 8.0 + side * 7.0, middle - f * 8.0 - side * 7.0]
        ),
        Color.WHITE
    )
    write(MAP.position + Vector2(8, MAP.size.y - 10), tr("N ↑"), 18, Color(1, 1, 1, 0.8))
    _draw_sky(world.weather)


## In the corner of the map: the sun or the moon, and the wind if it blows,
## with an arrow where it blows to (north is up, as on the map).
func _draw_sky(weather: Weather) -> void:
    var at := MAP.position + Vector2(MAP.size.x - 24.0, MAP.size.y - 24.0)
    draw_circle(at, 17.0, Color(0, 0, 0, 0.45))
    if weather.is_day():
        draw_circle(at, 10.0, GOLD)
        for k in 8:
            var ray := Vector2.from_angle(TAU * k / 8.0)
            draw_line(at + ray * 12.0, at + ray * 15.0, GOLD, 2.0)
    else:
        # A crescent: the moon, with a bite of the night out of it.
        draw_circle(at, 11.0, Color(0.92, 0.94, 1.0))
        draw_circle(at + Vector2(5.0, -3.0), 9.5, Color(0.05, 0.08, 0.18))
    if weather.kind == "calm" or weather.strength < 0.2:
        return
    var name := tr("Bura") if weather.kind == "bura" else tr("Jugo")
    write(at + Vector2(-110.0, 7.0), name, 20, Color.WHITE, 80.0, HORIZONTAL_ALIGNMENT_RIGHT)
    var to: Vector2 = Weather.WINDS[weather.kind]
    var arrow := Vector2(to.x, -to.y)
    var from := at + Vector2(-56.0, -26.0)
    draw_line(from - arrow * 12.0, from + arrow * 12.0, Color.WHITE, 3.0)
    var side := Vector2(-arrow.y, arrow.x)
    draw_colored_polygon(
        PackedVector2Array(
            [from + arrow * 18.0, from + arrow * 8.0 + side * 6.0, from + arrow * 8.0 - side * 6.0]
        ),
        Color.WHITE
    )


## Under the map: how cross the fishermen are (a red fish for each mark of
## heat, fading), and the show going on, with its combo.
func _draw_harbour(harbour: Harbour) -> void:
    var y := MAP.end.y + 18.0
    if harbour.heat > 0.0:
        write(Vector2(MAP.position.x, y + 8.0), tr("Fishermen"), 20, Color.WHITE, 110.0)
        for k in int(Harbour.MOST_HEAT):
            var lit := clampf(harbour.heat - k, 0.0, 1.0)
            var at := Vector2(MAP.position.x + 140.0 + k * 40.0, y)
            _fish_mark(at, Color(1.0, 0.35, 0.3, 0.25 + 0.75 * lit))
        y += 34.0
    if harbour.is_showing():
        write(
            Vector2(MAP.position.x, y + 8.0),
            tr("Show x{combo}   {score}").format(
                {"combo": harbour.show_combo, "score": harbour.show_score}
            ),
            24,
            GOLD,
            MAP.size.x
        )


## A small fish facing right, its middle at `at`.
func _fish_mark(at: Vector2, colour: Color) -> void:
    var body := PackedVector2Array()
    for k in 12:
        var a := TAU * k / 12.0
        body.append(at + Vector2(cos(a) * 13.0, sin(a) * 6.5))
    draw_colored_polygon(body, colour)
    draw_colored_polygon(
        PackedVector2Array(
            [at + Vector2(-10.0, 0.0), at + Vector2(-19.0, -7.0), at + Vector2(-19.0, 7.0)]
        ),
        colour
    )


func _on_map(point: Vector2, mira: Vector2, middle: Vector2, scale: float) -> Vector2:
    return middle + Vector2(point.x - mira.x, mira.y - point.y) * scale


# --- The missions and the arrow -------------------------------------------------------


func _draw_missions(world: World) -> void:
    var y := 50.0
    var tag := world.tag
    if tag.running:
        var line := (
            tr("You're it! Lunge at someone!")
            if tag.mira_is_it
            else tr("Run! {who} is it!").format({"who": tr(tag.it.name)})
        )
        write(Vector2(560, y), line, 34, GOLD, 800, HORIZONTAL_ALIGNMENT_CENTER)
        write(
            Vector2(560, y + 38),
            tr("{seconds} s, your tags: {tags}").format(
                {"seconds": ceili(tag.time_left), "tags": tag.tags_by_mira}
            ),
            24,
            Color.WHITE,
            800,
            HORIZONTAL_ALIGNMENT_CENTER
        )
        return
    for lines in world.runner.objectives(world):
        write(Vector2(560, y), lines[0], 28, GOLD, 800, HORIZONTAL_ALIGNMENT_CENTER)
        write(Vector2(560, y + 32), lines[1], 24, Color.WHITE, 800, HORIZONTAL_ALIGNMENT_CENTER)
        y += 74.0
        if y > 200.0:
            break


func _draw_arrow(world: World) -> void:
    var target := world.target()
    if target == Vector2.INF or world.conversation != null:
        return
    var camera := sea.camera
    var mira := world.swimmer.position
    var mira_screen := sea.to_screen(Vector3(mira.x, 0.0, -mira.y))
    var to := target - mira
    var distance := to.length()
    if world.is_target_vague():
        # Only a whistle from that side, louder (bigger) the nearer.
        var loud := clampf(1.0 - distance / 400.0, 0.2, 1.0)
        var a := atan2(to.x, to.y) - _camera_heading()
        var dir := Vector2(sin(a), -cos(a))
        var at := mira_screen + dir * 170.0
        for k in 3:
            var r := (10.0 + 14.0 * k + fmod(world.time * 30.0, 14.0)) * (0.6 + loud)
            draw_arc(
                at,
                r,
                atan2(dir.y, dir.x) - 0.7,
                atan2(dir.y, dir.x) + 0.7,
                12,
                Color(1, 1, 1, 0.9 - 0.25 * k),
                4.0
            )
        return
    var world_point := Vector3(target.x, 0.5, -target.y)
    var on_screen := not camera.is_position_behind(world_point)
    var screen := sea.to_screen(world_point)
    if on_screen and Rect2(80, 80, 1760, 920).has_point(screen):
        # A ring over it and a little arrow pointing down at it.
        var bob := sin(world.time * 4.0) * 6.0
        draw_arc(screen, 26.0, 0, TAU, 24, Color(1.0, 0.35, 0.3), 4.0)
        draw_colored_polygon(
            PackedVector2Array(
                [
                    screen + Vector2(-14, -60 + bob),
                    screen + Vector2(14, -60 + bob),
                    screen + Vector2(0, -36 + bob)
                ]
            ),
            Color(1.0, 0.35, 0.3)
        )
        return
    var a := atan2(to.x, to.y) - _camera_heading()
    var dir := Vector2(sin(a), -cos(a))
    var at := mira_screen + dir * 190.0
    var side := Vector2(-dir.y, dir.x)
    draw_colored_polygon(
        PackedVector2Array(
            [at + dir * 34.0, at - dir * 12.0 + side * 22.0, at - dir * 12.0 - side * 22.0]
        ),
        Color(1.0, 0.35, 0.3)
    )
    draw_polyline(
        PackedVector2Array(
            [
                at + dir * 34.0,
                at - dir * 12.0 + side * 22.0,
                at - dir * 12.0 - side * 22.0,
                at + dir * 34.0
            ]
        ),
        Color.WHITE,
        3.0
    )
    write(
        at - dir * 40.0 + Vector2(-60, 10),
        tr("{metres} m").format({"metres": snappedi(int(distance), 10)}),
        24,
        Color.WHITE,
        120,
        HORIZONTAL_ALIGNMENT_CENTER
    )


func _camera_heading() -> float:
    var forward := -sea.camera.global_transform.basis.z
    return atan2(forward.x, -forward.z)


# --- Conversations, remarks, toasts, the rest ---------------------------------------------


func _draw_conversation(talk: Conversation) -> void:
    var rect := TALK
    if talk.index < talk.lines.size() or talk.answers.is_empty():
        draw_rect(rect, PAPER)
        draw_rect(rect, INK, false, 4.0)
        if talk.speaker_name != "":
            write(rect.position + Vector2(24, 40), talk.speaker_name, 28, Color(0.15, 0.35, 0.6))
        _paragraph(
            Rect2(rect.position + Vector2(24, 50), rect.size - Vector2(48, 60)),
            talk.line(),
            30,
            INK
        )
        return
    # The answers: bank to pick, a superman to confirm.
    if talk.purpose == "pick":
        _paragraph(
            Rect2(rect.position + Vector2(24, 0), rect.size - Vector2(48, 20)),
            talk.lines[talk.lines.size() - 1],
            32,
            Color.WHITE
        )
    elif talk.mission != null:
        write(
            rect.position + Vector2(0, 60),
            tr(talk.mission.title),
            40,
            GOLD,
            rect.size.x,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    for k in 2:
        var card := Rect2(rect.position.x + k * 460.0, rect.position.y + 100.0, 420.0, 170.0)
        var chosen := talk.selected == k
        draw_rect(card, PAPER if chosen else Color(0.85, 0.85, 0.82, 0.8))
        draw_rect(card, GOLD if chosen else INK, false, 8.0 if chosen else 3.0)
        var answer := talk.answers[k]
        var text := tr(STEP_LINES.get(answer, answer))
        _paragraph(
            Rect2(card.position + Vector2(20, 18), card.size - Vector2(40, 30)), text, 30, INK
        )
        write(
            card.position + Vector2(0, card.size.y + 36),
            tr("← lift your right elbow") if k == 0 else tr("lift your left elbow →"),
            22,
            Color.WHITE,
            card.size.x,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    write(
        rect.position + Vector2(0, 360),
        tr("A superman says yes."),
        28,
        GOLD,
        rect.size.x,
        HORIZONTAL_ALIGNMENT_CENTER
    )


func _draw_remark(world: World) -> void:
    var rect := Rect2(TALK.position + Vector2(80, 60), Vector2(TALK.size.x - 160, 90))
    draw_rect(rect, Color(PAPER, 0.88))
    draw_rect(rect, INK, false, 3.0)
    var top := 0.0
    if world.remark_who != "":
        write(rect.position + Vector2(18, 30), world.remark_who, 22, Color(0.15, 0.35, 0.6))
        top = 22.0
    _paragraph(
        Rect2(rect.position + Vector2(18, 8 + top), rect.size - Vector2(36, 16)),
        world.remark_text,
        26,
        INK
    )


func _draw_toasts() -> void:
    var y := PANEL.end.y + 60.0
    for toast in _toasts:
        var age := float(toast["age"])
        var colour: Color = toast["colour"]
        colour.a = clampf(4.0 - age, 0.0, 1.0)
        write(
            Vector2(PANEL.position.x, y - age * 10.0),
            str(toast["text"]),
            int(26 * float(toast["size"]) ** 0.5),
            colour,
            PANEL.size.x,
            HORIZONTAL_ALIGNMENT_RIGHT
        )
        y += 40.0


func _draw_rest(world: World) -> void:
    # Breathe with the dolphin: in for four seconds, out for six.
    var cycle := fmod(world.time, 10.0)
    var breath := cycle / 4.0 if cycle < 4.0 else 1.0 - (cycle - 4.0) / 6.0
    var at := Vector2(960, 330)
    draw_circle(at, 50.0 + 60.0 * breath, Color(0.6, 0.85, 1.0, 0.35))
    draw_arc(at, 50.0 + 60.0 * breath, 0, TAU, 48, Color.WHITE, 3.0)
    write(
        at + Vector2(-300, 10),
        tr("Breathe in") if cycle < 4.0 else tr("Breathe out"),
        34,
        Color.WHITE,
        600,
        HORIZONTAL_ALIGNMENT_CENTER
    )
    write(
        at + Vector2(-300, 170),
        tr("{seconds} s").format({"seconds": ceili(world.rest_left)}),
        26,
        Color.WHITE,
        600,
        HORIZONTAL_ALIGNMENT_CENTER
    )


# --- The camera panel -------------------------------------------------------------------


## Map a normalized, mirrored camera position onto the panel, as the cover-cropped picture shows it.
func _to_panel(position: Vector2, frame: Vector2) -> Vector2:
    var pixel := position * frame
    var scale := maxf(PANEL.size.x / frame.x, PANEL.size.y / frame.y)
    var visible_size := PANEL.size / scale
    var crop := (frame - visible_size) * 0.5
    return (PANEL.position + (pixel - crop) * scale).clamp(PANEL.position, PANEL.end)


func _draw_panel() -> void:
    draw_rect(PANEL.grow(4.0), Color(0, 0, 0, 0.5), false, 8.0)
    var controls := sea.controls
    if not controls.vision_running():
        draw_rect(PANEL, Color(0.05, 0.1, 0.15, 0.7))
        var service := get_node_or_null("/root/Vision/Service")
        var status := tr("No camera.") if service == null else str(service.call("GetStatusMessage"))
        write(PANEL.position + Vector2(20.0, 50.0), status, 22, Color.WHITE, PANEL.size.x - 40.0)
        write(PANEL.position + Vector2(20.0, 110.0), tr("Space: a superman"), 26, Color.WHITE)
        write(PANEL.position + Vector2(20.0, 150.0), tr("Left and Right: bank"), 26, Color.WHITE)
        return
    var service := get_node("/root/Vision/Service")
    var frame: Vector2 = service.call("GetPictureSize")
    if not controls.sees_player():
        write(
            PANEL.position + Vector2(20.0, PANEL.size.y - 24.0),
            tr("Lie down in front of the camera."),
            26,
            GOLD
        )
        return
    # The lines: where the shoulder rests, and where to lift it for a superman.
    var lines: Vector2 = service.call("GetLiftLines", 0)
    if not is_nan(lines.x):
        var rest := _to_panel(Vector2(0.5, lines.x), frame).y
        var line := _to_panel(Vector2(0.5, lines.y), frame).y
        draw_line(
            Vector2(PANEL.position.x, rest), Vector2(PANEL.end.x, rest), Color(1, 1, 1, 0.4), 2.0
        )
        var up := bool(service.call("IsUp", 0))
        draw_line(
            Vector2(PANEL.position.x, line),
            Vector2(PANEL.end.x, line),
            Color(0.4, 1.0, 0.5) if up else GOLD,
            4.0
        )
    var points: PackedVector2Array = service.call("GetKeypoints", 0)
    if points.size() < 17:
        return
    var scores: PackedFloat32Array = service.call("GetKeypointScores", 0)
    for bone: Array in BONES:
        var a := int(bone[0])
        var b := int(bone[1])
        if scores[a] >= 0.3 and scores[b] >= 0.3:
            draw_line(
                _to_panel(points[a], frame), _to_panel(points[b], frame), Color(1, 1, 1, 0.8), 3.0
            )
    # A fin on each elbow, so the player sees which elbow is up.
    var bank := float(service.call("GetBank", 0))
    for index: int in [LEFT_ELBOW, RIGHT_ELBOW]:
        if scores[index] < 0.3:
            continue
        var p := _to_panel(points[index], frame)
        var high: bool = (
            (bank > 0.0 and index == LEFT_ELBOW) or (bank < 0.0 and index == RIGHT_ELBOW)
        )
        var fin := PackedVector2Array(
            [p + Vector2(-14, 0), p + Vector2(14, 0), p + Vector2(0, -30)]
        )
        draw_colored_polygon(fin, GOLD if high else Color(0.55, 0.62, 0.7))
        draw_polyline(fin, Color.WHITE, 2.0)
