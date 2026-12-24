extends RefCounted

## The map of the missions for check_missions.gd: swims each mission through
## on the regions as data (the places, the ways by water, the caves, the
## small life), step by step, and sums up the features of its time. What it
## finds goes into the lists of problems and notes it is given, and the
## risky spots into `spots` (for fuzz_spots.gd).

## The half width of free water (metres from the coast, Region.distance, on
## its grid of 16 m) that each kind of leg needs. The ways of the bot keep 7 m
## (Region.clear_line), enough for Mira, for who follows 6 m behind her and for
## who she tows; the pod gathered keeps 8 to 18 m behind her, a little wider;
## a herded shoal spreads over about two thirds of its radius of 18 m.
const NEEDS := {"mira": 4.0, "companions": 7.0, "towed": 5.0, "gathered": 9.0, "shoal": 12.0}
## The ends of a leg may lie nearer the coast (a place in a bay, the giver by
## the shore): the width is measured this far from both ends.
const END_ROOM := 40.0
## The bura's push, in the mean of its gusts (Weather.push).
const MEAN_GUST := 0.75
## How fast Mira swims on a long way under the bot, for what depends on her
## speed itself (the bura's share, where she meets who comes to her), not on
## the cost of a metre fitted with the bot's detours (metres per second).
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

## A way by water this many times the straight line is asked whether water
## narrower than the bot's ways is much shorter (_detour).
const DETOUR := 1.6
const StepChecks := preload("res://dev/missions/step_checks.gd")
const HungerWalk := preload("res://dev/missions/hunger_walk.gd")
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

var catalog: Array[Mission] = []
## The costs of the estimate (estimate.json), seconds per unit of each feature.
var costs := {}
## Prints each leg (--legs).
var legs := false
## The tight legs and the caves, for fuzz_spots.gd.
var spots: Array[Dictionary] = []
## region id -> what the checks need of it (region_info).
var _regions := {}
## mission id -> the region it is offered in (start_region).
var _starts := {}


func _init(missions: Array[Mission]) -> void:
    catalog = missions


# --- The regions -------------------------------------------------------


func region_info(region_id: String) -> Dictionary:
    if not _regions.has(region_id):
        var data := Regions.data(region_id)
        var region := Region.load_region(region_id)
        var characters := {}
        for spec in data.characters:
            characters[spec.id] = spec
        var rng := RandomNumberGenerator.new()
        rng.seed = 1
        _regions[region_id] = {
            "data": data,
            "region": region,
            "caves": Caves.new(region),
            "characters": characters,
            "drifters": Drifters.new(region, data, rng),
            "water": _label_water(region),
            "fine": _fine_nav(region),
        }
    return _regions[region_id]


## The bodies of water of a region at Mira's scale: each cell of the grid of
## distances (Region.GRID) at sea gets the number of the body it belongs to
## (joined to its eight neighbours), the land -1. A channel too narrow for the
## ways of the bot (Region.NAV_CLEARANCE) still joins two bodies here.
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
## ways of the bot.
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
## A way round, while water too narrow for the bot's ways (a strait the map
## at its scale makes narrow) would be much shorter: the bot swims round, and
## may turn back hungry before it arrives. Such a strait is widened in
## dev/map/make_region.py ("open").
func _detour(
    walk: Dictionary, info: Dictionary, from: Vector2, to: Vector2, length: float, what: String
) -> void:
    var fine := _fine_way(info, from, to)
    var short := 0.0
    for j in range(1, fine.size()):
        short += fine[j - 1].distance_to(fine[j])
    if short < length * 0.7:
        var ways := "%.0f m round, %.0f m through narrow water" % [length, short]
        (walk["notes"] as Array[String]).append(
            "%s: from %s to %s, %s: a strait to widen" % [what, _fmt(from), _fmt(to), ways]
        )


func _fine_way(info: Dictionary, a: Vector2, b: Vector2) -> PackedVector2Array:
    var region: Region = info["region"]
    var nav: AStarGrid2D = info["fine"]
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
func _water_of(info: Dictionary, point: Vector2) -> int:
    var region: Region = info["region"]
    var labels: PackedInt32Array = info["water"]
    var cell := _water_cell(info, point)
    return labels[cell.y * region.grid_size.x + cell.x]


## The nearest cell of the grid at sea to a point (the point's own if none is near).
func _water_cell(info: Dictionary, point: Vector2) -> Vector2i:
    var region: Region = info["region"]
    var labels: PackedInt32Array = info["water"]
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
## narrow for the bot's ways: the way falls back to a straight line, and she
## slides along the coast) or "no".
func _reach(info: Dictionary, a: Vector2, b: Vector2) -> String:
    var region: Region = info["region"]
    if region.reaches(a, b):
        return "yes"
    var from := _water_of(info, a)
    return "narrow" if from >= 0 and from == _water_of(info, b) else "no"


## The region a mission is offered in, where Mira starts (as play_mission.gd
## builds it): the giver's, for a giver of several regions the one the mission
## names or of its first place, never one the giver only visits.
func start_region(mission: Mission) -> String:
    if not _starts.has(mission.id):
        _starts[mission.id] = _find_start_region(mission)
    return _starts[mission.id]


func _find_start_region(mission: Mission) -> String:
    var homes: Array[String] = []
    for region_id in Regions.of_character(mission.giver):
        var spec: CharacterData = region_info(region_id)["characters"][mission.giver]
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


## Where somebody is in a region (a moved home first), INF if not there.
func _where(walk: Dictionary, name: String) -> Vector2:
    var moved: Dictionary = walk["moved"]
    if moved.has(name):
        return moved[name]
    var info := region_info(walk["region"])
    var spec: CharacterData = info["characters"].get(name)
    if spec == null:
        return Vector2.INF
    var region: Region = info["region"]
    var data: RegionData = info["data"]
    if not spec.route.is_empty() and region.has_place(spec.route[0]):
        return region.place(spec.route[0])
    var home := spec.home if spec.home != "" else data.home
    return region.place(home) if region.has_place(home) else Vector2.INF


## The region a step is played in, as Regions.of_step decides it: the first
## name of the step (a place or somebody) that this region does not have.
func _step_region(region_id: String, step: MissionStep) -> String:
    var info := region_info(region_id)
    var region: Region = info["region"]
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
            if region.has_place(name) or info["characters"].has(name):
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
) -> Dictionary:
    var region_id := start_region(mission)
    var walk := {
        "mission": mission,
        "pick": pick,
        "region": region_id,
        "at": Vector2.INF,
        "moved": {},
        "features": {"intercept": 1.0},
        "bura_s": 0.0,
        "index": 0,
        "problems": problems,
        "notes": notes,
    }
    walk["hunger"] = HungerWalk.Tape.new()
    var giver := start if start != Vector2.INF else _where(walk, mission.giver)
    if giver == Vector2.INF:
        problems.append("the giver %s is not in %s" % [mission.giver, region_id])
        var data: RegionData = region_info(region_id)["data"]
        giver = (region_info(region_id)["region"] as Region).place(data.home)
    walk["at"] = giver
    var steps: Array[MissionStep] = mission.steps.duplicate()
    var k := 0
    while k < steps.size():
        var step := steps[k]
        walk["index"] = k
        _go_to_region(walk, _step_region(walk["region"], step))
        _check_names(walk, step)
        # (Where the step begins, for fuzz_spots.gd to replay it from there.)
        walk["step_at"] = walk["at"]
        walk["narrowest"] = INF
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
    walk["steps_walked"] = steps
    HungerWalk.finish(self, walk)
    return walk


func _add(walk: Dictionary, feature: String, amount: float) -> void:
    var features: Dictionary = walk["features"]
    features[feature] = float(features.get(feature, 0.0)) + amount
    if feature in SPENT and walk.has("hunger"):
        var may_hunt: bool = feature != "cave_m" and not walk.get("in_tag", false)
        var where := "step %d" % walk["index"]
        var seconds := amount * float(costs.get(feature, 0.0))
        (walk["hunger"] as HungerWalk.Tape).stay(
            walk["region"], walk["at"], seconds, may_hunt, where
        )


## The journeys to another region: out by the exits, by the regions between.
func _go_to_region(walk: Dictionary, to_id: String) -> void:
    var guard := 0
    while walk["region"] != to_id and guard < 8:
        guard += 1
        var from_id: String = walk["region"]
        var next := Regions.next_on_way(from_id, to_id, Regions.ids())
        var data: RegionData = region_info(from_id)["data"]
        if next == "" or not data.exits.has(next):
            (walk["problems"] as Array[String]).append(
                "step %d: no route from %s to %s" % [walk["index"], from_id, to_id]
            )
            walk["region"] = to_id
            walk["at"] = _home_of_region(to_id)
            return
        var region: Region = region_info(from_id)["region"]
        var exit_place: String = data.exits[next]
        if not region.has_place(exit_place):
            (walk["problems"] as Array[String]).append(
                "%s: the exit to %s, %s, is no place" % [from_id, next, exit_place]
            )
        else:
            _leg(walk, region.place(exit_place), "mira", 0.0, "to the route to %s" % next)
        _add(walk, "journeys", 1.0)
        var arrival := Journey.arrival_of(next, from_id)
        walk["region"] = next
        walk["at"] = (region_info(next)["region"] as Region).to_sea(arrival)
        walk["moved"] = {}


func _home_of_region(region_id: String) -> Vector2:
    var data: RegionData = region_info(region_id)["data"]
    return (region_info(region_id)["region"] as Region).place(data.home)


## Every place and somebody the step names is in the region it runs in.
func _check_names(walk: Dictionary, step: MissionStep) -> void:
    var info := region_info(walk["region"])
    var region: Region = info["region"]
    var problems: Array[String] = walk["problems"]
    var where := "step %d (%s)" % [walk["index"], _kind(step)]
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
                            walk["region"],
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
            if str(name) == "" or info["characters"].has(str(name)):
                continue
            # A speaker may speak from anywhere only if they live somewhere.
            if field == "speaker" and not Regions.of_character(str(name)).is_empty():
                problems.append("%s: the speaker %s is not in %s" % [where, name, walk["region"]])
                continue
            problems.append("%s: %s %s is not in %s" % [where, field, name, walk["region"]])


func _kind(step: MissionStep) -> String:
    var path: String = (step.get_script() as Script).resource_path
    return path.get_file().trim_suffix("_step.gd")


## A place by name, or where somebody is; INF (and an error made already) if neither.
func _point(walk: Dictionary, place: String, character: String = "") -> Vector2:
    var region: Region = region_info(walk["region"])["region"]
    if place != "" and region.has_place(place):
        return region.place(place)
    if character != "":
        return _where(walk, character)
    return Vector2.INF


## One step: the legs Mira swims, the checks of the step's kind, its features.
func _step(walk: Dictionary, step: MissionStep) -> void:
    var info := region_info(walk["region"])
    var region: Region = info["region"]
    var problems: Array[String] = walk["problems"]
    var notes: Array[String] = walk["notes"]
    var where := "step %d (%s)" % [walk["index"], _kind(step)]
    if step is SwimToStep:
        var s := step as SwimToStep
        _leg(walk, _point(walk, s.place, s.character), "mira", 0.0, where)
    elif step is CollectStep:
        var s := step as CollectStep
        var at := _point(walk, s.place)
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "items", s.count)
        _add(walk, "collect_m", sqrt(s.count * PI) * s.spread * 0.75 + s.spread)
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
        _add(walk, "find_m", s.spread)
        if at != Vector2.INF:
            _check_spread(walk, at, s.spread, 8.0, "%s: %s hiding" % [where, s.character])
            walk["moved"][s.character] = at
    elif step is FollowStep:
        var s := step as FollowStep
        var spec: CharacterData = info["characters"].get(s.leader)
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
            walk["moved"][s.leader] = _point(walk, s.route[-1])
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
                if them != Vector2.INF and them.distance_to(walk["at"]) > 60.0:
                    var meet := _meeting(region, walk["at"], them, speed)
                    _leg(walk, meet, "mira", 0.0, "%s: to meet %s" % [where, id])
                    break
        var to := _point(walk, s.place, s.to_character)
        _leg(walk, to, "companions", speed, "%s: leading %s" % [where, ", ".join(s.companions)])
        if to != Vector2.INF:
            for id in s.companions:
                walk["moved"][id] = to
    elif step is HerdStep:
        var s := step as HerdStep
        _leg(walk, _point(walk, s.from), "mira", 0.0, where)
        if not Fish.KINDS.has(s.fish):
            problems.append("%s: no fish %s" % [where, s.fish])
        _leg(walk, _point(walk, s.to), "shoal", Shoal.HERD_SPEED, "%s: herding" % where)
    elif step is GatherStep:
        var s := step as GatherStep
        var left: Array[Vector2] = []
        for place in s.places:
            if region.has_place(place):
                left.append(region.place(place))
        var gathered := false
        while not left.is_empty():
            var nearest := 0
            for j in left.size():
                if left[j].distance_to(walk["at"]) < left[nearest].distance_to(walk["at"]):
                    nearest = j
            var kind := "gathered" if gathered else "mira"
            _leg(walk, left[nearest], kind, 0.0, "%s: to a group" % where)
            gathered = true
            left.remove_at(nearest)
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
        elif not info["characters"].has(s.to_character):
            pass  # (_check_names says so.)
    elif step is StayNearStep:
        var s := step as StayNearStep
        var at := _point(walk, s.route[0] if not s.route.is_empty() else "", s.character)
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "timed_s", s.seconds)
        if not s.route.is_empty():
            walk["moved"][s.character] = _point(walk, s.route[-1])
            walk["at"] = walk["moved"][s.character]
    elif step is TagStep:
        var s := step as TagStep
        _leg(walk, _point(walk, s.place), "mira", 0.0, where)
        walk["in_tag"] = true
        _add(walk, "timed_s", s.seconds)
        walk["in_tag"] = false
    elif step is LeapStep:
        var s := step as LeapStep
        _leg(walk, _point(walk, s.place, s.character), "mira", 0.0, where)
        _add(walk, "leaps", s.count)
    elif step is HuntStep:
        var s := step as HuntStep
        if s.fish != "" and not Fish.KINDS.has(s.fish):
            problems.append("%s: no fish %s" % [where, s.fish])
        var at := _point(walk, s.place)
        if s.place == "":
            at = _nearest_ground(info, s.fish, walk["at"])
            if at == Vector2.INF:
                problems.append("%s: no %s lives in %s" % [where, s.fish, walk["region"]])
        _leg(walk, at, "mira", 0.0, where)
        _add(walk, "catches", s.count)
        # (Any fish: the least filling but the sardine's, which comes in threes.)
        var food: float = Fish.KINDS[s.fish]["food"] if Fish.KINDS.has(s.fish) else 0.25
        (walk["hunger"] as HungerWalk.Tape).eat(s.count * food)
    elif step is GuardStep:
        var s := step as GuardStep
        _leg(walk, _point(walk, s.place), "mira", 0.0, where)
        _add(walk, "sharks", s.sharks)
        _add(walk, "timed_s", s.between * maxf(0.0, s.sharks - 1))
        var data: RegionData = info["data"]
        if not region.has_place(data.open_sea):
            problems.append("%s: %s has no open sea for the sharks" % [where, walk["region"]])
    elif step is BowRideStep:
        var s := step as BowRideStep
        var spec: CharacterData = info["characters"].get(s.boat)
        if spec != null and (spec.kind != "boat" or spec.route.is_empty()):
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
func _cave(walk: Dictionary, s: CaveStep, where: String) -> void:
    var caves: Caves = region_info(walk["region"])["caves"]
    var problems: Array[String] = walk["problems"]
    var cave := caves.cave(s.cave)
    if cave == null:
        problems.append("%s: no cave %s in %s" % [where, s.cave, walk["region"]])
        return
    var mouth := cave.nodes[cave.data.mouths[0]]
    var out := cave.outward[0]
    # Out in front of the mouth first, as Caves.approach sends her.
    _leg(walk, mouth + out * 25.0, "mira", 0.0, where)
    walk["at"] = mouth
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
    _add(walk, "cave_m", inside * 2.0)
    var level := _level_before(walk["mission"])
    if cave.data.level > level:
        (walk["notes"] as Array[String]).append(
            (
                "%s: %s opens at level %d; the story before gives level %d"
                % [where, s.cave, cave.data.level, level]
            )
        )
    (
        spots
        . append(
            {
                "kind": "cave",
                "mission": (walk["mission"] as Mission).id,
                "pick": walk["pick"],
                "step": walk["index"],
                "region": walk["region"],
                "at": [mouth.x, mouth.y],
                "out": [out.x, out.y],
                "step_at": [(walk["step_at"] as Vector2).x, (walk["step_at"] as Vector2).y],
            }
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


## The level the story missions before give at the least (no errands, no swimming).
func _level_before(mission: Mission) -> int:
    var experience := Experience.new()
    for one in catalog:
        if (
            one.story
            and (one.chapter < mission.chapter or one.number < mission.number)
            and one != mission
        ):
            experience.add(one.xp)
    return experience.level


func _nearest_ground(info: Dictionary, fish: String, from: Vector2) -> Vector2:
    var data: RegionData = info["data"]
    var region: Region = info["region"]
    var best := Vector2.INF
    for ground in data.grounds:
        if (fish == "" or ground.fish == fish) and region.has_place(ground.place):
            var at := region.place(ground.place)
            if best == Vector2.INF or at.distance_to(from) < best.distance_to(from):
                best = at
    return best


func _drifters_near(info: Dictionary, kind: String, at: Vector2, spread: float) -> int:
    var drifters: Drifters = info["drifters"]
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
    walk: Dictionary, at: Vector2, spread: float, clearance: float, what: String
) -> void:
    var region: Region = region_info(walk["region"])["region"]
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
            if _reach(region_info(walk["region"]), at, laid) == "no":
                unreachable += 1
    if unreachable > 0:
        (walk["problems"] as Array[String]).append(
            (
                "%s: %d of %d spots around cannot be reached by water"
                % [what, unreachable, samples * 2]
            )
        )
    elif land > samples * 3 / 2:
        (walk["notes"] as Array[String]).append(
            (
                "%s: %d of %d spots around are on land (laid along the coast)"
                % [what, land, samples * 2]
            )
        )


## One leg of the way: from where Mira is to `to`, at Mira's speed or at
## `speed` (who she leads or follows). Checks the way and its width, adds
## its features, and leaves Mira at `to`.
func _leg(walk: Dictionary, to: Vector2, kind: String, speed: float, what: String) -> void:
    if to == Vector2.INF:
        return
    var info := region_info(walk["region"])
    var region: Region = info["region"]
    var from: Vector2 = walk["at"]
    walk["at"] = to
    if from.distance_to(to) < 1.0:
        return
    var reach := _reach(info, from, to)
    if reach == "no":
        (walk["problems"] as Array[String]).append(
            "%s: no way by water from %s to %s" % [what, _fmt(from), _fmt(to)]
        )
        return
    var points := PackedVector2Array([from])
    if reach == "narrow":
        points = _fine_way(info, from, to)
        (walk["notes"] as Array[String]).append(
            (
                "%s: from %s to %s only through water narrower than the bot's ways (%.0f m)"
                % [what, _fmt(from), _fmt(to), Region.NAV_CLEARANCE * 2.0]
            )
        )
        (
            spots
            . append(
                {
                    "kind": "narrow_" + kind,
                    "mission": (walk["mission"] as Mission).id,
                    "pick": walk["pick"],
                    "step": walk["index"],
                    "region": walk["region"],
                    "at": [to.x, to.y],
                    "way": _flatten(points),
                    "width": 0.0,
                    "need": NEEDS[kind],
                    "step_at": [(walk["step_at"] as Vector2).x, (walk["step_at"] as Vector2).y],
                }
            )
        )
    else:
        points.append_array(region.way(from, to))
    var length := 0.0
    for j in range(1, points.size()):
        length += points[j - 1].distance_to(points[j])
    if reach == "yes" and length > DETOUR * from.distance_to(to) + 200.0:
        _detour(walk, info, from, to, length, what)
    # (Alone she swims at the speed the estimate fitted to the bot: a metre
    # costs her less hunger the faster she swims, Hunger.step.)
    var alone := 1.0 / maxf(0.05, float(costs.get("mira_m", 1.0 / MIRA_CRUISE)))
    var pace := alone if kind == "mira" or kind == "gathered" else speed
    (walk["hunger"] as HungerWalk.Tape).swim(walk["region"], points, pace, what)
    if kind == "mira":
        _add(walk, "mira_m", length)
        if (walk["mission"] as Mission).weather == "bura":
            var extra := _bura_extra(region, points, MIRA_CRUISE)
            _add(walk, "mira_m", extra * MIRA_CRUISE)
            walk["bura_s"] = float(walk["bura_s"]) + extra
    elif kind == "gathered":
        _add(walk, "mira_m", length)
    else:
        _add(walk, "slow_s", length / maxf(0.5, speed))
    var narrow := _narrowest(region, points, length) if reach == "yes" else [0.0, to]
    if kind != "mira" and reach == "yes":
        walk["narrowest"] = minf(float(walk.get("narrowest", INF)), float(narrow[0]))
    var need: float = NEEDS[kind]
    if legs:
        print(
            (
                "      %-40s %-10s %6.0f m  narrowest %4.0f m at %s"
                % [what.left(40), kind, length, narrow[0], _fmt(narrow[1])]
            )
        )
    if reach == "yes" and kind != "mira" and float(narrow[0]) < need:
        (walk["notes"] as Array[String]).append(
            (
                "%s: tight, %.0f m of water to the coast at %s (needs %.0f)"
                % [what, narrow[0], _fmt(narrow[1]), need]
            )
        )
        (
            spots
            . append(
                {
                    "kind": kind,
                    "mission": (walk["mission"] as Mission).id,
                    "pick": walk["pick"],
                    "step": walk["index"],
                    "region": walk["region"],
                    "at": [narrow[1].x, narrow[1].y],
                    "way": _flatten(points),
                    "width": narrow[0],
                    "need": need,
                    "step_at": [(walk["step_at"] as Vector2).x, (walk["step_at"] as Vector2).y],
                }
            )
        )


## Where Mira, swimming from `from` to somebody at `to` who swims to her at
## `speed`, meets them: along the way by water, at her share of the speeds.
func _meeting(region: Region, from: Vector2, to: Vector2, speed: float) -> Vector2:
    if not region.reaches(from, to):
        return to
    var points := PackedVector2Array([from])
    points.append_array(region.way(from, to))
    var length := 0.0
    for j in range(1, points.size()):
        length += points[j - 1].distance_to(points[j])
    var left := length * MIRA_CRUISE / (MIRA_CRUISE + speed)
    for j in range(1, points.size()):
        var piece := points[j - 1].distance_to(points[j])
        if piece >= left:
            return points[j - 1].lerp(points[j], left / maxf(piece, 0.001))
        left -= piece
    return to


func _fmt(point: Vector2) -> String:
    return "(%.0f, %.0f)" % [point.x, point.y]


func _flatten(points: PackedVector2Array) -> Array:
    var result := []
    for point in points:
        result.append([snappedf(point.x, 0.1), snappedf(point.y, 0.1)])
    return result


## The least distance to the coast along a way (Region.distance, every 8 m),
## away from its ends: [metres, where].
func _narrowest(region: Region, points: PackedVector2Array, length: float) -> Array:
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
    return [least, where]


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
