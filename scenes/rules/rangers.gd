class_name Rangers
extends RefCounted

## The rangers of the marine park (TODO.md, item 1): their patrol boat sails
## around the region, from the pod's home past its towns, and they think of
## Mira as the people of the harbours do (Harbour), but for other deeds:
## litter picked up, children rescued, sharks chased off.
##
## They react to the others, not only to Mira:
## * A boat tearing past the pod (Chains: "boat_tearing") calls them; they
##   sail to it, and it goes slowly for a while once they reach it.
## * Cross fishermen calm down twice as fast while the rangers are near their
##   boat (Harbour asks `calms`).
## * After a bura has washed litter into the sea (Chains: "storm_litter")
##   they ask Mira for help.
##
## Fond of her, they give her a badge (a little experience) when she comes by
## their boat, now and then.

const ID := "rangers"
## The patrol boat: its length, beam and cruising speed (m/s).
const LENGTH := 7.5
const CRUISE := 4.0
## The places of the region's data it passes (its home first, then the towns).
const MOST_STOPS := 5
## Fond from this many points on.
const FOND := 6
## What earns their points: an event's kind -> points.
const LIKES := {
    "picked_litter": 1,
    "rescued": 2,
    "chased": 2,
}
## A boat they were called to goes at most this share of its cruise for this
## many seconds once they are this near it; they give up the call after
## CALL_LONGEST seconds.
const SLOWS_TO := 0.4
const SLOW_FOR := 120.0
const REACH_BOAT := 25.0
const CALL_LONGEST := 120.0
## They answer a call only from this near, and after one they patrol at
## least this many seconds before the next.
const CALL_REACH := 800.0
const CALL_REST := 240.0
## The patrol's stops keep this far from the coast.
const STOP_CLEAR := 35.0
## The fishermen's heat cools twice as fast while the patrol is this near
## their boat.
const CALMS_NEAR := 150.0
## Fond, they give her a badge this near their boat, at most once in this
## many seconds.
const BADGE_REACH := 18.0
const BADGE_EVERY := 120.0
const BADGE_XP := 5

## Their points (start at 0).
var points := 0
## The patrol boat (a Creature of the world), or null in a region without towns.
var boat: Creature = null
## The boat they were called to, and since when.
var called_to: Creature = null
var _called_at := -1000.0
var _badge_at := -1000.0


func is_fond() -> bool:
    return points >= FOND


## Put the patrol boat in the sea: its route from the pod's home past the
## towns of the region.
func populate(world: World) -> void:
    # A region whose data has the rangers as a character (they give errands
    # there: Mission.group) sails theirs; the others get a boat of their own.
    if world.characters.has(ID):
        boat = world.characters[ID]
        return
    var stops := PackedVector2Array()
    stops.append(world.region.to_sea(world.region.place(world.data.home), STOP_CLEAR))
    for town in world.data.towns:
        if stops.size() >= MOST_STOPS:
            break
        if world.region.has_place(town.place):
            stops.append(world.region.to_sea(world.region.place(town.place), STOP_CLEAR))
    if stops.size() < 2:
        return
    boat = Creature.new()
    boat.id = ID
    boat.name = "The rangers"
    boat.kind = "boat"
    boat.length = LENGTH
    boat.beam = 2.6
    boat.cruise = CRUISE
    boat.top = CRUISE * 1.5
    boat.turn_rate = deg_to_rad(30.0)
    boat.colour = Color(0.2, 0.45, 0.3)
    boat.route = stops
    boat.home = stops[0]
    boat.position = stops[0]
    boat.mode = Creature.Mode.ROUTE
    world.creatures.append(boat)


## Whether the fishermen's heat cools faster now: the patrol is near their boat.
func calms(world: World) -> bool:
    if boat == null:
        return false
    var fishing := Harbour._fishing_boat(world)
    return fishing != null and fishing.position.distance_to(boat.position) < CALMS_NEAR


func step(world: World, _dt: float) -> void:
    if boat == null:
        return
    _answer_call(world)
    for creature in world.creatures:
        if (
            creature.has_meta("slowed_until")
            and world.time > float(creature.get_meta("slowed_until"))
        ):
            creature.remove_meta("slowed_until")
            creature.cruise = float(creature.get_meta("cruise_before", creature.cruise))
            creature.remove_meta("cruise_before")
    if (
        is_fond()
        and world.time - _badge_at > BADGE_EVERY
        and boat.position.distance_to(world.swimmer.position) < BADGE_REACH
    ):
        _badge_at = world.time
        world.count("ranger_badges")
        world.reward(BADGE_XP, 0, "Rangers' badge")
        world.event("ranger_badge", {"at": boat.position})
        _tell(world, tr('The rangers: "Thank you for looking after the sea, {mira}!"'))


func notice(world: World, happened: Dictionary) -> void:
    var kind := str(happened.get("kind", ""))
    if kind == "picked" and str(happened.get("thing", "")) == "litter":
        kind = "picked_litter"
    match kind:
        "boat_tearing":
            var tearing: Creature = happened.get("boat")
            if (
                boat != null
                and tearing != null
                and called_to == null
                and tearing != boat
                and world.time - _called_at > CALL_LONGEST + CALL_REST
                and tearing.position.distance_to(boat.position) < CALL_REACH
            ):
                called_to = tearing
                _called_at = world.time
                boat.go_to(tearing.position)
                boat.cruise = boat.top
                world.event("rangers_called", {"at": tearing.position})
        "storm_litter":
            _tell(world, tr('The rangers: "The bura blew litter into the sea. Help us, {mira}!"'))
        "mission_done":
            if str(happened.get("group", "")) == ID:
                _like(world, 3)
    if LIKES.has(kind):
        _like(world, int(LIKES[kind]))


func to_dict() -> Dictionary:
    return {"points": points}


func from_dict(saved: Dictionary) -> void:
    points = maxi(0, int(saved.get("points", 0)))


## Sail to the boat they were called to; near it, it slows down; then back to
## the patrol.
func _answer_call(world: World) -> void:
    if called_to == null:
        return
    if not world.creatures.has(called_to) or world.time - _called_at > CALL_LONGEST:
        _back_to_patrol()
        return
    # Aimed anew only when the boat has gone on a little: each new aim asks
    # for the way by water again.
    if boat.goal.distance_to(called_to.position) > 20.0:
        boat.goal = called_to.position
    if boat.position.distance_to(called_to.position) < REACH_BOAT + called_to.length:
        if not called_to.has_meta("slowed_until"):
            called_to.set_meta("cruise_before", called_to.cruise)
            called_to.cruise *= SLOWS_TO
        called_to.set_meta("slowed_until", world.time + SLOW_FOR)
        world.event("rangers_slow", {"at": called_to.position, "boat": called_to.id})
        _tell(world, tr('The rangers: "Slow down! Dolphins here!"'))
        _back_to_patrol()


func _back_to_patrol() -> void:
    called_to = null
    boat.cruise = CRUISE
    boat.mode = Creature.Mode.ROUTE


func _like(world: World, amount: int) -> void:
    var was := is_fond()
    points += amount
    if not was and is_fond():
        world.event("fond", {"group": ID})
        _tell(world, tr("The rangers like {mira} now. Swim by their boat!"))


func _tell(world: World, text: String) -> void:
    if world.conversation != null or not world.talk.queue.is_empty():
        return
    if world.remark_left > 1.0:
        return
    world.remark("", text, 5.0)
