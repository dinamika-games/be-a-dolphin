extends RefCounted

## What must hold after every step of the world, whatever the player (or the
## bot, or the fuzzer) does: checked at every step of every bot run, fuzz run
## and random play, not only at the end, so that a run breaking one stops at
## the step it broke at, with what was seen (CONTRIBUTING.md, "Invariants").
##
## Each is cheap: a few comparisons per creature. Some hold of one step (Mira
## is not ashore), others of two steps after each other (experience never
## falls, Mira does not jump), and are told apart from what may legitimately
## change at once (a cave entered, the vet, a journey to another region:
## another world).
##
## Use: `var invariants := Invariants.new()`, `invariants.begin(world)`, then
## after each `world.step(dt, ...)`: `invariants.failure(world, dt, step)` ("" is
## all well) or `invariants.check(world, dt, step)` (the broken ones). A world
## it has not seen (after a journey) is taken as it is, without comparing.

## How much farther than her top speed allows Mira may get in a step (the
## slide along a coast backs her off by up to 0.3 m).
const STEP_SLACK := 0.35
## Creatures and shoals never more than this many (a leak of spawns).
const MOST_CREATURES := 400
const MOST_SHOALS := 200
## Land deeper than this under a creature is a creature in the land, not one
## grazing a coast or on a pier the image draws as land.
const DEEP_ASHORE := 3.0
## Creatures never faster than this (m/s), whatever they are.
const FASTEST_CREATURE := 30.0
const EPSILON := 1e-4


## A broken invariant: which, at which step, and what was seen.
class Broken:
    var invariant := ""
    var step := 0
    var seen := ""

    func _to_string() -> String:
        return "step %d: %s (%s)" % [step, invariant, seen]


## The missions done and the rewards given so far (test_properties counts them).
var done := 0
var rewards := 0

var _world: World = null
var _events_read := 0
## The list they were read from: World.take_events begins another.
var _events: Array[Dictionary] = []
var _broken: Array[Broken] = []
var _step := 0
# What the step before left (only of the same world).
var _position := Vector2.INF
var _phase := -1
var _inside: Variant = null
var _speed_scale := 1.0
var _full := 1.0
var _fed_by_pod := 0
var _xp := 0
var _level := 1
var _floor := 1
var _time := 0.0
var _done_ids := {}
var _counters := {}
var _found := {}


## The invariants broken by the step just taken (`dt` long), at step `step`.
func check(world: World, dt: float, step: int) -> Array[Broken]:
    _broken = []
    _step = step
    if world != _world:
        _remember(world)
        _world = world
        _events = world.events
        _events_read = _events.size()
        _check_now(world)
        return _broken
    _check_now(world)
    _check_since(world, dt)
    _check_events(world)
    _remember(world)
    return _broken


## Before the first step of `world` (or of a world the test set up anew):
## what the next check compares with.
func begin(world: World) -> void:
    _world = world
    _events = world.events
    _events_read = _events.size()
    _remember(world)


## The first invariant the step just taken broke, as text; "" if none.
func failure(world: World, dt: float, step: int) -> String:
    var broken := check(world, dt, step)
    if broken.is_empty():
        return ""
    var more := " (and %d more)" % (broken.size() - 1) if broken.size() > 1 else ""
    return "invariant broken at %.1f s, %s%s" % [world.time, broken[0], more]


## Mira was put somewhere by the test itself (a fuzzer's warp, a start):
## not a jump of the rules.
func placed(world: World) -> void:
    _position = world.swimmer.position
    _time = world.time


# --- Of one step -------------------------------------------------------------


func _check_now(world: World) -> void:
    _check_mira(world)
    _check_scores(world)
    _check_missions(world)
    _check_creatures(world)
    _check_shoals(world)
    _check_phase(world)


func _check_mira(world: World) -> void:
    var swimmer := world.swimmer
    var region := world.region
    if not _finite2(swimmer.position):
        _fail("Mira's position is not a number", str(swimmer.position))
        return
    for value: float in [swimmer.heading, swimmer.speed, swimmer.bank, swimmer.boost]:
        if not is_finite(value):
            _fail("Mira's motion is not a number", str(value))
            return
    if swimmer.speed < -EPSILON or swimmer.speed > 1.0 + Swimmer.LUNGE_SPEED + EPSILON:
        _fail("Mira's speed outside 0 to 1.5", "%.3f" % swimmer.speed)
    if swimmer.boost < -EPSILON or swimmer.boost > 1.0 + EPSILON:
        _fail("Mira's boost outside 0 to 1", "%.3f" % swimmer.boost)
    if absf(swimmer.bank) > 1.0 + EPSILON:
        _fail("Mira's bank outside -1 to 1", "%.3f" % swimmer.bank)
    if (
        absf(swimmer.position.x) > region.half_size.x + EPSILON
        or absf(swimmer.position.y) > region.half_size.y + EPSILON
    ):
        _fail("Mira outside the region", _at(swimmer.position))
    if world.caves.inside == null and not swimmer.is_leaping() and region.is_land(swimmer.position):
        _fail("Mira ashore", _at(swimmer.position))
    var target := world.target()
    if target != Vector2.INF and not _finite2(target):
        _fail("the arrow points at no number", str(target))
    if (
        world.phase == World.Phase.SWIM
        and world.boats.castaway == null
        and world.runner.target(world) != Vector2.INF
        and target != world.runner.target(world)
        # (A treasure is brought home before a journey: World.target.)
        and not (world.carrying != "" and Journey.is_pointed_to(world))
    ):
        _fail("the arrow is not the missions' arrow", str(target))


func _check_scores(world: World) -> void:
    var full := world.hunger.full
    if not is_finite(full) or full < 0.0 or full > 1.0:
        _fail("fullness outside 0 to 1", "%.3f" % full)
    var reputation := world.reputation
    var tops := Reputation.STARTS.size()
    if reputation.floor_step < 1 or reputation.floor_step > tops:
        _fail("the reputation's floor outside its steps", str(reputation.floor_step))
        return
    if reputation.ceiling_step < 1 or reputation.ceiling_step > tops:
        _fail("the reputation's ceiling outside its steps", str(reputation.ceiling_step))
        return
    if reputation.points < int(Reputation.STARTS[reputation.floor_step - 1]):
        _fail(
            "reputation below its floor",
            "%d points, floor step %d" % [reputation.points, reputation.floor_step]
        )
    if reputation.shown() > reputation.points or reputation.saved() < 0:
        _fail(
            "reputation shows more than it has",
            "%d of %d" % [reputation.shown(), reputation.points]
        )
    var at := reputation.step()
    if at < reputation.floor_step or at > maxi(reputation.ceiling_step, reputation.floor_step):
        _fail(
            "the reputation's step outside its floor and ceiling",
            "%d (%d to %d)" % [at, reputation.floor_step, reputation.ceiling_step]
        )
    var bar := reputation.bar()
    if bar < 0.0 or bar > 1.0:
        _fail("the reputation's bar outside 0 to 1", "%.3f" % bar)
    var experience := world.experience
    if experience.level < 1 or experience.level > Experience.LEVELS:
        _fail("the level outside 1 to 20", str(experience.level))
    if (
        experience.level < Experience.LEVELS
        and experience.points >= Experience.needed(experience.level)
    ):
        _fail(
            "experience past its level, not counted up",
            (
                "%d of %d at level %d"
                % [experience.points, Experience.needed(experience.level), experience.level]
            )
        )
    if experience.points < 0 or experience.to_pick < 0:
        _fail("experience below zero", "%d, %d to pick" % [experience.points, experience.to_pick])


func _check_missions(world: World) -> void:
    var runner := world.runner
    var running := {}
    for run in runner.runs():
        if run.index < 0 or run.index > run.steps.size():
            _fail("a step out of its mission", "%s: %d" % [run.mission.id, run.index])
        if running.has(run.mission.id):
            _fail("a mission running twice", run.mission.id)
        running[run.mission.id] = true
        if runner.done.has(run.mission.id) and run.mission.again_after <= 0.0:
            _fail("a mission done and running", run.mission.id)
    if runner.story != null and not runner.story.mission.story:
        _fail("an errand run as the story", runner.story.mission.id)
    for run in runner.errands:
        if run.mission.story:
            _fail("a story mission run as an errand", run.mission.id)
    # An offer waiting (or being heard) of a mission already done: once taken,
    # it runs done ("a mission done and running"). The rules never offer one;
    # a test that marks missions done after World.begin() (which offers the
    # first story) does, unless it clears the talk (precommit's world_setups).
    var offers: Array[Conversation] = world.talk.queue.duplicate()
    if world.conversation != null:
        offers.append(world.conversation)
    for talk in offers:
        if (
            talk.purpose == "offer"
            and talk.mission != null
            and runner.done.has(talk.mission.id)
            and talk.mission.again_after <= 0.0
        ):
            _fail("an offer of a mission done", talk.mission.id)


func _check_creatures(world: World) -> void:
    if world.creatures.size() > MOST_CREATURES:
        _fail("too many creatures (a leak?)", str(world.creatures.size()))
    var seen := {}
    var its := 0
    for creature in world.creatures:
        if seen.has(creature):
            _fail("a creature in the world twice", creature.id)
        seen[creature] = true
        if not _finite2(creature.position) or not is_finite(creature.speed):
            _fail("a creature is not anywhere", creature.id)
            continue
        if absf(creature.speed) > maxf(FASTEST_CREATURE, creature.top * 1.5):
            _fail("a creature too fast", "%s at %.1f m/s" % [creature.id, creature.speed])
        if (
            creature.present
            and creature.kind in ["dolphin", "shark"]
            and world.region.coast_distance(creature.position) < -DEEP_ASHORE
        ):
            _fail("a creature in the land", "%s at %s" % [creature.id, _at(creature.position)])
        if creature.it:
            its += 1
    var tag := world.tag
    if its + (1 if tag.mira_is_it else 0) > 1:
        _fail("more than one is it at tag", str(its))
    if tag.running and tag.time_left < -EPSILON:
        _fail("tag runs past its time", "%.2f" % tag.time_left)


func _check_shoals(world: World) -> void:
    if world.shoals.size() > MOST_SHOALS:
        _fail("too many shoals (a leak?)", str(world.shoals.size()))
    for shoal in world.shoals:
        if not _finite2(shoal.anchor):
            _fail("a shoal is not anywhere", shoal.kind)
    # (Every fish of a shoal is in the world's list: asked once.)
    for one in world.fish:
        if one.alive and not (_finite2(one.position) and is_finite(one.speed)):
            _fail("a fish is not anywhere", one.kind)
            break


func _check_phase(world: World) -> void:
    if world.rest_left < -EPSILON - 1.0 or world.rest_left > World.REST + EPSILON:
        _fail("the rest outside 0 to its length", "%.2f" % world.rest_left)
    if world.phase == World.Phase.FLEE and world.flee_time > World.FLEE_LONGEST + 1.0:
        _fail("fleeing longer than she may", "%.1f s" % world.flee_time)
    for counter: String in world.counters:
        if int(world.counters[counter]) < 0:
            _fail("a counter below zero", "%s: %d" % [counter, int(world.counters[counter])])


# --- Of two steps after each other ---------------------------------------------


func _check_since(world: World, dt: float) -> void:
    var swimmer := world.swimmer
    if absf(world.time - (_time + dt)) > 1e-3:
        _fail("the world's time did not go on by the step", "%.4f after %.4f" % [world.time, _time])
    # Mira moves no farther than her top speed and the wind take her, except
    # where she is put somewhere (a cave, the vet, the cove she flees to).
    var same_place: bool = (
        world.phase == _phase
        and world.phase in [World.Phase.SWIM, World.Phase.FLEE]
        and world.caves.inside == _inside
    )
    if same_place and _position != Vector2.INF:
        var scale := maxf(swimmer.speed_scale, _speed_scale) * swimmer.hunger_scale
        var most := (
            ((1.0 + Swimmer.LUNGE_SPEED) * Swimmer.TOP_SPEED * scale + swimmer.drift.length()) * dt
            + STEP_SLACK
        )
        var moved := swimmer.position.distance_to(_position)
        if moved > most:
            _fail("Mira jumped", "%.2f m in a step (at most %.2f)" % [moved, most])
    # Hunger drains at most at the pace of her top speed.
    var drained := _full - world.hunger.full
    var most_drain := dt / Hunger.LASTS * (0.6 + 0.6 * (1.0 + Swimmer.LUNGE_SPEED)) + EPSILON
    if world.hunger.fed_by_pod == _fed_by_pod and drained > most_drain:
        _fail("hunger drained faster than she can swim", "%.4f in a step" % drained)
    if world.hunger.fed_by_pod < _fed_by_pod:
        _fail("the times the pod fed her fell", str(world.hunger.fed_by_pod))
    var xp := _total_xp(world.experience)
    if xp < _xp:
        _fail("experience fell", "%d after %d" % [xp, _xp])
    if world.experience.level < _level:
        _fail("the level fell", "%d after %d" % [world.experience.level, _level])
    if world.reputation.floor_step < _floor:
        _fail("the reputation's floor fell", "%d after %d" % [world.reputation.floor_step, _floor])
    # (Compared as wholes first: they seldom change from one step to the next.)
    if world.runner.done != _done_ids:
        for id: String in _done_ids:
            if not world.runner.done.has(id):
                _fail("a mission done is not done any more", id)
    if world.counters != _counters:
        for counter: String in _counters:
            if int(world.counters.get(counter, 0)) < int(_counters[counter]):
                _fail("a counter fell", counter)
    if world.found != _found:
        for key: Variant in _found:
            if not world.found.has(key):
                _fail("something found is lost again", str(key))


func _check_events(world: World) -> void:
    # (Something else may take the events: then the new list from its start.
    # By its size alone, a new list longer than the old one lost its first
    # events, and a mission seemed done without a reward.)
    if not is_same(world.events, _events):
        _events = world.events
        _events_read = 0
    var finished := ""
    var rewarded := false
    for k in range(_events_read, world.events.size()):
        var event: Dictionary = world.events[k]
        var kind := str(event["kind"])
        if kind in ["xp", "reputation"]:
            if int(event.get("amount", 0)) <= 0:
                _fail("a reward of nothing", str(event))
            rewarded = true
            rewards += 1
        elif kind == "mission_done":
            finished = str(event.get("title", ""))
            done += 1
    _events_read = world.events.size()
    if finished != "" and not rewarded:
        _fail("a mission done without a reward", finished)


func _remember(world: World) -> void:
    _position = world.swimmer.position
    _phase = world.phase
    _inside = world.caves.inside
    _speed_scale = world.swimmer.speed_scale
    _full = world.hunger.full
    _fed_by_pod = world.hunger.fed_by_pod
    _xp = _total_xp(world.experience)
    _level = world.experience.level
    _floor = world.reputation.floor_step
    _time = world.time
    if world.runner.done != _done_ids:
        _done_ids = world.runner.done.duplicate()
    if world.counters != _counters:
        _counters = world.counters.duplicate()
    if world.found != _found:
        _found = world.found.duplicate()


func _fail(invariant: String, seen: String) -> void:
    var broken := Broken.new()
    broken.invariant = invariant
    broken.step = _step
    broken.seen = seen
    _broken.append(broken)


## All her experience (the points count from the start of her level).
static func _total_xp(experience: Experience) -> int:
    var total := experience.points
    for level in range(1, experience.level):
        total += Experience.needed(level)
    return total


static func _finite2(point: Vector2) -> bool:
    return is_finite(point.x) and is_finite(point.y)


static func _at(point: Vector2) -> String:
    return "(%.1f, %.1f)" % [point.x, point.y]
