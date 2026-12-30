class_name SmallLife
extends Node3D

## The small life of the sea, drawn: the jellyfish (their tentacles moved by
## the water, JellyRig), the seahorses, the pen shells, the lobsters (on
## rigged legs, LobsterRig), the colonies of sea fans and the crevices of the
## rocky bottom. Each kind is one or a
## few MultiMeshes of its made model, with a shader of its own; the rules are
## in Drifters.

## The jellyfish and the seahorses are drawn this near, this many times their
## real size (they would be specks), at these depths.
const DRIFTERS_DRAWN_TO := 150.0
const JELLY_SIZE := 5.0
const JELLY_DEPTH := -0.45
const SEAHORSE_SIZE := 5.0
const SEAHORSE_DEPTH := -0.6
## The pen shells are drawn bigger too (they are 0.8 m), sunk this deep in
## the sand, veiled by the sea above them as if this deep were all of it.
const PEN_SHELL_SIZE := 1.6
const PEN_SHELL_SUNK := 0.35
const PEN_SHELL_HIDDEN_AT := 9.0
## The lobsters are drawn bigger too (they are 0.4 m, and 0.6 m with the
## antennae); their feet are this far below the model's middle.
const LOBSTER_SIZE := 2.2
const LOBSTER_FEET := 0.144
## The sea fans: drawn twice their size, as high as this (in metres, before),
## with their colour forms as often as these, nearer than this.
const GORGONIAN_SIZE := 2.4
## A colony grows this many fans from one foot, turned every way, each
## leaning out of upright this much at most (radians); the first is the
## biggest, the others smaller by up to this share.
const GORGONIAN_FANS := Vector2i(3, 5)
const GORGONIAN_LEAN := 0.4
const GORGONIAN_SMALLER := 0.45
const GORGONIAN_HEIGHT := Vector2(0.5, 1.0)
const GORGONIAN_FORMS := {0.1: 0.4, 0.65: 0.35, 0.35: 0.15, 0.9: 0.1}
const GORGONIANS_DRAWN_TO := 140.0
## ... but gone in the haze of the sea already here (sea_fog.gdshaderinc): the
## distance above is that to the middle of a whole wall of them.
const GORGONIANS_SEEN_TO := 120.0
## The crevices of the rocky bottom (where a conger could live), mixed at
## random: this many where the sea fans and the lobsters live, within this
## reach, where the sea is no deeper than this and covers them by this much.
const CREVICES := [
    "eel_crevice", "eel_crevice_2", "eel_crevice_3", "eel_crevice_4", "eel_crevice_6"
]
const CREVICES_AT := 4
const CREVICE_SPREAD := 90.0
const CREVICE_DEEPEST := 7.0
const CREVICE_COVER := 0.6
## They keep this far from the coast (the high cliffs stand 3.5 m out).
const CREVICE_OFF := 8.0
const CREVICE_SHADER := preload("res://scenes/sea/view/crevice.gdshader")
## The octopuses of the rocky bottom (the variants of Oki's model), each
## living in a crevice: as big as this (across) and drawn this many times
## bigger, standing this far above the bed, foraging this far from its den,
## resting this long between, hiding this long when Mira rushes by (as Oki
## does); moved near Mira, the farther ones less often.
const OCTOPUSES := ["octopus_2", "octopus_3", "octopus_4", "octopus_5", "octopus_6"]
const OCTOPUS_ACROSS := 0.6
const OCTOPUS_ABOVE_BED := 0.05
const OCTOPUS_SIZE := 2.0
const OCTOPUS_FORAGES := 6.0
const OCTOPUS_RESTS := Vector2(8.0, 25.0)
const OCTOPUS_HIDES := 8.0
const OCTOPUSES_MOVED_WITHIN := 60.0
const OCTOPUSES_DRAWN_TO := 110.0
const OCTOPUS_SHADER := preload("res://scenes/sea/view/octopus.gdshader")
## The homes of the characters of the rocky bottom: a conger's cave (a
## crevice made this much bigger, the conger looking out of its mouth this
## far out of it, this high over the bed) and an octopus's rock (a flat
## crevice made this much bigger, the octopus on top of it, this far down
## into its top).
## The weevers (assets/models/weevers/): drawn this many times their size
## (they are 0.3 m: a danger must be seen from the surface), lying in the sand
## with this share of their height above it, the black spines up.
const WEEVERS := "weevers/weever_%02d"
const WEEVER_SIZE := 4.5
const WEEVER_SHOWS := 0.85
const CAVE := "eel_crevice"
const CAVE_SIZE := 1.8
const CAVE_MOUTH := 0.8
const CAVE_MOUTH_UP := 0.3
const ROCK := "eel_crevice_2"
const ROCK_SIZE := 1.5
const ROCK_SINK := 0.12

var world: World
## The camera of the 3D view (sea.gd), to size the tentacles on the screen.
var camera: Camera3D
## Where the crevices lie (_build_crevices).
var crevices: Array[Vector2] = []
## The octopuses of the crevices (_build_octopuses).
var octopuses: Array[OctopusMotion] = []
## The homes of the characters of the rocky bottom (_build_homes), by their
## id: where each is drawn ("at", on the plane of the rules), how high ("y")
## and which way it looks ("yaw", the rotation of its view).
var homes: Dictionary = {}
var _jelly_view: MultiMeshInstance3D
var _seahorse_view: MultiMeshInstance3D
var _pen_shell_view: MultiMeshInstance3D
var _lobster_view: MultiMeshInstance3D
var _jelly_rig: JellyRig
var _mira_was := Vector2.INF
## The octopuses' dens, rests and hiding left (seconds).
var _bed_noise: Image = null
var _octopus_dens := PackedVector2Array()
var _octopus_rests := PackedFloat32Array()
var _octopus_hides := PackedFloat32Array()
var _octopus_rng := RandomNumberGenerator.new()
var _octopus_frame := 0


func build(of: World) -> void:
    world = of
    _jelly_view = _drifter_view("jellyfish", "jellyfish", world.drifters.jellies.size(), 1)
    _build_pen_shells()
    _build_lobsters()
    _build_gorgonians()
    _build_crevices()
    _build_weevers()
    _build_octopuses()
    _build_homes()
    if _jelly_view != null:
        # The tentacles hang on a rig, moved by the water (JellyRig).
        _jelly_rig = JellyRig.new(_jelly_view.multimesh.mesh)
        _jelly_view.multimesh.mesh = _jelly_rig.mesh
        var material := _jelly_view.material_override as ShaderMaterial
        material.set_shader_parameter("sim", _jelly_rig.texture)
        material.set_shader_parameter("chain_length", _jelly_rig.chain_length)
    _seahorse_view = _drifter_view("seahorse", "seahorse", world.drifters.seahorses.size(), 1)


func draw(dt: float) -> void:
    _draw_drifters(dt)
    _move_octopuses(dt)


## A view of many jellyfish or seahorses: their made model, moved by a shader
## of its own (a phase for each in its custom data); null if not made.
func _drifter_view(file: String, shader: String, count: int, priority: int) -> MultiMeshInstance3D:
    var mesh := Models.made_mesh(file)
    if mesh == null or count == 0:
        return null
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/%s.gdshader" % shader)
    material.set_shader_parameter("atlas", Models.made_texture(mesh))
    material.render_priority = priority
    material.set_shader_parameter("seen_from_mira", DRIFTERS_DRAWN_TO)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = mesh
    multimesh.instance_count = count
    multimesh.visible_instance_count = 0
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.material_override = material
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # The shader moves the tentacles out of the model's box.
    view.extra_cull_margin = 1.0
    add_child(view)
    return view


## The jellyfish drift and rise and sink slowly, tilting; the seahorses hang
## in the grass, turning a little.
func _draw_drifters(dt: float) -> void:
    var at := world.swimmer.position
    var time := world.time
    var drifters := world.drifters
    if _jelly_view != null:
        _draw_jellies(dt)
    if _lobster_view != null:
        _draw_lobsters()
    if _seahorse_view != null:
        var count := 0
        for k in drifters.seahorses.size():
            var seahorse := drifters.seahorses[k]
            if seahorse.distance_to(at) > DRIFTERS_DRAWN_TO:
                continue
            var phase := drifters.seahorse_phases[k]
            var turn := phase * TAU + sin(time * 0.2 + phase * 5.0) * 0.6
            var basis := Basis(Vector3.UP, turn).scaled_local(Vector3.ONE * SEAHORSE_SIZE)
            var depth := SEAHORSE_DEPTH + 0.08 * sin(time * 0.8 + phase * 6.0)
            _seahorse_view.multimesh.set_instance_transform(
                count, Transform3D(basis, Vector3(seahorse.x, depth, -seahorse.y))
            )
            _seahorse_view.multimesh.set_instance_custom_data(count, Color(phase, 0, 0, 0))
            count += 1
        _seahorse_view.multimesh.visible_instance_count = count


## The sea fans stand still, a view for each place (so that the far ones are
## not drawn); each has its own seed, size, shape and colour form.
func _build_gorgonians() -> void:
    var drifters := world.drifters
    var mesh := Models.made_mesh("gorgonian")
    if mesh == null or drifters.gorgonians.is_empty():
        return
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/gorgonian.gdshader")
    material.set_shader_parameter("atlas", Models.made_texture(mesh))
    material.set_shader_parameter("height", mesh.get_aabb().size.y)
    material.set_shader_parameter("seen_to", GORGONIANS_SEEN_TO)
    material.render_priority = 1
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    var places := {}
    for k in drifters.gorgonians.size():
        var place := drifters.gorgonian_places[k]
        if not places.has(place):
            places[place] = []
        (places[place] as Array).append(k)
    for place: int in places:
        var members: Array = places[place]
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_custom_data = true
        multimesh.mesh = mesh
        var fans: Array[Transform3D] = []
        var looks: Array[Color] = []
        for k: int in members:
            var at := drifters.gorgonians[k]
            var depth := drifters.gorgonian_depths[k]
            var foot := Vector3(at.x, -depth - 0.05, -at.y)
            var size := (
                rng.randf_range(GORGONIAN_HEIGHT.x, GORGONIAN_HEIGHT.y)
                * GORGONIAN_SIZE
                / mesh.get_aabb().size.y
            )
            # A colony is of one colour form.
            var form := _pick_form(rng)
            var veil := clampf(depth / PEN_SHELL_HIDDEN_AT, 0.25, 0.85)
            var count := rng.randi_range(GORGONIAN_FANS.x, GORGONIAN_FANS.y)
            var turn := drifters.gorgonian_facings[k]
            for f in count:
                # Turned every way round the foot, each leaning a little.
                var yaw := turn + PI * (float(f) + rng.randf_range(-0.25, 0.25)) / count
                var lean := Basis(Vector3.BACK, rng.randf_range(-GORGONIAN_LEAN, GORGONIAN_LEAN))
                var own := size * (1.0 if f == 0 else rng.randf_range(1.0 - GORGONIAN_SMALLER, 0.9))
                var wide := rng.randf_range(0.8, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0)
                var basis := (Basis(Vector3.UP, yaw) * lean).scaled_local(
                    Vector3(own, own, own * wide)
                )
                fans.append(Transform3D(basis, foot))
                looks.append(Color(rng.randf(), form, veil, 0.0))
        multimesh.instance_count = fans.size()
        for n in fans.size():
            multimesh.set_instance_transform(n, fans[n])
            multimesh.set_instance_custom_data(n, looks[n])
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.material_override = material
        view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        view.extra_cull_margin = 1.0
        view.visibility_range_end = GORGONIANS_DRAWN_TO
        add_child(view)


func _pick_form(rng: RandomNumberGenerator) -> float:
    var roll := rng.randf()
    for form: float in GORGONIAN_FORMS:
        roll -= float(GORGONIAN_FORMS[form])
        if roll <= 0.0:
            return form
    return 0.1


## The crevices (CREVICES) on the rocky bottom of the places of the sea fans
## and the lobsters, the shallowest of a few tries, their mouths to the open
## sea, drawn over the water and veiled by it (crevice.gdshader).
## The weevers in the sand, each one of the made variants, where the rules
## put them (Drifters).
func _build_weevers() -> void:
    var drifters := world.drifters
    for k in drifters.weevers.size():
        var file := WEEVERS % (2 + k % 5)
        var path := "%s/%s.glb" % [Models.DIRECTORY, file]
        if not ResourceLoader.exists(path):
            return
        var model: Node3D = (load(path) as PackedScene).instantiate()
        WaterModels.over_water(model, CREVICE_SHADER)
        var at := drifters.weevers[k]
        var low := 0.0
        var high := 0.0
        for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
            var box := mesh.transform * mesh.get_aabb()
            low = minf(low, box.position.y)
            high = maxf(high, box.end.y)
        model.scale = Vector3.ONE * WEEVER_SIZE
        var up := bed_y(at) - (low + (high - low) * (1.0 - WEEVER_SHOWS)) * WEEVER_SIZE
        model.position = Vector3(at.x, up, -at.y)
        # The model faces +Z; heading 0 is north (-Z).
        model.rotation.y = PI - drifters.weever_headings[k]
        add_child(model)


func _build_crevices() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 31
    var region := world.region
    var places: Array[String] = []
    for place: String in world.data.gorgonians.keys() + world.data.lobsters.keys():
        if region.has_place(place) and not places.has(place):
            places.append(place)
    for place in places:
        var around := region.place(place)
        for k in CREVICES_AT:
            var file: String = CREVICES[rng.randi_range(0, CREVICES.size() - 1)]
            var made := Models.made_mesh(file)
            if made == null:
                continue
            var high := made.get_aabb().end.y
            # The shallowest of a few tries that still covers it.
            var best := Vector2.INF
            for attempt in 8:
                var p := region.to_sea(
                    (
                        around
                        + Vector2.from_angle(rng.randf() * TAU) * CREVICE_SPREAD * sqrt(rng.randf())
                    ),
                    CREVICE_OFF
                )
                var deep_there := region.depth(p)
                if deep_there < high + CREVICE_COVER or deep_there > CREVICE_DEEPEST:
                    continue
                if best == Vector2.INF or deep_there < region.depth(best):
                    best = p
            if best == Vector2.INF:
                continue
            var deep := region.depth(best)
            var crevice := WaterModels.sunken(file)
            var out := region.away_from_coast(best)
            crevice.position = Vector3(best.x, bed_y(best) - 0.1, -best.y)
            crevice.rotation.y = atan2(out.x, -out.y) + rng.randf_range(-0.6, 0.6)
            for mesh: MeshInstance3D in crevice.find_children("*", "MeshInstance3D"):
                mesh.visibility_range_end = GORGONIANS_DRAWN_TO
                # Over the water, veiled by it (crevice.gdshader).
                for surface in mesh.mesh.get_surface_count():
                    var material := mesh.get_surface_override_material(surface) as ShaderMaterial
                    material.shader = CREVICE_SHADER
                    material.set_shader_parameter("seen_to", GORGONIANS_SEEN_TO)
                    material.render_priority = 1
            add_child(crevice)
            crevices.append(best)


## A cave for each conger (Jegi) and a rock for each octopus (Oki) of the
## characters, where they live (they stay at home), drawn as the crevices are.
func _build_homes() -> void:
    for creature in world.creatures:
        if creature.kind not in ["eel", "octopus"] or creature.id == "":
            continue
        var at := creature.position
        var out := world.region.away_from_coast(at)
        var yaw := atan2(out.x, -out.y)
        var cave := creature.kind == "eel"
        var file := CAVE if cave else ROCK
        var made := Models.made_mesh(file)
        var home := WaterModels.sunken(file)
        if made == null or home == null:
            continue
        var size := CAVE_SIZE if cave else ROCK_SIZE
        var box := made.get_aabb()
        var bed := bed_y(at)
        home.scale = Vector3.ONE * size
        home.position = Vector3(at.x, bed - 0.1, -at.y)
        home.rotation.y = yaw
        for mesh: MeshInstance3D in home.find_children("*", "MeshInstance3D"):
            mesh.visibility_range_end = GORGONIANS_DRAWN_TO
            for surface in mesh.mesh.get_surface_count():
                var material := mesh.get_surface_override_material(surface) as ShaderMaterial
                material.shader = CREVICE_SHADER
                material.set_shader_parameter("seen_to", GORGONIANS_SEEN_TO)
                material.render_priority = 1
        add_child(home)
        if cave:
            # Its head out of the mouth, the rest of it in the dark.
            var mouth := at + out * (box.end.z * size - CAVE_MOUTH)
            homes[creature.id] = {"at": mouth, "y": bed + CAVE_MOUTH_UP, "yaw": yaw}
        else:
            homes[creature.id] = {
                "at": at, "y": bed + box.end.y * size - ROCK_SINK, "yaw": yaw + PI
            }


## An octopus at the mouth of each of the first crevices of each place (its
## den), as many as there are models.
func _build_octopuses() -> void:
    _octopus_rng.seed = 41
    var dens: Array[Vector2] = []
    # One crevice of each place first, then the others.
    for round_of in 2:
        for k in crevices.size():
            if dens.size() < OCTOPUSES.size() and (k % CREVICES_AT == 0) == (round_of == 0):
                dens.append(crevices[k])
    for k in dens.size():
        var file: String = OCTOPUSES[k]
        if not ResourceLoader.exists("%s/%s.glb" % [Models.DIRECTORY, file]):
            continue
        var motion := OctopusMotion.new(file, OCTOPUS_ACROSS * OCTOPUS_SIZE, 100 + k)
        motion.use_shader(OCTOPUS_SHADER, OCTOPUSES_DRAWN_TO * 0.95)
        var out := world.region.away_from_coast(dens[k])
        var den := dens[k] + out * 1.4
        motion.position = den
        motion.heading = atan2(out.x, out.y)
        motion.floor_y = _floor_at(den)
        for mesh: MeshInstance3D in motion.node.find_children("*", "MeshInstance3D", true, false):
            mesh.visibility_range_end = OCTOPUSES_DRAWN_TO
        add_child(motion.node)
        motion.update(0.0)
        octopuses.append(motion)
        _octopus_dens.append(den)
        _octopus_rests.append(_octopus_rng.randf_range(OCTOPUS_RESTS.x, OCTOPUS_RESTS.y))
        _octopus_hides.append(0.0)


## The octopuses forage: rest, crawl a few metres from the den, rest, and
## go home; they hide when Mira rushes near.
func _move_octopuses(dt: float) -> void:
    _octopus_frame += 1
    var mira := world.swimmer.position
    # Startled as Oki is (World._step_shy).
    var rushing := world.swimmer.speed > World.SHY_SPEED and not world.swimmer.is_leaping()
    for k in octopuses.size():
        var motion := octopuses[k]
        var far := motion.position.distance_to(mira)
        if rushing and far < World.SHY_NEAR:
            _octopus_hides[k] = OCTOPUS_HIDES
        _octopus_hides[k] = maxf(0.0, _octopus_hides[k] - dt)
        var hidden := _octopus_hides[k] > 0.0
        motion.hiding = move_toward(
            motion.hiding, 1.0 if hidden else 0.0, dt * (4.0 if hidden else 0.5)
        )
        if motion.goal != Vector2.INF and motion.position.distance_to(motion.goal) < 0.1:
            motion.goal = Vector2.INF
        if motion.goal == Vector2.INF and not hidden:
            _octopus_rests[k] -= dt
            if _octopus_rests[k] <= 0.0:
                _octopus_rests[k] = _octopus_rng.randf_range(OCTOPUS_RESTS.x, OCTOPUS_RESTS.y)
                var den := _octopus_dens[k]
                if motion.position.distance_to(den) > 1.0:
                    motion.goal = den
                else:
                    motion.goal = _foraging_spot(den)
        # Along the bottom.
        motion.floor_y = lerpf(motion.floor_y, _floor_at(motion.position), minf(1.0, dt))
        if far > OCTOPUSES_MOVED_WITHIN:
            continue
        var waited := float(motion.node.get_meta("waited", 0.0)) + dt
        if far < OCTOPUSES_MOVED_WITHIN * 0.5 or (_octopus_frame + k) % 3 == 0:
            motion.update(waited)
            motion.set_pale(motion.hiding)
            waited = 0.0
        motion.node.set_meta("waited", waited)


## The floor under an octopus: the sea bed as sea_bed.gdshader raises and
## lowers it (by its noise, which the rules do not know), a little up.
func _floor_at(at: Vector2) -> float:
    return bed_y(at) + OCTOPUS_ABOVE_BED


## The height of the sea bed (y of the 3D world) as sea_bed.gdshader has it:
## the depth of the rules and the noise (the same seamless noise as sea.gd
## gives the shader, sampled as it does).
func bed_y(at: Vector2) -> float:
    if _bed_noise == null:
        var noise := FastNoiseLite.new()
        noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
        noise.frequency = 0.02
        noise.fractal_octaves = 3
        _bed_noise = noise.get_seamless_image(256, 256)
    var d := maxf(world.region.distance(at), 0.0)
    var depth := lerpf(Region.COAST_DEPTH, Region.OPEN_DEPTH, smoothstep(0.0, Region.SHELF, d))
    # The shader: noise(xz * 0.05) reads the texture at (xz * 0.05) * 0.03.
    var uv := Vector2(at.x, -at.y) * 0.0015 * 256.0 - Vector2(0.5, 0.5)
    var x0 := floori(uv.x)
    var y0 := floori(uv.y)
    var f := uv - Vector2(x0, y0)
    var a := _bed_noise.get_pixel(posmod(x0, 256), posmod(y0, 256)).r
    var b := _bed_noise.get_pixel(posmod(x0 + 1, 256), posmod(y0, 256)).r
    var c := _bed_noise.get_pixel(posmod(x0, 256), posmod(y0 + 1, 256)).r
    var e := _bed_noise.get_pixel(posmod(x0 + 1, 256), posmod(y0 + 1, 256)).r
    var n := lerpf(lerpf(a, b, f.x), lerpf(c, e, f.x), f.y)
    depth += (n - 0.5) * 2.0 * smoothstep(0.0, 30.0, d)
    return -depth


## A spot near the den, out at sea and as shallow as a crevice may lie.
func _foraging_spot(den: Vector2) -> Vector2:
    for attempt in 10:
        var spot := (
            den
            + (
                Vector2.from_angle(_octopus_rng.randf() * TAU)
                * OCTOPUS_FORAGES
                * (0.4 + 0.6 * _octopus_rng.randf())
            )
        )
        if (
            world.region.distance(spot) > CREVICE_OFF * 0.5
            and world.region.depth(spot) < CREVICE_DEEPEST
        ):
            return spot
    return den


## The lobsters walk on rigged legs (LobsterRig).
func _build_lobsters() -> void:
    _lobster_view = _drifter_view("lobster", "lobster", world.drifters.lobsters.size(), 1)
    if _lobster_view == null:
        return
    var rig := LobsterRig.new(_lobster_view.multimesh.mesh)
    _lobster_view.multimesh.mesh = rig.mesh
    var material := _lobster_view.material_override as ShaderMaterial
    material.set_shader_parameter("roots", rig.roots)
    material.set_shader_parameter("tips", rig.tips)
    material.set_shader_parameter("steps", rig.steps)
    material.set_shader_parameter("abdomen_from", LobsterRig.ABDOMEN_FROM)
    material.set_shader_parameter("knee", LobsterRig.KNEE)


## Each lobster stands on the bottom where it is; in a flight its tail
## curls under at once and opens again.
func _draw_lobsters() -> void:
    var at := world.swimmer.position
    var drifters := world.drifters
    var multimesh := _lobster_view.multimesh
    var count := 0
    for k in drifters.lobsters.size():
        var lobster := drifters.lobsters[k]
        if lobster.distance_to(at) > DRIFTERS_DRAWN_TO:
            continue
        # A made model faces +Z, ours -Z.
        var basis := Basis(Vector3.UP, PI - drifters.lobster_headings[k]).scaled_local(
            Vector3.ONE * LOBSTER_SIZE
        )
        var y := -world.region.depth(lobster) + LOBSTER_FEET * LOBSTER_SIZE
        multimesh.set_instance_transform(
            count, Transform3D(basis, Vector3(lobster.x, y, -lobster.y))
        )
        var fleeing := drifters.lobster_fleeing[k]
        var flip := sin((1.0 - fleeing / Drifters.LOBSTER_FLIP) * PI) if fleeing > 0.0 else 0.0
        multimesh.set_instance_custom_data(
            count,
            Color(drifters.lobster_gaits[k], drifters.lobster_walking[k], flip, float(k) * 0.37)
        )
        count += 1
    multimesh.visible_instance_count = count


## The pen shells stand still: placed once, each leaning a little.
func _build_pen_shells() -> void:
    var drifters := world.drifters
    _pen_shell_view = _drifter_view("pen_shell", "pen_shell", drifters.pen_shells.size(), 1)
    if _pen_shell_view == null:
        return
    var multimesh := _pen_shell_view.multimesh
    var height := multimesh.mesh.get_aabb().size.y
    for k in drifters.pen_shells.size():
        var at := drifters.pen_shells[k]
        var depth := drifters.pen_shell_depths[k]
        var lean := (
            Basis(Vector3.RIGHT, 0.12 * sin(k * 2.3)) * Basis(Vector3.FORWARD, 0.1 * cos(k * 1.7))
        )
        var basis := (Basis(Vector3.UP, k * 2.1) * lean).scaled_local(Vector3.ONE * PEN_SHELL_SIZE)
        var y := -depth + (0.5 - PEN_SHELL_SUNK) * height * PEN_SHELL_SIZE
        multimesh.set_instance_transform(k, Transform3D(basis, Vector3(at.x, y, -at.y)))
        multimesh.set_instance_custom_data(
            k, Color(clampf(depth / PEN_SHELL_HIDDEN_AT, 0.3, 0.9), 0, 0, 0)
        )
    # Few, so all are drawn (a range would judge the box of all of them).
    multimesh.visible_instance_count = drifters.pen_shells.size()


## The jellyfish drift and rise and sink slowly, tilting; the nearest have
## their tentacles moved by the water (JellyRig), the others by the shader.
func _draw_jellies(dt: float) -> void:
    var at := world.swimmer.position
    var time := world.time
    var drifters := world.drifters
    var wake := Vector2.ZERO if _mira_was == Vector2.INF else (at - _mira_was) / maxf(dt, 0.001)
    _mira_was = at
    # The height of the 3D picture in pixels (it may be drawn smaller).
    var screen := float(camera.get_viewport().get_visible_rect().size.y)
    var near: Array[int] = []
    for k in drifters.jellies.size():
        if drifters.jellies[k].distance_to(at) < JellyRig.SIMULATED_WITHIN:
            near.append(k)
    near.sort_custom(
        func(a: int, b: int) -> bool:
            return (
                drifters.jellies[a].distance_squared_to(at)
                < drifters.jellies[b].distance_squared_to(at)
            )
    )
    near = near.slice(0, JellyRig.SIMULATED)
    var simulated: Array[Dictionary] = []
    var count := 0
    for k in drifters.jellies.size():
        var jelly := drifters.jellies[k]
        if jelly.distance_to(at) > DRIFTERS_DRAWN_TO:
            continue
        var phase := drifters.jelly_phases[k]
        var yaw := phase * TAU
        var tilt := Basis(Vector3.RIGHT, sin(time * 0.3 + phase * 6.0) * 0.15)
        var basis := (Basis(Vector3.UP, yaw) * tilt).scaled_local(Vector3.ONE * JELLY_SIZE)
        var depth := JELLY_DEPTH - 0.35 * sin(time * 0.12 + phase * TAU)
        var row := near.find(k)
        if row >= 0:
            simulated.append({"index": k, "phase": phase, "row": row, "yaw": yaw, "at": jelly})
        var multimesh := _jelly_view.multimesh
        multimesh.set_instance_transform(
            count, Transform3D(basis, Vector3(jelly.x, depth, -jelly.y))
        )
        # How wide a pixel of the screen is there, in the model's units (the
        # shader draws the thin tentacles at least a pixel and a half wide).
        var pixel := 0.0
        if camera != null:
            var distance := camera.global_position.distance_to(Vector3(jelly.x, depth, -jelly.y))
            pixel = distance * 2.0 * tan(deg_to_rad(camera.fov) * 0.5) / screen / JELLY_SIZE
        multimesh.set_instance_custom_data(
            count, Color(phase, maxf(row, 0), 1.0 if row >= 0 else 0.0, pixel)
        )
        count += 1
    _jelly_view.multimesh.visible_instance_count = count
    _jelly_rig.simulate(simulated, dt, time, at, wake, JELLY_SIZE)
    (_jelly_view.material_override as ShaderMaterial).set_shader_parameter("now", time)
