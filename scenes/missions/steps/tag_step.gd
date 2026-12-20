class_name TagStep
extends MissionStep

## A game of tag with the young dolphins (DESIGN.md, section 4), at a place.
## It starts when Mira comes there, with her "it", and ends after `seconds`;
## how well she plays decides how much she earns, never whether.

@export var rivals: Array[String] = []
@export var place := ""
@export var seconds := 75.0


func begin(world: World, run: MissionRun) -> void:
    run.state["started"] = false
    for rival in rivals:
        world.character(rival).go_to(world.region.place(place))


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if not bool(run.state["started"]):
        if world.swimmer.position.distance_to(world.region.place(place)) < 40.0:
            var players: Array[Creature] = []
            for rival in rivals:
                players.append(world.character(rival))
            world.tag.start(players, seconds)
            run.state["started"] = true
        return false
    return not world.tag.running


func target(world: World, run: MissionRun) -> Vector2:
    if not bool(run.state["started"]):
        return world.region.place(place)
    return world.tag.target(world.swimmer.position)


func objective_text(world: World, run: MissionRun) -> String:
    if not bool(run.state.get("started", false)):
        return tr(objective)
    return tr("Tag! Tags: {tags}").format({"tags": world.tag.tags_by_mira})


func finish(world: World, _run: MissionRun) -> void:
    world.tag.stop()
    for rival in rivals:
        world.send_home(world.character(rival))
