class_name Partner
extends RefCounted

## The second player's dolphin (DESIGN.md, section 10): Niko by default,
## Mira's cousin, swimming in the same sea from the second player's strokes
## and banks. One pod, not a race: the missions, the fish counted for them and
## the reputation are shared (the World's), while the hunger and the
## experience are each one's own.
##
## The world goes on around Mira; so that the two stay in one picture of the
## sea (and in reach of what is drawn), the partner who strays too far is
## carried back towards Mira.

## Farther than this from Mira, the partner is carried back to within COME_BACK.
const TETHER := 140.0
const COME_BACK := 70.0
## Starts this far beside Mira.
const BESIDE := 6.0

var swimmer := Swimmer.new()
var hunger := Hunger.new()
var experience := Experience.new()


## Beside Mira, facing as she faces.
func _init(world: World) -> void:
    var mira := world.swimmer
    var side := Vector2(mira.forward().y, -mira.forward().x)
    swimmer.position = world.region.to_sea(mira.position + side * BESIDE, 4.0)
    swimmer.heading = mira.heading
    apply_body()


## Step by dt seconds with the second player's strokes, bank and hold.
func step(world: World, dt: float, supermans: int, bank: float, holding: bool) -> void:
    if world.conversation != null:
        # While Mira listens, both glide on, straight.
        supermans = 0
        bank = 0.0
        holding = false
    var away := swimmer.position.distance_to(world.swimmer.position)
    if away > TETHER:
        swimmer.autopilot_to = world.swimmer.position
    elif swimmer.autopilot_to != Vector2.INF and away < COME_BACK:
        swimmer.autopilot_to = Vector2.INF
    elif swimmer.autopilot_to != Vector2.INF:
        swimmer.autopilot_to = world.swimmer.position
    apply_body()
    for k in supermans:
        swimmer.kick()
        world.event("partner_stroke", {"at": swimmer.position})
        _lunge(world)
    var was_leaping := swimmer.is_leaping()
    swimmer.drift = world.weather.push(world.region, swimmer.position, world.time)
    swimmer.step(dt, world.region, bank, holding)
    if swimmer.is_leaping() and not was_leaping:
        world.count("leaps")
        world.event("leap", {"at": swimmer.position})
    elif was_leaping and not swimmer.is_leaping():
        world.event("splash", {"at": swimmer.position})
    if hunger.step(dt, swimmer.speed):
        _fed_by_pod(world)
    # The levels the partner gains pick their steps by themselves, in turn.
    while experience.to_pick > 0:
        var least := str(Experience.STEPS[0])
        for step_name: String in Experience.STEPS:
            if int(experience.picks[step_name]) < int(experience.picks[least]):
                least = step_name
        experience.pick(least)


func apply_body() -> void:
    swimmer.speed_scale = experience.speed_scale()
    swimmer.agility = experience.agility() * hunger.scale()
    swimmer.glide_scale = experience.glide_scale()
    swimmer.leap_scale = experience.leap_scale()
    swimmer.hunger_scale = hunger.scale()


func to_dict() -> Dictionary:
    return {
        "position": [swimmer.position.x, swimmer.position.y],
        "heading": swimmer.heading,
        "full": hunger.full,
        "xp": experience.points,
        "level": experience.level,
        "picks": experience.picks.duplicate(),
    }


func from_dict(world: World, saved: Dictionary) -> void:
    if saved.is_empty():
        return
    var at: Array = saved.get("position", [swimmer.position.x, swimmer.position.y])
    var where := Vector2(float(at[0]), float(at[1]))
    # Never far from Mira, even if the save says so.
    if where.distance_to(world.swimmer.position) < TETHER:
        swimmer.position = world.region.to_sea(where, 4.0)
        swimmer.heading = float(saved.get("heading", swimmer.heading))
    hunger.full = float(saved.get("full", 1.0))
    experience.points = int(saved.get("xp", 0))
    experience.level = int(saved.get("level", 1))
    var picks: Dictionary = saved.get("picks", {})
    for step_name: String in Experience.STEPS:
        experience.picks[step_name] = int(picks.get(step_name, 0))
    apply_body()


## A superman near fish catches one ahead (a few of a shoal of sardines); the
## catch counts for the shared missions and feeds and teaches the partner.
func _lunge(world: World) -> void:
    var reach := World.LUNGE_REACH + experience.lunge_reach()
    var forward := swimmer.forward()
    var take := 1
    for one in world.fish:
        if not one.alive:
            continue
        var to := one.position - swimmer.position
        if to.length() < reach and forward.dot(to.normalized()) > 0.2:
            one.catch()
            var kind: Dictionary = Fish.KINDS[one.kind]
            hunger.eat(float(kind["food"]))
            experience.add(int(kind["xp"]))
            world.count("caught")
            world.count("caught:" + one.kind)
            world.event("caught", {"fish": one.kind, "at": one.position, "partner": true})
            if one.kind != "sardine" or take >= 3:
                return
            take += 1


## Empty: the pod herds a shoal to the partner, and the pair's reputation sinks.
func _fed_by_pod(world: World) -> void:
    var lost := world.reputation.lose(Reputation.FED_BY_POD)
    var school := world.spawn_shoal(
        "mullet", world.region.to_sea(swimmer.position + swimmer.forward() * 15.0, 3.0), 5, false
    )
    for one in school.fish:
        one.back = 1.0e9
    world.pod_shoals += 1
    world.remark(
        "luna", tr("The pod herds a shoal to {niko}. Eat, little one, but learn to hunt!"), 7.0
    )
    world.event("fed_by_pod", {"lost_steps": lost, "partner": true})
