class_name Conversation
extends RefCounted

## A conversation (DESIGN.md, section 5): a few short lines in bubbles, each
## shown for a while (a superman goes on sooner), and maybe two answers at the
## end: the player holds up the hand on the side of one, which fills up, and
## is the answer once it is full (HOLD). On the keyboard, a superman (Space)
## confirms at once.

## A line shows at least this long, and goes on by itself after its reading time.
const SETTLE := 1.0
const READ_BASE := 2.2
const READ_PER_CHARACTER := 0.055
## An answer is given after the hand was up on its side for so long (seconds)...
const HOLD := 5.0
## ...and empties this much faster than it fills while no hand is up, so that a
## hand lost for a moment does not start over.
const EMPTIES := 2.0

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
## For how long the hand of the answer selected has been up (seconds).
var held := 0.0
## Whether the player answers with the hands (the camera sees them).
var by_hand := false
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
## A line that waits until either hand is held up (as for an answer: HOLD), or
## for Space on the keyboard, however long it takes (the break suggested when
## the pod sleeps: PodSleep). Not for the head: who sits up or stands for the
## break has it over the lines all the time.
var waits := false
var time := 0.0


func is_at_answers() -> bool:
    return index >= lines.size() and not answers.is_empty()


## Whether it goes on only by a hand held up now.
func wants_hand() -> bool:
    return is_at_answers() or (waits and index < lines.size())


func is_over() -> bool:
    return index >= lines.size() and (answers.is_empty() or chosen >= 0)


func line() -> String:
    return lines[index] if index < lines.size() else ""


func step(dt: float, supermans: int, bank: float) -> void:
    time += dt
    if index < lines.size():
        var reading := READ_BASE + READ_PER_CHARACTER * lines[index].length()
        if waits:
            var up := absf(bank) > 0.3 and time > SETTLE
            held = held + dt if up else maxf(0.0, held - EMPTIES * dt)
        if (supermans > 0 and time > SETTLE) or (time > reading and not waits) or held >= HOLD:
            index += 1
            time = 0.0
            held = 0.0
        return
    if answers.is_empty():
        return
    var side := 0 if bank < -0.3 else (1 if bank > 0.3 else -1)
    if side < 0 or time <= SETTLE:
        held = maxf(0.0, held - EMPTIES * dt)
    else:
        if side != selected:
            held = 0.0
        selected = side
        held += dt
        if held >= HOLD:
            chosen = selected
    if supermans > 0 and time > SETTLE:
        chosen = selected


## How full the card of an answer is, in [0, 1].
func filled(answer: int) -> float:
    return clampf(held / HOLD, 0.0, 1.0) if answer == selected else 0.0
