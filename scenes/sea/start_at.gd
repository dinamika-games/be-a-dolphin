class_name StartAt
extends RefCounted

## Where Mira starts in the test scenes (Sea.start_at): right in front of
## something to look at, for screenshots and for trying one thing out.


## For screenshots: Mira starts a few metres from a place, a character, the
## first jellyfish ("jelly"), seahorse ("seahorse"), pen shell ("pen_shell"),
## weever ("weever"),
## lobster ("lobster") or sea fan ("gorgonian"), or a child just fallen off a
## sailing boat ("castaway"), a thing of a mission ("toy_duck",
## ThingModels.MISSION_THINGS), facing it; or fainted ("vet"); or swimming towards
## the start of the migration route to a region, which is open ("route:<region>",
## Journey); or before the wreck off a place, facing it ("wreck:<place>", Dives).
static func place(world: World, what: String, small_life: SmallLife) -> void:
    if what.begins_with("route:") and world.data.exits.has(what.substr(6)):
        var to := what.substr(6)
        # The region opened, as by the mission that opens it.
        for mission in world.runner.catalog:
            if mission.opens_region == to:
                world.runner.done[mission.id] = 1
        var exit := world.region.place(world.data.exits[to])
        var back := (world.region.place(world.data.home) - exit).normalized()
        var from := world.region.to_sea(exit + back * (Journey.LEAVE + 20.0), 4.0)
        world.swimmer.position = from
        var ahead := exit - from
        world.swimmer.heading = atan2(ahead.x, ahead.y)
        # Gliding on to the route by herself.
        world.swimmer.speed = 0.9
        return
    if what == "vet":  # Hurt too badly at once: the nearest veterinarian treats her.
        world.care.hurt(world, Care.HEALTH)
        return
    if what.get_slice(":", 0) in ["cave", "mouth", "arch"]:  # Caves.start_at
        world.caves.start_at(world, what)
        return
    # wreck:<place>: at the surface before the wreck, looking along it.
    if what.begins_with("wreck:"):
        for spot in world.dives.wrecks:
            if spot["place"] == what.substr(6):
                var along := Dives.on_wreck(spot, Vector2(0.0, 1.0))
                var half: Vector2 = Dives.SHAPES[spot["model"]][0]
                world.swimmer.position = spot["at"] - along * (half.y + 8.0)
                world.swimmer.heading = atan2(along.x, along.y)
                world.swimmer.speed = 0.0
                return
    # coast:<place>: off the coast nearest to the place, facing it.
    if what.begins_with("coast:") and world.region.has_place(what.substr(6)):
        var at := world.region.place(what.substr(6))
        for k in 400:
            if world.region.distance(at) < 18.0:
                break
            at -= world.region.away_from_coast(at) * 2.0
        world.swimmer.position = at
        var toward := -world.region.away_from_coast(at)
        world.swimmer.heading = atan2(toward.x, toward.y)
        world.swimmer.speed = 0.0
        return
    var target := Vector2.INF
    # Far enough to see the whole of somebody big (the ferry).
    var away := 6.0
    # pier:<n>: off its side, looking at it and at the harbour behind.
    if what.begins_with("pier:") and int(what.substr(5)) < world.region.piers.size():
        var pier := world.region.piers[int(what.substr(5))]
        var out := pier.out
        var middle := pier.root + out * 14.0
        var from := middle + Vector2(-out.y, out.x) * 24.0 + out * 10.0
        if world.region.is_land(from):
            from = middle - Vector2(-out.y, out.x) * 24.0 + out * 10.0
        world.swimmer.position = from
        var to := middle - from
        world.swimmer.heading = atan2(to.x, to.y)
        world.swimmer.speed = 0.0
        return
    if what.begins_with("lighthouse:") and int(what.substr(11)) < world.data.lighthouses.size():
        var lighthouse := world.data.lighthouses[int(what.substr(11))]
        target = Islands.lighthouse_spot(world.region, lighthouse.near, 4.0)[0]
        away = 40.0
    if what == "jelly" and not world.drifters.jellies.is_empty():
        target = world.drifters.jellies[0]
    elif what == "seahorse" and not world.drifters.seahorses.is_empty():
        target = world.drifters.seahorses[0]
    elif what == "pen_shell" and not world.drifters.pen_shells.is_empty():
        target = world.drifters.pen_shells[0]
    elif what == "lobster" and not world.drifters.lobsters.is_empty():
        target = world.drifters.lobsters[0]
    elif what == "weever" and not world.drifters.weevers.is_empty():
        target = world.drifters.weevers[0]
        # Out of reach of its spines, and of its warning, at first.
        away = Drifters.WEEVER_WARNS + 2.0
    elif what == "crevice" and small_life != null and not small_life.crevices.is_empty():
        # The one farthest out, clear of the cliffs.
        target = small_life.crevices[0]
        for crevice in small_life.crevices:
            if world.region.distance(crevice) > world.region.distance(target):
                target = crevice
        away = 5.0
    elif what == "octopus" and small_life != null and not small_life.octopuses.is_empty():
        target = small_life.octopuses[0].position
        away = 4.0
    elif what == "litter":
        # The nearest piece of litter (strewn ahead of Mira when there is none).
        if not world.things.any(func(thing: Thing) -> bool: return thing.kind == "litter"):
            world.scatter(
                "litter", world.swimmer.position + world.swimmer.forward() * 14.0, 14, 9.0
            )
        for thing in world.things:
            var at := thing.position
            var nearer := (
                at.distance_to(world.swimmer.position) < target.distance_to(world.swimmer.position)
            )
            if thing.kind == "litter" and (target == Vector2.INF or nearer):
                target = at
        away = 5.0
    elif ThingModels.MISSION_THINGS.has(what):
        # A thing of a mission (the yellow duck), laid ahead of Mira: to look at
        # its model.
        target = world.region.to_sea(world.swimmer.position + world.swimmer.forward() * 14.0, 4.0)
        world.things.append(Thing.new(what, what, target))
        # Not so near that she picks it up at once.
        away = 9.0
    elif what in ["crevice", "octopus"]:
        return
    elif what == "gorgonian" and not world.drifters.gorgonians.is_empty():
        target = world.drifters.gorgonians[0]
    elif what == "castaway":
        target = world.fall_overboard(world.character("sailing_1")).position
        # Not so near that she takes hold of Mira at once.
        away = 8.0
    elif what in ["bather", "diver"]:
        # The first of the traffic's bathers (the snorkellers) or divers
        # (Divers), watched from a distance they keep.
        for creature in world.creatures:
            if creature.kind == what and creature.has_meta("traffic"):
                target = creature.position
                break
        away = 14.0
    elif world.characters.has(what):
        target = world.character(what).position
        away = maxf(away, world.character(what).length * 0.8)
        if small_life != null and small_life.homes.has(what):
            target = small_life.homes[what]["at"]
    elif world.region.has_place(what):
        target = world.region.place(what)
    if target == Vector2.INF:
        push_error("No place, character, jelly or seahorse called %s" % what)
        return
    for angle in range(0, 360, 30):
        var from := target - Vector2.from_angle(deg_to_rad(angle)) * away
        if not world.region.is_land(from):
            world.swimmer.position = from
            var to := target - from
            world.swimmer.heading = atan2(to.x, to.y)
            world.swimmer.speed = 0.0
            return
