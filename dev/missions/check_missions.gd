extends "res://dev/rules/rule_test.gd"

## The static checker of the missions (CONTRIBUTING.md, "Testing"):
## in seconds, without playing, it reads every mission, the regions and the
## ways by water, and finds what a player could not finish, or would drag:
##
## 1. References: places, characters, caves, fish, givers, flags, `after`,
##    `region` exist, and where the step runs.
## 2. Ways: from where Mira is (by the giver, or where the step before left
##    her) to each target there is a way by water, across the journeys too.
## 3. Width: the water along a way is wide enough for who swims it (a guided
##    calf, a herded shoal, the dolphins gathered); through each tight spot a
##    mini-bot swims, from a few headings (dev/rules/mini_bot.gd).
## 4. Time: an estimate of each mission, from the lengths of its ways and the
##    speeds (Mira's, the companions', the shoal's), the seconds the data fix
##    (tag, stay near, bow ride) and fixed costs per step; flagged outside
##    3 to 8 minutes (DESIGN.md), an error past TOO_LONG. The costs
##    (estimate.json) were once fitted to whole plays of 113 missions.
## 5. Stuck spots: the things, the hidden, the people to rescue and the cave
##    mouths lie at sea and can be reached; the small life to count is there.
## 6. Weather: the time the bura's push adds to each leg (with the lee).
## 7. The chain: the story missions of each chapter in order, their `after`,
##    the reputation they need reachable from the rewards before them (story
##    and errands, on each path of the choices), and the flags of the choices
##    used by some mission.
## 8. Hunger: Mira's fullness carried through each mission, eating at the
##    fishing grounds near the way (hunger_walk.gd); where
##    she runs empty is an error.
##
## Errors fail the run (exit 1); warnings and the estimate only print.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/check_missions.gd -- \\
##     [--mission=<id>[,<id>...]] [--legs]
##     [--shard=<i>/<n>] [--pace=few|typical|many]
## `--legs` prints each leg of each mission; `--pace` asks how long a child of
## fewer or more strokes than the typical one would take.

const ESTIMATE := "res://dev/missions/estimate.json"
## DESIGN.md: a mission takes three to eight minutes.
const SHORTEST := 180.0
const LONGEST := 480.0
## Longer than this, story or errand, is an error: no child stays with it.
const TOO_LONG := 900.0
## Spots of one kind nearer than this are one spot.
const SPOT_APART := 60.0
## A mini-bot swims this far of the way before and after a tight spot (metres),
## at least this fast in all (metres a second), and starts this much askew.
const SPOT_REACH := 60.0
const SPOT_LEAST_SPEED := 2.0
const SPOT_ASKEW: Array[float] = [-1.0, 0.0, 1.0]
const WEATHERS := ["", "bura", "jugo", "night"]

const MiraPace := preload("res://dev/missions/mira_pace.gd")
const MissionWalk := preload("res://dev/missions/mission_walk.gd")
const Records := preload("res://dev/missions/walk_records.gd")
const ChainWalk := preload("res://dev/missions/chain_walk.gd")
const MiniBot := preload("res://dev/rules/mini_bot.gd")

var _catalog: Array[Mission] = []
var _by_id := {}
## The missions swum through on the regions (mission_walk.gd).
var _map: MissionWalk = null
## The costs of the estimate (estimate.json).
var _costs := {}
var _hunger_share := 0.0
var _errors := 0
var _pods_of_the_game: Array[String] = []
var _warnings := 0


func _initialize() -> void:
    var only := PackedStringArray()
    var legs := false
    # (Side by side: shard i of n checks every n-th mission from the i-th, and
    # shard n of n only what is of the whole catalog: the chain, the places.)
    var shard := -1
    var shards := 0
    for arg in arguments:
        if arg.begins_with("--mission="):
            only = arg.trim_prefix("--mission=").split(",")
        elif arg == "--legs":
            legs = true
        elif arg.begins_with("--pace="):
            MiraPace.pace = arg.trim_prefix("--pace=")
        elif arg.begins_with("--shard="):
            var parts := arg.trim_prefix("--shard=").split("/")
            shard = int(parts[0])
            shards = int(parts[1])
    var started := Time.get_ticks_msec()
    _catalog = MissionRunner.load_catalog()
    _map = MissionWalk.new(_catalog)
    _map.legs = legs
    for mission in _catalog:
        _by_id[mission.id] = mission
    _read_costs()
    _map.costs = _costs
    var features := {}
    for k in _catalog.size():
        var mission := _catalog[k]
        if not only.is_empty() and not only.has(mission.id):
            continue
        if shards > 0 and k % shards != shard:
            continue
        features[mission.id] = _check_mission(mission)
    if only.is_empty() and (shards == 0 or shard == shards):
        var chain := ChainWalk.new(_catalog, _map, _all_flags(), _all_pods())
        chain.check()
        _errors += chain.errors
        _warnings += chain.warnings
        _check_places()
    if shards == 0 or shard < shards:
        _swim_through_spots()
    print(
        (
            "\n%d missions, %d errors, %d warnings, in %.1f s"
            % [features.size(), _errors, _warnings, (Time.get_ticks_msec() - started) / 1000.0]
        )
    )
    failures = _errors
    finish()


## One spot of each kind at each place (within SPOT_APART): the Ilovik
## channel is on the way of a dozen missions, and is swum once for Mira
## alone, once for companions.
func _distinct_spots() -> Array[Records.Spot]:
    var result: Array[Records.Spot] = []
    for spot in _map.spots:
        var seen := false
        for other in result:
            if (
                other.kind == spot.kind
                and other.region == spot.region
                and other.at.distance_to(spot.at) < SPOT_APART
            ):
                seen = true
                break
        if not seen:
            result.append(spot)
    return result


## A mini-bot through each tight spot of the missions checked, along the way
## of its leg, from SPOT_REACH before it to as far after it: not through is an
## error. (The caves: dev/rules/test_caves.gd.)
func _swim_through_spots() -> void:
    var swum := 0
    var started := Time.get_ticks_msec()
    for spot in _distinct_spots():
        if spot.is_cave() or spot.way.size() < 2:
            continue
        var region: Region = _map.region_info(spot.region).region
        var ends := _around(spot)
        var metres := region.way_length(ends[0], ends[1])
        if metres < 1.0:
            continue
        swum += 1
        for askew in SPOT_ASKEW:
            var mira := Swimmer.new()
            mira.position = region.to_sea(ends[0], 2.0)
            var ahead := ends[1] - ends[0]
            mira.heading = atan2(ahead.x, ahead.y) + askew
            var longest := 30.0 + metres / SPOT_LEAST_SPEED
            var took := MiniBot.new().swim(mira, region, ends[1], 12.0, longest)
            if took < INF:
                continue
            _errors += 1
            print(
                (
                    (
                        "ERROR: %s, step %d (%s): stuck at (%.0f, %.0f) in %s,"
                        + " by the tight spot (%.0f, %.0f)"
                    )
                    % [
                        spot.mission,
                        spot.step,
                        spot.kind,
                        mira.position.x,
                        mira.position.y,
                        spot.region,
                        spot.at.x,
                        spot.at.y
                    ]
                )
            )
            break
    print(
        (
            "  %d tight spots swum through by a mini-bot in %.1f s"
            % [swum, (Time.get_ticks_msec() - started) / 1000.0]
        )
    )


## The points SPOT_REACH before and after the spot along the way of its leg.
func _around(spot: Records.Spot) -> Array[Vector2]:
    var way := spot.way
    var length := 0.0
    var middle := 0.0
    var nearest := INF
    for j in range(1, way.size()):
        var on := Geometry2D.get_closest_point_to_segment(spot.at, way[j - 1], way[j])
        if on.distance_to(spot.at) < nearest:
            nearest = on.distance_to(spot.at)
            middle = length + way[j - 1].distance_to(on)
        length += way[j - 1].distance_to(way[j])
    return [_along(way, middle - SPOT_REACH), _along(way, middle + SPOT_REACH)]


static func _along(way: PackedVector2Array, metres: float) -> Vector2:
    var left := maxf(0.0, metres)
    for j in range(1, way.size()):
        var piece := way[j - 1].distance_to(way[j])
        if left <= piece and piece > 0.0:
            return way[j - 1].lerp(way[j], left / piece)
        left -= piece
    return way[way.size() - 1]


# --- One mission -----------------------------------------------------------


## Checks one mission on each path of its choices; returns the features of
## the slower path (for the estimate).
func _check_mission(mission: Mission) -> Dictionary:
    var problems: Array[String] = []
    var notes: Array[String] = []
    _check_header(mission, problems, notes)
    var paths := [0]
    for step in mission.steps:
        if step is ChoiceStep:
            paths = [0, 1]
    # A giver who sails a route (a boat) offers it wherever it is: the mean
    # over the places of its route.
    var starts: Array[Vector2] = [Vector2.INF]
    var start_region := _map.start_region(mission)
    var giver_spec := _map.region_info(start_region).character(mission.giver)
    if giver_spec != null and not giver_spec.route.is_empty():
        var region := _map.region_info(start_region).region
        starts.clear()
        for place in giver_spec.route:
            if region.has_place(place):
                starts.append(region.place(place))
    var slowest := {}
    var times: Array[float] = []
    var bura := ""
    for pick: int in paths:
        var walk: Records.Walk = null
        var mean := {}
        for start in starts:
            walk = _map.walk(mission, pick, problems, notes, start)
            if walk == null:
                # (A script error, printed above: Godot goes on, the check must not pass.)
                print("%s: the walk failed (a script error above)" % mission.id)
                _errors += 1
                return {}
            var features := walk.features
            for feature: String in features:
                mean[feature] = (
                    float(mean.get(feature, 0.0)) + float(features[feature]) / starts.size()
                )
        walk.features = mean
        var seconds := _estimate(walk.features)
        times.append(seconds)
        if slowest.is_empty() or seconds > _estimate(slowest):
            slowest = walk.features
        if walk.bura_s > 0.5 and pick == 0:
            bura = "    note: the bura adds %.0f s" % walk.bura_s
    var estimate := _estimate(slowest)
    var flag := ""
    if estimate < SHORTEST:
        flag = "  short"
    elif estimate > LONGEST:
        flag = "  LONG"
    var both := " (answers %.0f / %.0f s)" % [times[0], times[1]] if times.size() == 2 else ""
    print(
        (
            "%-32s ch %d %-6s %4.0f s%s%s"
            % [
                mission.id,
                mission.chapter,
                "story" if mission.story else "errand",
                estimate,
                both,
                flag
            ]
        )
    )
    if bura != "":
        print(bura)
    if estimate > TOO_LONG:
        problems.append(
            "the estimate, %.0f s, is longer than %.0f s: shorten its legs" % [estimate, TOO_LONG]
        )
    if estimate > LONGEST or estimate < SHORTEST:
        # (Errands may be short: a quick favour; only the story missions warn.)
        if mission.story:
            _warnings += 1
    for problem in _unique(problems):
        print("    ERROR: %s" % problem)
        _errors += 1
    for note in _unique(notes):
        print("    warning: %s" % note)
        _warnings += 1
    return slowest


static func _unique(lines: Array[String]) -> Array[String]:
    var result: Array[String] = []
    for line in lines:
        if not result.has(line):
            result.append(line)
    return result


## What the mission itself names: the giver, the gates, the region, the weather.
func _check_header(mission: Mission, problems: Array[String], notes: Array[String]) -> void:
    if Regions.of_character(mission.giver).is_empty():
        problems.append("the giver %s lives in no region" % mission.giver)
    if mission.after != "" and not _by_id.has(mission.after):
        problems.append("after: no mission %s" % mission.after)
    for region_id: String in [mission.region, mission.opens_region]:
        if region_id != "" and not Regions.ids().has(region_id):
            problems.append("no region %s" % region_id)
    if not mission.weather in WEATHERS:
        problems.append("no weather %s" % mission.weather)
    if mission.pod != "" and mission.pod != "all" and not _all_pods().has(mission.pod):
        problems.append("no pod %s" % mission.pod)
    if mission.reputation < 1 or mission.reputation > Reputation.STARTS.size():
        problems.append("no reputation step %d" % mission.reputation)
    var set_flags := _all_flags()
    for flag in mission.requires_flags:
        if not set_flags.has(flag):
            problems.append("requires_flags: no choice sets %s" % flag)
    for flag in mission.excludes_flags:
        if not set_flags.has(flag):
            notes.append("excludes_flags: no choice sets %s" % flag)
    if mission.steps.is_empty():
        problems.append("no steps")


## The pods: Mira's and the other two (Pods.ALL), and those of the regions.
## (Read once: the data of the regions, not held by anyone, is read from the
## disk each time, and the chain asks on every path.)
func _all_pods() -> Array[String]:
    if _pods_of_the_game.is_empty():
        _pods_of_the_game = _read_pods()
    return _pods_of_the_game


func _read_pods() -> Array[String]:
    var result: Array[String] = []
    result.assign(Pods.ALL)
    for region_id in Regions.ids():
        for pod: String in Regions.data(region_id).pod_homes:
            if not result.has(pod):
                result.append(pod)
    return result


## The flags any choice sets: flag -> the mission of the choice.
func _all_flags() -> Dictionary:
    var result := {}
    for mission in _catalog:
        for step in mission.steps:
            if step is ChoiceStep:
                for option in (step as ChoiceStep).options:
                    result[option.flag] = mission.id
    return result


# --- The estimate ------------------------------------------------------------


func _read_costs() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ESTIMATE))
    if not parsed is Dictionary:
        push_error("Cannot read %s" % ESTIMATE)
        return
    var estimate: Dictionary = parsed
    _costs = estimate["costs"]
    _hunger_share = float(estimate.get("hunger_share", 0.0))


func _estimate(features: Dictionary) -> float:
    var total := 0.0
    for feature: String in features:
        total += float(_costs.get(feature, 0.0)) * float(features[feature])
    return total * (1.0 + _hunger_share)


# --- The places ------------------------------------------------------------


## Every place of every region is reached from its open sea by the game's ways
## (not only through water narrower than they keep), and no pocket of water
## Mira can swim into is shut off from them: a harbour shut by a spit of the
## coast, a strait the map makes too narrow. Mira, in such a pocket, finds
## no way out and circles.
func _check_places() -> void:
    for region_id in Regions.ids():
        var info := _map.region_info(region_id)
        var region := info.region
        var data := info.data
        if not region.has_place(data.open_sea):
            continue
        var sea := region.place(data.open_sea)
        var shut: Array[String] = []
        for place: String in region.places:
            if _map.call("_reach", info, region.places[place], sea) != "yes":
                shut.append(place)
        if not shut.is_empty():
            print(
                (
                    "    warning: %s: the game's ways do not reach %s from the open sea"
                    % [region_id, ", ".join(shut)]
                )
            )
            _warnings += 1
        # (Only a warning, and as long as all the rest: not in the fast tier.)
        var pockets: Array[Array] = []
        if not quick:
            pockets = _pockets(info, sea)
        if not pockets.is_empty():
            pockets.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
            var largest: Array[String] = []
            for pocket: Array in pockets.slice(0, 3):
                largest.append("%s m² at %s" % [pocket[1], pocket[0]])
            print(
                (
                    "    warning: %s: %d pockets of water the game's ways cannot leave (%s)"
                    % [region_id, pockets.size(), ", ".join(largest)]
                )
            )
            _warnings += 1


## The open cells of the game's ways (Region's grid, the diagonals only past no
## coast) not joined to the open sea's, in the same water as it (Mira can swim
## in): [where, area] of each larger than one cell.
func _pockets(info: Records.RegionInfo, sea: Vector2) -> Array[Array]:
    var region := info.region
    var size := region.grid_size
    var nav: AStarGrid2D = region._nav
    var seen := PackedByteArray()
    seen.resize(size.x * size.y)
    var open_water := int(_map.call("_water_of", info, sea))
    var result: Array[Array] = []
    var main := -1
    var components: Array[PackedInt32Array] = []
    for start in size.x * size.y:
        if seen[start] != 0 or nav.is_point_solid(Vector2i(start % size.x, start / size.x)):
            continue
        var cells := PackedInt32Array([start])
        seen[start] = 1
        var k := 0
        while k < cells.size():
            var x := cells[k] % size.x
            @warning_ignore("integer_division")
            var y := cells[k] / size.x
            k += 1
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    var nx := x + dx
                    var ny := y + dy
                    if (dx == 0 and dy == 0) or nx < 0 or ny < 0 or nx >= size.x or ny >= size.y:
                        continue
                    if nav.is_point_solid(Vector2i(nx, ny)) or seen[ny * size.x + nx] != 0:
                        continue
                    if dx != 0 and dy != 0:
                        if (
                            nav.is_point_solid(Vector2i(x + dx, y))
                            or nav.is_point_solid(Vector2i(x, y + dy))
                        ):
                            continue
                    seen[ny * size.x + nx] = 1
                    cells.append(ny * size.x + nx)
        components.append(cells)
    var sea_cell := Vector2i(
        clampi(floori((sea.x + region.half_size.x) / Region.GRID), 0, size.x - 1),
        clampi(floori((region.half_size.y - sea.y) / Region.GRID), 0, size.y - 1)
    )
    for c in components.size():
        if components[c].has(sea_cell.y * size.x + sea_cell.x):
            main = c
    for c in components.size():
        var cells := components[c]
        if c == main or cells.size() < 2:
            continue
        var middle := Vector2.ZERO
        for cell in cells:
            @warning_ignore("integer_division")
            middle += Vector2(
                (cell % size.x + 0.5) * Region.GRID - region.half_size.x,
                region.half_size.y - (cell / size.x + 0.5) * Region.GRID
            )
        middle /= cells.size()
        if int(_map.call("_water_of", info, middle)) != open_water:
            continue
        result.append(
            ["(%.0f, %.0f)" % [middle.x, middle.y], cells.size() * int(Region.GRID * Region.GRID)]
        )
    return result
