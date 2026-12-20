class_name SwimControls
extends RefCounted

## What the player does, from the camera (the Vision autoload) and the
## keyboard together: the keyboard always works (the guidelines 20).
##
## Keyboard: Space (or Up) is a superman, held down it holds the superman at
## the top; Left and Right bank.

## The supermans since the last call of `take_supermans`.
var _vision_strokes := -1
var _key_supermans := 0
var _vision: Node = null


func _init(vision: Node) -> void:
    _vision = vision


func vision_running() -> bool:
    return _vision != null and bool(_vision.call("IsRunning"))


func sees_player() -> bool:
    return vision_running() and bool(_vision.call("HasPlayer", 0))


## Call from _unhandled_input.
func on_input(event: InputEvent) -> void:
    if event.is_action_pressed("superman") and not event.is_echo():
        _key_supermans += 1


## How many supermans came since the last call.
func take_supermans() -> int:
    var count := _key_supermans
    _key_supermans = 0
    if vision_running():
        var strokes := int(_vision.call("GetStrokes", 0))
        if _vision_strokes >= 0:
            count += maxi(0, strokes - _vision_strokes)
        _vision_strokes = strokes
    return count


## Whether the player holds a superman up now.
func holding() -> bool:
    if Input.is_action_pressed("superman"):
        return true
    return vision_running() and bool(_vision.call("IsUp", 0))


## The bank in [-1, 1], positive turns right.
func bank() -> float:
    var keys := Input.get_action_strength("bank_right") - Input.get_action_strength("bank_left")
    if absf(keys) > 0.0:
        return keys
    if sees_player():
        return float(_vision.call("GetBank", 0))
    return 0.0
