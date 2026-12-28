class_name Conversation
extends RefCounted

## A conversation (DESIGN.md, section 5): a few short lines in bubbles, each
## shown for a while (a superman goes on sooner), and maybe two answers at the
## end, picked by banking left or right and confirmed with a superman.

## A line shows at least this long, and goes on by itself after its reading time.
const SETTLE := 1.0
const READ_BASE := 2.2
const READ_PER_CHARACTER := 0.055

## Who speaks: a character id ("" for the narrator), and their name.
var speaker := ""
var speaker_name := ""
var lines := PackedStringArray()
var index := 0
## The two answers (left, right); empty for none.
var answers := PackedStringArray()
## The answer chosen now (0 left, 1 right), and the one confirmed (-1 none yet).
var selected := 1
var chosen := -1
## What the game does when it is over: "offer" (a mission), "lines", "pick" (a
## step of experience), "choice" (a choice of a mission under way: ChoiceStep).
var purpose := "lines"
var mission: Mission = null
## The choice asked, and the run of its mission.
var choice: ChoiceStep = null
var run: MissionRun = null
## The cards of the partner's new level: answered by the second player
## (Talk.answer_partner).
var for_partner := false
## A line that waits for a superman, however long it takes (the break
## suggested when the pod sleeps: PodSleep).
var waits := false
var time := 0.0


func is_at_answers() -> bool:
    return index >= lines.size() and not answers.is_empty()


func is_over() -> bool:
    return index >= lines.size() and (answers.is_empty() or chosen >= 0)


func line() -> String:
    return lines[index] if index < lines.size() else ""


func step(dt: float, supermans: int, bank: float) -> void:
    time += dt
    if index < lines.size():
        var reading := READ_BASE + READ_PER_CHARACTER * lines[index].length()
        if (supermans > 0 and time > SETTLE) or (time > reading and not waits):
            index += 1
            time = 0.0
        return
    if answers.is_empty():
        return
    if bank < -0.3:
        selected = 0
    elif bank > 0.3:
        selected = 1
    if supermans > 0 and time > SETTLE:
        chosen = selected
