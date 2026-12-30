class_name MissionRunner
extends RefCounted

## Runs the missions (DESIGN.md, section 5) and knows none of them: which
## mission each character offers now, the story mission and the errands under
## way, their steps, and what they earn. Mira carries one story mission and
## two errands at a time; while the story waits for another mission, that one
## takes the story's place (Pods.lead_to_story). The missions of the other pods (Pods) are taken as
## errands, but come one after the other, and open by her standing with them.
## The choices Mira made (ChoiceStep) are flags, which open some missions and
## close others (Mission.requires_flags, Mission.excludes_flags).

const DIRECTORY := "res://data/missions"
const MOST_ERRANDS := 2
## Taking one of two rival errands (Mission.rival) closes the other this long.
const RIVAL_REST := 300.0

## Every mission, the story ones by number, then the errands.
var catalog: Array[Mission] = []
var story: MissionRun = null
var errands: Array[MissionRun] = []
## How often each mission was done: id -> count.
var done: Dictionary = {}
## The time until an errand can be offered again: id -> seconds.
var resting: Dictionary = {}
## The flags of the choices made (ChoiceStep): the answers picked.
var flags := PackedStringArray()
## Her standing with the pods (set by the world).
var pods: Pods = null
## The region of the world (Mission.region).
var region := ""
## How much a group likes Mira (World.liking), set by the world; without it
## (a runner alone) every group likes her not at all.
var liking := func(_group: String) -> int: return 0
## Nobody offers a mission (two players play the one they chose: TwoPlayerGame).
var closed := false
## The rivals of each mission (Mission.rival, both ways): id -> [ids].
var _rivals: Dictionary = {}
## The missions that are not stories, by giver: the missions of the pods in
## their order, then the errands.
var _offered_by: Dictionary = {}


static func load_catalog() -> Array[Mission]:
    LoadingCover.stage("missions")
    var result: Array[Mission] = []
    for file in DirAccess.get_files_at(DIRECTORY):
        # Exported games list the resources with their remapped names.
        var name := file.trim_suffix(".remap")
        if name.ends_with(".tres"):
            LoadingCover.tick()
            var mission: Mission = load(DIRECTORY + "/" + name)
            result.append(mission)
    result.sort_custom(
        func(a: Mission, b: Mission) -> bool:
            if a.story != b.story:
                return a.story
            return a.number < b.number if a.story else a.id < b.id
    )
    return result


func _init(missions: Array[Mission]) -> void:
    catalog = missions
    for mission in catalog:
        if mission.rival != "":
            for pair: Array in [[mission.id, mission.rival], [mission.rival, mission.id]]:
                if not _rivals.has(pair[0]):
                    _rivals[pair[0]] = []
                if not (_rivals[pair[0]] as Array).has(pair[1]):
                    (_rivals[pair[0]] as Array).append(pair[1])
    for numbered: bool in [true, false]:
        for mission in catalog:
            if not mission.story and (mission.number > 0) == numbered:
                if not _offered_by.has(mission.giver):
                    _offered_by[mission.giver] = []
                _offered_by[mission.giver].append(mission)


func by_id(id: String) -> Mission:
    for mission in catalog:
        if mission.id == id:
            return mission
    return null


func is_done(id: String) -> bool:
    return int(done.get(id, 0)) > 0


## The next story mission, open or not yet (its reputation, its `after`); a
## story mission closed by the flags is passed over: it is not done, and earns
## nothing.
func next_story() -> Mission:
    for mission in catalog:
        if mission.story and not is_done(mission.id) and is_allowed(mission):
            return mission
    return null


## The step reputation may rise to (Reputation.ceiling_step): the step the
## next story mission needs; with none left, the top of the chapter after the
## last one done, and with no story at all, the last step.
func reputation_ceiling() -> int:
    var next := next_story()
    if next != null:
        return maxi(next.reputation, 1)
    var last := 0
    for mission in catalog:
        if mission.story and is_done(mission.id):
            last = maxi(last, mission.chapter)
    return int(Reputation.TOPS_AFTER.get(last, Reputation.STARTS.size()))


## Whether the flags of the choices let the mission be offered.
func is_allowed(mission: Mission) -> bool:
    for flag in mission.requires_flags:
        if not flags.has(flag):
            return false
    for flag in mission.excludes_flags:
        if flags.has(flag):
            return false
    return true


func has_flag(flag: String) -> bool:
    return flags.has(flag)


## Set a flag of a choice, and clear the others of that choice (the answers
## not picked), so that a choice asked again never leaves two answers set.
func set_flag(flag: String, others: Array[String] = []) -> void:
    for other in others:
        var at := flags.find(other)
        if at >= 0:
            flags.remove_at(at)
    if flag != "" and not flags.has(flag):
        flags.append(flag)


## The choice Mira is asked now (a step of a mission under way), or null.
func choice_asked() -> ChoiceStep:
    for run in runs():
        if run.current() is ChoiceStep:
            return run.current() as ChoiceStep
    return null


## The mission a character offers now, or null.
func offer_from(character: String, reputation_step: int) -> Mission:
    if closed:
        return null
    if story == null:
        var next := next_story()
        if (
            next != null
            and next.giver == character
            and reputation_step >= next.reputation
            and (next.after == "" or is_done(next.after))
            and not _needs_somebody_busy(next)
        ):
            return next
    # What the story waits for takes the story's empty place, beside two errands:
    # with two small errands under way, every gold shell went out once.
    var is_full := errands.size() >= MOST_ERRANDS
    if is_full and (story != null or errands.size() > MOST_ERRANDS):
        return null
    for mission: Mission in _offered_by.get(character, []):
        if (
            reputation_step >= mission.reputation
            and _is_open(mission, reputation_step)
            and not _is_running(mission)
            and not _needs_somebody_busy(mission)
            and float(resting.get(mission.id, 0.0)) <= 0.0
            and (mission.again_after > 0.0 or not is_done(mission.id))
            and (not is_full or Pods.lead_to_story(self, mission))
        ):
            return mission
    return null


## The shell above a character: "story" (a story mission, or one the story waits
## for: Pods.lead_to_story), "errand" or "".
func shell_of(character: String, reputation_step: int) -> String:
    var offer := offer_from(character, reputation_step)
    if offer == null:
        return ""
    return "story" if offer.story or Pods.lead_to_story(self, offer) else "errand"


func accept(mission: Mission, world: World) -> void:
    # An offer made twice (two conversations waiting) is taken once.
    if _is_running(mission):
        return
    var run := MissionRun.new(mission)
    for other: String in _rivals.get(mission.id, []):
        resting[other] = maxf(float(resting.get(other, 0.0)), RIVAL_REST)
    if mission.story:
        story = run
    elif Pods.lead_to_story(self, mission):
        # The arrow points there before the small errands, as to the story.
        errands.push_front(run)
    else:
        errands.append(run)
    _begin(run, world)


func runs() -> Array[MissionRun]:
    var result: Array[MissionRun] = []
    if story != null:
        result.append(story)
    result.append_array(errands)
    return result


func step(world: World, dt: float) -> void:
    for id: String in resting:
        resting[id] = float(resting[id]) - dt
    for run in runs():
        run.time += dt
        var current := run.current()
        # A step of another region waits for the journey there (Journey).
        if run.state.is_away():
            continue
        while current != null and current.update(world, run, dt):
            current.finish(world, run)
            if not current.done_lines.is_empty():
                world.say(current.speaker, current.done_lines)
            run.index += 1
            current = run.current()
            if current != null:
                _begin(run, world)
                if run.state.is_away():
                    break
        if run.is_done():
            _complete(run, world)


## The weather a running mission brings (Mission.weather; the story's first),
## or "".
func weather() -> String:
    for run in runs():
        if run.mission.weather != "":
            return run.mission.weather
    return ""


## Where the arrow points, and whether it is only a whistle from around there.
func target(world: World) -> Vector2:
    for run in runs():
        var point := Vector2.INF
        if run.state.is_away():
            point = Journey.exit_toward(world, run.state.away)
        elif run.current() != null:
            point = run.current().target(world, run)
        if point != Vector2.INF:
            return point
    return Vector2.INF


func is_vague(world: World) -> bool:
    for run in runs():
        if run.state.is_away():
            return false
        if run.current() != null and run.current().target(world, run) != Vector2.INF:
            return run.current().is_vague(world, run)
    return false


## The objectives, as lines for the screen: the mission's title and its step.
func objectives(world: World) -> Array[PackedStringArray]:
    var result: Array[PackedStringArray] = []
    for run in runs():
        if run.state.is_away():
            var title := Regions.data(run.state.away).title
            result.append(
                PackedStringArray([tr(run.mission.title), tr(Journey.ROUTE_TITLE) % tr(title)])
            )
        elif run.current() != null:
            result.append(
                PackedStringArray([tr(run.mission.title), run.current().objective_text(world, run)])
            )
    return result


## Whether a mission of a pod is open: her standing with the pod is enough,
## and the missions of the pod before it are done.
func _is_open(mission: Mission, reputation_step: int) -> bool:
    # (An errand of another region is offered there.)
    var elsewhere := mission.region != "" and region != "" and mission.region != region
    if elsewhere or (mission.after != "" and not is_done(mission.after)):
        return false
    if not is_allowed(mission) or not _groups_allow(mission):
        return false
    if mission.pod == "" or pods == null:
        return true
    var standing_ok := (
        pods.all_at_least(mission.standing)
        if mission.pod == "all"
        else pods.step(mission.pod, reputation_step) >= mission.standing
    )
    if not standing_ok:
        return false
    if mission.number > 0:
        for other in catalog:
            if (
                other.pod == mission.pod
                and not other.story
                and 0 < other.number
                and other.number < mission.number
                and not is_done(other.id)
                # One closed by the flags does not hold back the next.
                and is_allowed(other)
            ):
                return false
    return true


## Whether its group likes Mira enough (Mission.requires_liking), and no
## rival of it (Mission.rival) is running.
func _groups_allow(mission: Mission) -> bool:
    if mission.group != "" and int(liking.call(mission.group)) < mission.requires_liking:
        return false
    for other: String in _rivals.get(mission.id, []):
        if _is_running(by_id(other)):
            return false
    return true


func _is_running(mission: Mission) -> bool:
    for run in runs():
        if run.mission == mission:
            return true
    return false


## Whether the mission moves somebody whom a mission under way moves already
## (MissionStep.moves). The falkuša of Komiža, led to Palagruža by the story,
## once offered her regatta on the way: she sailed off to Brusnik, waited there
## for Mira, and neither mission ever ended.
func _needs_somebody_busy(mission: Mission) -> bool:
    for run in runs():
        for id in _moved_by(run.mission):
            if _moved_by(mission).has(id):
                return true
    return false


static func _moved_by(mission: Mission) -> Array[String]:
    var result: Array[String] = []
    for one in mission.steps:
        result.append_array(one.moves())
    return result


func _begin(run: MissionRun, world: World) -> void:
    run.state = run.current().new_state() if run.current() != null else StepState.new()
    # A step of another region begins there, after the journey (Journey).
    var away := Regions.of_step(world, run.current())
    if away != "":
        run.state.away = away
        return
    run.current().begin(world, run)


## Go on with a mission under way from its step `index` (after a journey,
## Journey.arrive): the step it was begun at is put back first.
func restart_at(run: MissionRun, index: int, world: World) -> void:
    if not run.state.is_away() and run.current() != null:
        run.current().finish(world, run)
    run.index = index
    _begin(run, world)


func _complete(run: MissionRun, world: World) -> void:
    var mission := run.mission
    # Who was found hidden goes home again, unless led on to stay elsewhere.
    for id: String in run.found_homes:
        if world.characters.has(id):
            var who := world.character(id)
            var homes: Array = run.found_homes[id]
            if who.home == homes[1]:
                who.home = homes[0]
                world.send_home(who)
    done[mission.id] = int(done.get(mission.id, 0)) + 1
    if mission.story:
        story = null
    else:
        errands.erase(run)
        if mission.again_after > 0.0:
            resting[mission.id] = mission.again_after
    if world.game != null:
        # Two players earn nothing but the mission done together (TwoPlayerGame).
        pass
    elif mission.pod != "" and pods != null:
        pods.reward(world, mission)
    else:
        world.reward(mission.xp, mission.reputation_points, mission.title)
    if mission.story:
        world.reputation.hold_floor()
    world.mission_done(mission)


func to_dict() -> Dictionary:
    var running: Array[String] = []
    for run in runs():
        running.append(run.mission.id)
    return {"done": done.duplicate(), "running": running, "flags": Array(flags)}


## Restore what was saved; the missions under way start again from their first
## step (a choice made already is not asked again: ChoiceStep).
func from_dict(data: Dictionary, world: World) -> void:
    done = (data.get("done", {}) as Dictionary).duplicate()
    flags = PackedStringArray()
    for flag: Variant in data.get("flags", []):
        flags.append(str(flag))
    for id: Variant in data.get("running", []):
        var mission := by_id(str(id))
        # (A game saved while two missions shared somebody goes on with the
        # story; the errand is offered again after it.)
        if mission != null and not _needs_somebody_busy(mission):
            accept(mission, world)
