# gdlint: disable=max-public-methods
# The world is the API of the mission steps (see scenes/missions/steps/).
class_name World
extends RefCounted

## The whole game at sea, as rules (DESIGN.md, sections 4 to 7): Mira and her
## hunger, experience and reputation; the pod, the characters, the boats, the
## fish and the sharks; tag, rescues, things to bring; the conversations; and
## the missions. `step` advances it all by dt seconds from what the player did,
## so the scene only draws it and a bot can play it headless.
##
## What happened in a step goes into `events` (for the sound, the effects and
## the toasts of the screen); the scene takes them with `take_events`.

enum Phase {
    ## Swimming freely.
    SWIM,
    ## Fleeing to a cove after a bite: she swims there by herself.
    FLEE,
    ## Resting in the cove; the player rests too.
    REST,
    ## Out of health: she faints, the screen goes dark.
    FAINT,
    ## By the nearest veterinarian, who holds her and treats her.
    TREAT,
}

## A superman tags, catches and rams this near (plus Mira's lunge step).
const LUNGE_REACH := 6.0
## Talking starts this near somebody with a shell, after this long without a superman.
const TALK_NEAR := 11.0
## A shy one hides when Mira rushes this near, faster than this share of her
## top speed, for this many seconds: she must come gently (DESIGN.md, section 4).
const SHY_NEAR := 18.0
const SHY_SPEED := 0.6
const HIDE_TIME := 4.0
const TALK_AFTER := 2.0
## After a bite she rests this long.
const REST := 30.0
## A shark bites this near, in front of it; it turns back after this many hits.
const BITE_NEAR := 4.5
const SHARK_HITS := 3
## Experience: per fish (by kind), per 100 m swum, per place found.
const XP_PER_100_M := 1
const XP_PER_PLACE := 10
## A place counts as found this near.
const FIND_NEAR := 60.0
## A person falls off a sailing boat every so often, from this reputation step on.
const RESCUE_FROM_STEP := 5
const RESCUE_EVERY := Vector2(200.0, 360.0)
const RESCUE_WAIT := 240.0
## A shark comes from the open sea every so often, from this reputation step on.
const SHARKS_FROM_STEP := 6
const SHARK_EVERY := Vector2(360.0, 540.0)
## The young of the pod swim beside Mira from this reputation step on.
const ESCORT_FROM_STEP := 10
## Things lying in the sea are picked up this near.
const PICK_NEAR := 3.5

var data: RegionData = null
var region: Region = null
var swimmer := Swimmer.new()
var hunger := Hunger.new()
var experience := Experience.new()
var reputation := Reputation.new()
var runner: MissionRunner = null
var tag := TagGame.new()
var rng := RandomNumberGenerator.new()

var phase := Phase.SWIM
var rest_left := 0.0
## Her health, and the veterinarians.
var care: Care
var conversation: Conversation = null
## A short remark that does not stop Mira: who, the line, and how long it still shows.
var remark_who := ""
var remark_text := ""
var remark_left := 0.0

var characters: Dictionary = {}  # id -> Creature
var creatures: Array[Creature] = []
var shoals: Array[Shoal] = []
var fish: Array[Fish] = []
## Things in the sea: {"kind", "id", "position"}; "litter" or a treasure's id.
var things: Array[Dictionary] = []
## The jellyfish and the seahorses.
var drifters: Drifters
## The treasure Mira carries in her beak ("" none).
var carrying := ""

## The counters of the pod's book: "caught", "caught:<fish>", "sharks", "rescues", "litter", ...
var counters: Dictionary = {}
## The places found, and the pages of the book (treasure ids).
var found: Dictionary = {}
var pages: Dictionary = {}
var time := 0.0
var events: Array[Dictionary] = []

var _talked_to: Dictionary = {}
var _queue: Array[Conversation] = []
var _swum_for_xp := 0.0
var _next_rescue := 0.0
var _next_shark := 0.0
var _castaway: Creature = null
var _castaway_boat: Creature = null
var _free_shark: Creature = null


func _init(region_data: RegionData, missions: Array[Mission], seed_value: int = 1) -> void:
    data = region_data
    rng.seed = seed_value
    region = Region.load_region(data.id)
    runner = MissionRunner.new(missions)
    var home := region.place(data.home)
    swimmer.position = home
    swimmer.heading = PI
    for character in data.characters:
        _add_character(character)
    for k in data.pod_size:
        var at := region.to_sea(home + Vector2.from_angle(rng.randf() * TAU) * 40.0, 6.0)
        var dolphin := spawn_dolphin(at)
        dolphin.temporary = false
        dolphin.home = home
    for ground in data.grounds:
        spawn_shoal(ground.fish, region.place(ground.place), ground.count, false, ground.radius)
    for treasure in data.treasures:
        things.append(
            {"kind": "treasure", "id": treasure.id, "position": region.place(treasure.place)}
        )
    drifters = Drifters.new(region, data, rng)
    care = Care.new(region, data.vets)
    _next_rescue = rng.randf_range(RESCUE_EVERY.x, RESCUE_EVERY.y)
    _next_shark = rng.randf_range(SHARK_EVERY.x, SHARK_EVERY.y)
    _apply_body()


## Start the first mission by itself, if it is one that does (the tutorial).
func begin() -> void:
    var first := runner.next_story()
    if first != null and first.starts_by_itself and not runner.is_done(first.id):
        _offer(first)


func step(dt: float, supermans: int, player_bank: float, holding: bool) -> void:
    time += dt
    remark_left = maxf(0.0, remark_left - dt)
    if conversation == null and not _queue.is_empty():
        conversation = _queue.pop_front()
        swimmer.boost *= 0.3
    if conversation == null and experience.to_pick > 0 and phase == Phase.SWIM and not tag.running:
        _offer_pick()
    if conversation != null:
        conversation.step(dt, supermans, player_bank)
        if conversation.is_over():
            _close_conversation()
        # While talking she glides on, straight.
        supermans = 0
        player_bank = 0.0
        holding = false

    match phase:
        Phase.FLEE:
            supermans = 0
            if swimmer.position.distance_to(swimmer.autopilot_to) < 15.0:
                phase = Phase.REST
                rest_left = REST
                swimmer.autopilot_to = Vector2.INF
                swimmer.boost = 0.0
                remark("", tr("Mira rests. You rest too."), REST)
                _event("rest")
        Phase.REST:
            supermans = 0
            player_bank = 0.0
            rest_left -= dt
            if rest_left <= 0.0:
                phase = Phase.SWIM
                remark("luna", tr("You are well again. Off you go!"))
                _event("rested")
        Phase.FAINT, Phase.TREAT:
            supermans = 0
            player_bank = 0.0
            holding = false
            care.step(self, dt)
    if phase == Phase.SWIM or phase == Phase.FLEE or phase == Phase.REST:
        care.heal(dt, phase == Phase.REST)

    _apply_body()
    for k in supermans:
        swimmer.kick()
        _event("stroke", {"at": swimmer.position})
        _lunge()
    var was_leaping := swimmer.is_leaping()
    swimmer.step(dt, region, player_bank, holding)
    if phase == Phase.TREAT:
        # Held by the veterinarian.
        swimmer.position = care.held_at()
    if swimmer.is_leaping() and not was_leaping:
        _count("leaps")
        _event("leap", {"at": swimmer.position})
    elif was_leaping and not swimmer.is_leaping():
        _event("splash", {"at": swimmer.position})

    if hunger.step(dt, swimmer.speed):
        _fed_by_pod()
    _swum_xp()
    _step_creatures(dt)
    _step_fish(dt)
    _step_drifters(dt)
    if tag.step(dt, swimmer):
        _tag_over()
    _step_sharks(dt)
    _step_things()
    _step_boats()
    _step_rescue(dt)
    _find_places()
    runner.step(self, dt)
    _update_shells()
    _maybe_talk()


## A mauve stinger makes Mira wobble and slow down; a seahorse is a sight.
func _step_drifters(dt: float) -> void:
    if drifters.step(dt, time, swimmer, region) and swimmer.wobble <= 0.0:
        swimmer.bump()
        _event("stung", {"at": swimmer.position})
        care.hurt(self, Care.STING_HURTS)
        if not _talked_to.has("stung"):
            _talked_to["stung"] = time
            remark("", tr("Ouch! A mauve stinger. Swim around the jellyfish, or leap over them."))
    drifters.step_lobsters(dt, swimmer, region, rng)
    if drifters.sees_seahorse(swimmer):
        remark("", tr("A seahorse! It holds on to the seagrass with its tail."))


func take_events() -> Array[Dictionary]:
    var result := events
    events = []
    return result


# --- For the missions ----------------------------------------------------------


func character(id: String) -> Creature:
    assert(characters.has(id), "no character %s in the region %s" % [id, data.id])
    return characters[id]


func has_creature(creature: Creature) -> bool:
    return creatures.has(creature)


func places_of(ids: Array[String]) -> PackedVector2Array:
    var result := PackedVector2Array()
    for id in ids:
        result.append(region.place(id))
    return result


## How many fish of a kind Mira caught in all ("" for every kind).
func caught(kind: String) -> int:
    return int(counters.get("caught" if kind == "" else "caught:" + kind, 0))


func picked(kind: String) -> int:
    return int(counters.get("picked:" + kind, 0))


func nearest_fish(kind: String, from: Vector2, within: float) -> Fish:
    var best: Fish = null
    var best_d := within
    for one in fish:
        if one.alive and (kind == "" or one.kind == kind):
            var d := one.position.distance_to(from)
            if d < best_d:
                best = one
                best_d = d
    return best


func nearest_thing(kind: String, from: Vector2) -> Vector2:
    var best := Vector2.INF
    for thing in things:
        var at: Vector2 = thing["position"]
        if (
            thing["kind"] == kind
            and (best == Vector2.INF or at.distance_to(from) < best.distance_to(from))
        ):
            best = at
    return best


## Somebody follows Mira, `keep` metres behind her, at most `top` metres per second.
func follow_mira(creature: Creature, keep: float, top: float) -> void:
    creature.mode = Creature.Mode.FOLLOW
    creature.keep = keep
    creature.top = top
    creature.set_meta("follows_mira", true)


func send_home(creature: Creature) -> void:
    creature.remove_meta("follows_mira")
    creature.waiting = false
    creature.top = maxf(creature.top, creature.cruise)
    if creature.kind == "boat" and not creature.route.is_empty():
        creature.mode = Creature.Mode.ROUTE
    else:
        creature.goal = Vector2.ZERO
        creature.mode = Creature.Mode.WANDER


func spawn_dolphin(at: Vector2) -> Creature:
    var dolphin := Creature.new()
    dolphin.kind = "dolphin"
    dolphin.position = at
    dolphin.heading = rng.randf() * TAU
    dolphin.home = at
    dolphin.length = rng.randf_range(2.3, 3.1)
    var grey := rng.randf_range(-0.06, 0.06)
    dolphin.colour = Color(0.42 + grey, 0.5 + grey, 0.58 + grey)
    dolphin.nick = rng.randi_range(0, 4)
    dolphin.cruise = rng.randf_range(4.0, 6.0)
    dolphin.temporary = true
    creatures.append(dolphin)
    return dolphin


## A shark comes from the open sea and circles the place.
func send_shark(around: Vector2) -> Creature:
    var shark := Creature.new()
    shark.kind = "shark"
    shark.name = tr("Blue shark")
    var from := region.place(data.open_sea)
    # It appears out of sight, on the way from the open sea.
    var way := region.way(around, from)
    var at := around
    var walked := 0.0
    for point in way:
        walked += at.distance_to(point)
        at = point
        if walked > 160.0:
            break
    shark.position = at
    shark.heading = atan2(around.x - at.x, around.y - at.y)
    shark.length = 2.6
    shark.cruise = 4.5
    shark.top = 8.0
    shark.turn_rate = deg_to_rad(45.0)
    shark.goal = around
    shark.keep = 28.0
    shark.mode = Creature.Mode.CIRCLE
    shark.temporary = true
    creatures.append(shark)
    _event("shark", {"at": at})
    return shark


func spawn_shoal(
    kind: String, at: Vector2, count: int, herded: bool, radius: float = 18.0
) -> Shoal:
    var shoal := Shoal.new()
    shoal.kind = kind
    shoal.anchor = at
    shoal.radius = radius
    shoal.herded = herded
    shoal.leader_phase = rng.randf() * TAU
    for k in count:
        var one := Fish.new()
        one.kind = kind
        one.anchor = at
        one.radius = radius
        one.phase = rng.randf() * TAU
        one.heading = rng.randf() * TAU
        one.position = region.to_sea(
            at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * radius, 3.0
        )
        shoal.fish.append(one)
        fish.append(one)
    shoals.append(shoal)
    return shoal


func scatter(kind: String, around: Vector2, count: int, spread: float) -> void:
    for k in count:
        var at := region.to_sea(
            around + Vector2.from_angle(rng.randf() * TAU) * spread * rng.randf_range(0.3, 1.0), 4.0
        )
        things.append({"kind": kind, "id": kind, "position": at})


## Mira whistles, and those who hear come (the sound and a ring on the screen).
func whistle() -> void:
    _event("whistle", {"at": swimmer.position})


## Somebody says lines; Mira stops to listen (a modal conversation).
func say(speaker: String, lines: Array[String]) -> void:
    var talk := Conversation.new()
    talk.speaker = speaker
    talk.speaker_name = _name_of(speaker)
    for line in lines:
        talk.lines.append(tr(line).format(_names()))
    _queue.append(talk)


## A short line that does not stop Mira.
func remark(speaker: String, text: String, seconds: float = 5.0) -> void:
    remark_who = _name_of(speaker)
    remark_text = text
    remark_left = seconds


func reward(xp: int, reputation_points: int, why: String) -> void:
    if xp > 0:
        var levels := experience.add(xp)
        _event("xp", {"amount": xp, "why": why})
        if levels > 0:
            _event("level", {"level": experience.level})
    if reputation_points > 0:
        var steps := reputation.add(reputation_points)
        _event("reputation", {"amount": reputation_points, "why": why})
        if steps > 0:
            _event("reputation_step", {"step": reputation.step(), "name": reputation.step_name()})


func mission_done(mission: Mission) -> void:
    _event("mission_done", {"title": mission.title, "story": mission.story})


## The way the arrow points now (Vector2.INF: none), and whether it is vague.
func target() -> Vector2:
    if phase != Phase.SWIM:
        return swimmer.autopilot_to if phase == Phase.FLEE else Vector2.INF
    if _castaway != null:
        return _castaway_boat.position if _castaway.has_meta("follows_mira") else _castaway.position
    if carrying != "":
        var treasure := _treasure(carrying)
        return character(treasure.recipient).position
    return runner.target(self)


func is_target_vague() -> bool:
    return phase == Phase.SWIM and _castaway == null and carrying == "" and runner.is_vague(self)


# --- Saving -----------------------------------------------------------------------


func to_dict() -> Dictionary:
    return {
        "region": data.id,
        "position": [swimmer.position.x, swimmer.position.y],
        "heading": swimmer.heading,
        "full": hunger.full,
        "fed_by_pod": hunger.fed_by_pod,
        "xp": experience.points,
        "level": experience.level,
        "picks": experience.picks.duplicate(),
        "to_pick": experience.to_pick,
        "reputation": reputation.points,
        "floor": reputation.floor_step,
        "missions": runner.to_dict(),
        "counters": counters.duplicate(),
        "found": found.keys(),
        "pages": pages.keys(),
        "homes": _character_homes(),
        "swum": swimmer.swum,
        "health": care.health,
    }


func from_dict(saved: Dictionary) -> void:
    var at: Array = saved.get("position", [swimmer.position.x, swimmer.position.y])
    swimmer.position = region.to_sea(Vector2(float(at[0]), float(at[1])), 4.0)
    swimmer.heading = float(saved.get("heading", swimmer.heading))
    swimmer.swum = float(saved.get("swum", 0.0))
    care.health = maxf(1.0, float(saved.get("health", Care.HEALTH)))
    hunger.full = float(saved.get("full", 1.0))
    hunger.fed_by_pod = int(saved.get("fed_by_pod", 0))
    experience.points = int(saved.get("xp", 0))
    experience.level = int(saved.get("level", 1))
    var picks: Dictionary = saved.get("picks", {})
    for step_name: String in Experience.STEPS:
        experience.picks[step_name] = int(picks.get(step_name, 0))
    experience.to_pick = int(saved.get("to_pick", 0))
    reputation.points = int(saved.get("reputation", 0))
    reputation.floor_step = int(saved.get("floor", 1))
    counters = (saved.get("counters", {}) as Dictionary).duplicate()
    for place: Variant in saved.get("found", []):
        found[str(place)] = true
    for page: Variant in saved.get("pages", []):
        pages[str(page)] = true
        things = things.filter(func(t: Dictionary) -> bool: return t["id"] != str(page))
    var homes: Dictionary = saved.get("homes", {})
    for id: String in homes:
        if characters.has(id):
            var home: Array = homes[id]
            var creature: Creature = characters[id]
            creature.home = Vector2(float(home[0]), float(home[1]))
            creature.position = region.to_sea(creature.home, 4.0)
    runner.from_dict(saved.get("missions", {}), self)
    _apply_body()


# --- The rules --------------------------------------------------------------------


func _add_character(spec: CharacterData) -> void:
    var creature := Creature.new()
    creature.id = spec.id
    creature.name = spec.name
    creature.kind = spec.kind
    creature.length = spec.length
    creature.colour = spec.colour
    creature.nick = spec.nick
    creature.calf = spec.calf
    creature.cruise = spec.cruise
    creature.top = spec.top
    creature.home = region.place(spec.home) if spec.home != "" else region.place(data.home)
    # A big ship (the ferry) starts well clear of the coast, all of its hull.
    creature.position = region.to_sea(
        creature.home + Vector2.from_angle(rng.randf() * TAU) * 15.0, maxf(5.0, spec.length * 0.6)
    )
    creature.heading = rng.randf() * TAU
    if spec.kind == "boat":
        # A big ship (the ferry) turns slowly, in a wide arc.
        creature.turn_rate = deg_to_rad(25.0 if spec.length < 20.0 else 10.0)
    if not spec.route.is_empty():
        creature.route = places_of(spec.route)
        creature.mode = Creature.Mode.ROUTE
    elif spec.kind in ["eel", "octopus", "net", "boat"]:
        creature.mode = Creature.Mode.IDLE
        creature.position = creature.home
        creature.cruise = 0.0
    characters[spec.id] = creature
    creatures.append(creature)


func _apply_body() -> void:
    swimmer.speed_scale = experience.speed_scale()
    swimmer.agility = experience.agility() * hunger.scale()
    swimmer.glide_scale = experience.glide_scale()
    swimmer.leap_scale = experience.leap_scale()
    swimmer.hunger_scale = hunger.scale()


## A superman near somebody is a lunge: it tags, rams or catches.
func _lunge() -> void:
    var reach := LUNGE_REACH + experience.lunge_reach()
    if tag.lunge(swimmer, reach):
        _event("tagged", {"at": swimmer.position})
        reward(4, 1, "Tag")
        return
    for creature in creatures:
        if (
            creature.kind == "shark"
            and creature.position.distance_to(swimmer.position) < reach + 2.5
        ):
            _ram(creature)
            return
    var forward := swimmer.forward()
    var take := 1
    for one in fish:
        if not one.alive:
            continue
        var to := one.position - swimmer.position
        if to.length() < reach and forward.dot(to.normalized()) > 0.2:
            _catch(one)
            # A lunge through the middle of a shoal of sardines catches several.
            if one.kind != "sardine" or take >= 3:
                return
            take += 1


func _catch(one: Fish) -> void:
    one.catch()
    var kind: Dictionary = Fish.KINDS[one.kind]
    hunger.eat(float(kind["food"]))
    _count("caught")
    _count("caught:" + one.kind)
    _event("caught", {"fish": one.kind, "at": one.position})
    reward(int(kind["xp"]), 0, "Fish")


func _ram(shark: Creature) -> void:
    var to_mira := (swimmer.position - shark.position).normalized()
    if shark.forward().dot(to_mira) > 0.7:
        _bite(shark)
        return
    shark.hits += 1
    # Stunned for a moment, it turns away slowly.
    shark.speed = 1.0
    shark.heading += 0.6 * signf(shark.forward().cross(to_mira))
    _event("ram", {"at": shark.position, "hits": shark.hits})
    if shark.hits >= maxi(2, SHARK_HITS - int(experience.picks["lunge"]) / 2):
        shark.go_to(region.place(data.open_sea))
        shark.set_meta("chased", true)
        shark.top = 10.0
        shark.cruise = 10.0
        _count("sharks")
        _event("chased", {"at": shark.position})
        reward(20, 5, "Shark")


func _bite(shark: Creature) -> void:
    if phase != Phase.SWIM:
        return
    shark.heading += PI * 0.5
    care.hurt(self, Care.BITE_HURTS)
    if phase == Phase.FAINT:
        _count("bites")
        _event("bite", {"at": swimmer.position})
        return
    phase = Phase.FLEE
    swimmer.bump()
    var nearest := region.place(data.coves[0])
    for cove in data.coves:
        var at := region.place(cove)
        if region.way_length(swimmer.position, at) < region.way_length(swimmer.position, nearest):
            nearest = at
    swimmer.autopilot_to = nearest
    _count("bites")
    _event("bite", {"at": swimmer.position})
    remark("", tr("Ouch! Mira flees to a quiet cove."), 6.0)


func _fed_by_pod() -> void:
    var lost := reputation.lose(Reputation.FED_BY_POD)
    var school := spawn_shoal(
        "mullet", region.to_sea(swimmer.position + swimmer.forward() * 15.0, 3.0), 5, false
    )
    for one in school.fish:
        one.back = 1.0e9
    remark("luna", tr("The pod herds a shoal to you. Eat, little one, but learn to hunt!"), 7.0)
    _event("fed_by_pod", {"lost_steps": lost})


func _swum_xp() -> void:
    if swimmer.swum - _swum_for_xp >= 100.0:
        _swum_for_xp += 100.0
        experience.add(XP_PER_100_M)


func _step_creatures(dt: float) -> void:
    var escorts := 0
    Crowd.steering(creatures, swimmer)
    for creature in creatures:
        if creature.has_meta("follows_mira"):
            creature.target = swimmer.position - swimmer.forward() * creature.keep
        elif (
            reputation.step() >= ESCORT_FROM_STEP
            and creature.kind == "dolphin"
            and creature.id == ""
            and not creature.temporary
            and escorts < 3
            and creature.position.distance_to(swimmer.position) < 120.0
            and phase == Phase.SWIM
        ):
            # The young of the pod swim beside the dolphin they follow.
            escorts += 1
            creature.mode = Creature.Mode.FOLLOW
            creature.target = swimmer.position + Vector2.from_angle(escorts * 2.1) * 6.0
            creature.keep = 2.0
            creature.top = 14.0
        elif (
            creature.mode == Creature.Mode.FOLLOW
            and not creature.it
            and creature.kind == "dolphin"
            and not tag.players.has(creature)
        ):
            creature.mode = Creature.Mode.WANDER
        if creature.present:
            creature.step(dt, region, rng)
    Crowd.separate(creatures, swimmer, region)
    _step_shy(dt)


## The octopus hides in the rocks when Mira rushes at it, and comes out when
## she waits or comes slowly.
func _step_shy(dt: float) -> void:
    for creature in creatures:
        if creature.kind != "octopus":
            continue
        var rushing := swimmer.speed > SHY_SPEED and not swimmer.is_leaping()
        if rushing and creature.position.distance_to(swimmer.position) < SHY_NEAR:
            if creature.hiding <= 0.0:
                _event("hid", {"at": creature.position})
                if time - float(_talked_to.get("hid_" + creature.id, -1000.0)) > 60.0:
                    _talked_to["hid_" + creature.id] = time
                    remark(
                        "",
                        tr("{name} hid in the rocks. Come slowly, and wait.").format(
                            {"name": creature.name}
                        )
                    )
            creature.hiding = HIDE_TIME
        else:
            creature.hiding = maxf(0.0, creature.hiding - dt)


func _step_fish(dt: float) -> void:
    for shoal in shoals:
        shoal.step(dt, region, swimmer.position)
        shoal.school(dt, swimmer.position, swimmer.forward(), rng)
    for one in fish:
        one.step(dt, region, swimmer.position, rng)
    # The shoals the pod herded to a hungry Mira do not come back.
    shoals = shoals.filter(
        func(s: Shoal) -> bool:
            return s.fish.any(func(f: Fish) -> bool: return f.alive or f.back < 1.0e8)
    )
    fish = fish.filter(func(f: Fish) -> bool: return f.alive or f.back < 1.0e8)


func _tag_over() -> void:
    var tags := tag.tags_by_mira
    reward(15 + 5 * tags, 3 + tags, "Tag")
    _count("tag_games")
    _event("tag_over", {"tags": tags})
    remark("iva", tr("What a game! Everybody, leap!"))


func _step_sharks(dt: float) -> void:
    if reputation.step() >= SHARKS_FROM_STEP and _free_shark == null and runner.story == null:
        _next_shark -= dt
        if _next_shark <= 0.0:
            _next_shark = rng.randf_range(SHARK_EVERY.x, SHARK_EVERY.y)
            _free_shark = send_shark(region.place(data.home))
            remark("brko", tr("A shark near the calves! Ram it from the side!"))
    for shark: Creature in creatures.duplicate():
        if shark.kind != "shark":
            continue
        if shark.has_meta("chased"):
            if shark.has_arrived() or shark.position.distance_to(swimmer.position) > 250.0:
                creatures.erase(shark)
                if shark == _free_shark:
                    _free_shark = null
            continue
        # Its jaws are in front.
        var to_mira := swimmer.position - shark.position
        if (
            to_mira.length() < BITE_NEAR
            and shark.forward().dot(to_mira.normalized()) > 0.8
            and phase == Phase.SWIM
        ):
            _bite(shark)


func _step_things() -> void:
    for thing: Dictionary in things.duplicate():
        var at: Vector2 = thing["position"]
        if at.distance_to(swimmer.position) > PICK_NEAR or swimmer.is_leaping():
            continue
        if thing["kind"] == "treasure":
            var treasure := _treasure(str(thing["id"]))
            if carrying != "" or reputation.step() < treasure.reputation:
                continue
            carrying = treasure.id
            things.erase(thing)
            _event("picked", {"thing": treasure.id})
            remark(
                "",
                tr("Mira found {thing}! Bring it to {who}.").format(
                    {"thing": tr(treasure.name), "who": _name_of(treasure.recipient)}
                )
            )
        else:
            things.erase(thing)
            _count("picked:" + str(thing["kind"]))
            _event("picked", {"thing": thing["kind"]})
            reward(2, 0, "Litter")
    if carrying != "":
        var treasure := _treasure(carrying)
        if character(treasure.recipient).position.distance_to(swimmer.position) < 12.0:
            carrying = ""
            pages[treasure.id] = true
            _count("treasures")
            reward(treasure.xp, treasure.reputation_points, treasure.name)
            say(treasure.recipient, [treasure.fact])
            _event("delivered", {"thing": treasure.id})


func _step_boats() -> void:
    # The bow wave of a moving boat carries Mira at its speed, without strokes.
    for creature in creatures:
        if creature.kind != "boat" or creature.speed < 2.0:
            continue
        var to := swimmer.position - creature.position
        var ahead := creature.forward().dot(to)
        var aside := absf(creature.forward().cross(to))
        if ahead > creature.length * 0.4 and ahead < creature.length * 0.4 + 8.0 and aside < 4.0:
            var share := creature.speed / (Swimmer.TOP_SPEED * swimmer.speed_scale)
            if swimmer.boost < share:
                swimmer.boost = minf(1.0, share + 0.1)
                if not creature.has_meta("ridden"):
                    creature.set_meta("ridden", true)
                    _count("bow_rides")
                    _event("bow_ride", {"at": swimmer.position})
                    reward(5, 1, "Bow wave")


func _step_rescue(dt: float) -> void:
    if _castaway != null:
        _castaway.timer += dt
        var held := _castaway.has_meta("follows_mira")
        if not held and _castaway.position.distance_to(swimmer.position) < 5.0:
            follow_mira(_castaway, 2.0, 7.0)
            _castaway.present = true
            remark("", tr("Hold on! Now take them back to their boat."))
        if held and _castaway.position.distance_to(_castaway_boat.position) < 10.0:
            _count("rescues")
            reward(30, 12, "Rescue")
            remark("", tr("They're waving at you!"))
            _event("rescued", {"at": _castaway.position})
            _end_rescue()
        elif not held and _castaway.timer > RESCUE_WAIT:
            remark("", tr("Another boat picked them up. Nobody was hurt."))
            _end_rescue()
        return
    if reputation.step() < RESCUE_FROM_STEP or runner.story != null:
        return
    _next_rescue -= dt
    if _next_rescue > 0.0:
        return
    _next_rescue = rng.randf_range(RESCUE_EVERY.x, RESCUE_EVERY.y)
    for creature in creatures:
        var d := creature.position.distance_to(swimmer.position)
        if (
            creature.kind == "boat"
            and creature.id.begins_with("sailing")
            and d > 80.0
            and d < 700.0
        ):
            fall_overboard(creature)
            return


## A child falls off `boat` (a sailing boat), which stops and waits for them.
func fall_overboard(boat: Creature) -> Creature:
    _castaway_boat = boat
    boat.mode = Creature.Mode.IDLE
    boat.home = boat.position
    _castaway = Creature.new()
    _castaway.kind = "person"
    _castaway.name = tr("A child in the water")
    _castaway.length = 1.2
    _castaway.position = region.to_sea(boat.position - boat.forward() * 12.0, 3.0)
    _castaway.home = _castaway.position
    _castaway.mode = Creature.Mode.IDLE
    _castaway.cruise = 0.0
    _castaway.temporary = true
    creatures.append(_castaway)
    _event("cry", {"at": _castaway.position})
    remark("", tr("A cry and a splash! Somebody fell off a boat."))
    return _castaway


func _end_rescue() -> void:
    creatures.erase(_castaway)
    send_home(_castaway_boat)
    _castaway = null
    _castaway_boat = null


func _find_places() -> void:
    for place: String in region.places:
        if not found.has(place) and region.place(place).distance_to(swimmer.position) < FIND_NEAR:
            found[place] = true
            if found.size() > 1:
                experience.add(XP_PER_PLACE)
                _event("found", {"place": place})


func _update_shells() -> void:
    var step := reputation.step()
    for id: String in characters:
        var creature: Creature = characters[id]
        creature.shell = runner.shell_of(id, step)


## Stopping near somebody with a shell, or somebody who greets, starts a conversation.
func _maybe_talk() -> void:
    if conversation != null or phase != Phase.SWIM or tag.running:
        return
    if swimmer.since_kick < TALK_AFTER:
        return
    for id: String in characters:
        var creature: Creature = characters[id]
        if not creature.present or creature.position.distance_to(swimmer.position) > TALK_NEAR:
            continue
        if creature.hiding > 0.0:
            continue
        var offer := runner.offer_from(id, reputation.step())
        if offer != null:
            _offer(offer)
            return
        # A greeting, once in a while.
        if time - float(_talked_to.get(id, -1000.0)) > 90.0:
            _talked_to[id] = time
            var spec := _character_data(id)
            var greeting := spec.greeting(reputation.step()) if spec != null else ""
            if greeting != "":
                remark(id, tr(greeting).format(_names()))
            return


func _offer(mission: Mission) -> void:
    var talk := Conversation.new()
    talk.purpose = "offer"
    talk.mission = mission
    talk.speaker = mission.giver
    talk.speaker_name = _name_of(mission.giver)
    for line in mission.offer:
        talk.lines.append(tr(line).format(_names()))
    if not mission.starts_by_itself:
        talk.answers = PackedStringArray([tr(mission.decline), tr(mission.accept)])
    _talked_to[mission.giver] = time
    _queue.append(talk)
    _event("offer", {"title": mission.title})


## A new level: two of the four steps, on cards, each with who teaches it.
func _offer_pick() -> void:
    var talk := Conversation.new()
    talk.purpose = "pick"
    talk.speaker = ""
    talk.speaker_name = ""
    talk.lines.append(
        tr("Level {level}! Mira is faster and more agile. Pick what to learn:").format(
            {"level": experience.level}
        )
    )
    var options: Array = Experience.STEPS.duplicate()
    # The two least picked, so that every step comes round.
    options.sort_custom(
        func(a: String, b: String) -> bool:
            return int(experience.picks[a]) < int(experience.picks[b])
    )
    var first := str(options[rng.randi_range(0, 1)])
    var second := str(options[2 if first == str(options[0]) else 0])
    for option: String in [first, second]:
        talk.answers.append(option)
    conversation = talk


func _close_conversation() -> void:
    var talk := conversation
    conversation = null
    match talk.purpose:
        "offer":
            if talk.answers.is_empty() or talk.chosen == 1:
                runner.accept(talk.mission, self)
                _event("accepted", {"title": talk.mission.title})
        "pick":
            experience.pick(talk.answers[talk.chosen])
            _apply_body()
            _event("picked_step", {"step": talk.answers[talk.chosen]})


func _treasure(id: String) -> Treasure:
    for treasure in data.treasures:
        if treasure.id == id:
            return treasure
    assert(false, "no treasure %s" % id)
    return null


func _character_data(id: String) -> CharacterData:
    for spec in data.characters:
        if spec.id == id:
            return spec
    return null


func _name_of(id: String) -> String:
    if id == "":
        return ""
    var spec := _character_data(id)
    return tr(spec.name) if spec != null else id


func _names() -> Dictionary:
    return {"mira": tr("Mira")}


func _character_homes() -> Dictionary:
    var result := {}
    for id: String in characters:
        var creature: Creature = characters[id]
        result[id] = [creature.home.x, creature.home.y]
    return result


func _count(counter: String, amount: int = 1) -> void:
    counters[counter] = int(counters.get(counter, 0)) + amount


func _event(kind: String, details: Dictionary = {}) -> void:
    details["kind"] = kind
    events.append(details)
