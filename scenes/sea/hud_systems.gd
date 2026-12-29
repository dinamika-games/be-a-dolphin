class_name HudSystems
extends RefCounted

## The parts of the HUD (Hud) for the systems of TODO.md: the pod's mood by
## the portrait, the activities (their clock, countdown and leaderboard),
## the secrets and the breath of a dive, and the job board.

## The runs of a leaderboard shown after an activity (Leaderboards.KEPT).
const KEPT_SHOWN := 5
## The offers the job board lists at most.
const JOBS_SHOWN := 5


## The pod's mood (PodMood), a small face by the portrait: a smile when it is
## glad, a frown when it is sad, nothing in between.
static func draw_pod_mood(hud: Hud, mood: PodMood) -> void:
    var face := mood.face()
    if face == 0:
        return
    var at := Hud.PORTRAIT + Vector2(62.0, 56.0)
    var colour := Color(1.0, 0.85, 0.35) if face > 0 else Color(0.6, 0.7, 0.95)
    hud.draw_circle(at, 17.0, Color(0, 0, 0, 0.45))
    hud.draw_circle(at, 14.0, colour)
    hud.draw_circle(at + Vector2(-5, -4), 2.0, Hud.INK)
    hud.draw_circle(at + Vector2(5, -4), 2.0, Hud.INK)
    var mouth := PackedVector2Array()
    for k in 9:
        var u := k / 8.0
        var x := lerpf(-6.0, 6.0, u)
        mouth.append(at + Vector2(x, 5.0 + face * (1.0 - 4.0 * (u - 0.5) * (u - 0.5)) * 3.0))
    hud.draw_polyline(mouth, Hud.INK, 2.0)


## In the map's corner, the secrets found of the region (Secrets); at a
## wreck, below, her breath (Dives), a bar beside the portrait.
static func draw_finds(hud: Hud, world: World) -> void:
    var secrets := world.secrets
    if secrets.total > 0:
        hud.write(
            Vector2(Hud.MAP.position.x + 8.0, Hud.MAP.end.y - 10.0),
            Grammar.format(
                hud.tr("Secrets {found} / {total}"),
                {"found": secrets.found_here(), "total": secrets.total}
            ),
            20,
            Color.WHITE,
            Hud.MAP.size.x
        )
    var dives := world.dives
    if dives.diving or dives.breath < 1.0:
        var bar := Rect2(Hud.PORTRAIT + Vector2(92.0, -6.0), Vector2(120.0, 12.0))
        hud.draw_rect(bar.grow(3.0), Color(0, 0, 0, 0.45))
        var low := dives.breath < 0.3
        hud.draw_rect(
            Rect2(bar.position, Vector2(bar.size.x * dives.breath, bar.size.y)),
            Color(1.0, 0.5, 0.4) if low else Color(0.6, 0.85, 1.0)
        )
        if dives.diving:
            hud.write(
                bar.position + Vector2(0, 34),
                Grammar.format(hud.tr("Finds here: {left}"), {"left": dives.left_here()}),
                18,
                Color.WHITE,
                bar.size.x,
                HORIZONTAL_ALIGNMENT_CENTER
            )


## The job board (TODO.md, item 8): under the map, every offer open now,
## the nearest first, with who gives it, for whom (Mission.group) and how far,
## so the players pick whom to work for; not while somebody talks.
static func draw_job_board(hud: Hud, world: World) -> void:
    if world.conversation != null or world.tag.running:
        return
    var offers := world.talk.open_offers(world)
    if offers.is_empty():
        return
    var at := Vector2(Hud.MAP.position.x, Hud.MAP.end.y + 110.0)
    hud.write(at, hud.tr("Work offered"), 22, Hud.GOLD, 400.0)
    for k in mini(offers.size(), JOBS_SHOWN):
        var offer: Dictionary = offers[k]
        var who := Townsfolk.title_of(str(offer["group"])) if offer["group"] != "" else ""
        match str(offer["group"]):
            Harbour.FISHERMEN:
                who = hud.tr("The fishermen")
            Harbour.SAILORS:
                who = hud.tr("The sailors")
            Rangers.ID:
                who = hud.tr("The rangers")
        var line := "%s  %d m" % [hud.tr(str(offer["title"])), int(offer["distance"])]
        if who != "":
            line = "%s: %s" % [who, line]
        var colour := Hud.GOLD if offer["story"] else Color.WHITE
        hud.write(at + Vector2(0, 30 + 28 * k), line, 20, colour, 420.0)


## The activity going on (Activities): its title, its clock and its score, at
## the top in the middle; the countdown in a start ring; after a run, its
## leaderboard (Leaderboards) for a few seconds, the new run marked.
static func draw_activity(hud: Hud, activities: Activities) -> void:
    # Under the objectives of the missions (`_draw_missions`).
    var top := Vector2(960.0 - 260.0, 230.0)
    if activities.is_running():
        var run := activities.run
        var line := Activities.shown_title(run)
        match str(run["kind"]):
            Activities.RACE:
                var course: PackedVector2Array = activities.starts[int(run["start"])]["rings"]
                line += (
                    "   %.1f s   %d / %d" % [float(run["time"]), int(run["next"]), course.size()]
                )
            Activities.HERD:
                line += "   %d s" % ceili(activities.time_left())
            Activities.FRENZY:
                line += "   %d s   %d" % [ceili(activities.time_left()), int(run["score"])]
        hud.write(top + Vector2(0, 30), line, 32, Hud.GOLD, 520.0, HORIZONTAL_ALIGNMENT_CENTER)
    elif activities.holding >= 0:
        var left := ceili(Activities.START_HOLD - activities.held)
        hud.write(
            top + Vector2(0, 30),
            str(maxi(left, 1)),
            56,
            Hud.GOLD,
            520.0,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    if activities.riding >= Activities.WAVE_LEAST:
        hud.write(
            top + Vector2(0, 70),
            Grammar.format(
                hud.tr("Wave ride {seconds} s"), {"seconds": "%.1f" % activities.riding}
            ),
            28,
            Hud.SKY,
            520.0,
            HORIZONTAL_ALIGNMENT_CENTER
        )
    if hud._board.is_empty() or hud._board_age > 8.0:
        return
    var box := Rect2(top + Vector2(60, 100), Vector2(400, 60 + 34 * KEPT_SHOWN))
    hud.draw_rect(box, Color(0.0, 0.08, 0.14, 0.7))
    var unit := (
        " s" if str(hud._board["activity"]) in [Activities.RACE, Activities.WAVE_RIDE] else ""
    )
    hud.write(
        box.position + Vector2(0, 38),
        "%s   %s%s" % [Activities.shown_title(hud._board), str(hud._board["score"]), unit],
        28,
        Hud.GOLD,
        box.size.x,
        HORIZONTAL_ALIGNMENT_CENTER
    )
    var runs: Array = hud._board["board"]
    for k in mini(runs.size(), KEPT_SHOWN):
        var one: Dictionary = runs[k]
        var mine := k + 1 == int(hud._board["place"])
        var colour := Hud.GOLD if mine else Color.WHITE
        hud.write(
            box.position + Vector2(24, 76 + 34 * k),
            "%d. %s" % [k + 1, str(one["name"])],
            24,
            colour,
            240.0
        )
        hud.write(
            box.position + Vector2(240, 76 + 34 * k),
            "%s%s" % [str(one["score"]), unit],
            24,
            colour,
            136.0,
            HORIZONTAL_ALIGNMENT_RIGHT
        )
