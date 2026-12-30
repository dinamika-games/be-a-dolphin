extends SceneTree

## What the screen says when no mission is running (NextUp): first whoever has
## something for Mira, the story before the rest; near the giver, how to start
## the talk; nothing while a mission runs; and the nearest fish when nobody
## needs her. Run with
## `godot --headless --path . --script dev/rules/test_next_up.gd`.

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 1)
    var next_up := NextUp.new()
    world.talk.update_shells(world)
    world.conversation = null
    var story := world.runner.next_story()
    next_up.step(world)
    _check(next_up.giver != null, "somebody waits for a new Mira")
    _check(
        next_up.giver == world.character(story.giver), "the giver of the first story mission waits"
    )
    _check(next_up.target != Vector2.INF and next_up.text != "", "the arrow and the words")

    world.time += 1.0
    world.swimmer.position = next_up.target
    next_up.step(world)
    _check(next_up.hint != "", "beside the giver, it says how to start the talk")

    world.time += 1.0
    world.runner.accept(story, world)
    world.conversation = null
    next_up.step(world)
    _check(next_up.target == Vector2.INF and next_up.text == "", "nothing while a mission runs")

    # Nobody has anything for her, here or elsewhere.
    world.time += 1.0
    world.runner.story = null
    world.runner.errands.clear()
    world.runner.catalog.clear()
    for id: String in world.characters:
        (world.characters[id] as Creature).shell = ""
    next_up.step(world)
    _check(next_up.giver == null and next_up.target != Vector2.INF, "then to the fish")
    print("PASS test_next_up" if failures == 0 else "FAIL test_next_up")
    quit(0 if failures == 0 else 1)


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: ", message)
