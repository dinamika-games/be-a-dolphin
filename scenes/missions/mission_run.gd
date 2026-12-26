class_name MissionRun
extends RefCounted

## A mission being played: which step, and what the steps keep while they run.
## The run has its own list of steps, the mission's at first: a choice
## (ChoiceStep) puts the steps of the answer picked in after itself.

var mission: Mission = null
var steps: Array[MissionStep] = []
var index := 0
## What the current step keeps (its MissionStep.new_state).
var state := StepState.new()
var time := 0.0
## Who a FindStep of this run hid, and their homes: id -> [home before, home
## while hidden]. When the mission is done they go home again (unless a
## step after moved them on: GuideStep.stay), and a save keeps the first.
var found_homes := {}


func _init(of: Mission) -> void:
    mission = of
    steps = of.steps.duplicate()


func current() -> MissionStep:
    return steps[index] if index < steps.size() else null


func is_done() -> bool:
    return index >= steps.size()
