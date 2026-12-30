extends SceneTree

## Where the time of a headless bot run goes (CONTRIBUTING.md, "Testing in
## tiers"): the bot plays from a built world before a story mission for some
## minutes of the game, and this prints the computer's time per part of
## World.step (World.profiling) and of the bot, and how much faster than the
## game it ran.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/profile_step.gd -- \\
##     [--mission=<id>] [--seconds=300] [--dt=0.0667] [--pace=typical]

const Learnt := preload("res://dev/missions/learnt.gd")
const REGION := "res://data/regions/losinj/region.tres"


func _initialize() -> void:
    var id := "the_first_shark"
    var seconds := 300.0
    var dt := 1.0 / 15.0
    var pace := "typical"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--mission="):
            id = arg.trim_prefix("--mission=")
        elif arg.begins_with("--seconds="):
            seconds = float(arg.trim_prefix("--seconds="))
        elif arg.begins_with("--dt="):
            dt = float(arg.trim_prefix("--dt="))
        elif arg.begins_with("--pace="):
            pace = arg.trim_prefix("--pace=")
    var data: RegionData = load(REGION)
    var world := World.new(data, MissionRunner.load_catalog(), 1)
    for mission in world.runner.catalog:
        if mission.story and mission.id == id:
            for one in world.runner.catalog:
                if one.story and one.number < mission.number:
                    world.runner.done[one.id] = 1
                    world.experience.add(one.xp)
            Learnt.pick_all(world)
            world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    world.begin()
    var bot := Bot.new(pace, "first", 1)
    world.profiling = true
    Region.profiling = true
    var bot_usec := 0
    var events_usec := 0
    var frames := 0
    var started := Time.get_ticks_usec()
    while world.time < seconds:
        var at := Time.get_ticks_usec()
        bot.decide(world, dt)
        bot_usec += Time.get_ticks_usec() - at
        world.step(dt, bot.supermans, bot.bank, bot.holding)
        at = Time.get_ticks_usec()
        world.take_events()
        events_usec += Time.get_ticks_usec() - at
        frames += 1
    var total := Time.get_ticks_usec() - started
    var parts: Dictionary = world.profile.duplicate()
    parts["BOT (Bot.decide)"] = bot_usec
    parts["events"] = events_usec
    var names := parts.keys()
    names.sort_custom(func(a: String, b: String) -> bool: return parts[a] > parts[b])
    print(
        (
            (
                "%d frames of %.4f s, %.0f s of the game in %.1f s:"
                + " %.1fx the game's speed, %.0f us a frame"
            )
            % [
                frames,
                dt,
                world.time,
                total / 1.0e6,
                world.time / (total / 1.0e6),
                total / float(frames)
            ]
        )
    )
    for name: String in names:
        print(
            (
                "  %-22s %7.1f us a frame  %5.1f %%"
                % [name, parts[name] / float(frames), 100.0 * parts[name] / total]
            )
        )
    var near := 0
    for creature in world.creatures:
        if creature.position.distance_to(world.swimmer.position) < World.OUT_OF_SIGHT:
            near += 1
    var asked: Array[String] = []
    for question: String in Region.calls:
        asked.append("%s %.1f" % [question, Region.calls[question] / float(frames)])
    print(
        (
            "  %d creatures, %d within %d m; a frame asks: %s"
            % [world.creatures.size(), near, World.OUT_OF_SIGHT, ", ".join(asked)]
        )
    )
    print(
        (
            "  where Mira is at the end: %s, story %s, done %d missions"
            % [
                world.swimmer.position,
                world.runner.story.mission.id if world.runner.story else "-",
                world.runner.done.size()
            ]
        )
    )
    quit(0)
