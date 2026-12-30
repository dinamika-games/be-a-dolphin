class_name Journey
extends RefCounted

## The journeys between the regions (DESIGN.md, section 2): the pod's old
## migration routes join the regions, each starting at a place near the edge
## of a region (RegionData.exits). Mira swims out there, and the sea she
## arrives in is the next region, at the start of the route back; a region
## once opened stays open (Regions.open), so she can always swim back.
##
## Only one region is loaded at a time: a journey makes a new World of the
## next region from the old one's save (WorldSave), with the missions under
## way at the steps they were at. The rules only say when a journey is due
## (`due`); whoever holds the world makes it (`travel`, headless; the sea
## reloads itself with `pending`).

## A route starts within this of its place, and only once Mira has been
## farther from it than LEAVE (so that she does not swim straight back on
## arriving).
const REACH := 30.0
const LEAVE := 80.0
## But when the missions send her back on the very route she has just arrived
## by, she need not leave it first, only stay this long (seconds): the arrow
## holds her at its start, and no journey ever began.
const STAY := 10.0
## The title of each region's route, for the screen.
# i18n: %s is the name of a region
const ROUTE_TITLE := "The old route to %s"

## The journey under way while the sea reloads (`depart`): read once by the
## sea when it opens again.
static var pending := {}


## The region whose route Mira has reached, if it is open and she is free to
## go (swimming, not talking, carrying nothing, nobody to rescue); else "".
static func due(world: World) -> String:
    # Two players stay in the region of their game (TwoPlayerGame).
    if world.game != null:
        return ""
    if world.phase != World.Phase.SWIM or world.conversation != null or world.carrying != "":
        return ""
    if world.boats.target() != Vector2.INF or world.tag.running:
        return ""
    var armed: Dictionary = world.get_meta("journey_armed", {})
    var result := ""
    for other: String in world.data.exits:
        var place: String = world.data.exits[other]
        if not world.region.has_place(place):
            continue
        var d := world.swimmer.position.distance_to(world.region.place(place))
        if d > LEAVE:
            armed[other] = true
        elif d < REACH and _is_open(world, other):
            if armed.get(other, false) or _is_sent_back(world, world.region.place(place)):
                result = other
    world.set_meta("journey_armed", armed)
    return result


static func _is_open(world: World, region_id: String) -> bool:
    return Regions.open(world.runner).has(region_id)


## Whether the missions send Mira to the route starting at `start`, some time
## after she arrived in this region.
static func _is_sent_back(world: World, start: Vector2) -> bool:
    if world.time - float(world.get_meta("arrived_at", -INF)) < STAY:
        return false
    var sent := story_exit(world)
    if is_pointed_to(world):
        sent = world.runner.target(world)
    return sent.distance_to(start) < 1.0


## Whether the missions point to a journey: the step the arrow follows
## (MissionRunner.target) waits in another region.
static func is_pointed_to(world: World) -> bool:
    for run in world.runner.runs():
        if run.state.is_away():
            return true
        if run.current() != null and run.current().target(world, run) != Vector2.INF:
            return false
    return false


## Where the arrow points for something in another region: the start of the
## route towards it (through the regions between); INF if there is no way.
static func exit_toward(world: World, region_id: String) -> Vector2:
    var next := Regions.next_on_way(world.data.id, region_id, Regions.open(world.runner))
    if next == "" or not world.data.exits.has(next):
        return Vector2.INF
    return world.region.place(world.data.exits[next])


## The world as it leaves for another region: its save, with Mira at the start
## of the route back in the region she arrives in, facing into it, and what a
## save does not keep but a journey must (the steps of the missions under way,
## the time, the supermans, the errands resting).
static func depart(world: World, to_id: String) -> Dictionary:
    var saved := WorldSave.to_dict(world)
    saved["region"] = to_id
    # The homes of the characters: those of the region left are kept, those
    # of the region reached are taken up.
    var elsewhere: Dictionary = saved["homes_elsewhere"]
    elsewhere[world.data.id] = saved["homes"]
    saved["homes"] = elsewhere.get(to_id, {})
    elsewhere.erase(to_id)
    var arrival := arrival_of(to_id, world.data.id)
    saved["position"] = [arrival.x, arrival.y]
    var home: Vector2 = Regions.places_of(to_id).get(Regions.data(to_id).home, Vector2.ZERO)
    var inward := (home - arrival).normalized()
    saved["heading"] = atan2(inward.x, inward.y)
    var steps := {}
    for run in world.runner.runs():
        # (A choice splices steps in: such a run starts again, as on loading.)
        if run.steps.size() == run.mission.steps.size():
            steps[run.mission.id] = run.index
    return {
        "world": saved,
        "from": world.data.id,
        "steps": steps,
        "time": world.time,
        "supermans": world.swimmer.supermans,
        "speed": world.swimmer.speed,
        "resting": world.runner.resting.duplicate(),
        "seed": world.rng.randi(),
    }


## Where a route from `from_id` arrives in `to_id`: the start of the route
## back (or the region's home, if it has none).
static func arrival_of(to_id: String, from_id: String) -> Vector2:
    var data := Regions.data(to_id)
    var places := Regions.places_of(to_id)
    var place: String = data.exits.get(from_id, data.home)
    return places.get(place, Vector2.ZERO)


## The world of the region a journey arrives in (`depart`).
static func arrive(journey: Dictionary, missions: Array[Mission]) -> World:
    var saved: Dictionary = journey["world"]
    var world := World.new(Regions.data(str(saved["region"])), missions, int(journey["seed"]))
    world.from_dict(saved)
    world.time = float(journey.get("time", 0.0))
    world.swimmer.supermans = int(journey.get("supermans", 0))
    world.swimmer.speed = float(journey.get("speed", 0.0))
    world.runner.resting = (journey.get("resting", {}) as Dictionary).duplicate()
    var steps: Dictionary = journey.get("steps", {})
    for run in world.runner.runs():
        var index := int(steps.get(run.mission.id, 0))
        if index > 0 and index < run.steps.size():
            world.runner.restart_at(run, index, world)
    world.set_meta("journey_armed", {})
    world.set_meta("arrived_at", world.time)
    world.event("arrived", {"region": world.data.id, "title": world.data.title})
    return world


## Make the journey, headless: the world of the region it arrives in.
static func travel(world: World, to_id: String) -> World:
    return arrive(depart(world, to_id), world.runner.catalog)


## The region a saved world is in (WorldSave), the home waters if it says none.
static func region_of(saved: Dictionary) -> String:
    var region_id := str(saved.get("region", Regions.HOME))
    return region_id if ResourceLoader.exists(Regions.path_of(region_id)) else Regions.HOME


## The region of something to start in front of (Sea.start_at): a place or a
## character of another region (or `coast:<place>`), else the home waters.
static func region_to_start_at(what: String) -> String:
    if what.begins_with("route:"):
        # The region where the route to that one starts, the home waters first.
        var to := what.substr(6)
        if Regions.data(Regions.HOME).exits.has(to):
            return Regions.HOME
        for region_id in Regions.ids():
            if Regions.data(region_id).exits.has(to):
                return region_id
        return Regions.HOME
    var name := what.get_slice(":", 1) if what.get_slice(":", 0) in ["coast", "wreck"] else what
    if Regions.places_of(Regions.HOME).has(name) or Regions.of_character(name).has(Regions.HOME):
        return Regions.HOME
    var region_id := Regions.of_place(name)
    if region_id == "" and not Regions.of_character(name).is_empty():
        region_id = Regions.of_character(name)[0]
    return region_id if region_id != "" else Regions.HOME


## What the bot (and a player) does when the story waits in another region:
## the start of the route towards the giver of the next story mission; INF
## when the story is here or there is none.
static func story_exit(world: World) -> Vector2:
    var runner := world.runner
    if runner.story != null:
        return Vector2.INF
    var next := runner.next_story()
    if next == null or Visitors.is_here(world, next.giver):
        return Vector2.INF
    for home in Regions.of_character(next.giver):
        if home != world.data.id:
            return exit_toward(world, home)
    return Vector2.INF


## For a player who wants every mission (Bot.prefers_new): the start of the
## route towards a region where a mission open and not done yet is offered;
## INF if there is none elsewhere.
static func errand_exit(world: World) -> Vector2:
    var runner := world.runner
    var step := world.reputation.step()
    for mission in runner.catalog:
        if mission.story or runner.is_done(mission.id):
            continue
        # (Its giver is here, and it is offered here: no journey for it.)
        var offered_here := mission.region == "" or mission.region == world.data.id
        if Visitors.is_here(world, mission.giver) and offered_here:
            continue
        if step < mission.reputation or not runner.is_allowed(mission):
            continue
        if mission.after != "" and not runner.is_done(mission.after):
            continue
        var regions := Regions.of_character(mission.giver)
        if mission.region != "":
            regions = PackedStringArray([mission.region])
        for region_id in regions:
            if region_id == world.data.id:
                continue
            var exit := exit_toward(world, region_id)
            if exit != Vector2.INF:
                return exit
    return Vector2.INF
