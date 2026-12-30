class_name GatherStep
extends MissionStep

## Whistle the pod together from several bays and lead them home (Nona's
## whistle): at each place a group waits, and follows Mira once she comes.

@export var places: Array[String] = []
@export var group := 3
@export var home := ""
## The pod of each place's group (Pods), when not Mira's own.
@export var pods: Array[String] = []


## What the step keeps while it runs.
class State:
    extends StepState

    ## The group waiting at each place.
    var groups: Array[Array] = []
    ## The groups called (indices into groups).
    var called: Array[int] = []


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    var groups: Array[Array] = []
    for place_id in places:
        var members: Array[Creature] = []
        for k in group:
            var at := member_at(world.region, place_id, k, group)
            var dolphin := world.spawn_dolphin(at)
            dolphin.home = at
            if pods.size() > groups.size():
                dolphin.pod = pods[groups.size()]
            dolphin.mode = Creature.Mode.IDLE
            members.append(dolphin)
        groups.append(members)
    _state(run).groups = groups
    _state(run).called = []


## Where the k-th dolphin of a group of `count` waits. (The arrow points to the
## first; dev/missions/gather_walk.gd asks for it too.)
static func member_at(region: Region, place_id: String, k: int, count: int) -> Vector2:
    return region.to_sea(region.place(place_id) + Vector2.from_angle(k * TAU / count) * 8.0, 4.0)


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var groups: Array = _state(run).groups
    var called: Array = _state(run).called
    for k in groups.size():
        if called.has(k):
            continue
        var members: Array = groups[k]
        var first: Creature = members[0]
        if world.dolphin_distance(first.position) < 30.0:
            called.append(k)
            for member: Creature in members:
                world.follow_mira(member, 8.0 + world.rng.randf() * 10.0, 9.0)
            world.whistle()
    return (
        called.size() == groups.size()
        and world.swimmer.position.distance_to(world.region.place(home)) < 40.0
    )


func target(world: World, run: MissionRun) -> Vector2:
    var groups: Array = _state(run).groups
    var called: Array = _state(run).called
    var best := Vector2.INF
    for k in groups.size():
        if called.has(k):
            continue
        var members: Array = groups[k]
        var first: Creature = members[0]
        if (
            best == Vector2.INF
            or (
                world.swimmer.position.distance_to(first.position)
                < world.swimmer.position.distance_to(best)
            )
        ):
            best = first.position
    return best if best != Vector2.INF else world.region.place(home)


func objective_text(_world: World, run: MissionRun) -> String:
    var called: Array = _state(run).called
    return Grammar.format(tr(objective), {"called": called.size(), "groups": places.size()})


func finish(world: World, run: MissionRun) -> void:
    for members: Array in _state(run).groups:
        for member: Creature in members:
            member.home = world.region.place(home)
            world.send_home(member)


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr("Swim to each group: when you are close, they follow you. Then lead them all home.")
