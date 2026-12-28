class_name Whistles
extends RefCounted

## Each dolphin's own whistle (DESIGN.md, section 15: real dolphins have a
## signature whistle each): one of the cut recordings under
## sfx/dolphin/whistles/ (assets/audio/CREDITS.md), picked by the dolphin's
## id (a character, a player's name) or its looks, the same every time;
## Nona's is her four-note call. And the blows of a dolphin breathing at the
## surface.

const WHISTLES := 14
const NONA := "dolphin/nona_four_notes"
## The pilot whales' low whistles (07, 08) suit the old and big: Nona's
## friends, the elders, the leaders.
const LOW := [7, 8]
const ELDERS := ["jadra", "bonaca", "luna"]
## The strong blows first; the weak ones (04, 05) only far away.
const BLOWS := ["dolphin/blows/blow_01", "dolphin/blows/blow_02", "dolphin/blows/blow_03"]
const SOFT_BLOWS := ["dolphin/blows/blow_04", "dolphin/blows/blow_05"]


## The whistle of a dolphin by its id ("" for one of the pod without a name:
## then by its looks).
static func of(id: String, looks: int = 0) -> String:
    if id == "nona":
        return NONA
    if id in ELDERS:
        return file(LOW[absi(hash(id)) % LOW.size()])
    var key := absi(hash(id)) if id != "" else absi(looks)
    # The low ones are kept for the elders.
    var others: Array[int] = []
    for k in range(1, WHISTLES + 1):
        if not k in LOW:
            others.append(k)
    return file(others[key % others.size()])


static func file(number: int) -> String:
    return "dolphin/whistles/whistle_%02d" % number


## A blow (a breath at the surface), strong when near.
static func blow(near: bool) -> String:
    return str((BLOWS if near else BLOWS + SOFT_BLOWS).pick_random())
