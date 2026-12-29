class_name HudGame
extends RefCounted

## The parts of the HUD (Hud) for two players' own game (TwoPlayerGame): by
## the portrait, the two names and the game instead of the level and the
## reputation (there are none); in a race, the countdown, each player's rings
## in the player's colour, the wins, and the result; after a mission
## together, a word that they did it. Children: the result praises both.

## Where the race's lines and the result go.
const SCORE := Vector2(190.0, 58.0)
const RESULT := Rect2(560.0, 330.0, 800.0, 260.0)


## The names of the two and their game, where the level and reputation would be.
static func draw_header(hud: Hud, world: World) -> void:
    var game := world.game
    var names := Talk.names()
    var at := SCORE
    hud.write(at, str(names["mira"]), 30, StartStyle.PLAYER_COLOURS[0])
    var width := ThemeDB.fallback_font.get_string_size(str(names["mira"]), 0, -1, 30).x
    # TRANSLATORS: between the names of the two players ("Mira and Niko")
    var and_text := hud.tr("and")
    hud.write(at + Vector2(width + 12.0, 0.0), and_text, 26, Color.WHITE)
    width += 12.0 + ThemeDB.fallback_font.get_string_size(and_text, 0, -1, 26).x
    hud.write(at + Vector2(width + 12.0, 0.0), str(names["niko"]), 30, StartStyle.PLAYER_COLOURS[1])
    hud.write(at + Vector2(0.0, 40.0), game.title(world), 26, Hud.GOLD, 520.0)
    if game.kind != TwoPlayerGame.RACE:
        if game.phase == TwoPlayerGame.Phase.DONE:
            hud.write(at + Vector2(0.0, 76.0), hud.tr("Done together!"), 26, Hud.GOLD)
        return
    # The wins so far, and each one's rings.
    hud.write(
        at + Vector2(0.0, 76.0),
        Grammar.format(
            hud.tr("Wins: {first} : {second}"), {"first": game.wins[0], "second": game.wins[1]}
        ),
        24,
        Color.WHITE
    )
    if game.courses.is_empty():
        return
    var rings := game.courses[game.course].size() - 1
    for k in world.dolphins().size():
        var through := mini(game.next[k] - 1, rings)
        var line := Grammar.format(
            hud.tr("{name}: ring {through} of {rings}"),
            {"name": names["mira" if k == 0 else "niko"], "through": through, "rings": rings}
        )
        if game.finished[k] >= 0.0:
            line = Grammar.format(
                hud.tr("{name}: in, {seconds} s"),
                {"name": names["mira" if k == 0 else "niko"], "seconds": "%.1f" % game.finished[k]}
            )
        hud.write(at + Vector2(0.0, 108.0 + 28.0 * k), line, 22, StartStyle.PLAYER_COLOURS[k])


## The countdown and the result of a race in the middle of the screen.
static func draw(hud: Hud, world: World) -> void:
    var game := world.game
    if game == null or game.kind != TwoPlayerGame.RACE:
        return
    if game.phase == TwoPlayerGame.Phase.READY:
        var left := ceili(TwoPlayerGame.COUNTDOWN - game.clock)
        var pulse := 1.0 - fmod(TwoPlayerGame.COUNTDOWN - game.clock, 1.0)
        hud.write(
            Vector2(0.0, 520.0),
            str(maxi(left, 1)),
            int(120 + 40 * pulse),
            Hud.GOLD,
            1920.0,
            HORIZONTAL_ALIGNMENT_CENTER
        )
        hud.write(
            Vector2(0.0, 600.0),
            hud.tr("Through the rings, in your colour!"),
            34,
            Color.WHITE,
            1920.0,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    elif game.phase == TwoPlayerGame.Phase.RACING and game.clock < 1.2:
        hud.write(
            Vector2(0.0, 540.0), hud.tr("Go!"), 140, Hud.GOLD, 1920.0, HORIZONTAL_ALIGNMENT_CENTER
        )
    elif game.phase == TwoPlayerGame.Phase.RESULT:
        _draw_result(hud, world)


static func _draw_result(hud: Hud, world: World) -> void:
    var game := world.game
    var names := Talk.names()
    hud.draw_rect(RESULT, Color(Hud.PAPER, 0.92))
    hud.draw_rect(RESULT, Hud.INK, false, 3.0)
    var heading := hud.tr("Well swum, both of you!")
    var colour := Hud.INK
    if game.winner >= 0:
        heading = Grammar.format(
            hud.tr("{name} wins!"), {"name": names["mira" if game.winner == 0 else "niko"]}
        )
        colour = (StartStyle.PLAYER_COLOURS[game.winner] as Color).darkened(0.25)
    hud.draw_string(
        ThemeDB.fallback_font,
        RESULT.position + Vector2(0.0, 70.0),
        Languages.directed(heading),
        HORIZONTAL_ALIGNMENT_CENTER,
        RESULT.size.x,
        52,
        colour
    )
    for k in world.dolphins().size():
        var time := game.finished[k]
        var line := (
            Grammar.format(
                hud.tr("{name}: {seconds} s"),
                {"name": names["mira" if k == 0 else "niko"], "seconds": "%.1f" % time}
            )
            if time >= 0.0
            else Grammar.format(
                hud.tr("{name}: still swimming, well done!"),
                {"name": names["mira" if k == 0 else "niko"]}
            )
        )
        hud.draw_string(
            ThemeDB.fallback_font,
            RESULT.position + Vector2(0.0, 130.0 + 40.0 * k),
            Languages.directed(line),
            HORIZONTAL_ALIGNMENT_CENTER,
            RESULT.size.x,
            32,
            (StartStyle.PLAYER_COLOURS[k] as Color).darkened(0.3)
        )
    hud.draw_string(
        ThemeDB.fallback_font,
        RESULT.position + Vector2(0.0, 232.0),
        hud.tr("The next race starts soon."),
        HORIZONTAL_ALIGNMENT_CENTER,
        RESULT.size.x,
        24,
        Color(Hud.INK, 0.7)
    )


## In a race, the second player's arrow to their next ring, on the lower half
## of the screen (SplitScreen), in their colour; a ring over it when in sight.
static func draw_partner_arrow(overlay: Control, sea: Sea) -> void:
    var world := sea.world
    if world.game == null or sea.split == null or world.conversation != null:
        return
    var swimmer := sea.split.partner.swimmer
    var target := world.game.target(world, swimmer)
    if target == Vector2.INF:
        return
    var colour: Color = StartStyle.PLAYER_COLOURS[1]
    var camera := sea.split.camera
    var point := Vector3(target.x, 0.5, -target.y)
    var half := overlay.get_viewport_rect().size * Vector2(1.0, 0.5)
    if not camera.is_position_behind(point):
        var screen := sea.split.to_screen(point)
        if Rect2(80.0, half.y + 60.0, half.x - 160.0, half.y - 120.0).has_point(screen):
            overlay.draw_arc(screen, 26.0, 0.0, TAU, 24, colour, 4.0)
            return
    var at := sea.split.to_screen(Vector3(swimmer.position.x, 0.0, -swimmer.position.y))
    var forward := -camera.global_transform.basis.z
    var to := target - swimmer.position
    var a := atan2(to.x, to.y) - atan2(forward.x, -forward.z)
    var dir := Vector2(sin(a), -cos(a))
    var tip := at + dir * 150.0
    var side := Vector2(-dir.y, dir.x)
    var arrow := PackedVector2Array(
        [tip + dir * 30.0, tip - dir * 10.0 + side * 20.0, tip - dir * 10.0 - side * 20.0]
    )
    overlay.draw_colored_polygon(arrow, colour)
    arrow.append(arrow[0])
    overlay.draw_polyline(arrow, Color.WHITE, 3.0)
