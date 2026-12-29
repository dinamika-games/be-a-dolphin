extends RefCounted

## The records of the static checker (check_missions.gd, mission_walk.gd,
## step_checks.gd, hunger_walk.gd, fuzz_spots.gd), as classes rather than
## dictionaries: a field misspelt or of the wrong type is an error when the
## script loads, not a null at run time. Only what really is a map (an id to
## somebody, a feature to its amount) stays a Dictionary.

## The speed scale (Swimmer.speed_scale) of the bot runs the costs of the
## estimate were fitted to (estimate.json): their mean over bot_times.json, at
## 2 % a level from full speed then (Walk.pace).
const CALIBRATED_SPEED := 1.06 * 14.0 / Swimmer.TOP_SPEED


## The level the story missions before `mission` give at the least (no
## errands, no swimming): those of the chapters before and numbered before it,
## and those that open its reputation step (it rises only to the step of the
## next story mission: MissionRunner.reputation_ceiling); and so for each
## mission it waits for (`after`) and of its pod's before it (the pod's chain).
static func level_before(catalog: Array[Mission], mission: Mission) -> int:
    var needed := {mission: true}
    var left: Array[Mission] = [mission]
    while not left.is_empty():
        var at: Mission = left.pop_back()
        for one in catalog:
            var chain := at.pod != "" and one.pod == at.pod and one.number < at.number
            if (one.id == at.after or chain) and not needed.has(one):
                needed[one] = true
                left.append(one)
    var experience := Experience.new()
    for one in catalog:
        if not one.story or one == mission:
            continue
        for wants: Mission in needed:
            if (
                one.chapter < wants.chapter
                or one.number < wants.number
                or (one.chapter == wants.chapter and one.reputation < wants.reputation)
                or one == wants
            ):
                experience.add(one.xp)
                break
    return experience.level


## What the checks need of a region (MissionWalk.region_info).
class RegionInfo:
    var data: RegionData
    var region: Region
    var caves: Caves
    ## Character id -> CharacterData.
    var characters := {}
    var drifters: Drifters
    ## The body of water of each cell of the grid of distances, -1 on land
    ## (MissionWalk._label_water).
    var water := PackedInt32Array()
    ## The ways at Mira's scale (MissionWalk._fine_nav).
    var fine: AStarGrid2D

    func character(id: String) -> CharacterData:
        return characters.get(id)


## A way swum: its points (from where she was), at `speed` metres a second.
class Swim:
    var points: PackedVector2Array
    var region: String
    var speed: float
    var what: String


## Seconds spent at a place (talk, a timed part, catches, a cave).
class Stay:
    var at: Vector2
    var region: String
    var seconds: float
    var may_hunt: bool
    var what: String


## Food a step gives her (a hunt step's catches).
class Meal:
    var amount: float


## What Mira does in a mission, as far as her hunger goes: Swim, Stay, Meal
## (played by hunger_walk.gd).
class Tape:
    var entries: Array[RefCounted] = []

    func swim(region: String, points: PackedVector2Array, speed: float, what: String) -> void:
        var entry := Swim.new()
        entry.points = points
        entry.region = region
        entry.speed = speed
        entry.what = what
        entries.append(entry)

    ## She swims about there at an even pace, and may hunt near (not in tag,
    ## not in a cave).
    func stay(region: String, at: Vector2, seconds: float, may_hunt: bool, what: String) -> void:
        if at == Vector2.INF or seconds <= 0.0:
            return
        var entry := Stay.new()
        entry.at = at
        entry.region = region
        entry.seconds = seconds
        entry.may_hunt = may_hunt
        entry.what = what
        entries.append(entry)

    func eat(amount: float) -> void:
        var entry := Meal.new()
        entry.amount = amount
        entries.append(entry)


## One mission swum through with one answer to its choices (MissionWalk.walk).
class Walk:
    var mission: Mission
    ## The answer to every choice (0 or 1).
    var pick := 0
    ## The region Mira is in, and where.
    var region := ""
    var at := Vector2.INF
    ## Who the steps so far moved: name -> where.
    var moved := {}
    ## Feature (check_missions.gd FEATURES) -> amount.
    var features := {"intercept": 1.0}
    ## The seconds the bura's push adds.
    var bura_s := 0.0
    ## The step being walked, and where Mira was when it began (fuzz_spots.gd
    ## replays it from there).
    var index := 0
    var step_at := Vector2.INF
    ## The narrowest water (to the coast) of the step's legs swum with others.
    var narrowest := INF
    ## Whether the time being spent is a game of tag (no hunting).
    var in_tag := false
    var problems: Array[String] = []
    var notes: Array[String] = []
    var hunger := Tape.new()
    ## The steps walked, the chosen answers spliced in.
    var steps_walked: Array[MissionStep] = []
    ## The level the story before gives (level_before), Mira's
    ## top speed there (m/s, Experience.speed_at), and her speed as a share of
    ## the speed scale the costs were fitted at (CALIBRATED_SPEED): mira_m
    ## counts her metres divided by it.
    var level := 1
    var top := Swimmer.TOP_SPEED * Experience.SPEED_FIRST
    var pace := Experience.SPEED_FIRST / CALIBRATED_SPEED

    func add(feature: String, amount: float) -> void:
        features[feature] = float(features.get(feature, 0.0)) + amount

    func at_level(at: int) -> void:
        level = at
        top = Swimmer.TOP_SPEED * Experience.speed_at(at)
        pace = Experience.speed_at(at) / CALIBRATED_SPEED


## A risky spot for fuzz_spots.gd: a leg tighter than who swims it needs
## (kind "mira", "companions", "towed", "gathered", "shoal"), a leg only
## through water narrower than the bot's ways ("narrow_" + kind), or the
## entry into a cave ("cave").
class Spot:
    var kind := ""
    var mission := ""
    var pick := 0
    var step := 0
    var region := ""
    ## The narrowest point of the leg; the mouth of a cave.
    var at := Vector2.ZERO
    ## The way out of a cave's mouth (caves only).
    var out := Vector2.ZERO
    ## The leg (not for caves), its narrowest water and what its swimmers need.
    var way := PackedVector2Array()
    var width := 0.0
    var need := 0.0
    ## Where Mira was when the step began (INF if a file of spots lacks it).
    var step_at := Vector2.INF

    func is_cave() -> bool:
        return kind == "cave"

    ## As JSON, as check_missions.gd writes it with `--spots=`.
    func to_json() -> Dictionary:
        var result := {
            "kind": kind,
            "mission": mission,
            "pick": pick,
            "step": step,
            "region": region,
            "at": _pair(at),
        }
        if is_cave():
            result["out"] = _pair(out)
        else:
            var points := []
            for point in way:
                points.append([snappedf(point.x, 0.1), snappedf(point.y, 0.1)])
            result["way"] = points
            result["width"] = width
            result["need"] = need
        result["step_at"] = _pair(step_at)
        return result

    static func from_json(value: Dictionary) -> Spot:
        var spot := Spot.new()
        spot.kind = str(value["kind"])
        spot.mission = str(value["mission"])
        spot.pick = int(value["pick"])
        spot.step = int(value["step"])
        spot.region = str(value["region"])
        spot.at = _vector(value["at"])
        if spot.is_cave():
            spot.out = _vector(value["out"])
        else:
            for point: Array in value["way"]:
                spot.way.append(_vector(point))
            spot.width = float(value["width"])
            spot.need = float(value["need"])
        if value.has("step_at"):
            spot.step_at = _vector(value["step_at"])
        return spot

    static func _pair(point: Vector2) -> Array:
        return [point.x, point.y]

    static func _vector(pair: Array) -> Vector2:
        return Vector2(float(pair[0]), float(pair[1]))
