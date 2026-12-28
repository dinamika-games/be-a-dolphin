extends SceneTree

## Pictures of the currents, the boosts, the pod asleep at night and the
## partner's level cards, in the two players' test scene (Lošinj):
##
## * `current`: both dolphins put at the start of a current, swimming along it;
## * `boost`: Mira just before a boost, then with swift and sonar on;
## * `night`: late evening by the pod's bay, Luna's question, the night
##   passing and the break card;
## * `cards`: the partner's new level and its cards.
##
## Run (a window opens; the sea takes minutes to load when the machine is busy):
##   $GODOT --path . --windowed --display-driver x11 --resolution 1920x1080 \
##       --script dev/pictures/boosts_preview.gd -- <prefix> <what> --no-camera

var sea: Node
var prefix := "boosts"
var what := "current"
var _step := 0
var _wait_until := -1.0
var _shots := 0


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    prefix = args[0] if args.size() > 0 else prefix
    what = args[1] if args.size() > 1 else what
    sea = (load("res://scenes/tests/sea_test/two_players_test.tscn") as PackedScene).instantiate()
    root.add_child(sea)
    current_scene = sea


func _process(_dt: float) -> bool:
    var world: World = sea.get("world")
    if world == null or world.partner == null or sea.get("_hud") == null:
        return false
    if _wait_until >= 0.0 and world.time < _wait_until:
        return false
    var shots := {"current": _current, "boost": _boost, "night": _night, "cards": _cards}
    return (shots.get(what, func(_w: World) -> bool: return true) as Callable).call(world)


func _current(world: World) -> bool:
    match _step:
        0:
            var lane := world.currents.lanes[0]
            var way := (lane[1] - lane[0]).normalized()
            _put(world, lane[0] + way * 20.0, way)
            world.swimmer.add_boost(0.6)
            world.partner.swimmer.add_boost(0.6)
            _wait(4.0)
        1:
            _shoot()
            _wait(4.0)
        2:
            _shoot()
            return true
    _step += 1
    return false


func _boost(world: World) -> bool:
    match _step:
        0:
            var spot: Dictionary = world.boosts.spots[0]
            var at: Vector2 = spot["at"]
            var from := world.region.to_sea(at + Vector2(0.0, -30.0), 6.0)
            _put(world, from, (at - from).normalized())
            world.swimmer.boost = 0.0
            world.partner.swimmer.boost = 0.0
            _wait(1.0)
        1:
            _shoot()
            world.boosts.active["swift"] = 50.0
            world.boosts.active["sonar"] = 40.0
            world.swimmer.add_boost(0.7)
            world.partner.swimmer.add_boost(0.7)
            _wait(3.0)
        2:
            _shoot()
            return true
    _step += 1
    return false


func _night(world: World) -> bool:
    match _step:
        0:
            world.weather.clock = 0.88
            _wait(0.5)
        1:
            var bay := world.pod_sleep.bay
            _put(world, world.region.to_sea(bay + Vector2(30.0, -20.0), 6.0), Vector2(-0.8, 0.6))
            world.swimmer.boost = 0.0
            _wait(6.0)
        2:
            _shoot()
            if world.conversation == null:
                _wait(3.0)
                return false
            world.conversation.index = world.conversation.lines.size()
            _wait(1.0)
        3:
            _shoot()
            if world.conversation != null:
                world.conversation.chosen = 1
            _wait(0.4)
        4:
            _shoot()
            _wait(4.0)
        5:
            _shoot()
            return true
    _step += 1
    return false


func _cards(world: World) -> bool:
    match _step:
        0:
            world.partner.experience.add(Experience.needed(1) + 1)
            _wait(1.0)
        1:
            if world.conversation != null:
                world.conversation.index = world.conversation.lines.size()
            _wait(1.5)
        2:
            _shoot()
            return true
    _step += 1
    return false


func _put(world: World, at: Vector2, way: Vector2) -> void:
    world.swimmer.position = at
    world.swimmer.heading = atan2(way.x, way.y)
    var side := Vector2(way.y, -way.x) * 6.0
    world.partner.swimmer.position = world.region.to_sea(at + side, 4.0)
    world.partner.swimmer.heading = world.swimmer.heading


func _wait(seconds: float) -> void:
    var world: World = sea.get("world")
    _wait_until = world.time + seconds


func _shoot() -> void:
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var path := "%s_%s_%02d.png" % [prefix, what, _shots]
    image.save_png(path)
    print("Wrote ", path)
    _shots += 1
