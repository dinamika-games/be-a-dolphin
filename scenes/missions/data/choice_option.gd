class_name ChoiceOption
extends Resource

## One of the two answers of a choice (ChoiceStep): the big answer to pick,
## the flag it sets, what the speaker replies, the steps that follow it in the
## same mission, and what it gives now (only ever points gained: a choice is
## between two good things, never a test).

## The big answer, picked by banking ("Lina first!").
@export var answer := ""
## Set when picked (MissionRunner.flags); the flags of the other answer are cleared.
@export var flag := ""
## The speaker's reply.
@export var lines: Array[String] = []
## Run next, in this same mission (may be empty).
@export var steps: Array[MissionStep] = []
## Points of standing given now (pod -> points, none below zero), and points
## of reputation.
@export var pod_points: Dictionary[String, int] = {}
@export var reputation_points := 0
