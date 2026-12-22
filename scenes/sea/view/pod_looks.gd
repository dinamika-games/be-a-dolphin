class_name PodLooks
extends RefCounted

## How the dolphins of the pods look (DESIGN.md, section 3, "The three pods"):
## thirty bodies (assets/models/dolphins, made by dev/rig/pod_dolphins.py),
## ten of each pod from the calves to the leader, and on each the traits of
## the one dolphin (PodLooks.traits, for scenes/sea/dolphin/pod_dolphin.gdshader)
## drawn from its number, so that no two dolphins look alike.
##
## Each pod leans its own way, as the pods of a sea do: the cliff pod silvery
## and pale, the far pod dark and scarred from the open sea, Mira's island pod
## between them.

const DIRECTORY := "res://assets/models/dolphins"
## The bodies by length: up to these lengths (metres) a calf, a young one.
const CALF_UP_TO := 1.7
const YOUNG_UP_TO := 2.4
## The pods' leanings: lightness from-to, the tint, the cape, the mottling and
## the rake marks from-to.
const LEANINGS := {
    "cliff":
    {
        "lightness": Vector2(1.0, 1.22),
        "tint": Color(1.02, 1.0, 0.97),
        "cape": Vector2(0.05, 0.25),
        "mottle": Vector2(0.1, 0.35),
        "rakes": Vector2(0.0, 0.5),
    },
    "far":
    {
        "lightness": Vector2(0.8, 0.98),
        "tint": Color(0.95, 0.99, 1.06),
        "cape": Vector2(0.2, 0.45),
        "mottle": Vector2(0.0, 0.2),
        "rakes": Vector2(0.4, 1.0),
    },
    "island":
    {
        "lightness": Vector2(0.85, 1.08),
        "tint": Color(0.99, 1.0, 1.02),
        "cape": Vector2(0.1, 0.35),
        "mottle": Vector2(0.05, 0.3),
        "rakes": Vector2(0.1, 0.7),
    },
}

static var _roster: Dictionary = {}


static func roster() -> Dictionary:
    if _roster.is_empty():
        var text := FileAccess.get_file_as_string(DIRECTORY + "/roster.json")
        _roster = JSON.parse_string(text) if text != "" else {}
    return _roster


## The body of a dolphin of `pod` this long, the leader's if it leads.
static func body(pod: String, length: float, looks: int, leads: bool = false) -> String:
    var age := "adult"
    if length <= CALF_UP_TO:
        age = "calf"
    elif length <= YOUNG_UP_TO:
        age = "young"
    var fits: Array[String] = []
    for name: String in roster():
        var entry: Dictionary = roster()[name]
        if entry["pod"] != pod:
            continue
        # The old one of each pod is its leader.
        if bool(entry["leads"]) == leads and (leads or entry["age"] == age):
            fits.append(name)
    if fits.is_empty():
        return ""
    fits.sort()
    return fits[absi(looks) % fits.size()]


## The traits of the one dolphin: the uniforms of pod_dolphin.gdshader.
static func traits(pod: String, looks: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([pod, looks])
    var leaning: Dictionary = LEANINGS.get(pod, LEANINGS["island"])
    var tint: Color = leaning["tint"]
    var hue := rng.randf_range(-0.03, 0.03)
    return {
        "tint": Vector3(tint.r + hue, tint.g, tint.b - hue),
        "lightness": _between(rng, leaning["lightness"]),
        "cape": _between(rng, leaning["cape"]),
        "mottle": _between(rng, leaning["mottle"]),
        "rakes": _between(rng, leaning["rakes"]),
        "blush": rng.randf_range(0.0, 0.5) if rng.randf() < 0.3 else 0.0,
        "seed": rng.randf_range(0.0, 100.0),
    }


## The model of a dolphin of the sea: near, its own body of its pod with its
## traits; far, the light model in its grey.
static func dolphin(creature: Creature, close: bool) -> DolphinModel:
    var pod := creature.pod
    var shape := body(pod, creature.length, creature.looks, creature.leads)
    return DolphinModel.new(
        creature.length, close, grey(pod, creature.looks), shape, traits(pod, creature.looks)
    )


## Its grey from afar (for the light model in the distance).
static func grey(pod: String, looks: int) -> Color:
    var lightness: float = traits(pod, looks)["lightness"]
    return Color(0.42, 0.5, 0.58) * lightness


static func _between(rng: RandomNumberGenerator, span: Vector2) -> float:
    return rng.randf_range(span.x, span.y)
