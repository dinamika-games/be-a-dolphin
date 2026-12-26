extends SceneTree

## Reputation waits for the story but loses nothing: above the step the next
## story mission needs, the points are kept, and they count once the story
## goes on: run with `godot --headless --path . --script dev/rules/test_reputation.gd`.

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    var reputation := world.reputation
    var ceiling := world.runner.reputation_ceiling()
    _check(reputation.ceiling_step == ceiling, "begin does not set the ceiling")

    # Far more than the next story mission needs: the step waits, the points stay.
    world.events.clear()
    var plenty := int(Reputation.STARTS[Reputation.STARTS.size() - 1])
    world.reward(0, plenty, "Test")
    _check(reputation.points == plenty, "points were lost: %d of %d" % [reputation.points, plenty])
    _check(
        reputation.step() == ceiling, "step %d, not the ceiling %d" % [reputation.step(), ceiling]
    )
    _check(reputation.saved() > 0, "nothing shows as kept")
    _check(is_equal_approx(reputation.bar(), 1.0), "the bar is not full")
    _check(
        world.events.any(
            func(e: Dictionary) -> bool: return e["kind"] == "reputation" and e["saved"]
        ),
        "the toast does not say the points are kept"
    )

    # Losing takes from the kept points first.
    var kept := reputation.saved()
    reputation.lose(1)
    _check(reputation.saved() == kept - 1 and reputation.step() == ceiling, "losing a point")

    # The story goes on: the kept points count at once.
    var higher := ceiling
    while higher == ceiling and world.runner.next_story() != null:
        world.runner.done[world.runner.next_story().id] = 1
        world.runner.story = null
        world.talk.queue.clear()
        world.conversation = null
        world.step(1.0 / 15.0, 0, 0.0, false)
        higher = world.runner.reputation_ceiling()
    _check(higher > ceiling, "the next ceiling %d is not above %d" % [higher, ceiling])
    _check(
        reputation.step() == higher, "step %d after the story, not %d" % [reputation.step(), higher]
    )

    # Saved and loaded: the step is the same.
    var again := World.new(data, MissionRunner.load_catalog(), 5)
    WorldSave.from_dict(again, WorldSave.to_dict(world))
    _check(again.reputation.step() == reputation.step(), "the step changes on loading")

    print("test_reputation: %s" % ("OK" if failures == 0 else "%d failures" % failures))
    quit(0 if failures == 0 else 1)


func _check(ok: bool, what: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + what)
