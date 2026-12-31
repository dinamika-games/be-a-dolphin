extends "res://dev/rules/rule_test.gd"

## The busier crowd (Traffic, TODO.md item 5): every region has bathers,
## kayaks, divers and boats, each at sea and each route reached by water;
## by day the bathers, kayaks and motor boats are out and the lampare in; at
## night the lampare and the night divers are out and the bathers home; a
## shark sends the bathers near it out of the water for a while; nobody of
## the traffic is a character or offers anything.
## In the fast tier (`quick`), only every ninth boat goes round its route.
## Run with `godot --headless --path . --script dev/rules/test_traffic.gd`.

const DT := 1.0 / 15.0
const REGIONS := ["losinj", "istria", "kornati", "sibenik", "korcula", "vis", "dubrovnik"]

## region id -> World (_laid_world).
var _worlds := {}


func _initialize() -> void:
    _check_laid()
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_hours(data)
    _check_shark(data)
    _check_routes()
    if failures == 0:
        print("PASS test_traffic")
    finish()


func _check_laid() -> void:
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var world := _laid_world(data)
        var kinds := {}
        for member in world.traffic.members:
            var creature: Creature = member["creature"]
            kinds[creature.kind] = int(kinds.get(creature.kind, 0)) + 1
            _check(
                not world.region.is_land(creature.position),
                "%s: %s on land" % [id, creature.get_meta("traffic")]
            )
            _check(not world.characters.has(creature.id), "%s: a character in the traffic" % id)
            for k in creature.route.size():
                var a := creature.route[k]
                var b := creature.route[(k + 1) % creature.route.size()]
                _check(
                    world.region.reaches(a, b),
                    "%s: %s's route is cut off" % [id, creature.get_meta("traffic")]
                )
        _check(kinds.get("bather", 0) > 0, "%s has no bathers" % id)
        _check(kinds.get("diver", 0) > 0, "%s has no divers" % id)
        print("%s: %s" % [id, kinds])


## The world of a region as it is laid, made once.
func _laid_world(data: RegionData) -> World:
    if not _worlds.has(data.id):
        _worlds[data.id] = World.new(data, MissionRunner.load_catalog(), 1)
    return _worlds[data.id]


func _check_hours(data: RegionData) -> void:
    var world := _world(data)
    world.weather.clock = 0.5
    world.traffic.update(world)
    var day := _present(world)
    _check(int(day.get("bather", 0)) > 0, "no bathers by day")
    _check(int(day.get("kayak", 0)) > 0, "no kayaks by day")
    _check(int(day.get("traffic_lampara", 0)) == 0, "lampare out by day")
    world.weather.clock = 0.85
    world.traffic.update(world)
    var night := _present(world)
    _check(int(night.get("bather", 0)) == 0, "bathers out at night")
    _check(int(night.get("traffic_lampara", 0)) > 0, "no lampare at night")
    _check(int(night.get("diver", 0)) > 0, "no night divers")
    world.weather.clock = 0.1
    world.traffic.update(world)
    _check(int(_present(world).get("traffic_lampara", 0)) > 0, "the lampare went home before dawn")
    # Stepping the world keeps them so.
    world.weather.clock = 0.5
    for k in 30:
        world.step(DT, 0, 0.0, false)
    _check(int(_present(world).get("bather", 0)) > 0, "the world took the bathers out by day")


func _check_shark(data: RegionData) -> void:
    var world := _world(data)
    world.weather.clock = 0.5
    world.traffic.update(world)
    var bather: Creature = null
    for member in world.traffic.members:
        if (member["creature"] as Creature).kind == "bather":
            bather = member["creature"]
            break
    world.take_events()
    world.event("shark", {"at": bather.position + Vector2(50.0, 0.0)})
    _check(_count(world.take_events(), "bathers_leave") == 1, "a shark sent nobody out")
    _check(not bather.present, "the bather stayed in with a shark near")
    world.traffic.update(world)
    _check(not bather.present, "the bather came back at once")
    world.time += Traffic.SCARED_FOR + 1.0
    world.traffic.update(world)
    _check(bather.present, "the bather never came back")


## Every boat and kayak of the traffic, in the sea all the time, goes round
## its route and never sticks on a coast: it sails at least 30 m in every
## 180 s (as test_boats asks), and comes round in the time its route takes
## at its speed, and half again (only the traffic is moved: quick).
func _check_routes() -> void:
    var boats := 0
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var world := _laid_world(data)
        for member in world.traffic.members:
            var creature: Creature = member["creature"]
            if creature.route.size() < 2:
                continue
            boats += 1
            if quick and boats % 9 != 1:
                continue
            var name: String = creature.get_meta("traffic")
            var length := 0.0
            for k in creature.route.size():
                length += world.region.way_length(
                    creature.route[k], creature.route[(k + 1) % creature.route.size()]
                )
            var lasts := length / creature.cruise * 1.5 + 300.0
            var legs := 0
            var last := creature.route_next
            var t := 0.0
            var sailed := 0.0
            var window := 0.0
            var was := creature.position
            while t < lasts and legs <= creature.route.size():
                creature.step(0.25, world.region, world.rng)
                t += 0.25
                window += 0.25
                sailed += creature.position.distance_to(was)
                was = creature.position
                if window >= 180.0:
                    _check(sailed >= 30.0, "%s: %s stuck at %s" % [id, name, creature.position])
                    window = 0.0
                    sailed = 0.0
                if creature.route_next != last:
                    last = creature.route_next
                    legs += 1
            _check(
                legs > creature.route.size(),
                "%s: %s made %d legs of %d in %.0f s" % [id, name, legs, creature.route.size(), t]
            )


func _present(world: World) -> Dictionary:
    var result := {}
    for member in world.traffic.members:
        var creature: Creature = member["creature"]
        if creature.present:
            var key := creature.id if creature.id != "" else creature.kind
            result[key] = int(result.get(key, 0)) + 1
    return result


func _count(events: Array[Dictionary], kind: String) -> int:
    var result := 0
    for one in events:
        if one["kind"] == kind:
            result += 1
    return result


func _world(data: RegionData) -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
        else:
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
