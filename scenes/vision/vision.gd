extends Node

## Keep the camera and the vision running for the whole game, across all the
## scenes, so that the camera starts only once (which takes a few seconds).
##
## The scenes use `get_node("/root/Vision").service` (the VisionService, in
## C#): the camera picture, the head and hands of each player (YOLOX), their
## swim and jump lines, and their supermans, jumps and banks (player 0, or 1
## with two players).
##
## Start with `-- --no-camera` to swim with the keyboard, and with
## `-- --players=2` for two players side by side. With `-- --log-pose` (or
## `--log-pose=<times a second>`, 4 by default), the vision prints the lift, the
## strokes, the jumps and the bank of the players into the log, without recording anything. With
## `-- --record=<file.jsonl>`, it records what it measured (numbers only; add
## `--frames` to also save the camera frames, only with consent).

@onready var service: Node = $Service


func _enter_tree() -> void:
    # NOTE (mristin):
    # The service starts the camera in its _ready, which runs before ours.
    if "--no-camera" in OS.get_cmdline_user_args():
        $Service.UseCamera = false


func _ready() -> void:
    var record := ""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--players="):
            service.SetPlayerCount(int(arg.trim_prefix("--players=")))
        elif arg == "--log-pose":
            service.LogPoseRate = 4.0
        elif arg.begins_with("--log-pose="):
            service.LogPoseRate = float(arg.trim_prefix("--log-pose="))
        elif arg.begins_with("--record="):
            record = arg.trim_prefix("--record=")
    if record != "":
        service.StartRecording(record, "--frames" in OS.get_cmdline_user_args(), "")


func _exit_tree() -> void:
    service.StopRecording()
