class_name Leave
extends Node

## Esc pressed twice in the sea or on the loading screen ends the game at once
## (the autoload `Leaving`). The first Esc in the sea saves and goes back to
## the start screen, as always; the second, soon after, ends the game from there.
##
## It listens to the window itself: while the sea is made, the main thread is
## busy, no input reaches the nodes, and LoadingCover asks the window for its
## events by hand.

## The second Esc must come this soon after the first (seconds).
const SOON := 3.0

var _first := -INF


func _enter_tree() -> void:
    get_tree().root.window_input.connect(_on_window_input)
    get_tree().root.close_requested.connect(_on_close_requested)


func _on_window_input(event: InputEvent) -> void:
    if not event.is_action_pressed("ui_cancel"):
        return
    var at_sea := LoadingCover.is_making() or get_tree().current_scene is Sea
    if press(Time.get_ticks_msec() / 1000.0, at_sea):
        end(get_tree())


## Esc was pressed at `now` (seconds), in the sea or while it loads (`at_sea`)
## or elsewhere: whether that ends the game.
func press(now: float, at_sea: bool) -> bool:
    if now - _first < SOON:
        return true
    if at_sea:
        _first = now
    return false


func _on_close_requested() -> void:
    if LoadingCover.is_making():
        end(get_tree())
    else:
        # (The window closes by itself.)
        save(get_tree())


static func end(tree: SceneTree) -> void:
    # NOTE (mristin):
    # `quit` waits for the end of the frame, which is the end of the loading:
    # up to minutes on a slow computer. Nothing is being saved while the sea is
    # made (the voyage was saved before), so the process may just stop.
    if LoadingCover.is_making():
        OS.kill(OS.get_process_id())
    else:
        save(tree)
        tree.quit()


## Save the voyage if the game is at sea.
static func save(tree: SceneTree) -> void:
    var sea := tree.current_scene as Sea
    if sea != null and sea.world != null:
        sea.save_voyage()
