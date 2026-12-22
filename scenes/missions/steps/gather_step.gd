class_name GatherStep
extends MissionStep

## Whistle the pod together from several bays and lead them home (Nona's
## whistle): at each place a group waits, and follows Mira once she comes.

@export var places: Array[String] = []
@export var group := 3
@export var home := ""
## The pod of each place's group (Pods), when not Mira's own.
@export var pods: Array[String] = []


func begin(world: World, run: MissionRun) -> void:
    var groups: Array = []
    for place_id in places:
        var members: Array[Creature] = []
        for k in group:
            var at := world.region.to_sea(
                world.region.place(place_id) + Vector2.from_angle(k * TAU / group) * 8.0, 4.0
            )
            var dolphin := world.spawn_dolphin(at)
            dolphin.home = at
            if pods.size() > groups.size():
                dolphin.pod = pods[groups.size()]
            dolphin.mode = Creature.Mode.IDLE
            members.append(dolphin)
        groups.append(members)
    run.state["groups"] = groups
    run.state["called"] = []


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var groups: Array = run.state["groups"]
    var called: Array = run.state["called"]
    for k in groups.size():
        if called.has(k):
            continue
        var members: Array = groups[k]
        var first: Creature = members[0]
        if world.swimmer.position.distance_to(first.position) < 30.0:
            called.append(k)
            for member: Creature in members:
                world.follow_mira(member, 8.0 + world.rng.randf() * 10.0, 9.0)
            world.whistle()
    return (
        called.size() == groups.size()
        and world.swimmer.position.distance_to(world.region.place(home)) < 40.0
    )


func target(world: World, run: MissionRun) -> Vector2:
    var groups: Array = run.state.get("groups", [])
    var called: Array = run.state.get("called", [])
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
    var called: Array = run.state.get("called", [])
    return tr(objective).format({"called": called.size(), "groups": places.size()})


func finish(world: World, run: MissionRun) -> void:
    for members: Array in run.state.get("groups", []):
        for member: Creature in members:
            member.home = world.region.place(home)
            world.send_home(member)
