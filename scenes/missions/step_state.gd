class_name StepState
extends RefCounted

## What a step keeps while it runs (MissionRun.state). A step that keeps more
## makes its own, an inner class State that extends this one (MissionStep
## .new_state), with a field for each thing it keeps: a field misspelt is an
## error when the script loads, not a null while playing. A step that is not
## begun (away in another region) has its state's defaults.

## The region the step is played in, when not this one: the mission waits
## for the journey there (MissionRunner._begin, Journey).
var away := ""


func is_away() -> bool:
    return away != ""
