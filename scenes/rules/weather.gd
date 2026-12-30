class_name Weather
extends RefCounted

## The day and the weather of Kvarner (DESIGN.md, section 2, "Day, weather
## and seasons"): a day passes in twenty minutes, its night shorter than its
## light, so that most of the play is in daylight; the calm summer sea, the
## bura from the north-east, cold and in gusts, and the jugo from the south,
## with its long swell and rain. The weather comes and goes slowly, and the
## pod announces it. A mission may bring its own weather (Mission.weather):
## the bura and the jugo come while it runs, and a night mission brings the
## night on quickly and holds it.
##
## Only the bura touches the rules: it pushes Mira gently downwind, less in
## the lee of the land ("Stay near the coast!"). Everything else is the look
## (scenes/sea/view/weather_view.gd).

## The seconds of a whole day.
const DAY := 1200.0
## The hours of light (06:00 to 18:00) take this share of the day's seconds.
const LIGHT_SHARE := 0.75
## The clock (a share of the day from midnight) of a new voyage: 09:22, when
## the sun stands as high as the one fixed sun of the first versions (48°).
const MORNING := 0.39
## Sunrise and sunset, on the clock.
const SUNRISE := 0.25
const SUNSET := 0.75
## The weather comes or goes in about this many seconds.
const CHANGE := 40.0
## Where each wind blows to (metres of the rules: x east, y north). The bura
## comes down from the mountains in the north-east, the jugo from the south-east.
const WINDS := {"bura": Vector2(-0.7071, -0.7071), "jugo": Vector2(-0.6, 0.8)}
## The bura pushes Mira this fast in the open, at full strength (m/s; she
## drifts at 1 m/s without strokes and swims at 14). (0.4 once: too hard to
## swim against.)
const BURA_PUSH := 0.3
## The land this far upwind shelters her: the nearer, the more (the push is
## then this share of the open sea's).
const LEE := [[15.0, 0.1], [35.0, 0.25], [60.0, 0.5]]
## Free weather changes every quarter of a day; this share of the quarters
## has a bura, and as many a jugo. The first day of a voyage is calm.
const SPELLS_PER_DAY := 4
const SPELL_CHANCE := 0.12
## A night mission brings the night this many times faster, until 22:05, and
## holds it until 02:24 while it runs.
const NIGHT_FAST := 30.0
const NIGHT_FALLS := 0.92
const NIGHT_HOLDS := 0.1
## Who announces the weather and the evening.
const ELDER := "nona"
const MOTHER := "luna"

## The time of day, a share of the day from midnight.
var clock := MORNING
## The days gone by since the voyage began.
var day := 0
## The weather now ("calm", "bura" or "jugo") and how far it has come (0 to 1).
var kind := "calm"
var strength := 0.0
## The seed of the free weather (the world's).
var seed_value := 1
## What the pod still has to say (it waits for a quiet moment).
var _news: Array[Array] = []


## The clock moves on, the weather follows the mission's or the free weather.
func step(world: World, dt: float) -> void:
    var wanted := world.runner.weather()
    var night_wanted := wanted == "night"
    if wanted == "" or night_wanted:
        wanted = free_weather()
    _advance_clock(dt, night_wanted)
    if kind == wanted:
        strength = minf(1.0, strength + dt / CHANGE) if kind != "calm" else 0.0
    else:
        strength = maxf(0.0, strength - dt / CHANGE)
        if strength <= 0.0:
            _turn(wanted)
    _tell(world)


## The free weather of this quarter of the day (from the seed, so that a bot
## run is the same each time).
func free_weather() -> String:
    if day == 0:
        return "calm"
    var spell := day * SPELLS_PER_DAY + int(clock * SPELLS_PER_DAY)
    var roll := float(absi(hash([seed_value, spell])) % 1000) / 1000.0
    if roll < SPELL_CHANCE:
        return "bura"
    if roll < 2.0 * SPELL_CHANCE:
        return "jugo"
    return "calm"


## Whether the sun is up.
func is_day() -> bool:
    return clock >= SUNRISE and clock < SUNSET


## Whether it is deep night (as a night mission wants it).
func is_night() -> bool:
    return clock >= NIGHT_FALLS or clock < NIGHT_HOLDS


## How the bura pushes a swimmer at `at` (m/s): downwind, in gusts, less in
## the lee of the land; nothing in other weather.
func push(region: Region, at: Vector2, time: float) -> Vector2:
    if kind != "bura" or strength <= 0.0:
        return Vector2.ZERO
    var wind: Vector2 = WINDS["bura"]
    var lee := 1.0
    for shelter: Array in LEE:
        if region.is_land(at - wind * float(shelter[0])):
            lee = float(shelter[1])
            break
    var gust := 0.75 + 0.25 * sin(time * 0.9) * sin(time * 0.37 + 1.0)
    return wind * BURA_PUSH * strength * gust * lee


## Morning comes at once (Mira slept with the pod: PodSleep): the clock
## jumps to just after sunrise, the next day if it was evening.
func wake() -> void:
    if clock >= SUNRISE:
        day += 1
    clock = SUNRISE + 0.01
    _news.clear()


## Where the wind blows to now (zero in the calm), scaled by its strength.
func wind() -> Vector2:
    return (WINDS.get(kind, Vector2.ZERO) as Vector2) * strength


func to_dict() -> Dictionary:
    return {"clock": clock, "day": day, "kind": kind, "strength": strength}


func from_dict(saved: Dictionary) -> void:
    clock = clampf(float(saved.get("clock", MORNING)), 0.0, 0.9999)
    day = int(saved.get("day", 0))
    kind = str(saved.get("kind", "calm"))
    if not WINDS.has(kind):
        kind = "calm"
    strength = clampf(float(saved.get("strength", 0.0)), 0.0, 1.0) if kind != "calm" else 0.0


## The clock moves faster at night than by day (LIGHT_SHARE), and much
## faster still towards the night a night mission wants, which it then holds.
func _advance_clock(dt: float, night_wanted: bool) -> void:
    var was := clock
    var rate := 0.5 / (DAY * LIGHT_SHARE) if is_day() else 0.5 / (DAY * (1.0 - LIGHT_SHARE))
    if night_wanted and not is_night():
        rate *= NIGHT_FAST
    clock += rate * dt
    if night_wanted and was < NIGHT_HOLDS and clock >= NIGHT_HOLDS:
        clock = was
    if clock >= 1.0:
        clock -= 1.0
        day += 1
    if was < SUNSET and clock >= SUNSET:
        _news.append([MOTHER, tr("The sun is going down. At night the sea glows where you swim!")])
    elif was < SUNRISE and clock >= SUNRISE:
        _news.append([MOTHER, tr("Good morning, {mira}! The sun is up.")])


func _turn(wanted: String) -> void:
    var was := kind
    kind = wanted
    strength = 0.0
    match kind:
        "bura":
            _news.append([ELDER, tr("The bura is coming. Stay near the coast!")])
        "jugo":
            _news.append([ELDER, tr("The jugo is coming from the south: long waves and rain.")])
        _:
            if was != "calm":
                _news.append([ELDER, tr("The wind has dropped. The sea is calm again.")])


## The pod says what it has to say once nobody else is talking (news older
## than another is dropped: only the latest counts).
func _tell(world: World) -> void:
    if _news.is_empty():
        return
    if world.conversation != null or not world.talk.queue.is_empty() or world.remark_left > 0.0:
        return
    var news: Array = _news.pop_back()
    _news.clear()
    var speaker := str(news[0]) if world.characters.has(str(news[0])) else ""
    world.remark(speaker, str(news[1]), 6.0)
    world.event("weather", {"kind": kind, "clock": clock})
