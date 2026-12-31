extends RefCounted

## The map of the missions for check_missions.gd: swims each mission through
## on the regions as data (the places, the ways by water, the caves, the
## small life), step by step, and sums up the features of its time. What it
## finds goes into the lists of problems and notes it is given, and the
## risky spots into `spots` (for check_missions.gd to swim through).

## The half width of free water (metres from the coast, Region.distance, on
## its grid of 16 m) that each kind of leg needs. The ways of the game keep 7 m
## (Region.clear_line), enough for Mira, for who follows 6 m behind her and for
## who she tows; the pod gathered keeps 8 to 18 m behind her, a little wider;
## a herded shoal spreads over about two thirds of its radius of 18 m.
const NEEDS := {"mira": 4.0, "companions": 7.0, "towed": 5.0, "gathered": 9.0, "shoal": 12.0}
## The ends of a leg may lie nearer the coast (a place in a bay, the giver by
## the shore): the width is measured this far from both ends.
const END_ROOM := 40.0
## The bura's push, in the mean of its gusts (Weather.push).
const MEAN_GUST := 0.75
## How fast Mira swims on a long way, for what depends on her
## speed itself (the bura's share, where she meets who comes to her), not on
## the cost of a metre fitted with a player's detours (metres per second), in
## the plays the costs were fitted to (times Walk.pace: as she swims now).
const MIRA_CRUISE := 9.0
## The places of the step fields, and the characters.
const PLACE_FIELDS := ["place", "from", "to", "home", "gather_at", "to_place"]
const PLACE_LISTS := ["route", "places"]
const CHARACTER_FIELDS := ["character", "leader", "helper", "to_character", "boat", "speaker"]
const CHARACTER_LISTS := ["companions", "rivals"]
## The small life a CollectStep counts where it is (CollectStep._sights).
const DRIFTER_KINDS := ["seahorse", "pen_shell", "lobster", "gorgonian"]
## A cell of the grid of distances is water for Mira from this far from the
## coast (Region.distance is kept on a grid of 16 m: a channel of 20 m has
## about this much in its middle).
const WATER := 1.0

## Caves.approach sends Mira to these distances out in front of a mouth.
const APPROACH := [12.0, 25.0, 40.0]
## A way by water this many times the straight line is asked whether water
## narrower than the game's ways is much shorter (_detour).
const DETOUR := 1.6
const StepChecks := preload("res://dev/missions/step_checks.gd")
const GatherWalk := preload("res://dev/missions/gather_walk.gd")
const KeptRegion := preload("res://dev/fast/kept_region.gd")
const HungerWalk := preload("res://dev/missions/hunger_walk.gd")
const Records := preload("res://dev/missions/walk_records.gd")
const MiraPace := preload("res://dev/missions/mira_pace.gd")
const EarlierHomes := preload("res://dev/missions/earlier_homes.gd")
## The features that are seconds spent where Mira is, not ways (their costs
## turn them into seconds for the hunger walk); she does not hunt in tag or
## in a cave.
const SPENT := [
    "intercept",
    "timed_s",
    "collect_m",
    "find_m",
    "cave_m",
    "items",
    "leaps",
    "catches",
    "sharks",
    "rescues",
    "bow",
    "lines",
    "journeys",
]


## The narrowest water along a way: how far to the coast, and where.
class Narrowest:
    var metres: float
    var at: Vector2

    func _init(how_far: float, where: Vector2) -> void:
        metres = how_far
        at = where


## The same for every walk of one program that shares the regions
## (Region.reuse): they are only read, and take three seconds to make.
static var _shared_regions := {}

var catalog: Array[Mission] = []
## The costs of the estimate (estimate.json), seconds per unit of each feature.
var costs := {}
## Prints each leg (--legs).
var legs := false
## The tight legs and the caves.
var spots: Array[Records.Spot] = []
## region id -> what the checks need of it (Records.RegionInfo).
var _regions := {}
## mission id -> the region it is offered in (start_region).
var _starts := {}
## mission id -> the homes the missions before it moved (EarlierHomes).
var _homes_before := {}


func _init(missions: Array[Mission]) -> void:
    catalog = missions


# --- The regions -------------------------------------------------------


func region_info(region_id: String) -> Records.RegionInfo:
    if not _regions.has(region_id) and Region.reuse and _shared_regions.has(region_id):
        _regions[region_id] = _shared_regions[region_id]
    if not _regions.has(region_id):
        var info := Records.RegionInfo.new()
        info.data = Regions.data(region_id)
        info.region = Region.load_region(region_id)
        for spec in info.data.characters:
            info.characters[spec.id] = spec
        var rng := RandomNumberGenerator.new()
        rng.seed = 1
        info.caves = Caves.new(info.region)
        info.drifters = Drifters.new(info.region, info.data, rng)
        info.water = KeptRegion.made_of(info.region, "water", self, _label_water)
        info.fine = _fine_nav(info.region)
        _regions[region_id] = info
        if Region.reuse:
            _shared_regions[region_id] = info
    return _regions[region_id]


## The bodies of water of a region at Mira's scale: each cell of the grid of
## distances (Region.GRID) at sea gets the number of the body it belongs to
## (joined to its eight neighbours), the land -1. A channel too narrow for the
## ways of the game (Region.NAV_CLEARANCE) still joins two bodies here.
func _label_water(region: Region) -> PackedInt32Array:
    var size := region.grid_size
    var labels := PackedInt32Array()
    labels.resize(size.x * size.y)
    labels.fill(-1)
    var next := 0
    for start in labels.size():
        if labels[start] != -1 or region.distances[start] < WATER:
            continue
        labels[start] = next
        var queue := PackedInt32Array([start])
        var head := 0
        while head < queue.size():
            var cell := queue[head]
            head += 1
            var x := cell % size.x
            var y := cell / size.x
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    var nx := x + dx
                    var ny := y + dy
                    if nx < 0 or ny < 0 or nx >= size.x or ny >= size.y:
                        continue
                    var other := ny * size.x + nx
                    if labels[other] == -1 and region.distances[other] >= WATER:
                        labels[other] = next
                        queue.append(other)
        next += 1
    return labels


## The ways at Mira's scale: the grid of distances, open where it is water
## (WATER), for the length of a way through a channel too narrow for the
## ways of the game.
func _fine_nav(region: Region) -> AStarGrid2D:
    var nav := AStarGrid2D.new()
    nav.region = Rect2i(Vector2i.ZERO, region.grid_size)
    nav.cell_size = Vector2(Region.GRID, Region.GRID)
    nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
    nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    nav.update()
    nav.fill_solid_region(nav.region, false)
    for y in region.grid_size.y:
        for x in region.grid_size.x:
            if region.distances[y * region.grid_size.x + x] < WATER:
                nav.set_point_solid(Vector2i(x, y), true)
    return nav


## The way at Mira's scale from a to b (through the narrowest channels), as
## points from a to b.
## A way round, while water too narrow for the game's ways (a strait the map
## at its scale makes narrow) would be much shorter: she swims round, and
## may turn back hungry before it arrives. Such a strait is widened in
## dev/map/make_region.py ("open").
func _detour(
    walk: Records.Walk,
    info: Records.RegionInfo,
    from: Vector2,
    to: Vector2,
    length: float,
    what: String
) -> void:
    var fine := _fine_way(info, from, to)
    var short := 0.0
    for j in range(1, fine.size()):
        short += fine[j - 1].distance_to(fine[j])
    if short < length * 0.7:
        var ways := "%.0f m round, %.0f m through narrow water" % [length, short]
        walk.notes.append(
            "%s: from %s to %s, %s: a strait to widen" % [what, _fmt(from), _fmt(to), ways]
        )


func _fine_way(info: Records.RegionInfo, a: Vector2, b: Vector2) -> PackedVector2Array:
    var region: Region = info.region
    var nav: AStarGrid2D = info.fine
    var result := PackedVector2Array([a])
    var from := _water_cell(info, a)
    var to := _water_cell(info, b)
    for cell in nav.get_id_path(from, to, false):
        result.append(
            Vector2(
                (cell.x + 0.5) * Region.GRID - region.half_size.x,
                region.half_size.y - (cell.y + 0.5) * Region.GRID
            )
        )
    result.append(b)
    return result


## The body of water of a point (the nearest cell at sea), -1 if none near.
func _water_of(info: Records.RegionInfo, point: Vector2) -> int:
    var region: Region = info.region
    var labels: PackedInt32Array = info.water
    var cell := _water_cell(info, point)
    return labels[cell.y * region.grid_size.x + cell.x]


## The nearest cell of the grid at sea to a point (the point's own if none is near).
func _water_cell(info: Records.RegionInfo, point: Vector2) -> Vector2i:
    var region: Region = info.region
    var labels: PackedInt32Array = info.water
    var size := region.grid_size
    var g := (
        Vector2(
            (point.x + region.half_size.x) / Region.GRID,
            (region.half_size.y - point.y) / Region.GRID
        )
        - Vector2(0.5, 0.5)
    )
    var cell := Vector2i(clampi(roundi(g.x), 0, size.x - 1), clampi(roundi(g.y), 0, size.y - 1))
    for radius in 4:
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                var c := cell + Vector2i(dx, dy)
                if c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y:
                    if labels[c.y * size.x + c.x] >= 0:
                        return c
    return cell


## Whether Mira can swim from a to b: "yes", "narrow" (only through water too
## narrow for the game's ways: the way falls back to a straight line, and she
## slides along the coast) or "no".
func _reach(info: Records.RegionInfo, a: Vector2, b: Vector2) -> String:
    var region: Region = info.region
    if region.reaches(a, b):
        return "yes"
    var from := _water_of(info, a)
    return "narrow" if from >= 0 and from == _water_of(info, b) else "no"


## The region a mission is offered in, where Mira starts (as built_world.gd
## builds it): the giver's, for a giver of several regions the one the mission
## names (even one it only visits) or of its first place, never one the giver
## only visits otherwise.
func start_region(mission: Mission) -> String:
    if not _starts.has(mission.id):
        _starts[mission.id] = _find_start_region(mission)
    return _starts[mission.id]


func _find_start_region(mission: Mission) -> String:
    # (As built_world.gd builds it: the mission's region first, wherever the
    # giver is there, if only visiting: Val, in Vis after "Val's family".)
    if mission.region != "" and Regions.of_character(mission.giver).has(mission.region):
        return mission.region
    var homes: Array[String] = []
    for region_id in Regions.of_character(mission.giver):
        var spec := region_info(region_id).character(mission.giver)
        if spec.after == "":
            homes.append(region_id)
    if homes.size() > 1:
        homes.erase(mission.opens_region)
    if homes.is_empty():
        return Regions.HOME
    if homes.has(mission.region):
        return mission.region
    for step in mission.steps:
        var place := str(step.get("place")) if "place" in step else ""
        if place != "" and homes.has(Regions.of_place(place)):
            return Regions.of_place(place)
    return Regions.HOME if homes.has(Regions.HOME) else homes[0]


## The homes the missions done before this one moved (EarlierHomes).
func _earlier_homes(mission: Mission) -> Dictionary:
    if not _homes_before.has(mission.id):
        _homes_before[mission.id] = EarlierHomes.of(catalog, mission)
    return _homes_before[mission.id]


## Whether a step before this one of the mission sent the boat along a route
## (StayNearStep.route: the carrack round Lokrum, then home with Mira at its bow).
func _sent_on(walk: Records.Walk, boat: String) -> bool:
    for k in walk.index:
        var before := walk.mission.steps[k]
        if (
            before is StayNearStep
            and (before as StayNearStep).character == boat
            and not (before as StayNearStep).route.is_empty()
        ):
            return true
    return false


## Where somebody is in a region (a moved home first), INF if not there.
func _where(walk: Records.Walk, name: String) -> Vector2:
    if walk.moved.has(name):
        return walk.moved[name]
    var info := region_info(walk.region)
    var earlier: Dictionary = _earlier_homes(walk.mission)
    if earlier.has(name) and info.region.has_place(earlier[name]):
        return info.region.place(earlier[name])
    var spec: CharacterData = info.character(name)
    if spec == null:
        return Vector2.INF
    var region: Region = info.region
    var data: RegionData = info.data
    if not spec.route.is_empty() and region.has_place(spec.route[0]):
        return region.place(spec.route[0])
    var home := spec.home if spec.home != "" else data.home
    return region.place(home) if region.has_place(home) else Vector2.INF


## The region a step is played in, as Regions.of_step decides it: the first
## name of the step (a place or somebody) that this region does not have.
func _step_region(region_id: String, step: MissionStep) -> String:
    var info := region_info(region_id)
    var region: Region = info.region
    for property in step.get_property_list():
        if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
            continue
        var value: Variant = step.get(property["name"])
        var names: Array = []
        if value is String:
            names = [value]
        elif value is Array:
            names = value
        for name: Variant in names:
            if not name is String or name == "" or " " in name:
                continue
            if region.has_place(name) or info.characters.has(name):
                continue
            var elsewhere := Regions.of_place(name)
            if elsewhere == "":
                for home in Regions.of_character(name):
                    if home != region_id:
                        elsewhere = home
                        break
            if elsewhere != "":
                return elsewhere
    return region_id


## Swims the mission through, answering every choice with the answer `pick`:
## checks every step where it runs and sums up the features of its time.
func walk(
    mission: Mission,
    pick: int,
    problems: Array[String],
    notes: Array[String],
    start: Vector2 = Vector2.INF
) -> Records.Walk:
    var region_id := start_region(mission)
    var walk := Records.Walk.new()
    walk.mission = mission
    walk.pick = pick
    walk.region = region_id
    walk.problems = problems
    walk.notes = notes
    walk.at_level(_level_before(mission))
    var giver := start if start != Vector2.INF else _where(walk, mission.giver)
    if giver == Vector2.INF:
        problems.append("the giver %s is not in %s" % [mission.giver, region_id])
        var data: RegionData = region_info(region_id).data
        giver = region_info(region_id).region.place(data.home)
    walk.at = giver
    var steps: Array[MissionStep] = mission.steps.duplicate()
    var k := 0
    while k < steps.size():
        var step := steps[k]
        walk.index = k
        _go_to_region(walk, _step_region(walk.region, step))
        _check_names(walk, step)
        walk.narrowest = INF
        _step(walk, step)
        StepChecks.check(self, walk, step, "step %d (%s)" % [k, _kind(step)])
        _add(walk, "steps", 1.0)
        _add(walk, "lines", step.done_lines.size())
        if step is ChoiceStep:
            var choice := step as ChoiceStep
            if choice.options.size() != 2:
                problems.append("step %d: a choice needs two answers" % k)
            elif choice.options[pick].steps.size() > 0:
                var spliced := choice.options[pick].steps.duplicate()
                for j in spliced.size():
                    steps.insert(k + 1 + j, spliced[j])
            if choice.options.size() == 2:
                _add(walk, "lines", choice.options[pick].lines.size())
        k += 1
    walk.steps_walked = steps
    HungerWalk.finish(self, walk)
    return walk


func _add(walk: Records.Walk, feature: String, amount: float) -> void:
    walk.add(feature, amount)
    if feature in SPENT:
        var may_hunt: bool = feature != "cave_m" and not walk.in_tag
        var where := "step %d" % walk.index
        var seconds := amount * float(costs.get(feature, 0.0))
        walk.hunger.stay(walk.region, walk.at, seconds, may_hunt, where)


## The journeys to another region: out by the exits, by the regions between.
func _go_to_region(walk: Records.Walk, to_id: String) -> void:
    var guard := 0
    while walk.region != to_id and guard < 8:
        guard += 1
        var from_id: String = walk.region
        var next := Regions.next_on_way(from_id, to_id, Regions.ids())
        var data: RegionData = region_info(from_id).data
        if next == "" or not data.exits.has(next):
            walk.problems.append("step %d: no route from %s to %s" % [walk.index, from_id, to_id])
            walk.region = to_id
            walk.at = _home_of_region(to_id)
            return
        var region: Region = region_info(from_id).region
        var exit_place: String = data.exits[next]
        if not region.has_place(exit_place):
            walk.problems.append(
                "%s: the exit to %s, %s, is no place" % [from_id, next, exit_place]
            )
        else:
            _leg(walk, region.place(exit_place), "mira", 0.0, "to the route to %s" % next)
        _add(walk, "journeys", 1.0)
        var arrival := Journey.arrival_of(next, from_id)
        walk.region = next
        walk.at = region_info(next).region.to_sea(arrival)
        walk.moved = {}


func _home_of_region(region_id: String) -> Vector2:
    var data: RegionData = region_info(region_id).data
    return region_info(region_id).region.place(data.home)


## Every place and somebody the step names is in the region it runs in.
func _check_names(walk: Records.Walk, step: MissionStep) -> void:
    var info := region_info(walk.region)
    var region: Region = info.region
    var problems: Array[String] = walk.problems
    var where := "step %d (%s)" % [walk.index, _kind(step)]
    for field: String in PLACE_FIELDS + PLACE_LISTS:
        if not field in step:
            continue
        var value: Variant = step.get(field)
        var names: Array = value if value is Array else [value]
        for name: Variant in names:
            if str(name) != "" and not region.has_place(str(name)):
                var other := Regions.of_place(str(name))
                problems.append(
                    (
                        "%s: %s %s is not in %s%s"
                        % [
                            where,
                            field,
                            name,
                            walk.region,
                            " (it is in %s)" % other if other != "" else " (nor anywhere)"
                        ]
                    )
                )
    for field: String in CHARACTER_FIELDS + CHARACTER_LISTS:
        if not field in step:
            continue
        var value: Variant = step.get(field)
        var names: Array = value if value is Array else [value]
        for name: Variant in names:
            if str(name) == "" or info.characters.has(str(name)):
                continue
            # A speaker may speak from anywhere only if they live somewhere.
            if field == "speaker" and not Regions.of_character(str(name)).is_empty():
                problems.append("%s: the speaker %s is not in %s" % [where, name, walk.region])
                continue
            problems.append("%s: %s %s is not in %s" % [where, field, name, walk.region])


func _kind(step: MissionStep) -> String:
    var path: String = (step.get_script() as Script).resource_path
    return path.get_file().trim_suffix("_step.gd")


## A place by name, or where somebody is; INF (and an error made already) if neither.
func _point(walk: Records.Walk, place: String, character: String = "") -> Vector2:
    var region: Region = region_info(walk.region).region
    if place != "" and region.has_place(place):
        return region.place(place)
    if character != "":
        return _where(walk, character)
    return Vector2.INF


## One step: the legs Mira swims, the checks of the step's kind, its features.
func _step(walk: Records.Walk, step: MissionStep) -> void:
    var info := region_info(walk.region)
    var region: Region = info.region
    var problems: Array[String] = walk.problems
    var notes: Array[String] = walk.notes
    var where := "step %d (%s)" % [walk.index, _kind(step)]
    if step is SwimToStep:
        var s := step as SwimToStep
        _leg(walk, _point(walk, s.place, s.character), "mira", 0.0, where)
    elif step is CollectStep:
        var s := step as CollectStep
        var at := _point(walk, s.place)
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "items", s.count)
        _add(walk, "collect_m", (sqrt(s.count * PI) * 0.75 + 1.0) * s.spread / walk.pace)
        if at != Vector2.INF:
            _check_spread(walk, at, s.spread, 4.0, "%s: the %s" % [where, s.thing])
            if not s.take and s.thing in DRIFTER_KINDS:
                var near := _drifters_near(info, s.thing, at, s.spread)
                if near < s.count:
                    problems.append(
                        (
                            "%s: only %d %s within %.0f m of %s, %d to count"
                            % [where, near, s.thing, s.spread, s.place, s.count]
                        )
                    )
    elif step is FindStep:
        var s := step as FindStep
        var at := _point(walk, s.place)
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "find_m", s.spread / walk.pace)
        if at != Vector2.INF:
            _check_spread(walk, at, s.spread, 8.0, "%s: %s hiding" % [where, s.character])
            walk.moved[s.character] = at
    elif step is FollowStep:
        var s := step as FollowStep
        var spec: CharacterData = info.character(s.leader)
        var leader := _where(walk, s.leader)
        _leg(walk, leader, "mira", 0.0, where)
        var cruise := spec.cruise if spec != null else 5.0
        for place in s.route:
            _leg(
                walk,
                _point(walk, place),
                "companions",
                cruise,
                "%s: following %s" % [where, s.leader]
            )
        if not s.route.is_empty():
            walk.moved[s.leader] = _point(walk, s.route[-1])
    elif step is GuideStep:
        var s := step as GuideStep
        if s.gather_at != "":
            _leg(walk, _point(walk, s.gather_at), "mira", 0.0, where)
        # (World.follow_mira sets their top speed to the step's: theirs is not
        # what limits them.)
        var speed := s.speed
        if s.gather_at == "":
            # They follow her from where they are, and she swims to the one
            # far behind: they meet on the way.
            for id in s.companions:
                var them := _where(walk, id)
                if them != Vector2.INF and them.distance_to(walk.at) > 60.0:
                    var meet := _meeting(region, walk.at, them, speed, walk.pace)
                    _leg(walk, meet, "mira", 0.0, "%s: to meet %s" % [where, id])
                    break
        var to := _point(walk, s.place, s.to_character)
        _leg(walk, to, "companions", speed, "%s: leading %s" % [where, ", ".join(s.companions)])
        if to != Vector2.INF:
            for id in s.companions:
                walk.moved[id] = to
    elif step is HerdStep:
        var s := step as HerdStep
        _leg(walk, _point(walk, s.from), "mira", 0.0, where)
        if not Fish.kinds.has(s.fish):
            problems.append("%s: no fish %s" % [where, s.fish])
        _leg(walk, _point(walk, s.to), "shoal", Shoal.HERD_SPEED, "%s: herding" % where)
    elif step is GatherStep:
        var s := step as GatherStep
        var swim := func(to: Vector2, kind: String) -> void:
            _leg(walk, to, kind, 0.0, "%s: to a group" % where)
        GatherWalk.walk(region, walk, s, spots, swim)
        _leg(walk, _point(walk, s.home), "gathered", 0.0, "%s: home with them" % where)
    elif step is RescueStep:
        var s := step as RescueStep
        var at := _point(walk, s.place)
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "rescues", s.count)
        if at != Vector2.INF:
            _check_spread(walk, at, s.spread, 4.0, "%s: the %s in the water" % [where, s.who])
        if s.to_character == "":
            var to := _point(walk, s.to_place)
            for j in s.count:
                if j > 0:
                    _leg(walk, at, "mira", 0.0, "%s: back for the next" % where)
                _leg(walk, to, "towed", RescueStep.TOWED, "%s: towing" % where)
        elif not info.characters.has(s.to_character):
            pass  # (_check_names says so.)
    elif step is StayNearStep:
        var s := step as StayNearStep
        var at := _point(walk, s.route[0] if not s.route.is_empty() else "", s.character)
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "timed_s", s.seconds)
        if not s.route.is_empty():
            walk.moved[s.character] = _point(walk, s.route[-1])
            walk.at = walk.moved[s.character]
    elif step is TagStep:
        var s := step as TagStep
        _leg(walk, _point(walk, s.place), "mira", 0.0, where)
        walk.in_tag = true
        _add(walk, "timed_s", s.seconds)
        walk.in_tag = false
    elif step is LeapStep:
        var s := step as LeapStep
        _leg(walk, _point(walk, s.place, s.character), "mira", 0.0, where)
        _add(walk, "leaps", s.count)
    elif step is HuntStep:
        var s := step as HuntStep
        if s.fish != "" and not Fish.kinds.has(s.fish):
            problems.append("%s: no fish %s" % [where, s.fish])
        var at := _point(walk, s.place)
        if s.place == "":
            at = _nearest_ground(info, s.fish, walk.at)
            if at == Vector2.INF:
                problems.append("%s: no %s lives in %s" % [where, s.fish, walk.region])
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "catches", s.count)
        # (Any fish: the least filling but the sardine's, which comes in threes.)
        var food := Fish.kind_of(s.fish).food if Fish.kinds.has(s.fish) else 0.25
        walk.hunger.eat(s.count * food)
    elif step is GuardStep:
        var s := step as GuardStep
        _leg(walk, _point(walk, s.place), "mira", 0.0, where)
        _add(walk, "sharks", s.sharks)
        _add(walk, "timed_s", s.between * maxf(0.0, s.sharks - 1))
        var data: RegionData = info.data
        if not region.has_place(data.open_sea):
            problems.append("%s: %s has no open sea for the sharks" % [where, walk.region])
    elif step is BowRideStep:
        var s := step as BowRideStep
        var spec: CharacterData = info.character(s.boat)
        if (
            spec != null
            and (spec.kind != "boat" or (spec.route.is_empty() and not _sent_on(walk, s.boat)))
        ):
            problems.append("%s: %s is no boat under way" % [where, s.boat])
        _leg(walk, _where(walk, s.boat), "mira", 0.0, where)
        _add(walk, "bow", 1.0)
        _add(walk, "timed_s", s.seconds)
    elif step is CaveStep:
        _cave(walk, step as CaveStep, where)
    elif step is ChoiceStep:
        var s := step as ChoiceStep
        _leg(walk, _where(walk, s.speaker), "mira", 0.0, where)
        _add(walk, "choices", 1.0)
    else:
        notes.append("%s: a kind of step the checker does not know" % where)


## Into a cave, for its find: the mouth reachable, the find in it, the level.
func _cave(walk: Records.Walk, s: CaveStep, where: String) -> void:
    var caves: Caves = region_info(walk.region).caves
    var problems: Array[String] = walk.problems
    var cave := caves.cave(s.cave)
    if cave == null:
        problems.append("%s: no cave %s in %s" % [where, s.cave, walk.region])
        return
    var mouth := cave.nodes[cave.data.mouths[0]]
    var out := cave.outward[0]
    _check_approach(walk, mouth, out, "%s: the mouth of %s" % [where, s.cave])
    # Out in front of the mouth first, as Caves.approach sends her.
    _leg(walk, mouth + out * 25.0, "mira", 0.0, where)
    walk.at = mouth
    var find := -1
    for j in cave.data.find_kinds.size():
        if cave.data.find_kinds[j] == s.find:
            find = cave.data.find_nodes[j]
    if find < 0:
        problems.append(
            (
                "%s: the cave %s holds no %s (%s)"
                % [where, s.cave, s.find, ", ".join(cave.data.find_kinds)]
            )
        )
        return
    var inside := _cave_way(cave, cave.data.mouths[0], find)
    if inside == INF:
        problems.append("%s: no passage to the %s in %s" % [where, s.find, s.cave])
        return
    _add(walk, "cave_m", inside * 2.0 / walk.cave_pace())
    StepChecks.breath(walk, s, inside, where)
    var level := _level_before(walk.mission)
    if cave.data.level > level:
        walk.notes.append(
            (
                "%s: %s opens at level %d; the story before gives level %d"
                % [where, s.cave, cave.data.level, level]
            )
        )
    var spot := _spot(walk, "cave", mouth)
    spot.out = out


## The points Caves.approach sends Mira to before a mouth (out along its
## line, up to 40 m) lie at sea, and straight before it by water: a point
## ashore, or reached only round the cape, sends Mira along the coast or
## round the island (a start at the cave of Zlarin went round it).
func _check_approach(walk: Records.Walk, mouth: Vector2, out: Vector2, what: String) -> void:
    var region: Region = region_info(walk.region).region
    for metres: float in APPROACH:
        var point := mouth + out * metres
        if region.is_land(point):
            walk.problems.append("%s: %.0f m out in front of it is ashore" % [what, metres])
        elif not region.reaches(point, mouth):
            walk.problems.append("%s: no way by water from %.0f m in front of it" % [what, metres])
        elif region.way_length(point, mouth) > metres * 1.5 + 10.0:
            walk.notes.append(
                (
                    "%s: from %.0f m in front of it the way is %.0f m (round the coast)"
                    % [what, metres, region.way_length(point, mouth)]
                )
            )


## The length of the passages from one node of a cave to another (Dijkstra).
func _cave_way(cave: Cave, from: int, to: int) -> float:
    var best := {from: 0.0}
    var left: Array[int] = [from]
    while not left.is_empty():
        var nearest := 0
        for j in left.size():
            if float(best[left[j]]) < float(best[left[nearest]]):
                nearest = j
        var node := left[nearest]
        left.remove_at(nearest)
        if node == to:
            return best[node]
        for j in cave.neighbours[node].size():
            var other := cave.neighbours[node][j]
            var length := float(best[node]) + cave.lengths[node][j]
            if not best.has(other) or length < float(best[other]):
                best[other] = length
                left.append(other)
    return INF


## The level the story missions before give at the least (Records.level_before).
func _level_before(mission: Mission) -> int:
    return Records.level_before(catalog, mission)


func _nearest_ground(info: Records.RegionInfo, fish: String, from: Vector2) -> Vector2:
    var data: RegionData = info.data
    var region: Region = info.region
    var best := Vector2.INF
    for ground in data.grounds:
        if (fish == "" or ground.fish == fish) and region.has_place(ground.place):
            var at := region.place(ground.place)
            if best == Vector2.INF or at.distance_to(from) < best.distance_to(from):
                best = at
    return best


func _drifters_near(info: Records.RegionInfo, kind: String, at: Vector2, spread: float) -> int:
    var drifters: Drifters = info.drifters
    var all: PackedVector2Array = {
        "seahorse": drifters.seahorses,
        "pen_shell": drifters.pen_shells,
        "lobster": drifters.lobsters,
        "gorgonian": drifters.gorgonians,
    }[kind]
    var result := 0
    for one in all:
        if one.distance_to(at) < spread:
            result += 1
    return result


## What lies scattered around a place (to_sea with `clearance`, as the steps
## lay it) is at sea and can be reached from the place.
func _check_spread(
    walk: Records.Walk, at: Vector2, spread: float, clearance: float, what: String
) -> void:
    var region: Region = region_info(walk.region).region
    var land := 0
    var unreachable := 0
    var samples := 16
    for j in samples:
        var direction := Vector2.from_angle(j * TAU / samples)
        for share: float in [0.5, 1.0]:
            var point := at + direction * spread * share
            if region.is_land(point):
                land += 1
            var laid := region.to_sea(point, clearance)
            if _reach(region_info(walk.region), at, laid) == "no":
                unreachable += 1
    if unreachable > 0:
        walk.problems.append(
            (
                "%s: %d of %d spots around cannot be reached by water"
                % [what, unreachable, samples * 2]
            )
        )
    elif land > samples * 3 / 2:
        walk.notes.append(
            (
                "%s: %d of %d spots around are on land (laid along the coast)"
                % [what, land, samples * 2]
            )
        )


## One leg of the way: from where Mira is to `to`, at Mira's speed or at
## `speed` (who she leads or follows). Checks the way and its width, adds
## its features, and leaves Mira at `to`.
func _leg(walk: Records.Walk, to: Vector2, kind: String, speed: float, what: String) -> void:
    if to == Vector2.INF:
        return
    var info := region_info(walk.region)
    var region: Region = info.region
    var from: Vector2 = walk.at
    walk.at = to
    if from.distance_to(to) < 1.0:
        return
    var reach := _reach(info, from, to)
    if reach == "no":
        walk.problems.append("%s: no way by water from %s to %s" % [what, _fmt(from), _fmt(to)])
        return
    var points := PackedVector2Array([from])
    if reach == "narrow":
        points = _fine_way(info, from, to)
        walk.notes.append(
            (
                "%s: from %s to %s only through water narrower than the game's ways (%.0f m)"
                % [what, _fmt(from), _fmt(to), Region.NAV_CLEARANCE * 2.0]
            )
        )
        var spot := _spot(walk, "narrow_" + kind, to)
        spot.way = points
        spot.need = NEEDS[kind]
    else:
        points.append_array(region.way(from, to))
    var length := 0.0
    for j in range(1, points.size()):
        length += points[j - 1].distance_to(points[j])
    if reach == "yes" and length > DETOUR * from.distance_to(to) + 200.0:
        _detour(walk, info, from, to, length, what)
    # (Alone she swims at the speed the estimate fitted: a metre
    # costs her less hunger the faster she swims, Hunger.step.)
    var alone := 1.0 / maxf(0.05, float(costs.get("mira_m", 1.0 / MIRA_CRUISE)))
    # (From rest she speeds up slowly. Who she leads or follows is no faster
    # than she is: they wait for her.)
    var cruise := alone * walk.pace
    var by_herself := kind == "mira" or kind == "gathered"
    var seconds := length / cruise + MiraPace.start()
    if not by_herself:
        seconds = length / clampf(speed, 0.5, cruise)
    walk.hunger.swim(walk.region, points, length / seconds, what)
    if by_herself:
        # (In metres of the plays the costs were fitted to.)
        _add(walk, "mira_m", seconds * alone)
        if kind == "mira" and walk.mission.weather == "bura":
            var extra := _bura_extra(region, points, MIRA_CRUISE * walk.pace)
            _add(walk, "mira_m", extra * MIRA_CRUISE)
            walk.bura_s = walk.bura_s + extra
    else:
        _add(walk, "slow_s", seconds)
    var narrow := _narrowest(region, points, length) if reach == "yes" else Narrowest.new(0.0, to)
    if kind != "mira" and reach == "yes":
        walk.narrowest = minf(walk.narrowest, narrow.metres)
    var need: float = NEEDS[kind]
    if legs:
        print(
            (
                "      %-40s %-10s %6.0f m  narrowest %4.0f m at %s"
                % [what.left(40), kind, length, narrow.metres, _fmt(narrow.at)]
            )
        )
    if reach == "yes" and kind != "mira" and narrow.metres < need:
        walk.notes.append(
            (
                "%s: tight, %.0f m of water to the coast at %s (needs %.0f)"
                % [what, narrow.metres, _fmt(narrow.at), need]
            )
        )
        var spot := _spot(walk, kind, narrow.at)
        spot.way = points
        spot.width = narrow.metres
        spot.need = need


## Where Mira, swimming from `from` to somebody at `to` who swims to her at
## `speed`, meets them: along the way by water, at her share of the speeds.
func _meeting(region: Region, from: Vector2, to: Vector2, speed: float, pace: float) -> Vector2:
    if not region.reaches(from, to):
        return to
    var points := PackedVector2Array([from])
    points.append_array(region.way(from, to))
    var length := 0.0
    for j in range(1, points.size()):
        length += points[j - 1].distance_to(points[j])
    var left := length * MIRA_CRUISE * pace / (MIRA_CRUISE * pace + speed)
    for j in range(1, points.size()):
        var piece := points[j - 1].distance_to(points[j])
        if piece >= left:
            return points[j - 1].lerp(points[j], left / maxf(piece, 0.001))
        left -= piece
    return to


func _fmt(point: Vector2) -> String:
    return "(%.0f, %.0f)" % [point.x, point.y]


## A risky spot at `at`, of the step being walked (added to `spots`).
func _spot(walk: Records.Walk, kind: String, at: Vector2) -> Records.Spot:
    var spot := Records.Spot.new()
    spot.kind = kind
    spot.mission = walk.mission.id
    spot.pick = walk.pick
    spot.step = walk.index
    spot.region = walk.region
    spot.at = at
    spots.append(spot)
    return spot


## The least distance to the coast along a way (Region.distance, every 8 m),
## away from its ends.
func _narrowest(region: Region, points: PackedVector2Array, length: float) -> Narrowest:
    var least := INF
    var where := points[0]
    var along := 0.0
    for j in range(1, points.size()):
        var a := points[j - 1]
        var b := points[j]
        var piece := a.distance_to(b)
        var samples := maxi(1, ceili(piece / 8.0))
        for k in samples:
            var t := float(k) / samples
            var at_along := along + piece * t
            if at_along < END_ROOM or at_along > length - END_ROOM:
                continue
            var point := a.lerp(b, t)
            var d := region.distance(point)
            if d < least:
                least = d
                where = point
        along += piece
    return Narrowest.new(least, where)


## The seconds the bura's push adds to a way swum at `speed` (Weather.push,
## in the mean of its gusts, with the lee of the land).
func _bura_extra(region: Region, points: PackedVector2Array, speed: float) -> float:
    var wind: Vector2 = Weather.WINDS["bura"]
    var extra := 0.0
    for j in range(1, points.size()):
        var a := points[j - 1]
        var b := points[j]
        var piece := a.distance_to(b)
        if piece < 0.1:
            continue
        var direction := (b - a) / piece
        var samples := maxi(1, ceili(piece / 16.0))
        for k in samples:
            var at := a.lerp(b, (k + 0.5) / samples)
            var lee := 1.0
            for shelter: Array in Weather.LEE:
                if region.is_land(at - wind * float(shelter[0])):
                    lee = float(shelter[1])
                    break
            var along := (wind * Weather.BURA_PUSH * MEAN_GUST * lee).dot(direction)
            var ds := piece / samples
            extra += ds / maxf(0.5, speed + along) - ds / speed
    return extra
