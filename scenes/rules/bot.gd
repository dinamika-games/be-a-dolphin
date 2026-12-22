class_name Bot
extends RefCounted

## A player who plays the game by itself (DESIGN.md, section 16): for the
## autopilot of the scene, the screenshots and the checks that play every
## mission headless. It steers by the way by water to whatever the game
## points at, takes the missions and the errands the characters offer, hunts
## when hungry, lunges at fish, rams sharks from the side, swims out of the
## way of a boat coming at it, and does a superman only when Mira slows down,
## as a child would.
##
## `pace` is how eagerly it strokes: "few", "typical" or "many".

## It strokes again when slower than this, for each pace, and not sooner than this after the last.
const SLOWER_THAN := {"few": 0.3, "typical": 0.45, "many": 0.65}
const NOT_SOONER := {"few": 5.0, "typical": 3.0, "many": 1.6}
## It goes after a character's shell this far away, at most.
const SHELL_REACH := 4000.0

## It starts to hunt below this share of hunger, and puts food first below the other.
const HUNT_BELOW := 0.4
const STARVING := 0.15

var pace := "typical"
var supermans := 0
var bank := 0.0
var holding := false

var _way := PackedVector2Array()
var _way_to := Vector2.INF
var _way_age := 0
var _answer_wait := 0.0
var _stuck_at := Vector2.INF
var _stuck_time := 0.0
var _escape := 0.0
var _hunting := false


func _init(how: String = "typical") -> void:
    pace = how


## Decide what to do in this step: sets `supermans`, `bank` and `holding`.
func decide(world: World, dt: float) -> void:
    supermans = 0
    holding = false
    var swimmer := world.swimmer
    if world.conversation != null:
        _talk(world, dt)
        return
    _answer_wait = 0.0
    if world.phase != World.Phase.SWIM:
        bank = 0.0
        return
    if world.caves.inside != null:  # In a cave: to what it holds, then out.
        bank = swimmer.steer_towards(world.caves.aim(world))
        supermans = 1 if swimmer.speed < 0.45 and swimmer.since_kick > 1.6 else 0
        return

    var goal := _goal(world)
    var near_goal := swimmer.position.distance_to(goal) < 30.0
    var aim := _next_on_way(world, goal)
    # Round a weever in the sand ahead.
    var ahead := swimmer.position + swimmer.forward() * 3.0
    var weever := world.drifters.weever_near(ahead, Drifters.WEEVER_REACH + 3.5)
    if weever >= 0:
        var to := world.drifters.weevers[weever] - swimmer.position
        var left := swimmer.forward().cross(to) > 0.0
        aim = swimmer.position + swimmer.forward().rotated(-1.2 if left else 1.2) * 10.0
    # Out of the way of a boat coming at her: to the side of its line she is on.
    var boat := Boats.boat_coming(world, 3.5)
    if boat != null:
        var across := Vector2(-boat.forward().y, boat.forward().x)
        if across.dot(swimmer.position - boat.position) < 0.0:
            across = -across
        aim = swimmer.position + across * 12.0
    bank = swimmer.steer_towards(aim)
    _unstick(world, dt)
    if _escape > 0.0:
        bank = 1.0

    var since := swimmer.since_kick
    if boat != null and since > 0.8:
        supermans = 1
    elif _lunge_target(world) and since > 1.6:
        supermans = 1
    elif (
        swimmer.speed < float(SLOWER_THAN[pace])
        and since > float(NOT_SOONER[pace])
        and not (_wants_to_talk(world) and near_goal)
        and not _near_shy(world)
    ):
        supermans = 1
    # Before the mouth of the cave a mission sends it into: in with a stroke.
    if world.caves.calling_mouth(world, 12.0) != Vector2.INF and since > 1.0:
        supermans = 1


## Near somebody shy (Oki), a player glides in without kicking.
func _near_shy(world: World) -> bool:
    for creature in world.creatures:
        if creature.kind == "octopus" and creature.present:
            if creature.position.distance_to(world.swimmer.position) < World.SHY_NEAR + 25.0:
                return true
    return false


func _talk(world: World, dt: float) -> void:
    var talk := world.conversation
    bank = 0.0
    if not talk.is_at_answers():
        return
    _answer_wait += dt
    # Accept every offer (the right answer); pick the steps in turn.
    var wanted := 1 if talk.purpose == "offer" else world.experience.level % 2
    bank = 1.0 if wanted == 1 else -1.0
    if talk.selected == wanted and _answer_wait > 1.5:
        supermans = 1
        _answer_wait = 0.0


## Where to go: what the game points at; else a character with a shell; else food or home.
# gdlint: disable=max-returns
# A list of priorities: each returns as soon as it applies.
func _goal(world: World) -> Vector2:
    var swimmer := world.swimmer
    # It hunts before it is hungry, since the fish may be a kilometre away,
    # until it is well fed.
    if world.hunger.full < HUNT_BELOW:
        _hunting = true
    elif world.hunger.full > 0.8:
        _hunting = false
    var food: Fish = null
    if _hunting and not world.tag.running:
        # A hungry player swims to where the fish are, however far.
        food = world.nearest_fish("", swimmer.position, 2500.0)
    # Nearly empty, food comes before everything but fleeing in tag.
    if food != null and world.hunger.full < STARVING:
        return food.position
    if world.tag.running and not world.tag.mira_is_it and world.tag.it != null:
        return swimmer.position + (swimmer.position - world.tag.it.position).normalized() * 40.0
    var shark := _nearest_shark(world)
    if shark != null:
        # Beside the shark, on Mira's side of it, a little ahead of its middle.
        var to_mira := swimmer.position - shark.position
        var side := Vector2(shark.forward().y, -shark.forward().x)
        if side.dot(to_mira) < 0.0:
            side = -side
        return shark.position + side * 4.0 + shark.forward() * 1.0
    if food != null:
        return food.position
    # A player follows the gold shell of the next story before anything else.
    var story_shell := _story_shell(world)
    if story_shell != Vector2.INF:
        return story_shell
    var target := world.target()
    if target != Vector2.INF:
        return target
    var shell := _nearest_shell(world)
    if shell != Vector2.INF:
        return shell
    var fish := world.nearest_fish("", swimmer.position, 2000.0)
    if fish != null:
        return fish.position
    return world.region.place(world.data.home)


# gdlint: enable=max-returns


func _wants_to_talk(world: World) -> bool:
    if _story_shell(world) != Vector2.INF:
        return true
    return world.target() == Vector2.INF and _nearest_shell(world) != Vector2.INF


## Where the giver of the next story mission is, when no story is running.
func _story_shell(world: World) -> Vector2:
    if world.runner.story != null:
        return Vector2.INF
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        if creature.shell == "story" and creature.present:
            return creature.position
    return Vector2.INF


func _nearest_shell(world: World) -> Vector2:
    var best := Vector2.INF
    var best_story := false
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        if creature.shell == "" or not creature.present:
            continue
        var story := creature.shell == "story"
        var d := creature.position.distance_to(world.swimmer.position)
        if d > SHELL_REACH:
            continue
        if (
            best == Vector2.INF
            or (story and not best_story)
            or (story == best_story and d < best.distance_to(world.swimmer.position))
        ):
            best = creature.position
            best_story = story
    return best


func _nearest_shark(world: World) -> Creature:
    var best: Creature = null
    for creature in world.creatures:
        if creature.kind == "shark" and not creature.has_meta("chased"):
            if (
                best == null
                or (
                    creature.position.distance_to(world.swimmer.position)
                    < best.position.distance_to(world.swimmer.position)
                )
            ):
                best = creature
    return best


## Whether a superman now would tag, ram from the side, or catch a fish.
func _lunge_target(world: World) -> bool:
    var swimmer := world.swimmer
    var reach := World.LUNGE_REACH + world.experience.lunge_reach() - 0.5
    if world.tag.running and world.tag.mira_is_it:
        for player in world.tag.players:
            if player.position.distance_to(swimmer.position) < reach:
                return true
        return false
    var shark := _nearest_shark(world)
    if shark != null:
        var to_mira := (swimmer.position - shark.position).normalized()
        return (
            shark.position.distance_to(swimmer.position) < reach + 2.0
            and shark.forward().dot(to_mira) < 0.5
        )
    var fish := world.nearest_fish("", swimmer.position, reach)
    return (
        fish != null
        and swimmer.forward().dot((fish.position - swimmer.position).normalized()) > 0.3
    )


func _next_on_way(world: World, goal: Vector2) -> Vector2:
    var region := world.region
    var at := world.swimmer.position
    if region.clear_line(at, goal, 4.0):
        _way = PackedVector2Array()
        return goal
    _way_age += 1
    if _way.is_empty() or (_way_to.distance_to(goal) > 25.0 and _way_age > 15):
        _way = region.way(at, goal)
        _way_to = goal
        _way_age = 0
    while _way.size() > 1 and at.distance_to(_way[0]) < 14.0:
        _way.remove_at(0)
    return _way[0] if not _way.is_empty() else goal


## If Mira has not moved for a while, turn hard for a moment.
func _unstick(world: World, dt: float) -> void:
    _escape = maxf(0.0, _escape - dt)
    if _stuck_at.distance_to(world.swimmer.position) > 8.0:
        _stuck_at = world.swimmer.position
        _stuck_time = 0.0
        return
    _stuck_time += dt
    if _stuck_time > 25.0 and not world.tag.running:
        _escape = 2.0
        _stuck_time = 0.0
        _way = PackedVector2Array()
