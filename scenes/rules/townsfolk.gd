class_name Townsfolk
extends RefCounted

## What the people of each town think of Mira (TODO.md, item 1), each town on
## its own, as the three gangs of GTA2 each had their own opinion of the
## player, but gently: a town only likes her more or less, never hunts her.
##
## Every town has a taste (`taste_of`):
## * a fishing town loves a clean sea and rescues, and grumbles at fish
##   snatched by its boats (it only grumbles: nobody loses a point);
## * a summer town loves shows, bow rides and leaps by its waterfront;
## * an old town loves treasures brought back and secrets found.
## A deed counts for every town within REACH of where it happened: a deed of
## its taste two points, any other good deed one.
##
## A town that likes her (LIKED on) cheers from its waterfront when she swims
## by; the towns' errands open by how much they like her (Mission.group,
## Mission.requires_liking: item 8 of TODO.md).

const FISHING := "fishing"
const SUMMER := "summer"
const OLD := "old"
const TASTES := [FISHING, SUMMER, OLD]
## The steps of a town's opinion, and the points at which each starts.
# i18n(town): what a town thinks of the player (shown as "Rovinj: Liked!")
const NAMES := ["Stranger", "Known", "Liked", "Loved"]
const STARTS := [0, 5, 15, 30]
const LIKED := 2
## A deed counts for the towns this near.
const REACH := 700.0
## The towns whose taste is known; the others take theirs by their order.
const KNOWN_TASTES := {
    "veli_losinj": FISHING,
    "mali_losinj": SUMMER,
    "osor": OLD,
    "nerezine": FISHING,
    "susak": OLD,
    "ilovik": SUMMER,
    "unije": FISHING,
    "pula": OLD,
    "rovinj": SUMMER,
    "medulin": SUMMER,
    "fazana": FISHING,
    "sali": FISHING,
    "sibenik": OLD,
    "zlarin": FISHING,
    "korcula_town": OLD,
    "vela_luka": FISHING,
    "orebic": SUMMER,
    "komiza": FISHING,
    "vis_town": OLD,
    "cavtat": SUMMER,
    "gruz": FISHING,
}
## The names of the towns (every town of the regions' data: a place id cannot
## hold their letters, and the names are translated where a language has its
## own well-known name).
# i18n: the name of a Croatian town (keep it as it is, unless your language has its
# own well-known name for it)
const TITLES := {
    "veli_losinj": "Veli Lošinj",
    "mali_losinj": "Mali Lošinj",
    "nerezine": "Nerezine",
    "osor": "Osor",
    "susak": "Susak",
    "ilovik": "Ilovik",
    "unije": "Unije",
    "pula": "Pula",
    "rovinj": "Rovinj",
    "fazana": "Fažana",
    "medulin": "Medulin",
    "brijuni": "Brijuni",
    "banjole": "Banjole",
    "volme": "Volme",
    "sali": "Sali",
    "sibenik": "Šibenik",
    "zlarin": "Zlarin",
    "prvic": "Prvić",
    "krapanj": "Krapanj",
    "grebastica": "Grebaštica",
    "komiza": "Komiža",
    "vis_town": "Vis",
    "pomena": "Pomena",
    "mali_ston_bay": "Mali Ston",
    "lopud": "Lopud",
    "dubrovnik_old_harbour": "Dubrovnik",
    "gruz": "Gruž",
    "cavtat": "Cavtat",
    "korcula_town": "Korčula",
    "lumbarda": "Lumbarda",
    "vela_luka": "Vela Luka",
    "orebic": "Orebić",
}
## Which deeds each taste loves (an event's kind).
const LOVES := {
    FISHING: ["picked_litter", "rescued", "chased"],
    SUMMER: ["show_over", "bow_ride", "leap_by_town"],
    OLD: ["delivered", "secret", "dive_find", "cave_find"],
}
## Any good deed, whatever the taste.
const GOOD := [
    "picked_litter",
    "rescued",
    "chased",
    "show_over",
    "delivered",
    "secret",
    "dive_find",
    "cave_find",
    "activity_over",
]
## A town that likes her cheers when she is this near, at most once in this
## many seconds.
const CHEER_REACH := 250.0
const CHEER_EVERY := 180.0
const CHEER_XP := 2
## A leap counts as by a town's waterfront this near it.
const LEAP_NEAR := 200.0

## Each town's points, by its place (towns of every region the session saw).
var points := {}
## The towns of this region: place -> its position.
var towns := {}
var _cheered := {}


static func title_of(place: String) -> String:
    if TITLES.has(place):
        return TranslationServer.translate(TITLES[place])
    return place.replace("_", " ").capitalize()


func populate(world: World) -> void:
    towns.clear()
    for town in world.data.towns:
        if world.region.has_place(town.place):
            towns[town.place] = world.region.place(town.place)
            if not points.has(town.place):
                points[town.place] = 0


## The taste of a town: known, or by its order among the region's towns.
func taste_of(place: String) -> String:
    if KNOWN_TASTES.has(place):
        return KNOWN_TASTES[place]
    var order := towns.keys().find(place)
    return TASTES[maxi(order, 0) % TASTES.size()]


## The step of a town's opinion (0 Stranger ... 3 Loved).
func step_of(place: String) -> int:
    var have := int(points.get(place, 0))
    var result := 0
    for k in STARTS.size():
        if have >= STARTS[k]:
            result = k
    return result


func likes(place: String) -> bool:
    return step_of(place) >= LIKED


## The town nearest to `at` within REACH, or "".
func nearest(at: Vector2, within: float = REACH) -> String:
    var best := ""
    var best_d := within
    for place: String in towns:
        var d: float = (towns[place] as Vector2).distance_to(at)
        if d < best_d:
            best = place
            best_d = d
    return best


func step(world: World, _dt: float) -> void:
    var at := world.swimmer.position
    for place: String in towns:
        if not likes(place):
            continue
        if (towns[place] as Vector2).distance_to(at) > CHEER_REACH:
            continue
        if world.time - float(_cheered.get(place, -1000.0)) < CHEER_EVERY:
            continue
        _cheered[place] = world.time
        world.reward(CHEER_XP, 0, "The town cheers")
        world.event("town_cheer", {"town": place, "at": towns[place]})
        _tell(
            world,
            Grammar.format(
                tr("{town} waves at {mira} from the waterfront!"), {"town": title_of(place)}
            )
        )


func notice(world: World, happened: Dictionary) -> void:
    var kind := str(happened.get("kind", ""))
    if kind == "picked" and str(happened.get("thing", "")) == "litter":
        kind = "picked_litter"
    var at: Vector2 = happened.get("at", world.swimmer.position)
    if kind == "leap":
        if nearest(at, LEAP_NEAR) == "":
            return
        kind = "leap_by_town"
    if kind == "mission_done" and str(happened.get("group", "")) != "":
        var group := str(happened["group"])
        if towns.has(group):
            _like(world, group, 4)
        return
    if kind == "heat":
        var grumbling := nearest(at)
        if grumbling != "" and taste_of(grumbling) == FISHING:
            _tell(
                world,
                Grammar.format(
                    tr("The fishermen of {town} shake their heads."), {"town": title_of(grumbling)}
                )
            )
        return
    var good := GOOD.has(kind)
    for place: String in towns:
        if (towns[place] as Vector2).distance_to(at) > REACH:
            continue
        if LOVES[taste_of(place)].has(kind):
            _like(world, place, 2)
        elif good:
            _like(world, place, 1)


func to_dict() -> Dictionary:
    return {"points": points.duplicate()}


func from_dict(saved: Dictionary) -> void:
    var had: Dictionary = saved.get("points", {})
    for place: String in had:
        points[place] = maxi(0, int(had[place]))


func _like(world: World, place: String, amount: int) -> void:
    var was := step_of(place)
    points[place] = int(points.get(place, 0)) + amount
    var now := step_of(place)
    if now > was:
        world.event("town_step", {"town": place, "step": now, "name": NAMES[now]})
        if now == LIKED:
            _tell(world, Grammar.format(tr("{town} likes {mira} now!"), {"town": title_of(place)}))


func _tell(world: World, text: String) -> void:
    if world.conversation != null or not world.talk.queue.is_empty():
        return
    if world.remark_left > 1.0:
        return
    world.remark("", text, 4.0)
