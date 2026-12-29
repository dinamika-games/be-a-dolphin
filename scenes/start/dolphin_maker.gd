class_name DolphinMaker
extends Control

## Making the dolphins of a new session (DESIGN.md, sections 8 and 13): how
## many swim (one, or two side by side; a voyage is one player's, `make_alone`,
## and the two players' game edits its pair, `edit`), and for each player their dolphin:
## its name, she or he (♀ or ♂), its body (one of the young of the pods), the
## look of its skin (light or dark, warm or cool, its cape, its speckles, its
## scars, a pink belly), the nick in its dorsal fin, or all of it by chance.
## The dolphin is shown live as it changes, turning round (DolphinStage).

## The players' dolphins are made: start the session with them.
signal finished(players: Array[Dictionary])
## Back to the sessions.
signal cancelled

## The sliders: the trait, its words at the left and at the right end.
# i18n: the words at the two ends of a slider that changes how the player's dolphin looks
const SLIDERS := [
    ["lightness", "Dark", "Light"],
    ["warmth", "Cool", "Warm"],
    ["cape", "No cape", "Dark cape"],
    ["mottle", "Smooth", "Speckled"],
    ["rakes", "No scars", "Scarred"],
    ["blush", "Grey belly", "Pink belly"],
]
const PANEL := Rect2(70.0, 150.0, 900.0, 800.0)
const STAGE := Rect2(990.0, 140.0, 880.0, 760.0)

var players: Array[Dictionary] = []
## Changing the dolphins of a saved session (`edit`) rather than making new ones.
var editing := false
## Making the one dolphin of a voyage (`make_alone`): no question how many.
var _alone := false

## Which player is being made (-1: choosing how many).
var _player := -1
var _rng := RandomNumberGenerator.new()
var _stage: DolphinStage = null
var _page := Control.new()
## The controls of the player's page, to update them when the look changes.
var _name: LineEdit = null
var _genders: Array[Button] = []
var _body_label: Label = null
var _sliders: Dictionary = {}
var _fins: Array[Button] = []
var _quiet := false


func _ready() -> void:
    set_anchors_preset(Control.PRESET_FULL_RECT)
    _rng.randomize()
    add_child(_page)
    _stage = DolphinStage.new(Vector2i(STAGE.size))
    _stage.position = STAGE.position
    add_child(_stage)
    if editing or _alone:
        _show_player(0)
    else:
        _show_count()


## Change these dolphins (of a saved session) instead of making new ones:
## the pages of the players open with their name, ♀ or ♂, body, look and nick
## (call before adding the maker to the tree; `finished` gives the changed ones).
func edit(dolphins: Array[Dictionary]) -> void:
    editing = true
    players.clear()
    for k in dolphins.size():
        var player := Session.new_player(k)
        player.merge(dolphins[k].duplicate(true), true)
        var look := DolphinLook.starting(k)
        look.merge(player["look"] as Dictionary, true)
        player["look"] = look
        players.append(player)


## Make the one dolphin of a new voyage (one player: DESIGN.md, section 10),
## without asking how many (call before adding the maker to the tree).
func make_alone() -> void:
    _alone = true
    players.clear()
    var player := Session.new_player(0)
    player["look"] = DolphinLook.starting(0)
    players.append(player)


func _unhandled_input(event: InputEvent) -> void:
    if not visible:
        return
    if event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _back()
    elif _player < 0 and event is InputEventKey and event.is_pressed():
        var key := (event as InputEventKey).keycode
        if key == KEY_1 or key == KEY_2:
            _choose_count(1 if key == KEY_1 else 2)


# --- How many ---------------------------------------------------------------------------


func _show_count() -> void:
    _player = -1
    _clear_page()
    _stage.visible = false
    _heading(tr("How many dolphins swim today?"))
    for count: int in [1, 2]:
        var card := StartStyle.button("", "", Vector2(560, 520))
        card.position = Vector2(960 - 600 + (count - 1) * 640, 260)
        card.draw.connect(_draw_count_card.bind(card, count))
        card.pressed.connect(_choose_count.bind(count))
        _page.add_child(card)
        if count == 1:
            card.grab_focus.call_deferred()
    _add_back(tr("Back"))


func _draw_count_card(card: Button, count: int) -> void:
    var font := card.get_theme_font("font")
    var middle := card.size * Vector2(0.5, 0.4)
    for k in count:
        var x := middle.x + (k - (count - 1) * 0.5) * 200.0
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
    var text := tr("One player") if count == 1 else tr("Two players, side by side")
    card.draw_string(
        font,
        Vector2(0.0, card.size.y - 70.0),
        text,
        HORIZONTAL_ALIGNMENT_CENTER,
        card.size.x,
        40,
        StartStyle.INK
    )


func _choose_count(count: int) -> void:
    while players.size() > count:
        players.pop_back()
    while players.size() < count:
        var player := Session.new_player(players.size())
        player["look"] = DolphinLook.starting(players.size())
        players.append(player)
    _show_player(0)


# --- A player's dolphin -------------------------------------------------------------------


func _show_player(index: int) -> void:
    _player = index
    _clear_page()
    _stage.visible = true
    var player := players[index]
    var colour: Color = StartStyle.PLAYER_COLOURS[index]
    if players.size() > 1:
        _heading(Grammar.format(tr("Player {number}: your dolphin"), {"number": index + 1}), colour)
    else:
        _heading(tr("Your dolphin"))
    var panel := PanelContainer.new()
    panel.position = PANEL.position
    panel.size = PANEL.size
    _page.add_child(panel)
    var rows := VBoxContainer.new()
    rows.add_theme_constant_override("separation", 8)
    panel.add_child(rows)

    # The name, and ♀ or ♂.
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    rows.add_child(row)
    _name = LineEdit.new()
    _name.text = str(player["name"])
    _name.max_length = Session.MAX_NAME
    _name.placeholder_text = Session.DEFAULT_NAMES[clampi(index, 0, 1)]
    _name.custom_minimum_size = Vector2(0, 96)
    _name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _name.select_all_on_focus = true
    _name.text_changed.connect(func(text: String) -> void: players[_player]["name"] = text)
    _name.text_submitted.connect(func(_text: String) -> void: _name.release_focus())
    row.add_child(_name)
    _genders.clear()
    for female: bool in [true, false]:
        var button := StartStyle.button("", "female" if female else "male", Vector2(110, 96))
        button.toggle_mode = true
        button.tooltip_text = tr("Female") if female else tr("Male")
        button.set_meta("colour", Color(0.85, 0.3, 0.45) if female else Color(0.2, 0.42, 0.75))
        button.pressed.connect(_set_female.bind(female))
        row.add_child(button)
        _genders.append(button)

    # The body.
    row = HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    rows.add_child(row)
    var previous := StartStyle.button("", "left", Vector2(110, 84))
    previous.pressed.connect(_next_body.bind(-1))
    row.add_child(previous)
    _body_label = _label("", 36)
    _body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_body_label)
    var next := StartStyle.button("", "right", Vector2(110, 84))
    next.pressed.connect(_next_body.bind(1))
    row.add_child(next)

    # The traits of the skin.
    _sliders.clear()
    for slider_of: Array in SLIDERS:
        rows.add_child(_slider_row(slider_of))

    # The nick in the fin.
    row = HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    rows.add_child(row)
    var fin_label := _label(tr("Fin"), 34)
    fin_label.custom_minimum_size = Vector2(110, 0)
    row.add_child(fin_label)
    _fins.clear()
    for shape in DolphinLook.NICKS.size():
        var fin := StartStyle.button("", "fin:%d" % shape, Vector2(128, 96))
        fin.toggle_mode = true
        fin.pressed.connect(_set_nick.bind(shape))
        row.add_child(fin)
        _fins.append(fin)

    var surprise := StartStyle.button(tr("Surprise me!"), "dice", Vector2(0, 88))
    surprise.pressed.connect(_surprise)
    rows.add_child(surprise)

    var last := index == players.size() - 1
    var go_text := tr("Dive in!") if last else tr("Next dolphin")
    if last and editing:
        go_text = tr("Done")
    var go := StartStyle.button(go_text, "play", Vector2(420, 110))
    go.add_theme_stylebox_override("normal", _coral_box())
    go.position = Vector2(1920 - 70 - 420, 920)
    go.pressed.connect(_done_with_player)
    _page.add_child(go)
    _add_back(tr("Back"))
    _refresh(true)
    go.grab_focus.call_deferred()


func _slider_row(slider_of: Array) -> Control:
    var trait_name: String = slider_of[0]
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 18)
    var left := _label(tr(str(slider_of[1])), 28)
    left.custom_minimum_size = Vector2(200, 0)
    left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(left)
    var slider := HSlider.new()
    var span: Vector2 = DolphinLook.RANGES[trait_name]
    slider.min_value = span.x
    slider.max_value = span.y
    slider.step = (span.y - span.x) / 100.0
    slider.custom_minimum_size = Vector2(0, 56)
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    slider.value_changed.connect(_set_trait.bind(trait_name))
    row.add_child(slider)
    var right := _label(tr(str(slider_of[2])), 28)
    right.custom_minimum_size = Vector2(200, 0)
    row.add_child(right)
    _sliders[trait_name] = slider
    return row


func _set_female(female: bool) -> void:
    players[_player]["female"] = female
    _refresh(false)


func _next_body(by: int) -> void:
    var look: Dictionary = players[_player]["look"]
    var at := DolphinLook.BODIES.find(DolphinLook.body(look))
    look["body"] = DolphinLook.BODIES[posmod(at + by, DolphinLook.BODIES.size())]
    _refresh(true)


func _set_trait(value: float, trait_name: String) -> void:
    if _quiet:
        return
    players[_player]["look"][trait_name] = value
    _refresh(false)


func _set_nick(shape: int) -> void:
    players[_player]["nick"] = shape
    _refresh(false, true)


func _surprise() -> void:
    var player := players[_player]
    player["look"] = DolphinLook.surprise(_rng)
    player["nick"] = _rng.randi_range(0, DolphinLook.NICKS.size() - 1)
    _refresh(true)


## Show the controls as the player's dolphin is, and the dolphin itself (in a
## new body if `remodel`, else only its skin; `side` on, to see its fin).
func _refresh(remodel: bool, side := false) -> void:
    var player := players[_player]
    var look: Dictionary = player["look"]
    # The texts speak to the dolphin being made, as it is (Grammar).
    Grammar.females.clear()
    for each in players:
        Grammar.females.append(bool(each["female"]))
    _quiet = true
    for trait_name: String in _sliders:
        (_sliders[trait_name] as HSlider).value = float(look.get(trait_name, 0.0))
    _quiet = false
    for k in _genders.size():
        _genders[k].button_pressed = bool(player["female"]) == (k == 0)
    for k in _fins.size():
        _fins[k].button_pressed = int(player["nick"]) == k
    _body_label.text = Grammar.format(
        tr("Dolphin {number} of {count}"),
        {
            "number": DolphinLook.BODIES.find(DolphinLook.body(look)) + 1,
            "count": DolphinLook.BODIES.size()
        }
    )
    var shown: Array[Dictionary] = [player]
    if remodel:
        _stage.show_players(shown, side)
    else:
        _stage.restyle(shown, side)


func _done_with_player() -> void:
    var player := players[_player]
    player["name"] = str(player["name"]).strip_edges()
    if player["name"] == "":
        player["name"] = Session.DEFAULT_NAMES[clampi(_player, 0, 1)]
    if _player + 1 < players.size():
        _show_player(_player + 1)
    else:
        finished.emit(players)


func _back() -> void:
    if _player > 0:
        _show_player(_player - 1)
    elif _player == 0 and not editing and not _alone:
        _show_count()
    else:
        cancelled.emit()


# --- The parts of a page -------------------------------------------------------------


func _clear_page() -> void:
    for child in _page.get_children():
        child.queue_free()


func _heading(text: String, colour := StartStyle.FOAM) -> void:
    var label := _label(text, 64)
    label.add_theme_color_override("font_color", colour)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.position = Vector2(0, 40)
    label.size = Vector2(1920, 90)
    _page.add_child(label)


func _add_back(text: String) -> void:
    var back := StartStyle.button(text, "left", Vector2(300, 110))
    # Left of the next step; the count's page has it at the left.
    back.position = Vector2(1920 - 70 - 420 - 40 - 300, 920) if _player >= 0 else Vector2(70, 920)
    back.pressed.connect(_back)
    _page.add_child(back)


func _label(text: String, size: int) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return label


func _coral_box() -> StyleBox:
    var box := StartStyle.theme().get_stylebox("normal", "SymbolButton").duplicate() as StyleBoxFlat
    box.bg_color = StartStyle.CORAL
    return box
