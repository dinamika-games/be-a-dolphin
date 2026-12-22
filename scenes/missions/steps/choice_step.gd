class_name ChoiceStep
extends MissionStep

## A choice left to Mira (MISSIONS.md, "Choices, for children"): when she stops
## by the speaker, they ask (`lines`) and she picks one of two answers by
## banking and confirms with a superman, as in every conversation; the first
## option is the left answer, the second the right one. The answer picked sets
## its flag (MissionRunner.flags), gives its points, is replied to, and its
## steps run next in this mission. Then the speaker says `done_lines`.
##
## A mission under way starts again from its first step when loaded: a choice
## whose flag is set already is not asked again, and gives nothing again.

## The question, in bubbles (the speaker is the step's `speaker`).
@export var lines: Array[String] = []
## Exactly two: the left answer and the right one.
@export var options: Array[ChoiceOption] = []


func begin(world: World, run: MissionRun) -> void:
    for k in options.size():
        if options[k].flag != "" and world.runner.has_flag(options[k].flag):
            run.state["chosen"] = k
            run.state["again"] = true
            return


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if run.state.has("chosen"):
        return true
    if not bool(run.state.get("asked", false)) and _can_ask(world):
        run.state["asked"] = true
        world.talk.ask(world, self, run)
    return false


## The speaker, until the answer is picked.
func target(world: World, run: MissionRun) -> Vector2:
    if run.state.has("chosen") or speaker == "":
        return Vector2.INF
    return world.character(speaker).position


## The answers, for the conversation (left, right).
func answers() -> PackedStringArray:
    var result := PackedStringArray()
    for option in options:
        result.append(tr(option.answer))
    return result


## Called when the conversation closes: the answer picked (0 left, 1 right).
func picked(run: MissionRun, answer: int) -> void:
    run.state["chosen"] = answer


## The answer picked: its flag, its points, the reply, and its steps next.
func finish(world: World, run: MissionRun) -> void:
    var k := int(run.state.get("chosen", -1))
    if k < 0 or k >= options.size():
        return
    var option := options[k]
    if not bool(run.state.get("again", false)):
        var others: Array[String] = []
        for other in options:
            if other != option and other.flag != "":
                others.append(other.flag)
        world.runner.set_flag(option.flag, others)
        for pod: String in option.pod_points:
            world.pods.give(world, pod, maxi(0, option.pod_points[pod]))
        if option.reputation_points > 0:
            world.reward(0, option.reputation_points, run.mission.title)
        world.event("chose", {"answer": option.answer, "flag": option.flag})
        if not option.lines.is_empty():
            world.say(speaker, option.lines)
    for n in option.steps.size():
        run.steps.insert(run.index + 1 + n, option.steps[n])


## Asked when Mira stops by the speaker (as a conversation starts: Talk),
## nobody else talking.
func _can_ask(world: World) -> bool:
    if world.conversation != null or not world.talk.queue.is_empty():
        return false
    if world.phase != World.Phase.SWIM or world.tag.running:
        return false
    if world.swimmer.since_kick < Talk.TALK_AFTER:
        return false
    if speaker == "":
        return true
    var who := world.character(speaker)
    return (
        who.present
        and who.hiding <= 0.0
        and who.position.distance_to(world.swimmer.position) < Talk.TALK_NEAR
    )
