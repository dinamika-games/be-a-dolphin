extends SceneTree

## Bites and stings hurt Mira; out of health she faints, wakes by the nearest
## veterinarian, is held there and treated, healed, and turned out to sea;
## then nothing hurts her for a while, and no weever lies where she is let go
## (never from the veterinarian straight back to the veterinarian). Every
## veterinarian waits on a coast, with water before it: run with
## `godot --headless --path . --script dev/rules/test_vet.gd`.

const DT := 1.0 / 30.0


func _initialize() -> void:
    var failures := 0
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 3)
    world.runner.story = null

    if world.care.vets.size() != data.vets.size():
        printerr("FAIL %d veterinarians of %d" % [world.care.vets.size(), data.vets.size()])
        failures += 1
    for spot: Dictionary in world.care.vets:
        var sea: Vector2 = spot["sea"]
        var coast: Vector2 = spot["coast"]
        var off := world.region.coast_distance(coast)
        if world.region.is_land(sea) or absf(off) > 1.0 or coast.distance_to(sea) > 6.0:
            printerr(
                (
                    "FAIL the veterinarian of %s: coast off by %.1f m, Mira %.1f m out, on land %s"
                    % [spot["place"], off, coast.distance_to(sea), world.region.is_land(sea)]
                )
            )
            failures += 1

    # Stung once: hurt, not fainting.
    world.care.hurt(world, Care.STING_HURTS)
    if world.care.health != Care.HEALTH - Care.STING_HURTS or world.phase != World.Phase.SWIM:
        printerr("FAIL a sting: health %.0f, phase %d" % [world.care.health, world.phase])
        failures += 1
    # Out of health: she faints, and wakes by the nearest veterinarian.
    var nearest := 0
    for k in world.care.vets.size():
        var to: Vector2 = world.care.vets[k]["sea"]
        if (
            world.swimmer.position.distance_to(to)
            < world.swimmer.position.distance_to(world.care.vets[nearest]["sea"])
        ):
            nearest = k
    var kinds: Array[String] = []
    for k in 10:
        world.care.hurt(world, Care.BITE_HURTS)
    if world.phase != World.Phase.FAINT:
        printerr("FAIL out of health, not fainted (phase %d)" % world.phase)
        failures += 1
    var held := INF
    var held_at := Vector2.INF
    while world.time < 30.0 and world.phase != World.Phase.SWIM:
        world.step(DT, 1, 0.5, true)
        for event: Dictionary in world.take_events():
            kinds.append(str(event["kind"]))
        if world.phase == World.Phase.TREAT:
            if held_at == Vector2.INF:
                held_at = world.swimmer.position
            held = minf(held, -world.swimmer.position.distance_to(held_at))
    if not (kinds.has("treat") and kinds.has("treated")):
        printerr("FAIL the treatment: events %s" % [kinds])
        failures += 1
    if world.care.vet != nearest:
        printerr("FAIL woke by veterinarian %d, not the nearest, %d" % [world.care.vet, nearest])
        failures += 1
    if held < -0.01:
        printerr("FAIL not held: moved %.2f m while treated" % -held)
        failures += 1
    if world.care.health != Care.HEALTH:
        printerr("FAIL not healed: %.0f" % world.care.health)
        failures += 1
    var out: Vector2 = world.care.vets[world.care.vet]["out"]
    if world.swimmer.forward().dot(out) < 0.9:
        printerr("FAIL not turned out to sea")
        failures += 1
    # Just let go: a weever's spines, a shark or a boat cannot send her back.
    if not world.care.is_safe():
        printerr("FAIL not safe just after the veterinarian")
        failures += 1
    world.care.hurt(world, Care.WEEVER_HURTS)
    if world.phase != World.Phase.SWIM or world.care.health < Care.HEALTH:
        printerr("FAIL hurt just after the veterinarian (phase %d)" % world.phase)
        failures += 1
    for spot: Vector2 in world.care.spots():
        if world.drifters.weever_near(spot, Care.NO_WEEVERS) >= 0:
            printerr("FAIL a weever lies by the veterinarian at %s" % spot)
            failures += 1
    for k in int(Care.SAFE_AFTER / DT) + 2:
        world.step(DT, 0, 0.0, false)
    if world.care.is_safe():
        printerr("FAIL still safe after %.0f s" % Care.SAFE_AFTER)
        failures += 1
    print(
        (
            "%d veterinarians; fainted, treated by the one at %s for %.1f s, healed; %d failures"
            % [
                world.care.vets.size(),
                world.care.vets[world.care.vet]["place"],
                Care.TREAT_TIME,
                failures
            ]
        )
    )
    quit(1 if failures > 0 else 0)
