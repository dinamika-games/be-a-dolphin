class_name Hud
extends Control

## What the player sees over the sea (DESIGN.md, section 13): Mira's portrait
## with the ring of her hunger, her experience and her reputation in the upper
## left with the map of the sea around her below them; the camera panel with
## a fin on each elbow in the upper right; the missions at the top; the
## conversations, the cards of a new level, the arrow to the target, and the
## rest. The HUD never covers Mira (the lower middle), and the lower corners
## stay free (the guidelines 10).

## The camera panel's home (PanelPlace moves it out of the dolphins' way).
const PANEL := Rect2(PanelPlace.SPOTS[0], PanelPlace.SIZE)
const PORTRAIT := Vector2(96.0, 96.0)
## Mira's picture there and its radius; around her the fish she has eaten: how
## many, how far from the middle, and how large (pixels).
const PORTRAIT_PICTURE := preload("res://assets/sprites/hud/mira_portrait.png")
const PORTRAIT_RADIUS := 60.0
const FOOD_FISH_PICTURE := preload("res://assets/sprites/hud/food_fish.png")
const FOOD_FISH := 12
const FOOD_RING := 75.0
const FOOD_FISH_SIZE := Vector2(35.0, 15.6)
const MAP := Rect2(24.0, 200.0, 280.0, 280.0)
## The map shows this many metres across.
const MAP_SPAN := 1400.0
const TALK := HudLayout.TALK
const INK := Color(0.05, 0.12, 0.2)
const PAPER := Color(0.97, 0.95, 0.88, 0.95)
const GOLD := Color(0.98, 0.76, 0.18)
## How to do the mission's step, under its objective (light blue).
const HINT_COLOUR := Color(0.72, 0.93, 1.0)
## The outline of a text over the sea (as `write` draws it).
const SHADE := Color(0, 0, 0, 0.55)
## The colours of the cliff pod and the far pod.
const POD_COLOURS := {"cliff": Color(0.96, 0.84, 0.62), "far": Color(0.55, 0.8, 1.0)}
const SKY := Color(0.55, 0.85, 1.0)
const HEALTHY := Color(0.45, 0.9, 0.55)
const LEFT_ELBOW := 7
const RIGHT_ELBOW := 8
const BONES := [[5, 6], [5, 7], [6, 8], [7, 9], [8, 10], [0, 1], [0, 2], [1, 3], [2, 4]]
# i18n: what the player can learn at a new level (on a card), and which friend teaches it
const STEP_LINES := {
    "glide": "Glide: you go farther on each superman. Luna teaches it.",
    "leap": "Leap: higher, longer leaps. Iva teaches it.",
    "breath": "Breath: longer dives. Jegi teaches it.",
    "lunge": "Lunge: you reach farther for fish, tags and rams. Brko teaches it.",
}

var sea: Sea = null
## The picture of the map (make_map), if made before.
var map_picture: Image = null

var _font: Font = ThemeDB.fallback_font
var _camera_panel := CameraPanel.new()
## Where the fish are, on the map and as an arrow.
var _fish := HudFish.new()
## The names of the towns and the islands on the map.
var _map_names := HudMapNames.new()
## What to do next when no mission is running.
var _next_up := NextUp.new()
var _map := ImageTexture.new()
## The toasts: {"text", "colour", "age"}.
var _toasts: Array[Dictionary] = []
## The leaderboard of the last activity run (its "activity_over" event), and
## how long it has shown.
var _board := {}
var _board_age := 0.0
## What hurt Mira, shown as she faints.
var _faint_card := FaintCard.new()
## Where the camera panel is now: it glides out of the dolphins' way.
var _place := PanelPlace.new()
var _panel := PANEL
## Seconds since Mira slept with the pod (the night passing: HudBoosts).
var _since_slept := 1.0e9
## The dark band under a hint (`_draw_hint`).
var _hint_band := _band()


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _camera_panel.position = PANEL.position
    add_child(_camera_panel)
    add_child(_faint_card)
    if map_picture == null:
        map_picture = make_map(sea.world.region)
    _map = ImageTexture.create_from_image(map_picture)


## The map of `region`: its land, sand on blue.
static func make_map(region: Region) -> Image:
    var land := region.land.duplicate() as Image
    land.convert(Image.FORMAT_RGBA8)
    var tinted := Image.create_empty(land.get_width(), land.get_height(), false, Image.FORMAT_RGBA8)
    tinted.fill(Color(0.12, 0.42, 0.62, 0.85))
    var sand := Image.create_empty(land.get_width(), land.get_height(), false, Image.FORMAT_RGBA8)
    sand.fill(Color(0.88, 0.82, 0.62, 1.0))
    var mask := region.land.duplicate() as Image
    mask.convert(Image.FORMAT_LA8)
    for y in mask.get_height():
        for x in mask.get_width():
            var v := mask.get_pixel(x, y).r
            mask.set_pixel(x, y, Color(1, 1, 1, v))
    tinted.blend_rect_mask(sand, mask, Rect2i(Vector2i.ZERO, land.get_size()), Vector2i.ZERO)
    return tinted


func on_event(event: Dictionary) -> void:
    var world := sea.world
    match str(event["kind"]):
        "xp":
            _toast_of(tr("+{xp} experience"), {"xp": event["amount"]}, SKY)
        "reputation":
            var line := (
                tr("+{points} reputation, kept for the next story mission")
                if event.get("saved", false)
                else tr("+{points} reputation")
            )
            _toast(Grammar.format(line, {"points": event["amount"]}), GOLD)
        "reputation_step":
            _toast_of(tr("The pod calls you {name}!"), {"name": tr(str(event["name"]))}, GOLD, 2.0)
        "level":
            if event.get("partner", false):
                _toast_of(
                    tr("{name}: level {level}!"),
                    {"name": name_of(1), "level": event["level"]},
                    StartStyle.PLAYER_COLOURS[1],
                    2.0
                )
            else:
                _toast_of(tr("Level {level}!"), {"level": event["level"]}, SKY, 2.0)
        "leap_together":
            _toast(tr("Together!"), GOLD, 2.5)
        "boost":
            var swift: bool = event["boost"] == "swift"
            _toast(
                tr("Swift for a minute!") if swift else tr("Sonar for a minute!"),
                HudBoosts.COLOURS[event["boost"]],
                1.8
            )
        "boost_over":
            _toast(
                (
                    tr("The swift stream is gone.")
                    if event["boost"] == "swift"
                    else tr("The sonar is back to normal.")
                ),
                Color(1, 1, 1, 0.8)
            )
        "current":
            _toast(tr("A current!"), HudBoosts.CURRENT)
        "pod_sleeps":
            _toast(tr("The pod goes to sleep in its bay."), Color(0.85, 0.9, 1.0))
        "slept":
            _since_slept = 0.0
        "mission_done":
            _toast_of(tr("Done: {title}"), {"title": tr(str(event["title"]))}, GOLD, 2.0)
        "fed_by_pod":
            if world.game != null:
                _toast(tr("The pod fed you."), Color(1.0, 0.6, 0.5))
            else:
                _toast(tr("The pod fed you. Reputation sinks."), Color(1.0, 0.6, 0.5))
        "race_ring":
            var colour: Color = StartStyle.PLAYER_COLOURS[int(event["who"])]
            if int(event["left"]) > 0:
                _toast(
                    Grammar.format(
                        tr_n(
                            "{name}: {left} ring to go",
                            "{name}: {left} rings to go",
                            int(event["left"])
                        ),
                        {"name": name_of(int(event["who"])), "left": event["left"]}
                    ),
                    colour
                )
        "race_finish":
            _toast(
                Grammar.format(
                    (
                        tr("{name} is in first!")
                        if event["first"]
                        else tr("{name} is in too! Well done!")
                    ),
                    {"name": name_of(int(event["who"]))}
                ),
                StartStyle.PLAYER_COLOURS[int(event["who"])],
                2.0
            )
        "together_done":
            _toast(tr("Together!"), GOLD, 2.5)
        "found":
            _toast(tr("A new place!"), SKY)
        "chased":
            if event.get("together", false):
                _toast(tr("Together you chased the shark off!"), GOLD, 2.0)
            else:
                _toast(tr("The shark turns back to the open sea!"), GOLD)
        "standing":
            _toast(
                Grammar.format(
                    tr("+{points} with {pod}"),
                    {"points": event["amount"], "pod": tr(Pods.IN_SENTENCE[event["pod"]])}
                ),
                POD_COLOURS[event["pod"]]
            )
        "standing_step":
            _toast(
                Grammar.format(
                    tr("{pod}: {name}!"),
                    {"pod": tr(Pods.TITLES[event["pod"]]), "name": tr(str(event["name"]), "pod")}
                ),
                POD_COLOURS[event["pod"]],
                2.0
            )
        "peace":
            _toast(tr("The three pods are one again!"), GOLD, 2.5)
        "show":
            if int(event["combo"]) >= 2:
                _toast(
                    Grammar.format(
                        tr("Show x{combo}: {score}"),
                        {"combo": event["combo"], "score": event["score"]}
                    ),
                    GOLD,
                    1.0 + 0.15 * minf(float(event["combo"]), 5.0)
                )
        "show_over":
            if event.get("record", false):
                _toast_of(tr("Best show: {score}!"), {"score": event["score"]}, GOLD, 2.0)
        "fond":
            var group := tr("The sailors")
            if event["group"] == Harbour.FISHERMEN:
                group = tr("The fishermen")
            elif event["group"] == Rangers.ID:
                group = tr("The rangers")
            _toast_of(tr("{group} like you!"), {"group": group}, SKY, 1.5)
        "fish_tossed":
            _toast(tr("A fish from the fishermen!"), SKY)
        "secret":
            _toast_of(
                tr("A secret! {found} / {total}"),
                {"found": event["found"], "total": event["total"]},
                GOLD
            )
        "bathers_leave":
            _toast(tr("A shark! The swimmers get out of the water."), Color(1.0, 0.6, 0.5))
        "secret_bonus":
            _toast(tr("Explorer bonus!"), GOLD, 2.0)
        "dive":
            _toast(tr("Down to the wreck!"), SKY)
        "dive_find":
            _toast_of(
                tr("A find in the wreck: {thing}!"), {"thing": tr(str(event["name"]))}, GOLD, 1.5
            )
        "activity_ready":
            _toast_of(
                tr("{title}: stay in the ring to start!"),
                {"title": Activities.shown_title(event)},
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
                _toast(
                    Grammar.format(
                        tr_n("{left} ring to go", "{left} rings to go", int(event["left"])),
                        {"left": event["left"]}
                    ),
                    SKY
                )
        "frenzy_catch":
            if int(event["combo"]) >= 2:
                _toast_of(tr("Combo x{combo}!"), {"combo": event["combo"]}, GOLD)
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
            _toast_of(
                tr("{town}: {name}!"),
                {
                    "town": Townsfolk.title_of(str(event["town"])),
                    "name": tr(str(event["name"]), "town")
                },
                GOLD,
                1.5
            )
        "town_cheer":
            _toast_of(tr("{town} cheers!"), {"town": Townsfolk.title_of(str(event["town"]))}, SKY)
    if world == null:
        return


## A toast of a translated text, filled in (Grammar.format).
func _toast_of(text: String, args: Dictionary, colour: Color, size: float = 1.0) -> void:
    _toast(Grammar.format(text, args), colour, size)


func _toast(text: String, colour: Color, size: float = 1.0) -> void:
    _toasts.append({"text": text, "colour": colour, "age": 0.0, "size": size})
    if _toasts.size() > 6:
        _toasts.pop_front()


func _process(delta: float) -> void:
    var controls := sea.controls
    _place.step(delta, _dolphin_boxes())
    _panel = _place.rect()
    _camera_panel.position = _panel.position.round()
    var swimming: Array[SwimControls] = []
    if controls != null:
        swimming.append(controls)
    if sea.split != null and controls != null:
        swimming.append(sea.split.controls)
        _camera_panel.names = [name_of(0), name_of(1)]
    _camera_panel.refresh(delta, get_node_or_null("/root/Vision/Service"), swimming)
    _board_age += delta
    _since_slept += delta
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
    HudBoosts.draw_night(self, world, sea.camera, _since_slept)
    _fish.step(world)
    _next_up.step(world)
    var mira := world.swimmer.position
    var on_screen := sea.to_screen(Vector3(mira.x, 0.0, -mira.y))
    _fish.draw_glints(self, world)
    _fish.draw_arrow(self, world, world.target(), on_screen, _camera_heading())
    _draw_arrow(world)
    _draw_portrait(world)
    HudBoosts.draw_icons(self, world)
    HudSystems.draw_pod_mood(self, world.pod_mood)
    _draw_map(world)
    _draw_harbour(world.harbour)
    HudSystems.draw_activity(self, world.activities)
    HudSystems.draw_finds(self, world)
    HudSystems.draw_job_board(self, world)
    _draw_missions(world)
    HudGame.draw(self, world)
    HudTalk.draw_toasts(self, _toasts)
    if world.phase == World.Phase.REST:
        _draw_rest(world)
    if world.conversation != null:
        HudTalk.draw_conversation(self, world.conversation)
    elif world.remark_left > 0.0:
        HudTalk.draw_remark(self, world)


# --- Text ------------------------------------------------------------------------


func write(
    at: Vector2,
    text: String,
    size: int,
    colour: Color,
    width: float = -1.0,
    align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
    # (Arabic from the right: Languages.directed.)
    if Languages.is_right_to_left() and align == HORIZONTAL_ALIGNMENT_LEFT and width > 0.0:
        align = HORIZONTAL_ALIGNMENT_RIGHT
    text = Languages.directed(text)
    draw_string_outline(_font, at, text, align, width, size, 6, Color(0, 0, 0, 0.55))
    draw_string(_font, at, text, align, width, size, colour)


## A line in its box (TextFit), smaller if it would not fit (`size`: bigger
## than the box's, e.g. a big toast).
func write_fit(
    at: Vector2,
    text: String,
    box: Dictionary,
    colour: Color,
    align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
    size: int = 0
) -> void:
    var fitted := TextFit.line(_font, TextFit.shown(text), box, size)
    write(at, text, fitted, colour, float(box["width"]), align)


## A paragraph laid out in its box (TextFit): its size and height.
func lay(text: String, box: Dictionary, size: int = 0) -> TextFit.Laid:
    return TextFit.paragraph(_font, TextFit.shown(text), box, size)


## A paragraph laid out by `lay`, its top at `top_left`.
func draw_laid(
    top_left: Vector2,
    text: String,
    box: Dictionary,
    laid: TextFit.Laid,
    colour: Color,
    align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
    outline := Color.TRANSPARENT
) -> void:
    TextFit.draw_paragraph(
        self, _font, top_left, TextFit.shown(text), box, laid, colour, align, outline
    )


# --- Mira: hunger, experience, reputation -------------------------------------------


func _draw_portrait(world: World) -> void:
    var at := PORTRAIT
    draw_texture_rect(
        PORTRAIT_PICTURE,
        Rect2(at - Vector2.ONE * PORTRAIT_RADIUS, Vector2.ONE * PORTRAIT_RADIUS * 2.0),
        false
    )
    # The ring of her hunger: fish swimming around her, the eaten ones faint.
    var full := world.hunger.full
    var hungry := world.hunger.is_hungry()
    var blink := hungry and fmod(world.time, 0.8) < 0.4
    var tint := Color(1.0, 0.6, 0.42) if hungry else Color.WHITE
    var fish := Rect2(-FOOD_FISH_SIZE * 0.5, FOOD_FISH_SIZE)
    for k in FOOD_FISH:
        var a := -PI * 0.5 + k * TAU / FOOD_FISH
        var lit := float(k) / FOOD_FISH < full
        draw_set_transform(at + Vector2.from_angle(a) * FOOD_RING, a + PI * 0.5)
        draw_texture_rect(
            FOOD_FISH_PICTURE, fish, false, tint if lit and not blink else Color(1, 1, 1, 0.28)
        )
    draw_set_transform(Vector2.ZERO)
    if world.game != null:
        # Two players' own game: no level, no reputation; their names and game.
        HudGame.draw_header(self, world)
        return
    # The experience and the reputation, as bars.
    var left := HudLayout.BARS.position.x
    write_fit(
        Vector2(left, 58.0),
        Grammar.format(
            tr("{name}, level {level}"),
            {"name": Talk.names()["mira"], "level": world.experience.level}
        ),
        TextFit.HEADER_NAME,
        Color.WHITE
    )
    _bar(Rect2(left, 68.0, 300.0, 16.0), world.experience.bar(), SKY)
    write_fit(Vector2(left, 122.0), tr(world.reputation.step_name()), TextFit.HEADER_STEP, GOLD)
    _bar(Rect2(left, 132.0, 300.0, 16.0), world.reputation.bar(), GOLD)
    # Beside the bar, clear of it (and smaller if a language needs it).
    var step := Grammar.format(tr("{step} of 15"), {"step": world.reputation.step()})
    var column := HudLayout.STEP_COLUMN.position.x
    write_fit(Vector2(column, 147.0), step, TextFit.STEP_COLUMN, Color(1, 1, 1, 0.8))
    # The points kept for when the story goes on: nothing she earns is lost.
    if world.reputation.saved() > 0:
        var kept := Grammar.format(tr("+{points} kept"), {"points": world.reputation.saved()})
        write_fit(Vector2(column, 124.0), kept, TextFit.STEP_COLUMN, GOLD)
    # Her health: red when low.
    var share := world.care.health / Care.HEALTH
    _bar(Rect2(left, 160.0, 300.0, 10.0), share, Color(1.0, 0.35, 0.3) if share < 0.35 else HEALTHY)
    # Her standing with the other pods, once she has met them.
    var y := 196.0
    for pod: String in Pods.OTHERS:
        if int(world.pods.points.get(pod, 0)) <= 0:
            continue
        var colour: Color = POD_COLOURS[pod]
        write_fit(
            Vector2(left, y),
            Grammar.format(
                tr("{pod}: {name}"),
                {"pod": tr(Pods.TITLES[pod]), "name": tr(world.pods.step_name(pod), "pod")}
            ),
            TextFit.HEADER_POD,
            colour
        )
        _bar(Rect2(left, y + 6.0, 300.0, 8.0), world.pods.bar(pod), colour)
        y += 36.0
    if world.carrying != "":
        write_fit(Vector2(left, y + 4.0), tr("Carrying a treasure"), TextFit.HEADER_CARRYING, GOLD)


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
        write_fit(
            Vector2(60.0, below),
            Grammar.format(tr(lines[0]), Talk.names()),
            TextFit.FAINT_CAUSE,
            Color(1, 1, 1, light),
            HORIZONTAL_ALIGNMENT_CENTER
        )
        write_fit(
            Vector2(60.0, below + 56.0),
            Grammar.format(tr(lines[1]), Talk.names()),
            TextFit.FAINT_WHAT,
            Color(GOLD, light),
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
    var is_next := target == Vector2.INF
    if is_next:
        target = _next_up.target
    if not is_next and world.is_target_vague():
        target = Vector2.INF
    if target != Vector2.INF:
        var p := _on_map(target, mira, middle, scale).clamp(
            MAP.position + Vector2(6, 6), MAP.end - Vector2(6, 6)
        )
        draw_arc(p, 9.0, 0, TAU, 16, GOLD if is_next else Color(1.0, 0.35, 0.3), 3.0)
    _fish.draw_map(self, world, middle, scale)
    HudBoosts.draw_map(self, world, middle, scale)
    _map_names.draw(self, world, middle, scale, target)
    # Mira, pointing where she swims (north is up).
    var f := Vector2(sin(world.swimmer.heading), -cos(world.swimmer.heading))
    var side := Vector2(-f.y, f.x)
    draw_colored_polygon(
        PackedVector2Array(
            [middle + f * 12.0, middle - f * 8.0 + side * 7.0, middle - f * 8.0 - side * 7.0]
        ),
        Color.WHITE
    )
    write(MAP.position + Vector2(MAP.size.x - 36.0, 21.0), tr("N ↑"), 18, Color(1, 1, 1, 0.8))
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
    write_fit(
        at + Vector2(-110.0, 7.0), name, TextFit.WIND, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT
    )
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
        write_fit(Vector2(MAP.position.x, y + 8.0), tr("Fishermen"), TextFit.FISHERMEN, Color.WHITE)
        for k in int(Harbour.MOST_HEAT):
            var lit := clampf(harbour.heat - k, 0.0, 1.0)
            var at := Vector2(MAP.position.x + 140.0 + k * 40.0, y)
            HudFish.mark(self, at, Color(1.0, 0.35, 0.3, 0.25 + 0.75 * lit))
        y += 34.0
    if harbour.is_showing():
        write_fit(
            Vector2(MAP.position.x, y + 8.0),
            Grammar.format(
                tr("Show x{combo}   {score}"),
                {"combo": harbour.show_combo, "score": harbour.show_score}
            ),
            TextFit.SHOW,
            GOLD
        )


func _on_map(point: Vector2, mira: Vector2, middle: Vector2, scale: float) -> Vector2:
    return middle + Vector2(point.x - mira.x, mira.y - point.y) * scale


# --- The missions and the arrow -------------------------------------------------------


func _draw_missions(world: World) -> void:
    var y := 50.0
    var tag := world.tag
    if tag.running:
        # Of two players, only the first plays tag.
        var addressed := Grammar.addressed
        Grammar.addressed = 0
        var line := (
            tr("You're it! Lunge at someone!")
            if tag.mira_is_it
            else Grammar.format(tr("Run! {who} is it!"), {"who": tr(tag.it.name)})
        )
        write_fit(Vector2(560, y), line, TextFit.TAG_LINE, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
        write_fit(
            Vector2(560, y + 38),
            Grammar.format(
                tr("{seconds} s, your tags: {tags}"),
                {"seconds": ceili(tag.time_left), "tags": tag.tags_by_mira}
            ),
            TextFit.TAG_SCORE,
            Color.WHITE,
            HORIZONTAL_ALIGNMENT_CENTER
        )
        # TRANSLATORS: How to do it now, in a game of tag: the body's moves ("the Swim
        # line": the line over the camera picture with the word "Swim")
        _draw_hint(
            y + 50.0,
            (
                tr("Swim close to someone, then lift your head over the Swim line to tag them.")
                if tag.mira_is_it
                else tr(
                    "Swim away! Lift one hand to turn, and move your head up and down to swim fast."
                )
            )
        )
        Grammar.addressed = addressed
        return
    # The title, and what to do under it (on two lines if it needs them); under
    # the first, how to do it (TODO.md, section 11), but not over a conversation.
    var hint := _first_hint(world) if world.conversation == null else ""
    var objectives := world.runner.objectives(world)
    if objectives.is_empty() and _next_up.text != "" and world.conversation == null:
        objectives.append(PackedStringArray([tr("What next?"), _next_up.text]))
        hint = _next_up.hint
    for lines in objectives:
        write_fit(
            Vector2(560, y), lines[0], TextFit.OBJECTIVE_TITLE, GOLD, HORIZONTAL_ALIGNMENT_CENTER
        )
        var laid := lay(lines[1], TextFit.OBJECTIVE)
        draw_laid(
            Vector2(560, y + 8),
            lines[1],
            TextFit.OBJECTIVE,
            laid,
            Color.WHITE,
            HORIZONTAL_ALIGNMENT_CENTER,
            SHADE
        )
        y += 40.0 + laid.height
        if hint != "":
            y += _draw_hint(y - 22.0, hint) + 6.0
            hint = ""
        if y > 200.0:
            break


## How to do the first mission's step now (a mission away on a journey has
## none), or "".
func _first_hint(world: World) -> String:
    for run in world.runner.runs():
        if run.state.is_away():
            return ""
        if run.current() != null:
            return run.current().hint_text(world, run)
    return ""


static func _band() -> StyleBoxFlat:
    var band := StyleBoxFlat.new()
    band.bg_color = Color(0.02, 0.1, 0.18, 0.6)
    band.set_corner_radius_all(12)
    return band


## A hint (TextFit.HINT) with its top at `top`, in the middle, on a dark
## band as wide as its lines: its height.
func _draw_hint(top: float, text: String) -> float:
    var laid := lay(text, TextFit.HINT)
    var wide := (
        _font
        . get_multiline_string_size(
            TextFit.shown(text),
            HORIZONTAL_ALIGNMENT_LEFT,
            float(TextFit.HINT["width"]),
            laid.size,
            -1,
            TextFit.BREAKS
        )
        . x
    )
    var band := Rect2(960.0 - wide * 0.5 - 14.0, top - 3.0, wide + 28.0, laid.height + 8.0)
    draw_style_box(_hint_band, band)
    var left := 960.0 - float(TextFit.HINT["width"]) * 0.5
    draw_laid(
        Vector2(left, top), text, TextFit.HINT, laid, HINT_COLOUR, HORIZONTAL_ALIGNMENT_CENTER
    )
    return laid.height + 8.0


## The red arrow to where a mission leads; with none, the golden one to what
## to do next (NextUp).
func _draw_arrow(world: World) -> void:
    var target := world.target()
    var colour := Color(1.0, 0.35, 0.3)
    if target == Vector2.INF:
        target = _next_up.target
        colour = GOLD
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
        draw_arc(screen, 26.0, 0, TAU, 24, colour, 4.0)
        draw_colored_polygon(
            PackedVector2Array(
                [
                    screen + Vector2(-14, -60 + bob),
                    screen + Vector2(14, -60 + bob),
                    screen + Vector2(0, -36 + bob)
                ]
            ),
            colour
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
        colour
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
    write_fit(
        at - dir * 40.0 + Vector2(-60, 10),
        Grammar.format(tr("{metres} m"), {"metres": snappedi(int(distance), 10)}),
        TextFit.DISTANCE,
        Color.WHITE,
        HORIZONTAL_ALIGNMENT_CENTER
    )


func _camera_heading() -> float:
    var forward := -sea.camera.global_transform.basis.z
    return atan2(forward.x, -forward.z)


# --- Conversations, remarks, toasts, the rest ---------------------------------------------


func _draw_rest(world: World) -> void:
    # Breathe with the dolphin: in for four seconds, out for six.
    var cycle := fmod(world.time, 10.0)
    var breath := cycle / 4.0 if cycle < 4.0 else 1.0 - (cycle - 4.0) / 6.0
    var at := Vector2(960, 330)
    draw_circle(at, 50.0 + 60.0 * breath, Color(0.6, 0.85, 1.0, 0.35))
    draw_arc(at, 50.0 + 60.0 * breath, 0, TAU, 48, Color.WHITE, 3.0)
    write_fit(
        at + Vector2(-300, 10),
        tr("Breathe in") if cycle < 4.0 else tr("Breathe out"),
        TextFit.BREATHE,
        Color.WHITE,
        HORIZONTAL_ALIGNMENT_CENTER
    )
    write_fit(
        at + Vector2(-300, 170),
        Grammar.format(tr("{seconds} s"), {"seconds": ceili(world.rest_left)}),
        TextFit.REST_LEFT,
        Color.WHITE,
        HORIZONTAL_ALIGNMENT_CENTER
    )


# --- The camera panel -------------------------------------------------------------------

## The camera panel itself is CameraPanel; the Hud only places it.


## The boxes of the players' dolphins on the screen (what the panel must not cover).
func _dolphin_boxes() -> Array[Rect2]:
    var boxes: Array[Rect2] = []
    if sea == null or sea.world == null:
        return boxes
    boxes.append(_box_of(sea.world.swimmer, sea.world.experience.growth(), sea.camera, false))
    if sea.split != null:
        var partner := sea.split.partner
        boxes.append(_box_of(partner.swimmer, partner.experience.growth(), sea.split.camera, true))
    return boxes.filter(func(box: Rect2) -> bool: return box.has_area())


## A dolphin's box on the screen: its nose, tail and back, a little grown
## (empty if it is behind its camera).
func _box_of(swimmer: Swimmer, growth: float, camera: Camera3D, lower: bool) -> Rect2:
    var half := swimmer.forward() * Swimmer.LENGTH * growth * 0.6
    var box := Rect2()
    var first := true
    for along: Vector2 in [half, -half]:
        for up: float in [-0.4, 0.6]:
            var at := swimmer.position + along
            var point := Vector3(at.x, swimmer.height + up * growth, -at.y)
            if camera.is_position_behind(point):
                return Rect2()
            var screen := sea.to_screen(point) if not lower else sea.split.to_screen(point)
            box = Rect2(screen, Vector2.ZERO) if first else box.expand(screen)
            first = false
    return box.grow(30.0)


func name_of(player: int) -> String:
    return str(Talk.names()["mira" if player == 0 else "niko"])
