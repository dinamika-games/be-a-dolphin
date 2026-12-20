class_name Shoal
extends RefCounted

## A shoal of fish around a place (DESIGN.md, section 4). A herded shoal moves:
## it drifts away from Mira when she comes near it.

## A herded shoal drifts this fast (metres per second) away from Mira within this distance.
const HERD_SPEED := 3.2
const HERD_REACH := 30.0

var kind := "sardine"
var anchor := Vector2.ZERO
var radius := 18.0
var fish: Array[Fish] = []
var herded := false


func step(dt: float, region: Region, mira: Vector2) -> void:
    if not herded:
        return
    var away := anchor - mira
    if away.length() < HERD_REACH and away.length() > 0.1:
        var next := anchor + away.normalized() * HERD_SPEED * dt
        if region.distance(next) > radius * 0.5:
            anchor = next
    for one in fish:
        one.anchor = anchor
