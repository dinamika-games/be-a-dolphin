class_name Boosts
extends RefCounted

## Short boosts to pick up (TODO.md, item 9), as GTA2's power-ups: glowing
## bubbles floating at sea all over the map, each of a kind, which come back
## a while after they were taken. Swimming through one gives the pair its
## boost for a minute (both dolphins of two players share it):
##
## * **swift** (gold): a warm, fast stream about her: she swims faster and her
##   glide lasts longer;
## * **sonar** (violet): her clicks reach far: the secrets glint and show on
##   the map from SONAR_SEEN metres instead of Secrets.SEEN, and the finds of
##   the wrecks too.
##
## Taking one while it is still on adds to its time (up to LONGEST). Nothing
## is lost when it runs out; it only ends (a soft sound, the icon fades).

## The kinds, by turn when laid.
const KINDS := ["swift", "sonar"]
## How long a boost lasts, and the most it adds up to.
const SECONDS := 60.0
const LONGEST := 120.0
## How many a region has, how near they are taken (leaping through one
## takes it too), and after how long one taken comes back.
const COUNT := 14
const PICK := 5.0
const BACK := 240.0
## They lie this far from the coast (by), this far from every place of the
## missions, and this far apart.
const FROM_COAST := Vector2(18.0, 400.0)
const FROM_PLACES := 45.0
const APART := 220.0
const TRIES := 4000
## Swift: this much faster, gliding this much longer.
const SWIFT_SPEED := 1.25
const SWIFT_GLIDE := 1.8
## Sonar: the secrets and finds are seen from this far.
const SONAR_SEEN := 260.0
## Experience for taking one.
const XP := 2

## The spots laid so far, by region (`lay`).
static var _laid := {}

## The boosts of this region: {"id", "at", "kind", "back"} ("back": the world
## time it comes back after being taken, 0 while it floats there).
var spots: Array[Dictionary] = []
## The seconds left of each boost on now: kind -> seconds.
var active := {}
## How many taken, in all.
var taken := 0


func populate(world: World) -> void:
    spots.clear()
    var laid := lay(world.region, world.data.id)
    for k in laid.size():
        spots.append(
            {
                "id": "%s_boost_%d" % [world.data.id, k],
                "at": laid[k],
                "kind": KINDS[k % KINDS.size()],
                "back": 0.0
            }
        )


## The spots of a region's boosts: random, but the same every time.
static func lay(region: Region, id: String) -> PackedVector2Array:
    if not _laid.has(id):
        _laid[id] = _lay(region, id)
    return (_laid[id] as PackedVector2Array).duplicate()


static func _lay(region: Region, id: String) -> PackedVector2Array:
    var luck := RandomNumberGenerator.new()
    luck.seed = hash("boosts:" + id)
    var result := PackedVector2Array()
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
        if d < FROM_COAST.x or d > FROM_COAST.y:
            continue
        var free := true
        for place: String in region.places:
            if region.place(place).distance_to(at) < FROM_PLACES:
                free = false
                break
        for other in result:
            if other.distance_to(at) < APART:
                free = false
                break
        if free:
            result.append(at)
    return result


## Whether a boost of a kind is on now.
func has(kind: String) -> bool:
    return float(active.get(kind, 0.0)) > 0.0


## The share of a boost's time left (for the HUD's ring), 0 when off.
func share(kind: String) -> float:
    return clampf(float(active.get(kind, 0.0)) / SECONDS, 0.0, 1.0)


func speed_scale() -> float:
    return SWIFT_SPEED if has("swift") else 1.0


func glide_scale() -> float:
    return SWIFT_GLIDE if has("swift") else 1.0


## How far the secrets and the finds are seen from now.
func seen_from(normally: float) -> float:
    return maxf(normally, SONAR_SEEN) if has("sonar") else normally


## Whether a spot floats there now.
static func is_there(spot: Dictionary) -> bool:
    return float(spot["back"]) <= 0.0


func step(world: World, dt: float) -> void:
    for kind: String in active.keys():
        var left := float(active[kind]) - dt
        if left <= 0.0:
            active.erase(kind)
            world.event("boost_over", {"boost": kind})
        else:
            active[kind] = left
    for spot in spots:
        if not is_there(spot):
            if world.time >= float(spot["back"]):
                spot["back"] = 0.0
            continue
        for swimmer: Swimmer in world.dolphins():
            if swimmer.position.distance_to(spot["at"]) < PICK:
                _take(world, spot, swimmer)
                break


func to_dict() -> Dictionary:
    var away := {}
    for spot in spots:
        if not is_there(spot):
            away[spot["id"]] = true
    return {"active": active.duplicate(), "taken": taken, "away": away}


## A boost taken comes back with the next voyage (the world's time starts anew).
func from_dict(saved: Dictionary) -> void:
    active.clear()
    var on: Dictionary = saved.get("active", {})
    for kind: String in on:
        if kind in KINDS:
            active[kind] = clampf(float(on[kind]), 0.0, LONGEST)
    taken = int(saved.get("taken", 0))


func _take(world: World, spot: Dictionary, swimmer: Swimmer) -> void:
    var kind := str(spot["kind"])
    spot["back"] = world.time + BACK
    active[kind] = minf(LONGEST, float(active.get(kind, 0.0)) + SECONDS)
    taken += 1
    world.count("boosts")
    world.count("boosts:" + kind)
    world.apply_body()
    if world.partner != null:
        world.partner.apply_body()
    world.event("boost", {"boost": kind, "at": spot["at"]})
    world.reward_dolphin(swimmer, XP, 0, "Boost")
    var key := "boost_" + kind
    if not world.talk.talked_to.has(key):
        world.talk.talked_to[key] = world.time
        var line := (
            tr("A swift bubble! For a minute you swim faster and glide longer.")
            if kind == "swift"
            else tr("A sonar bubble! For a minute your clicks reach far: look for the glints.")
        )
        world.remark("", line, 6.0)
