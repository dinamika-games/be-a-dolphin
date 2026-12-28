class_name WorldSave
extends RefCounted

## The world as a save (DESIGN.md, section 14): where Mira is, her body, her
## experience, reputation and standing with the pods, the missions done and
## under way, her book, and where the characters live now. The missions under
## way start again from their first step when loaded.


static func to_dict(world: World) -> Dictionary:
    var homes := {}
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        homes[id] = [creature.home.x, creature.home.y]
    # (Somebody hidden by a mission under way: their home, since the mission
    # starts again from its first step when loaded.)
    for run in world.runner.runs():
        for id: String in run.found_homes:
            if homes.has(id):
                var before: Vector2 = run.found_homes[id][0]
                homes[id] = [before.x, before.y]
    return {
        "region": world.data.id,
        "position": [world.swimmer.position.x, world.swimmer.position.y],
        "heading": world.swimmer.heading,
        "full": world.hunger.full,
        "fed_by_pod": world.hunger.fed_by_pod,
        "xp": world.experience.points,
        "level": world.experience.level,
        "picks": world.experience.picks.duplicate(),
        "to_pick": world.experience.to_pick,
        "reputation": world.reputation.points,
        "floor": world.reputation.floor_step,
        "missions": world.runner.to_dict(),
        "pods": world.pods.to_dict(),
        "counters": world.counters.duplicate(),
        "found": world.found.keys(),
        "pages": world.pages.keys(),
        "homes": homes,
        # Where the characters of the other regions live, by region (Journey).
        "homes_elsewhere": (world.get_meta("homes_elsewhere", {}) as Dictionary).duplicate(true),
        "swum": world.swimmer.swum,
        "health": world.care.health,
        "weather": world.weather.to_dict(),
        "harbour": world.harbour.to_dict(),
        "pod_mood": world.pod_mood.to_dict(),
        "rangers": world.rangers.to_dict(),
        "townsfolk": world.townsfolk.to_dict(),
        "activities": world.activities.to_dict(),
        "secrets": world.secrets.to_dict(),
        "dives": world.dives.to_dict(),
        "pod_sleep": world.pod_sleep.to_dict(),
        "boosts": world.boosts.to_dict(),
        "together": world.together.leaps,
        "currents": world.currents.rides,
    }


static func from_dict(world: World, saved: Dictionary) -> void:
    var swimmer := world.swimmer
    var at: Array = saved.get("position", [swimmer.position.x, swimmer.position.y])
    swimmer.position = world.region.to_sea(Vector2(float(at[0]), float(at[1])), 4.0)
    swimmer.heading = float(saved.get("heading", swimmer.heading))
    swimmer.swum = float(saved.get("swum", 0.0))
    world.weather.from_dict(saved.get("weather", {}))
    world.harbour.from_dict(saved.get("harbour", {}))
    world.pod_mood.from_dict(saved.get("pod_mood", {}))
    world.rangers.from_dict(saved.get("rangers", {}))
    world.townsfolk.from_dict(saved.get("townsfolk", {}))
    world.activities.from_dict(saved.get("activities", {}))
    world.secrets.from_dict(saved.get("secrets", {}), world)
    world.dives.from_dict(saved.get("dives", {}), world)
    world.pod_sleep.from_dict(saved.get("pod_sleep", {}))
    world.boosts.from_dict(saved.get("boosts", {}))
    world.together.leaps = int(saved.get("together", 0))
    world.currents.rides = int(saved.get("currents", 0))
    world.care.health = maxf(1.0, float(saved.get("health", Care.HEALTH)))
    world.hunger.full = float(saved.get("full", 1.0))
    world.hunger.fed_by_pod = int(saved.get("fed_by_pod", 0))
    var experience := world.experience
    experience.points = int(saved.get("xp", 0))
    experience.level = int(saved.get("level", 1))
    var picks: Dictionary = saved.get("picks", {})
    for step_name: String in Experience.STEPS:
        experience.picks[step_name] = int(picks.get(step_name, 0))
    experience.to_pick = int(saved.get("to_pick", 0))
    world.reputation.points = int(saved.get("reputation", 0))
    world.reputation.floor_step = int(saved.get("floor", 1))
    world.pods.from_dict(saved.get("pods", {}), world)
    world.counters = (saved.get("counters", {}) as Dictionary).duplicate()
    for place: Variant in saved.get("found", []):
        world.found[str(place)] = true
    for page: Variant in saved.get("pages", []):
        world.pages[str(page)] = true
        world.things = world.things.filter(func(t: Thing) -> bool: return t.id != str(page))
    var homes: Dictionary = saved.get("homes", {})
    for id: String in homes:
        if world.characters.has(id):
            var home: Array = homes[id]
            var creature: Creature = world.characters[id]
            creature.home = Vector2(float(home[0]), float(home[1]))
            creature.position = world.region.to_sea(creature.home, 4.0)
    var elsewhere: Dictionary = (saved.get("homes_elsewhere", {}) as Dictionary).duplicate(true)
    elsewhere.erase(world.data.id)
    world.set_meta("homes_elsewhere", elsewhere)
    world.runner.from_dict(saved.get("missions", {}), world)
    world.update_reputation_ceiling()
    world.apply_body()
