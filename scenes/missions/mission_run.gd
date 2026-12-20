class_name MissionRun
extends RefCounted

## A mission being played: which step, and what the steps keep while they run.

var mission: Mission = null
var index := 0
var state: Dictionary = {}
var time := 0.0


func _init(of: Mission) -> void:
    mission = of


func current() -> MissionStep:
    return mission.steps[index] if index < mission.steps.size() else null


func is_done() -> bool:
    return index >= mission.steps.size()
