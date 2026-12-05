class_name Track
extends RefCounted

## The stream of a level through the sea (DESIGN.md, section 5).
##
## The level is a list of stretches (see data/levels/), each with its length in
## metres, its curve, its swell, the strength of the stream and the depth of the
## sea bed. The track cuts them into segments of SEGMENT metres along z (forward)
## and integrates the curves into the middle of the stream, x, in the world, so
## that the stream really bends and Mira must steer to stay in it.

const SEGMENT := 5.0
## How fast the curves bend the stream: the change of its slope per metre.
const CURVE_RATE := 0.0009
## The wavelength of the swell, in metres.
const SWELL_LENGTH := 90.0
## After the goal, the sea goes on calmly this far, so that the view never runs out.
const CALM_AFTER := 150.0


class Segment:
    extends RefCounted
    ## Where the segment starts, along z, in metres.
    var z := 0.0
    ## The middle of the stream, across, in metres.
    var x := 0.0
    ## How much the stream moves across per metre forward.
    var slope := 0.0
    ## The height of the water surface (the swell), in metres.
    var y := 0.0
    ## How strongly the stream carries Mira, in [0, 1].
    var stream := 1.0
    ## Half the width of the stream, in metres.
    var half_width := 3.5
    ## How deep the sea bed lies below the surface, in metres.
    var depth := 6.0
    ## The kind of ground (see SeaBed.GROUNDS).
    var ground := "sand"
    ## The things lying and living on the sea bed of this segment.
    var decorations: Array[SeaBed.Decoration] = []


var segments: Array[Segment] = []
## Where the goal is: the end of the stretches of the level.
var length := 0.0
## Where the segments end, after the calm sea beyond the goal.
var end := 0.0


static func from_stretches(stretches: Array, seed_value: int) -> Track:
    var track := Track.new()
    var x := 0.0
    var slope := 0.0
    var z := 0.0
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var last: Dictionary = stretches[-1] if not stretches.is_empty() else {}
    var calm := {
        "length": CALM_AFTER, "depth": last.get("depth", 6.0), "ground": last.get("ground", "sand")
    }
    var goal := 0.0
    var all := stretches + [calm]
    for index in all.size():
        var stretch: Dictionary = all[index]
        if index == all.size() - 1:
            goal = z
        var count := maxi(1, int(round(float(stretch.get("length", 100.0)) / SEGMENT)))
        var curve := float(stretch.get("curve", 0.0))
        var swell := float(stretch.get("swell", 0.0))
        for i in count:
            var segment := Segment.new()
            segment.z = z
            # Ease the curve in and out over the stretch, so that it never jerks.
            var ease := sin(PI * (i + 0.5) / count)
            slope = clampf(slope + curve * ease * CURVE_RATE * SEGMENT, -0.6, 0.6)
            # Without a curve, the stream straightens slowly.
            if curve == 0.0:
                slope *= 0.97
            x += slope * SEGMENT
            segment.x = x
            segment.slope = slope
            segment.y = swell * sin(TAU * z / SWELL_LENGTH)
            segment.stream = float(stretch.get("stream", 1.0))
            segment.half_width = float(stretch.get("width", 7.0)) / 2.0
            segment.depth = float(stretch.get("depth", 6.0))
            segment.ground = str(stretch.get("ground", "sand"))
            segment.decorations = SeaBed.decorate(segment.ground, segment.x, segment.depth, rng)
            track.segments.append(segment)
            z += SEGMENT
    track.length = goal
    track.end = z
    return track


## The index of the segment at z (clamped to the track).
func index_at(z: float) -> int:
    return clampi(int(floor(z / SEGMENT)), 0, segments.size() - 1)


func segment_at(z: float) -> Segment:
    return segments[index_at(z)]


## The middle of the stream at z, interpolated between the segments.
func middle_at(z: float) -> float:
    var i := index_at(z)
    var a := segments[i]
    var b := segments[mini(i + 1, segments.size() - 1)]
    return lerpf(a.x, b.x, clampf((z - a.z) / SEGMENT, 0.0, 1.0))


## The height of the surface at z, interpolated.
func height_at(z: float) -> float:
    var i := index_at(z)
    var a := segments[i]
    var b := segments[mini(i + 1, segments.size() - 1)]
    return lerpf(a.y, b.y, clampf((z - a.z) / SEGMENT, 0.0, 1.0))


## The slope of the surface at z (positive uphill), from the neighbours.
func rise_at(z: float) -> float:
    return (height_at(z + 2.0) - height_at(z - 2.0)) / 4.0
