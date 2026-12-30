class_name GuideStep
extends MissionStep

## Lead somebody slower to a place (Kora to her meadow, the calves to shelter,
## the yellow boat to a ghost net): they follow Mira, and she waits for them.
## With `gather_at`, they are out at that place first (the calves playing in
## the channel when the bura comes), and follow her once she comes to them.

## Mira gathers the companions this near.
const GATHER_NEAR := 25.0

@export var companions: Array[String] = []
## Where to: a place, or where somebody is.
@export var place := ""
@export var to_character := ""
## The companions swim at most this fast (metres per second).
@export var speed := 4.0
@export var radius := 25.0
## The companions stay at the place afterwards (it becomes their home).
@export var stay := false
## Where the companions are when the step begins, playing, until Mira comes
## (empty: they follow her from wherever they are).
@export var gather_at := ""


## What the step keeps while it runs.
class State:
    extends StepState

    ## Whether the companions follow Mira (with gather_at: once she came to them).
    var gathered := true


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).gathered = gather_at == ""
    for k in companions.size():
        var who := world.character(companions[k])
        who.present = true
        if gather_at == "":
            world.follow_mira(who, 6.0, speed)
            continue
        # Out at the place, swimming round and round in play.
        var at := world.region.place(gather_at)
        who.position = world.region.to_sea(at + Vector2.from_angle(k * TAU / 3.0) * 8.0, 4.0)
        who.goal = at
        who.keep = 10.0
        who.mode = Creature.Mode.CIRCLE


func moves() -> Array[String]:
    return companions


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if not _state(run).gathered:
        for id in companions:
            if world.character(id).position.distance_to(world.swimmer.position) < GATHER_NEAR:
                _state(run).gathered = true
        if not _state(run).gathered:
            return false
        for id in companions:
            world.follow_mira(world.character(id), 6.0, speed)
    # Another mission that ended meanwhile may have sent a companion home
    # (two errands with Pipo at once); then it follows her again.
    if not world.tag.running:
        for id in companions:
            var who := world.character(id)
            if not who.has_meta("follows_mira"):
                world.follow_mira(who, 6.0, speed)
    var at := _destination(world)
    for id in companions:
        if world.character(id).position.distance_to(at) > radius:
            return false
    return true


func target(world: World, run: MissionRun) -> Vector2:
    # Out to the companions first, where they play.
    if not _state(run).gathered:
        return world.character(companions[0]).position
    # Back to a companion who fell far behind; else on to the place.
    for id in companions:
        var who := world.character(id)
        if who.position.distance_to(world.swimmer.position) > 60.0:
            return who.position
    return _destination(world)


func finish(world: World, _run: MissionRun) -> void:
    for id in companions:
        var who := world.character(id)
        if stay:
            who.home = _destination(world)
        world.send_home(who)


func _destination(world: World) -> Vector2:
    if to_character != "":
        return world.character(to_character).position
    return world.region.place(place)


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return (
        tr("They swim slower than you. Glide, and wait for them when they fall behind.")
        if _state(run).gathered
        else tr("Swim to them first. When you are close, they follow you.")
    )
