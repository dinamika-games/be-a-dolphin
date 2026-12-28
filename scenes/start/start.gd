class_name StartScreen
extends Control

## The start of the game (DESIGN.md, section 13, screen 3): the sessions,
## each a voyage of one or two children with their dolphins (Session), the
## last played first. Go on with one, start a new one (and make its dolphins,
## DolphinMaker), change the dolphins of one (their names and looks), or
## delete one (after asking). Before each dive the children choose who swims
## this time (DESIGN.md, section 10): the first player alone, or both, with
## the screen and the camera picture split; a session of one can take a
## second player then, who makes a dolphin first. The chosen session is
## played in the sea (Sea), and Esc there comes back here.
##
## Driven by the mouse, a finger or the keys (the arrows, Enter, Esc); the
## buttons are big, for children.

const SEA := "res://scenes/sea/sea.tscn"
const LIST := Rect2(90.0, 200.0, 900.0, 700.0)
## At most this many sessions are listed (the last played).
const SHOWN := 5

## Whether the game started here (so that the sea comes back here on Esc).
static var opened := false

## For the test scene: keep the sessions in this directory ("" the game's own).
@export var directory := ""

var _sessions: Array[Session] = []
var _list := VBoxContainer.new()
var _stage: DolphinStage = null
var _maker: DolphinMaker = null
var _home := Control.new()
var _ask: Control = null
## The session whose swimmers are being chosen (`_ask_swimmers`), or null.
var _choosing: Session = null
var _bubbles: Array[Vector3] = []
var _bubble_layer := Control.new()


func _ready() -> void:
    opened = true
    Sounds.set_mood("menu", true)
    if directory != "":
        Session.directory = directory
    theme = StartStyle.theme()
    set_anchors_preset(Control.PRESET_FULL_RECT)
    _build_background()
    add_child(_home)
    _home.set_anchors_preset(Control.PRESET_FULL_RECT)
    var title := Label.new()
    title.text = tr("Be a Dolphin")
    title.add_theme_font_size_override("font_size", 96)
    title.add_theme_constant_override("outline_size", 14)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.position = Vector2(0, 40)
    title.size = Vector2(1920, 130)
    _home.add_child(title)
    _list.position = LIST.position
    _list.size = LIST.size
    _list.add_theme_constant_override("separation", 18)
    _home.add_child(_list)
    _stage = DolphinStage.new(Vector2i(820, 700))
    _stage.position = Vector2(1030, 210)
    _home.add_child(_stage)
    var quit := StartStyle.button(tr("Quit"), "cross", Vector2(260, 100))
    quit.position = Vector2(1920 - 90 - 260, 950)
    quit.pressed.connect(get_tree().quit)
    _home.add_child(quit)
    _fill_list()


func _unhandled_input(event: InputEvent) -> void:
    if _choosing != null and event is InputEventKey and event.is_pressed():
        var key := (event as InputEventKey).keycode
        if key in [KEY_1, KEY_KP_1, KEY_2, KEY_KP_2]:
            get_viewport().set_input_as_handled()
            _swim(_choosing, 1 if key in [KEY_1, KEY_KP_1] else 2)
            return
    if not event.is_action_pressed("ui_cancel"):
        return
    get_viewport().set_input_as_handled()
    if _ask != null:
        _close_ask()
    elif _maker == null:
        get_tree().quit()


func _process(delta: float) -> void:
    # The bubbles rise and sway.
    for k in _bubbles.size():
        var bubble := _bubbles[k]
        bubble.y -= delta * (30.0 + bubble.z * 6.0)
        if bubble.y < -20.0:
            bubble = Vector3(randf() * 1920.0, 1100.0, randf_range(2.0, 9.0))
        _bubbles[k] = bubble
    _bubble_layer.queue_redraw()


func _draw_bubbles() -> void:
    var time := Time.get_ticks_msec() / 1000.0
    for bubble in _bubbles:
        var at := Vector2(bubble.x + sin(time * 0.8 + bubble.z) * 8.0, bubble.y)
        _bubble_layer.draw_arc(at, bubble.z, 0.0, TAU, 16, Color(1, 1, 1, 0.35), 2.0, true)
        _bubble_layer.draw_circle(
            at + Vector2(-0.3, -0.3) * bubble.z, bubble.z * 0.25, Color(1, 1, 1, 0.4)
        )


## The sea, light at the top and deep below, with rays of the sun.
func _build_background() -> void:
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
    gradient.colors = PackedColorArray(
        [Color(0.36, 0.76, 0.86), StartStyle.SHALLOW.darkened(0.15), StartStyle.DEEP]
    )
    var texture := GradientTexture2D.new()
    texture.gradient = gradient
    texture.fill_from = Vector2(0.5, 0.0)
    texture.fill_to = Vector2(0.5, 1.0)
    var background := TextureRect.new()
    background.texture = texture
    background.set_anchors_preset(Control.PRESET_FULL_RECT)
    background.stretch_mode = TextureRect.STRETCH_SCALE
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)
    var rays := ColorRect.new()
    rays.set_anchors_preset(Control.PRESET_FULL_RECT)
    rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/start/rays.gdshader")
    rays.material = material
    add_child(rays)
    _bubble_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    _bubble_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _bubble_layer.draw.connect(_draw_bubbles)
    add_child(_bubble_layer)
    for k in 26:
        _bubbles.append(Vector3(randf() * 1920.0, randf() * 1080.0, randf_range(2.0, 9.0)))


# --- The sessions ------------------------------------------------------------------------


func _fill_list() -> void:
    for child in _list.get_children():
        child.queue_free()
    _sessions = Session.all()
    var heading := Label.new()
    heading.text = tr("Your voyages") if not _sessions.is_empty() else tr("Welcome to the sea!")
    heading.add_theme_font_size_override("font_size", 48)
    _list.add_child(heading)
    var first: Button = null
    for k in mini(_sessions.size(), SHOWN):
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 14)
        var card := _session_card(_sessions[k])
        card.focus_entered.connect(_preview.bind(_sessions[k]))
        card.mouse_entered.connect(_preview.bind(_sessions[k]))
        card.pressed.connect(_ask_swimmers.bind(_sessions[k]))
        row.add_child(card)
        var change := StartStyle.button("", "pencil", Vector2(96, 96))
        change.tooltip_text = tr("Change the dolphins")
        change.pressed.connect(_change_dolphins.bind(_sessions[k]))
        change.focus_entered.connect(_preview.bind(_sessions[k]))
        row.add_child(change)
        var delete := StartStyle.button("", "cross", Vector2(96, 96))
        delete.tooltip_text = tr("Delete")
        delete.set_meta("colour", StartStyle.CORAL.darkened(0.2))
        delete.pressed.connect(_ask_delete.bind(_sessions[k]))
        row.add_child(delete)
        _list.add_child(row)
        if first == null:
            first = card
    var new := StartStyle.button(tr("New voyage"), "plus", Vector2(760, 110))
    new.pressed.connect(_new_session)
    _list.add_child(new)
    if first == null:
        first = new
        var mira: Array[Dictionary] = [Session.new_player(0)]
        mira[0]["look"] = DolphinLook.starting(0)
        _stage.show_players(mira)
    first.grab_focus.call_deferred()
    if not _sessions.is_empty():
        _preview(_sessions[0])


## A card of a session: the names with ♀ or ♂; below, the level and when swum last.
func _session_card(session: Session) -> Button:
    var card := StartStyle.button("", "", Vector2(660, 96))
    card.draw.connect(_draw_card.bind(card, session))
    return card


func _draw_card(card: Button, session: Session) -> void:
    var font := card.get_theme_font("font")
    var x := 30.0
    for k in session.player_count():
        var colour: Color = StartStyle.PLAYER_COLOURS[k]
        card.draw_circle(Vector2(x + 20.0, 36.0), 20.0, colour)
        StartStyle.draw_symbol(
            card,
            "female" if session.is_female(k) else "male",
            Vector2(x + 20.0, 38.0),
            13.0,
            StartStyle.INK
        )
        x += 50.0
        card.draw_string(
            font,
            Vector2(x, 50.0),
            session.name_of(k),
            HORIZONTAL_ALIGNMENT_LEFT,
            220,
            36,
            StartStyle.INK
        )
        x += minf(220.0, font.get_string_size(session.name_of(k), 0, -1, 36).x) + 30.0
    var level := int(session.world.get("level", 1))
    # The day by the clock of the computer.
    var bias := int(Time.get_time_zone_from_system()["bias"]) * 60
    var date := Time.get_datetime_dict_from_unix_time(int(session.played) + bias)
    var about := tr("Level {level} · {day}. {month}. {year}").format(
        {"level": level, "day": date["day"], "month": date["month"], "year": date["year"]}
    )
    card.draw_string(
        font,
        Vector2(30.0, 84.0),
        about,
        HORIZONTAL_ALIGNMENT_LEFT,
        card.size.x - 60.0,
        24,
        Color(StartStyle.INK, 0.7)
    )


func _preview(session: Session) -> void:
    var shown: Array[Dictionary] = []
    for k in session.player_count():
        var player := session.players[k].duplicate(true)
        if (player["look"] as Dictionary).is_empty():
            player["look"] = DolphinLook.starting(k)
        shown.append(player)
    _stage.show_players(shown)


func _play(session: Session) -> void:
    Session.current = session
    session.save()
    # The sea takes a while to build: a word first, then the sea.
    var waiting := Label.new()
    waiting.text = tr("Diving in...")
    waiting.add_theme_font_size_override("font_size", 72)
    waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    waiting.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    waiting.set_anchors_preset(Control.PRESET_FULL_RECT)
    var cover := ColorRect.new()
    cover.color = Color(StartStyle.DEEP, 0.85)
    cover.set_anchors_preset(Control.PRESET_FULL_RECT)
    cover.add_child(waiting)
    add_child(cover)
    await get_tree().process_frame
    await get_tree().process_frame
    get_tree().change_scene_to_file(SEA)


func _new_session() -> void:
    _home.visible = false
    _maker = DolphinMaker.new()
    add_child(_maker)
    _maker.finished.connect(_made)
    _maker.cancelled.connect(_unmade)


## Open the dolphin maker for a saved session's dolphins, as they are.
func _change_dolphins(session: Session) -> void:
    _home.visible = false
    _maker = DolphinMaker.new()
    _maker.edit(session.players)
    add_child(_maker)
    _maker.finished.connect(_changed.bind(session))
    _maker.cancelled.connect(_unmade)


## The changed dolphins go into the session (its sea and progress untouched).
func _changed(players: Array[Dictionary], session: Session) -> void:
    session.change_players(players)
    session.save()
    _unmade()


func _made(players: Array[Dictionary]) -> void:
    var session := Session.make(players)
    _play(session)


func _unmade() -> void:
    _maker.queue_free()
    _maker = null
    _home.visible = true
    _fill_list()


# --- Who swims this time ---------------------------------------------------------------


## Ask who swims this time: the first player alone (1) or both (2), each a big
## card with the dolphins' colours and names; the keys 1 and 2 choose too.
func _ask_swimmers(session: Session) -> void:
    _choosing = session
    var rows := _open_ask(Rect2(260, 180, 1400, 720))
    var question := Label.new()
    question.text = tr("Who swims today?")
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question.add_theme_font_size_override("font_size", 56)
    rows.add_child(question)
    var cards := HBoxContainer.new()
    cards.alignment = BoxContainer.ALIGNMENT_CENTER
    cards.add_theme_constant_override("separation", 60)
    rows.add_child(cards)
    var chosen: Button = null
    for count: int in [1, 2]:
        var card := StartStyle.button("", "", Vector2(560, 420))
        card.draw.connect(_draw_swimmers_card.bind(card, session, count))
        card.pressed.connect(_swim.bind(session, count))
        cards.add_child(card)
        if count == session.swimming_count() or chosen == null:
            chosen = card
    var back := StartStyle.button(tr("Back"), "left", Vector2(300, 96))
    back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back.pressed.connect(_close_ask)
    rows.add_child(back)
    chosen.grab_focus.call_deferred()


func _draw_swimmers_card(card: Button, session: Session, count: int) -> void:
    var font := card.get_theme_font("font")
    var middle := card.size * Vector2(0.5, 0.36)
    for k in count:
        var x := middle.x + (k - (count - 1) * 0.5) * 210.0
        var colour: Color = StartStyle.PLAYER_COLOURS[k]
        card.draw_circle(Vector2(x, middle.y), 86.0, colour)
        if k < session.player_count():
            StartStyle.draw_symbol(
                card,
                "female" if session.is_female(k) else "male",
                Vector2(x, middle.y),
                44.0,
                StartStyle.INK
            )
        else:
            # A second player without a dolphin yet: one is made first.
            StartStyle.draw_symbol(card, "plus", Vector2(x, middle.y), 44.0, StartStyle.INK)
    card.draw_string(
        font,
        Vector2(0.0, card.size.y - 120.0),
        str(count),
        HORIZONTAL_ALIGNMENT_CENTER,
        card.size.x,
        48,
        Color(StartStyle.INK, 0.6)
    )
    card.draw_string(
        font,
        Vector2(0.0, card.size.y - 56.0),
        _swimmers_text(session, count),
        HORIZONTAL_ALIGNMENT_CENTER,
        card.size.x,
        36,
        StartStyle.INK
    )


## "Mira alone", "Mira and Niko", or "Mira and a friend" (who has no dolphin yet).
func _swimmers_text(session: Session, count: int) -> String:
    if count == 1:
        return tr("{name} alone").format({"name": session.name_of(0)})
    if session.player_count() < 2:
        return tr("{name} and a friend").format({"name": session.name_of(0)})
    return tr("{first} and {second}").format(
        {"first": session.name_of(0), "second": session.name_of(1)}
    )


## Swim with `count` players; a friend without a dolphin makes one first.
func _swim(session: Session, count: int) -> void:
    _close_ask()
    if count > 1 and session.player_count() < 2:
        _home.visible = false
        _maker = DolphinMaker.new()
        _maker.join(session.players)
        add_child(_maker)
        _maker.finished.connect(_joined.bind(session))
        _maker.cancelled.connect(_unmade)
        return
    session.swim(count)
    _play(session)


## The friend's dolphin is made: it joins the session, and both dive in.
func _joined(players: Array[Dictionary], session: Session) -> void:
    session.swim(2)
    session.change_players(players)
    _play(session)


# --- Deleting, after asking ------------------------------------------------------------


## A question over the dimmed screen: its panel's rows, to fill.
func _open_ask(rect: Rect2) -> VBoxContainer:
    _close_ask()
    _ask = ColorRect.new()
    (_ask as ColorRect).color = Color(0, 0, 0, 0.55)
    _ask.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(_ask)
    var panel := PanelContainer.new()
    var box := (
        StartStyle.theme().get_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
    )
    box.bg_color = Color(StartStyle.DEEP, 0.97)
    panel.add_theme_stylebox_override("panel", box)
    panel.position = rect.position
    panel.size = rect.size
    _ask.add_child(panel)
    var rows := VBoxContainer.new()
    rows.add_theme_constant_override("separation", 30)
    rows.alignment = BoxContainer.ALIGNMENT_CENTER
    panel.add_child(rows)
    return rows


func _ask_delete(session: Session) -> void:
    var rows := _open_ask(Rect2(460, 330, 1000, 400))
    var names := session.name_of(0)
    if session.player_count() > 1:
        names = tr("{first} and {second}").format(
            {"first": session.name_of(0), "second": session.name_of(1)}
        )
    var question := Label.new()
    question.text = tr("Delete the voyage of {names}?\nIt cannot be brought back.").format(
        {"names": names}
    )
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question.add_theme_font_size_override("font_size", 44)
    rows.add_child(question)
    var buttons := HBoxContainer.new()
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    buttons.add_theme_constant_override("separation", 40)
    rows.add_child(buttons)
    var keep := StartStyle.button(tr("Keep it"), "left", Vector2(360, 110))
    keep.pressed.connect(_close_ask)
    buttons.add_child(keep)
    var delete := StartStyle.button(tr("Delete"), "cross", Vector2(360, 110))
    delete.set_meta("colour", StartStyle.CORAL.darkened(0.3))
    delete.pressed.connect(_delete.bind(session))
    buttons.add_child(delete)
    keep.grab_focus.call_deferred()


func _delete(session: Session) -> void:
    Session.remove(session.id)
    _close_ask()
    _fill_list()


func _close_ask() -> void:
    _choosing = null
    if _ask != null:
        _ask.queue_free()
        _ask = null
