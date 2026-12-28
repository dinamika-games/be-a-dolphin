extends SceneTree

## Two players, one pod (DESIGN.md, section 10): strokes within 0.3 s of each
## other make both dolphins leap together with a burst, strokes a second
## apart do not; two rams from both sides chase a shark off at once, two from
## one side or too far apart do not; the partner tags in a game of tag and
## rams sharks (a head-on shark only bumps the partner); the partner's new
## level brings cards that only the second player answers; the missions'
## "near"-steps count either dolphin; two dolphins herd a shoal faster than
## one; the partner's cards still to pick are saved.
## Run with `godot --headless --path . --script dev/rules/test_together.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_leap_together(data)
    _check_pincer(data)
    _check_partner_lunges(data)
    _check_partner_cards(data)
    _check_near_steps(data)
    _check_herding(data)
    _check_save(data)
    if failures == 0:
        print("PASS test_together")
    quit(1 if failures > 0 else 0)


func _check_leap_together(data: RegionData) -> void:
    var world := _world(data)
    var partner := world.join_partner()
    _check(world.dolphins().size() == 2, "the partner is not one of the dolphins")
    world.step(DT, 1, 0.0, false)
    partner.step(world, DT, 1, 0.0, false)
    var events := world.take_events()
    _check(_count(events, "leap_together") == 1, "strokes in one step did not leap together")
    _check(world.swimmer.is_leaping(), "Mira did not leap together")
    _check(partner.swimmer.is_leaping(), "the partner did not leap together")
    _check(world.together.leaps == 1, "the leap together was not counted")
    # Apart by a second: no leap together.
    var apart := _world(data)
    var other := apart.join_partner()
    apart.step(DT, 1, 0.0, false)
    for k in 15:
        apart.step(DT, 0, 0.0, false)
        other.step(apart, DT, 0, 0.0, false)
    other.step(apart, DT, 1, 0.0, false)
    _check(
        _count(apart.take_events(), "leap_together") == 0, "strokes a second apart leapt together"
    )
    # One player alone never leaps together.
    var alone := _world(data)
    alone.step(DT, 1, 0.0, false)
    alone.step(DT, 1, 0.0, false)
    _check(_count(alone.take_events(), "leap_together") == 0, "Mira alone leapt together")


func _check_pincer(data: RegionData) -> void:
    _check(_rams(data, -1.0, 1.0, 0.5), "rams from both sides did not chase the shark off")
    _check(not _rams(data, -1.0, -1.0, 0.5), "rams from one side chased the shark off at once")
    _check(not _rams(data, -1.0, 1.0, 3.5), "rams 3.5 s apart chased the shark off at once")


## Mira rams a shark from `mira_side` (x), the partner `seconds` later from
## `partner_side`; whether the shark was chased off after these two rams.
func _rams(data: RegionData, mira_side: float, partner_side: float, seconds: float) -> bool:
    var world := _world(data)
    var partner := world.join_partner()
    var at := world.region.to_sea(world.region.place(world.data.open_sea), 30.0)
    var shark := world.send_shark(at)
    shark.position = at
    shark.heading = 0.0
    world.swimmer.position = at + Vector2(5.0 * mira_side, 0.0)
    partner.swimmer.position = at + Vector2(5.0 * partner_side, -1.0)
    world.sharks.ram(world, shark, world.swimmer)
    world.time += seconds
    shark.heading = 0.0
    world.sharks.ram(world, shark, partner.swimmer)
    return shark.has_meta("chased")


func _check_partner_lunges(data: RegionData) -> void:
    var world := _world(data)
    var partner := world.join_partner()
    var rival := world.spawn_dolphin(partner.swimmer.position + partner.swimmer.forward() * 3.0)
    var rivals: Array[Creature] = [rival]
    world.tag.start(rivals, 60.0)
    partner.step(world, DT, 1, 0.0, false)
    var events := world.take_events()
    _check(_count(events, "tagged") == 1, "the partner's superman did not tag")
    _check(world.tag.tags_by_mira == 1, "the partner's tag was not the pair's")
    world.tag.stop()
    # A shark rammed by the partner from behind is hit; head-on, it bumps.
    var shark := world.send_shark(partner.swimmer.position)
    shark.position = partner.swimmer.position + partner.swimmer.forward() * 4.0
    shark.heading = partner.swimmer.heading
    partner.swimmer.since_kick = 10.0
    partner.step(world, DT, 1, 0.0, false)
    _check(shark.hits == 1, "the partner's superman did not ram the shark (%d)" % shark.hits)
    var head_on := world.send_shark(partner.swimmer.position)
    for creature in world.creatures:
        if creature.kind == "shark" and creature != head_on:
            creature.position += Vector2(500.0, 500.0)
    head_on.position = partner.swimmer.position + partner.swimmer.forward() * 4.0
    head_on.heading = partner.swimmer.heading + PI
    world.take_events()
    partner.step(world, DT, 1, 0.0, false)
    var after := world.take_events()
    _check(_count(after, "bumped") == 1, "a head-on shark did not bump the partner")
    _check(world.phase == World.Phase.SWIM, "a shark facing the partner bit Mira")


func _check_partner_cards(data: RegionData) -> void:
    var world := _world(data)
    var partner := world.join_partner()
    partner.experience.add(Experience.needed(1) + 1)
    _check(partner.experience.to_pick > 0, "the partner did not reach a new level")
    var mira_picks := world.experience.picks.duplicate()
    world.step(DT, 0, 0.0, false)
    _check(
        world.conversation != null and world.conversation.for_partner,
        "the partner's new level brought no cards of their own"
    )
    # Mira's strokes and banks do not answer the partner's cards.
    for k in 300:
        world.step(DT, 1 if k % 20 == 0 else 0, -1.0, false)
    _check(world.conversation != null, "Mira's strokes answered the partner's cards")
    for k in 300:
        world.step(DT, 0, 0.0, false)
        partner.step(world, DT, 1 if k % 20 == 0 else 0, 1.0, false)
        if world.conversation == null:
            break
    _check(world.conversation == null, "the second player could not answer the cards")
    _check(partner.experience.to_pick == 0, "the partner's step was not picked")
    _check(world.experience.picks == mira_picks, "the partner's card changed Mira's steps")


func _check_near_steps(data: RegionData) -> void:
    var world := _world(data)
    var partner := world.join_partner()
    var place := world.data.open_sea
    var step := SwimToStep.new()
    step.place = place
    world.swimmer.position = world.region.place(place) + Vector2(300.0, 0.0)
    partner.swimmer.position = world.region.place(place) + Vector2(400.0, 0.0)
    _check(not step.update(world, null, DT), "a swim-to step ended with both far away")
    partner.swimmer.position = world.region.place(place)
    _check(step.update(world, null, DT), "the partner at the place did not end a swim-to step")
    _check(
        is_equal_approx(world.dolphin_distance(world.region.place(place)), 0.0),
        "the nearer dolphin's distance is not the partner's"
    )
    world.partner = null
    _check(not step.update(world, null, DT), "without a partner, Mira far away ended the step")


func _check_herding(data: RegionData) -> void:
    var one := _herd(data, false)
    var two := _herd(data, true)
    _check(two > one * 1.3, "two dolphins did not herd faster (%.1f m, alone %.1f m)" % [two, one])


## How far a herded shoal goes in 5 s, pushed by Mira (and the partner).
func _herd(data: RegionData, with_partner: bool) -> float:
    var world := _world(data)
    var at := world.region.to_sea(world.region.place(world.data.open_sea), 60.0)
    var shoal := world.spawn_shoal("sardine", at, 8, true)
    var start := shoal.anchor
    for k in 75:
        var behind := shoal.anchor + Vector2(0.0, -12.0)
        var other := shoal.anchor + Vector2(8.0, -10.0) if with_partner else Vector2.INF
        shoal.step(DT, world.region, behind, other)
    return shoal.anchor.distance_to(start)


func _check_save(data: RegionData) -> void:
    var world := _world(data)
    var partner := world.join_partner()
    partner.experience.add(Experience.needed(1) + 1)
    var saved := partner.to_dict()
    var again := _world(data)
    var back := again.join_partner()
    back.from_dict(again, saved)
    _check(back.experience.to_pick == partner.experience.to_pick, "the partner's cards were lost")
    world.together.leaps = 3
    var loaded := _world(data)
    loaded.from_dict(world.to_dict())
    _check(loaded.together.leaps == 3, "the leaps together were not saved")


func _count(events: Array[Dictionary], kind: String) -> int:
    var result := 0
    for one in events:
        if one["kind"] == kind:
            result += 1
    return result


func _world(data: RegionData) -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
        else:
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    # Daytime, so that the pod is awake and nobody asks Mira to sleep.
    world.weather.clock = Weather.MORNING
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
