extends RefCounted

## The chain of the chapters, for check_missions.gd: whether the story can be
## played to its end, whatever the player answers. Every combination of the
## answers to the choices is walked, from the catalog alone: the points earned
## on the way open each story mission in turn, its `after` and its flags hold,
## and every errand is offered to somebody.

const MissionWalk := preload("res://dev/missions/mission_walk.gd")
## The paths which go on alike are joined after every so many story missions.
const JOINED_EVERY := 8


## The paths through the story (_walk_paths) that are alike so far: their
## answers to the choices asked, and what is done and gained on them.
class Path:
    ## Bit k: the second answer to choices[k]; of the paths alike, the first.
    var mask := 0
    var choices: Array[String] = []
    ## The choices asked so far, as such bits and in their order.
    var asked := 0
    var asked_in_order: Array[int] = []
    ## How many ways of answering those lead here.
    var ways := 1
    var flags: Array[String] = []
    ## Mission id -> true.
    var done := {}
    ## The errands not done yet, in the order of the catalog, and the story
    ## missions the flags closed.
    var left: Array[Mission] = []
    var closed: Array[Mission] = []
    var points := 0
    ## Pod id -> standing.
    var standing := {}
    var opened: Array[String] = [Regions.HOME]
    var played := 0
    var last_chapter := 0

    ## The answer of the path to the choice of a mission (0 or 1).
    func pick(mission: Mission) -> int:
        var k := choices.find(mission.id)
        if k >= 0 and not asked & (1 << k):
            asked |= 1 << k
            asked_in_order.append(k)
        return (mask >> k) & 1 if k >= 0 else 0

    ## On how many combinations of all the answers the story comes here (a
    ## choice not asked yet may be answered either way).
    func combinations() -> int:
        return ways << (choices.size() - asked_in_order.size())

    ## The same so far, with `answers` to the choices not asked yet.
    func with(answers: int) -> Path:
        var result := Path.new()
        result.mask = answers
        result.choices = choices
        result.asked = asked
        result.asked_in_order = asked_in_order.duplicate()
        result.ways = ways
        result.flags = flags.duplicate()
        result.done = done.duplicate()
        result.left = left  # (Never changed in place: _open_errands.)
        result.closed = closed.duplicate()
        result.points = points
        result.standing = standing.duplicate()
        result.opened = opened.duplicate()
        result.played = played
        result.last_chapter = last_chapter
        return result


## A problem of the chain: on how many paths, and the first.
class PathProblem:
    var paths := 0
    ## The answers of the first, as the bits of a combination.
    var first := 0


var errors := 0
var warnings := 0
var _catalog: Array[Mission] = []
var _by_id := {}
var _map: MissionWalk = null
## flag -> the mission whose choice sets it; and the pods of the game.
var _all_flags := {}
var _all_pods: Array[String] = []
## Every mission that is no story, in the order of the catalog, and the region
## each is offered in: mission id -> region id.
var _errands: Array[Mission] = []
var _offered_in := {}
## The problems found on the paths: problem -> PathProblem.
var _path_problems := {}


func _init(
    catalog: Array[Mission], map: MissionWalk, all_flags: Dictionary, all_pods: Array[String]
) -> void:
    _catalog = catalog
    _map = map
    _all_flags = all_flags
    _all_pods = all_pods
    for mission in catalog:
        _by_id[mission.id] = mission


func check() -> void:
    print("\nThe chain of the chapters:")
    var problems: Array[String] = []
    var notes: Array[String] = []
    var stories: Array[Mission] = []
    for mission in _catalog:
        if mission.story:
            stories.append(mission)
    var numbers := {}
    for mission in stories:
        if numbers.has(mission.number):
            problems.append(
                (
                    "%s and %s share the number %d"
                    % [numbers[mission.number], mission.id, mission.number]
                )
            )
        numbers[mission.number] = mission.id
        if mission.after != "" and _by_id.has(mission.after):
            var after: Mission = _by_id[mission.after]
            if after.story and after.number >= mission.number:
                problems.append("%s waits for %s, which comes after it" % [mission.id, after.id])
    # The `after` of the errands: no circle.
    for mission in _catalog:
        var seen := {}
        var at := mission
        while at != null and at.after != "":
            if seen.has(at.id):
                problems.append("the `after` of %s goes round in a circle" % mission.id)
                break
            seen[at.id] = true
            at = _by_id.get(at.after)
    # The flags: each set by a choice is used by some mission.
    var used := {}
    for mission in _catalog:
        for flag in mission.requires_flags + mission.excludes_flags:
            used[flag] = true
    for flag: String in _all_flags:
        if flag == "":
            problems.append("a choice of %s sets no flag" % _all_flags[flag])
        elif not used.has(flag):
            notes.append(
                "the flag %s (of %s) opens or closes no mission" % [flag, _all_flags[flag]]
            )
    for mission in _catalog:
        if not mission.story:
            _errands.append(mission)
            _offered_in[mission.id] = (
                mission.region if mission.region != "" else _map.start_region(mission)
            )
    var ever := {}
    # Every combination of the answers (each choice of the game answered
    # either way, independently): a complete search, as there are few choices.
    var choices := _choice_missions()
    var played := {}
    for path in _walk_paths(choices, stories, ever):
        played[path.played] = int(played.get(path.played, 0)) + path.combinations()
    for problem: String in _path_problems:
        var seen: PathProblem = _path_problems[problem]
        problems.append(
            (
                "%s (on %d of %d paths, first %s)"
                % [problem, seen.paths, 1 << choices.size(), _answers_of(seen.first, choices)]
            )
        )
    print(
        (
            "  %d combinations of the answers to the %d choices (%s); story missions played: %s"
            % [1 << choices.size(), choices.size(), ", ".join(choices), played]
        )
    )
    for mission in _catalog:
        if not ever.has(mission.id):
            notes.append(
                "%s is never offered, whatever the answers, by the end of the story" % mission.id
            )
    for problem in _unique(problems):
        print("    ERROR: %s" % problem)
        errors += 1
    for note in _unique(notes):
        print("    warning: %s" % note)
        warnings += 1


## The missions with a choice, in the order of the catalog (bit k of a
## combination of answers is the answer to the k-th).
func _choice_missions() -> Array[String]:
    var result: Array[String] = []
    for mission in _catalog:
        for step in mission.steps:
            if step is ChoiceStep and not result.has(mission.id):
                result.append(mission.id)
    return result


## Walks the story on every combination of the answers, one story mission after
## the other. There are a thousand combinations, but few that differ at any
## moment: a choice not asked yet splits no path, and the paths whose
## differences no mission still to come asks for (_same_ahead) are joined, and
## counted. Returns the paths at the end; `ever` gathers what is done on any.
func _walk_paths(choices: Array[String], stories: Array[Mission], ever: Dictionary) -> Array[Path]:
    var start := Path.new()
    start.choices = choices
    start.left = _errands
    var paths: Array[Path] = [start]
    for k in stories.size() + 1:
        var after: Array[Path] = []
        for path in paths:
            after.append_array(_answer_all(path, path.mask, path.asked_in_order.size(), stories, k))
        # (Looking for paths to join takes as long as a story mission.)
        if after.size() > paths.size() or k % JOINED_EVERY == 0 or k == stories.size():
            after = _joined(after, stories, k + 1)
        paths = after
    for path in paths:
        ever.merge(path.done)
    return paths


## The paths, those that go on alike from the k-th story mission joined. (The
## same is done on them: the same errands are left, the same stories closed.)
func _joined(paths: Array[Path], stories: Array[Mission], k: int) -> Array[Path]:
    var result: Array[Path] = []
    var seen := {}
    for path in paths:
        var key := _same_ahead(path, stories, k)
        if seen.has(key):
            var other: Path = seen[key]
            other.ways += path.ways
            other.mask = mini(other.mask, path.mask)
        else:
            seen[key] = path
            result.append(path)
    return result


## Whether the k-th story mission, or an errand left, may ask a choice.
func _may_ask(path: Path, stories: Array[Mission], k: int) -> bool:
    for n in path.choices.size():
        if path.asked & (1 << n):
            continue
        var id := path.choices[n]
        if k < stories.size() and stories[k].id == id:
            return true
        if path.left.has(_by_id[id]):
            return true
    return false


## The path after the k-th story mission (_play), answered as `answers` says;
## and, for each choice asked on the way but the first `fixed`, those with the
## other answer to it.
func _answer_all(
    path: Path, answers: int, fixed: int, stories: Array[Mission], k: int
) -> Array[Path]:
    # (Where nothing is asked, the path goes on itself, not a copy.)
    var after := path.with(answers) if _may_ask(path, stories, k) else path
    var found := _play(after, stories, k)
    var result: Array[Path] = [after]
    for n in range(fixed, after.asked_in_order.size()):
        var other := answers | (1 << after.asked_in_order[n])
        result.append_array(_answer_all(path, other, n + 1, stories, k))
    # (The same problem on many paths is told once, with how many and the first.)
    for problem in found:
        if not _path_problems.has(problem):
            _path_problems[problem] = PathProblem.new()
            (_path_problems[problem] as PathProblem).first = after.mask
        var seen: PathProblem = _path_problems[problem]
        seen.paths += after.combinations()
        seen.first = mini(seen.first, after.mask)
    return result


## Plays the k-th story mission on a path, unless the flags closed it, and the
## errands open before it (after the last one, those open then); returns what
## is wrong: its reputation must be reached by the rewards before it, the story
## and the errands then open (their step, region, `after` and flags).
func _play(state: Path, stories: Array[Mission], k: int) -> Array[String]:
    var found: Array[String] = []
    if k == stories.size():
        var before_end := state.done.size()
        var last: int = Reputation.TOPS_AFTER.get(state.last_chapter, Reputation.STARTS.size())
        _open_errands(state, last)
        if state.mask == 0:
            print(
                (
                    (
                        "  answering every choice first: %d story missions, %d errands open on"
                        + " the way, %d more after it"
                    )
                    % [state.played, before_end - state.played, state.done.size() - before_end]
                )
            )
        return found
    var story := stories[k]
    if not _allowed(story, state.flags):
        state.closed.append(story)
        return found
    _open_errands(state, story.reputation)
    var needed := int(Reputation.STARTS[story.reputation - 1])
    if state.points < needed:
        found.append(
            (
                "%s needs %d points (step %d); the story and the errands open give %d"
                % [story.id, needed, story.reputation, state.points]
            )
        )
    if story.after != "" and not state.done.has(story.after):
        found.append("%s waits for %s, never done before it" % [story.id, story.after])
    state.done[story.id] = true
    state.played += 1
    state.last_chapter = maxi(state.last_chapter, story.chapter)
    state.points = maxi(state.points, needed) + story.reputation_points
    if story.opens_region != "" and not state.opened.has(story.opens_region):
        state.opened.append(story.opens_region)
    _choose(story, state.pick(story), state.flags)
    return found


## What the rest of the story depends on, from the k-th story mission on: two
## paths alike in all of it go on alike. The errands done and the story missions
## done follow from those left and those closed; a flag counts only while a
## mission to come asks for it.
func _same_ahead(path: Path, stories: Array[Mission], k: int) -> Array:
    var flags := {}
    for mission: Mission in path.left + stories.slice(k):
        for flag in mission.requires_flags + mission.excludes_flags:
            if path.flags.has(flag):
                flags[flag] = true
    var names := flags.keys()
    names.sort()
    return [
        names,
        path.left,
        path.closed,
        path.points,
        path.standing,
        path.opened,
        path.asked,
        path.played,
        path.last_chapter
    ]


func _answers_of(mask: int, choices: Array[String]) -> String:
    var answers: Array[String] = []
    for k in choices.size():
        answers.append("%s %s" % [choices[k], "second" if mask & (1 << k) else "first"])
    return "answers (%s)" % ", ".join(answers)


## Takes every errand open now on the path of `state` (_check_path), until no
## more open (their points open more), with the reputation step capped at
## `cap` (the step of the next story mission: the step Reputation shows).
func _open_errands(state: Path, cap: int) -> void:
    var done := state.done
    var flags := state.flags
    var opened := state.opened
    var standing := state.standing
    var more := true
    # (Asked a million times: the step is counted anew only with new points.)
    var step := mini(_step_of(state.points), cap)
    while more:
        more = false
        var left: Array[Mission] = []
        for errand in state.left:
            if (
                errand.reputation <= step
                and opened.has(_offered_in[errand.id])
                and (errand.after == "" or done.has(errand.after))
                and _allowed(errand, flags)
                and (errand.pod == "" or _pod_open(errand, standing, done, flags))
            ):
                done[errand.id] = true
                var gained := (
                    errand.reputation_points if errand.pod == "" else _pod_reward(errand, standing)
                )
                state.points += gained
                step = mini(_step_of(state.points), cap)
                if errand.opens_region != "" and not opened.has(errand.opens_region):
                    opened.append(errand.opens_region)
                _choose(errand, state.pick(errand), flags)
                more = true
            else:
                left.append(errand)
        state.left = left


## Whether a mission of a pod is open by the standing and the order of the
## pod's missions (MissionRunner._is_open; "all": every pod met so far).
func _pod_open(
    mission: Mission, standing: Dictionary, done: Dictionary, flags: Array[String]
) -> bool:
    var pods: Array = [mission.pod]
    if mission.pod == "all":
        pods = standing.keys()
    for pod: String in pods:
        if pod != Pods.OWN and _pod_step(int(standing.get(pod, 0))) < mission.standing:
            return false
    if mission.number > 0:
        for other in _catalog:
            if (
                other.pod == mission.pod
                and not other.story
                and 0 < other.number
                and other.number < mission.number
                and not done.has(other.id)
                and _allowed(other, flags)
            ):
                return false
    return true


## What a mission of a pod gives (Pods.reward): its points to the pod (every
## pod for "all"), and to Mira's reputation all of them for her own pod or
## all, else half. Returns the reputation points.
func _pod_reward(mission: Mission, standing: Dictionary) -> int:
    var pods: Array = [mission.pod]
    if mission.pod == "all":
        pods = _all_pods
    for pod: String in pods:
        if pod != Pods.OWN:
            standing[pod] = int(standing.get(pod, 0)) + mission.reputation_points
    if pods.has(Pods.OWN):
        return mission.reputation_points
    return mission.reputation_points / 2


func _pod_step(points: int) -> int:
    var result := 1
    for k in Pods.STARTS.size():
        if points >= int(Pods.STARTS[k]):
            result = k + 1
    return result


func _allowed(mission: Mission, flags: Array[String]) -> bool:
    for flag in mission.requires_flags:
        if not flags.has(flag):
            return false
    for flag in mission.excludes_flags:
        if flags.has(flag):
            return false
    return true


func _choose(mission: Mission, pick: int, flags: Array[String]) -> void:
    for step in mission.steps:
        if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
            var choice := step as ChoiceStep
            for option in choice.options:
                var at := flags.find(option.flag)
                if at >= 0:
                    flags.remove_at(at)
            flags.append(choice.options[pick].flag)


func _step_of(points: int) -> int:
    var result := 1
    for k in Reputation.STARTS.size():
        if points >= int(Reputation.STARTS[k]):
            result = k + 1
    return result


func _unique(lines: Array[String]) -> Array[String]:
    var result: Array[String] = []
    for line in lines:
        if not result.has(line):
            result.append(line)
    return result
