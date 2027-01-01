extends "res://dev/rules/rule_test.gd"

## The translations as the game loads them (translations/README.md; the texts
## themselves are checked by `dev/translations/translations.py check`): every
## language of the picker (Languages.NAMES) has its .po listed in project.godot,
## which loads with its locale; Godot reads the plural forms of each as gettext
## means them; the fonts draw every character of every translation, of the
## English and of the languages' names (a Japanese text with the Japanese font:
## the fallbacks a language must not use do not count); the language of the
## computer is mapped, and the one chosen is remembered; Arabic is drawn from
## the right; a translation is used at once; the forms for the players and
## the numbers are picked (Grammar, AddressedTranslation).
## Run with `godot --headless --path . --script dev/rules/test_translations.gd`.

const SETTINGS := "user://test_translations_settings.cfg"
const TEMPORARY := "user://test_translations_plural.po"
## For each locale, numbers and the plural form gettext picks for each.
const PLURALS := {
    "de": [[0, 1], [1, 0], [2, 1], [21, 1]],
    "pl": [[1, 0], [2, 1], [4, 1], [5, 2], [12, 2], [22, 1], [25, 2]],
    "it": [[1, 0], [2, 1]],
    "es": [[1, 0], [2, 1]],
    "fr": [[0, 0], [1, 0], [2, 1]],
    "sq": [[1, 0], [2, 1]],
    "tr": [[1, 0], [2, 1]],
    "hr": [[1, 0], [21, 0], [3, 1], [24, 1], [5, 2], [11, 2], [12, 2]],
    "ar": [[0, 0], [1, 1], [2, 2], [5, 3], [11, 4], [99, 4], [100, 5], [103, 3]],
    "zh_CN": [[1, 0], [2, 0]],
    "ja": [[1, 0], [2, 0]],
    "ko": [[1, 0], [2, 0]],
    "hi": [[0, 0], [1, 0], [2, 1]],
    "ru": [[1, 0], [21, 0], [2, 1], [5, 2], [11, 2], [111, 2]],
}


func _initialize() -> void:
    _check_listed()
    _check_plurals()
    _check_fonts()
    _check_system()
    _check_remembered()
    _check_direction()
    _check_at_once()
    _check_grammar()
    _check_forms_for_two()
    if failures == 0:
        print("PASS test_translations")
    finish()


## Every language but English has its .po in project.godot, loading with its locale.
func _check_listed() -> void:
    var listed: PackedStringArray = ProjectSettings.get_setting(
        "internationalization/locale/translations", PackedStringArray()
    )
    _check(
        str(ProjectSettings.get_setting("internationalization/locale/fallback")) == "en",
        "the fallback is not English"
    )
    for locale: String in Languages.NAMES:
        if locale == Languages.SOURCE:
            continue
        var path := "res://translations/%s.po" % locale
        _check(listed.has(path), "project.godot does not list " + path)
        var loaded: Translation = load(path)
        _check(loaded != null, "%s does not load" % path)
        if loaded != null:
            var served: String = Languages.SERVED.get(locale, locale)
            _check(loaded.locale in [locale, served], "%s loads as %s" % [path, loaded.locale])
    _check(listed.size() == Languages.NAMES.size() - 1, "project.godot lists other .po files")
    _check(PLURALS.size() == Languages.NAMES.size() - 1, "PLURALS misses a language")


## Godot picks the plural form gettext means, by the header of each .po.
func _check_plurals() -> void:
    for locale: String in PLURALS:
        var header := _header_of("res://translations/%s.po" % locale)
        var forms := RegEx.create_from_string("Plural-Forms: ([^\\\\]*)\\\\n").search(header)
        if forms == null:
            _fail("%s.po has no Plural-Forms" % locale)
            continue
        var count := int(RegEx.create_from_string("nplurals=(\\d+)").search(header).get_string(1))
        var text := 'msgid ""\nmsgstr ""\n"Language: %s\\n"\n' % locale
        text += '"Content-Type: text/plain; charset=UTF-8\\n"\n'
        text += '"Plural-Forms: %s\\n"\n\n' % forms.get_string(1)
        text += 'msgid "{n} fish"\nmsgid_plural "{n} fishes"\n'
        for k in count:
            text += 'msgstr[%d] "form %d"\n' % [k, k]
        var file := FileAccess.open(TEMPORARY, FileAccess.WRITE)
        file.store_string(text)
        file.close()
        var translation: Translation = ResourceLoader.load(
            TEMPORARY, "", ResourceLoader.CACHE_MODE_IGNORE
        )
        if translation == null:
            _fail("%s: a .po with its plural forms does not load" % locale)
            continue
        for case: Array in PLURALS[locale]:
            var got := str(translation.get_plural_message("{n} fish", "{n} fishes", int(case[0])))
            _check(
                got == "form %d" % int(case[1]),
                "%s: %d takes %s, not form %d" % [locale, case[0], got, case[1]]
            )
    DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMPORARY))


func _header_of(path: String) -> String:
    var text := FileAccess.get_file_as_string(path)
    var end := text.find("\n\n", text.find('msgid ""'))
    return text.substr(0, end)


## The fonts draw every character: the game's font and the fallbacks
## Languages gives it, those a language must not use left out.
func _check_fonts() -> void:
    var font := FontFile.new()
    font.data = (ThemeDB.fallback_font as FontFile).data
    Languages.add_fonts(font)
    _check(font.fallbacks.size() == Languages.FONTS.size(), "a font of the languages is missing")
    # English and the names of the languages, in any language.
    var everywhere := _characters(
        FileAccess.get_file_as_string("res://translations/be_a_dolphin.pot")
    )
    for name: String in Languages.NAMES.values():
        everywhere.merge(_characters('"%s"' % name))
    _check_drawn(font, "", everywhere, "the English or a language's name")
    for locale: String in Languages.NAMES:
        if locale == Languages.SOURCE:
            continue
        var text := FileAccess.get_file_as_string("res://translations/%s.po" % locale)
        _check_drawn(font, locale, _characters(_translations_of(text)), locale + ".po")


## The text of the msgstr of a .po (not of its English, nor its comments).
func _translations_of(text: String) -> String:
    var result := ""
    var in_msgstr := false
    for line in text.split("\n"):
        if line.begins_with("msgstr"):
            in_msgstr = true
        elif not line.begins_with('"'):
            in_msgstr = false
        if in_msgstr:
            result += line + "\n"
    return result


## The characters between quotes, but the ASCII controls and the escapes.
func _characters(text: String) -> Dictionary:
    var result := {}
    var quoted := RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')
    for found in quoted.search_all(text):
        var inside := found.get_string(1).c_unescape()
        for k in inside.length():
            var code := inside.unicode_at(k)
            if code >= 0x20 and code != 0x200F and code != 0x200E:
                result[code] = true
    return result


func _check_drawn(font: FontFile, locale: String, characters: Dictionary, where: String) -> void:
    var language := locale.get_slice("_", 0)
    var fonts: Array[Font] = [font]
    for fallback in font.fallbacks:
        var file := fallback as FontFile
        if (
            locale != ""
            and file != null
            and file.get_language_support_overrides().has(language)
            and not file.get_language_support_override(language)
        ):
            continue
        fonts.append(fallback)
    var missing := PackedStringArray()
    for code: int in characters:
        var drawn := false
        for one in fonts:
            if one.has_char(code):
                drawn = true
                break
        if not drawn:
            missing.append("%s (U+%04X)" % [char(code), code])
    _check(
        missing.is_empty(),
        (
            "%s: no font draws %s; run venv/bin/python -I dev/translations/make_fonts.py"
            % [where, ", ".join(missing.slice(0, 20))]
        )
    )


## The language of the computer: the game's if it has it, the Latin one for
## Bosnian, Serbian and Montenegrin, Chinese for every Chinese, else English.
func _check_system() -> void:
    var cases := {
        "de_AT": "de",
        "de": "de",
        "en_GB": "en",
        "fr_CA": "fr",
        "pl_PL": "pl",
        "sr_Latn_RS": "hr",
        "sr_RS": "hr",
        "bs_BA": "hr",
        "hr_HR": "hr",
        "zh_CN": "zh_CN",
        "zh_TW": "zh_CN",
        "ja_JP": "ja",
        "ko_KR": "ko",
        "ar_EG": "ar",
        "hi_IN": "hi",
        "ru_RU": "ru",
        "sq_AL": "sq",
        "tr_TR": "tr",
        "pt_BR": "en",
        "": "en",
    }
    for locale: String in cases:
        var got := Languages.of_system(locale)
        _check(got == cases[locale], "the computer's %s gives %s" % [locale, got])


## The language chosen is the one the game starts in next time.
func _check_remembered() -> void:
    Languages.settings_path = SETTINGS
    DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
    _check(Languages.preferred() == Languages.of_system(OS.get_locale()), "no choice yet")
    Languages.choose("ja")
    _check(Languages.current() == "ja", "the choice is not used at once")
    _check(Languages.preferred() == "ja", "the choice is not remembered")
    Languages.choose("hr")
    _check(Languages.preferred() == "hr", "a second choice is not remembered")
    Languages.use(Languages.SOURCE)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
    Languages.settings_path = Languages.SETTINGS


func _check_direction() -> void:
    _check(Languages.is_right_to_left("ar"), "Arabic is not right to left")
    _check(not Languages.is_right_to_left("de"), "German is right to left")
    var server := TextServerManager.get_primary_interface()
    _check(
        server.has_feature(TextServer.FEATURE_BIDI_LAYOUT),
        "the text server cannot lay out right to left (Arabic)"
    )
    _check(
        server.has_feature(TextServer.FEATURE_SHAPING),
        "the text server cannot join the letters (Arabic, Devanagari)"
    )
    # Twice: the second time Arabic is served already (Languages.SERVED).
    # The real translation of the title is used, whatever its words.
    for time in 2:
        Languages.use("ar")
        _check(Languages.current() == "ar", "Arabic is not the language")
        _check(
            TranslationServer.get_locale() == Languages.SERVED.get("ar", "ar"),
            "Arabic is spoken under %s" % TranslationServer.get_locale()
        )
        _check(Languages.is_right_to_left(), "the language is not right to left")
        var title := TranslationServer.translate("Be a Dolphin")
        _check(_is_arabic(title), "Arabic not used: %s" % title)
        _check(_runs_from_right(server, title), "the Arabic title does not run from the right")
        _check(Languages.directed("Mira").begins_with("\u200f"), "Arabic text is not directed")
        _check(
            _runs_from_right(server, Languages.directed("Mira " + title)),
            "an Arabic text that begins with a name does not run from the right"
        )
        # A control placed before it is in the tree stays where it is placed,
        # and the screens are not mirrored; its text runs from the right.
        var placed := Button.new()
        placed.position = Vector2(100, 50)
        tree().root.add_child(placed)
        _check(placed.position == Vector2(100, 50), "Arabic mirrors %s" % placed.position)
        _check(not placed.is_layout_rtl(), "Arabic mirrors the layout of the screens")
        Languages.direct(placed)  # As the autoload does for every control added.
        _check(
            placed.text_direction == Control.TEXT_DIRECTION_RTL,
            "the text of a button does not run from the right in Arabic"
        )
        placed.free()
        Languages.use("de")
        _check(Languages.directed("Mira") == "Mira", "German text is directed")
        _check(not _runs_from_right(server, "Mira"), "German text runs from the right")
    Languages.use(Languages.SOURCE)


## Whether a text has Arabic letters.
func _is_arabic(text: String) -> bool:
    for i in text.length():
        var code := text.unicode_at(i)
        if code >= 0x0600 and code <= 0x06FF:
            return true
    return false


## Whether the text server lays a text out from the right (by its own letters).
func _runs_from_right(server: TextServer, text: String) -> bool:
    var shaped := server.create_shaped_text(TextServer.DIRECTION_AUTO)
    server.shaped_text_add_string(shaped, text, ThemeDB.fallback_font.get_rids(), 16)
    server.shaped_text_shape(shaped)
    var right := server.shaped_text_get_inferred_direction(shaped) == TextServer.DIRECTION_RTL
    server.free_rid(shaped)
    return right


## A translation is used as soon as the language is (the texts of the rules,
## Talk, are translated when they are made; the plurals by count).
func _check_at_once() -> void:
    var test := Translation.new()
    test.locale = "de"
    test.add_message("test_translations: at once", "sofort")
    test.add_plural_message(
        "test_translations: {left} ring", PackedStringArray(["{left} Ring", "{left} Ringe"])
    )
    TranslationServer.add_translation(test)
    Languages.use("de")
    _check(TranslationServer.translate("test_translations: at once") == "sofort", "not translated")
    _check(
        (
            TranslationServer.translate_plural(
                "test_translations: {left} ring", "test_translations: {left} rings", 3
            )
            == "{left} Ringe"
        ),
        "the plural is not translated"
    )
    Languages.use(Languages.SOURCE)
    _check(
        TranslationServer.translate("test_translations: at once") == "test_translations: at once",
        "English is not English"
    )
    TranslationServer.remove_translation(test)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _fail(message)


func _fail(message: String) -> void:
    failures += 1
    print("FAIL " + message)


func _check_grammar() -> void:
    for locale: String in PLURALS:
        for case: Array in PLURALS[locale]:
            var got := Grammar.plural_index(case[0], locale)
            _check(
                got == case[1],
                "Grammar: %s %d takes form %d, not %d" % [locale, case[0], got, case[1]]
            )
    _check(
        Grammar.plural_index(1, "en") == 0 and Grammar.plural_index(3, "en") == 1,
        "Grammar: English"
    )
    _check(Grammar.plural_index(5, "arb") == 3, "Grammar: Arabic as served")

    var text := "{you|Došao si|Došla si|Došli ste|Došle ste}, {mira|našao|našla} {niko|ga|je}."
    var before_addressed := Grammar.addressed
    var before_females := Grammar.females.duplicate()
    Grammar.addressed = 0
    Grammar.females.assign([true, false])
    _check(
        Grammar.address(text) == "Došla si, našla ga.",
        "Grammar: a girl and a boy: " + Grammar.address(text)
    )
    Grammar.females.assign([false, true])
    _check(
        Grammar.address(text) == "Došao si, našao je.",
        "Grammar: a boy and a girl: " + Grammar.address(text)
    )
    Grammar.addressed = 1
    _check(Grammar.address(text).begins_with("Došla si"), "Grammar: the second player alone")
    Grammar.addressed = -1
    var session := Session.current
    Session.current = Session.new()
    Session.current.two_players = true
    Grammar.females.assign([true, true])
    _check(Grammar.address(text).begins_with("Došle ste"), "Grammar: two girls")
    Grammar.females.assign([true, false])
    _check(Grammar.address(text).begins_with("Došli ste"), "Grammar: a girl and a boy together")
    _check(Grammar.address("{you|a|b}") == "a", "Grammar: two dolphins without their own form")
    var by_name := "{mira}! {you|Našao|Našla} si me."
    _check(Grammar.address(by_name) == "{mira}! Našla si me.", "Grammar: the girl of two, by name")
    _check(Grammar.address("{niko}! {you|a|b}") == "{niko}! a", "Grammar: the boy of two, by name")
    _check(
        Grammar.address("{mira}, {niko}! {you|a|b}") == "{mira}, {niko}! a",
        "Grammar: both of two, by name"
    )
    _check(
        Grammar.address("{mira}! {you|a|b|c|d}") == "{mira}! c",
        "Grammar: one named, with a form for two"
    )
    Grammar.females.assign([false, true])
    _check(Grammar.address(by_name) == "{mira}! Našao si me.", "Grammar: the boy first, by name")
    _check(Grammar.address("{niko}! {you|a|b}") == "{niko}! b", "Grammar: the girl second, by name")
    Grammar.females.assign([true, true])
    _check(Grammar.address("{you|a|b|c}") == "c", "Grammar: two girls without their own form")
    _check(Grammar.address("{you|a|b}") == "b", "Grammar: two girls with the forms for one")
    Session.current = session
    _check(Grammar.speaking_to(1, "{you|x|y}") == "{you|x|y}", "Grammar: English has no choices")

    var locale := TranslationServer.get_locale()
    TranslationServer.set_locale("ru")
    var fish := "{caught} {caught|рыбу|рыбы|рыб} из {count}"
    _check(Grammar.format(fish, {"caught": 1, "count": 5}) == "1 рыбу из 5", "Grammar: ru 1")
    _check(Grammar.format(fish, {"caught": 3, "count": 5}) == "3 рыбы из 5", "Grammar: ru 3")
    _check(Grammar.format(fish, {"caught": 11, "count": 15}) == "11 рыб из 15", "Grammar: ru 11")
    _check(
        Grammar.format(fish, {"count": 5}) == "{caught} {caught|рыбу|рыбы|рыб} из 5",
        "Grammar: later"
    )
    TranslationServer.set_locale("arb")
    var arabic := "{count|لا شيء|سمكة واحدة|سمكتان|{count} سمكات|{count} سمكة|{count} سمكة}"
    _check(Grammar.format(arabic, {"count": 2}) == "سمكتان", "Grammar: ar 2")
    _check(Grammar.format(arabic, {"count": 4}) == "4 سمكات", "Grammar: ar 4")
    _check(
        Grammar.format("{seconds|s|ss}", {"seconds": "2.5"}) != "{seconds|s|ss}",
        "Grammar: a decimal"
    )
    TranslationServer.set_locale(locale)

    # Every translation of the game picks the forms (Languages wraps them).
    Languages.address_players()
    for each: String in Languages.NAMES:
        if each == Languages.SOURCE:
            continue
        var translation := TranslationServer.get_translation_object(
            Languages.SERVED.get(each, each) if Languages.current() == each else each
        )
        if not translation is AddressedTranslation:
            translation = TranslationServer.get_translation_object(Languages.SERVED.get(each, each))
        _check(translation is AddressedTranslation, "Grammar: %s is not wrapped" % each)
    Grammar.addressed = before_addressed
    Grammar.females.assign(before_females)


## The texts of the missions two players can choose speak to both: a choice of
## the forms for whom they speak to needs one for two, unless the text names
## one of the two (translations/README.md).
func _check_forms_for_two() -> void:
    var texts: Dictionary[String, bool] = {}
    for mission in MissionRunner.load_catalog():
        if TwoPlayerGame.region_of(mission) == "":
            continue
        # (Of two players, only the first plays tag: "You're it!".)
        if not mission.steps.any(func(step: MissionStep) -> bool: return step is TagStep):
            texts[mission.title] = true
        for step in mission.steps:
            texts[step.objective] = true
            texts[step.hint] = true
            for line in step.done_lines:
                texts[line] = true
            if step is ChoiceStep:
                for line in (step as ChoiceStep).lines:
                    texts[line] = true
    _check(texts.size() > 500, "Two players: only %d texts of missions" % texts.size())
    var choice := RegEx.create_from_string("\\{you\\|([^{}]|\\{[A-Za-z_]+\\})*\\}")
    for locale: String in Languages.NAMES:
        # (In Hindi the form for one, "tum", is right for two as well.)
        if locale == Languages.SOURCE or locale == "hi":
            continue
        var translation: Translation = load("res://translations/%s.po" % locale)
        for text in texts:
            if text == "" or ("{mira}" in text) != ("{niko}" in text):
                continue
            for found in choice.search_all(String(translation.get_message(text))):
                _check(
                    found.get_string().count("|") >= 3,
                    "%s: no form for two in %s of: %s" % [locale, found.get_string(), text]
                )
