extends SceneTree

## Play one story mission with the bot, headless, from the world as it was
## just before the mission became the next (CONTRIBUTING.md, "Testing in
## tiers"): a change to one mission is checked in minutes, not by playing the
## whole chapter. Prints how long the bot took until the mission was offered
## and from the offer to its end, and how many supermans that took; fails when
## it is not done in time.
##
## The world comes from a snapshot of play_missions.gd --snapshots
## (.cache/missions/<pace>_<seed>_<choices>/<id>.json); without one it is
## built: every story mission before it done, the reputation it needs and the
## experience the story missions before it give.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/play_mission.gd -- \\
##     --mission=<id> [--pace=few|typical|many] [--seed=N] [--choices=first|second]
##     [--runs=N] [--built] [--snapshot-seed=N] [--dt=0.1]
## `--runs=N` plays it N times, with the seeds N, N+1, ... (from the same
## snapshot), to see how much the bot's luck varies; `--built` ignores the
## snapshot. The snapshot is that of the playthrough with seed 1, whatever
## `--seed`; `--snapshot-seed=N` takes another's.

const REGION := "res://data/regions/losinj/region.tres"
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
    var catalog := MissionRunner.load_catalog()
    var mission: Mission = null
    for one in catalog:
        if one.id == id and one.story:
            mission = one
    if mission == null:
        var ids: Array[String] = []
        for one in catalog:
            if one.story:
                ids.append(one.id)
        print("--mission must be a story mission: %s" % ", ".join(ids))
        quit(2)
        return
    var path := "res://.cache/missions/%s_%d_%s/%s.json" % [pace, snapshot_seed, choices, id]
    var saved: Variant = null
    if not built and FileAccess.file_exists(path):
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
    var data: RegionData = load(REGION)
    var world := World.new(data, MissionRunner.load_catalog(), seed_value)
    if saved is Dictionary:
        world.from_dict(saved)
    else:
        _build(world, mission)
    world.begin()
    if world.runner.next_story() == null or world.runner.next_story().id != mission.id:
        print("  FAIL: the next story mission is not %s" % mission.id)
        return false
    var bot := Bot.new(pace, choices, seed_value)
    var offered := -1.0
    var supermans := 0
    while true:
        bot.decide(world, _dt)
        world.step(_dt, bot.supermans, bot.bank, bot.holding)
        world.take_events()
        var story := world.runner.story
        if offered < 0.0 and story != null and story.mission.id == mission.id:
            offered = world.time
            supermans = world.swimmer.supermans
        if world.runner.is_done(mission.id):
            break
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


## Without a snapshot: every story mission before this one done, the
## reputation it needs, and the experience of the story missions before.
func _build(world: World, mission: Mission) -> void:
    for one in world.runner.catalog:
        if one.story and one.number < mission.number:
            world.runner.done[one.id] = 1
            world.experience.add(one.xp)
    world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
