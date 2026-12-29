extends SceneTree

## The camera panel never covers a dolphin (PanelPlace): it leaves a dolphin
## that comes near, picks a clear spot, and comes home once the way is clear.
## And the Hud's parts beside it never run under it or under each other
## (HudLayout), in every language.

var failures := 0


func _initialize() -> void:
    var place := PanelPlace.new()
    var none: Array[Rect2] = []
    place.step(0.1, none)
    _check(place.rect().position == PanelPlace.SPOTS[0], "the panel is not at home")

    # A dolphin under the home: the panel leaves for a clear spot and stays clear.
    var under_home: Array[Rect2] = [
        Rect2(PanelPlace.SPOTS[0] + Vector2(100, 100), Vector2(200, 120))
    ]
    for k in 60:
        place.step(1.0 / 30.0, under_home)
    _check(place.target != PanelPlace.SPOTS[0], "the panel stays over the dolphin")
    _check(not PanelPlace.covers(place.target, under_home, 0.0), "the new spot covers the dolphin")
    _check(not place.rect().intersects(under_home[0]), "the panel has not glided away")

    # Two dolphins, one under the home and one under the bottom right.
    var two: Array[Rect2] = [
        under_home[0], Rect2(PanelPlace.SPOTS[1] + Vector2(50, 50), Vector2(200, 120))
    ]
    _check(
        PanelPlace.best_spot(PanelPlace.SPOTS[0], two) == PanelPlace.SPOTS[2],
        "the panel does not take the only clear spot"
    )

    # Every spot covered: the one that hides the least.
    var everywhere: Array[Rect2] = []
    for spot in PanelPlace.SPOTS:
        everywhere.append(Rect2(spot + Vector2(10, 10), Vector2(300, 300)))
    everywhere[2] = Rect2(PanelPlace.SPOTS[2] + Vector2(10, 10), Vector2(40, 40))
    _check(
        PanelPlace.best_spot(PanelPlace.SPOTS[0], everywhere) == PanelPlace.SPOTS[2],
        "the panel does not hide the least"
    )

    # The way clear: home, but not at once.
    place.step(0.5, none)
    _check(place.target != PanelPlace.SPOTS[0], "the panel jumps home at once")
    for k in 90:
        place.step(1.0 / 30.0, none)
    _check(place.target == PanelPlace.SPOTS[0], "the panel does not come home")

    # A dolphin passing near the home without touching the panel does not move it.
    var place2 := PanelPlace.new()
    var beside: Array[Rect2] = [
        Rect2(PanelPlace.SPOTS[0] + Vector2(-PanelPlace.NEAR - 120, 0), Vector2(100, 80))
    ]
    place2.step(0.1, beside)
    _check(place2.target == PanelPlace.SPOTS[0], "the panel flees a dolphin beside it")

    _check_layout()
    _check_texts_fit()

    if failures == 0:
        print("PASS test_panel_place")
    else:
        print("FAIL test_panel_place: %d failures" % failures)
    quit(1 if failures > 0 else 0)


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
        print("  FAIL: ", message)


## The conversation sits between the header's column and the panel at home,
## with its gaps; its answer cards (with their thick frame) inside it.
func _check_layout() -> void:
    var screen := Rect2(0.0, 0.0, 1920.0, 1080.0)
    var panel := Rect2(PanelPlace.SPOTS[0], PanelPlace.SIZE)
    var column := HudLayout.STEP_COLUMN
    var talk := HudLayout.TALK
    _check(screen.encloses(talk), "the conversation leaves the screen")
    _check(talk.end.x <= panel.position.x - 12.0, "the conversation runs under the camera panel")
    _check(
        talk.position.x >= column.end.x + 12.0, "the conversation runs under the header's column"
    )
    # The bars' frame (3 pixels) and a gap before the column.
    _check(column.position.x >= HudLayout.BARS.end.x + 3.0 + 8.0, "the step label sits on its bar")
    var cards := HudLayout.answer_cards()
    _check(not cards[0].grow(4.0).intersects(cards[1].grow(4.0)), "the answer cards overlap")
    for card: Rect2 in cards:
        var framed := card.grow(4.0)
        _check(talk.position.x <= card.position.x, "an answer card leaves the conversation")
        _check(talk.end.x >= card.end.x, "an answer card leaves the conversation")
        _check(screen.encloses(framed), "an answer card leaves the screen")
        _check(not framed.grow(8.0).intersects(panel), "an answer card runs under the camera panel")
        _check(not framed.intersects(column), "an answer card runs under the header's column")


## The step label and the points kept fit their column in every language
## without growing too small to read.
func _check_texts_fit() -> void:
    var font := FontFile.new()
    font.data = (ThemeDB.fallback_font as FontFile).data
    Languages.add_fonts(font)
    var width := HudLayout.STEP_COLUMN.size.x
    for locale: String in Languages.NAMES:
        Languages.use(locale)
        for text: String in [
            Grammar.format(TranslationServer.translate("{step} of 15"), {"step": 15}),
            Grammar.format(TranslationServer.translate("+{points} kept"), {"points": 88}),
        ]:
            var size := TextFit.line(font, text, TextFit.STEP_COLUMN)
            var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
            _check(wide <= width, "%s: %s is wider than its column" % [locale, text])
            _check(size >= 14, "%s: %s is drawn too small (%d)" % [locale, text, size])
    Languages.use(Languages.SOURCE)
