class_name StartScreen
extends Control

## The start of the game (DESIGN.md, section 13, screen 3). First the children
## choose how many play (DESIGN.md, section 10):
##
## * **One player**: the voyages (sessions), each of one child with a dolphin
##   (Session), the last played first. Go on with one, start a new one (and
##   make its dolphin, DolphinMaker), change the dolphin of one (its name and
##   look), or delete one (after asking).
## * **Two players**: a game of their own on the same sea (TwoPlayerGame), no
##   experience, nothing saved but their two dolphins (Session.pair): a race,
##   or a mission together; then where (a region) and, for a mission, which.
##
## The chosen session is played in the sea (Sea), and Esc there comes back here.
##
## Driven by the mouse, a finger or the keys (the arrows, Enter, Esc, and 1
## and 2 for how many play); the buttons are big, for children.
##
## The globe in the corner (as on a television) picks the language: the
## languages in a list, each written in its own; the screen speaks it at once
## and the game remembers it (Languages).

const SEA := "res://scenes/sea/sea.tscn"
const LIST := Rect2(90.0, 200.0, 900.0, 700.0)
## At most this many sessions are listed (the last played).
const SHOWN := 5

## Whether the game started here (so that the sea comes back here on Esc).
static var opened := false
## How many played last (1 or 2): the screen opens on that choice again.
static var last_players := 1

## For the test scene: keep the sessions in this directory ("" the game's own).
@export var directory := ""

var _sessions: Array[Session] = []
var _list := VBoxContainer.new()
var _stage: DolphinStage = null
var _maker: DolphinMaker = null
var _home := Control.new()
## The page shown under the title: how many play, the voyages, or a step of
## choosing the two players' game.
var _page := Control.new()
var _ask: Control = null
## What Esc does on the page shown (back a page, or quit on the first).
var _back := Callable()
## Whether the page shown is the choice of how many play (the keys 1 and 2).
var _choosing_players := false
## The two players' dolphins and the game they are choosing (Session.pair).
var _pair: Session = null
var _bubbles: Array[Vector3] = []
var _bubble_layer := Control.new()
## The page shown (to build it again in another language).
var _shown := Callable()
var _title := Label.new()
var _quit: Button = null
var _globe: Button = null
var _language_name := Label.new()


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
    _title.text = tr("Be a Dolphin")
    _title.add_theme_font_size_override("font_size", 96)
    _title.add_theme_constant_override("outline_size", 14)
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title.position = Vector2(0, 40)
    _title.size = Vector2(1920, 130)
    _home.add_child(_title)
    _home.add_child(_page)
    _page.set_anchors_preset(Control.PRESET_FULL_RECT)
    _page.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _list.position = LIST.position
    _list.size = LIST.size
    _list.add_theme_constant_override("separation", 18)
    _stage = DolphinStage.new(Vector2i(820, 700))
    _stage.position = Vector2(1030, 210)
    _home.add_child(_stage)
    _quit = StartStyle.button(tr("Quit"), "cross", Vector2(260, 100))
    _quit.position = Vector2(1920 - 90 - 260, 950)
    _quit.pressed.connect(get_tree().quit)
    _home.add_child(_quit)
    _build_globe()
    _show_players()


func _unhandled_input(event: InputEvent) -> void:
    if _choosing_players and _ask == null and event is InputEventKey and event.is_pressed():
        var key := (event as InputEventKey).keycode
        if key in [KEY_1, KEY_KP_1, KEY_2, KEY_KP_2]:
            get_viewport().set_input_as_handled()
            if key in [KEY_1, KEY_KP_1]:
                _show_voyages()
            else:
                _show_pair()
            return
    if not event.is_action_pressed("ui_cancel"):
        return
    get_viewport().set_input_as_handled()
    if _ask != null:
        _close_ask()
    elif _maker == null:
        if _back.is_valid():
            _back.call()
        else:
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


# --- The pages ------------------------------------------------------------------------


## Clear the page under the title for a new one; Esc on it calls `back`
## (an invalid Callable: Esc quits).
func _new_page(back: Callable) -> void:
    _close_ask()
    for child in _page.get_children():
        _page.remove_child(child)
        if child != _list:
            child.queue_free()
    _back = back
    _choosing_players = false
    _stage.visible = true


## A heading of a page, under the title.
func _page_heading(text: String, at := Vector2(LIST.position.x, LIST.position.y)) -> void:
    var heading := Label.new()
    heading.text = text
    heading.add_theme_font_size_override("font_size", 48)
    heading.position = at
    heading.size = Vector2(LIST.size.x, 70.0)
    _page.add_child(heading)


func _page_back(back: Callable) -> Button:
    var button := StartStyle.button(tr("Back"), "left", Vector2(300, 100))
    button.position = Vector2(1920 - 90 - 260 - 40 - 300, 950)
    button.pressed.connect(back)
    _page.add_child(button)
    return button


# --- How many play ---------------------------------------------------------------------


## One player (the voyages) or two players (a game together): two big cards,
## the keys 1 and 2 choose too.
func _show_players() -> void:
    _new_page(Callable())
    _shown = _show_players
    _choosing_players = true
    _stage.visible = false
    var question := Label.new()
    question.text = tr("How many play?")
    question.add_theme_font_size_override("font_size", 56)
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question.position = Vector2(0, 190)
    question.size = Vector2(1920, 80)
    _page.add_child(question)
    var chosen: Button = null
    for count: int in [1, 2]:
        var card := StartStyle.button("", "", Vector2(620, 560))
        card.position = Vector2(960 - 660 + (count - 1) * 700, 300)
        card.draw.connect(_draw_players_card.bind(card, count))
        card.pressed.connect(_show_voyages if count == 1 else _show_pair)
        _page.add_child(card)
        if count == last_players or chosen == null:
            chosen = card
    chosen.grab_focus.call_deferred()


func _draw_players_card(card: Button, count: int) -> void:
    var font := card.get_theme_font("font")
    var middle := card.size * Vector2(0.5, 0.36)
    for k in count:
        var x := middle.x + (k - (count - 1) * 0.5) * 210.0
        card.draw_circle(Vector2(x, middle.y), 90.0, StartStyle.PLAYER_COLOURS[k])
        card.draw_string(
            font,
            Vector2(x - 40.0, middle.y + 45.0),
            str(k + 1),
            HORIZONTAL_ALIGNMENT_CENTER,
            80.0,
            120,
            StartStyle.INK
        )
    var lines := (
        [tr("One player"), tr("A voyage: new or go on")]
        if count == 1
        else [tr("Two players"), tr("A race or a mission together")]
    )
    card.draw_string(
        font,
        Vector2(0.0, card.size.y - 130.0),
        Languages.directed(lines[0]),
        HORIZONTAL_ALIGNMENT_CENTER,
        card.size.x,
        _fitting(font, lines[0], 48, card.size.x - 48.0),
        StartStyle.INK
    )
    card.draw_string(
        font,
        Vector2(0.0, card.size.y - 60.0),
        Languages.directed(lines[1]),
        HORIZONTAL_ALIGNMENT_CENTER,
        card.size.x,
        _fitting(font, lines[1], 32, card.size.x - 48.0),
        Color(StartStyle.INK, 0.7)
    )


## The size of a font at which a text fits the width (at most the size given;
## the texts of some languages are longer than the English).
static func _fitting(font: Font, text: String, size: int, width: float) -> int:
    while size > 18 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
        size -= 1
    return size


# --- One player: the voyages -----------------------------------------------------------


func _show_voyages() -> void:
    last_players = 1
    _new_page(_show_players)
    _shown = _show_voyages
    _page.add_child(_list)
    _page_back(_show_players)
    _fill_list()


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
        card.pressed.connect(_play_alone.bind(_sessions[k]))
        row.add_child(card)
        var change := StartStyle.button("", "pencil", Vector2(96, 96))
        change.tooltip_text = tr("Change the dolphin")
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


## A card of a session: the name with ♀ or ♂; below, the level and when swum last.
func _session_card(session: Session) -> Button:
    var card := StartStyle.button("", "", Vector2(660, 96))
    card.draw.connect(_draw_card.bind(card, session))
    return card


## (A voyage of two from before the two players' own game shows both names;
## only the first swims it now.)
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
    var about := Grammar.format(
        tr("Level {level} · {day}. {month}. {year}"),
        {"level": level, "day": date["day"], "month": date["month"], "year": date["year"]}
    )
    card.draw_string(
        font,
        Vector2(30.0, 84.0),
        Languages.directed(about),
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


## A voyage is one player's: the first dolphin swims (a second one of an old
## voyage of two waits, kept as it was).
func _play_alone(session: Session) -> void:
    session.swim(1)
    _play(session)


func _play(session: Session) -> void:
    Session.current = session
    Grammar.females.clear()
    session.save()
    # The sea takes a while to build: a dolphin swims over the screen meanwhile.
    var region := (
        str(session.game.get("region", ""))
        if session.two_players
        else Journey.region_of(session.world)
    )
    # The first time in this voyage, it tells the story of the pods.
    var is_new := not session.two_players and session.world.is_empty()
    LoadingCover.open(get_tree(), tr("Diving in..."), region, is_new)
    await get_tree().process_frame
    await get_tree().process_frame
    LoadingCover.go_to(get_tree(), SEA)


## A new voyage: one player makes a dolphin.
func _new_session() -> void:
    _home.visible = false
    _maker = DolphinMaker.new()
    _maker.make_alone()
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
    if _pair != null and last_players == 2:
        _show_pair()
    else:
        _fill_list()


# --- Two players: their own game -------------------------------------------------------


## The two players' dolphins (changed with the pencil), and their game: a
## race, or a mission together.
func _show_pair() -> void:
    last_players = 2
    _new_page(_show_players)
    _shown = _show_pair
    _pair = Session.pair()
    _pair.game = {}
    _preview(_pair)
    _page_heading(tr("Two players: what do you play?"))
    var first: Button = null
    var y := LIST.position.y + 100.0
    for kind: String in [TwoPlayerGame.RACE, TwoPlayerGame.MISSION]:
        var race := kind == TwoPlayerGame.RACE
        var card := StartStyle.button(
            tr("A race") if race else tr("A mission together"),
            "play" if race else "plus",
            Vector2(760, 150)
        )
        card.position = Vector2(LIST.position.x, y)
        card.pressed.connect(_choose_region.bind(kind))
        _page.add_child(card)
        var about := Label.new()
        about.text = (
            tr("Through the rings: who is first?")
            if race
            else tr("Choose a mission and do it together.")
        )
        about.add_theme_font_size_override("font_size", 30)
        about.position = Vector2(LIST.position.x + 20.0, y + 156.0)
        _page.add_child(about)
        y += 250.0
        if first == null:
            first = card
    var change := StartStyle.button(tr("Change the dolphins"), "pencil", Vector2(760, 100))
    change.position = Vector2(LIST.position.x, y)
    change.pressed.connect(_change_pair)
    _page.add_child(change)
    _page_back(_show_players)
    first.grab_focus.call_deferred()


func _change_pair() -> void:
    _home.visible = false
    _maker = DolphinMaker.new()
    _maker.edit(_pair.players)
    add_child(_maker)
    _maker.finished.connect(_pair_changed)
    _maker.cancelled.connect(_unmade)


func _pair_changed(players: Array[Dictionary]) -> void:
    _pair.change_players(players)
    _pair.save()
    _unmade()


## Where: the regions of the sea, as big buttons in two columns.
func _choose_region(kind: String) -> void:
    _new_page(_show_pair)
    _shown = _choose_region.bind(kind)
    _pair.game = {"kind": kind}
    _page_heading(
        tr("Where do you race?") if kind == TwoPlayerGame.RACE else tr("Where is the mission?")
    )
    var first: Button = null
    var ids := Regions.ids()
    # The home waters first.
    var order := PackedStringArray([Regions.HOME])
    for id in ids:
        if id != Regions.HOME:
            order.append(id)
    for k in order.size():
        var button := StartStyle.button(tr(Regions.data(order[k]).title), "", Vector2(440, 100))
        button.position = LIST.position + Vector2(460.0 * (k % 2), 100.0 + 120.0 * (k / 2))
        button.pressed.connect(_region_chosen.bind(order[k]))
        _page.add_child(button)
        if first == null:
            first = button
    _page_back(_show_pair)
    first.grab_focus.call_deferred()


func _region_chosen(region: String) -> void:
    _pair.game["region"] = region
    if str(_pair.game["kind"]) == TwoPlayerGame.RACE:
        _play(_pair)
    else:
        _choose_mission(region)


## Which mission: those two players can play in the region (TwoPlayerGame.
## missions_of), the story ones first (a gold dot), in a list that scrolls.
func _choose_mission(region: String) -> void:
    _new_page(_choose_region.bind(TwoPlayerGame.MISSION))
    _shown = _choose_mission.bind(region)
    _page_heading(
        Grammar.format(tr("A mission in {region}"), {"region": tr(Regions.data(region).title)})
    )
    var scroll := ScrollContainer.new()
    scroll.position = LIST.position + Vector2(0.0, 90.0)
    scroll.size = Vector2(LIST.size.x, 640.0)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    _page.add_child(scroll)
    var rows := VBoxContainer.new()
    rows.add_theme_constant_override("separation", 14)
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(rows)
    var first: Button = null
    # The titles speak to both, as they will in the game.
    var before := Session.current
    Session.current = _pair
    for mission in TwoPlayerGame.missions_of(region, MissionRunner.load_catalog()):
        var button := StartStyle.button(tr(mission.title), "", Vector2(LIST.size.x - 40.0, 90))
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.clip_text = true
        button.set_meta("story", mission.story)
        button.draw.connect(_draw_mission_dot.bind(button))
        button.pressed.connect(_mission_chosen.bind(mission.id))
        rows.add_child(button)
        if first == null:
            first = button
    Session.current = before
    var back := _page_back(_choose_region.bind(TwoPlayerGame.MISSION))
    (first if first != null else back).grab_focus.call_deferred()


## A gold dot on a story mission's button, a white one on an errand's.
func _draw_mission_dot(button: Button) -> void:
    var colour := StartStyle.GOLD if button.get_meta("story", false) else Color.WHITE
    var at := Vector2(button.size.x - 40.0, button.size.y * 0.5)
    button.draw_circle(at, 16.0, StartStyle.INK)
    button.draw_circle(at, 12.0, colour)


func _mission_chosen(mission_id: String) -> void:
    _pair.game["mission"] = mission_id
    _play(_pair)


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
        names = Grammar.format(
            tr("{first} and {second}"), {"first": session.name_of(0), "second": session.name_of(1)}
        )
    var question := Label.new()
    question.text = Grammar.format(
        tr("Delete the voyage of {names}?\nIt cannot be brought back."), {"names": names}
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
    if _ask != null:
        _ask.queue_free()
        _ask = null


# --- The language ----------------------------------------------------------------------


## The globe in the upper right corner, the language's name under it.
func _build_globe() -> void:
    _globe = StartStyle.button("", "globe", Vector2(124, 124))
    _globe.position = Vector2(1920 - 70 - 124, 36)
    _globe.pressed.connect(_ask_language)
    _home.add_child(_globe)
    _language_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
    _language_name.add_theme_font_size_override("font_size", 24)
    _language_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _language_name.position = Vector2(_globe.position.x - 100.0, _globe.position.y + 128.0)
    _language_name.size = Vector2(124 + 200, 36)
    _home.add_child(_language_name)
    _language_name.text = Languages.NAMES[Languages.current()]


## The languages, each written in its own, three to a row; the one spoken now
## has a gold dot.
func _ask_language() -> void:
    var rows := _open_ask(Rect2(250, 120, 1420, 840))
    var globe := Control.new()
    globe.custom_minimum_size = Vector2(0, 110)
    globe.draw.connect(
        func() -> void:
            StartStyle.draw_symbol(
                globe, "globe", Vector2(globe.size.x * 0.5, 55.0), 46.0, StartStyle.FOAM
            )
    )
    rows.add_child(globe)
    var grid := GridContainer.new()
    grid.columns = 3
    grid.add_theme_constant_override("h_separation", 24)
    grid.add_theme_constant_override("v_separation", 20)
    grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    rows.add_child(grid)
    var now := Languages.current()
    var focused: Button = null
    for locale: String in Languages.NAMES:
        var own_name: String = Languages.NAMES[locale]
        var button := StartStyle.button(own_name, "", Vector2(440, 96))
        # Every name in its own language, whatever the language now.
        button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
        # A long name ("Bosanski / Hrvatski / Srpski") smaller, to fit.
        var width := ThemeDB.fallback_font.get_string_size(own_name, 0, -1, StartStyle.TEXT_SIZE).x
        if width > 440.0 - 64.0:
            button.add_theme_font_size_override(
                "font_size", floori(StartStyle.TEXT_SIZE * (440.0 - 64.0) / width)
            )
        if locale == now:
            button.set_meta("story", true)
            button.draw.connect(_draw_mission_dot.bind(button))
            focused = button
        button.pressed.connect(_language_chosen.bind(locale))
        grid.add_child(button)
    focused.grab_focus.call_deferred()


func _language_chosen(locale: String) -> void:
    Languages.choose(locale)
    _close_ask()
    _retranslate()


## Build the screen again in the language chosen.
func _retranslate() -> void:
    _title.text = tr("Be a Dolphin")
    _quit.text = tr("Quit")
    _language_name.text = Languages.NAMES[Languages.current()]
    if _shown.is_valid():
        _shown.call()
    _globe.grab_focus.call_deferred()
