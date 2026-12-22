class_name DolphinLook
extends RefCounted

## How the players' dolphins look (DESIGN.md, section 8): one of the young
## bodies of the pods (PodLooks) and the traits of its skin, as the player
## chose them when making the dolphin (scenes/start/), and the nick in its
## dorsal fin (five shapes, cut out of the fin's trailing edge).
##
## A look is a Dictionary (kept in the Session): "body", and the traits
## "lightness", "warmth" (-1 cool to 1 warm), "cape", "mottle", "rakes",
## "blush" and "seed".

## The bodies to choose from: the young of the three pods.
const BODIES := ["island_07", "island_08", "cliff_07", "cliff_08", "far_07", "far_08"]
## How far each trait may go (a slider from-to).
const RANGES := {
    "lightness": Vector2(0.78, 1.25),
    "warmth": Vector2(-1.0, 1.0),
    "cape": Vector2(0.0, 0.5),
    "mottle": Vector2(0.0, 0.4),
    "rakes": Vector2(0.0, 1.0),
    "blush": Vector2(0.0, 0.5),
}
## How much warmth shifts the tint (red up, blue down).
const WARM_TINT := 0.05
## The nicks: the shapes of the fin, 0 smooth. Each nick is a bite out of the
## trailing edge at this share of the fin's height (from its base to its tip)
## with this radius (model units, the model 5.81 long); a share of 1 bites the
## tip off.
const NICKS := [
    [],
    [[0.72, 0.095]],
    [[0.5, 0.1]],
    [[0.45, 0.08], [0.78, 0.075]],
    [[1.0, 0.17]],
]

## The fin of each body (`_fin`), measured once.
static var _fins: Dictionary = {}


## The look a player starts with: the first player the first body, the
## second the second, in the traits of the island pod.
static func starting(index: int) -> Dictionary:
    var traits := PodLooks.traits("island", index + 3)
    return {
        "body": BODIES[index % BODIES.size()],
        "lightness": traits["lightness"],
        "warmth": 0.0,
        "cape": traits["cape"],
        "mottle": traits["mottle"],
        "rakes": traits["rakes"] * 0.5,
        "blush": 0.0,
        "seed": traits["seed"],
    }


## A look by chance ("Surprise me!").
static func surprise(rng: RandomNumberGenerator) -> Dictionary:
    var look := {"body": BODIES[rng.randi_range(0, BODIES.size() - 1)]}
    for trait_name: String in RANGES:
        var span: Vector2 = RANGES[trait_name]
        look[trait_name] = rng.randf_range(span.x, span.y)
    # Most dolphins are not pink, and few are much scarred when young.
    look["blush"] = look["blush"] if rng.randf() < 0.35 else 0.0
    look["rakes"] = look["rakes"] * rng.randf_range(0.3, 1.0)
    look["seed"] = rng.randf_range(0.0, 100.0)
    return look


## The uniforms of pod_dolphin.gdshader for the look.
static func traits(look: Dictionary) -> Dictionary:
    var full := starting(0)
    full.merge(look, true)
    var warmth := float(full["warmth"]) * WARM_TINT
    return {
        "tint": Vector3(1.0 + warmth, 1.0, 1.0 - warmth),
        "lightness": float(full["lightness"]),
        "cape": float(full["cape"]),
        "mottle": float(full["mottle"]),
        "rakes": float(full["rakes"]),
        "blush": float(full["blush"]),
        "seed": float(full["seed"]),
    }


static func body(look: Dictionary) -> String:
    var name := str(look.get("body", BODIES[0]))
    return name if PodLooks.roster().has(name) else BODIES[0]


## The model of a player's dolphin (a Session player: its look and its nick),
## `metres` long.
static func model(player: Dictionary, metres: float) -> DolphinModel:
    var look: Dictionary = player.get("look", {})
    var grey := Color(0.42, 0.5, 0.58) * float(traits(look)["lightness"])
    var dolphin := DolphinModel.new(metres, true, grey, body(look), traits(look))
    cut_nick(dolphin, body(look), int(player.get("nick", 0)))
    return dolphin


## Cut the nick of this shape (NICKS) into the fin of the dolphin.
static func cut_nick(dolphin: DolphinModel, body_name: String, shape: int) -> void:
    var bites: Array = NICKS[clampi(shape, 0, NICKS.size() - 1)]
    var fin := _fin(dolphin, body_name)
    for k in 2:
        var nick := Vector4.ZERO
        if k < bites.size() and not fin.is_empty():
            var bite: Array = bites[k]
            var at := _trailing_edge(fin, float(bite[0]))
            nick = Vector4(at.x, at.y, at.z, float(bite[1]))
        dolphin.set_skin("nick_a" if k == 0 else "nick_b", nick)


## The fin of a body: its tip, the height of the back behind it, and the
## points of the body near it (all in the model's own units).
static func _fin(dolphin: DolphinModel, body_name: String) -> Dictionary:
    if _fins.has(body_name):
        return _fins[body_name]
    var points := PackedVector3Array()
    for mesh in dolphin.skin_meshes():
        for surface in mesh.get_surface_count():
            var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
            if vertices.size() > points.size():
                points = vertices
    var fin := {}
    if not points.is_empty():
        var tip := points[0]
        for point in points:
            if point.y > tip.y:
                tip = point
        # The back just behind the fin, where the fin begins.
        var base := -INF
        var near := PackedVector3Array()
        for point in points:
            if point.x > tip.x + 0.3 and point.x < tip.x + 0.55:
                base = maxf(base, point.y)
            if absf(point.x - tip.x) < 0.6 and absf(point.z) < 0.2 and point.y > tip.y - 0.7:
                near.append(point)
        fin = {"tip": tip, "base": base if base > -INF else tip.y - 0.5, "near": near}
    _fins[body_name] = fin
    return fin


## The point of the fin's trailing edge at this share of its height.
static func _trailing_edge(fin: Dictionary, share: float) -> Vector3:
    var tip: Vector3 = fin["tip"]
    if share >= 1.0:
        return tip
    var y := lerpf(float(fin["base"]), tip.y, share)
    var best := Vector3(-INF, y, 0.0)
    for point: Vector3 in fin["near"]:
        if absf(point.y - y) < 0.035 and point.x > best.x:
            best = Vector3(point.x, y, 0.0)
    return best if best.x > -INF else tip
