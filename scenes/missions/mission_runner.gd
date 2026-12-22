class_name MissionRunner
extends RefCounted

## Runs the missions (DESIGN.md, section 5) and knows none of them: which
## mission each character offers now, the story mission and the errands under
## way, their steps, and what they earn. Mira carries one story mission and
## two errands at a time. The missions of the other pods (Pods) are taken as
## errands, but come one after the other, and open by her standing with them.

const DIRECTORY := "res://data/missions"
const MOST_ERRANDS := 2

## Every mission, the story ones by number, then the errands.
var catalog: Array[Mission] = []
var story: MissionRun = null
var errands: Array[MissionRun] = []
## How often each mission was done: id -> count.
var done: Dictionary = {}
## The time until an errand can be offered again: id -> seconds.
var resting: Dictionary = {}
## Her standing with the pods (set by the world).
var pods: Pods = null
## The missions that are not stories, by giver: the missions of the pods in
## their order, then the errands.
var _offered_by: Dictionary = {}


static func load_catalog() -> Array[Mission]:
    var result: Array[Mission] = []
    for file in DirAccess.get_files_at(DIRECTORY):
        # Exported games list the resources with their remapped names.
        var name := file.trim_suffix(".remap")
        if name.ends_with(".tres"):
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


## The next story mission, done or not open yet included.
func next_story() -> Mission:
    for mission in catalog:
        if mission.story and not is_done(mission.id):
            return mission
    return null


## The mission a character offers now, or null.
func offer_from(character: String, reputation_step: int) -> Mission:
    if story == null:
        var next := next_story()
        if next != null and next.giver == character and reputation_step >= next.reputation:
            return next
    if errands.size() >= MOST_ERRANDS:
        return null
    for mission: Mission in _offered_by.get(character, []):
        if (
            reputation_step >= mission.reputation
            and _is_open(mission, reputation_step)
            and not _is_running(mission)
            and float(resting.get(mission.id, 0.0)) <= 0.0
            and (mission.again_after > 0.0 or not is_done(mission.id))
        ):
            return mission
    return null


## The shell above a character: "story", "errand" or "".
func shell_of(character: String, reputation_step: int) -> String:
    var offer := offer_from(character, reputation_step)
    if offer == null:
        return ""
    return "story" if offer.story else "errand"


func accept(mission: Mission, world: World) -> void:
    var run := MissionRun.new(mission)
    if mission.story:
        story = run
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
        while current != null and current.update(world, run, dt):
            current.finish(world, run)
            if not current.done_lines.is_empty():
                world.say(current.speaker, current.done_lines)
            run.index += 1
            current = run.current()
            if current != null:
                _begin(run, world)
        if run.is_done():
            _complete(run, world)


## Where the arrow points, and whether it is only a whistle from around there.
func target(world: World) -> Vector2:
    for run in runs():
        var point := run.current().target(world, run) if run.current() != null else Vector2.INF
        if point != Vector2.INF:
            return point
    return Vector2.INF


func is_vague(world: World) -> bool:
    for run in runs():
        if run.current() != null and run.current().target(world, run) != Vector2.INF:
            return run.current().is_vague(world, run)
    return false


## The objectives, as lines for the screen: the mission's title and its step.
func objectives(world: World) -> Array[PackedStringArray]:
    var result: Array[PackedStringArray] = []
    for run in runs():
        if run.current() != null:
            result.append(
                PackedStringArray([tr(run.mission.title), run.current().objective_text(world, run)])
            )
    return result


## Whether a mission of a pod is open: her standing with the pod is enough,
## and the missions of the pod before it are done.
func _is_open(mission: Mission, reputation_step: int) -> bool:
    if mission.after != "" and not is_done(mission.after):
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
            ):
                return false
    return true


func _is_running(mission: Mission) -> bool:
    for run in runs():
        if run.mission == mission:
            return true
    return false


func _begin(run: MissionRun, world: World) -> void:
    run.state = {}
    run.current().begin(world, run)


func _complete(run: MissionRun, world: World) -> void:
    var mission := run.mission
    done[mission.id] = int(done.get(mission.id, 0)) + 1
    if mission.story:
        story = null
    else:
        errands.erase(run)
        if mission.again_after > 0.0:
            resting[mission.id] = mission.again_after
    if mission.pod != "" and pods != null:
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
    return {"done": done.duplicate(), "running": running}


## Restore what was saved; the missions under way start again from their first step.
func from_dict(data: Dictionary, world: World) -> void:
    done = (data.get("done", {}) as Dictionary).duplicate()
    for id: Variant in data.get("running", []):
        var mission := by_id(str(id))
        if mission != null:
            accept(mission, world)
