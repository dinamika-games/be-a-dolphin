extends SceneTree

## The static checker of the missions (CONTRIBUTING.md, "Testing in tiers"):
## in seconds, without playing, it reads every mission, the regions and the
## ways by water, and finds what would make a bot run fail or drag:
##
## 1. References: places, characters, caves, fish, givers, flags, `after`,
##    `region` exist, and where the step runs.
## 2. Ways: from where Mira is (by the giver, or where the step before left
##    her) to each target there is a way by water, across the journeys too.
## 3. Width: the water along a way is wide enough for who swims it (a guided
##    calf, a herded shoal, the dolphins gathered); a tight leg is a spot for
##    directed fuzzing (dev/missions/fuzz_spots.gd).
## 4. Time: an estimate of each mission, from the lengths of its ways and the
##    speeds (Mira's, the companions', the shoal's), the seconds the data fix
##    (tag, stay near, bow ride) and fixed costs per step; flagged outside
##    3 to 8 minutes (DESIGN.md), an error past TOO_LONG. The costs are
##    calibrated against bot runs (`--calibrate`, from bot_times.json, into
##    estimate.json).
## 5. Stuck spots: the things, the hidden, the people to rescue and the cave
##    mouths lie at sea and can be reached; the small life to count is there.
## 6. Weather: the time the bura's push adds to each leg (with the lee).
## 7. The chain: the story missions of each chapter in order, their `after`,
##    the reputation they need reachable from the rewards before them (story
##    and errands, on each path of the choices), and the flags of the choices
##    used by some mission.
## 8. Hunger: Mira's fullness carried through each mission, eating at the
##    fishing grounds near the way as the bot does (hunger_walk.gd); where
##    she runs empty is an error.
##
## Errors fail the run (exit 1); warnings and the estimate only print.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/check_missions.gd -- \\
##     [--mission=<id>[,<id>...]] [--legs] [--spots=<file.json>] [--calibrate]
##     [--shard=<i>/<n>] [--pace=few|typical|many]
## `--legs` prints each leg of each mission; `--spots` writes the spots to
## fuzz (tight legs and cave entries) as JSON; `--calibrate` fits the costs
## of estimate.json to the bot times of bot_times.json and writes them back.
## `--pace` asks how long another bot than the typical one would take.

const ESTIMATE := "res://dev/missions/estimate.json"
const BOT_TIMES := "res://dev/missions/bot_times.json"
## DESIGN.md: a mission takes three to eight minutes.
const SHORTEST := 180.0
const LONGEST := 480.0
## The bot gives up a mission after 1200 s (play_mission.gd LONGEST_MISSION),
## and the estimate errs by about a tenth: longer than this, story or
## errand, is an error (hunt_in_the_channel, out_past_susak and four others
## of 900 to 2300 s never finished under the bot).
const TOO_LONG := 900.0
## The time estimate counts these (seconds per unit, estimate.json).
const FEATURES := [
    "intercept",
    "mira_m",
    "slow_s",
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
    "steps",
    "lines",
    "choices",
    "journeys",
]
## Spots of one kind nearer than this are one spot to fuzz.
const SPOT_APART := 60.0
const WEATHERS := ["", "bura", "jugo", "night"]

const MiraPace := preload("res://dev/missions/mira_pace.gd")
const MissionWalk := preload("res://dev/missions/mission_walk.gd")
const Records := preload("res://dev/missions/walk_records.gd")
const Provenance := preload("res://dev/missions/provenance.gd")


## One path through the story (_check_path): the answers, and what is done
## and gained on it so far.
class Path:
    ## Bit k: the second answer to choices[k].
    var mask := 0
    var choices: Array[String] = []
    var flags: Array[String] = []
    ## Mission id -> true.
    var done := {}
    var points := 0
    ## Pod id -> standing.
    var standing := {}
    var opened: Array[String] = [Regions.HOME]

    ## The answer of the path to the choice of a mission (0 or 1).
    func pick(mission: Mission) -> int:
        var k := choices.find(mission.id)
        return (mask >> k) & 1 if k >= 0 else 0


## A problem of the chain: on how many paths, and the first.
class PathProblem:
    var paths := 0
    var first := ""


var _catalog: Array[Mission] = []
var _by_id := {}
## The missions swum through on the regions (mission_walk.gd).
var _map: MissionWalk = null
## The costs of the estimate (estimate.json).
var _costs := {}
var _hunger_share := 0.0
var _errors := 0
## The problems of the paths of the chain: problem -> PathProblem.
var _path_problems := {}
var _warnings := 0


func _initialize() -> void:
    var only := PackedStringArray()
    var spots_path := ""
    var calibrate := false
    var legs := false
    # (Side by side: shard i of n checks every n-th mission from the i-th, and
    # shard n of n only what is of the whole catalog: the chain, the places.)
    var shard := -1
    var shards := 0
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--mission="):
            only = arg.trim_prefix("--mission=").split(",")
        elif arg == "--legs":
            legs = true
        elif arg.begins_with("--pace="):
            MiraPace.pace = arg.trim_prefix("--pace=")
        elif arg.begins_with("--spots="):
            spots_path = arg.trim_prefix("--spots=")
        elif arg == "--calibrate":
            calibrate = true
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
        _check_chain()
        _check_places()
        _check_bot_times()
    if spots_path != "":
        var spots := _distinct_spots()
        var json := []
        for spot in spots:
            json.append(spot.to_json())
        var file := FileAccess.open(spots_path, FileAccess.WRITE)
        file.store_string(JSON.stringify(json, "  "))
        print(
            (
                "%d spots to fuzz (of %d legs and caves) written to %s"
                % [spots.size(), _map.spots.size(), spots_path]
            )
        )
    if calibrate:
        _calibrate(features)
    print(
        (
            "\n%d missions, %d errors, %d warnings, in %.1f s"
            % [features.size(), _errors, _warnings, (Time.get_ticks_msec() - started) / 1000.0]
        )
    )
    quit(1 if _errors > 0 else 0)


## One spot of each kind at each place (within SPOT_APART): the Ilovik
## channel is on the way of a dozen missions, and is fuzzed once for Mira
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


# --- One mission -----------------------------------------------------------


## Checks one mission on each path of its choices; returns the features of
## the slower path (for the estimate and the calibration).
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


func _unique(lines: Array[String]) -> Array[String]:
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
func _all_pods() -> Array[String]:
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


## Fits the costs to the bot times (bot_times.json: the median of each
## mission's runs, typical pace), held near the costs before (they are not all told apart by fifty
## missions), none below zero; writes estimate.json and prints the misses.
func _calibrate(features: Dictionary) -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BOT_TIMES))
    var bot: Dictionary = (parsed as Dictionary)["missions"]
    var ids: Array[String] = []
    for id: String in bot:
        if features.has(id):
            ids.append(id)
    ids.sort()
    var n := FEATURES.size()
    var prior: Array[float] = []
    for feature: String in FEATURES:
        prior.append(maxf(0.01, float(_costs.get(feature, 1.0))))
    var fixed: Array[bool] = []
    fixed.resize(n)
    fixed.fill(false)
    var costs: Array[float] = prior.duplicate()
    for round_number in n:
        costs = _solve(features, bot, ids, prior, fixed)
        var any := false
        for j in n:
            if costs[j] < 0.0 and not fixed[j]:
                fixed[j] = true
                any = true
        if not any:
            break
    print("\nCalibrated on %d missions (bot median, estimate before -> after):" % ids.size())
    var before := _costs.duplicate()
    for j in n:
        _costs[FEATURES[j]] = snappedf(maxf(0.0, costs[j]), 0.0001)
    var errors_before: Array[float] = []
    var errors_after: Array[float] = []
    for id in ids:
        var t := float((bot[id] as Dictionary)["median"])
        var after := _estimate(features[id])
        var was := 0.0
        for feature: String in features[id]:
            was += float(before.get(feature, 0.0)) * float(features[id][feature])
        was *= 1.0 + _hunger_share
        errors_before.append(absf(was - t) / t)
        errors_after.append(absf(after - t) / t)
        print("  %-32s %5.0f s   %5.0f -> %5.0f" % [id, t, was, after])
    errors_before.sort()
    errors_after.sort()
    print(
        (
            "Median miss %.0f %% -> %.0f %%, 80th percentile %.0f %% -> %.0f %%"
            % [
                100.0 * errors_before[errors_before.size() / 2],
                100.0 * errors_after[errors_after.size() / 2],
                100.0 * errors_before[errors_before.size() * 4 / 5],
                100.0 * errors_after[errors_after.size() * 4 / 5],
            ]
        )
    )
    var estimate: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ESTIMATE))
    estimate["costs"] = _costs
    estimate["calibrated"] = (
        "%s on %d missions of bot_times.json" % [Time.get_date_string_from_system(), ids.size()]
    )
    var file := FileAccess.open(ESTIMATE, FileAccess.WRITE)
    file.store_string(JSON.stringify(estimate, "  ", false) + "\n")
    print("Wrote %s" % ESTIMATE)


## Least squares of the misses weighed by 1 / the bot's time (between the
## plain misses, which the long missions rule, and the relative ones, which
## pull every estimate low), plus a pull to the prior costs
## (relative too), with the costs `fixed` held at zero: the normal equations
## (a, n by n, row by row), solved by elimination.
func _solve(
    features: Dictionary,
    bot: Dictionary,
    ids: Array[String],
    prior: Array[float],
    fixed: Array[bool]
) -> Array[float]:
    const PULL := 20.0
    var n := FEATURES.size()
    var a := PackedFloat64Array()
    a.resize(n * n)
    var b := PackedFloat64Array()
    b.resize(n)
    for id in ids:
        var t := float((bot[id] as Dictionary)["median"])
        var x := PackedFloat64Array()
        for feature: String in FEATURES:
            x.append(float(features[id].get(feature, 0.0)) * (1.0 + _hunger_share) / sqrt(t))
        for j in n:
            b[j] += x[j] * sqrt(t)
            for k in n:
                a[j * n + k] += x[j] * x[k]
    for j in n:
        a[j * n + j] += PULL / (prior[j] * prior[j])
        b[j] += PULL / prior[j]
    for j in n:
        if fixed[j]:
            for k in n:
                a[j * n + k] = 0.0
                a[k * n + j] = 0.0
            a[j * n + j] = 1.0
            b[j] = 0.0
    for col in n:
        var pivot := col
        for row in range(col + 1, n):
            if absf(a[row * n + col]) > absf(a[pivot * n + col]):
                pivot = row
        for k in n:
            var swap := a[col * n + k]
            a[col * n + k] = a[pivot * n + k]
            a[pivot * n + k] = swap
        var swap_b := b[col]
        b[col] = b[pivot]
        b[pivot] = swap_b
        for row in range(col + 1, n):
            var factor := a[row * n + col] / a[col * n + col]
            for k in range(col, n):
                a[row * n + k] -= factor * a[col * n + k]
            b[row] -= factor * b[col]
    var result: Array[float] = []
    result.resize(n)
    for col in range(n - 1, -1, -1):
        var sum := b[col]
        for k in range(col + 1, n):
            sum -= a[col * n + k] * result[k]
        result[col] = sum / a[col * n + col]
    return result


# --- The chain of the chapters ---------------------------------------------


## The story missions of each chapter, in order, gated and reachable, on each
## path of the choices; and the flags of the choices used.
## Whether the bot times (bot_times.json) were measured on the coasts, the rules
## and the missions as they are now (Provenance): a stale one is named, with
## what changed, rather than taken for a fact about the game as it is.
func _check_bot_times() -> void:
    if not FileAccess.file_exists(BOT_TIMES):
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BOT_TIMES))
    var entries: Dictionary = (parsed as Dictionary).get("missions", {})
    var unknown := 0
    var stale: Array[String] = []
    for id: String in entries:
        var mission: Mission = _by_id.get(id)
        var entry: Dictionary = entries[id]
        if mission == null:
            stale.append("%s (no such mission)" % id)
            continue
        if not entry.has("provenance"):
            unknown += 1
            continue
        var regions: Array[String] = [_map.start_region(mission)]
        for region_id: String in [mission.region, mission.opens_region]:
            if region_id != "" and not regions.has(region_id):
                regions.append(region_id)
        var why := Provenance.stale(entry["provenance"], mission, regions)
        if why != "":
            stale.append("%s (%s)" % [id, why])
    var current := entries.size() - unknown - stale.size()
    print(
        (
            "  bot times: %d measured on the game as it is, %d stale, %d of unknown provenance"
            % [current, stale.size(), unknown]
        )
    )
    if not stale.is_empty():
        print("    note: stale bot times (play them again): %s" % ", ".join(stale))


## Every place of every region is reached from its open sea by the bot's ways
## (not only through water narrower than they keep), and no pocket of water
## Mira can swim into is shut off from them: a harbour shut by a spit of the
## coast, a strait the map makes too narrow. The bot, in such a pocket, finds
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
                    "    warning: %s: the bot's ways do not reach %s from the open sea"
                    % [region_id, ", ".join(shut)]
                )
            )
            _warnings += 1
        var pockets := _pockets(info, sea)
        if not pockets.is_empty():
            pockets.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
            var largest: Array[String] = []
            for pocket: Array in pockets.slice(0, 3):
                largest.append("%s m² at %s" % [pocket[1], pocket[0]])
            print(
                (
                    "    warning: %s: %d pockets of water the bot's ways cannot leave (%s)"
                    % [region_id, pockets.size(), ", ".join(largest)]
                )
            )
            _warnings += 1


## The open cells of the bot's ways (Region's grid, the diagonals only past no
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


func _check_chain() -> void:
    print("\nThe chain of the chapters:")
    var problems: Array[String] = []
    var notes: Array[String] = []
    var stories: Array[Mission] = []
    for mission in _catalog:
        if mission.story:
            stories.append(mission)
    var numbers := {}
    for mission in stories:
        if numbers.has(mission.number):
            problems.append(
                (
                    "%s and %s share the number %d"
                    % [numbers[mission.number], mission.id, mission.number]
                )
            )
        numbers[mission.number] = mission.id
        if mission.after != "" and _by_id.has(mission.after):
            var after: Mission = _by_id[mission.after]
            if after.story and after.number >= mission.number:
                problems.append("%s waits for %s, which comes after it" % [mission.id, after.id])
    # The `after` of the errands: no circle.
    for mission in _catalog:
        var seen := {}
        var at := mission
        while at != null and at.after != "":
            if seen.has(at.id):
                problems.append("the `after` of %s goes round in a circle" % mission.id)
                break
            seen[at.id] = true
            at = _by_id.get(at.after)
    # The flags: each set by a choice is used by some mission.
    var used := {}
    for mission in _catalog:
        for flag in mission.requires_flags + mission.excludes_flags:
            used[flag] = true
    var flags := _all_flags()
    for flag: String in flags:
        if flag == "":
            problems.append("a choice of %s sets no flag" % flags[flag])
        elif not used.has(flag):
            notes.append("the flag %s (of %s) opens or closes no mission" % [flag, flags[flag]])
    var ever := {}
    # Every combination of the answers (each choice of the game answered
    # either way, independently): a complete search, as there are few choices.
    var choices := _choice_missions()
    var combinations := 1 << choices.size()
    var played := {}
    for mask in combinations:
        var done := _check_path(mask, choices, stories)
        ever.merge(done)
        var stories_done := 0
        for id: String in done:
            if (_by_id[id] as Mission).story:
                stories_done += 1
        played[stories_done] = int(played.get(stories_done, 0)) + 1
    for problem: String in _path_problems:
        var seen: PathProblem = _path_problems[problem]
        problems.append(
            "%s (on %d of %d paths, first %s)" % [problem, seen.paths, combinations, seen.first]
        )
    print(
        (
            "  %d combinations of the answers to the %d choices (%s); story missions played: %s"
            % [combinations, choices.size(), ", ".join(choices), played]
        )
    )
    for mission in _catalog:
        if not ever.has(mission.id):
            notes.append(
                "%s is never offered, whatever the answers, by the end of the story" % mission.id
            )
    for problem in _unique(problems):
        print("    ERROR: %s" % problem)
        _errors += 1
    for note in _unique(notes):
        print("    warning: %s" % note)
        _warnings += 1


## The missions with a choice, in the order of the catalog (bit k of a
## combination of answers is the answer to the k-th).
func _choice_missions() -> Array[String]:
    var result: Array[String] = []
    for mission in _catalog:
        for step in mission.steps:
            if step is ChoiceStep and not result.has(mission.id):
                result.append(mission.id)
    return result


## One path through the story (the choices answered as `mask` says): each
## story mission's reputation is reached by the rewards before it, the story
## and the errands then open (their step, region, `after` and flags). Returns
## the missions done on the way, and the errands open after the story.
func _check_path(mask: int, choices: Array[String], stories: Array[Mission]) -> Dictionary:
    var state := Path.new()
    state.mask = mask
    state.choices = choices
    var done := state.done
    var flags := state.flags
    var opened := state.opened
    var answers: Array[String] = []
    for k in choices.size():
        answers.append("%s %s" % [choices[k], "second" if mask & (1 << k) else "first"])
    var path := "answers (%s)" % ", ".join(answers)
    var found: Array[String] = []
    var played := 0
    var last_chapter := 0
    for story in stories:
        if not _allowed(story, flags):
            continue
        _open_errands(state, story.reputation)
        var needed := int(Reputation.STARTS[story.reputation - 1])
        if state.points < needed:
            found.append(
                (
                    "%s needs %d points (step %d); the story and the errands open give %d"
                    % [story.id, needed, story.reputation, state.points]
                )
            )
        if story.after != "" and not done.has(story.after):
            found.append("%s waits for %s, never done before it" % [story.id, story.after])
        done[story.id] = true
        played += 1
        last_chapter = maxi(last_chapter, story.chapter)
        state.points = maxi(state.points, needed) + story.reputation_points
        if story.opens_region != "" and not opened.has(story.opens_region):
            opened.append(story.opens_region)
        _choose(story, state.pick(story), flags)
    var before_end := done.size()
    _open_errands(state, int(Reputation.TOPS_AFTER.get(last_chapter, Reputation.STARTS.size())))
    if mask == 0:
        print(
            (
                (
                    "  answering every choice first: %d story missions, %d errands open on the way,"
                    + " %d more after it"
                )
                % [played, before_end - played, done.size() - before_end]
            )
        )
    # (The same problem on many paths is told once, with how many and the first.)
    for problem in found:
        var key := problem
        if not _path_problems.has(key):
            var first := PathProblem.new()
            first.first = path
            _path_problems[key] = first
        (_path_problems[key] as PathProblem).paths += 1
    return done


## Takes every errand open now on the path of `state` (_check_path), until no
## more open (their points open more), with the reputation step capped at
## `cap` (the step of the next story mission: the step Reputation shows).
func _open_errands(state: Path, cap: int) -> void:
    var done := state.done
    var flags := state.flags
    var opened := state.opened
    var standing := state.standing
    var more := true
    while more:
        more = false
        for errand in _catalog:
            if errand.story or done.has(errand.id):
                continue
            if errand.pod != "" and not _pod_open(errand, standing, done, flags):
                continue
            var step := mini(_step_of(state.points), cap)
            var region := errand.region if errand.region != "" else _map.start_region(errand)
            if (
                errand.reputation <= step
                and opened.has(region)
                and (errand.after == "" or done.has(errand.after))
                and _allowed(errand, flags)
            ):
                done[errand.id] = true
                var gained := (
                    errand.reputation_points if errand.pod == "" else _pod_reward(errand, standing)
                )
                state.points += gained
                if errand.opens_region != "" and not opened.has(errand.opens_region):
                    opened.append(errand.opens_region)
                _choose(errand, state.pick(errand), flags)
                more = true


## Whether a mission of a pod is open by the standing and the order of the
## pod's missions (MissionRunner._is_open; "all": every pod met so far).
func _pod_open(
    mission: Mission, standing: Dictionary, done: Dictionary, flags: Array[String]
) -> bool:
    var pods: Array = [mission.pod]
    if mission.pod == "all":
        pods = standing.keys()
    for pod: String in pods:
        if pod != Pods.OWN and _pod_step(int(standing.get(pod, 0))) < mission.standing:
            return false
    if mission.number > 0:
        for other in _catalog:
            if (
                other.pod == mission.pod
                and not other.story
                and 0 < other.number
                and other.number < mission.number
                and not done.has(other.id)
                and _allowed(other, flags)
            ):
                return false
    return true


## What a mission of a pod gives (Pods.reward): its points to the pod (every
## pod for "all"), and to Mira's reputation all of them for her own pod or
## all, else half. Returns the reputation points.
func _pod_reward(mission: Mission, standing: Dictionary) -> int:
    var pods: Array = [mission.pod]
    if mission.pod == "all":
        pods = _all_pods()
    for pod: String in pods:
        if pod != Pods.OWN:
            standing[pod] = int(standing.get(pod, 0)) + mission.reputation_points
    if pods.has(Pods.OWN):
        return mission.reputation_points
    return mission.reputation_points / 2


func _pod_step(points: int) -> int:
    var result := 1
    for k in Pods.STARTS.size():
        if points >= int(Pods.STARTS[k]):
            result = k + 1
    return result


func _allowed(mission: Mission, flags: Array[String]) -> bool:
    for flag in mission.requires_flags:
        if not flags.has(flag):
            return false
    for flag in mission.excludes_flags:
        if flags.has(flag):
            return false
    return true


func _choose(mission: Mission, pick: int, flags: Array[String]) -> void:
    for step in mission.steps:
        if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
            var choice := step as ChoiceStep
            for option in choice.options:
                var at := flags.find(option.flag)
                if at >= 0:
                    flags.remove_at(at)
            flags.append(choice.options[pick].flag)


func _step_of(points: int) -> int:
    var result := 1
    for k in Reputation.STARTS.size():
        if points >= int(Reputation.STARTS[k]):
            result = k + 1
    return result
