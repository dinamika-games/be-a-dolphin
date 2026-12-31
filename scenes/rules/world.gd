# gdlint: disable=max-public-methods
# The world is the API of the mission steps (see scenes/missions/steps/).
class_name World
extends RefCounted

## The whole game at sea, as rules (DESIGN.md, sections 4 to 7): Mira and her
## hunger, experience and reputation; the pod, the characters, the boats, the
## fish and the sharks; tag, rescues, things to bring; the conversations; and
## the missions. `step` advances it all by dt seconds from what the player did,
## so the scene only draws it and a test can play it headless.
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
## A shy one hides when Mira rushes this near, faster than this share of her
## top speed, for this many seconds: she must come gently (DESIGN.md, section 4).
const SHY_NEAR := 18.0
const SHY_SPEED := 0.6
const HIDE_TIME := 4.0
## After a bite she rests this long.
const REST := 30.0
## Bitten, she swims to the cove by herself at most this long (seconds), and
## rests where she is if it takes longer: the game never holds a player.
const FLEE_LONGEST := 60.0
## Experience: per fish (by kind), per 100 m swum, per place found.
const XP_PER_100_M := 1
const XP_PER_PLACE := 10
## A place counts as found this near.
const FIND_NEAR := 60.0
## The young of the pod swim beside Mira from this reputation step on.
const ESCORT_FROM_STEP := 10
## The creatures farther from Mira than this (out of sight: they are drawn to
## 320 m) move in steps this many times longer, one in so many of them each
## step, and keep clear only of each other's bodies, not of each other's ways.
const OUT_OF_SIGHT := 400.0
const OUT_OF_SIGHT_EVERY := 4
## Fish are drawn only this near (FishViews.REACH, 160 m, and a margin):
## farther they swim their circles in coarser steps, as the creatures do.
const FISH_SEEN := 200.0
## Things lying in the sea are picked up this near.
const PICK_NEAR := 3.5

var data: RegionData = null
var region: Region = null
var swimmer := Swimmer.new()
var hunger := Hunger.new()
var experience := Experience.new()
var reputation := Reputation.new()
## Timing World.step by its parts (dev/missions/profile_step.gd): on,
## `profile` sums the microseconds each part took.
var profiling := false
var profile := {}
var pods := Pods.new()
var runner: MissionRunner = null
var tag := TagGame.new()
var rng := RandomNumberGenerator.new()

var phase := Phase.SWIM
var rest_left := 0.0
## How long she has been swimming to the cove by herself.
var flee_time := 0.0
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
## How many shoals the pod herded to a hungry Mira (or partner) are still
## swimming: their fish never come back (`back` 1.0e9), and they go once eaten.
var pod_shoals := 0
## Things in the sea: {"kind", "id", "position"}; "litter" or a treasure's id;
## with "stays", only to be counted, not taken (CollectStep.take).
var things: Array[Thing] = []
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

## The talking, the sharks, and what the boats bring.
var talk := Talk.new()
var sharks: Sharks
var boats: Boats
## The sea caves and the rock arches.
var caves: Caves
## The time of day and the weather.
var weather := Weather.new()
## What the people of the harbours think of Mira, and her shows by the boats.
var harbour := Harbour.new()
## How Mira's own pod feels, the rangers of the marine park, and what each
## town thinks of her (TODO.md, item 1).
var pod_mood := PodMood.new()
var rangers := Rangers.new()
var townsfolk := Townsfolk.new()
## One event setting off the next (TODO.md, item 2).
var chains := Chains.new()
## The races, the herding, the frenzies and the wave riding (TODO.md, item 3).
var activities := Activities.new()
## The things hidden all over the map, and the dives to the wrecks (TODO.md,
## item 4).
var secrets := Secrets.new()
var dives := Dives.new()
## The people with routines of their own, by the time of day (TODO.md, item 5).
var traffic := Traffic.new()
## The second player's dolphin (DESIGN.md, section 10), null for one player,
## and what the two do together.
var partner: Partner = null
var together := Together.new()
## The pod sleeping in its bay at night, and the break suggested there.
var pod_sleep := PodSleep.new()
## The currents to ride and the boosts to pick up (TODO.md, item 9).
var currents := Currents.new()
var boosts := Boosts.new()
## Two players playing a game of their own (TwoPlayerGame: a race or a
## mission together, no experience, nothing saved), or null for a voyage.
var game: TwoPlayerGame = null

var _swum_for_xp := 0.0
var _steps := 0
## The way by water to the cove, while she swims there by herself.
var _flee_way := PackedVector2Array()
var _lap_at := 0
## How deep the events raised while others are noticed go (World.event).
## The seconds until she can snap up the next fish (FishGrounds.SNAP_EVERY).
var _snap_in := 0.0
var _noticing := 0


func _init(region_data: RegionData, missions: Array[Mission], seed_value: int = 1) -> void:
    data = region_data
    rng.seed = seed_value
    weather.seed_value = seed_value
    chains = Chains.new(seed_value)
    region = Region.load_region(data.id)
    runner = MissionRunner.new(missions)
    runner.region = data.id
    runner.liking = liking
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
    runner.pods = pods
    pods.populate(self)
    rangers.populate(self)
    townsfolk.populate(self)
    activities.populate(self)
    secrets.populate(self)
    dives.populate(self)
    traffic.populate(self)
    currents.populate(self)
    boosts.populate(self)
    for ground in data.grounds:
        spawn_shoal(ground.fish, region.place(ground.place), ground.count, false, ground.radius)
    for treasure in data.treasures:
        things.append(Thing.new("treasure", treasure.id, region.place(treasure.place)))
    drifters = Drifters.new(region, data, rng)
    care = Care.new(region, data.vets)
    drifters.clear_weevers_near(region, care.spots(), Care.NO_WEEVERS)
    sharks = Sharks.new(rng)
    boats = Boats.new(rng)
    caves = Caves.new(region)
    apply_body()


## Start the first mission by itself, if it is one that does (the tutorial).
func begin() -> void:
    if game != null:
        # Two players: their game sets the sea up, and nobody offers a mission.
        game.begin(self)
        return
    update_reputation_ceiling()
    var first := runner.next_story()
    if first != null and first.starts_by_itself and not runner.is_done(first.id):
        talk.offer(self, first)


## Step by dt seconds with the player's supermans, bank and hold, and her
## jumps (the head above the camera panel's jump line: a leap however fast
## she swims, DESIGN.md section 11).
func step(dt: float, supermans: int, player_bank: float, holding: bool, jumps: int = 0) -> void:
    time += dt
    Visitors.update(self)
    if profiling:
        _lap_at = Time.get_ticks_usec()
    # The story may go on by other ways than a reward (a choice closing a story
    # mission): the saved reputation counts then too.
    if update_reputation_ceiling() > 0:
        event("reputation_step", {"step": reputation.step(), "name": reputation.step_name()})
    remark_left = maxf(0.0, remark_left - dt)
    weather.step(self, dt)
    _lap("reputation, weather")
    var talking := talk.step(self, dt, supermans, player_bank)
    if talking:
        # While talking she glides on, straight.
        supermans = 0
        player_bank = 0.0
        holding = false
    if talking or phase != Phase.SWIM:
        swimmer.effort = 0.0

    match phase:
        Phase.FLEE:
            supermans = 0
            flee_time += dt
            swimmer.autopilot_via = _flee_next()
            if (
                swimmer.position.distance_to(swimmer.autopilot_to) < 15.0
                or flee_time > FLEE_LONGEST
            ):
                phase = Phase.REST
                rest_left = REST
                swimmer.autopilot_to = Vector2.INF
                swimmer.autopilot_via = Vector2.INF
                _flee_way = PackedVector2Array()
                swimmer.boost = 0.0
                remark("", tr("{mira} rests. You rest too."), REST)
                event("rest")
        Phase.REST:
            supermans = 0
            player_bank = 0.0
            rest_left -= dt
            if rest_left <= 0.0:
                phase = Phase.SWIM
                remark("luna", tr("You are well again. Off you go!"))
                event("rested")
        Phase.FAINT, Phase.TREAT:
            supermans = 0
            player_bank = 0.0
            holding = false
            care.step(self, dt)
    if phase == Phase.SWIM or phase == Phase.FLEE or phase == Phase.REST:
        care.heal(dt, phase == Phase.REST)

    _lap("talk, phases")
    apply_body()
    caves.step(self, dt, supermans)
    _lap("body, caves")
    for k in supermans:
        swimmer.kick()
        event("stroke", {"at": swimmer.position})
        _lunge()
        together.stroked(self, false)
    # A jump only while she swims free: not while talking, resting or in a cave.
    var free := not talking and phase == Phase.SWIM and caves.inside == null
    var was_leaping := swimmer.is_leaping()
    if jumps > 0 and free:
        swimmer.leap_now()
    swimmer.drift = (
        (
            weather.push(region, swimmer.position, time)
            + currents.push(swimmer.position, swimmer.forward())
        )
        if phase == Phase.SWIM
        else Vector2.ZERO
    )
    swimmer.step(dt, caves.walls(), player_bank, holding)
    if phase == Phase.TREAT:
        # Held by the veterinarian.
        swimmer.position = care.held_at()
    if swimmer.is_leaping() and not was_leaping:
        count("leaps")
        event("leap", {"at": swimmer.position})
    elif was_leaping and not swimmer.is_leaping():
        event("splash", {"at": swimmer.position})

    _lap("swimmer")
    if hunger.step(dt, swimmer.speed):
        _fed_by_pod()
    _swum_xp()
    _lap("hunger")
    _step_creatures(dt)
    _lap("creatures")
    _step_fish(dt)
    _snap_up(dt)
    _lap("fish")
    _step_drifters(dt)
    _lap("drifters")
    if tag.step(dt, swimmer):
        _tag_over()
    sharks.step(self, dt)
    _step_things()
    _lap("tag, sharks, things")
    boats.step(self, dt)
    _lap("boats")
    harbour.step(self, dt)
    pod_mood.step(self, dt)
    rangers.step(self, dt)
    townsfolk.step(self, dt)
    _lap("harbour, pod, rangers, towns")
    chains.step(self, dt)
    _lap("chains")
    activities.step(self, dt)
    secrets.step(self, dt)
    dives.step(self, dt)
    traffic.step(self, dt)
    pod_sleep.step(self, dt)
    currents.step(self, dt)
    boosts.step(self, dt)
    _lap("activities, finds")
    _find_places()
    runner.step(self, dt)
    if game != null:
        game.step(self, dt)
    _lap("missions")
    talk.update_shells(self)
    talk.maybe_talk(self)
    _lap("shells, offers")


## With `profiling` on, the microseconds since the last lap go to
## `profile[name]`; off, it costs a test.
func _lap(name: String) -> void:
    if not profiling:
        return
    var now := Time.get_ticks_usec()
    profile[name] = int(profile.get(name, 0)) + now - _lap_at
    _lap_at = now


## The next point of the way by water to the cove (a straight line would run
## her into a cape or a quay, along which she would slide for ever).
func _flee_next() -> Vector2:
    var at := swimmer.position
    var to := swimmer.autopilot_to
    if region.clear_line(at, to, 4.0):
        return to
    if _flee_way.is_empty() or _steps % 30 == 0:
        _flee_way = region.way(at, to)
    while _flee_way.size() > 1 and at.distance_to(_flee_way[0]) < 14.0:
        _flee_way.remove_at(0)
    return _flee_way[0] if not _flee_way.is_empty() else to


## A mauve stinger makes Mira wobble and slow down; a seahorse is a sight.
func _step_drifters(dt: float) -> void:
    if drifters.step(dt, time, swimmer, region) and swimmer.wobble <= 0.0:
        swimmer.bump()
        event("stung", {"at": swimmer.position})
        care.hurt(self, Care.STING_HURTS, "sting")
        if not talk.talked_to.has("stung"):
            talk.talked_to["stung"] = time
            remark("", tr("Ouch! A mauve stinger. Swim around the jellyfish, or leap over them."))
    drifters.step_lobsters(dt, swimmer, region, rng)
    _step_weevers()
    if drifters.sees_seahorse(swimmer):
        remark("", tr("A seahorse! It holds on to the seagrass with its tail."))


## A weever's spines hurt Mira so badly that she faints (and wakes at the
## veterinarian's); she is warned when she comes near one.
func _step_weevers() -> void:
    if phase != Phase.SWIM or care.is_safe():
        return
    var at := swimmer.position
    if not swimmer.is_leaping() and drifters.weever_near(at, Drifters.WEEVER_REACH) >= 0:
        count("weever_stings")
        event("weever", {"at": at})
        care.hurt(self, Care.WEEVER_HURTS, "weever")
    elif (
        drifters.weever_near(at, Drifters.WEEVER_WARNS) >= 0
        and time - float(talk.talked_to.get("weever", -1000.0)) > 60.0
    ):
        talk.talked_to["weever"] = time
        remark(
            "",
            tr("Careful, a weever in the sand! Its spines are venomous: go round, or leap!"),
            6.0
        )


func take_events() -> Array[Dictionary]:
    var result := events
    events = []
    return result


# --- For the missions ----------------------------------------------------------


func character(id: String) -> Creature:
    assert(characters.has(id), "no character %s in the region %s" % [id, data.id])
    return characters[id]


## How much a group that gives work (Mission.group) likes Mira: 0 not at
## all, 1 fond, 2 more, 3 most. The fishermen and the sailors by Harbour, the
## rangers by Rangers, a town (its place) by Townsfolk.
func liking(group: String) -> int:
    var have := 0
    var starts: Array = []
    match group:
        Harbour.FISHERMEN, Harbour.SAILORS:
            have = int(harbour.fondness.get(group, 0))
            starts = [Harbour.FOND, 10, 20]
        Rangers.ID:
            have = rangers.points
            starts = [Rangers.FOND, 15, 30]
        _:
            return townsfolk.step_of(group) if townsfolk.towns.has(group) else 0
    var result := 0
    for start: int in starts:
        if have >= start:
            result += 1
    return result


## Whether Mira picked this answer of a choice (ChoiceStep, MissionRunner.flags).
func has_flag(flag: String) -> bool:
    return runner.has_flag(flag)


## The players' dolphins: Mira's swimmer, and the partner's with two players.
func dolphins() -> Array[Swimmer]:
    var result: Array[Swimmer] = [swimmer]
    if partner != null:
        result.append(partner.swimmer)
    return result


## How far the nearer of the players' dolphins is from a point (the missions'
## "near"-steps count either dolphin: DESIGN.md, section 10).
func dolphin_distance(point: Vector2) -> float:
    var result := swimmer.position.distance_to(point)
    if partner != null:
        result = minf(result, partner.swimmer.position.distance_to(point))
    return result


## The players' dolphin nearer to a point.
func nearer_dolphin(point: Vector2) -> Swimmer:
    if (
        partner != null
        and partner.swimmer.position.distance_to(point) < swimmer.position.distance_to(point)
    ):
        return partner.swimmer
    return swimmer


## The second player joins (DESIGN.md, section 10): their dolphin beside Mira.
func join_partner() -> Partner:
    if partner == null:
        partner = Partner.new(self)
        if game != null:
            game.joined(self, partner)
    return partner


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
        var at := thing.position
        if (
            thing.kind == kind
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
    dolphin.looks = rng.randi()
    dolphin.cruise = rng.randf_range(4.0, 6.0)
    dolphin.temporary = true
    creatures.append(dolphin)
    return dolphin


## A shark comes from the open sea and circles the place (Sharks).
func send_shark(around: Vector2) -> Creature:
    return sharks.send(self, around)


## A child falls off `boat` (a sailing boat), which stops and waits for them (Boats).
func fall_overboard(boat: Creature) -> Creature:
    return boats.fall_overboard(self, boat)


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
        things.append(Thing.new(kind, kind, at))


## Mira whistles, and those who hear come (the sound and a ring on the screen).
func whistle() -> void:
    event("whistle", {"at": swimmer.position})


## Somebody says lines; Mira stops to listen (a modal conversation).
func say(speaker: String, lines: Array[String]) -> void:
    talk.say(self, speaker, lines)


## A short line that does not stop Mira ({mira}, {she}, ... are the players' words, Talk.names).
func remark(speaker: String, text: String, seconds: float = 5.0) -> void:
    remark_who = talk.name_of(self, speaker)
    remark_text = Grammar.format(text, Talk.names())
    remark_left = seconds


## A reward for what one of the players' dolphins did: the experience is its
## own, the reputation the pair's.
func reward_dolphin(by: Swimmer, xp: int, reputation_points: int, why: String) -> void:
    if partner != null and by == partner.swimmer:
        if xp > 0:
            partner.experience.add(xp)
            event("xp", {"amount": xp, "why": why, "partner": true})
        reward(0, reputation_points, why)
    else:
        reward(xp, reputation_points, why)


func reward(xp: int, reputation_points: int, why: String) -> void:
    if game != null:
        # Two players play a game of their own: no experience, no reputation.
        return
    if xp > 0:
        var levels := experience.add(xp)
        event("xp", {"amount": xp, "why": why})
        if levels > 0:
            event("level", {"level": experience.level})
    var steps := update_reputation_ceiling()
    if reputation_points > 0:
        steps += reputation.add(reputation_points)
        event(
            "reputation", {"amount": reputation_points, "why": why, "saved": reputation.saved() > 0}
        )
    if steps > 0:
        event("reputation_step", {"step": reputation.step(), "name": reputation.step_name()})


## Let reputation rise to the step the next story mission needs (after a story
## mission, and on loading); returns the steps gained from the saved points.
func update_reputation_ceiling() -> int:
    return reputation.raise_ceiling(runner.reputation_ceiling())


func mission_done(mission: Mission) -> void:
    event("mission_done", {"title": mission.title, "story": mission.story, "group": mission.group})


## The way the arrow points now (Vector2.INF: none), and whether it is vague.
## A child in the water first (they wait only so long); then the missions; a
## treasure Mira carries only when no mission points anywhere. A treasure
## picked up on the way of a step (the bell by Mali's rock) used to turn the
## arrow away from the step, a kilometre off, and the step never ended.
## But before a journey to another region she brings it home: no journey begins
## while she carries something (Journey.due), so the arrow to the route led
## nowhere for good.
func target() -> Vector2:
    if phase != Phase.SWIM:
        return swimmer.autopilot_to if phase == Phase.FLEE else Vector2.INF
    if game != null and game.target(self, swimmer) != Vector2.INF:
        return game.target(self, swimmer)
    if boats.target() != Vector2.INF:
        return boats.target()
    var mission := runner.target(self)
    if carrying != "" and (mission == Vector2.INF or Journey.is_pointed_to(self)):
        var treasure := _treasure(carrying)
        return character(treasure.recipient).position
    return mission


func is_target_vague() -> bool:
    return (
        phase == Phase.SWIM
        and boats.castaway == null
        and (carrying == "" or runner.target(self) != Vector2.INF)
        and runner.is_vague(self)
    )


## Mira's body as her experience and her hunger make it.
func apply_body() -> void:
    swimmer.speed_scale = experience.speed_scale() * boosts.speed_scale()
    swimmer.agility = experience.agility() * hunger.scale()
    swimmer.glide_scale = experience.glide_scale() * boosts.glide_scale()
    swimmer.leap_scale = experience.leap_scale()
    swimmer.hunger_scale = hunger.scale()


## Add to a counter of the pod's book.
func count(counter: String, amount: int = 1) -> void:
    counters[counter] = int(counters.get(counter, 0)) + amount


## Something happened (for the sound, the effects and the toasts of the screen).
func event(kind: String, details: Dictionary = {}) -> void:
    details["kind"] = kind
    events.append(details)
    # The systems hear each other's events too (a chain: TODO.md, item 2),
    # but no chain goes on for ever.
    if _noticing > 4:
        return
    _noticing += 1
    harbour.notice(self, details)
    pod_mood.notice(self, details)
    rangers.notice(self, details)
    townsfolk.notice(self, details)
    chains.notice(self, details)
    activities.notice(self, details)
    traffic.notice(self, details)
    _noticing -= 1


# --- Saving -----------------------------------------------------------------------


func to_dict() -> Dictionary:
    return WorldSave.to_dict(self)


func from_dict(saved: Dictionary) -> void:
    WorldSave.from_dict(self, saved)


func _add_character(spec: CharacterData) -> void:
    # A visitor (Visitors) has luck of its own, and leaves the others theirs.
    var luck := rng
    if spec.after != "" or spec.until != "":
        luck = RandomNumberGenerator.new()
        luck.seed = hash(spec.id) ^ rng.seed
    var creature := Creature.from_data(spec, region, data.home, luck)
    characters[spec.id] = creature
    creatures.append(creature)


## A superman near somebody is a lunge: it tags, rams or catches.
func _lunge() -> void:
    var reach := LUNGE_REACH + experience.lunge_reach()
    if tag.lunge(swimmer, reach):
        event("tagged", {"at": swimmer.position})
        reward(4, 1, "Tag")
        return
    for creature in creatures:
        if (
            creature.kind == "shark"
            and creature.position.distance_to(swimmer.position) < reach + 2.5
        ):
            sharks.ram(self, creature, swimmer)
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


## The fish close to Mira are caught without a superman (the players came close
## often, but their supermans came too early or too late).
func _snap_up(dt: float) -> void:
    _snap_in -= dt
    if _snap_in > 0.0 or phase != Phase.SWIM or conversation != null or swimmer.is_leaping():
        return
    for one in FishGrounds.close_to(self, swimmer.position, LUNGE_REACH + experience.lunge_reach()):
        _catch(one, true)
        _snap_in = FishGrounds.SNAP_EVERY


func _catch(one: Fish, by_itself := false) -> void:
    one.catch()
    var kind := Fish.kind_of(one.kind)
    hunger.eat(kind.food)
    count("caught")
    count("caught:" + one.kind)
    event("caught", {"fish": one.kind, "at": one.position, "by_itself": by_itself})
    reward(kind.xp, 0, "Fish")


func _fed_by_pod() -> void:
    var lost := reputation.lose(Reputation.FED_BY_POD)
    var school := spawn_shoal(
        "mullet", region.to_sea(swimmer.position + swimmer.forward() * 15.0, 3.0), 5, false
    )
    for one in school.fish:
        one.back = 1.0e9
    pod_shoals += 1
    remark("luna", tr("The pod herds a shoal to you. Eat, little one, but learn to hunt!"), 7.0)
    event("fed_by_pod", {"lost_steps": lost})


func _swum_xp() -> void:
    if swimmer.swum - _swum_for_xp >= 100.0:
        _swum_for_xp += 100.0
        experience.add(XP_PER_100_M)


func _step_creatures(dt: float) -> void:
    var escorts := 0
    _steps += 1
    var near: Array[Creature] = []
    var far := OUT_OF_SIGHT * OUT_OF_SIGHT
    for creature in creatures:
        if creature.position.distance_squared_to(swimmer.position) < far:
            near.append(creature)
        else:
            creature.avoid = Vector2.ZERO
            creature.brake = 1.0
    _lap("creatures: who is near")
    Crowd.steering(near, swimmer)
    _lap("creatures: crowd steering")
    for k in creatures.size():
        var creature := creatures[k]
        if creature.has_meta("follows_mira"):
            creature.target = swimmer.position - swimmer.forward() * creature.keep
        elif (
            reputation.step() >= pod_mood.escort_from()
            and creature.kind == "dolphin"
            and creature.id == ""
            and creature.pod == "island"
            and not creature.temporary
            and escorts < 3
            and creature.position.distance_to(swimmer.position) < 120.0
            and phase == Phase.SWIM
            and not creature.has_meta(PodSleep.ASLEEP)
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
        if not creature.present:
            continue
        if creature.position.distance_squared_to(swimmer.position) < far:
            creature.step(dt, region, rng)
        elif (_steps + k) % OUT_OF_SIGHT_EVERY == 0:
            creature.step(dt * OUT_OF_SIGHT_EVERY, region, rng)
    _lap("creatures: steps")
    Crowd.separate(creatures, swimmer, region)
    _lap("creatures: crowd separate")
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
                event("hid", {"at": creature.position})
                if time - float(talk.talked_to.get("hid_" + creature.id, -1000.0)) > 60.0:
                    talk.talked_to["hid_" + creature.id] = time
                    remark(
                        "",
                        Grammar.format(
                            tr("{name} hid in the rocks. Come slowly, and wait."),
                            {"name": tr(creature.name)}
                        )
                    )
            creature.hiding = HIDE_TIME
        else:
            creature.hiding = maxf(0.0, creature.hiding - dt)


func _step_fish(dt: float) -> void:
    var other := partner.swimmer.position if partner != null else Vector2.INF
    for shoal in shoals:
        shoal.step(dt, region, swimmer.position, other)
        shoal.school(dt, swimmer.position, swimmer.forward(), rng)
    # (Many grounds since the hunger walk, dev/missions/hunger_walk.gd: a
    # few hundred fish in a region, most of them out of sight.)
    var far := FISH_SEEN * FISH_SEEN
    for k in fish.size():
        var one := fish[k]
        if one.position.distance_squared_to(swimmer.position) < far:
            one.step(dt, region, swimmer.position, rng)
        elif (_steps + k) % OUT_OF_SIGHT_EVERY == 0:
            one.step(dt * OUT_OF_SIGHT_EVERY, region, swimmer.position, rng)
    # The shoals the pod herded to a hungry Mira do not come back (looked for
    # only while there are some: the filters ask every fish).
    if pod_shoals == 0:
        return
    shoals = shoals.filter(
        func(s: Shoal) -> bool:
            return s.fish.any(func(f: Fish) -> bool: return f.alive or f.back < 1.0e8)
    )
    fish = fish.filter(func(f: Fish) -> bool: return f.alive or f.back < 1.0e8)
    pod_shoals = (
        shoals
        . filter(
            func(s: Shoal) -> bool: return s.fish.any(func(f: Fish) -> bool: return f.back > 1.0e8)
        )
        . size()
    )


func _tag_over() -> void:
    var tags := tag.tags_by_mira
    reward(15 + 5 * tags, 3 + tags, "Tag")
    count("tag_games")
    event("tag_over", {"tags": tags})
    remark("iva", tr("What a game! Everybody, leap!"))


func _step_things() -> void:
    for thing: Thing in things.duplicate():
        var at := thing.position
        if at.distance_to(swimmer.position) > PICK_NEAR or swimmer.is_leaping():
            continue
        # Only to be counted (CollectStep.take), not taken.
        if thing.stays:
            continue
        if thing.kind == "treasure":
            var treasure := _treasure(thing.id)
            if carrying != "" or reputation.step() < treasure.reputation:
                continue
            carrying = treasure.id
            things.erase(thing)
            event("picked", {"thing": treasure.id})
            remark(
                "",
                Grammar.format(
                    tr("{mira} found {thing}! Bring it to {who}."),
                    {"thing": tr(treasure.name), "who": talk.name_of(self, treasure.recipient)}
                )
            )
        else:
            things.erase(thing)
            count("picked:" + thing.kind)
            event("picked", {"thing": thing.kind})
            reward(2, 0, "Litter")
    if carrying != "":
        var treasure := _treasure(carrying)
        if character(treasure.recipient).position.distance_to(swimmer.position) < 12.0:
            carrying = ""
            pages[treasure.id] = true
            count("treasures")
            reward(treasure.xp, treasure.reputation_points, treasure.name)
            say(treasure.recipient, [treasure.fact])
            event("delivered", {"thing": treasure.id})


func _find_places() -> void:
    var at := swimmer.position
    for place: String in region.places:
        # (In every step, over a hundred places: most are far off to one side.)
        var where: Vector2 = region.places[place]
        if absf(where.x - at.x) >= FIND_NEAR or found.has(place):
            continue
        if where.distance_to(at) < FIND_NEAR:
            found[place] = true
            if found.size() > 1:
                experience.add(XP_PER_PLACE)
                event("found", {"place": place})


func _treasure(id: String) -> Treasure:
    for treasure in data.treasures:
        if treasure.id == id:
            return treasure
    assert(false, "no treasure %s" % id)
    return null
