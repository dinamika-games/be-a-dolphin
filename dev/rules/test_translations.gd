extends SceneTree

## The translations as the game loads them (translations/README.md; the texts
## themselves are checked by `dev/translations/translations.py check`): every
## language of the picker (Languages.NAMES) has its .po listed in project.godot,
## which loads with its locale; Godot reads the plural forms of each as gettext
## means them; the fonts draw every character of every translation, of the
## English and of the languages' names (a Japanese text with the Japanese font:
## the fallbacks a language must not use do not count); the language of the
## computer is mapped, and the one chosen is remembered; Arabic is drawn from
## the right; a translation is used at once.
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

var failures := 0


func _initialize() -> void:
    _check_listed()
    _check_plurals()
    _check_fonts()
    _check_system()
    _check_remembered()
    _check_direction()
    _check_at_once()
    if failures == 0:
        print("PASS test_translations")
    quit(1 if failures > 0 else 0)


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
    _check(
        TextServerManager.get_primary_interface().has_feature(TextServer.FEATURE_BIDI_LAYOUT),
        "the text server cannot lay out right to left (Arabic)"
    )
    _check(
        TextServerManager.get_primary_interface().has_feature(TextServer.FEATURE_SHAPING),
        "the text server cannot join the letters (Arabic, Devanagari)"
    )
    var test := Translation.new()
    test.locale = "ar"
    test.add_message("Be a Dolphin", "كن دلفينًا")
    TranslationServer.add_translation(test)
    # Twice: the second time Arabic is served already (Languages.SERVED).
    for time in 2:
        Languages.use("ar")
        _check(Languages.current() == "ar", "Arabic is not the language")
        _check(Languages.is_right_to_left(), "the language is not right to left")
        _check(TranslationServer.translate("Be a Dolphin") == "كن دلفينًا", "Arabic not used")
        _check(Languages.directed("Mira").begins_with("\u200f"), "Arabic text is not directed")
        # A control placed before it is in the tree stays where it is placed.
        var placed := Button.new()
        placed.position = Vector2(100, 50)
        root.add_child(placed)
        _check(placed.position == Vector2(100, 50), "Arabic mirrors %s" % placed.position)
        placed.free()
        Languages.use("de")
        _check(Languages.directed("Mira") == "Mira", "German text is directed")
    Languages.use(Languages.SOURCE)
    TranslationServer.remove_translation(test)


## A translation is used as soon as the language is (the texts of the rules,
## Talk, are translated when they are made; the plurals by count).
func _check_at_once() -> void:
    var test := Translation.new()
    test.locale = "de"
    test.add_message("Be a Dolphin", "Sei ein Delfin")
    test.add_plural_message(
        "{left} ring to go", PackedStringArray(["noch {left} Ring", "noch {left} Ringe"])
    )
    TranslationServer.add_translation(test)
    Languages.use("de")
    _check(TranslationServer.translate("Be a Dolphin") == "Sei ein Delfin", "not translated")
    _check(
        (
            TranslationServer.translate_plural("{left} ring to go", "{left} rings to go", 3)
            == "noch {left} Ringe"
        ),
        "the plural is not translated"
    )
    Languages.use(Languages.SOURCE)
    _check(TranslationServer.translate("Be a Dolphin") == "Be a Dolphin", "English is not English")
    TranslationServer.remove_translation(test)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _fail(message)


func _fail(message: String) -> void:
    failures += 1
    print("FAIL " + message)
