extends SceneTree

## Play one mission with the bot, headless, from the world as it was
## just before the mission became the next (CONTRIBUTING.md, "Testing in
## tiers"): a change to one mission is checked in minutes, not by playing the
## whole chapter. Prints how long the bot took until the mission was offered
## and from the offer to its end, and how many supermans that took; fails when
## it is not done in time.
##
## The world comes from a snapshot of play_missions.gd --snapshots
## (.cache/missions/<pace>_<seed>_<choices>/<id>.json); without one it is
## built: every story mission before it done, the reputation it needs and the
## experience the story missions before it give, and the characters where the
## missions done moved them (_move_homes). An errand is always built: in the
## region of its giver, every other mission done (_build_errand).
##
## Run:
##   $GODOT --headless --path . --script dev/missions/play_mission.gd -- \\
##     --mission=<id> [--pace=few|typical|many] [--seed=N] [--choices=first|second]
##     [--runs=N] [--built] [--snapshot-seed=N] [--dt=0.1]
## `--runs=N` plays it N times, with the seeds N, N+1, ... (from the same
## snapshot), to see how much the bot's luck varies; `--built` ignores the
## snapshot. The snapshot is that of the playthrough with seed 1, whatever
## `--seed`; `--snapshot-seed=N` takes another's.

## The step of the game (seconds), 1/15 as in the game. `--dt=` changes it,
## for trials only: 0.1 was 1.5 times faster but not shown to keep the
## results (CONTRIBUTING.md, "Where the time of a run goes").
const DT := 1.0 / 15.0
## As play_missions.gd: a mission may take this long, from its offer to its
## end; and the bot may take this long to be offered it (errands first).
const LONGEST_MISSION := 1200.0
const LONGEST_BEFORE := 1800.0
## The step of this run (--dt).
var _dt := DT
## With `--trace`, where Mira and her target are every 20 s of the game.
var _trace := 0.0
## With `--watch=<id>`, the trace also shows how that character moves.
var _watch := ""


func _initialize() -> void:
    var id := ""
    var pace := "typical"
    var seed_value := 1
    var choices := "first"
    var runs := 1
    var snapshot_seed := 1
    var built := false
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--dt="):
            _dt = float(arg.trim_prefix("--dt="))
        if arg.begins_with("--mission="):
            id = arg.trim_prefix("--mission=")
        elif arg.begins_with("--pace="):
            pace = arg.trim_prefix("--pace=")
        elif arg.begins_with("--seed="):
            seed_value = int(arg.trim_prefix("--seed="))
        elif arg.begins_with("--choices="):
            choices = arg.trim_prefix("--choices=")
        elif arg.begins_with("--snapshot-seed="):
            snapshot_seed = int(arg.trim_prefix("--snapshot-seed="))
        elif arg.begins_with("--runs="):
            runs = maxi(1, int(arg.trim_prefix("--runs=")))
        elif arg == "--built":
            built = true
        elif arg == "--trace":
            _trace = 20.0
        elif arg.begins_with("--trace="):
            _trace = float(arg.get_slice("=", 1))
        elif arg.begins_with("--watch="):
            _watch = arg.get_slice("=", 1)
    var catalog := MissionRunner.load_catalog()
    var mission: Mission = null
    for one in catalog:
        if one.id == id:
            mission = one
    if mission == null:
        var ids: Array[String] = []
        for one in catalog:
            ids.append(one.id)
        print("--mission must be a mission: %s" % ", ".join(ids))
        quit(2)
        return
    var path := "res://.cache/missions/%s_%d_%s/%s.json" % [pace, snapshot_seed, choices, id]
    var saved: Variant = null
    if not built and mission.story and FileAccess.file_exists(path):
        saved = JSON.parse_string(FileAccess.get_file_as_string(path))
    print(
        (
            "Playing %s, pace %s, from %s"
            % [
                mission.title,
                pace,
                path.trim_prefix("res://") if saved != null else "a built world"
            ]
        )
    )
    var ok := true
    for k in runs:
        ok = _play(mission, pace, seed_value + k, choices, saved) and ok
    quit(0 if ok else 1)


func _play(
    mission: Mission, pace: String, seed_value: int, choices: String, saved: Variant
) -> bool:
    var region_id := Journey.region_of(saved) if saved is Dictionary else Regions.HOME
    if not saved is Dictionary:
        region_id = _home_of(mission)
    var world := World.new(Regions.data(region_id), MissionRunner.load_catalog(), seed_value)
    if saved is Dictionary:
        world.from_dict(saved)
    elif mission.story:
        _build(world, mission, choices)
    else:
        _build_errand(world, mission, choices)
    world.begin()
    if (
        mission.story
        and (world.runner.next_story() == null or world.runner.next_story().id != mission.id)
    ):
        print("  FAIL: the next story mission is not %s" % mission.id)
        return false
    var bot := Bot.new(pace, choices, seed_value)
    var offered := -1.0
    var supermans := 0
    while true:
        bot.decide(world, _dt)
        world.step(_dt, bot.supermans, bot.bank, bot.holding)
        world.take_events()
        var journey_to := Journey.due(world)
        if journey_to != "":
            world = Journey.travel(world, journey_to)
            world.take_events()
        var story := world.runner.story
        for run in world.runner.errands:
            if run.mission.id == mission.id:
                story = run
        if offered < 0.0 and story != null and story.mission.id == mission.id:
            offered = world.time
            supermans = world.swimmer.supermans
        if world.runner.is_done(mission.id):
            break
        if _trace > 0.0 and int(world.time / _dt) % int(_trace / _dt) == 0:
            print(
                (
                    "    %5.0f s %s at %s, target %s, full %.2f, level %d, dives %s: %s"
                    % [
                        world.time,
                        world.data.id,
                        world.swimmer.position.round(),
                        world.target().round(),
                        world.hunger.full,
                        world.experience.level,
                        world.counters.get("cave_dives", 0),
                        world.runner.objectives(world)
                    ]
                )
            )
            if world.characters.has(_watch):
                var who := world.character(_watch)
                print(
                    (
                        (
                            "          %s at %s, mode %d, goal %s, speed %.1f, cruise %.1f,"
                            + " waiting %s, present %s"
                        )
                        % [
                            _watch,
                            who.position.round(),
                            who.mode,
                            who.goal.round(),
                            who.speed,
                            who.cruise,
                            who.waiting,
                            who.present
                        ]
                    )
                )
            if world.carrying != "":
                var treasure := world.data.treasures.filter(
                    func(t: Treasure) -> bool: return t.id == world.carrying
                )
                var to: String = treasure[0].recipient if not treasure.is_empty() else "?"
                print("          carrying %s to %s" % [world.carrying, to])
            var boats := world.boats
            if boats.castaway != null:
                print(
                    (
                        "          a child of %s (at %s) in the water at %s"
                        % [
                            boats.castaway_boat.id,
                            boats.castaway_boat.position.round(),
                            boats.castaway.position.round()
                        ]
                    )
                )
        if offered < 0.0 and world.time > LONGEST_BEFORE:
            print("  FAIL seed %d: not offered in %d s" % [seed_value, LONGEST_BEFORE])
            return false
        if offered >= 0.0 and world.time - offered > LONGEST_MISSION:
            print(
                (
                    "  FAIL seed %d: not done in %d s: %s"
                    % [seed_value, LONGEST_MISSION, world.runner.objectives(world)]
                )
            )
            return false
    print(
        (
            "  seed %-3d offered after %4.0f s, done in %4.0f s, %3d supermans, reputation %d"
            % [
                seed_value,
                offered,
                world.time - offered,
                world.swimmer.supermans - supermans,
                world.reputation.step()
            ]
        )
    )
    return true


## The region a built world starts in: the giver's (for a giver who lives in
## several, the region of the mission if it has one, else the one of the
## first place the mission names, else the home waters; never where the giver
## only visits, unless the mission is played there or the giver only visits).
func _home_of(mission: Mission) -> String:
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
func _build(world: World, mission: Mission, choices: String) -> void:
    for one in world.runner.catalog:
        # (And every mission of the chapters before.)
        if one.story and one.number < mission.number or one.chapter < mission.chapter:
            world.runner.done[one.id] = 1
            if one.story:
                world.experience.add(one.xp)
            _choose(world, one, choices)
    _move_homes(world)
    world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    # Mira starts near the giver, as a player who comes to take the errand.
    if world.characters.has(mission.giver):
        var giver := world.character(mission.giver)
        world.swimmer.position = world.region.to_sea(
            giver.position + world.region.away_from_coast(giver.position) * 120.0, 6.0
        )


## The homes the missions done moved (a character found somewhere, or led to a
## place to stay, lives there from then on: Vela and Grom by Lošinj after "The
## elders' quarrel"), as they would be after playing them.
func _move_homes(world: World) -> void:
    for one in world.runner.catalog:
        if not world.runner.is_done(one.id):
            continue
        for step in one.steps:
            var who: Array[String] = []
            var place := ""
            if step is FindStep and (step as FindStep).place != "":
                who = [(step as FindStep).character]
                place = (step as FindStep).place
            elif step is GuideStep and (step as GuideStep).stay:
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
func _choose(world: World, mission: Mission, choices: String) -> void:
    for step in mission.steps:
        if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
            var option: ChoiceOption = (step as ChoiceStep).options[1 if choices == "second" else 0]
            if not world.runner.flags.has(option.flag):
                world.runner.flags.append(option.flag)


## An errand, built: every other mission done (the errands that come again
## resting), so that the giver offers only this one; the reputation it needs
## and the experience of the story missions that open by then.
func _build_errand(world: World, mission: Mission, choices: String) -> void:
    var runner := world.runner
    for one in runner.catalog:
        if one == mission:
            continue
        runner.done[one.id] = 1
        _choose(world, one, choices)
        if one.again_after > 0.0:
            runner.resting[one.id] = 1.0e9
        if one.story and one.reputation <= mission.reputation:
            world.experience.add(one.xp)
    _move_homes(world)
    world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    # The standing a mission of a pod needs.
    if mission.pod != "" and mission.pod != "all":
        world.pods.points[mission.pod] = int(Pods.STARTS[mission.standing - 1])
    elif mission.pod == "all" and mission.standing > 0:
        for pod: String in world.pods.others:
            world.pods.points[pod] = maxi(
                int(world.pods.points.get(pod, 0)), int(Pods.STARTS[mission.standing - 1])
            )
    # Mira starts near the giver, as a player who comes to take the errand.
    if world.characters.has(mission.giver):
        var giver := world.character(mission.giver)
        world.swimmer.position = world.region.to_sea(
            giver.position + world.region.away_from_coast(giver.position) * 120.0, 6.0
        )
