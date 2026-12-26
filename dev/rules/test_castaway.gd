extends SceneTree

## A child fallen off a sailing boat, brought back by the bot, at points all
## along the route of every sailing boat of every region (Boats.fall_overboard,
## Boats._rescue). The rescue counts only when the child, towed behind Mira,
## is beside the boat's hull; the boat stops where the child fell, which may
## be by the coast, in a channel, or in a harbour. The bot of malis_rock towed
## a child to its boat and never came near enough: this plays the rule at
## every such stop in seconds, without a mission.
##
## Each start must end in a rescue within RESCUE_LONGEST; it reports how long
## each took, and, failing, where Mira, the child and the boat were.
##
## Run with `godot --headless --path . --script dev/rules/test_castaway.gd -- [--region=<id>]`.

const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 15.0
## A rescue (to the child, then back to the boat) ends within this long.
const RESCUE_LONGEST := 150.0
## The stops lie this far apart along a route, at least.
const APART := 800.0
## Mira starts this far from the child.
const MIRA_FROM := 60.0

var failures := 0
var tried := 0


func _initialize() -> void:
    var only := ""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--region="):
            only = arg.trim_prefix("--region=")
    var catalog := MissionRunner.load_catalog()
    var started := Time.get_ticks_msec()
    for region_id in Regions.ids():
        if only != "" and region_id != only:
            continue
        var data := Regions.data(region_id)
        for spec in data.characters:
            if spec.kind == "boat" and spec.id.begins_with("sailing") and spec.route.size() > 1:
                _boat(catalog, data, spec)
    print(
        (
            "%d stops, %d failed, in %.0f s"
            % [tried, failures, (Time.get_ticks_msec() - started) / 1000.0]
        )
    )
    if failures == 0:
        print("PASS test_castaway")
    quit(1 if failures > 0 else 0)


## The stops along the route of a sailing boat: its places and the points of
## its ways between them, APART from each other; with the heading there.
func _stops(region: Region, spec: CharacterData) -> Array[Array]:
    var result: Array[Array] = []
    var last := Vector2.INF
    for k in spec.route.size():
        if not region.has_place(spec.route[k]):
            continue
        var from := region.place(spec.route[k])
        var to := region.place(spec.route[(k + 1) % spec.route.size()])
        var points := PackedVector2Array([from])
        points.append_array(region.way(from, to))
        for j in range(1, points.size()):
            var a := points[j - 1]
            var b := points[j]
            var piece := a.distance_to(b)
            var parts := maxi(1, ceili(piece / APART))
            for p in parts:
                var at := a.lerp(b, float(p) / parts)
                if last == Vector2.INF or at.distance_to(last) >= APART:
                    result.append([at, (b - a).normalized()])
                    last = at
    return result


func _boat(catalog: Array[Mission], data: RegionData, spec: CharacterData) -> void:
    var probe := Region.load_region(data.id)
    for stop in _stops(probe, spec):
        tried += 1
        var world := World.new(data, catalog, 5)
        world.sharks.next = 1.0e9
        world.boats.next_rescue = 1.0e9
        # (The story done: the bot follows the shell of the next story before
        # anything else, a castaway too.)
        for mission in catalog:
            if mission.story:
                world.runner.done[mission.id] = 1
        var boat := world.character(spec.id)
        var direction: Vector2 = stop[1]
        boat.position = world.region.to_sea(stop[0], maxf(4.0, boat.length * 0.6))
        boat.heading = atan2(direction.x, direction.y)
        boat.speed = boat.cruise
        var child := world.fall_overboard(boat)
        var swimmer := world.swimmer
        swimmer.position = world.region.to_sea(child.position - direction * MIRA_FROM, 4.0)
        var bot := Bot.new("typical", "first", 5)
        var rescues := int(world.counters.get("rescues", 0))
        var time := 0.0
        var invariants := Invariants.new()
        invariants.begin(world)
        while world.boats.castaway != null and time < RESCUE_LONGEST:
            world.hunger.full = 1.0
            bot.decide(world, DT)
            world.step(DT, bot.supermans, bot.bank, bot.holding)
            time += DT
            var broken := invariants.failure(world, DT, roundi(world.time / DT))
            if broken != "":
                _fail("%s %s" % [data.id, spec.id] + ": " + broken)
                break
        var where := "%s %s at (%.0f, %.0f)" % [data.id, spec.id, stop[0].x, stop[0].y]
        if int(world.counters.get("rescues", 0)) > rescues:
            print("  %-48s rescued in %3.0f s" % [where, time])
            continue
        var held := child.has_meta("follows_mira")
        _fail(
            (
                (
                    "%s: no rescue in %.0f s (%s); Mira (%.0f, %.0f), child (%.0f, %.0f),"
                    + " boat (%.0f, %.0f) %.0f m from the child, beside within %.0f m,"
                    + " %.0f m to the coast"
                )
                % [
                    where,
                    time,
                    "towed" if held else "never held on",
                    swimmer.position.x,
                    swimmer.position.y,
                    child.position.x,
                    child.position.y,
                    boat.position.x,
                    boat.position.y,
                    boat.position.distance_to(child.position),
                    10.0 + boat.length * 0.5,
                    world.region.distance(boat.position),
                ]
            )
        )


func _fail(message: String) -> void:
    failures += 1
    print("FAIL: " + message)
