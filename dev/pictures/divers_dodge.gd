extends SceneTree

## Pictures of the snorkellers (or the scuba divers) dodging Mira in the sea:
## loads a test scene (snorkel_test or divers_test), waits until Divers draws
## somebody, then swims Mira straight at the nearest at 4 m/s and takes a
## picture every `every` seconds of game time from a camera of its own, beside
## and above them, looking at the place. With --shark, Mira stays and a shark
## is sent to them instead: they flee and swim out of the water. With
## --kind=<kind> (Divers.KEEP: swimmer, mattress, carer...), at the nearest of
## that kind.
##
## Run (a window opens; the sea takes minutes to load when the machine is busy):
##   $GODOT --path . --windowed --display-driver x11 --resolution 1280x720 \
##       --script dev/pictures/divers_dodge.gd -- <prefix> [scene] [count] [every] --no-camera

var sea: Node
var prefix := "dodge"
var count := 6
var every := 1.2
var _shots := 0
var _target: Divers.Person
var _camera: Camera3D
var _next := 0.0
var _started := false
var _from := Vector3.ZERO
var _shark := false
var _kind := ""


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    prefix = args[0] if args.size() > 0 else prefix
    var scene := args[1] if args.size() > 1 and not args[1].begins_with("--") else "snorkel_test"
    if args.size() > 2 and args[2].is_valid_int():
        count = int(args[2])
    if args.size() > 3 and args[3].is_valid_float():
        every = float(args[3])
    _shark = "--shark" in args
    for arg in args:
        if arg.begins_with("--kind="):
            _kind = arg.substr(7)
    sea = (load("res://scenes/tests/sea_test/%s.tscn" % scene) as PackedScene).instantiate()
    root.add_child(sea)
    current_scene = sea


func _process(_dt: float) -> bool:
    var world: World = sea.get("world")
    var divers: Divers = sea.get("_divers")
    if world == null or divers == null:
        return false
    if not _started:
        if divers._people.is_empty():
            return false
        _start(world, divers)
        return false
    if _camera != null:
        _camera.make_current()
    if _shark:
        world.swimmer.speed = 0.0
        if world.time >= _next:
            _next = world.time + every
            _shoot()
        return _shots >= count
    # Mira swims straight at the one she was aimed at, through where it was.
    var aim := Vector2(_target.at.x, -_target.at.z)
    var step := aim - world.swimmer.position
    if step.length() > 0.5:
        world.swimmer.heading = atan2(step.x, step.y)
    world.swimmer.speed = 4.0
    if world.time >= _next:
        _next = world.time + every
        _shoot()
    return _shots >= count


func _start(world: World, divers: Divers) -> void:
    var at := world.swimmer.position
    var people: Array[Divers.Person] = []
    for group: Array in divers._people.values():
        for person: Divers.Person in group:
            if _kind == "" or person.kind == _kind:
                people.append(person)
    if people.is_empty():
        print("Nobody of kind ", _kind, " here; the nearest instead")
        for group: Array in divers._people.values():
            for person: Divers.Person in group:
                people.append(person)
    for person in people:
        if (
            _target == null
            or (
                Vector2(person.at.x, -person.at.z).distance_to(at)
                < Vector2(_target.at.x, -_target.at.z).distance_to(at)
            )
        ):
            _target = person
    # Back off to 25 m, facing it.
    var aim := Vector2(_target.at.x, -_target.at.z)
    var back := (at - aim).normalized()
    if back.length() < 0.5:
        back = Vector2.RIGHT
    world.swimmer.position = world.region.to_sea(aim + back * 25.0, 2.0)
    _camera = Camera3D.new()
    sea.add_child(_camera)
    var middle := Vector3(aim.x, 0.0, -aim.y) + Vector3(back.x, 0.0, -back.y) * 8.0
    var side := Vector3(-back.y, 0.0, -back.x)
    _camera.look_at_from_position(middle + side * 14.0 + Vector3(0.0, 9.0, 0.0), middle)
    _camera.fov = 50.0
    _camera.make_current()
    _from = Vector3(back.x, 0.0, back.y)
    _next = world.time + 0.5
    _started = true
    if _shark:
        world.sharks.send(world, aim)
    print("Aimed at ", _target.file)


func _shoot() -> void:
    await RenderingServer.frame_post_draw
    _camera.make_current()
    var image := root.get_texture().get_image()
    var path := "%s_%02d.png" % [prefix, _shots]
    image.save_png(path)
    print("Wrote ", path, " threat ", snappedf(_target.threat, 0.01), " gait ", _target.gait)
    _shots += 1
