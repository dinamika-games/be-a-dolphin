extends SceneTree

## Play every story mission with a bot, headless and faster than real time,
## from the start of the game to the last mission (DESIGN.md, section 16): the
## bot takes errands and roams in between, as a player would. Prints, for each
## mission, how long it took and how many supermans it needed, and fails when
## a mission cannot be finished or takes far too long.
##
## `--choices` is how the bot answers the choices of the missions (ChoiceStep):
## always the first answer, always the second, or by chance from the seed; CI
## plays first and second, so that every mission lies on one of the two paths.
## With `--every`, it plays on after the story until every mission open on its
## path (by the flags of its choices) is done once, and fails if one is not.
## With `--snapshots`, it saves the world as each story mission becomes the
## next (WorldSave, as JSON) into SNAPSHOTS/<pace>_<seed>_<choices>/<id>.json,
## for dev/missions/play_mission.gd to play that one mission from there.
## With `--from=<id>`, it starts at that story mission of the home waters, as
## if every story mission before it, and every mission of the chapters before,
## were done (for the first mission of a chapter: to play one chapter).
##
## Run:
##   $GODOT --headless --path . --script dev/missions/play_missions.gd -- \\
##     [--pace=few|typical|many] [--seed=N] [--choices=first|second|seeded] [--every]
##     [--snapshots] [--from=<id>]

## The step of the game (seconds), 1/15 as in the game. `--dt=` changes it,
## for trials only: 0.1 was 1.5 times faster but not shown to keep the
## results (CONTRIBUTING.md, "Where the time of a run goes").
const DT := 1.0 / 15.0
const Invariants := preload("res://dev/rules/invariants.gd")
## A story mission, from its offer to its end, may take this long at most (seconds of the game):
## DESIGN.md wants three to eight minutes; the bot's luck varies (a shark
## chased far off, a boat in the way, a faint), and "Two sharks" takes it up
## to about 13 minutes, so this fails only a mission gone wrong.
const LONGEST_MISSION := 1200.0
## The whole chapter may take this long at most, and with every errand (the
## bot took 91 to 125 minutes on 2026-12-23, the fewest supermans the longest).
const LONGEST_CHAPTER := 2.5 * 3600.0
const LONGEST_EVERY := 8.0 * 3600.0
## At least; and this long for each story mission still to play (chapter 2
## has 30, chapter 1 14).
const LONGEST_PER_STORY := 9.0 * 60.0
## Where --snapshots saves the world before each story mission.
const SNAPSHOTS := "res://.cache/missions"

## The folder of this run's snapshots ("" without --snapshots).
var _snapshots := ""
## The step of this run (--dt).
var _dt := DT
## The story mission to start at (--from), "" for the start of the game.
var _from := ""


func _initialize() -> void:
    var pace := "typical"
    var seed_value := 1
    var choices := "seeded"
    var every := false
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--dt="):
            _dt = float(arg.trim_prefix("--dt="))
        if arg.begins_with("--pace="):
            pace = arg.trim_prefix("--pace=")
        elif arg.begins_with("--seed="):
            seed_value = int(arg.trim_prefix("--seed="))
        elif arg.begins_with("--choices="):
            choices = arg.trim_prefix("--choices=")
        elif arg == "--every":
            every = true
        elif arg == "--snapshots":
            _snapshots = "x"
        elif arg.begins_with("--from="):
            _from = arg.trim_prefix("--from=")
    if not choices in ["first", "second", "seeded"]:
        print("--choices must be first, second or seeded, not %s" % choices)
        quit(2)
        return
    if _snapshots != "":
        _snapshots = "%s/%s_%d_%s" % [SNAPSHOTS, pace, seed_value, choices]
        DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_snapshots))
    quit(0 if _play(pace, seed_value, choices, every) else 1)


## Save the world as it is now, before the next story mission.
static func snapshot(world: World, folder: String) -> void:
    var next := world.runner.next_story()
    if folder == "" or next == null:
        return
    var path := ProjectSettings.globalize_path("%s/%s.json" % [folder, next.id])
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_string(JSON.stringify(WorldSave.to_dict(world), "  "))


## Everything before the story mission `id` done (`--from`): the story
## missions before it and the missions of the chapters before, the flags of
## their choices as the bot answers them, their experience, and the
## reputation it needs.
static func _start_at(world: World, id: String, choices: String) -> bool:
    var runner := world.runner
    var from: Mission = null
    for one in runner.catalog:
        if one.id == id and one.story:
            from = one
    if from == null:
        return false
    for one in runner.catalog:
        if one.story and one.number < from.number or one.chapter < from.chapter:
            runner.done[one.id] = 1
            if one.story:
                world.experience.add(one.xp)
            for step in one.steps:
                if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
                    var option: ChoiceOption = (step as ChoiceStep).options[
                        1 if choices == "second" else 0
                    ]
                    if not runner.flags.has(option.flag):
                        runner.flags.append(option.flag)
    world.reputation.points = int(Reputation.STARTS[from.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    return true


# gdlint: disable=max-returns
func _play(pace: String, seed_value: int, choices: String, every: bool) -> bool:
    var missions := MissionRunner.load_catalog()
    var world := World.new(Regions.data(Regions.HOME), missions, seed_value)
    var bot := Bot.new(pace, choices, seed_value)
    bot.prefers_new = every
    world.begin()
    if _from != "" and not _start_at(world, _from, choices):
        print("--from must be a story mission, not %s" % _from)
        return false
    snapshot(world, _snapshots)
    var stories: Array[Mission] = missions.filter(func(m: Mission) -> bool: return m.story)
    print(
        (
            "Playing %d story missions%s, pace %s, seed %d, choices %s"
            % [stories.size(), " and every errand" if every else "", pace, seed_value, choices]
        )
    )
    var to_play := stories.filter(func(m: Mission) -> bool: return not world.runner.is_done(m.id))
    var longest := maxf(
        LONGEST_EVERY if every else LONGEST_CHAPTER, LONGEST_PER_STORY * to_play.size()
    )
    var report_at := 1800.0
    var started := 0.0
    var supermans_at_start := 0
    var current := ""
    var ok := true
    var started_wall := Time.get_ticks_msec()
    # What must hold after every step (dev/rules/invariants.gd).
    var invariants := Invariants.new()
    invariants.begin(world)
    var steps := 0
    while world.time < longest:
        bot.decide(world, _dt)
        world.step(_dt, bot.supermans, bot.bank, bot.holding)
        steps += 1
        var broken := invariants.failure(world, _dt, steps)
        if broken != "":
            print("  FAIL: %s: %s" % [current, broken])
            return false
        var story := world.runner.story
        if story != null and story.mission.id != current:
            current = story.mission.id
            started = world.time
            supermans_at_start = world.swimmer.supermans
        for event in world.take_events():
            match str(event["kind"]):
                "mission_done":
                    if bool(event["story"]):
                        var took := world.time - started
                        print(
                            (
                                (
                                    "  %-24s %5.0f s %3d supermans   level %2d,"
                                    + " reputation %2d (%s), game time %5.0f s"
                                )
                                % [
                                    str(event["title"]),
                                    took,
                                    world.swimmer.supermans - supermans_at_start,
                                    world.experience.level,
                                    world.reputation.step(),
                                    world.reputation.step_name(),
                                    world.time,
                                ]
                            )
                        )
                        if took > LONGEST_MISSION:
                            print("    FAIL: longer than %d s" % LONGEST_MISSION)
                            ok = false
                        current = ""
                        snapshot(world, _snapshots)
                    else:
                        print("    errand: %s" % event["title"])
                "bite":
                    print("    bitten at %.0f s" % world.time)
                "boat_hit":
                    print("    hit by a boat (%s) at %.0f s" % [event["boat"], world.time])
                "fed_by_pod":
                    print("    fed by the pod at %.0f s" % world.time)
                "rescued":
                    print("    rescued somebody at %.0f s" % world.time)
                "chose":
                    print("    chose %s (%s)" % [event["answer"], event["flag"]])
        # The journeys between the regions (Journey).
        var journey_to := Journey.due(world)
        if journey_to != "":
            world = Journey.travel(world, journey_to)
            world.take_events()
            print("    swam to %s at %.0f s" % [world.data.title, world.time])
        if world.runner.next_story() == null and (not every or _left(world).is_empty()):
            break
        if every and world.time >= report_at:
            report_at += 1800.0
            print(
                (
                    "  at %.0f min, still to do: %s; under way: %s"
                    % [world.time / 60.0, ", ".join(_left(world)), world.runner.objectives(world)]
                )
            )
        # Playing every errand, an errand may take as long as a story mission,
        # and half again.
        for run in world.runner.errands if every else []:
            if run.time > LONGEST_MISSION * 1.5:
                print("  FAIL: stuck in %s: %s" % [run.mission.id, world.runner.objectives(world)])
                return false
        if current != "" and world.time - started > LONGEST_MISSION * 1.5:
            print("  FAIL: stuck in %s: %s" % [current, world.runner.objectives(world)])
            return false
    var left := world.runner.next_story()
    if left != null:
        print(
            (
                "FAIL: not done: %s (needs reputation %d, has %d)"
                % [left.title, left.reputation, world.reputation.step()]
            )
        )
        return false
    if every and not _left(world).is_empty():
        print("FAIL: never done on this path: %s" % ", ".join(_left(world)))
        return false
    print(
        (
            (
                "Done in %.0f min of the game (%.1f s of the computer): %d supermans,"
                + " %d fish, %d sharks, %d rescues, level %d"
            )
            % [
                world.time / 60.0,
                (Time.get_ticks_msec() - started_wall) / 1000.0,
                world.swimmer.supermans,
                world.caught(""),
                int(world.counters.get("sharks", 0)),
                int(world.counters.get("rescues", 0)),
                world.experience.level,
            ]
        )
    )
    print("  the flags: %s" % ", ".join(world.runner.flags))
    return ok


# gdlint: enable=max-returns


## The missions open on this path (by the flags of the choices made) that are
## not done yet.
func _left(world: World) -> PackedStringArray:
    var result := PackedStringArray()
    for mission in world.runner.catalog:
        if not world.runner.is_done(mission.id) and world.runner.is_allowed(mission):
            result.append(mission.id)
    return result
