extends SceneTree

## The three pods: their members swim around their homes, their missions open
## by standing and in order, they reward the standing of their pod, the
## gathering makes peace, and the standing is saved: run with
## `godot --headless --path . --script dev/rules/test_pods.gd`.

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    var pods := world.pods

    for pod: String in data.pod_homes:
        var group: Array = pods.members.get(pod, [])
        _check(group.size() == data.pod_members, "%s has %d members" % [pod, group.size()])
        var home := world.region.place(data.pod_homes[pod])
        for member: Creature in group:
            _check(member.pod == pod, "a member of %s is of %s" % [pod, member.pod])
            _check(member.home.distance_to(home) < 80.0, "a member of %s lives far from home" % pod)
    _check(world.character("vela").pod == "cliff", "Vela is not of the cliff pod")
    _check(world.character("grom").leads, "Grom does not lead")

    # Every story is told and the reputation is high: only the pods' gates count.
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    world.update_reputation_ceiling()
    world.reputation.points = Reputation.STARTS[12]
    var step := world.reputation.step()
    _check(world.runner.offer_from("vela", step) == null, "Vela offers before the intro")
    var intro := world.runner.offer_from("nona", step)
    _check(intro != null and intro.id == "three_pods", "Nona does not offer the intro first")
    _check(pods.step("cliff") == 1 and pods.step("island", 7) == 7, "the steps start wrong")

    # The chain of the cliff pod, in order, each gated by the standing.
    _finish(world, "three_pods")
    _check(pods.step("cliff") == 2, "the intro does not make Mira Known to the cliff pod")
    var second := world.runner.offer_from("vela", step)
    _check(second != null and second.id == "fish_for_the_old_ones", "Vela does not offer next")
    _finish(world, "fish_for_the_old_ones")
    var third := world.runner.offer_from("vela", step)
    _check(third != null and third.id == "ruza_among_the_far_ones", "Vela does not offer third")
    _check(
        (
            world.runner.offer_from("vela", step) == null
            or world.runner.offer_from("vela", step).pod != "all"
        ),
        "the gathering opens before the far pod trusts Mira"
    )

    var events: Array[Dictionary] = []
    for id: String in [
        "ruza_among_the_far_ones", "out_past_susak", "the_far_calves", "the_net_that_took_mali"
    ]:
        _finish(world, id)
    events.append_array(world.take_events())
    _check(pods.all_at_least(4), "the chains do not make both pods trust Mira: %s" % pods.points)
    _check(
        events.any(func(e: Dictionary) -> bool: return e["kind"] == "standing_step"),
        "no standing_step event"
    )

    var gathering := world.runner.offer_from("vela", step)
    _check(
        gathering != null and gathering.id == "the_great_gathering", "the gathering does not open"
    )
    var far_home := world.region.place(data.pod_homes["far"])
    var moved_before := _away(pods.members["far"], far_home)
    _finish(world, "the_great_gathering")
    _check(pods.at_peace, "no peace after the gathering")
    _check(
        world.take_events().any(func(e: Dictionary) -> bool: return e["kind"] == "peace"),
        "no peace event"
    )
    _check(
        _away(pods.members["far"], far_home) > moved_before,
        "nobody of the far pod visits after the peace"
    )

    # Saved and loaded.
    var saved := JSON.parse_string(JSON.stringify(world.to_dict())) as Dictionary
    var loaded := World.new(data, MissionRunner.load_catalog(), 6)
    loaded.from_dict(saved)
    _check(loaded.pods.points == pods.points, "the standing is not saved: %s" % loaded.pods.points)
    _check(loaded.pods.at_peace, "the peace is not saved")
    _check(_away(loaded.pods.members["far"], far_home) > 0, "the visits are not restored")

    print("pods: %d failures" % failures)
    quit(1 if failures > 0 else 0)


func _finish(world: World, id: String) -> void:
    for mission in world.runner.catalog:
        if mission.id == id:
            world.pods.reward(world, mission)
            world.runner.done[id] = 1
            return
    _check(false, "no mission %s" % id)


func _away(group: Array, home: Vector2) -> int:
    var result := 0
    for member: Creature in group:
        if member.home.distance_to(home) > 200.0:
            result += 1
    return result


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
