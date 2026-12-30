class_name Harbour
extends RefCounted

## The people of the harbours remember what Mira does (DESIGN.md, section 3,
## "The sea remembers"): the world answers her deeds, as a city answers its
## players in the old open-world games, but gently, for children.
##
## * The fishermen grow fond of her when she rescues the children of the
##   boats and shows off by their boat; when she snatches fish right by their
##   boat they grumble (`heat`, up to three marks, which fade by themselves
##   within a few minutes). Fond and not cross, they toss her a fish when she
##   comes by their boat.
## * The sailors grow fond of her when she rides their bow waves, rescues
##   their children and puts on a show; fond, they cheer her when she swims
##   by (a little experience).
## * The show: leaps by a boat under way and bow rides follow each other
##   into a combo; it ends when SHOW_GAP seconds pass without one, and its
##   score is always rewarded, the best kept.
##
## Never a punishment: grumbling fishermen only keep their fish, and the
## heat goes by itself.

const FISHERMEN := "fishermen"
const SAILORS := "sailors"
## A deed counts by a boat within this many metres of it.
const BY_BOAT := 25.0
## Fond from this many points on (each group's points start at 0).
const FOND := 4
## Snatching fish this close to the fishermen's boat makes them cross; the
## heat goes down by one mark in this many seconds, and it has at most three.
const SNATCH := 20.0
const COOLS := 70.0
const MOST_HEAT := 3.0
## Coming this close to the fishermen's boat, fond, she gets a fish, at most
## once in this many seconds; the fish fills her by this much.
const TOSS_REACH := 14.0
const TOSS_EVERY := 90.0
const TOSS_FOOD := 0.25
const TOSS_XP := 4
## Fond sailors on a boat this close cheer her, at most once in this many
## seconds.
const CHEER_REACH := 30.0
const CHEER_EVERY := 60.0
const CHEER_XP := 2
## The show: points for a deed (times the combo, which grows by one with each
## deed), the seconds that may pass between two, and the experience: a tenth
## of the score, at least SHOW_XP_LEAST.
const SHOW_POINTS := 10
const SHOW_GAP := 6.0
const SHOW_XP_LEAST := 2

## Points of each group.
var fondness := {FISHERMEN: 0, SAILORS: 0}
## How cross the fishermen are (0 to MOST_HEAT, fading).
var heat := 0.0
## The best show's score.
var best_show := 0
## The show going on: its score, its combo, and the time of its last deed.
var show_score := 0
var show_combo := 0
var _show_last := -1000.0
var _tossed := -1000.0
var _cheered := -1000.0
## Whether the fishermen have grumbled since they became cross.
var _grumbled := false


func is_fond(group: String) -> bool:
    return int(fondness.get(group, 0)) >= FOND


## A mark of heat, rounded up (for the screen: 0 to 3).
func marks() -> int:
    return ceili(heat - 0.001)


func is_showing() -> bool:
    return show_combo > 0


func step(world: World, dt: float) -> void:
    var was := marks()
    # The rangers near the fishermen's boat calm them twice as fast (Rangers).
    heat = maxf(0.0, heat - dt / COOLS * (2.0 if world.rangers.calms(world) else 1.0))
    if was > 0 and marks() == 0:
        _grumbled = false
        world.event("harbour_calm", {})
        _tell(world, "", tr("The fishermen have forgotten about their fish."))
    if is_showing() and world.time - _show_last > SHOW_GAP:
        _end_show(world)
    var boat := _fishing_boat(world)
    if boat != null and boat.position.distance_to(world.swimmer.position) < TOSS_REACH:
        if marks() > 0:
            if not _grumbled:
                _grumbled = true
                world.event("grumble", {"at": boat.position})
                _tell(world, "", tr('The fishermen grumble: "Leave our fish alone!"'))
        elif is_fond(FISHERMEN) and world.time - _tossed > TOSS_EVERY:
            _tossed = world.time
            world.hunger.eat(TOSS_FOOD)
            world.reward(TOSS_XP, 0, "Fish from the fishermen")
            world.event("fish_tossed", {"at": boat.position})
            _tell(world, "", tr("The fishermen toss {mira} a fish!"))
    if is_fond(SAILORS) and world.time - _cheered > CHEER_EVERY:
        var sailing := _sailing_near(world, CHEER_REACH)
        if sailing != null:
            _cheered = world.time
            world.reward(CHEER_XP, 0, "The sailors cheer")
            world.event("cheer", {"at": sailing.position})
            _tell(world, "", tr('The sailors cheer: "There {she} is!"'))


## Something happened in the world (World.event): a deed the people see.
func notice(world: World, happened: Dictionary) -> void:
    match str(happened.get("kind", "")):
        "rescued":
            _like(world, SAILORS, 3)
            _like(world, FISHERMEN, 2)
        "mission_done":
            # Work done for the fishermen or the sailors (Mission.group).
            var group := str(happened.get("group", ""))
            if fondness.has(group):
                _like(world, group, 3)
        "pod_leap":
            # A dolphin of a glad pod leaps beside her show (PodMood).
            if is_showing():
                show_score += SHOW_POINTS
        "bow_ride":
            _like(world, SAILORS, 1)
            _show_deed(world)
        "leap":
            if _boat_under_way_near(world, world.swimmer.position, BY_BOAT) != null:
                _show_deed(world)
        "caught":
            # (Only a fish taken on purpose, with a superman, makes them cross.)
            if bool(happened.get("by_itself", false)):
                return
            var at: Vector2 = happened.get("at", world.swimmer.position)
            var boat := _fishing_boat(world)
            if boat != null and boat.position.distance_to(at) < SNATCH:
                var was := marks()
                heat = minf(MOST_HEAT, heat + 1.0)
                fondness[FISHERMEN] = maxi(0, int(fondness[FISHERMEN]) - 1)
                if marks() > was:
                    world.event("heat", {"marks": marks()})
                if was == 0:
                    _tell(world, "", tr("Those were the fishermen's fish! They won't like that."))


func to_dict() -> Dictionary:
    return {"fondness": fondness.duplicate(), "heat": heat, "best_show": best_show}


func from_dict(saved: Dictionary) -> void:
    var fond: Dictionary = saved.get("fondness", {})
    for group: String in fondness:
        fondness[group] = int(fond.get(group, 0))
    heat = clampf(float(saved.get("heat", 0.0)), 0.0, MOST_HEAT)
    best_show = int(saved.get("best_show", 0))


func _like(world: World, group: String, amount: int) -> void:
    var was := is_fond(group)
    fondness[group] = int(fondness[group]) + amount
    if not was and is_fond(group):
        world.event("fond", {"group": group})
        if group == FISHERMEN:
            _tell(world, "", tr("The fishermen like {mira} now. Swim by their boat!"))
        else:
            _tell(world, "", tr("The sailors like {mira} now: they cheer when {she} comes by."))


func _show_deed(world: World) -> void:
    show_combo += 1
    show_score += SHOW_POINTS * show_combo
    _show_last = world.time
    world.event("show", {"combo": show_combo, "score": show_score})


func _end_show(world: World) -> void:
    var score := show_score
    var combo := show_combo
    show_score = 0
    show_combo = 0
    # One leap by a boat is not yet a show.
    if combo < 2:
        return
    _like(world, SAILORS, 1)
    _like(world, FISHERMEN, 1)
    world.count("shows")
    var record := score > best_show
    best_show = maxi(best_show, score)
    world.reward(maxi(SHOW_XP_LEAST, score / 10), 0, "Show")
    world.event("show_over", {"score": score, "best": best_show, "record": record})
    if record:
        _tell(
            world,
            "",
            Grammar.format(tr("What a show! {score} points, {mira}'s best!"), {"score": score})
        )
    else:
        _tell(
            world,
            "",
            Grammar.format(
                tr_n(
                    "A show of {score} point! The best is {best}.",
                    "A show of {score} points! The best is {best}.",
                    score
                ),
                {"score": score, "best": best_show}
            )
        )


## A short line, only when nobody is talking (as Weather tells its news).
func _tell(world: World, speaker: String, text: String) -> void:
    if world.conversation != null or not world.talk.queue.is_empty():
        return
    if world.remark_left > 1.0:
        return
    world.remark(speaker, text, 4.0)


static func _fishing_boat(world: World) -> Creature:
    for creature in world.creatures:
        if creature.kind == "boat" and creature.present and creature.id.begins_with("fishing"):
            return creature
    return null


static func _sailing_near(world: World, reach: float) -> Creature:
    var at := world.swimmer.position
    for creature in world.creatures:
        if (
            creature.kind == "boat"
            and creature.present
            and creature.id.begins_with("sailing")
            and creature.position.distance_to(at) < reach
        ):
            return creature
    return null


static func _boat_under_way_near(world: World, at: Vector2, reach: float) -> Creature:
    for creature in world.creatures:
        if (
            Boats.is_under_way(creature)
            and creature.present
            and creature.position.distance_to(at) < reach
        ):
            return creature
    return null
