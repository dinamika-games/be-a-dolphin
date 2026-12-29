class_name FrameKeeper
extends RefCounted

## Keeps the sea at 30 frames a second, the least the game needs: when the
## frames come too slowly for a moment, the 3D is drawn smaller, down the
## widths of DrawnSize to 640 x 360 (the texts over it stay sharp); when they
## come fast again for a long while, larger. The settings remember the size.

## The first frames are slow on any computer (the shaders are compiled): not
## counted, for this long (seconds). A single long frame counts LONGEST at most.
const SETTLING := 3.0
const LONGEST := 0.25
## Slower than this is slow, faster is fast enough for a larger picture (seconds).
const SLOW := 1.0 / 28.0
const FAST := 1.0 / 45.0
## This much slow time makes it smaller, this much without makes it larger.
const SMALLER_AFTER := 1.5
const LARGER_AFTER := 20.0

## The size the 3D is drawn at (a level of DrawnSize.WIDTHS).
var level := 0

var _remembers := false
var _settling := SETTLING
var _slow := 0.0
var _fast := 0.0


## With `remembers` it starts at the size of the last time and keeps its own
## (the game itself; a test scene or the bot always starts at the full size).
func _init(remembers: bool) -> void:
    _remembers = remembers
    if remembers:
        level = DrawnSize.remembered("sea")


## A frame took `delta` seconds: whether the size is another one now.
func step(delta: float) -> bool:
    if _settling > 0.0:
        _settling -= minf(delta, LONGEST)
        return false
    if delta > SLOW:
        _slow += minf(delta, LONGEST)
        _fast = 0.0
    else:
        _fast += delta
        _slow = maxf(0.0, _slow - delta * 0.5)
    if _slow > SMALLER_AFTER and level < DrawnSize.LAST:
        level += 1
    elif _fast > LARGER_AFTER and level > 0 and delta < FAST:
        level -= 1
    else:
        return false
    _slow = 0.0
    _fast = 0.0
    if _remembers:
        DrawnSize.remember("sea", level)
    return true
