extends RefCounted

## The world just before a mission, built (not from a snapshot), for
## play_mission.gd and for the parts of play_missions.gd: every story mission
## before it done, the reputation it needs, the experience the story missions
## before it give (its steps picked: Learnt), the characters where the missions
## done moved them, and Mira near who gives it.

const Learnt := preload("res://dev/missions/learnt.gd")
const Witness := preload("res://dev/missions/witness.gd")


## The world of a mission, built (not from a snapshot), begun.
static func make(mission: Mission, choices: String, seed_value: int) -> World:
    var catalog := MissionRunner.load_catalog()
    var answers := Witness.answers(catalog, mission) if choices == "witness" else {}
    var world := World.new(Regions.data(home_of(mission)), catalog, seed_value)
    if mission.story:
        _build(world, mission, choices, answers)
    else:
        _build_errand(world, mission, choices, answers)
    world.begin()
    return world


## The region a built world starts in: the giver's (for a giver who lives in
## several, the region of the mission if it has one, else the one of the
## first place the mission names, else the home waters; never where the giver
## only visits, unless the mission is played there or the giver only visits).
static func home_of(mission: Mission) -> String:
    if mission.region != "" and Regions.of_character(mission.giver).has(mission.region):
        return mission.region
    var homes: Array[String] = []
    for region_id in Regions.of_character(mission.giver):
        for spec in Regions.data(region_id).characters:
            if spec.id == mission.giver and spec.after == "":
                homes.append(region_id)
    if homes.is_empty():
        homes.append_array(Regions.of_character(mission.giver))
    # A mission that opens a region starts outside it.
    if homes.size() > 1:
        homes.erase(mission.opens_region)
    if homes.is_empty():
        return Regions.HOME
    if homes.has(mission.region):
        return mission.region
    for step in mission.steps:
        var place := str(step.get("place")) if "place" in step else ""
        if place != "" and homes.has(Regions.of_place(place)):
            return Regions.of_place(place)
    return Regions.HOME if homes.has(Regions.HOME) else homes[0]


## Without a snapshot: every story mission before this one done, the
## reputation it needs, and the experience of the story missions before.
static func _build(world: World, mission: Mission, choices: String, answers: Dictionary) -> void:
    for one in world.runner.catalog:
        # (And every mission of the chapters before.)
        if one.story and one.number < mission.number or one.chapter < mission.chapter:
            world.runner.done[one.id] = 1
            if one.story:
                world.experience.add(one.xp)
            _choose(world, one, choices, answers)
    _move_homes(world)
    Learnt.pick_all(world)
    world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    _raise_liking(world, mission)
    # Mira starts near the giver, as a player who comes to take the errand.
    if world.characters.has(mission.giver):
        var giver := world.character(mission.giver)
        world.swimmer.position = world.region.to_sea(
            giver.position + world.region.away_from_coast(giver.position) * 120.0, 6.0
        )


## The homes the missions done moved (a character led to a place to stay
## lives there from then on: Pero by Lokrum after "Pero in the harbour"), as
## they would be after playing them; who was found hidden went home again.
static func _move_homes(world: World) -> void:
    for one in world.runner.catalog:
        if not world.runner.is_done(one.id):
            continue
        for step in one.steps:
            var who: Array[String] = []
            var place := ""
            if step is GuideStep and (step as GuideStep).stay:
                who = (step as GuideStep).companions
                place = (step as GuideStep).place
            if place == "" or not world.region.has_place(place):
                continue
            for id in who:
                if world.characters.has(id):
                    var character := world.character(id)
                    character.position = world.region.to_sea(world.region.place(place), 4.0)
                    character.home = character.position


## The answers of a mission's choices, as the bot gives them (`--choices`),
## set as flags: the missions after it are those of that path.
static func _choose(world: World, mission: Mission, choices: String, answers: Dictionary) -> void:
    for step in mission.steps:
        if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
            var pick := 1 if choices == "second" else 0
            if choices == "witness":
                pick = int(answers.get(mission.id, 0))
            var option: ChoiceOption = (step as ChoiceStep).options[pick]
            if not world.runner.flags.has(option.flag):
                world.runner.flags.append(option.flag)


## The liking a group's errand needs (Mission.requires_liking, World.liking):
## the fishermen's or the sailors' fondness, the rangers' points, a town's.
static func _raise_liking(world: World, mission: Mission) -> void:
    var needed := mission.requires_liking
    if mission.group == "" or needed <= 0:
        return
    match mission.group:
        Harbour.FISHERMEN, Harbour.SAILORS:
            var starts := [Harbour.FOND, 10, 20]
            world.harbour.fondness[mission.group] = starts[needed - 1]
        Rangers.ID:
            world.rangers.points = [Rangers.FOND, 15, 30][needed - 1]
        _:
            world.townsfolk.points[mission.group] = Townsfolk.STARTS[needed]


## An errand, built: every other mission done (the errands that come again
## resting), so that the giver offers only this one; the reputation it needs
## and the experience of the story missions that open by then.
static func _build_errand(
    world: World, mission: Mission, choices: String, answers: Dictionary
) -> void:
    var runner := world.runner
    for one in runner.catalog:
        if one == mission:
            continue
        runner.done[one.id] = 1
        _choose(world, one, choices, answers)
        if one.again_after > 0.0:
            runner.resting[one.id] = 1.0e9
        if one.story and one.reputation <= mission.reputation:
            world.experience.add(one.xp)
    _move_homes(world)
    Learnt.pick_all(world)
    world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    # The standing a mission of a pod needs (of every pod for "all": Pods.all_at_least).
    if mission.pod == "all":
        for pod: String in world.pods.others:
            var least := int(Pods.STARTS[mission.standing - 1])
            world.pods.points[pod] = maxi(int(world.pods.points.get(pod, 0)), least)
    elif mission.pod != "":
        world.pods.points[mission.pod] = int(Pods.STARTS[mission.standing - 1])
    _raise_liking(world, mission)
    # Mira starts near the giver, as a player who comes to take the errand.
    if world.characters.has(mission.giver):
        var giver := world.character(mission.giver)
        world.swimmer.position = world.region.to_sea(
            giver.position + world.region.away_from_coast(giver.position) * 120.0, 6.0
        )


# gdlint: disable=max-returns


## Why the built world does not offer the mission at once ("" when it does):
## the conditions of MissionRunner._is_open, each named.
static func why_shut(world: World, mission: Mission) -> String:
    var runner := world.runner
    if mission.story:
        var next := runner.next_story()
        if next == null or next.id != mission.id:
            return "the next story mission is %s" % (next.id if next != null else "none")
        return ""
    if not world.characters.has(mission.giver):
        return "its giver %s is not in %s" % [mission.giver, world.data.id]
    if mission.region != "" and runner.region != "" and mission.region != runner.region:
        return "it is offered in %s, the world is %s" % [mission.region, runner.region]
    if mission.after != "" and not runner.is_done(mission.after):
        return "%s, before it, is not done" % mission.after
    for flag in mission.requires_flags:
        if not runner.flags.has(flag):
            return "the flag %s is not set by these answers" % flag
    for flag in mission.excludes_flags:
        if runner.flags.has(flag):
            return "the flag %s is set" % flag
    if not runner.is_allowed(mission):
        return "not allowed (MissionRunner.is_allowed)"
    if mission.pod != "" and runner.pods != null:
        var step := world.reputation.step()
        if mission.pod == "all" and not runner.pods.all_at_least(mission.standing):
            return "not every pod at standing %d" % mission.standing
        if mission.pod != "all" and runner.pods.step(mission.pod, step) < mission.standing:
            return "the %s pod below standing %d" % [mission.pod, mission.standing]
    if not runner._is_open(mission, world.reputation.step()):
        return "shut (MissionRunner._is_open), for another reason"
    if world.reputation.step() < mission.reputation:
        return "the reputation %d below %d" % [world.reputation.step(), mission.reputation]
    return ""

# gdlint: enable=max-returns
