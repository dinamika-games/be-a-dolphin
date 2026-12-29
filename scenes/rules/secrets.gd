class_name Secrets
extends RefCounted

## Things hidden all over the map (TODO.md, item 4), as GTA2 hid its secret
## tokens in every corner of its city: dozens in every region, each a lost
## thing glinting on the water (an amphora, a bell, a coin...), seen only from
## close by (the view draws them within SEEN metres), so that finding them
## takes looking: tucked against the coast in coves and by capes, or far out
## at sea. Every tenth found is a bonus. They are laid by the rules from the
## region's coasts, the same every time, and never near a place of the
## missions.

## How many a region has (fewer where the sea is small).
const COUNT := 40
## A thing is picked up this near (not while leaping), and seen from this far.
const PICK := 4.0
const SEEN := 60.0
## They keep this far apart, this far from every place of the region, and lie
## either this close to the coast or this far out.
const APART := 140.0
const AWAY_FROM_PLACES := 40.0
const BY_COAST := Vector2(7.0, 22.0)
const FAR_OUT := 350.0
## The looks of the things (ThingModels.TREASURES), by turn.
const LOOKS := ["amphora", "bell", "anchor", "box", "issa_coin", "korkyra_coin", "ragusa_coin"]
## Each one found, and each tenth more.
const XP := 6
const BONUS_EVERY := 10
const BONUS_XP := 25
## The candidates tried when laying them.
const TRIES := 6000

## The spots laid so far, by region (`lay`).
static var _laid := {}

## The things of this region not found yet: {"id", "at", "look"}.
var hidden: Array[Dictionary] = []
## How many the region has in all.
var total := 0
## The ids of the things found (of every region the session saw).
var found := {}


func populate(world: World) -> void:
    hidden.clear()
    var spots := lay(world.region, world.data.id, world.region.place(world.data.home))
    total = spots.size()
    for k in spots.size():
        var id := "%s_%d" % [world.data.id, k]
        if not found.has(id):
            hidden.append({"id": id, "at": spots[k], "look": LOOKS[k % LOOKS.size()]})


## How many of this region's have been found.
func found_here() -> int:
    return total - hidden.size()


## The spots of a region's secrets: random, but the same every time (the
## luck seeded by the region's id), each at sea, by the coast or far out,
## reached by water from `home` (the pod's home).
static func lay(region: Region, id: String, home: Vector2) -> PackedVector2Array:
    # Kept for every world of the region (laying them asks for many ways by
    # water): the coasts never change while the game runs.
    var key := "%s:%s" % [id, home]
    if not _laid.has(key):
        _laid[key] = _lay(region, id, home)
    return (_laid[key] as PackedVector2Array).duplicate()


static func _lay(region: Region, id: String, home: Vector2) -> PackedVector2Array:
    var luck := RandomNumberGenerator.new()
    luck.seed = hash("secrets:" + id)
    var result := PackedVector2Array()
    var by_coast := 0
    for k in TRIES:
        if result.size() >= COUNT:
            break
        var at := Vector2(
            luck.randf_range(-region.half_size.x, region.half_size.x),
            luck.randf_range(-region.half_size.y, region.half_size.y)
        )
        if not region.contains(at):
            continue
        var d := region.distance(at)
        var hugging := d >= BY_COAST.x and d <= BY_COAST.y
        # Two of three by the coast.
        if not hugging and (d < FAR_OUT or by_coast < result.size() * 2 / 3):
            continue
        if not _is_free(region, at, result):
            continue
        if not region.reaches(home, at):
            continue
        result.append(at)
        if hugging:
            by_coast += 1
    return result


static func _is_free(region: Region, at: Vector2, taken: PackedVector2Array) -> bool:
    for place: String in region.places:
        if region.place(place).distance_to(at) < AWAY_FROM_PLACES:
            return false
    for other in taken:
        if other.distance_to(at) < APART:
            return false
    return true


func step(world: World, _dt: float) -> void:
    if world.swimmer.is_leaping() or world.phase != World.Phase.SWIM:
        return
    var at := world.swimmer.position
    for secret in hidden:
        if (secret["at"] as Vector2).distance_to(at) < PICK:
            _find(world, secret)
            return


func _find(world: World, secret: Dictionary) -> void:
    hidden.erase(secret)
    found[secret["id"]] = true
    world.count("secrets")
    world.reward(XP, 0, "A secret")
    var here := found_here()
    world.event("secret", {"at": secret["at"], "found": here, "total": total})
    if here % BONUS_EVERY == 0:
        world.reward(BONUS_XP, 0, "Secrets")
        world.event("secret_bonus", {"found": here, "total": total})
        world.remark(
            "",
            Grammar.format(
                tr_n(
                    "{found} secret of {total} found! What an explorer.",
                    "{found} secrets of {total} found! What an explorer.",
                    here
                ),
                {"found": here, "total": total}
            )
        )


func to_dict() -> Dictionary:
    return {"found": found.keys()}


func from_dict(saved: Dictionary, world: World) -> void:
    for id: Variant in saved.get("found", []):
        found[str(id)] = true
    populate(world)
