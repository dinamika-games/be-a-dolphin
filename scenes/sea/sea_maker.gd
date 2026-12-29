class_name SeaMaker
extends RefCounted

## Makes the sea on another thread while the loading screen is shown, so that
## the main thread has only the frames to draw and the dolphin there swims on
## smoothly (LoadingCover). Without a loading screen (the tests, the test
## scenes) everything is made at once, where it is asked for.
##
## The other thread makes the nodes outside of the tree. Then they come into it
## in small pieces, a few milliseconds a frame: the whole at once would stop the
## frames again. (What is sent to the graphics card from the other thread waits
## in Godot's queue, which the main thread empties with each frame.)

## How long the nodes may come into the tree in one frame (milliseconds).
const SHARE := 5
## How long of each frame the main thread answers the other one (milliseconds).
const ANSWERING := 8
## The first frames of the sea, drawn while the dolphin is away.
const FIRST_DRAWN := 3
## A piece that takes longer than this is told in the log (--verbose; milliseconds).
const SLOW_PIECE := 30
## A node with more below it than this comes in pieces, one child after another.
const PIECE := 12
## What makes one kind of standard material another shader than the next.
const KIND_OF_MATERIAL := [
    "transparency",
    "shading_mode",
    "cull_mode",
    "blend_mode",
    "vertex_color_use_as_albedo",
    "normal_enabled",
    "emission_enabled",
    "billboard_mode",
    "texture_filter",
]

var _sea: Node = null
## What is to come into the tree: [its parent, the node].
var _pieces: Array[Array] = []
## The looks (shaders) that came into the tree: `_is_new_look`.
var _looks := {}
## The looks still to be made ready (samples), and the one drawn now.
var _cold: Array[GeometryInstance3D] = []
var _warming: GeometryInstance3D = null
var _lock := Mutex.new()
## The other thread waits for `_unseen` to be done (`do_unseen`).
var _waiting := false
var _unseen := Callable()
## All is in the tree, and the dolphin is to be away once more; it is.
var _last := false
var _is_away := false
var _go := Semaphore.new()


func _init(sea: Node) -> void:
    _sea = sea


## Do `work`, which makes the nodes and hands them to `put`. Awaited, it comes
## back when all are in the tree (at once without a loading screen).
func make(work: Callable) -> void:
    if not LoadingCover.is_making():
        work.call()
        return
    var tree := _sea.get_tree()
    var mode := _sea.process_mode
    _sea.process_mode = Node.PROCESS_MODE_DISABLED
    LoadingCover.leave_the_frames(self)
    var thread := Thread.new()
    thread.start(
        func() -> void:
            work.call()
            note_looks()
            _take_apart()
    )
    while thread.is_alive() or needs_her_away():
        _answer(thread)
        await tree.process_frame
    thread.wait_to_finish()
    # (Nothing of it is drawn yet: the first drawing of all this takes long.)
    var view := (_sea as Sea).view
    view.render_target_update_mode = SubViewport.UPDATE_DISABLED
    var since := Time.get_ticks_msec()
    for piece in _pieces:
        var from := Time.get_ticks_msec()
        (piece[0] as Node).add_child(piece[1])
        if Time.get_ticks_msec() - from > SLOW_PIECE:
            print_verbose("Slow to add: ", piece[1], ", ", Time.get_ticks_msec() - from, " ms")
        # A look never drawn before is made ready by the graphics card when it
        # is drawn first, which takes long: no two in one frame.
        if Time.get_ticks_msec() - since >= SHARE or _is_new_look(piece[1]):
            await tree.process_frame
            since = Time.get_ticks_msec()
    _pieces.clear()
    # What is drawn for the first time only now, and the rest that the sea makes
    # after this (Sea._finish): once more with the dolphin away.
    _last = true
    while not _is_away:
        await tree.process_frame
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    for k in FIRST_DRAWN:
        await tree.process_frame
    _last = false
    _sea.process_mode = mode


## The main thread does `work` when the dolphin of the loading screen is out of
## the picture, and the other thread waits for it: the few things that must be
## made where the drawing is, and stop it for a moment (the water).
func do_unseen(work: Callable) -> void:
    if _on_main_thread():
        work.call()
        return
    _unseen = work
    _waiting = true
    _go.wait()


## Go on to the next part of the sea: the looks of what is made so far are made
## ready meanwhile (`_warm_up`). Call it on the other thread, between two parts.
func note_looks() -> void:
    if _on_main_thread():
        return
    for piece in _pieces:
        var node: Node = piece[1]
        var parts: Array[Node] = [node]
        parts.append_array(node.find_children("*", "GeometryInstance3D", true, false))
        for part in parts:
            _note_looks_of(part as GeometryInstance3D)


func _note_looks_of(part: GeometryInstance3D) -> void:
    var is_new := false
    for look: Array in _looks_of(part):
        if not _looks.has(look):
            _looks[look] = true
            is_new = true
    if is_new:
        var sample := _sample_of(part)
        _lock.lock()
        _cold.append(sample)
        _lock.unlock()


## Whether something waits for the dolphin to be out of the picture.
func needs_her_away() -> bool:
    return _last or _waiting or not _cold.is_empty() or _warming != null


## The dolphin is out of the picture in this frame: do what would stop it.
func while_away() -> void:
    _is_away = _last
    if _waiting:
        _waiting = false
        _unseen.call()
        _go.post()
        return
    _warm_up()


## Draw the next look for the first time, tiny, before the camera of the sea: the
## graphics card makes its shader ready then, which takes it up to half a second.
func _warm_up() -> void:
    if _warming != null:
        _warming.queue_free()
        _warming = null
    _lock.lock()
    if not _cold.is_empty():
        _warming = _cold.pop_front()
    _lock.unlock()
    if _warming != null:
        (_sea as Sea).view.add_child(_warming)


## The same look as `part`, a metre large, five metres before a camera at 0.
static func _sample_of(part: GeometryInstance3D) -> GeometryInstance3D:
    var sample: GeometryInstance3D = null
    var mesh: Mesh = null
    if part is MultiMeshInstance3D:
        var from := (part as MultiMeshInstance3D).multimesh
        mesh = from.mesh
        var one := MultiMesh.new()
        one.transform_format = from.transform_format
        one.use_colors = from.use_colors
        one.use_custom_data = from.use_custom_data
        one.mesh = mesh
        one.instance_count = 1
        one.set_instance_transform(0, Transform3D.IDENTITY)
        var many := MultiMeshInstance3D.new()
        many.multimesh = one
        sample = many
    else:
        mesh = (part as MeshInstance3D).mesh
        var single := MeshInstance3D.new()
        single.mesh = mesh
        for k in mesh.get_surface_count():
            single.set_surface_override_material(
                k, (part as MeshInstance3D).get_surface_override_material(k)
            )
        sample = single
    sample.material_override = part.material_override
    sample.cast_shadow = part.cast_shadow
    var box := mesh.get_aabb()
    var size := 1.0 / maxf(box.get_longest_axis_size(), 0.01)
    sample.scale = Vector3.ONE * size
    sample.position = Vector3(0.0, 0.0, -5.0) - box.get_center() * size
    return sample


## The rest of this frame for the other thread: whatever it sends to the graphics
## card is done now, and its questions (what a mesh is made of) are answered. Once
## a frame would do, but it would wait for the next one with each question.
func _answer(thread: Thread) -> void:
    var from := Time.get_ticks_usec()
    while thread.is_alive() and Time.get_ticks_usec() - from < ANSWERING * 1000:
        RenderingServer.force_sync()
        OS.delay_usec(100)


## The sea gets the child `node` as soon as possible, done with on the other thread.
func put_now(node: Node) -> void:
    if _on_main_thread():
        _sea.add_child(node)
    else:
        _sea.add_child.call_deferred(node)


## The sea gets the child `node`: now, or when all is made.
func put(node: Node) -> void:
    if _on_main_thread():
        _sea.add_child(node)
    else:
        _pieces.append([_sea, node])


static func _on_main_thread() -> bool:
    return OS.get_thread_caller_id() == OS.get_main_thread_id()


## Whether the picture of `noise` is made. On another thread, wait for it (the
## main thread goes on and gets it); on the main thread, the caller has to await
## its change.
static func wait_for(noise: NoiseTexture2D) -> bool:
    while noise.get_image() == null:
        if _on_main_thread():
            return false
        OS.delay_msec(2)
    return true


## Whether `node` is drawn by a shader (or a kind of standard material) that no
## node before it had.
func _is_new_look(node: Node) -> bool:
    var is_new := false
    for part: Node in [node] + node.find_children("*", "GeometryInstance3D", true, false):
        for look: Array in _looks_of(part as GeometryInstance3D):
            if not _looks.has(look):
                _looks[look] = true
                is_new = true
    return is_new


static func _looks_of(part: GeometryInstance3D) -> Array[Array]:
    if part == null:
        return []
    var mesh: Mesh = null
    if part is MeshInstance3D:
        mesh = (part as MeshInstance3D).mesh
    elif part is MultiMeshInstance3D and (part as MultiMeshInstance3D).multimesh != null:
        mesh = (part as MultiMeshInstance3D).multimesh.mesh
    var materials: Array[Material] = [part.material_override]
    if mesh != null and part.material_override == null:
        for k in mesh.get_surface_count():
            var own: Material = null
            if part is MeshInstance3D:
                own = (part as MeshInstance3D).get_surface_override_material(k)
            materials.append(own if own != null else mesh.surface_get_material(k))
    var looks: Array[Array] = []
    for material in materials:
        if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
            looks.append([(material as ShaderMaterial).shader.get_rid(), part.get_class()])
        elif material is BaseMaterial3D:
            # (Godot writes one shader for all standard materials with the same
            # of these.)
            var base := material as BaseMaterial3D
            var kind := [part.get_class()]
            for property: String in KIND_OF_MATERIAL:
                kind.append(base.get(property))
            looks.append(kind)
    return looks


## Take the nodes apart into pieces of at most PIECE, the parents first.
func _take_apart() -> void:
    var whole := _pieces
    _pieces = []
    for piece in whole:
        _take_apart_node(piece[0], piece[1])


func _take_apart_node(parent: Node, node: Node) -> void:
    _pieces.append([parent, node])
    # (An imported model stays whole: its nodes know one another.)
    if node.scene_file_path != "" or _count(node) <= PIECE:
        return
    for child in node.get_children():
        node.remove_child(child)
        _take_apart_node(node, child)


static func _count(node: Node) -> int:
    var count := 1
    for child in node.get_children():
        count += _count(child)
    return count
