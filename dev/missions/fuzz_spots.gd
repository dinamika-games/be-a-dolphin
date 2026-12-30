extends SceneTree

## Directed fuzzing of the risky spots of the missions (CONTRIBUTING.md,
## "Testing in tiers"): instead of playing a whole mission, the bot plays only
## the risky part of one step, for a minute or two, from a few starting
## points: the herd through one narrow passage, the calves led past one cape,
## the bot into one cave's mouth. It checks what the static checker cannot
## (dev/missions/check_missions.gd): how the bot and the companions behave.
##
## The spots come from the checker (`--spots=`): the legs tighter than who
## swims them needs, the legs only through water narrower than the bot's
## ways, and every entry into a cave. For each spot the world is built in
## the step's region (the missions before done, the reputation, the flags of
## the path), the mission is taken and put at that step, and Mira, with who
## she leads, herds or tows, is placed on the way some way before the spot.
## The step is brought to the leg of the spot by its own rules: Mira starts
## where the step began and is moved to wherever the step sends her (a group
## to call, a companion to fetch) until it sends her along the leg; nothing
## writes the step's state. A setup the game would not make fails at once
## ("FAIL setup"), before any simulating; `--setup-only` checks only that,
## for every spot, in seconds.
## A start passes when all of them are past the spot, by the way by water to
## the end of the leg (or the step is done), within the time. It stops early
## when they make no progress for 20 s ("FAIL stuck"), or the step sends Mira
## elsewhere for 8 s (a companion left behind), with where it points. A cave
## passes when the step is done (Mira found what the cave holds), and a leap
## within a few metres of its mouth is reported.
##
## Run:
##   $GODOT --headless --path . --script dev/missions/check_missions.gd -- \\
##     --spots=.cache/missions/spots.json
##   $GODOT --headless --path . --script dev/missions/fuzz_spots.gd -- \\
##     [--spots=.cache/missions/spots.json] [--mission=<id>[,<id>]] [--kind=<kind>[,<kind>]]
##     [--starts=3] [--seconds=90] [--seed=1] [--shard=<k>/<n>] [--setup-only] [--trace]
## `--shard=k/n` fuzzes only every n-th spot from the k-th (0-based), so that
## n processes share the spots (precommit.py runs them so). Fails (exit 1)
## when a start of a spot does not pass.

const DT := 1.0 / 15.0
const SPOTS := "res://.cache/missions/spots.json"
## Mira starts this far before the spot along the way, and has passed it this
## far after it (or at the end of the way, if nearer).
const BEFORE := 100.0
const AFTER := 60.0
## Who is within this of the point after the spot has passed.
const PASSED := 30.0
## The starts lie side by side across the way, this far apart.
const ACROSS := 6.0
## Before a cave: this far out, at these angles from the way out of its mouth.
const CAVE_OUT := 120.0
const CAVE_ANGLES := [0.0, -50.0, 50.0, -25.0, 25.0]
const CAVE_SECONDS := 150.0
## The step sends Mira to the end of the leg when it points this near it.
const ON_LEG := 40.0
## Setting up a leg moves Mira to where the step sends her at most this often.
const WARPS := 12
## A start stops when the last of them has come no nearer the end of the leg
## for this long, or the step has pointed elsewhere for this long (seconds).
const NO_PROGRESS := 20.0
const OFF_LEG := 8.0
## A herded shoal gets this many times the time of the others.
const HERD_TIME := 1.7
## A leap this near the mouth of a cave is reported (a stroke too fast, which
## carries her over the mouth instead of into it).
const LEAP_NEAR := 12.0
## Mira is under way at the start, at this share of her full speed (her `boost`
## too: the speed she heads to, which builds up only slowly from rest).
const UNDER_WAY := 0.3

const HerdWalk := preload("res://dev/missions/herd_walk.gd")
const Records := preload("res://dev/missions/walk_records.gd")
const Invariants := preload("res://dev/rules/invariants.gd")
const Learnt := preload("res://dev/missions/learnt.gd")

var _trace := false


func _initialize() -> void:
    var path := SPOTS
    var only := PackedStringArray()
    var kinds := PackedStringArray()
    var starts := 3
    var seconds := 90.0
    var seed_value := 1
    var shard := 0
    var shards := 1
    var setup_only := false
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--spots="):
            path = arg.trim_prefix("--spots=")
        elif arg.begins_with("--mission="):
            only = arg.trim_prefix("--mission=").split(",")
        elif arg.begins_with("--kind="):
            kinds = arg.trim_prefix("--kind=").split(",")
        elif arg.begins_with("--starts="):
            starts = maxi(1, int(arg.trim_prefix("--starts=")))
        elif arg.begins_with("--seconds="):
            seconds = float(arg.trim_prefix("--seconds="))
        elif arg.begins_with("--seed="):
            seed_value = int(arg.trim_prefix("--seed="))
        elif arg.begins_with("--shard="):
            var parts := arg.trim_prefix("--shard=").split("/")
            shard = int(parts[0])
            shards = maxi(1, int(parts[1]) if parts.size() > 1 else 1)
        elif arg == "--trace":
            _trace = true
        elif arg == "--setup-only":
            setup_only = true
    if not FileAccess.file_exists(path):
        print(
            "No spots at %s: run dev/missions/check_missions.gd -- --spots=%s first" % [path, path]
        )
        quit(2)
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    var spots: Array = parsed if parsed is Array else []
    var catalog := MissionRunner.load_catalog()
    var started := Time.get_ticks_msec()
    var failed := 0
    var tried := 0
    for n in spots.size():
        if n % shards != shard:
            continue
        var spot := Records.Spot.from_json(spots[n])
        if not only.is_empty() and not only.has(spot.mission):
            continue
        if not kinds.is_empty() and not kinds.has(spot.kind):
            continue
        tried += 1
        var results: Array[String] = []
        var spot_ok := true
        for k in 1 if setup_only else starts:
            var result := _try(catalog, spot, k, seconds, seed_value + k, setup_only)
            results.append(result)
            spot_ok = spot_ok and result.begins_with("pass")
        if not spot_ok:
            failed += 1
        print(
            (
                "%s %-28s step %d %-16s at (%.0f, %.0f): %s"
                % [
                    "PASS" if spot_ok else "FAIL",
                    spot.mission,
                    spot.step,
                    spot.kind,
                    spot.at.x,
                    spot.at.y,
                    "; ".join(results)
                ]
            )
        )
    print(
        (
            "\n%d spots, %d failed, in %.0f s"
            % [tried, failed, (Time.get_ticks_msec() - started) / 1000.0]
        )
    )
    quit(1 if failed > 0 else 0)


# gdlint: disable=max-returns


## One start at one spot: "pass in N s", or "FAIL ..." with where it stuck.
func _try(
    catalog: Array[Mission],
    spot: Records.Spot,
    k: int,
    seconds: float,
    seed_value: int,
    setup_only: bool = false
) -> String:
    var mission: Mission = null
    for one in catalog:
        if one.id == spot.mission:
            mission = one
    if mission == null:
        return "FAIL: no mission %s" % spot.mission
    var region_id := spot.region
    var world := World.new(Regions.data(region_id), catalog, seed_value)
    var pick := spot.pick
    _prepare(world, mission, pick)
    world.runner.accept(mission, world)
    var run: MissionRun = null
    for one in world.runner.runs():
        if one.mission == mission:
            run = one
    if run == null:
        return "FAIL: the mission could not be taken"
    run.steps = _steps_of(mission, pick)
    var index := spot.step
    if index >= run.steps.size():
        return "FAIL: no step %d" % index
    world.runner.restart_at(run, index, world)
    if run.state.is_away():
        return "FAIL: step %d is not played in %s" % [index, region_id]
    var bot := Bot.new("typical", "first", seed_value)
    if setup_only:
        return "pass (set up)" if spot.is_cave() else _check_setup(world, run, index, spot)
    if spot.is_cave():
        return _try_cave(world, bot, run, index, spot, k)
    return _try_passage(world, bot, run, index, spot, k, seconds)


## Every story mission before done (and every mission of the chapters
## before), for an errand every other mission; the flags of the path, the
## reputation the mission needs, the experience of the story before (and its
## steps picked: Learnt).
func _prepare(world: World, mission: Mission, pick: int) -> void:
    var runner := world.runner
    for one in runner.catalog:
        var before := (
            one.story and one.number < mission.number or one.chapter < mission.chapter
            if mission.story
            else one != mission
        )
        if not before:
            continue
        runner.done[one.id] = 1
        if one.again_after > 0.0:
            runner.resting[one.id] = 1.0e9
        if one.story:
            world.experience.add(one.xp)
        for step in one.steps:
            if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
                var option: ChoiceOption = (step as ChoiceStep).options[pick]
                if not runner.flags.has(option.flag):
                    runner.flags.append(option.flag)
    Learnt.pick_all(world)
    world.reputation.points = int(Reputation.STARTS[mission.reputation - 1])
    world.update_reputation_ceiling()
    world.reputation.hold_floor()
    if mission.pod != "" and mission.pod != "all":
        world.pods.points[mission.pod] = int(Pods.STARTS[mission.standing - 1])


## The steps of the mission with the answer `pick` to every choice spliced
## in after it (as ChoiceStep.finish does, and check_missions.gd counts).
func _steps_of(mission: Mission, pick: int) -> Array[MissionStep]:
    var steps: Array[MissionStep] = mission.steps.duplicate()
    var k := 0
    while k < steps.size():
        var step := steps[k]
        if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
            var spliced := (step as ChoiceStep).options[pick].steps
            for j in spliced.size():
                steps.insert(k + 1 + j, spliced[j])
        k += 1
    return steps


## Through a narrow passage: the step is brought to the leg of the spot by its
## own rules (_reach_leg), Mira and who swims with her are set some way
## before the spot, and all must be past it in time. A setup the game would
## not make fails at once; a start that makes no progress, or whose step
## points elsewhere for long, stops early with where it points.
func _try_passage(
    world: World, bot: Bot, run: MissionRun, index: int, spot: Records.Spot, k: int, seconds: float
) -> String:
    var way := spot.way
    var end := way[way.size() - 1]
    var step := run.steps[index]
    var setup := _reach_leg(world, run, index, step, spot, end)
    if setup != "":
        return "FAIL setup: " + setup
    if step is HerdStep:
        # (A shoal is herded at Shoal.HERD_SPEED, zig-zagging: slow.)
        seconds *= HERD_TIME
    var at := spot.at
    var along := _along(way, at)
    var start := _point_at(way, maxf(0.0, along - BEFORE))
    var goal := _point_at(way, along + AFTER)
    var ahead := _point_at(way, maxf(0.0, along - BEFORE) + 10.0)
    var direction := (ahead - start).normalized()
    if direction == Vector2.ZERO:
        direction = (goal - start).normalized()
    var across := Vector2(-direction.y, direction.x)
    # (0, then to either side: +6, -6, +12, ...)
    var offset := ACROSS * ceili(k / 2.0) * (1.0 if k % 2 == 1 else -1.0)
    start = world.region.to_sea(start + across * offset, 4.0)
    var movers := _place_movers(world, step, run, start, direction)
    # Where the step sends Mira must still be the end of the leg (point 1 of
    # CONTRIBUTING.md, "Directed fuzzing": checked before simulating).
    var heading := _heading(world, run, step)
    if heading.distance_to(end) > ON_LEG:
        return (
            "FAIL setup: set before the spot, the step sends Mira to %s, not to %s"
            % [_fmt(heading), _fmt(end)]
        )
    # Herding, only the shoal must get on: Mira swims past it and round behind
    # it again, and pushes it back a little meanwhile, so that the last of
    # them comes no nearer for a while in a herd that goes well. The shoal
    # sticks by the measure of the static herd (herd_walk.gd); the time for
    # the whole start stays the same.
    var herding := step is HerdStep
    var headway := HerdWalk.HEADWAY if herding else 3.0
    var no_progress := HerdWalk.STUCK_S if herding else NO_PROGRESS
    # Past the spot: by the way by water to the end of the leg, no farther
    # from it than the point AFTER beyond the spot (whichever way they took).
    var left_at_goal := world.region.way_length(goal, end) + PASSED
    var swimmer := world.swimmer
    var time := 0.0
    var next_check := 0.0
    var best := INF
    var best_at := 0.0
    var off_since := -1.0
    # What must hold after every step (dev/rules/invariants.gd).
    var invariants := Invariants.new()
    invariants.begin(world)
    while time < seconds:
        world.hunger.full = 1.0
        bot.decide(world, DT)
        world.step(DT, bot.supermans, bot.bank, bot.holding)
        time += DT
        var broken := invariants.failure(world, DT, roundi(time / DT))
        if broken != "":
            return "FAIL: " + broken
        if run.index != index or run.is_done():
            return "pass in %.0f s (step done)" % time
        if time < next_check:
            continue
        next_check += 1.0
        var all_past := true
        var behind := 0.0
        for mover: Callable in movers:
            var there: Vector2 = mover.call()
            var left := world.region.way_length(there, end)
            # (The shoal is the last of the movers.)
            behind = left if herding else maxf(behind, left)
            if there.distance_to(goal) > PASSED and left > left_at_goal:
                all_past = false
        if all_past:
            return "pass in %.0f s" % time
        # No progress of the last of them for long: stuck.
        if behind < best - headway:
            best = behind
            best_at = time
        elif time - best_at > no_progress:
            return (
                "FAIL stuck: no progress for %.0f s at %.0f s; Mira at %s, the others at %s"
                % [no_progress, time, _fmt(swimmer.position), _where_all(movers)]
            )
        # The step points elsewhere for long (a companion left behind, a
        # group not called): that is the failure, not the time.
        heading = _heading(world, run, step)
        if heading.distance_to(end) > ON_LEG and _another_group(run, step, heading):
            # (The pod is called nearest first, as Mira swims: the order may change.)
            return (
                "pass at %.0f s (the step turned to another group, at %s)" % [time, _fmt(heading)]
            )
        if heading.distance_to(end) > ON_LEG:
            if off_since < 0.0:
                off_since = time
            elif time - off_since > OFF_LEG:
                return (
                    (
                        "FAIL at %.0f s: the step has sent Mira to %s for %.0f s, not on to %s;"
                        + " Mira at %s, the others at %s"
                    )
                    % [
                        time,
                        _fmt(heading),
                        OFF_LEG,
                        _fmt(end),
                        _fmt(swimmer.position),
                        _where_all(movers)
                    ]
                )
        else:
            off_since = -1.0
        if _trace and int(time) % 10 == 0:
            print(
                (
                    "    %3.0f s Mira at %s, the step sends her to %s, the others at %s"
                    % [time, _fmt(swimmer.position), _fmt(heading), _where_all(movers)]
                )
            )
    return (
        "FAIL after %.0f s: Mira at %s, the others at %s, goal %s"
        % [seconds, _fmt(swimmer.position), _where_all(movers), _fmt(goal)]
    )


# gdlint: enable=max-returns


## Whether the step (a gather) sends Mira to a group it has not called yet.
func _another_group(run: MissionRun, step: MissionStep, heading: Vector2) -> bool:
    if not step is GatherStep:
        return false
    var gather := run.state as GatherStep.State
    if gather == null:
        return false
    for g in gather.groups.size():
        var first: Creature = gather.groups[g][0]
        if not gather.called.has(g) and first.position.distance_to(heading) < 5.0:
            return true
    return false


## Where the step itself sends Mira on its leg: the arrow (World.target),
## which the bot follows; for a follow, where the leader is going; for a
## herd, where the shoal must go.
func _heading(world: World, _run: MissionRun, step: MissionStep) -> Vector2:
    if step is FollowStep:
        return world.character((step as FollowStep).leader).goal
    if step is HerdStep:
        return world.region.place((step as HerdStep).to)
    var target := world.runner.target(world)
    return target if target != Vector2.INF else world.swimmer.position


## Brings the step to the leg that ends at `end` by its own rules, never by
## writing its state: Mira starts where the step began (`step_at`), and while
## the step sends her elsewhere, she is moved there and the world steps a
## second (a group is called, the companions come, the one in the water holds
## on, the leader goes on along its route). Who follows her comes along.
## Returns "" when the step sends her to the end of the leg, else why not.
func _reach_leg(
    world: World, run: MissionRun, index: int, step: MissionStep, spot: Records.Spot, end: Vector2
) -> String:
    var swimmer := world.swimmer
    if spot.step_at != Vector2.INF:
        swimmer.position = world.region.to_sea(spot.step_at, 3.0)
    var visited: Array[String] = []
    var invariants := Invariants.new()
    invariants.begin(world)
    for attempt in WARPS:
        var heading := _heading(world, run, step)
        if heading.distance_to(end) < ON_LEG:
            return ""
        visited.append(_fmt(heading))
        var to := heading
        if step is FollowStep:
            # The leader is put where it is going, so that it goes on.
            var leader := world.character((step as FollowStep).leader)
            leader.position = world.region.to_sea(leader.goal, 3.0)
            to = leader.position
        swimmer.position = world.region.to_sea(to, 3.0)
        _bring_followers(world, swimmer.position)
        invariants.placed(world)
        for frame in 15:
            world.step(DT, 0, 0.0, false)
            var broken := invariants.failure(world, DT, attempt * 15 + frame)
            if broken != "":
                return "FAIL: " + broken
        if run.index != index or run.is_done():
            return (
                "the step ended before its leg to %s (sent to %s)" % [_fmt(end), ", ".join(visited)]
            )
    return "the step never sends Mira to %s; it sent her to %s" % [_fmt(end), ", ".join(visited)]


## Who follows Mira (World.follow_mira) is put just behind her.
func _bring_followers(world: World, at: Vector2) -> void:
    var k := 0
    for creature in world.creatures:
        if creature.present and creature.has_meta("follows_mira"):
            k += 1
            creature.position = world.region.to_sea(
                at + Vector2.from_angle(k * 2.4) * (6.0 + k), 3.0
            )


## Who must pass the spot (Mira always), set by her as they are when the
## step is on this leg: who follows her just behind, the leader just ahead,
## the shoal ahead. Their state is the step's own (_reach_leg); only where
## they are is set. Returns a Callable per mover, for where they are.
func _place_movers(
    world: World, step: MissionStep, run: MissionRun, start: Vector2, direction: Vector2
) -> Array[Callable]:
    var swimmer := world.swimmer
    swimmer.position = start
    swimmer.heading = atan2(direction.x, direction.y)
    swimmer.speed = UNDER_WAY
    swimmer.boost = UNDER_WAY
    var movers: Array[Callable] = [func() -> Vector2: return swimmer.position]
    var k := 0
    for creature in world.creatures:
        if creature.present and creature.has_meta("follows_mira"):
            k += 1
            creature.position = world.region.to_sea(
                start - direction * (6.0 + 4.0 * k) + Vector2(-direction.y, direction.x) * 2.0, 3.0
            )
            var who := creature
            movers.append(func() -> Vector2: return who.position)
    if step is FollowStep:
        var leader := world.character((step as FollowStep).leader)
        leader.position = world.region.to_sea(start + direction * 10.0, 3.0)
        movers.append(func() -> Vector2: return leader.position)
    elif step is HerdStep:
        var shoal := (run.state as HerdStep.State).shoal
        var to := world.region.to_sea(start + direction * 20.0, 4.0)
        var shift := to - shoal.anchor
        shoal.anchor = to
        for one in shoal.fish:
            one.position += shift
            one.anchor = to
        movers.append(func() -> Vector2: return shoal.anchor)
    return movers


## The harness itself, without simulating (`--setup-only`): each spot is set
## up, and what the game then says is checked: where the step sends Mira, and
## that who should follow her does.
func _check_setup(world: World, run: MissionRun, index: int, spot: Records.Spot) -> String:
    var way := spot.way
    var end := way[way.size() - 1]
    var step := run.steps[index]
    var setup := _reach_leg(world, run, index, step, spot, end)
    if setup != "":
        return "FAIL setup: " + setup
    var wanted: Array[String] = []
    if step is GuideStep:
        wanted.assign((step as GuideStep).companions)
    for id in wanted:
        if not world.character(id).has_meta("follows_mira"):
            return "FAIL setup: %s does not follow Mira on the leg" % id
    if step is RescueStep:
        var person := (run.state as RescueStep.State).person
        if person == null or not person.has_meta("follows_mira"):
            return "FAIL setup: nobody holds on to Mira on the leg"
    if step is HerdStep and (run.state as HerdStep.State).shoal == null:
        return "FAIL setup: no shoal to herd"
    return "pass (set up)"


func _fmt(point: Vector2) -> String:
    return "(%.0f, %.0f)" % [point.x, point.y]


## Into a cave from out at sea: the step must be done in time.
func _try_cave(
    world: World, bot: Bot, run: MissionRun, index: int, spot: Records.Spot, k: int
) -> String:
    var mouth := spot.at
    var out := spot.out
    var angle := deg_to_rad(float(CAVE_ANGLES[k % CAVE_ANGLES.size()]))
    var start := world.region.to_sea(mouth + out.rotated(angle) * CAVE_OUT, 6.0)
    # A start must be out before the mouth by water, not pushed to sea on the
    # far side of the land: nearer, and straighter out, until it is.
    var tries := 0
    while world.region.way_length(start, mouth) > CAVE_OUT * 1.6 and tries < 6:
        tries += 1
        angle *= 0.5
        start = world.region.to_sea(
            mouth + out.rotated(angle) * CAVE_OUT * (1.0 - tries * 0.1), 6.0
        )
    if world.region.way_length(start, mouth) > CAVE_OUT * 1.6:
        return "FAIL setup: no start out before the mouth by water (%s)" % _fmt(start)
    var swimmer := world.swimmer
    swimmer.position = start
    var toward := (mouth - start).normalized()
    swimmer.heading = atan2(toward.x, toward.y)
    swimmer.speed = UNDER_WAY
    swimmer.boost = UNDER_WAY
    var time := 0.0
    var entered := -1.0
    var leaps_near := 0
    var was_leaping := false
    var invariants := Invariants.new()
    invariants.begin(world)
    while time < CAVE_SECONDS:
        world.hunger.full = 1.0
        bot.decide(world, DT)
        world.step(DT, bot.supermans, bot.bank, bot.holding)
        time += DT
        var broken := invariants.failure(world, DT, roundi(time / DT))
        if broken != "":
            return "FAIL: " + broken
        if world.caves.inside != null and entered < 0.0:
            entered = time
        var leaping := swimmer.is_leaping()
        if leaping and not was_leaping and swimmer.position.distance_to(mouth) < LEAP_NEAR:
            leaps_near += 1
        was_leaping = leaping
        if run.index != index or run.is_done():
            var leaps := ", %d leaps at the mouth" % leaps_near if leaps_near > 0 else ""
            return "pass in %.0f s (in at %.0f s%s)" % [time, entered, leaps]
    return (
        "FAIL after %.0f s: %s, Mira at (%.0f, %.0f), %d leaps at the mouth; sent to %s"
        % [
            CAVE_SECONDS,
            "in the cave since %.0f s" % entered if entered >= 0.0 else "never in",
            swimmer.position.x,
            swimmer.position.y,
            leaps_near,
            _fmt(_heading(world, run, run.steps[index]))
        ]
    )


## How far along the way the point of it nearest `point` lies.
func _along(way: PackedVector2Array, point: Vector2) -> float:
    var best := INF
    var best_along := 0.0
    var along := 0.0
    for j in range(1, way.size()):
        var a := way[j - 1]
        var b := way[j]
        var nearest := Geometry2D.get_closest_point_to_segment(point, a, b)
        if nearest.distance_to(point) < best:
            best = nearest.distance_to(point)
            best_along = along + a.distance_to(nearest)
        along += a.distance_to(b)
    return best_along


## The point this far along the way (its end, if it is shorter).
func _point_at(way: PackedVector2Array, distance: float) -> Vector2:
    var left := distance
    for j in range(1, way.size()):
        var piece := way[j - 1].distance_to(way[j])
        if piece >= left:
            return way[j - 1].lerp(way[j], left / maxf(piece, 0.001))
        left -= piece
    return way[way.size() - 1]


func _where_all(movers: Array[Callable]) -> String:
    var parts: Array[String] = []
    for j in range(1, movers.size()):
        var at: Vector2 = movers[j].call()
        parts.append("(%.0f, %.0f)" % [at.x, at.y])
    return ", ".join(parts) if not parts.is_empty() else "-"
