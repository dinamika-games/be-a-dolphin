extends SceneTree

## Runs many rule tests in one program, for the fast tier (started by
## dev/continuous_integration/precommit.py, a program for each core): the engine
## starts once, and the regions are read once (kept_regions.gd).
##
## It reads the tests from its input, a line for each (the script, and then its
## arguments), and runs them one after the other, until the line `quit`. It
## tells what it does in lines of its own, which begin with "@fast":
##
##   @fast ready                      it waits for a line
##   @fast begin <line>
##   @fast end <failures> <milliseconds> <line>
##   @fast kept <file>                it wrote this for the next runs
##
## All that is printed between begin and end is of that test. A test which does
## not get to its end (RuleTest.finish) has no `end`, and so is not passed.

const RuleTest := preload("res://dev/rules/rule_test.gd")
const KeptRegions := preload("res://dev/fast/kept_regions.gd")

## The missions, held so that the tests do not read them from the disk again.
var _catalog: Array[Mission] = []


func _initialize() -> void:
    _run()


func _run() -> void:
    # The autoloads are ready after the first frame: the same for every test.
    await process_frame
    var started := Time.get_ticks_msec()
    # (Each host begins with another region: what one of them had to make, the
    # others read.)
    var ids := Array(Regions.ids())
    var first := 0
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--first="):
            first = int(arg.trim_prefix("--first="))
    var made := KeptRegions.share(PackedStringArray(ids.slice(first) + ids.slice(0, first)))
    _catalog = MissionRunner.load_catalog()
    print(
        (
            "@fast loaded: the engine %d ms, the regions (%d made anew) and the missions %d ms"
            % [started, made, Time.get_ticks_msec() - started]
        )
    )
    while true:
        print("@fast ready")
        var line := OS.read_string_from_stdin(4096).strip_edges()
        if line == "quit" or line == "":
            break
        await _run_one(line)
    KeptRegions.save_ways()
    quit()


func _run_one(line: String) -> void:
    print("@fast begin " + line)
    var started := Time.get_ticks_msec()
    var words := line.split(" ", false)
    var script: GDScript = load("res://" + words[0])
    var made: Object = script.new() if script != null and script.can_instantiate() else null
    if not made is RuleTest:
        print("FAIL: %s is no RuleTest, or does not compile" % words[0])
        print("@fast end 1 0 " + line)
        return
    var test: RuleTest = made
    test.hosted = true
    test.quick = true
    test.arguments = words.slice(1)
    _as_at_the_start()
    test._initialize()
    if not test.is_finished:
        await test.finished
    print("@fast end %d %d %s" % [test.failures, Time.get_ticks_msec() - started, line])
    # (Not at once: a test that waited is still in its `finish`.)
    test.free.call_deferred()


## What a test may have set for the whole program, back to how a program starts.
func _as_at_the_start() -> void:
    Languages.settings_path = Languages.SETTINGS
    Languages.use(Languages.SOURCE)
    LandStore.directory = LandStore.DIRECTORY
    Leaderboards.file = Leaderboards.FILE
    Leaderboards._memory = {}
    Session.directory = Session.DIRECTORY
    Session.current = null
    Journey.pending = {}
    Grammar.addressed = -1
    Grammar.females = []
    Grammar.longest_forms = false
