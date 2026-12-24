extends SceneTree

## The day and the weather (Weather, DESIGN.md section 2): a day passes in
## twenty minutes, three quarters of them in daylight; the first day is calm,
## and later the bura and the jugo come now and then, the same for the same
## seed; a mission brings its weather and a night mission the night, which it
## holds; the pod announces the change; the bura pushes Mira downwind, less in
## the lee of the land, and never onto it; the time and the weather are saved.
## Run with `godot --headless --path . --script dev/rules/test_weather.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_clock(data)
    _check_free_weather(data)
    _check_mission_weather(data)
    _check_night(data)
    _check_push(data)
    _check_save(data)
    if failures == 0:
        print("PASS test_weather")
    quit(1 if failures > 0 else 0)


## A day of 1200 s, 900 of them in daylight; the clock wraps into the next day.
func _check_clock(data: RegionData) -> void:
    var world := _world(data)
    var weather := world.weather
    _check(
        is_equal_approx(weather.clock, Weather.MORNING),
        "a new voyage does not start in the morning"
    )
    var light := 0.0
    var seconds := 0.0
    while weather.day == 0 or weather.clock < Weather.MORNING:
        weather.step(world, 0.25)
        seconds += 0.25
        if weather.is_day():
            light += 0.25
        if seconds > 2000.0:
            break
    _check(
        absf(seconds - Weather.DAY) < 2.0, "a day took %.0f s, not %.0f" % [seconds, Weather.DAY]
    )
    _check(
        absf(light - Weather.DAY * Weather.LIGHT_SHARE) < 2.0,
        "the light lasted %.0f s of the day" % light
    )
    _check(weather.day == 1, "the day did not turn")


## The first day is calm; later days have spells of bura and jugo, about as
## often as SPELL_CHANCE says, the same for the same seed.
func _check_free_weather(data: RegionData) -> void:
    var world := _world(data)
    var weather := world.weather
    var counts := {"calm": 0, "bura": 0, "jugo": 0}
    var first := []
    for day in 200:
        for quarter in Weather.SPELLS_PER_DAY:
            weather.day = day
            weather.clock = (quarter + 0.5) / Weather.SPELLS_PER_DAY
            var kind := weather.free_weather()
            if day == 0:
                _check(kind == "calm", "the first day is not calm")
            else:
                counts[kind] += 1
            if day < 20:
                first.append(kind)
    var all := float(199 * Weather.SPELLS_PER_DAY)
    for kind: String in ["bura", "jugo"]:
        var share: float = counts[kind] / all
        _check(
            absf(share - Weather.SPELL_CHANCE) < 0.05,
            "the %s comes in %.0f %% of the quarters" % [kind, share * 100.0]
        )
    var again := _world(data).weather
    var same := []
    for day in 20:
        for quarter in Weather.SPELLS_PER_DAY:
            again.day = day
            again.clock = (quarter + 0.5) / Weather.SPELLS_PER_DAY
            same.append(again.free_weather())
    _check(first == same, "the free weather differs for the same seed")


## "Bura" brings the bura while it runs, announced by the pod; it goes when
## the mission is done.
func _check_mission_weather(data: RegionData) -> void:
    var world := _world(data)
    var bura := world.runner.by_id("bura")
    _check(bura != null and bura.weather == "bura", "the mission Bura brings no bura")
    world.runner.accept(bura, world)
    var announced := false
    for k in int((Weather.CHANGE + 5.0) / 0.25):
        world.weather.step(world, 0.25)
        world.remark_left = maxf(0.0, world.remark_left - 0.25)
        for event: Dictionary in world.take_events():
            if str(event["kind"]) == "weather" and str(event["kind"]) != "":
                announced = true
        if world.remark_text.contains("bura"):
            announced = true
    _check(world.weather.kind == "bura", "the bura did not come with its mission")
    _check(world.weather.strength >= 1.0, "the bura did not grow to its full strength")
    _check(announced, "the bura was not announced")
    world.runner.story = null
    for k in int((Weather.CHANGE + 5.0) / 0.25):
        world.weather.step(world, 0.25)
    _check(world.weather.kind == "calm", "the bura stayed after its mission")


## A night mission brings the night within half a minute and holds it.
func _check_night(data: RegionData) -> void:
    var world := _world(data)
    world.weather.clock = 0.5
    var glowing := world.runner.by_id("the_glowing_sea")
    _check(glowing != null and glowing.weather == "night", "the glowing sea is not at night")
    world.runner.accept(glowing, world)
    var seconds := 0.0
    while not world.weather.is_night() and seconds < 120.0:
        world.weather.step(world, 0.25)
        seconds += 0.25
    _check(seconds < 30.0, "the night took %.0f s to come" % seconds)
    for k in int(900.0 / 0.25):
        world.weather.step(world, 0.25)
        if not world.weather.is_night():
            _check(false, "the night did not hold while its mission ran")
            break


## The bura pushes Mira downwind in the open sea, less in the lee of land,
## and never onto it; without strokes she drifts and stays off the coast.
func _check_push(data: RegionData) -> void:
    var world := _world(data)
    var weather := world.weather
    weather.kind = "bura"
    weather.strength = 1.0
    var region := world.region
    var wind: Vector2 = Weather.WINDS["bura"]
    var open := Vector2.INF
    var lee := Vector2.INF
    var rng := RandomNumberGenerator.new()
    rng.seed = 3
    for k in 20000:
        var at := Vector2(
            rng.randf_range(-region.half_size.x, region.half_size.x) * 0.6,
            rng.randf_range(-region.half_size.y, region.half_size.y) * 0.6
        )
        if region.is_land(at) or region.distance(at) < 8.0:
            continue
        if open == Vector2.INF and region.distance(at) > 120.0:
            open = at
        if lee == Vector2.INF and region.is_land(at - wind * 15.0):
            lee = at
        if open != Vector2.INF and lee != Vector2.INF:
            break
    _check(open != Vector2.INF and lee != Vector2.INF, "found no open sea or lee to try")
    var in_open := weather.push(region, open, 0.0)
    var in_lee := weather.push(region, lee, 0.0)
    _check(in_open.normalized().dot(wind) > 0.99, "the bura does not push downwind")
    _check(
        in_open.length() > Weather.BURA_PUSH * 0.5,
        "the bura pushes only %.2f m/s in the open" % in_open.length()
    )
    _check(in_lee.length() < in_open.length() * 0.5, "the lee does not shelter from the bura")
    weather.kind = "jugo"
    _check(weather.push(region, open, 0.0) == Vector2.ZERO, "the jugo pushes")

    # Gliding in the bura for five minutes from the coasts upwind of the open
    # sea: she drifts downwind and is never on the land.
    weather.kind = "bura"
    for start: Vector2 in [open, lee]:
        world.swimmer.position = start
        world.swimmer.boost = 0.0
        var was := start
        var ashore := false
        for k in int(300.0 / DT):
            world.swimmer.drift = weather.push(region, world.swimmer.position, k * DT)
            world.swimmer.step(DT, region, 0.0, false)
            if region.is_land(world.swimmer.position):
                ashore = true
        _check(not ashore, "the bura pushed Mira onto the land from %s" % start)
        if start == open:
            _check((world.swimmer.position - was).dot(wind) > 0.0, "Mira did not drift downwind")


## The clock, the day and the weather are saved and loaded.
func _check_save(data: RegionData) -> void:
    var world := _world(data)
    world.weather.clock = 0.83
    world.weather.day = 3
    world.weather.kind = "jugo"
    world.weather.strength = 0.6
    var loaded := World.new(data, MissionRunner.load_catalog(), 5)
    loaded.from_dict(world.to_dict())
    _check(is_equal_approx(loaded.weather.clock, 0.83), "the clock was not saved")
    _check(loaded.weather.day == 3, "the day was not saved")
    _check(loaded.weather.kind == "jugo", "the weather was not saved")
    _check(is_equal_approx(loaded.weather.strength, 0.6), "the strength was not saved")
    var old := World.new(data, MissionRunner.load_catalog(), 5)
    var saved := world.to_dict()
    saved.erase("weather")
    old.from_dict(saved)
    _check(
        is_equal_approx(old.weather.clock, Weather.MORNING) and old.weather.kind == "calm",
        "an old save without the weather does not start in a calm morning"
    )


func _world(data: RegionData) -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
        else:
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
