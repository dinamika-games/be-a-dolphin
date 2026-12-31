extends "res://dev/rules/rule_test.gd"

## The pod at night, the currents and the boosts:
##
## * PodSleep: at bedtime the pod's plain dolphins sleep in the bay by their
##   home (no longer escorting Mira); by the sleeping pod Luna asks once a
##   night; "Sleep till morning" brings the morning of the next day, fed and
##   healthy, wakes the pod and suggests a break on a card that waits for a
##   superman; "Swim on" is not asked again that night, but the next.
## * Currents: every region has lanes far from the coasts and the places of
##   the missions, apart; one carries a dolphin swimming along it, hardly one
##   swimming against it; riding one is noticed and counted.
## * Boosts: every region has them, away from the places; one taken makes
##   Mira swifter (or her sonar reach far), ends after its time, comes back,
##   and is saved.
## In the fast tier (`quick`), without the other creatures and the fish, and
## the break card is waited for in longer steps.
## Run with `godot --headless --path . --script dev/rules/test_night_and_boosts.gd`.

const DT := 1.0 / 15.0
const REGIONS := ["losinj", "istria", "kornati", "sibenik", "vis", "dubrovnik", "korcula"]


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_sleep(data)
    _check_swim_on(data)
    for id: String in REGIONS:
        _check_laid(load("res://data/regions/%s/region.tres" % id))
    _check_current_carries(data)
    _check_boosts(data)
    if failures == 0:
        print("PASS test_night_and_boosts")
    finish()


func _check_sleep(data: RegionData) -> void:
    var world := _world(data)
    world.weather.clock = 0.9
    world.weather.day = 2
    world.hunger.full = 0.3
    world.care.health = 1.0
    world.step(DT, 0, 0.0, false)
    _check(world.pod_sleep.sleeping, "the pod does not sleep at night")
    var sleepers := PodSleep.sleepers(world)
    _check(not sleepers.is_empty(), "Lošinj's pod has nobody to sleep")
    for dolphin in sleepers:
        _check(dolphin.has_meta(PodSleep.ASLEEP), "a dolphin of the pod stays awake")
        _check(dolphin.goal.distance_to(world.pod_sleep.bay) < 40.0, "a sleeper swims elsewhere")
    # Asleep, nobody escorts her, however glad and famous she is.
    world.reputation.points = 1000
    world.swimmer.position = world.pod_sleep.bay
    for dolphin in sleepers:
        dolphin.position = world.pod_sleep.bay + Vector2(3.0, 0.0)
    world.step(DT, 0, 0.0, false)
    for dolphin in sleepers:
        _check(dolphin.mode != Creature.Mode.FOLLOW, "a sleeping dolphin escorts Mira")
    _check(world.conversation != null, "Luna did not ask Mira to sleep by the pod")
    if world.conversation == null:
        return
    _check(world.conversation.purpose == "sleep", "the question is not whether to sleep")
    _answer(world, 1)
    _check(world.weather.day == 3, "sleeping did not bring the next day (%d)" % world.weather.day)
    _check(world.weather.is_day(), "sleeping did not bring the morning")
    _check(world.hunger.full > 0.99, "Mira did not wake fed")
    _check(is_equal_approx(world.care.health, Care.HEALTH), "Mira did not wake healthy")
    _check(int(world.counters.get("nights", 0)) == 1, "the night was not counted")
    world.step(DT, 0, 0.0, false)
    _check(not world.pod_sleep.sleeping, "the pod sleeps on in the morning")
    _check(
        world.conversation != null and world.conversation.purpose == "break",
        "no break was suggested after the night"
    )
    # The break waits however long the players rest.
    var step := 0.5 if quick else DT
    for k in roundi(2000 * DT / step):
        world.step(step, 0, 0.0, false)
    _check(
        world.conversation != null and world.conversation.purpose == "break",
        "the break card went away by itself"
    )
    world.step(DT, 1, 0.0, false)
    _check(world.conversation == null, "a superman did not swim on from the break")


func _check_swim_on(data: RegionData) -> void:
    var world := _world(data)
    world.weather.clock = 0.9
    world.step(DT, 0, 0.0, false)
    world.swimmer.position = world.pod_sleep.bay
    world.step(DT, 0, 0.0, false)
    _check(world.conversation != null, "Luna did not ask (swim on)")
    if world.conversation == null:
        return
    _answer(world, 0)
    _check(world.weather.clock > 0.85, "swimming on brought the morning")
    for k in 30:
        world.step(DT, 0, 0.0, false)
    _check(world.conversation == null, "Luna asked twice in one night")
    # The next night she asks again.
    world.weather.clock = 0.9
    world.weather.day += 1
    # (Asked in one step, the question opens in the next.)
    world.step(DT, 0, 0.0, false)
    world.step(DT, 0, 0.0, false)
    _check(world.conversation != null, "Luna did not ask the next night")


## Answers the conversation under way (0 left, 1 right) by banking and a stroke.
func _answer(world: World, answer: int) -> void:
    for k in 600:
        if world.conversation == null:
            return
        var stroke := 1 if k % 20 == 19 else 0
        world.step(DT, stroke, -1.0 if answer == 0 else 1.0, false)
        if world.conversation != null and world.conversation.purpose == "break":
            return


func _check_laid(data: RegionData) -> void:
    var world := _world(data)
    var lanes := world.currents.lanes
    _check(lanes.size() >= 3, "%s has only %d currents" % [data.id, lanes.size()])
    for lane in lanes:
        for point in lane:
            _check(
                world.region.distance(point) >= Currents.FROM_COAST - 1.0,
                "a current of %s comes near a coast" % data.id
            )
            for place: String in world.region.places:
                _check(
                    world.region.place(place).distance_to(point) >= Currents.FROM_PLACES - 1.0,
                    "a current of %s runs over the place %s" % [data.id, place]
                )
    var spots := world.boosts.spots
    _check(spots.size() >= 6, "%s has only %d boosts" % [data.id, spots.size()])
    for spot in spots:
        var at: Vector2 = spot["at"]
        _check(world.region.distance(at) > 10.0, "a boost of %s lies ashore" % data.id)
        for place: String in world.region.places:
            _check(
                world.region.place(place).distance_to(at) >= Boosts.FROM_PLACES - 1.0,
                "a boost of %s lies on the place %s" % [data.id, place]
            )


func _check_current_carries(data: RegionData) -> void:
    var world := _world(data)
    var lane := world.currents.lanes[0]
    var middle := lane[lane.size() / 2]
    var flow := (lane[lane.size() / 2 + 1] - middle).normalized()
    var along := world.currents.push(middle, flow)
    var against := world.currents.push(middle, -flow)
    _check(along.dot(flow) > Currents.FLOW * 0.8, "a current does not carry along (%s)" % along)
    _check(against.length() < Currents.FLOW * 0.2, "a current pushes hard against (%s)" % against)
    _check(
        world.currents.push(middle + flow.orthogonal() * 40.0, flow) == Vector2.ZERO,
        "a current pushes outside its lane"
    )
    # Mira gliding along it goes farther than gliding in still water, and
    # her coming into it is noticed.
    var carried := _glide(world, middle - flow * 40.0, flow)
    var still := _glide(_world(data), middle + flow.orthogonal() * 80.0, flow)
    _check(
        carried[0] > still[0] + 20.0,
        "the current did not carry Mira (%.0f m, %.0f m)" % [carried[0], still[0]]
    )
    _check(carried[1] == 1, "coming into a current was noticed %d times" % carried[1])
    _check(still[1] == 0, "a current was noticed in still water")


## How far Mira glides in 10 s from `at` along `way` after one superman, and
## how often she came into a current.
func _glide(world: World, at: Vector2, way: Vector2) -> Array:
    world.swimmer.position = at
    world.swimmer.heading = atan2(way.x, way.y)
    var start := world.swimmer.position
    var noticed := 0
    for k in 151:
        world.step(DT, 1 if k == 0 else 0, 0.0, false)
        noticed += _count(world.take_events(), "current")
    return [world.swimmer.position.distance_to(start), noticed]


func _check_boosts(data: RegionData) -> void:
    var world := _world(data)
    var swift: Dictionary = {}
    for spot in world.boosts.spots:
        if spot["kind"] == "swift":
            swift = spot
            break
    _check(not swift.is_empty(), "Lošinj has no swift boost")
    if swift.is_empty():
        return
    var before := world.swimmer.speed_scale
    world.swimmer.position = swift["at"]
    world.step(DT, 0, 0.0, false)
    _check(world.boosts.has("swift"), "swimming through a swift boost did not take it")
    _check(_count(world.take_events(), "boost") == 1, "taking a boost was not noticed")
    _check(world.swimmer.speed_scale > before * 1.1, "the swift boost did not make Mira faster")
    _check(not Boosts.is_there(swift), "a boost taken still floats there")
    var saved := world.to_dict()
    var loaded := _world(data)
    loaded.from_dict(saved)
    _check(loaded.boosts.has("swift"), "the boost on was not saved")
    world.swimmer.position += Vector2(300.0, 300.0)
    var seconds := 0.0
    while world.boosts.has("swift") and seconds < Boosts.LONGEST + 5.0:
        world.boosts.step(world, 1.0)
        world.time += 1.0
        seconds += 1.0
    _check(absf(seconds - Boosts.SECONDS) < 2.0, "the swift boost lasted %.0f s" % seconds)
    world.apply_body()
    _check(is_equal_approx(world.swimmer.speed_scale, before), "Mira stayed swift")
    world.time += Boosts.BACK
    world.boosts.step(world, DT)
    _check(Boosts.is_there(swift), "a boost taken did not come back")
    world.boosts.active["sonar"] = 10.0
    _check(
        world.boosts.seen_from(Secrets.SEEN) >= Boosts.SONAR_SEEN,
        "the sonar boost does not reach far"
    )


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
    world.weather.clock = Weather.MORNING
    quieten(world, PodSleep.sleepers(world))
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
