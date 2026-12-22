extends SceneTree

## Play every story mission with a bot, headless and faster than real time,
## from the start of the game to the last mission (DESIGN.md, section 16): the
## bot takes errands and roams in between, as a player would. Prints, for each
## mission, how long it took and how many supermans it needed, and fails when
## a mission cannot be finished or takes far too long.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/play_missions.gd -- \\
##     [--pace=few|typical|many] [--seed=N]

const REGION := "res://data/regions/losinj/region.tres"
const DT := 1.0 / 15.0
## A story mission, from its offer to its end, may take this long at most (seconds of the game).
const LONGEST_MISSION := 900.0
## The whole chapter may take this long at most.
const LONGEST_CHAPTER := 3.0 * 3600.0


func _initialize() -> void:
    var pace := "typical"
    var seed_value := 1
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--pace="):
            pace = arg.trim_prefix("--pace=")
        elif arg.begins_with("--seed="):
            seed_value = int(arg.trim_prefix("--seed="))
    quit(0 if _play(pace, seed_value) else 1)


func _play(pace: String, seed_value: int) -> bool:
    var data: RegionData = load(REGION)
    var missions := MissionRunner.load_catalog()
    var world := World.new(data, missions, seed_value)
    var bot := Bot.new(pace)
    world.begin()
    var stories: Array[Mission] = missions.filter(func(m: Mission) -> bool: return m.story)
    print("Playing %d story missions, pace %s, seed %d" % [stories.size(), pace, seed_value])
    var started := 0.0
    var supermans_at_start := 0
    var current := ""
    var ok := true
    var started_wall := Time.get_ticks_msec()
    while world.time < LONGEST_CHAPTER:
        bot.decide(world, DT)
        world.step(DT, bot.supermans, bot.bank, bot.holding)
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
        if world.runner.next_story() == null:
            break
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
    return ok
