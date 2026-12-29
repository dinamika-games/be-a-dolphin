class_name Dives
extends RefCounted

## Diving to the wrecks (TODO.md, item 4). The wrecks lie on the bed (the
## view draws them where `spots` puts them); slowing down over one for a
## moment takes Mira down. Below she has a breath bar (longer with the step
## Breath, as in the caves); the wreck's finds (an amphora, a compass, a
## bell...) can only be picked up below; she comes up by herself when her
## breath runs low, when she swims away from the wreck, or when she leaps.
## A find, once picked up, is hers for good.

## The wrecks: the model (of assets/models/), off which place, how deep it
## lies (metres; 0: at the place itself), and turned how much from along the
## coast. One to three in every region, after SHIPWRECK_PROMPTS.md; the first
## of a region is where the dive boat of the traffic moors (Traffic). The ids
## of the finds are the place's (saved: WorldSave), so a place keeps its wreck.
const WRECKS := [
    # Lošinj, the captains' island, and Kvarner.
    ["wrecks/wreck_brig", "outer_coast", 14.5, 0.5],
    ["wrecks/wreck_roman_millstones", "srakane", 10.0, -0.4],
    ["roman_wreck", "unije", 9.0, 0.3],
    # Istria: the Baron Gautsch off Rovinj (its place is where it lies, under
    # the buoy of the_baron_gautsch), the cargo steamer off Porer.
    ["steamship_wreck", "baron_gautsch", 14.0, 0.3],
    ["wrecks/wreck_cargo_steamer", "porer", 12.0, -0.2],
    # The Kornati.
    ["wrecks/wreck_venetian_galley", "zut", 11.0, 0.2],
    ["wrecks/wreck_trawler", "piskera", 9.0, -0.5],
    # Šibenik.
    ["wrecks/wreck_steam_tug", "zlarin", 11.0, -0.3],
    ["wrecks/wreck_barge", "prvic", 8.0, 0.4],
    # Korčula.
    ["wrecks/wreck_yacht", "proizd", 12.5, 0.6],
    ["wrecks/wreck_gajeta", "lumbarda", 6.0, -0.6],
    # Vis: the Greek ship of Issa, the boat of the lighthouse keepers.
    ["wrecks/wreck_greek_merchant", "issa", 9.0, 0.4],
    ["wrecks/wreck_lighthouse_boat", "palagruza", 10.0, -0.3],
    ["wrecks/wreck_seaplane", "ravnik", 8.0, 0.9],
    # Dubrovnik: the carrack of Ragusa off Lokrum.
    ["wrecks/wreck_ragusan_carrack", "lokrum", 12.0, -0.5],
    ["wrecks/wreck_field", "cavtat", 8.0, 0.2],
]
## The wrecks drawn larger than made (the view scales the model): the
## millstones, flat on the sand, would be hard to see from above. Their SHAPES
## and FINDS are in the metres of the sea, the model's times this.
const SCALES := {"wrecks/wreck_roman_millstones": 1.5}
## The shape of each wreck (in the sea, SCALES applied): half its width and
## half its length (its x and z, metres), its height, and how deep it is sunk
## into the sand (the old two end at the keel; the others are made with the
## sand at 0, but their hulls end a little above it). test_finds checks them
## against the models.
const SHAPES := {
    "roman_wreck": [Vector2(2.7, 7.5), 2.6, 0.8],
    "steamship_wreck": [Vector2(4.2, 12.3), 8.7, 0.8],
    "wrecks/wreck_greek_merchant": [Vector2(4.6, 7.2), 2.3, 0.08],
    "wrecks/wreck_venetian_galley": [Vector2(8.1, 15.6), 4.6, 0.4],
    "wrecks/wreck_ragusan_carrack": [Vector2(4.6, 14.3), 5.6, 0.08],
    "wrecks/wreck_brig": [Vector2(4.0, 14.2), 10.1, 0.35],
    "wrecks/wreck_steam_tug": [Vector2(3.8, 9.1), 6.4, 0.3],
    "wrecks/wreck_cargo_steamer": [Vector2(6.7, 23.9), 7.9, 0.08],
    "wrecks/wreck_trawler": [Vector2(3.2, 8.1), 4.4, 0.08],
    "wrecks/wreck_gajeta": [Vector2(2.8, 3.6), 2.7, 0.25],
    "wrecks/wreck_yacht": [Vector2(3.0, 6.1), 9.0, 0.08],
    "wrecks/wreck_lighthouse_boat": [Vector2(2.5, 6.6), 3.6, 0.08],
    "wrecks/wreck_roman_millstones": [Vector2(3.9, 8.85), 0.9, 0.0],
    "wrecks/wreck_seaplane": [Vector2(5.9, 4.6), 3.1, 0.08],
    "wrecks/wreck_barge": [Vector2(4.2, 10.1), 2.5, 0.08],
    "wrecks/wreck_field": [Vector2(7.7, 12.7), 1.7, 0.0],
}
## The finds of each wreck: their look (a model of assets/models/) and where
## they lie in the wreck's own metres (SCALES applied; on the sherds its model
## marks, find_1, find_2...: x, height of the sand, z). The Greek ship's markers lie in one
## heap, so its finds are spread over the sand by hand.
const FINDS := {
    "roman_wreck":
    [
        ["missions/greek_amphora", Vector3(-6.0, 0.8, 4.0)],
        ["missions/clay_lamp", Vector3(5.0, 0.8, -7.0)],
        ["amphora", Vector3(3.0, 0.8, 9.0)],
    ],
    "steamship_wreck":
    [
        ["ship_bell", Vector3(-5.0, 0.8, -10.0)],
        ["missions/brass_compass", Vector3(4.0, 0.8, 3.0)],
        ["sailor_box", Vector3(-3.0, 0.8, 12.0)],
    ],
    "wrecks/wreck_greek_merchant":
    [
        ["finds/figurine", Vector3(4.02, 0.04, -1.75)],
        ["missions/greek_amphora", Vector3(-3.6, 0.0, 3.5)],
        ["missions/clay_lamp", Vector3(3.2, 0.0, 6.6)],
    ],
    "wrecks/wreck_venetian_galley":
    [
        ["finds/jug", Vector3(3.215, 0.03, -0.991)],
        ["finds/spyglass", Vector3(-3.395, 0.03, 5.394)],
        ["ship_bell", Vector3(3.891, 0.03, -10.497)],
    ],
    "wrecks/wreck_ragusan_carrack":
    [
        ["finds/compass_rose_plate", Vector3(4.195, 0.03, 1.804)],
        ["sailor_box", Vector3(-0.013, 0.03, -0.118)],
        ["missions/brass_compass", Vector3(4.208, 0.03, -5.615)],
    ],
    "wrecks/wreck_brig":
    [
        ["finds/sextant", Vector3(-3.596, 0.03, 5.994)],
        ["finds/spyglass", Vector3(3.703, 0.03, -2.009)],
        ["ship_bell", Vector3(3.505, 0.03, -9.99)],
    ],
    "wrecks/wreck_steam_tug":
    [
        ["finds/porthole", Vector3(-3.403, 0.27, 2.014)],
        ["finds/ship_lantern", Vector3(3.413, 0.27, -2.978)],
        ["finds/pocket_watch", Vector3(2.885, 0.27, 5.998)],
    ],
    "wrecks/wreck_cargo_steamer":
    [
        ["finds/porthole", Vector3(4.689, 0.03, 9.499)],
        ["ship_bell", Vector3(-4.406, 0.03, -8.004)],
        ["missions/brass_compass", Vector3(3.594, 0.03, 0.028)],
    ],
    "wrecks/wreck_trawler":
    [
        ["finds/ship_lantern", Vector3(-3.014, 0.03, 1.203)],
        ["finds/porthole", Vector3(2.805, 0.03, -4.096)],
        ["sailor_box", Vector3(2.705, 0.03, 4.487)],
    ],
    "wrecks/wreck_gajeta":
    [
        ["finds/jug", Vector3(2.494, 0.03, -0.1)],
        ["finds/ship_lantern", Vector3(2.293, 0.03, 2.394)],
    ],
    "wrecks/wreck_yacht":
    [
        ["finds/spyglass", Vector3(2.25, 0.03, 1.097)],
        ["finds/pocket_watch", Vector3(-2.149, 0.03, -3.006)],
    ],
    "wrecks/wreck_lighthouse_boat":
    [
        ["finds/ship_lantern", Vector3(2.337, 0.03, 3.807)],
        ["finds/sextant", Vector3(-2.299, 0.03, -1.106)],
        ["finds/compass_rose_plate", Vector3(2.293, 0.03, -3.987)],
    ],
    "wrecks/wreck_roman_millstones":
    [
        ["amphora", Vector3(3.545, 0.045, -2.25)],
        ["missions/clay_lamp", Vector3(-3.53, 0.045, 3.59)],
    ],
    "wrecks/wreck_seaplane":
    [
        ["finds/pocket_watch", Vector3(3.002, 0.03, -2.006)],
        ["missions/brass_compass", Vector3(-2.795, 0.03, 2.206)],
    ],
    "wrecks/wreck_barge":
    [
        ["sailor_box", Vector3(3.808, 0.03, 4.99)],
        ["finds/ship_lantern", Vector3(-3.895, 0.03, -6.027)],
    ],
    "wrecks/wreck_field":
    [
        ["finds/porthole", Vector3(6.886, 0.117, -5.81)],
        ["finds/compass_rose_plate", Vector3(-5.088, 0.117, -9.266)],
        ["finds/sextant", Vector3(1.997, 0.117, 12.401)],
    ],
}
## What each find is: drawn this many times its size (the small things larger,
## to be seen from above: all about 1.3 m), its name (for the screen) and a
## true sentence about it, told when it is found.
# i18n: a find in a wreck (put into sentences as {thing}: "{mira} found {thing} in
# the wreck!"), then a true fact about it for children
const LOOKS := {
    "amphora": [1.0, "a Roman amphora", "The Romans carried wine and olive oil in jars like this."],
    "missions/greek_amphora":
    [2.0, "a Greek wine jar", "Greek sailors carried wine in tall clay jars with two handles."],
    "missions/clay_lamp":
    [10.0, "a clay oil lamp", "Long ago, people lit their houses with clay lamps and olive oil."],
    "ship_bell":
    [4.0, "a ship's bell", "A ship's bell rang every half hour, to tell the sailors the time."],
    "missions/brass_compass":
    [6.0, "a brass compass", "A compass needle always points north, even in fog and at night."],
    "sailor_box":
    [2.5, "a sailor's box", "Sailors kept everything they owned in one small wooden box."],
    "finds/porthole":
    [
        3.2,
        "a brass porthole",
        "A porthole is a ship's round window. Brass does not rust: it turns green."
    ],
    "finds/ship_lantern":
    [3.5, "a ship's lantern", "At night, ships carry lights, so that other ships can see them."],
    "finds/spyglass":
    [2.6, "a spyglass", "With a spyglass, a sailor could see a far island as if it were near."],
    "finds/pocket_watch":
    [12.0, "a silver pocket watch", "Sailors needed a good clock to know where they were at sea."],
    "finds/jug":
    [4.2, "a Venetian jug", "Venice made painted jugs and plates, and sold them all over the sea."],
    "finds/sextant":
    [5.5, "a sextant", "With a sextant, a sailor measured the Sun's height to find the way."],
    "finds/figurine":
    [9.0, "a clay dolphin", "The Greeks loved dolphins: they painted them on jars and coins."],
    "finds/compass_rose_plate":
    [
        5.2,
        "a compass rose plate",
        "A compass rose shows north, south, east and west, and the winds between."
    ],
}
## Off the coast, the wrecks keep this much water over them (metres), and lie
## no farther than this from their place.
const CLEAR_OVER := 2.0
const FARTHEST := 600.0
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
## The finds not picked up yet: {"id", "look", "at", "local" (where on the
## wreck: FINDS), "wreck", "size"}.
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
            var local: Vector3 = list[k][1]
            # Not under the sand the wreck sinks into.
            local.y = maxf(local.y, float(SHAPES[one["model"]][2]))
            var at: Vector2 = one["at"] + on_wreck(one, Vector2(local.x, local.z))
            var look: String = list[k][0]
            (
                finds
                . append(
                    {
                        "id": id,
                        "look": look,
                        "at": at,
                        "local": local,
                        "wreck": w,
                        "size": float(LOOKS[look][0]),
                    }
                )
            )


## How many times larger than made a wreck model is drawn (SCALES).
static func scale_of(model: String) -> float:
    return float(SCALES.get(model, 1.0))


## Where a point of a wreck's own metres (its model's x and z) lies from its
## middle, on the sea of the rules: the view turns the model by "turn" about
## its up axis, and the rules' y is the view's -z.
static func on_wreck(wreck_spot: Dictionary, local: Vector2) -> Vector2:
    var turn: float = wreck_spot["turn"]
    var x := local.x * cos(turn) + local.y * sin(turn)
    var z := -local.x * sin(turn) + local.y * cos(turn)
    return Vector2(x, -z)


## Where the wrecks of a region lie: {"model", "place", "at", "turn"} (turn:
## the view's turn of the model about its up axis). Off the coast, a wreck
## lies at the nearest spot to its place where the sea is as deep as it should
## be, along the coast (askew, as it came to rest), all of it in water deep
## enough to cover it (`fits`).
static func spots(region: Region) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for wreck_of: Array in WRECKS:
        var place: String = wreck_of[1]
        if not region.has_place(place):
            continue
        var at := region.place(place)
        var deep: float = wreck_of[2]
        if deep > 0.0:
            at = _lay(region, at, wreck_of)
        var spot := {"model": wreck_of[0], "place": place, "at": at, "turn": 0.0}
        spot["turn"] = _turn(region, at, wreck_of)
        result.append(spot)
    return result


## How far from the coast the sea is `deep` metres deep (Region.depth).
static func off_coast(deep: float) -> float:
    var share := clampf(
        (deep - Region.COAST_DEPTH) / (Region.OPEN_DEPTH - Region.COAST_DEPTH), 0.0, 1.0
    )
    var low := 0.0
    var high := 1.0
    for k in 30:
        var middle := (low + high) * 0.5
        if smoothstep(0.0, 1.0, middle) < share:
            low = middle
        else:
            high = middle
    return (low + high) * 0.5 * Region.SHELF


## Whether a wreck at `spot` lies wholly in water deep enough to cover it.
static func fits(region: Region, spot: Dictionary) -> bool:
    var shape: Array = SHAPES[spot["model"]]
    var half: Vector2 = shape[0]
    var over := float(shape[1]) - float(shape[2]) + CLEAR_OVER
    for u: float in [-1.0, 0.0, 1.0]:
        for v: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
            var point: Vector2 = spot["at"] + on_wreck(spot, Vector2(half.x * u, half.y * v))
            if region.is_land(point) or region.depth(point) < over:
                return false
    return true


## The nearest spot to `place` (rings round it, 4 m apart) where the coast is
## as far as the depth of `wreck_of` asks and the wreck fits.
static func _lay(region: Region, place: Vector2, wreck_of: Array) -> Vector2:
    var wanted := off_coast(wreck_of[2])
    var radius := 0.0
    while radius <= FARTHEST:
        var best := Vector2.INF
        var off := 3.0
        var count := maxi(1, ceili(TAU * radius / 4.0))
        for k in count:
            var at := place + Vector2.from_angle(TAU * k / count) * radius
            var miss := absf(region.distance(at) - wanted)
            if miss >= off:
                continue
            var spot := {"model": wreck_of[0], "at": at, "turn": _turn(region, at, wreck_of)}
            if fits(region, spot):
                best = at
                off = miss
        if best != Vector2.INF:
            return best
        radius += 4.0
    push_error("No room for the wreck off %s" % wreck_of[1])
    return place


## The turn of a wreck at `at`: along the coast, askew by its own turn.
static func _turn(region: Region, at: Vector2, wreck_of: Array) -> float:
    var out := region.away_from_coast(at)
    # (Its bow, the model's +z, would point out to sea at atan2(out.x, -out.y).)
    return atan2(out.x, -out.y) + PI * 0.5 + float(wreck_of[3])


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
            var look: Array = LOOKS[find["look"]]
            world.count("dive_finds")
            world.count("dive_find:" + str(find["look"]))
            world.reward(FIND_XP, 0, "A find in the wreck")
            world.event("dive_find", {"at": find["at"], "look": find["look"], "name": look[1]})
            world.remark(
                "",
                (
                    Grammar.format(tr("{mira} found {thing} in the wreck!"), {"thing": tr(look[1])})
                    + " "
                    + tr(look[2])
                ),
                7.0
            )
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
