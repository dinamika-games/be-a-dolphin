extends "res://dev/rules/rule_test.gd"

## The loading screen, the size of the pictures and the way out (LoadingCover,
## DrawnSize, Leave):
##
## * the sizes go down to 640 x 360 in the shape of the screen, and the one
##   remembered comes back (and nonsense in the settings does no harm);
## * slow frames shrink the sea step by step to the smallest size, which is
##   remembered; the first frames and a single long one do not; fast ones for
##   long enlarge it again; a test scene leaves the settings alone;
## * dear frames shrink the picture of the loading screen, step by step to the
##   smallest, cheap ones leave it, and the drawing keeps to its share;
## * the pictures of the dolphin run on without a jump from the beat of the
##   tail into the leap and back;
## * work on other threads is all done, and its ticks draw nothing there;
## * the other thread gives way to a late frame, once and not for long (no frames
##   come while the window is not shown), and the main thread never waits for itself;
## * the land kept on the disk comes back as it was, and only under its key;
## * the story of the pods is told from its first picture to its last, which names
##   the player's dolphin, and the bubbles fill evenly with it; a sea made sooner
##   stands still until then; no other loading tells it;
## * Esc twice, soon after one another, ends the game; not once, not slowly,
##   and not on the start screen.
##
## Run with `godot --headless --path . --script dev/rules/test_loading.gd -- --no-camera`.

const SETTINGS := "user://test_loading.cfg"


func _initialize() -> void:
    _run()


func _run() -> void:
    await tree().process_frame
    Languages.settings_path = SETTINGS
    DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
    _check_sizes()
    _check_keeper()
    var cover := LoadingCover.open(tree(), "Diving in...", "")
    _check_shrinking(cover)
    _check_pictures(cover)
    _check_threads()
    _check_giving_way(cover)
    _check_store()
    _check_leaving()
    _expect((cover.get("_story") as Array).is_empty(), "no story at the other loadings")
    _expect(cover.is_told(0.0), "without a story there is nothing to wait for")
    cover.free()
    _check_story()
    _expect(not LoadingCover.is_making(), "no cover, nothing is being made")
    _expect(not tree().root.gui_disable_input, "the input is back after the loading")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
    Languages.settings_path = Languages.SETTINGS
    print("test_loading: ", "OK" if failures == 0 else "%d failures" % failures)
    finish()


func _expect(right: bool, what: String) -> void:
    if not right:
        failures += 1
        push_error("Failed: " + what)


func _check_sizes() -> void:
    var full := LoadingCover.SCREEN
    _expect(DrawnSize.of(full, 0) == Vector2i(1920, 1080), "the first size is the full one")
    _expect(DrawnSize.of(full, DrawnSize.LAST) == Vector2i(640, 360), "the last is 640 x 360")
    _expect(DrawnSize.LAST == DrawnSize.WIDTHS.size() - 1, "LAST is the last width")
    _expect(DrawnSize.remembered("sea") == 0, "nothing remembered: the full size")
    DrawnSize.remember("sea", 3)
    _expect(DrawnSize.remembered("sea") == 3, "the size is remembered")
    _expect(DrawnSize.remembered("loading") == 0, "each has a size of its own")
    DrawnSize.remember("sea", 99)
    _expect(DrawnSize.remembered("sea") == DrawnSize.LAST, "a wrong size does no harm")


func _check_keeper() -> void:
    DrawnSize.remember("sea", 0)
    var keeper := FrameKeeper.new(true)
    var changes := 0
    for k in 12:
        changes += int(keeper.step(0.25))
    _expect(changes == 0, "the first frames do not count")
    keeper.step(5.0)
    _expect(keeper.level == 0, "nor does a single long one")
    for k in 400:
        changes += int(keeper.step(0.05))
    _expect(changes == DrawnSize.LAST and keeper.level == DrawnSize.LAST, "slow: to the smallest")
    _expect(FrameKeeper.new(true).level == DrawnSize.LAST, "the size is remembered")
    _expect(FrameKeeper.new(false).level == 0, "a test scene starts at the full size")
    for k in 60 * 21:
        keeper.step(1.0 / 60.0)
    _expect(keeper.level == DrawnSize.LAST - 1, "fast for long: one size larger")
    DrawnSize.remember("sea", 0)


func _check_shrinking(cover: LoadingCover) -> void:
    var picture: SubViewport = cover.get("_picture")
    for k in LoadingCover.MEASURED * 3:
        cover.call("_measure", 0.001, LoadingCover.FRAME)
    _expect(picture.size == Vector2i(1920, 1080), "cheap frames stay large")
    var before := picture.size.x
    for level in DrawnSize.LAST:
        for k in LoadingCover.MEASURED:
            cover.call("_measure", 0.1, LoadingCover.FRAME)
        _expect(picture.size.x < before, "dear frames shrink the picture")
        before = picture.size.x
    cover.call("_measure", 0.1, LoadingCover.FRAME)
    _expect(picture.size == Vector2i(640, 360), "down to the smallest, no further")
    var wait: float = cover.get("_wait")
    _expect(is_equal_approx(wait, LoadingCover.SLOWEST), "dear frames come less often")


func _check_pictures(cover: LoadingCover) -> void:
    var frames := LoadingCover.SHEET_FRAMES
    var last := -1
    var x := -200.0
    while x < 2120.0:
        var frame := int(cover.call("_frame_at", x))
        _expect(frame >= 0 and frame < 2 * frames, "a picture of the sheet at %d" % x)
        if last >= 0 and frame != last:
            # The next one, or from the last of a row to the first of a row.
            var next := frame == last + 1 and frame != frames
            var over := last % frames == frames - 1 and frame % frames == 0
            _expect(next or over, "the picture %d follows %d at %d" % [frame, last, x])
        last = frame
        x += 1.0


func _check_threads() -> void:
    var done: Array[int] = []
    done.resize(200)
    var work := func(k: int) -> void:
        LoadingCover.tick()
        LoadingCover.stage("trees")
        done[k] = k + 1
    LoadingCover.all_while_ticking(work, done.size())
    var all := true
    for k in done.size():
        all = all and done[k] == k + 1
    _expect(all, "all the work is done")
    LoadingCover.all_while_ticking(work, 0)
    _expect(LoadingCover.while_ticking(func() -> int: return 42) == 42, "the result comes back")


func _check_giving_way(cover: LoadingCover) -> void:
    cover.set("_left", true)
    cover.set("_drawn", Time.get_ticks_msec() - LoadingCover.LATE)
    # (How long two ticks one after the other take: milliseconds.)
    var ticks := func() -> Array[int]:
        var took: Array[int] = []
        for k in 2:
            var from := Time.get_ticks_msec()
            LoadingCover.tick()
            took.append(Time.get_ticks_msec() - from)
        return took
    var here: Array[int] = ticks.call()
    _expect(here[0] < 20, "the main thread does not wait for itself")
    var thread := Thread.new()
    thread.start(ticks)
    var there: Array[int] = thread.wait_to_finish()
    _expect(there[0] >= 20, "the other thread gives way to a late frame")
    _expect(there[0] < 1000, "but not for long")
    _expect(there[1] < 20, "and once for each frame")
    cover.set("_left", false)


func _check_store() -> void:
    LandStore.directory = "user://test_land"
    var made := [{"ring": PackedVector2Array([Vector2(1.5, 2.0)]), "tiles": [[1, null]]}]
    var scripts: Array[String] = ["res://scenes/sea/view/islands.gd"]
    var key := LandStore.key_of([1, 2], scripts)
    _expect(key == LandStore.key_of([1, 2], scripts), "the key stays the same")
    _expect(key != LandStore.key_of([1, 3], scripts), "other land, another key")
    _expect(LandStore.read("here", key).is_empty(), "nothing kept yet")
    LandStore.write("here", key, made)
    _expect(LandStore.read("here", key) == made, "the land comes back as it was")
    _expect(LandStore.read("here", "other").is_empty(), "not under another key")
    var place := ProjectSettings.globalize_path(LandStore.directory)
    DirAccess.remove_absolute(place + "/here.bin")
    DirAccess.remove_absolute(place)
    LandStore.directory = LandStore.DIRECTORY


func _check_story() -> void:
    var before := Session.current
    var player := Session.new_player(0)
    player["name"] = "Kalypso"
    var players: Array[Dictionary] = [player]
    Session.current = Session.make(players)
    var cover := LoadingCover.open(tree(), "Diving in...", "", true)
    var parts: Array[Node2D] = cover.get("_story")
    var count := LoadingCover.STORY.size()
    _expect(parts.size() == count, "every part of the story is there")
    for k in count:
        _expect(parts[k].get_child_count() == 3, "the part %d has its picture and line" % (k + 1))
        cover.call("_tell", (k + 0.5) * LoadingCover.STORY_TIME)
        for other in count:
            var is_shown := parts[other].scale == Vector2.ONE
            _expect(is_shown == (other == k), "only the part %d shows in its time" % (k + 1))
        _expect(is_equal_approx(parts[k].modulate.a, 1.0), "the part %d is clear" % (k + 1))
        # As many bubbles with each picture.
        var filled := cover.progress(k * LoadingCover.STORY_TIME)
        _expect(is_equal_approx(filled, float(k) / count), "the bubbles fill evenly")
    var last := parts[count - 1].get_child(2) as Label
    _expect("Kalypso" in last.text, "the last line names the dolphin: " + last.text)
    _expect(not "{" in last.text, "nothing is left to fill in: " + last.text)
    var whole := count * LoadingCover.STORY_TIME
    _expect(not cover.is_told(whole - 0.1), "the screen stays until the story is told")
    _expect(cover.is_told(whole), "and no longer")
    cover.call("_tell", whole + 60.0)
    _expect(is_equal_approx(parts[count - 1].modulate.a, 1.0), "a slow sea: the last one stays")
    _expect(cover.progress(whole + 60.0) < 1.0, "and the bubbles are not all full")
    # The sea waits, and goes on after it.
    var scene := Node.new()
    cover.call("_hold", scene)
    _expect(scene.process_mode == Node.PROCESS_MODE_DISABLED, "the sea waits for the story")
    cover.call("_release")
    _expect(scene.process_mode == Node.PROCESS_MODE_INHERIT, "and goes on")
    scene.free()
    cover.free()
    Session.current = before


func _check_leaving() -> void:
    var leave := Leave.new()
    _expect(not leave.press(10.0, true), "one Esc does not end the game")
    _expect(leave.press(11.0, false), "a second one soon after does, even on the start screen")
    leave = Leave.new()
    leave.press(10.0, true)
    _expect(not leave.press(20.0, true), "slowly one after the other, no")
    _expect(leave.press(20.5, true), "but the last two count")
    leave = Leave.new()
    leave.press(10.0, false)
    _expect(not leave.press(10.5, false), "on the start screen Esc goes back page by page")
    leave.free()
