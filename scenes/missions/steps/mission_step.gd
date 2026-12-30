class_name MissionStep
extends Resource

## One step of a mission. Each kind of step is a subclass with exactly the
## fields its story needs; the runner calls `begin`, then `update` every step
## until it returns true, and `target` for the arrow on the screen. What a step
## keeps while it runs goes into `run.state` (its own StepState, new_state),
## never into the resource.

## The line in the pod's book; `{name}` placeholders are filled by `objective`.
@export var objective := ""
## How to do it, in the body's moves, under the objective (TODO.md, section
## 11): empty for the kind's own (`kind_hint`).
@export var hint := ""
## Who speaks the lines when the step is done (a character id; empty: the narrator).
@export var speaker := ""
@export var done_lines: Array[String] = []


## What the step keeps while it runs: a step that keeps something overrides
## this with its own inner class State.
func new_state() -> StepState:
    return StepState.new()


func begin(_world: World, _run: MissionRun) -> void:
    pass


## Whom the step moves or leads (character ids): two missions under way never
## share one of them (MissionRunner.offer_from), or each would send them
## elsewhere and neither would end.
func moves() -> Array[String]:
    return []


## Returns true when the step is done.
func update(_world: World, _run: MissionRun, _dt: float) -> bool:
    return true


## Where the arrow points; Vector2.INF for nowhere.
func target(_world: World, _run: MissionRun) -> Vector2:
    return Vector2.INF


## Whether the arrow shows only a whistle from somewhere around (a find).
func is_vague(_world: World, _run: MissionRun) -> bool:
    return false


func objective_text(_world: World, _run: MissionRun) -> String:
    return tr(objective)


## How to do it now: the step's own `hint`, else its kind's.
func hint_text(world: World, run: MissionRun) -> String:
    return tr(hint) if hint != "" else kind_hint(world, run)


## How to do a step of this kind, translated (each kind says its own).
func kind_hint(_world: World, _run: MissionRun) -> String:
    return ""


## When the step ends: put back what it took.
func finish(_world: World, _run: MissionRun) -> void:
    pass
