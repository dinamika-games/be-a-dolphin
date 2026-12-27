class_name Dives
extends RefCounted

## Diving to the wrecks (TODO.md, item 4). The wrecks lie on the bed (the
## view draws them where `spots` puts them); slowing down over one for a
## moment takes Mira down. Below she has a breath bar (longer with the step
## Breath, as in the caves); the wreck's finds (an amphora, a compass, a
## bell...) can only be picked up below; she comes up by herself when her
## breath runs low, when she swims away from the wreck, or when she leaps.
## A find, once picked up, is hers for good.

## The wrecks: the model, off which place, how far from the coast (so deep
## that the wreck stays under the water; -1: at the place itself), and turned
## how much from along it.
const WRECKS := [
    ["roman_wreck", "outer_coast", 75.0, 0.5],
    ["steamship_wreck", "srakane", 110.0, -0.4],
    # The Baron Gautsch, out at sea off the Brijuni (Istria), at its place.
    ["steamship_wreck", "baron_gautsch", -1.0, 0.3],
    # One in each of the other regions, off one of its islands.
    ["steamship_wreck", "zut", 90.0, 0.2],
    ["roman_wreck", "zlarin", 80.0, -0.3],
    ["roman_wreck", "proizd", 80.0, 0.6],
    ["roman_wreck", "issa", 70.0, 0.4],
    ["steamship_wreck", "lokrum", 100.0, -0.5],
]
## The finds of each wreck: their look (a model of assets/models/), where
## they lie in the wreck's own metres (its model's x and z) and their size.
const FINDS := {
    "roman_wreck":
    [
        ["missions/greek_amphora", Vector2(-6.0, 4.0), 2.0],
        ["missions/clay_lamp", Vector2(5.0, -7.0), 10.0],
        ["amphora", Vector2(3.0, 9.0), 1.0],
    ],
    "steamship_wreck":
    [
        ["ship_bell", Vector2(-5.0, -10.0), 2.0],
        ["missions/brass_compass", Vector2(4.0, 3.0), 6.0],
        ["sailor_box", Vector2(-3.0, 12.0), 2.5],
    ],
}
## She goes down when she is this near a wreck's middle, slower than this
## share of her top speed, for this many seconds.
const DIVE_REACH := 22.0
const DIVE_SLOW := 0.45
const DIVE_HOLD := 1.5
## Below: her breath lasts this many seconds (times her step Breath); she
## comes up when it is below COME_UP, or this far from the wreck.
const BREATH := 40.0
const COME_UP := 0.15
const LEAVES := 45.0
## How deep she goes (for the view), and how fast (metres per second).
const DEPTH := 4.0
const SINKS := 2.0
## A find is picked up this near, below.
const PICK := 4.5
const FIND_XP := 10

## The wrecks of this region: {"model", "place", "at", "turn"} (`spots`).
var wrecks: Array[Dictionary] = []
## The finds not picked up yet: {"id", "look", "at", "wreck", "size"}.
var finds: Array[Dictionary] = []
## The ids of the finds picked up (of every region).
var taken := {}
## Whether she is below, her breath (1 full), how deep she is now (metres)
## and the wreck she dives at (its index, or -1).
var diving := false
var breath := 1.0
var depth := 0.0
var wreck := -1
var _slow := 0.0


func populate(world: World) -> void:
    wrecks = spots(world.region)
    finds.clear()
    for w in wrecks.size():
        var one: Dictionary = wrecks[w]
        var list: Array = FINDS.get(one["model"], [])
        for k in list.size():
            var id := "%s_%d" % [one["place"], k]
            if taken.has(id):
                continue
            var at: Vector2 = one["at"] + on_wreck(one, list[k][1])
            finds.append({"id": id, "look": list[k][0], "at": at, "wreck": w, "size": list[k][2]})


## Where a point of a wreck's own metres (its model's x and z) lies from its
## middle, on the sea of the rules: the view turns the model by "turn" about
## its up axis, and the rules' y is the view's -z.
static func on_wreck(wreck_spot: Dictionary, local: Vector2) -> Vector2:
    var turn: float = wreck_spot["turn"]
    var x := local.x * cos(turn) + local.y * sin(turn)
    var z := -local.x * sin(turn) + local.y * cos(turn)
    return Vector2(x, -z)


## Where the wrecks of a region lie: {"model", "place", "at", "turn"} (turn:
## the view's turn of the model about its up axis).
static func spots(region: Region) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for wreck_of: Array in WRECKS:
        var place: String = wreck_of[1]
        if not region.has_place(place):
            continue
        var at := region.place(place)
        var off_coast: float = wreck_of[2]
        # In from the open sea or out from the shore, to its distance.
        for step in 20 if off_coast >= 0.0 else 0:
            var off := region.distance(at) - off_coast
            if absf(off) < 2.0:
                break
            at -= region.away_from_coast(at) * off
        var out := region.away_from_coast(at)
        (
            result
            . append(
                {
                    "model": wreck_of[0],
                    "place": place,
                    "at": at,
                    # Along the coast, askew, as it came to rest.
                    "turn": atan2(out.x, -out.y) + float(wreck_of[3]),
                }
            )
        )
    return result


func step(world: World, dt: float) -> void:
    var swimmer := world.swimmer
    depth = move_toward(depth, DEPTH if diving else 0.0, SINKS * dt)
    if not diving:
        breath = minf(1.0, breath + dt / 6.0)
        var near := _wreck_near(swimmer.position)
        var slow := swimmer.speed < DIVE_SLOW and not swimmer.is_leaping()
        if near >= 0 and slow and world.phase == World.Phase.SWIM:
            _slow += dt
            if _slow >= DIVE_HOLD:
                _go_down(world, near)
        else:
            _slow = 0.0
        return
    if world.conversation == null:
        breath = maxf(0.0, breath - dt / (BREATH * world.experience.breath_scale()))
    var at := swimmer.position
    var from_wreck := (wrecks[wreck]["at"] as Vector2).distance_to(at)
    if swimmer.is_leaping() or from_wreck > LEAVES or world.phase != World.Phase.SWIM:
        _come_up(world, "")
        return
    if breath < COME_UP:
        _come_up(world, tr("{mira} needs air and comes up. Dive again!"))
        return
    if depth < DEPTH * 0.6:
        return
    for find in finds:
        if (find["at"] as Vector2).distance_to(at) < PICK:
            finds.erase(find)
            taken[find["id"]] = true
            world.count("dive_finds")
            world.reward(FIND_XP, 0, "A find in the wreck")
            world.event("dive_find", {"at": find["at"], "look": find["look"]})
            world.remark("", tr("{mira} found something in the wreck!"))
            return


## The finds of the wreck she is at that are left (for the screen).
func left_here() -> int:
    if wreck < 0:
        return 0
    return finds.filter(func(f: Dictionary) -> bool: return int(f["wreck"]) == wreck).size()


func _wreck_near(at: Vector2) -> int:
    for k in wrecks.size():
        if (wrecks[k]["at"] as Vector2).distance_to(at) < DIVE_REACH:
            return k
    return -1


func _go_down(world: World, index: int) -> void:
    diving = true
    wreck = index
    _slow = 0.0
    world.count("dives")
    world.event("dive", {"at": world.swimmer.position})
    if not world.talk.talked_to.has("first_dive"):
        world.talk.talked_to["first_dive"] = world.time
        world.remark(
            "", tr("{mira} dives to the wreck! Look for things before your breath runs out."), 6.0
        )


func _come_up(world: World, line: String) -> void:
    diving = false
    _slow = 0.0
    world.event("surfaced", {"at": world.swimmer.position})
    if line != "":
        world.remark("", line)


func to_dict() -> Dictionary:
    return {"taken": taken.keys()}


func from_dict(saved: Dictionary, world: World) -> void:
    for id: Variant in saved.get("taken", []):
        taken[str(id)] = true
    populate(world)
