extends SceneTree

## The camera panel never covers a dolphin (PanelPlace): it leaves a dolphin
## that comes near, picks a clear spot, and comes home once the way is clear.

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
