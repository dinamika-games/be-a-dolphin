extends SceneTree

## The answers of a conversation (Conversation, SwimControls), with a camera
## made up: the left hand up fills the left answer, the right hand the right
## one; it is given after five seconds, not by the head; a hand lost for a
## moment goes on, a hand changed starts over; the keyboard's superman confirms
## at once; and at sea the same hands steer to the other side. Run with
## `godot --headless --path . --script dev/rules/test_answers.gd`.

const DT := 1.0 / 30.0

var failures := 0


## A camera which sees what the test says: `hand` is -1 for the left hand up, 1
## for the right one, 0 for none.
class MadeUpVision:
    extends Node
    var hand := 0
    var strokes := 0

    # gdlint: disable=function-name
    func IsRunning() -> bool:
        return true

    func HasPlayer(_player: int) -> bool:
        return true

    func GetStrokes(_player: int) -> int:
        return strokes

    ## (The left hand up turns right: positive.)
    func GetBank(_player: int) -> float:
        return -0.8 * hand

    # gdlint: enable=function-name


func _initialize() -> void:
    var vision := MadeUpVision.new()
    var controls := SwimControls.new(vision)
    controls.take_supermans()
    vision.hand = -1
    _check(controls.bank() > 0.3, "at sea, the left hand turns right")

    for hand: int in [-1, 1]:
        var talk := _asked()
        vision.hand = hand
        var took := _hold(controls, vision, talk, 8.0)
        _check(talk.chosen == (0 if hand < 0 else 1), "hand %d gave %d" % [hand, talk.chosen])
        _check(took > 5.5 and took < 6.5, "it took %.1f s (with the first second)" % took)

    # The head goes up and down all the time: no answer.
    var talk := _asked()
    vision.hand = 0
    _hold(controls, vision, talk, 8.0)
    _check(talk.chosen == -1, "the head gives no answer")

    # A hand lost for a moment goes on; the other hand starts over.
    vision.hand = -1
    _hold(controls, vision, talk, 3.0)
    vision.hand = 0
    _hold(controls, vision, talk, 0.3)
    _check(talk.filled(0) > 0.4, "a hand lost for a moment: %.2f" % talk.filled(0))
    vision.hand = 1
    _hold(controls, vision, talk, 0.1)
    _check(talk.filled(0) == 0.0 and talk.filled(1) < 0.1, "the other hand starts over")

    # The card of a break waits for a hand, either one: a head over the lines
    # (the player stands) does not end it.
    for hand: int in [-1, 1]:
        talk = Conversation.new()
        talk.lines.append("Good morning!")
        talk.waits = true
        vision.hand = 0
        _hold(controls, vision, talk, 20.0)
        _check(not talk.is_over(), "the break ended by itself, or by the head")
        vision.hand = hand
        _hold(controls, vision, talk, 5.5)
        _check(talk.is_over(), "a hand held up did not end the break")

    # Space on the keyboard confirms at once.
    talk = _asked()
    talk.step(2.0, 0, 0.0)
    talk.step(DT, 1, 0.0)
    _check(talk.chosen == 1, "a superman of the keyboard confirms")

    vision.free()
    print("PASS test_answers" if failures == 0 else "FAIL test_answers")
    quit(0 if failures == 0 else 1)


func _asked() -> Conversation:
    var talk := Conversation.new()
    talk.answers = PackedStringArray(["Not now", "I'll do it!"])
    return talk


## Plays up to `seconds`, the head going up every second; returns how long it
## took until an answer was given.
func _hold(
    controls: SwimControls, vision: MadeUpVision, talk: Conversation, seconds: float
) -> float:
    for k in roundi(seconds / DT):
        if k % 30 == 0:
            vision.strokes += 1
        talk.step(DT, controls.take_supermans(talk), controls.bank())
        if talk.chosen >= 0:
            return k * DT
    return seconds


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: ", message)
