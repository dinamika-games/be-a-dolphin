class_name SwimControls
extends RefCounted

## What a player does, from the camera (the Vision autoload) and the
## keyboard together: the keyboard always works (the guidelines 20).
##
## The camera (DESIGN.md, section 11): the more often the head goes through the swim
## band, up and down, the harder she swims (`drive`); coming out above it is a superman, which
## catches and says yes, above the jump line a leap; a hand at the height of the
## head tips her over to the other side: the right hand up turns left.
##
## While a question waits for an answer, a hand picks the answer on its own side (the
## left hand the left one), and the head does not confirm it (Conversation); for
## the card of a break, either hand.
##
## Keyboard: Space (or Up) is a superman, held down it holds the superman at
## the top; Left and Right bank. With two players (DESIGN.md, section 10) the
## player on the left (player 0: the left half of the mirrored camera picture,
## the upper half of the screen) swims with W, A and D, the player on the
## right (player 1) with the arrows and Space.

## The keys of one player alone, and of each of two players: the prefixes of
## the actions (project.godot: superman, bank_left, bank_right, and the same
## with "left_" for W, A and D).
const ALONE := ["", "left_"]
const OF_TWO := [["left_"], [""]]

## The supermans since the last call of `take_supermans`, the jumps since `take_jumps`.
var _vision_strokes := -1
var _vision_jumps := -1
var _key_supermans := 0
var _vision: Node = null
## Which player of the camera (0 or 1), and the prefixes of their keys.
var _player := 0
var _keys: Array = ALONE
## Whether the hands answer a question now.
var _answering := false


## The controls of one player alone, or of `player` (0 or 1) of `players`.
func _init(vision: Node, player: int = 0, players: int = 1) -> void:
    _vision = vision
    _player = player
    _keys = ALONE if players < 2 else OF_TWO[clampi(player, 0, 1)]


func vision_running() -> bool:
    return _vision != null and bool(_vision.call("IsRunning"))


func sees_player() -> bool:
    return vision_running() and bool(_vision.call("HasPlayer", _player))


## Call from _unhandled_input.
func on_input(event: InputEvent) -> void:
    for prefix: String in _keys:
        if event.is_action_pressed(prefix + "superman") and not event.is_echo():
            _key_supermans += 1


## How many supermans came since the last call. While this player is asked
## something in `talk`, only the keyboard's count (see `bank`, too).
func take_supermans(talk: Conversation = null) -> int:
    _answering = talk != null and talk.wants_hand() and talk.for_partner == (_player == 1)
    if _answering:
        talk.by_hand = sees_player()
    var count := _key_supermans
    _key_supermans = 0
    if vision_running():
        var strokes := int(_vision.call("GetStrokes", _player))
        if _vision_strokes >= 0 and not _answering:
            count += maxi(0, strokes - _vision_strokes)
        _vision_strokes = strokes
    return count


## How many jumps (the head above the jump line of the camera panel) came
## since the last call; the keyboard has none: a superman leaps when fast.
func take_jumps() -> int:
    if not vision_running():
        return 0
    var jumps := int(_vision.call("GetJumps", _player))
    var count := maxi(0, jumps - _vision_jumps) if _vision_jumps >= 0 else 0
    _vision_jumps = jumps
    return count


## Give the swimmer the effort of the player: how often the head goes through the
## swim band. (The supermans alone tell it without the camera, or with the keys.)
func drive(swimmer: Swimmer) -> void:
    var seen := sees_player()
    swimmer.effort = float(_vision.call("GetEffort", _player)) if seen else 0.0
    swimmer.leaps_when_fast = not seen


## How high the head is now, in [-1, 1], for the tail to follow (NAN: not seen).
func head_lift() -> float:
    return float(_vision.call("GetHeadLift", _player)) if sees_player() else NAN


## Whether the player holds a superman up now.
func holding() -> bool:
    for prefix: String in _keys:
        if Input.is_action_pressed(prefix + "superman"):
            return true
    return vision_running() and bool(_vision.call("IsUp", _player))


## The bank in [-1, 1], positive turns right.
func bank() -> float:
    var keys := 0.0
    for prefix: String in _keys:
        keys += (
            Input.get_action_strength(prefix + "bank_right")
            - Input.get_action_strength(prefix + "bank_left")
        )
    if absf(keys) > 0.0:
        return clampf(keys, -1.0, 1.0)
    if sees_player():
        var steered := float(_vision.call("GetBank", _player))
        # (The left hand turns right, but picks the left answer.)
        return -steered if _answering else steered
    return 0.0
