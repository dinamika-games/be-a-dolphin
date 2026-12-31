extends "res://dev/rules/rule_test.gd"

## Two players as a game of their own (TwoPlayerGame; DESIGN.md, section 10;
## TODO.md, item 10.1):
##
## * the pair's session keeps only its two dolphins, in a file the voyages'
##   list does not show; their game is never saved;
## * in the game nothing earns experience or reputation, nobody offers a
##   mission, no activity starts, and no journey leaves the region;
## * a race: the dolphins wait side by side through the countdown, each
##   swims through the rings in order, the first in wins, the other is cheered
##   in, the wins are counted and the next race starts on the next course;
##   every region has a course of at least three rings, all at sea;
## * a dolphin at the edge of the region (or at the start of a migration
##   route) is turned back with a text naming her and the region, never gets
##   far past the edge, and is let go well inside;
## * a mission together: every mission listed for a region starts there with
##   both dolphins, none of its steps waits for another region, and done it
##   earns nothing but the "together" at the end.
##
## Run with `godot --headless --path . --script dev/rules/test_two_players.gd -- --no-camera`.

const DT := 1.0 / 15.0
const DIRECTORY := "user://test_two_players"

## One world of a mission together in each region (a world takes some 18 s
## to make): region id -> World.
var _worlds := {}
var _catalog: Array[Mission] = []


func _initialize() -> void:
    var catalog := MissionRunner.load_catalog()
    _catalog = catalog
    _check_pair()
    _check_nothing_earned()
    _check_race(catalog)
    _check_courses()
    _check_edge()
    _check_missions(catalog)
    if failures == 0:
        print("PASS test_two_players")
    finish()


func _check_pair() -> void:
    Session.directory = DIRECTORY
    for session in Session.all():
        Session.remove(session.id)
    DirAccess.remove_absolute(
        ProjectSettings.globalize_path("%s/%s" % [DIRECTORY, Session.PAIR_FILE])
    )
    var pair := Session.pair()
    _check(pair.two_players and pair.player_count() == 2, "the pair is not two players")
    _check(pair.swimming_count() == 2, "both of the pair do not swim")
    _check(pair.name_of(0) == "Mira" and pair.name_of(1) == "Niko", "the pair's default names")
    pair.players[1]["name"] = "Lea"
    pair.game = {"kind": TwoPlayerGame.RACE, "region": "kornati"}
    pair.world = {"level": 7}
    _check(pair.save(), "the pair cannot be saved")
    _check(Session.all().is_empty(), "the pair is listed with the voyages")
    var again := Session.pair()
    _check(again.name_of(1) == "Lea", "the pair's dolphins are not kept")
    _check(again.game.is_empty() and again.world.is_empty(), "the pair's game or sea was saved")
    Session.current = again
    _check(Talk.names()["niko"] == "Lea", "the texts do not name the pair's second player")
    Session.current = null
    Session.directory = Session.DIRECTORY


func _check_nothing_earned() -> void:
    var world := _region_world("losinj")
    var partner := world.partner
    world.take_events()
    world.reward(50, 30, "Test")
    partner.experience.add(40)
    world.experience.add(40)
    world.reputation.lose(Reputation.FED_BY_POD)
    _check(world.experience.points == 0 and world.experience.level == 1, "Mira earned experience")
    _check(partner.experience.points == 0, "the partner earned experience")
    _check(world.reputation.points == 0, "the reputation moved")
    var events := world.take_events()
    _check(_count(events, "xp") + _count(events, "reputation") == 0, "a reward was told")
    _check(world.runner.closed, "the missions are offered")
    var offered := false
    for id: String in world.characters:
        offered = offered or world.runner.offer_from(id, 15) != null
    _check(not offered, "somebody offers a mission to two players")
    _check(world.activities.closed and world.activities.rings().is_empty(), "activities are open")
    # At the start of a route, no journey, though the story has opened them all
    # (one player would go: else this would show nothing).
    for mission in world.runner.catalog:
        if mission.opens_region != "":
            world.runner.done[mission.id] = 1
    var game := world.game
    var routes := 0
    for other: String in world.data.exits:
        world.swimmer.position = world.region.place(world.data.exits[other])
        world.set_meta("journey_armed", {other: true})
        _check(Journey.due(world) == "", "two players journey to %s" % other)
        world.set_meta("journey_armed", {other: true})
        world.game = null
        routes += 1 if Journey.due(world) == other else 0
        world.game = game
    _check(routes > 0, "no route is open, not even to one player")
    _fresh_runner(world)


func _check_race(catalog: Array[Mission]) -> void:
    var world := _game(catalog, {"kind": TwoPlayerGame.RACE, "region": "losinj"})
    quieten(world)
    var partner := world.join_partner()
    var game := world.game
    _check(partner.tether == INF, "the partner is carried back to Mira in a race")
    _check(not game.courses.is_empty(), "Lošinj has no race course")
    if game.courses.is_empty():
        return
    var points := game.courses[game.course]
    _check(game.phase == TwoPlayerGame.Phase.READY, "the race does not start with a countdown")
    _check(world.target() == points[1], "Mira's arrow does not point at the first ring")
    # The countdown: strokes do not move them; side by side at the start.
    var counts := 0
    var go := 0
    for k in int(TwoPlayerGame.COUNTDOWN / DT) + 2:
        world.step(DT, 1 if k % 5 == 0 else 0, 0.0, false)
        partner.step(world, DT, 1 if k % 5 == 0 else 0, 0.0, false)
        var events := world.take_events()
        counts += _count(events, "race_count")
        go += _count(events, "race_go")
        if game.phase == TwoPlayerGame.Phase.READY:
            _check(
                world.swimmer.position.distance_to(points[0]) < TwoPlayerGame.BESIDE + 4.0,
                "Mira left the start during the countdown"
            )
    _check(counts == 2 and go == 1, "the countdown said %d counts and %d go" % [counts, go])
    _check(game.phase == TwoPlayerGame.Phase.RACING, "the race did not start")
    _check(world.target() == points[1], "Mira's arrow does not point at her next ring")
    # Mira through every ring first, then the partner.
    var rings := 0
    for k in range(1, points.size()):
        world.swimmer.position = points[k]
        world.step(DT, 0, 0.0, false)
        rings += _count(world.take_events(), "race_ring")
    _check(rings == points.size() - 1, "Mira's rings counted %d" % rings)
    _check(game.finished[0] >= 0.0 and game.winner == 0, "Mira was not first in")
    _check(game.phase == TwoPlayerGame.Phase.RACING, "the race ended before the partner was in")
    _check(game.rings(world).size() == points.size() - 1, "the partner's rings are not all shown")
    var finish := 0
    var over := 0
    for k in range(1, points.size()):
        partner.swimmer.position = points[k]
        world.step(DT, 0, 0.0, false)
        var events := world.take_events()
        finish += _count(events, "race_finish")
        over += _count(events, "race_over")
    _check(finish == 1 and over == 1, "the partner in: %d finishes, %d overs" % [finish, over])
    _check(game.wins[0] == 1 and game.wins[1] == 0, "the wins are %s" % [game.wins])
    _check(game.phase == TwoPlayerGame.Phase.RESULT, "no result after the race")
    _check("wins" in world.remark_text and "Well swum" in world.remark_text, world.remark_text)
    _check(world.experience.points == 0, "the race earned experience")
    # The next race, on the next course.
    for k in int(TwoPlayerGame.RESULT / DT) + 2:
        world.step(DT, 0, 0.0, false)
    _check(game.phase == TwoPlayerGame.Phase.READY and game.races == 2, "no next race")
    _check(game.course == 1 % game.courses.size(), "the next race is on course %d" % game.course)
    # A race the partner never finishes ends a minute after the winner, kindly.
    world.step(TwoPlayerGame.COUNTDOWN + 0.1, 0, 0.0, false)
    points = game.courses[game.course]
    for k in range(1, points.size()):
        world.swimmer.position = points[k]
        world.step(DT, 0, 0.0, false)
    partner.swimmer.position = points[0]
    world.take_events()
    for k in int(TwoPlayerGame.AFTER_WINNER / 0.5) + 2:
        world.step(0.5, 0, 0.0, false)
        partner.swimmer.position = points[0]
        if game.phase != TwoPlayerGame.Phase.RACING:
            break
    _check(game.phase == TwoPlayerGame.Phase.RESULT, "the race never ends without the partner")
    _check(game.wins[0] == 2 and game.wins[1] == 0, "the second race's wins are %s" % [game.wins])


func _check_courses() -> void:
    for region in Regions.ids():
        var world := _region_world(region)
        var courses := TwoPlayerGame.race_courses(world)
        _check(not courses.is_empty(), "%s has no race course" % region)
        for points in courses:
            _check(points.size() >= 4, "a course of %s has %d rings" % [region, points.size() - 1])
            for at in points:
                _check(not world.region.is_land(at), "a ring of %s is on land" % region)
                _check(
                    TwoPlayerGame.new({"region": region}).outside(world, at) < 0.0,
                    "a ring of %s is beyond the edge of the game" % region
                )


func _check_edge() -> void:
    var regions: Array[String] = ["korcula"]
    if not quick:
        regions.append("losinj")
    for region in regions:
        var world := _region_world(region)
        # (The mission out of the way: only the edge counts.)
        var partner := world.partner
        world.runner.story = null
        world.runner.errands.clear()
        var half := world.region.half_size
        # Out towards each side of the region, swimming hard outward, where
        # the water is open to the edge.
        for side: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
            var at := _open_to_edge(world, side)
            if at == Vector2.INF:
                print("%s: no open water to the edge towards %s" % [region, side])
                continue
            world.swimmer.position = at
            world.swimmer.heading = atan2(side.x, side.y)
            world.swimmer.turn_back_to = Vector2.INF
            var told := ""
            var turned := 0
            var farthest := -INF
            for k in int(60.0 / DT):
                _step_at_the_edge(world, 1 if k % 10 == 0 else 0)
                partner.swimmer.position = world.region.place(world.data.home)
                var events := world.take_events()
                if _count(events, "turned_back") > 0:
                    turned += 1
                    told = world.remark_text
                farthest = maxf(farthest, world.game.outside(world, world.swimmer.position))
            # The minute may end in the middle of another turn: she must be let
            # go, well inside, before a turn may last no longer.
            for k in int(TwoPlayerGame.TURN_LONGEST / DT) + 1:
                if world.swimmer.turn_back_to == Vector2.INF:
                    break
                _step_at_the_edge(world, 1 if k % 10 == 0 else 0)
                partner.swimmer.position = world.region.place(world.data.home)
                farthest = maxf(farthest, world.game.outside(world, world.swimmer.position))
            _check(turned >= 1, "%s: Mira was not turned back towards %s" % [region, side])
            _check(farthest < 60.0, "%s: Mira got %.0f m past the edge" % [region, farthest])
            _check(
                "too far away from" in told and "Mira" in told and world.data.title in told,
                "%s: the text was %s" % [region, told]
            )
            _check(
                (
                    world.swimmer.turn_back_to == Vector2.INF
                    and world.game.outside(world, world.swimmer.position) < 0.0
                ),
                (
                    "%s: Mira was not let go inside (%.0f m)"
                    % [region, world.game.outside(world, world.swimmer.position)]
                )
            )
        # The partner too, with the second player's name.
        partner.swimmer.position = world.region.to_sea(Vector2(half.x * 0.97, 0.0), 10.0)
        world.step(DT, 0, 0.0, false)
        var events := world.take_events()
        var who := -1
        for event in events:
            if event["kind"] == "turned_back":
                who = int(event["who"])
        if world.game.outside(world, partner.swimmer.position) > 0.0:
            _check(who == 1, "%s: the partner was not turned back" % region)
            _check("Niko" in world.remark_text, "%s: the text was %s" % [region, world.remark_text])
            _check(partner.swimmer.turn_back_to != Vector2.INF, "the partner is not steered back")


## A step of the world; in the fast tier, of Mira and the game only: they are
## what turns her back.
func _step_at_the_edge(world: World, strokes: int) -> void:
    if not quick:
        world.step(DT, strokes, 0.0, false)
        return
    world.time += DT
    for k in strokes:
        world.swimmer.kick()
    world.swimmer.step(DT, world.caves.walls(), 0.0, false)
    world.game.step(world, DT)


func _check_missions(catalog: Array[Mission]) -> void:
    var listed := 0
    for region in Regions.ids():
        var missions := TwoPlayerGame.missions_of(region, catalog)
        _check(not missions.is_empty(), "no mission for two players in %s" % region)
        var world := _region_world(region)
        for mission in missions:
            listed += 1
            # Each on a new runner of the region's world, as the game starts it.
            _fresh_runner(world)
            TwoPlayerGame.set_the_scene(world, mission)
            world.runner.accept(mission, world)
            var runs := world.runner.runs()
            _check(
                runs.size() == 1 and runs[0].mission == mission,
                "%s: %s is not the one mission running" % [region, mission.id]
            )
            if runs.is_empty():
                continue
            _check(not runs[0].state.is_away(), "%s: %s starts elsewhere" % [region, mission.id])
            var aim := world.runner.target(world)
            _check(
                aim == Vector2.INF or world.game.outside(world, aim) < 0.0,
                "%s: %s leads beyond the edge of the game" % [region, mission.id]
            )
            # Every step of it is played here.
            for step in mission.steps:
                var away := Regions.of_step(world, step)
                _check(away == "", "%s: a step of %s waits in %s" % [region, mission.id, away])
    print("%d missions for two players" % listed)
    # Done together: nothing earned, the "together" at the end.
    var mission := TwoPlayerGame.missions_of("losinj", catalog)[0]
    var world := _region_world("losinj")
    _fresh_runner(world)
    world.game.mission_id = mission.id
    world.game.phase = TwoPlayerGame.Phase.MISSION
    TwoPlayerGame.set_the_scene(world, mission)
    world.runner.accept(mission, world)
    world.take_events()
    var run := world.runner.runs()[0]
    run.index = run.steps.size()
    world.step(DT, 0, 0.0, false)
    world.step(DT, 0, 0.0, false)
    var events := world.take_events()
    _check(_count(events, "mission_done") == 1, "the mission was not done")
    _check(_count(events, "together_done") == 1, "the mission was not done together")
    _check(_count(events, "xp") + _count(events, "reputation") == 0, "the mission earned points")
    _check(world.game.phase == TwoPlayerGame.Phase.DONE, "the game is not over")
    _check(world.experience.points == 0 and world.reputation.points == 0, "points were earned")


## The world of a mission together in a region (its first mission), with
## both dolphins, made once.
func _region_world(region: String) -> World:
    if not _worlds.has(region):
        var first := TwoPlayerGame.missions_of(region, _catalog)
        var world := _game(
            _catalog,
            {
                "kind": TwoPlayerGame.MISSION,
                "region": region,
                "mission": first[0].id if not first.is_empty() else "",
            }
        )
        world.join_partner()
        _worlds[region] = world
    return _worlds[region]


## A new runner for the world, closed as the game's, with nothing done.
func _fresh_runner(world: World) -> void:
    var runner := MissionRunner.new(_catalog)
    runner.region = world.data.id
    runner.liking = world.liking
    runner.pods = world.pods
    runner.closed = true
    world.runner = runner


## A point 40 m inside the edge of the game towards `side` from where the
## water is open (no land within 25 m) out to the region's own edge; INF if
## there is none.
func _open_to_edge(world: World, side: Vector2) -> Vector2:
    var half := world.region.half_size
    var across := Vector2(absf(side.y), absf(side.x))
    var reach := absf((half * side).dot(side))
    var inside := reach * Swimmer.EDGE - TwoPlayerGame.EDGE_IN - 40.0
    for t in range(-10, 11):
        var start := across * half * (t / 20.0) + side * inside
        var open := true
        var probe := start
        while open and absf(probe.dot(side)) < reach * 0.99:
            open = not world.region.is_land(probe) and world.region.distance(probe) > 25.0
            probe += side * 10.0
        if open and world.game.outside(world, start) < -30.0:
            return start
    return Vector2.INF


func _game(catalog: Array[Mission], chosen: Dictionary) -> World:
    var world := TwoPlayerGame.make_world(chosen, catalog, 5)
    world.begin()
    world.talk.queue.clear()
    world.conversation = null
    return world


func _count(events: Array[Dictionary], kind: String) -> int:
    var result := 0
    for one in events:
        if one["kind"] == kind:
            result += 1
    return result


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
