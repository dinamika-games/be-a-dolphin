class_name Caves
extends RefCounted

## The sea caves of a region and the rock arches of its shallows (DESIGN.md,
## section 4, "Caves"), as rules.
##
## A cave's mouth is a dive spot: when Mira swims into it, she dives in, and
## the game shows the cave by her sonar (CaveView). Inside she swims slower
## and cannot leap (there is a roof); each superman is a click, and so is a
## quiet moment, now and then, so that the walls never stay dark for long.
## The echoes of a click run along the passages (Cave.distances_from) and
## light up the walls they reach, and the walls once heard are remembered.
##
## Her breath counts. She never drowns: when it lasts only just as long as
## the way out takes, she turns back by herself and swims out along it (the
## player may still kick to be quicker), and the way out glows. A pocket of
## air under the roof gives her breath again. What a cave holds (a conger
## asleep, lobsters, a lost thing, the way through the cape) earns experience
## and reputation, once.

const DIRECTORY := "res://data/regions/%s"
## She dives into a cave when she comes this near its mouth (not swimming
## away from it) ...
const ENTER_NEAR := 7.0
## She dives in only swimming into it (her heading this near to the way in:
## the cosine) and with a stroke at most this many seconds ago.
const INTO := 0.6
const DIVE_AFTER := 2.5
## A stroke this near a mouth, swimming into it, dives her in at once (fast,
## with more experience, the stroke would leap over the mouth).
const STROKE_NEAR := 12.0
## ... but not again until she swam this far from the mouth she came out of.
const AGAIN_FAR := 25.0
## In a cave she swims at this share of her speed (the passages are narrow),
## and never slower than this share of her full speed: a breath takes her as
## far as before at the slow speed of the first levels (Experience.speed_at),
## so that the finds stay in reach of a breath.
const SPEED := 0.6
## Her breath lasts this many seconds in a cave, before experience (section 6).
## (As far as in 100 s when she swam at 14 m/s: Swimmer.TOP_SPEED.)
const BREATH := 125.0
## She turns back when her breath lasts only this many times as long as the
## way out takes her (at the speed of turning back), and this many seconds.
const SPARE := 1.2
const SPARE_SECONDS := 10.0
## The speed (a share of her full speed) at which she turns back by herself.
const BACK_SPEED := 0.55
## She clicks by herself when she has not clicked for this long (seconds).
const CLICK_EVERY := 4.0
## The echoes of a click run this fast along the passages (metres a second:
## much slower than sound, for the eye) and this far; the game keeps this
## many clicks, each for this long.
const ECHO_SPEED := 45.0
const ECHO_REACH := 60.0
const CLICKS := 3
const CLICK_LIFE := 3.0
## She finds what a cave holds this near.
const FIND_NEAR := 7.0
## What a cave may hold: the experience and reputation for finding it.
const FINDS := {
    "conger": [25, 3],
    "jegi": [15, 2],
    # Somebody who lives in the cave (CaveStep.character: Medi in the Bear Cave).
    "character": [15, 2],
    "lobsters": [15, 1],
    "lost": [30, 4],
    "air": [10, 1],
    "through": [40, 5],
}

var caves: Array[Cave] = []
var arches: RockArches
## The cave Mira is in (null at sea).
var inside: Cave = null
## Her breath, in [0, 1], and whether she is turning back for air.
var breath := 1.0
var turning_back := false
## The way out (or, for a bot, to what the cave holds), the points to swim by.
var way := PackedVector2Array()
## The clicks, newest first: where and when, and for each capsule of the
## cave where the echo comes into it and how far it ran by then.
var clicks: Array[Dictionary] = []
## The capsules whose walls echoed back once (a faint memory of them).
var heard := PackedByteArray()
var time := 0.0
## What a mission sends Mira to find in a cave (CaveStep): the cave and the
## kind of find ("" none).
var calling := ""
var calling_find := ""

var _since_click := 0.0
var _left_at := Vector2.INF
var _warned_at := -1000.0
var _hid_treasures := false


func _init(region: Region) -> void:
    var folder := DIRECTORY % region.id
    var arches_path := folder + "/arches.tres"
    arches = RockArches.build(
        region, load(arches_path) as ArchesData if ResourceLoader.exists(arches_path) else null
    )
    # (A region without caves has no folder of them.)
    var names: Array = []
    if DirAccess.dir_exists_absolute(folder + "/caves"):
        names = Array(DirAccess.get_files_at(folder + "/caves"))
    names.sort()
    for file: String in names:
        # An exported game lists its resources as .remap.
        var path := folder + "/caves/" + file.trim_suffix(".remap")
        if path.ends_with(".tres"):
            caves.append(Cave.build(load(path) as CaveData, region))


## What Mira swims in: the cave she is in, or the sea with its arches.
func walls() -> Region:
    return inside if inside != null else arches


func cave(id: String) -> Cave:
    for one in caves:
        if one.id == id:
            return one
    return null


## Before Mira swims in this step (World.step, after her body is set): dive
## into a cave at its mouth, or, in one, click, breathe, find, and come out.
func step(world: World, dt: float, supermans: int) -> void:
    time += dt
    if not _hid_treasures:
        _hide_treasures(world)
    if inside == null:
        _maybe_enter(world, supermans > 0)
        return
    var swimmer := world.swimmer
    if world.phase != World.Phase.SWIM:
        _leave(world, 0)
        return
    swimmer.speed_scale = maxf(swimmer.speed_scale, 1.0) * SPEED
    # No leaping under the roof.
    swimmer.leap_scale = 0.01
    _since_click += dt
    if supermans > 0 or _since_click >= CLICK_EVERY:
        click(world)
    clicks = clicks.filter(
        func(one: Dictionary) -> bool: return time - float(one["time"]) < CLICK_LIFE
    )
    _breathe(world, dt)
    _find(world)
    var out := inside.out_of_mouth(swimmer.position)
    if out >= 0:
        _leave(world, out)


## Mira dives into the cave `id` at its first mouth (also for the test scenes).
func enter(world: World, id: String, mouth: int = 0) -> void:
    var into := cave(id)
    assert(into != null, "no cave %s" % id)
    inside = into
    var swimmer := world.swimmer
    swimmer.position = into.nodes[into.data.mouths[mouth]]
    var inward := -into.outward[mouth]
    swimmer.heading = atan2(inward.x, inward.y)
    swimmer.autopilot_to = Vector2.INF
    # (Nor does the stroke that dived her in leap, under the roof.)
    swimmer.leap_scale = 0.01
    breath = 1.0
    turning_back = false
    clicks.clear()
    heard.resize(into.from.size())
    heard.fill(0)
    _since_click = CLICK_EVERY
    world.count("cave_dives")
    world.event("cave_in", {"cave": id, "at": swimmer.position})
    if int(world.counters["cave_dives"]) == 1:
        world.remark(
            "",
            tr(
                "A sea cave! It is dark inside: {mira} clicks, and the echoes show {her} the walls."
            ),
            7.0
        )
    else:
        world.remark("", tr(into.data.name))


## A mission sends Mira to find `find` in the cave `id` ("" for nothing).
func call_to(id: String, find: String) -> void:
    calling = id
    calling_find = find


## Whether Mira is at the find `find` of the cave `id`.
func is_at(world: World, id: String, find: String) -> bool:
    if inside == null or inside.id != id:
        return false
    var node := _find_node(inside, find)
    return (
        node >= 0
        and (
            world.swimmer.position.distance_to(inside.nodes[node])
            <= maxf(FIND_NEAR, inside.radii[node] * 0.7)
        )
    )


## Where to swim for the find `find` of the cave `id`: in the cave, to it; at
## sea, straight into the mouth when in front of it, else first out in front
## of it (so that she swims into it, not along the cliff).
func approach(world: World, id: String, find: String) -> Vector2:
    var into := cave(id)
    if into == null:
        return Vector2.INF
    if inside == into:
        var node := _find_node(into, find)
        return into.nodes[node] if node >= 0 else Vector2.INF
    var mouth := into.nodes[into.data.mouths[0]]
    var out := into.outward[0]
    var from := world.swimmer.position - mouth
    if from.length() < ENTER_NEAR + 6.0:
        return mouth
    # Beside the mouth or behind it: first out in front of it.
    var along := from.dot(out)
    if along < 12.0:
        return mouth + out * 25.0
    # In front: to a point on the line out of the mouth a little nearer than
    # she is, so that she comes onto that line and swims along it into the
    # mouth (she turns in a wide curve: aimed straight at the mouth from the
    # side, she would curve past it); from far, to 40 m out in front of it.
    return mouth + out * clampf(along - 12.0, 0.0, 40.0)


## The mouth of the cave a mission sends Mira into, when she is this near it
## at sea (else Vector2.INF): for the bot, to swim in with a stroke
## (would_dive).
func calling_mouth(world: World, near: float) -> Vector2:
    var into := cave(calling)
    if into == null or inside != null:
        return Vector2.INF
    var mouth := into.nodes[into.data.mouths[0]]
    return mouth if world.swimmer.position.distance_to(mouth) < near else Vector2.INF


## Whether a stroke now dives her into the cave a mission sends her into: near
## its mouth and swimming into it (_maybe_enter), however fast.
func would_dive(world: World) -> bool:
    if calling_mouth(world, STROKE_NEAR) == Vector2.INF:
        return false
    return world.swimmer.forward().dot(-cave(calling).outward[0]) >= INTO


## For the test scenes (Sea.start_at): "cave:<id>" in the cave, "mouth:<id>"
## out at sea facing its mouth, "arch:<n>" before the n-th arch, facing the
## way through.
func start_at(world: World, what: String) -> void:
    var kind := what.get_slice(":", 0)
    var name := what.get_slice(":", 1)
    var swimmer := world.swimmer
    if kind == "cave" and cave(name) != null:
        enter(world, name)
        return
    var at := Vector2.INF
    var toward := Vector2.ZERO
    if kind == "mouth" and cave(name) != null:
        toward = -cave(name).outward[0]
        at = cave(name).nodes[cave(name).data.mouths[0]] - toward * 30.0
        world.experience.level = maxi(world.experience.level, cave(name).data.level)
    elif kind == "arch" and int(name) < arches.centres.size():
        toward = arches.throughs[int(name)]
        at = arches.centres[int(name)] - toward * 28.0
    if at == Vector2.INF:
        push_error("No cave or arch called %s" % what)
        return
    swimmer.position = world.region.to_sea(at, 2.0)
    swimmer.heading = atan2(toward.x, toward.y)
    swimmer.speed = 0.0


## Mira clicks: the echoes run out along the passages from where she is.
func click(world: World) -> void:
    _since_click = 0.0
    var at := world.swimmer.position
    var far := inside.distances_from(at)
    var own := inside.capsule_at(at)
    var entry := PackedVector2Array()
    var entry_far := PackedFloat32Array()
    for k in inside.from.size():
        var a := inside.ends_a[k]
        var b := inside.ends_b[k]
        if k == own:
            entry.append(at)
            entry_far.append(0.0)
        elif b < 0 or (a >= 0 and far[a] <= far[b]):
            entry.append(inside.nodes[a])
            entry_far.append(far[a])
        else:
            entry.append(inside.nodes[b])
            entry_far.append(far[b])
        if entry_far[k] < ECHO_REACH:
            heard[k] = 1
    clicks.push_front({"at": at, "time": time, "entry": entry, "far": entry_far})
    if clicks.size() > CLICKS:
        clicks.resize(CLICKS)
    world.event("click", {"at": at})


## Where a bot (or a player who lets the game steer) swims next: to what the
## cave holds that it did not find yet, then out.
func aim(world: World) -> Vector2:
    var swimmer := world.swimmer
    var goals := PackedInt32Array()
    if calling == inside.id and _find_node(inside, calling_find) >= 0:
        goals.append(_find_node(inside, calling_find))
        return _next(inside, swimmer.position, inside.way_to(swimmer.position, goals))
    # The way through last: it leads out.
    for last: bool in [false, true]:
        for j in inside.data.find_nodes.size():
            var kind := inside.data.find_kinds[j]
            if (
                (not last or goals.is_empty())
                and kind != "air"
                and (kind == "through") == last
                and not world.counters.has(_key(kind))
            ):
                goals.append(inside.data.find_nodes[j])
    var to := (
        inside.way_out(swimmer.position)
        if goals.is_empty() or turning_back
        else inside.way_to(swimmer.position, goals)
    )
    return _next(inside, swimmer.position, to)


func _maybe_enter(world: World, stroke: bool) -> void:
    var swimmer := world.swimmer
    if _left_at != Vector2.INF:
        if swimmer.position.distance_to(_left_at) < AGAIN_FAR:
            return
        _left_at = Vector2.INF
    if (
        world.phase != World.Phase.SWIM
        or swimmer.is_leaping()
        or world.conversation != null
        or swimmer.autopilot_to != Vector2.INF
    ):
        return
    for one in caves:
        for k in one.data.mouths.size():
            var mouth := one.nodes[one.data.mouths[k]]
            # Only into the mouth, with a stroke: never gliding past it.
            if (
                swimmer.position.distance_to(mouth) > (STROKE_NEAR if stroke else ENTER_NEAR)
                or swimmer.forward().dot(-one.outward[k]) < INTO
                or (swimmer.since_kick > DIVE_AFTER and not stroke)
            ):
                continue
            if world.experience.level < one.data.level:
                if world.time - _warned_at > 60.0:
                    _warned_at = world.time
                    world.remark(
                        "",
                        Grammar.format(
                            tr(
                                "This cave is long. {mira} needs more breath first (level {level})."
                            ),
                            {"level": one.data.level}
                        )
                    )
                return
            enter(world, one.id, k)
            return


func _leave(world: World, mouth: int) -> void:
    var swimmer := world.swimmer
    var out := inside.outward[mouth]
    swimmer.position = inside.nodes[inside.data.mouths[mouth]]
    swimmer.heading = atan2(out.x, out.y)
    swimmer.autopilot_to = Vector2.INF
    if turning_back:
        world.remark("", tr("{mira} breathes again. Now {she} knows the way!"))
    world.event("cave_out", {"cave": inside.id, "at": swimmer.position})
    _left_at = swimmer.position
    inside = null
    turning_back = false
    breath = 1.0
    way = PackedVector2Array()
    clicks.clear()


func _breathe(world: World, dt: float) -> void:
    var swimmer := world.swimmer
    var lasts := BREATH * world.experience.breath_scale()
    # Time stands still while somebody talks.
    if world.conversation == null:
        breath = maxf(0.0, breath - dt / lasts)
    way = inside.way_out(swimmer.position)
    if not turning_back:
        var full := Swimmer.TOP_SPEED * swimmer.speed_scale * swimmer.hunger_scale
        var back := Swimmer.pace_at(BACK_SPEED) * full
        var takes := Cave.path_length(swimmer.position, way) / back
        if breath * lasts < takes * SPARE + SPARE_SECONDS:
            turning_back = true
            world.event("breath_low", {"at": swimmer.position})
            world.remark("", tr("{mira} runs out of breath and turns back. Follow the light!"), 6.0)
    if turning_back:
        swimmer.autopilot_to = _next(inside, swimmer.position, way)


func _find(world: World) -> void:
    var at := world.swimmer.position
    for j in inside.data.find_nodes.size():
        var node := inside.data.find_nodes[j]
        if at.distance_to(inside.nodes[node]) > maxf(FIND_NEAR, inside.radii[node] * 0.7):
            continue
        var kind := inside.data.find_kinds[j]
        if kind == "air" and breath < 0.9:
            breath = 1.0
            turning_back = false
            world.swimmer.autopilot_to = Vector2.INF
            world.event("breathed", {"at": at})
            world.remark("", tr("A pocket of air under the roof! {mira} breathes."))
        if kind == "lost" and inside.data.treasure != "":
            _take_treasure(world, inside.data.treasure)
        if world.counters.has(_key(kind)):
            continue
        world.count(_key(kind))
        world.count("cave_finds")
        world.event("cave_find", {"kind": kind, "at": inside.nodes[node]})
        world.reward(int(FINDS[kind][0]), int(FINDS[kind][1]), "Cave")
        match kind:
            "conger":
                world.remark("", tr("An old conger asleep in the dark. Shh, let it sleep!"), 6.0)
            "lobsters":
                world.remark("", tr("Lobsters in a crack of the rock, waving their feelers."), 6.0)
            "lost":
                if inside.data.treasure == "":
                    world.remark("", tr("Something lost, deep in the cave!"), 6.0)
            "jegi":
                if calling_find != "jegi":
                    world.remark(
                        "", tr("Jegi lies curled in the dark at the end of her cave."), 6.0
                    )
            "through":
                world.remark("", tr("{mira} found the way through the cape!"), 6.0)
            "character":
                if calling_find != "character":
                    world.remark("", tr("Somebody breathes in the dark of the cave."), 6.0)


func _key(kind: String) -> String:
    return "cave:%s:%s" % [inside.id, kind]


## The point of a way to swim at: the farthest one she can swim to straight
## (the way, smoothed), so that she never turns back to a node behind her.
static func _next(cave: Cave, at: Vector2, points: PackedVector2Array) -> Vector2:
    var result := points[0] if not points.is_empty() else at
    for point in points:
        if not cave.clear_way(at, point, 1.5):
            break
        result = point
    return result


## The node of the find `find` in `into` (-1 none).
static func _find_node(into: Cave, find: String) -> int:
    var j := Array(into.data.find_kinds).find(find)
    return into.data.find_nodes[j] if j >= 0 else -1


## The treasures lost in the caves lie there, not out at sea where the
## region puts them (World): Mira finds them by sonar.
func _hide_treasures(world: World) -> void:
    _hid_treasures = true
    var in_caves := []
    for one in caves:
        if one.data.treasure != "":
            in_caves.append(one.data.treasure)
    world.things = world.things.filter(
        func(thing: Thing) -> bool: return not (thing.kind == "treasure" and in_caves.has(thing.id))
    )


## Mira takes a treasure lost in a cave in her beak, if her beak is free and
## it is not home yet (also again, after a saved game, which forgets what she
## carried).
func _take_treasure(world: World, id: String) -> void:
    if world.carrying != "" or world.pages.has(id):
        return
    world.carrying = id
    world.event("picked", {"thing": id})
    world.remark("", tr("{mira} found an old ship's lantern! Bring it to the divers."), 6.0)
