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
## With `--from=<id>`, it starts at that story mission, as if every story
## mission before it, and every mission of the chapters before, were done
## (BuiltWorld; for the first mission of a chapter: to play one chapter).
## With `--part=<k>/<n>`, it plays the k-th (from 0) of n equal parts of the
## story: from such a built world until the first mission of the next part is
## taken. The parts are independent, so precommit.py plays them side by side,
## and a failure in one does not hide what comes after it. What a part does not
## see is what builds up over a whole story (the experience and the points of
## the errands of the parts before; a leak slower than a part is long).
## `--setup-only [--parts=<n>]` builds the first world of every part on both
## paths and checks that it offers its mission, without playing.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/play_missions.gd -- \\
##     [--pace=few|typical|many] [--seed=N] [--choices=first|second|seeded] [--every]
##     [--snapshots] [--from=<id>] [--part=<k>/<n>]

## The step of the game (seconds), 1/15 as in the game. `--dt=` changes it,
## for trials only: 0.1 was 1.5 times faster but not shown to keep the
## results (CONTRIBUTING.md, "Where the time of a run goes").
const DT := 1.0 / 15.0
const Invariants := preload("res://dev/rules/invariants.gd")
const MiraPace := preload("res://dev/missions/mira_pace.gd")
const BuiltWorld := preload("res://dev/missions/built_world.gd")
## A story mission, from its offer to its end, may take this long at most (seconds of the game):
## DESIGN.md wants three to eight minutes; the bot's luck varies (a shark
## chased far off, a boat in the way, a faint), and "Two sharks" takes it up
## to about 13 minutes, so this fails only a mission gone wrong. For the
## typical bot: one that swims slower (few strokes: 37 % of the top speed for
## 51 %) gets longer in proportion (MiraPace.slower), as do the runs below.
const LONGEST_MISSION := 1200.0
## The whole chapter may take this long at most, and with every errand (the
## bot took 91 to 125 minutes on 2026-12-23, the fewest supermans the longest).
const LONGEST_CHAPTER := 3.5 * 3600.0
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
## The part of the story to play (--part): this one (from 0) of so many.
var _part := 0
var _parts := 1


func _initialize() -> void:
    var pace := "typical"
    var seed_value := 1
    var choices := "seeded"
    var every := false
    var setup_only := false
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
        elif arg.begins_with("--part="):
            var numbers := arg.trim_prefix("--part=").split("/")
            _part = int(numbers[0])
            _parts = maxi(1, int(numbers[1]) if numbers.size() > 1 else 1)
        elif arg.begins_with("--parts="):
            _parts = maxi(1, int(arg.trim_prefix("--parts=")))
        elif arg == "--setup-only":
            setup_only = true
    if setup_only:
        quit(0 if _check_parts(_parts) else 1)
        return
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


## The story missions of part `k` of `parts` (from 0), as numbers: from the
## first to the one before the second (which is only begun). As many in each.
static func bounds(stories: Array[Mission], k: int, parts: int) -> Vector2i:
    @warning_ignore("integer_division")
    var first := k * stories.size() / parts
    @warning_ignore("integer_division")
    var after := (k + 1) * stories.size() / parts
    return Vector2i(
        stories[first].number,
        stories[after].number if after < stories.size() else stories[-1].number + 1
    )


## The world a run begins in: the start of the game, or (`--from`, a part)
## just before the first story mission from number `first` on that the choices
## of this path leave open. Null when there is none.
static func world_from(
    missions: Array[Mission], first: int, choices: String, seed_value: int
) -> World:
    if first <= 1:
        var world := World.new(Regions.data(Regions.HOME), missions, seed_value)
        world.begin()
        return world
    for one in missions:
        if one.story and one.number >= first:
            var world := BuiltWorld.make(one, choices, seed_value)
            if world.runner.is_allowed(one):
                return world
    return null


## `--setup-only`: every part of every path begins in a world that offers its
## first story mission at once (nothing is simulated).
func _check_parts(parts: int) -> bool:
    Region.reuse = true
    var missions := MissionRunner.load_catalog()
    var stories: Array[Mission] = missions.filter(func(m: Mission) -> bool: return m.story)
    var ok := true
    for choices: String in ["first", "second"]:
        for k in parts:
            var of := bounds(stories, k, parts)
            var world := world_from(missions, of.x, choices, 1)
            var next: Mission = world.runner.next_story() if world != null else null
            var shut := "there is no story mission left"
            if next != null:
                shut = BuiltWorld.why_shut(world, next)
                if shut == "" and not world.characters.has(next.giver):
                    shut = "its giver %s is not in %s" % [next.giver, world.data.id]
                if shut == "" and world.reputation.step() < next.reputation:
                    shut = "the reputation is too low"
            ok = ok and shut == ""
            print(
                (
                    "%s part %d/%d, choices %s: story missions %d to %d, begins with %s in %s%s"
                    % [
                        "PASS" if shut == "" else "FAIL",
                        k,
                        parts,
                        choices,
                        of.x,
                        of.y - 1,
                        next.id if next != null else "-",
                        world.data.id if world != null else "-",
                        ": " + shut if shut != "" else ""
                    ]
                )
            )
    return ok


# gdlint: disable=max-returns
func _play(pace: String, seed_value: int, choices: String, every: bool) -> bool:
    var missions := MissionRunner.load_catalog()
    var stories: Array[Mission] = missions.filter(func(m: Mission) -> bool: return m.story)
    # The numbers of the story missions to play: from the first to before the last.
    var of := bounds(stories, _part, _parts)
    if _from != "":
        var from := stories.filter(func(m: Mission) -> bool: return m.id == _from)
        if from.is_empty():
            print("--from must be a story mission, not %s" % _from)
            return false
        of.x = (from[0] as Mission).number
    var world := world_from(missions, of.x, choices, seed_value)
    if world == null:
        print("FAIL: no story mission from number %d on is open on this path" % of.x)
        return false
    var bot := Bot.new(pace, choices, seed_value)
    bot.prefers_new = every
    snapshot(world, _snapshots)
    var to_play := stories.filter(
        func(m: Mission) -> bool: return m.number < of.y and not world.runner.is_done(m.id)
    )
    print(
        (
            "Playing %d story missions (%d to %d)%s, pace %s, seed %d, choices %s"
            % [
                to_play.size(),
                of.x,
                of.y - 1,
                " and every errand" if every else "",
                pace,
                seed_value,
                choices
            ]
        )
    )
    var slower := MiraPace.slower(pace)
    var longest_mission := LONGEST_MISSION * slower
    var longest := (
        slower
        * maxf(LONGEST_EVERY if every else LONGEST_CHAPTER, LONGEST_PER_STORY * to_play.size())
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
                        if took > longest_mission:
                            print("    FAIL: longer than %d s" % longest_mission)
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
        # A part ends once the first story mission of the next part is taken:
        # the errands and the way up to it belong to this one.
        if world.runner.story != null and world.runner.story.mission.number >= of.y:
            print("  the next part begins: %s" % world.runner.story.mission.id)
            return _report(world, started_wall, ok)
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
            if run.time > longest_mission * 1.5:
                print("  FAIL: stuck in %s: %s" % [run.mission.id, world.runner.objectives(world)])
                _tell_where(world)
                return false
        if current != "" and world.time - started > longest_mission * 1.5:
            print("  FAIL: stuck in %s: %s" % [current, world.runner.objectives(world)])
            _tell_where(world)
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
    return _report(world, started_wall, ok)


# gdlint: enable=max-returns


## Where everybody of the missions under way is, when a run is stuck: without
## it the cause could only be guessed.
func _tell_where(world: World) -> void:
    print(
        (
            "    at %.0f s: Mira at %s, speed %.2f, phase %d, food %.2f, carrying '%s', arrow to %s"
            % [
                world.time,
                world.swimmer.position,
                world.swimmer.speed,
                world.phase,
                world.hunger.full,
                world.carrying,
                world.target()
            ]
        )
    )
    print(
        (
            "    in a cave: %s, talking: %s, tag: %s, a castaway: %s"
            % [
                world.caves.inside != null,
                world.conversation != null,
                world.tag.running,
                world.boats.castaway != null
            ]
        )
    )
    for run in world.runner.runs():
        var step := run.current()
        if step == null:
            continue
        print("    %s, step %d for %.0f s" % [run.mission.id, run.index, run.time])
        for id in step.moves():
            if world.characters.has(id):
                _tell_creature(id, world.character(id))
    for creature in world.creatures:
        if creature.has_meta("follows_mira"):
            _tell_creature("follows her: " + creature.name, creature)


func _tell_creature(who: String, creature: Creature) -> void:
    print(
        (
            "      %s at %s, mode %d, speed %.1f of %.1f, waiting %s, target %s, goal %s"
            % [
                who,
                creature.position,
                creature.mode,
                creature.speed,
                creature.top,
                creature.waiting,
                creature.target,
                creature.goal
            ]
        )
    )


## The missions open on this path (by the flags of the choices made) that are
## not done yet.
func _left(world: World) -> PackedStringArray:
    var result := PackedStringArray()
    for mission in world.runner.catalog:
        if not world.runner.is_done(mission.id) and world.runner.is_allowed(mission):
            result.append(mission.id)
    return result


## The sums at the end of a run; returns `ok`.
func _report(world: World, started_wall: int, ok: bool) -> bool:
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
