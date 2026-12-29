class_name Hunger
extends RefCounted

## Mira gets hungry (DESIGN.md, section 4): full, she lasts about five minutes
## of swimming, less when she swims fast, more when she glides. Hungry, she is
## a little slower; empty, the pod feeds her, and her reputation sinks.

## Full lasts this many seconds at an even pace.
## (As far as in four minutes when she swam at 14 m/s: Swimmer.TOP_SPEED.)
const LASTS := 300.0
## Below this, she is hungry: slower, and the ring blinks.
const HUNGRY := 0.25
## Hungry, her speed and her turns drop to this.
const HUNGRY_SCALE := 0.85

## How full she is, in [0, 1].
var full := 1.0
## How often the pod had to feed her.
var fed_by_pod := 0


## Step by dt seconds at `speed` (in [0, 1] of the full speed); returns true
## when she ran empty and the pod fed her.
func step(dt: float, speed: float) -> bool:
    full -= dt / LASTS * (0.6 + 0.6 * speed)
    if full <= 0.0:
        full = 1.0
        fed_by_pod += 1
        return true
    return false


func eat(amount: float) -> void:
    full = minf(1.0, full + amount)


func is_hungry() -> bool:
    return full < HUNGRY


## What hunger makes of her speed and her turns.
func scale() -> float:
    return HUNGRY_SCALE if is_hungry() else 1.0
