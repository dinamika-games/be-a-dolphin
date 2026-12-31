extends "res://dev/rules/rule_test.gd"

## Every text of the game is seen whole in its box, in every language
## (TODO.md, section 11): each text the template of the translations holds
## (translations/be_a_dolphin.pot: the data's fields by their note to the
## translators, the code's texts by their file), translated into each language
## of the picker, its choices in their longest forms (Grammar.longest_forms),
## its names as long as the dolphin maker allows and its numbers wide, is
## measured with the Hud's font in the boxes it is drawn in (TextFit, by
## which the Hud draws) and fails if it does not fit at the smallest size.
## In the fast tier (`quick`), a text found to fit its box is not measured again
## until the text, the boxes or the fonts change (Passed).
## Run with `godot --headless --path . --script dev/rules/test_text_fit.gd`.

const Passed := preload("res://dev/fast/passed.gd")
## What a text is measured by, with the fonts of the languages.
const MEASURED_BY: Array[String] = [
    "res://scenes/sea/text_fit.gd", "res://scenes/language/languages.gd"
]
const TEMPLATE := "res://translations/be_a_dolphin.pot"
## A long name a child may give a dolphin (Session.MAX_NAME letters), wide.
const LONG_NAME := "Wilhelmina Marie"
## The placeholders that are numbers (as NUMBERS in translations.py), wide;
## those not listed are 888.
const NUMBERS := {
    "step": 15,
    "level": 88,
    "metres": 8880,
    "count": 888,
    "caught": 888,
    "seconds": 888,
    "picked": 888,
    "sharks": 888,
    "chased": 888,
    "groups": 888,
    "called": 888,
    "score": 8888,
    "points": 888,
    "total": 888,
    "number": 888,
    "left": 888,
    "found": 888,
    "combo": 88,
    "tags": 888,
    "leaps": 888,
    "xp": 888,
    "through": 888,
    "saved": 888,
    "rings": 888,
    "best": 888,
}
## The numbers for which a plural text is measured (each form of every language).
const PLURAL_NUMBERS := [0, 1, 2, 3, 5, 11, 21, 100, 102]

## The data's texts by the note to the translators (translations.py FIELDS):
## the beginning of the note, and the boxes the text is drawn in.
const BY_NOTE := [
    ["Said by", ["REMARK", "TALK_LINE", "BREAK"]],
    ["Said after", ["REMARK", "TALK_LINE", "BREAK"]],
    ["Said when", ["REMARK", "TALK_LINE", "BREAK"]],
    ["What to do now", ["OBJECTIVE"]],
    ["How to do it now", ["HINT"]],
    ["An answer the player picks", ["ANSWER"]],
    ["The player's answer", ["ANSWER"]],
    ["the player's answer", ["ANSWER"]],
    ["The title of a mission", ["OBJECTIVE_TITLE", "OFFER_TITLE"]],
    ["The name of a character", ["SPEAKER", "REMARK_WHO", "BREAK_SPEAKER"]],
    ["The name of a sea cave", ["TOAST", "REMARK"]],
]
## The question before the answer cards (the last line before a choice).
const QUESTION_NOTE := "before the player chooses"
## The code's texts by their file: what is said in passing or in a
## conversation; the header's step; what made her faint.
const BY_FILE := {
    "scenes/rules/": ["REMARK", "TALK_LINE", "BREAK"],
    "scenes/missions/": ["REMARK", "TALK_LINE", "BREAK"],
    "scenes/rules/reputation.gd": ["HEADER_STEP"],
    "scenes/rules/care.gd": ["FAINT_CAUSE", "FAINT_WHAT"],
}
## The Hud's own texts (scenes/sea/hud.gd, hud_talk.gd) in their boxes; the
## rest are toasts.
const HUD := ["scenes/sea/hud.gd", "scenes/sea/hud_talk.gd"]
const HUD_TEXTS := {
    "{name}, level {level}": ["HEADER_NAME"],
    "{step} of 15": ["STEP_COLUMN"],
    "+{points} kept": ["STEP_COLUMN"],
    "Carrying a treasure": ["HEADER_CARRYING"],
    "{pod}: {name}": ["HEADER_POD"],
    "← lift your right hand": ["ELBOW"],
    "lift your left hand →": ["ELBOW"],
    "A superman says yes.": ["TALK_HINT"],
    "A superman swims on.": ["TALK_HINT"],
    "For {name}: the second player picks": ["TALK_HINT"],
    "Breathe in": ["BREATHE"],
    "Breathe out": ["BREATHE"],
    "{seconds} s": ["REST_LEFT"],
    "Fishermen": ["FISHERMEN"],
    "Show x{combo}   {score}": ["SHOW"],
    "Bura": ["WIND"],
    "Jugo": ["WIND"],
    "You're it! Lunge at someone!": ["TAG_LINE"],
    "Run! {who} is it!": ["TAG_LINE"],
    "{seconds} s, your tags: {tags}": ["TAG_SCORE"],
    "Swim close to someone, then lift your head over the Swim line to tag them.": ["HINT"],
    "Swim away! Lift one hand to turn, and move your head up and down to swim fast.": ["HINT"],
    "{metres} m": ["DISTANCE"],
    "Done: {title}": [],
    "N ↑": ["TOAST"],
}

var _font: Font
var _placeholder := RegEx.create_from_string("\\{([A-Za-z_]+)[}|]")
var _measured := 0
var _fits: Passed
var _all: Array[Dictionary] = []
## The boxes of TextFit by their names.
var _boxes: Dictionary = (load("res://scenes/sea/text_fit.gd") as Script).get_script_constant_map()


func _initialize() -> void:
    var started := Time.get_ticks_msec()
    # The Hud's font (ThemeDB.fallback_font), with the languages' fonts.
    _font = ThemeDB.fallback_font
    Languages.add_fonts(_font)
    Grammar.longest_forms = true
    _check_grown()
    _all = _entries()
    _check(_all.size() > 1000, "the template has too few texts (%d)" % _all.size())
    var plan := _plan(_all)
    var shard := shard_of_arguments()
    var key := Passed.key_of(PackedStringArray(MEASURED_BY + _font_files()))
    for k in Languages.NAMES.size():
        if k % shard[1] != shard[0]:
            continue
        var locale: String = Languages.NAMES.keys()[k]
        Languages.use(locale)
        _fits = Passed.new("text_fit_" + locale, key)
        _check_locale(locale, plan)
        if quick:
            _fits.save()
    Languages.use(Languages.SOURCE)
    Grammar.longest_forms = false
    var seconds := (Time.get_ticks_msec() - started) / 1000.0
    print(
        (
            "  %d texts in %d languages, %d measured in their boxes, %.1f s"
            % [plan.size(), Languages.NAMES.size(), _measured, seconds]
        )
    )
    if failures == 0:
        print("PASS test_text_fit")
    else:
        print("FAIL test_text_fit: %d texts do not fit" % failures)
    finish()


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("  FAIL: ", message)


func _font_files() -> Array[String]:
    var result: Array[String] = []
    for font: Array in Languages.FONTS:
        result.append(font[0])
    return result


## The entries of the template: msgctxt, msgid, msgid_plural, notes, files.
func _entries() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for block in FileAccess.get_file_as_string(TEMPLATE).split("\n\n"):
        var entry := {"context": "", "id": "", "plural": "", "notes": [], "files": []}
        var field := ""
        for line in block.split("\n"):
            if line.begins_with("#. "):
                (entry["notes"] as Array).append(line.substr(3))
            elif line.begins_with("#: "):
                (entry["files"] as Array).append_array(line.substr(3).split(" ", false))
            elif line.begins_with("msgctxt "):
                field = "context"
                entry[field] = _string(line.substr(8))
            elif line.begins_with("msgid_plural "):
                field = "plural"
                entry[field] = _string(line.substr(13))
            elif line.begins_with("msgid "):
                field = "id"
                entry[field] = _string(line.substr(6))
            elif line.begins_with("msgstr"):
                field = ""
            elif line.begins_with('"') and field != "":
                entry[field] = str(entry[field]) + _string(line)
        if str(entry["id"]) != "":
            result.append(entry)
    return result


func _string(quoted: String) -> String:
    return quoted.strip_edges().trim_prefix('"').trim_suffix('"').c_unescape()


## Each entry with the boxes it is drawn in (its notes and files say which).
func _plan(entries: Array[Dictionary]) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for entry in entries:
        var boxes := {}
        var notes := " ".join(entry["notes"] as Array)
        for rule: Array in BY_NOTE:
            for note: String in entry["notes"]:
                if note.begins_with(str(rule[0])):
                    for box: String in rule[1]:
                        boxes[box] = true
        if QUESTION_NOTE in notes:
            boxes["QUESTION"] = true
        for file: String in entry["files"]:
            for start: String in BY_FILE:
                if file.begins_with(start):
                    for box: String in BY_FILE[start]:
                        boxes[box] = true
            if file in HUD and Hud.STEP_LINES.values().has(entry["id"]):
                boxes["ANSWER"] = true
            elif file in HUD:
                for box: String in HUD_TEXTS.get(entry["id"], ["TOAST"]):
                    boxes[box] = true
        if not boxes.is_empty():
            entry["boxes"] = boxes.keys()
            result.append(entry)
    return result


func _check_locale(locale: String, plan: Array[Dictionary]) -> void:
    var longest := _longest_words()
    for entry in plan:
        for text in _translations(entry):
            var filled := TextFit.shown(_filled(text, longest))
            for box: String in entry["boxes"]:
                _measure(locale, box, filled)
    # The titles of the missions in their toast, the regions on their route.
    var done := TranslationServer.translate("Done: {title}")
    for entry in plan:
        if (entry["boxes"] as Array).has("OBJECTIVE_TITLE"):
            var title := TranslationServer.translate(entry["id"])
            _measure(locale, "TOAST", TextFit.shown(Grammar.format(done, {"title": title})))
    var route := TranslationServer.translate(Journey.ROUTE_TITLE)
    for title: String in longest["regions"]:
        _measure(locale, "OBJECTIVE", TextFit.shown(route % title))


## The text as it is shown: translated, every form of a plural.
func _translations(entry: Dictionary) -> PackedStringArray:
    var id: String = entry["id"]
    var context: String = entry["context"]
    if str(entry["plural"]) == "":
        return PackedStringArray([TranslationServer.translate(id, context)])
    var forms := {}
    for n: int in PLURAL_NUMBERS:
        forms[TranslationServer.translate_plural(id, entry["plural"], n, context)] = true
    return PackedStringArray(forms.keys())


## The longest words of this language that fill other texts: the treasures
## ({thing}), the pods and their steps ({pod}: {name}); the regions' names.
func _longest_words() -> Dictionary:
    var result := {"thing": LONG_NAME, "pod": LONG_NAME, "pod_step": LONG_NAME, "regions": []}
    var pods: Array = Pods.TITLES.values()
    for entry in _all:
        var note := " ".join(entry["notes"] as Array)
        var text := Grammar.format(TranslationServer.translate(entry["id"], entry["context"]))
        var key := ""
        if note.begins_with("A treasure"):
            key = "thing"
        elif note.begins_with("The name of a pod") or pods.has(entry["id"]):
            key = "pod"
        elif str(entry["context"]) == "pod":
            key = "pod_step"
        elif note.begins_with("The name of a region"):
            (result["regions"] as Array).append(text)
        if key != "" and text.length() > str(result[key]).length():
            result[key] = text
    return result


## A text filled in as the game does (Grammar.format): the players' names
## long, the numbers wide, the other words the longest of their kind.
func _filled(text: String, longest: Dictionary) -> String:
    var args := {}
    for found in _placeholder.search_all(text):
        var key := found.get_string(1)
        if key in ["she", "She", "her", "hers"]:
            args[key] = _longer(key)
        elif NUMBERS.has(key):
            args[key] = NUMBERS[key]
        elif key == "thing":
            args[key] = longest["thing"]
        elif key == "pod":
            args[key] = longest["pod"]
        else:
            args[key] = LONG_NAME
    if text.begins_with("{pod}") and args.has("name"):
        args["name"] = longest["pod_step"]
    return Grammar.format(text, args)


## The longer of a pronoun for a girl and for a boy.
func _longer(key: String) -> String:
    var other := {
        "she": TranslationServer.translate("he"),
        "She": TranslationServer.translate("He"),
        "her": TranslationServer.translate("him"),
        "hers": TranslationServer.translate("his"),
    }
    var boy: String = other[key]
    var girl := (
        TranslationServer.translate("her", "possessive")
        if key == "hers"
        else TranslationServer.translate(key)
    )
    return boy if boy.length() > girl.length() else girl


## Whether the text fits the box (TextFit, as the Hud draws it).
func _measure(locale: String, box_name: String, text: String) -> void:
    var box: Dictionary = _boxes[box_name]
    var item := "%s %s" % [box_name, text.c_escape()]
    if quick and _fits.has(item):
        return
    var before := failures
    _measured += 1
    if box.has("height"):
        var laid := TextFit.paragraph(_font, text, box)
        if not laid.fits:
            _check(
                false,
                (
                    "%s, %s: %d px high at %d px, more than %d: %s"
                    % [
                        locale,
                        box_name,
                        (
                            _font
                            . get_multiline_string_size(
                                text,
                                HORIZONTAL_ALIGNMENT_LEFT,
                                box["width"],
                                laid.size,
                                -1,
                                TextFit.BREAKS
                            )
                            . y
                        ),
                        laid.size,
                        box["tallest"],
                        text
                    ]
                )
            )
    elif not TextFit.line_fits(_font, text, box):
        var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, box["smallest"]).x
        _check(
            false,
            (
                "%s, %s: %d px wide at %d px, more than %d: %s"
                % [locale, box_name, wide, box["smallest"], box["width"], text]
            )
        )
    if failures == before:
        _fits.add(item)


## The boxes grown to their tallest stay on the screen, above its lower
## third (where the dolphin swims), as the Hud places them (HudTalk).
func _check_grown() -> void:
    var bottom := 1080.0 * 2.0 / 3.0
    var talk := HudLayout.TALK
    var remark := talk.position.y + 60.0 + 34.0 + float(TextFit.REMARK["tallest"]) + 8.0
    _check(remark <= bottom, "a remark grows too low (%d)" % remark)
    var line := talk.position.y + 50.0 + float(TextFit.TALK_LINE["tallest"]) + 10.0
    _check(line <= bottom, "a conversation's card grows too low (%d)" % line)
    var drop := float(TextFit.QUESTION["tallest"]) - float(TextFit.QUESTION["height"])
    var hint := talk.position.y + 360.0 + drop
    _check(hint <= bottom, "the answer cards drop too low (%d)" % hint)
    var rest := talk.position.y - 20.0 + talk.size.y + 190.0
    rest += float(TextFit.BREAK["tallest"]) - float(TextFit.BREAK["height"])
    _check(rest <= bottom, "the break's card grows too low (%d)" % rest)
