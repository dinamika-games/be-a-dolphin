class_name TagStep
extends MissionStep

## A game of tag with the young dolphins (DESIGN.md, section 4), at a place.
## It starts when Mira comes there, with her "it", and ends after `seconds`;
## how well she plays decides how much she earns, never whether.

@export var rivals: Array[String] = []
@export var place := ""
@export var seconds := 75.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## Whether the game has started.
    var started := false


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).started = false
    for rival in rivals:
        world.character(rival).go_to(world.region.place(place))


func moves() -> Array[String]:
    return rivals


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if not _state(run).started:
        if world.swimmer.position.distance_to(world.region.place(place)) < 40.0:
            var players: Array[Creature] = []
            for rival in rivals:
                players.append(world.character(rival))
            world.tag.start(players, seconds)
            _state(run).started = true
        return false
    return not world.tag.running


func target(world: World, run: MissionRun) -> Vector2:
    if not _state(run).started:
        return world.region.place(place)
    return world.tag.target(world.swimmer.position)


func objective_text(world: World, run: MissionRun) -> String:
    if not _state(run).started:
        return tr(objective)
    return Grammar.format(tr("Tag! Tags: {tags}"), {"tags": world.tag.tags_by_mira})


func finish(world: World, _run: MissionRun) -> void:
    world.tag.stop()
    for rival in rivals:
        world.send_home(world.character(rival))


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "The game starts at the arrow. Lift your head over the Swim line to tag someone near you."
    )
