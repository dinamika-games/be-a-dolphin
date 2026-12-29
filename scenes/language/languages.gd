class_name Languages
extends Node

## The languages of the game (translations/README.md): English, the source and
## the fallback, and the translations in translations/<locale>.po (gettext,
## listed in project.godot). The autoload `Language` gives the game's font the
## fonts of the letters it lacks (Arabic, Devanagari, Chinese, Japanese,
## Korean: assets/fonts/, made by dev/translations/make_fonts.py) and starts the
## game in the language chosen last (the settings, not a voyage), else in the
## computer's if the game has it, else in English. The start screen's globe
## picks another (`choose`): it is used at once and remembered.
##
## The texts are translated where they are shown (`tr`, `tr_n`), so a text
## made by the rules is in the language of the moment it was made.

## Each locale, with its name in its own language and script, in the order of
## the picker (the .po of each: translations/<locale>.po).
const NAMES := {
    "en": "English",
    "de": "Deutsch",
    "pl": "Polski",
    "it": "Italiano",
    "es": "Español",
    "fr": "Français",
    "sq": "Shqip",
    "tr": "Türkçe",
    "hr": "Bosanski / Hrvatski / Srpski",
    "ar": "العربية",
    "zh_CN": "中文",
    "ja": "日本語",
    "ko": "한국어",
    "hi": "हिन्दी",
    "ru": "Русский",
}
const SOURCE := "en"
## The languages of a computer that read one of the game's: Bosnian, Serbian
## and Montenegrin the one Latin translation of Croatian, every Chinese the
## simplified one.
const SAME_AS := {"bs": "hr", "sr": "hr", "cnr": "hr", "sh": "hr", "zh": "zh_CN", "arb": "ar"}
## The languages written from right to left.
const RIGHT_TO_LEFT := ["ar"]
## The locale a language is spoken under, where it is not its own: Arabic as
## "arb" (Standard Arabic), which Godot does not take for right to left. Under
## "ar" Godot mirrors every control placed before it is in the tree (against a
## parent of no size, so off the screen), and the game places them so; its
## screens are laid out by hand, so they stay as they are and only the texts run
## from the right (`direct`, `directed`; the letters are joined all the same).
const SERVED := {"ar": "arb"}
## The fonts added to the game's own (Open Sans), and the languages each must
## not draw (so that a Japanese text takes its kanji from the Japanese font,
## not from the Chinese one before it).
const FONTS := [
    ["res://assets/fonts/NotoSansArabic-SemiBold.ttf", []],
    ["res://assets/fonts/NotoSansDevanagari-SemiBold.ttf", []],
    ["res://assets/fonts/NotoSansSC-SemiBold.ttf", ["ja", "ko"]],
    ["res://assets/fonts/NotoSansJP-SemiBold.ttf", ["zh", "ko"]],
    ["res://assets/fonts/NotoSansKR-SemiBold.ttf", ["zh", "ja"]],
]
## The settings of the game (not of a voyage): the language.
const SETTINGS := "user://settings.cfg"

## Where the settings are kept (a test keeps its own).
static var settings_path := SETTINGS

## The translations wrapped by `address_players`, to unwrap at the exit.
static var _addressed: Array[AddressedTranslation] = []


func _enter_tree() -> void:
    add_fonts(ThemeDB.fallback_font)
    # The screens are not mirrored for Arabic (SERVED).
    get_tree().root.set_layout_direction(Window.LAYOUT_DIRECTION_LTR)
    get_tree().node_added.connect(direct)
    address_players()
    use(preferred())


## Let every translation pick the forms for the players (AddressedTranslation,
## Grammar): each .po of project.godot is wrapped in one, once.
static func address_players() -> void:
    for locale: String in NAMES:
        if locale == SOURCE:
            continue
        var translation: Translation = null
        for each: String in [locale, SERVED.get(locale, locale)]:
            var found := TranslationServer.get_translation_object(each)
            if found != null and found.locale == each:
                translation = found
        if translation == null or translation is AddressedTranslation:
            continue
        var addressed := AddressedTranslation.new(translation)
        TranslationServer.remove_translation(translation)
        TranslationServer.add_translation(addressed)
        _addressed.append(addressed)


# NOTE (mristin):
# The wrapped translations are scripts (AddressedTranslation), which must leave
# the TranslationServer before the scripting ends at the exit; otherwise the
# engine crashes when it frees them (as in the sibling games). The .po
# translations take their places again.
func _exit_tree() -> void:
    for addressed in _addressed:
        TranslationServer.remove_translation(addressed)
        TranslationServer.add_translation(addressed.inner)
    _addressed.clear()


## Give a font the fonts of the letters it lacks, as its fallbacks.
static func add_fonts(font: Font) -> void:
    if font == null or not font.fallbacks.is_empty():
        return
    var fallbacks: Array[Font] = []
    for spec: Array in FONTS:
        var path: String = spec[0]
        if not ResourceLoader.exists(path):
            push_warning("Languages: no font %s (dev/translations/make_fonts.py)" % path)
            continue
        var added: Font = load(path)
        if added is FontFile:
            for language: String in spec[1]:
                (added as FontFile).set_language_support_override(language, false)
        fallbacks.append(added)
    font.fallbacks = fallbacks


## The language to start in: the one chosen last, else the computer's (if the
## game has it), else English.
static func preferred() -> String:
    var settings := ConfigFile.new()
    if settings.load(settings_path) == OK:
        var chosen := str(settings.get_value("game", "language", ""))
        if NAMES.has(chosen):
            return chosen
    return of_system(OS.get_locale())


## The game's language for a locale of a computer ("de_AT" is German, "sr_Latn"
## the Croatian, "zh_TW" the Chinese), or English if the game does not have it.
static func of_system(locale: String) -> String:
    var normal := locale.replace("-", "_")
    if NAMES.has(normal):
        return normal
    var language := normal.get_slice("_", 0).to_lower()
    if NAMES.has(language):
        return language
    return SAME_AS.get(language, SOURCE)


## The language of the game now.
static func current() -> String:
    return of_system(TranslationServer.get_locale())


## Speak this language from now on, and remember it for the next start.
static func choose(locale: String) -> void:
    use(locale)
    var settings := ConfigFile.new()
    settings.load(settings_path)
    settings.set_value("game", "language", locale)
    settings.save(settings_path)


## Speak this language (Control nodes then translate their texts again; the
## screens built from code build theirs again, StartScreen).
static func use(locale: String) -> void:
    if not NAMES.has(locale):
        locale = SOURCE
    var served: String = SERVED.get(locale, locale)
    # Every translation of the language (the game's .po, any added) moves to
    # the locale it is served under.
    while served != locale:
        var translation := TranslationServer.get_translation_object(locale)
        if translation == null or translation.locale != locale:
            break
        translation.locale = served
    TranslationServer.set_locale(served)
    var tree := Engine.get_main_loop() as SceneTree
    if tree != null and tree.root != null:
        _direct_all(tree.root)


## Let the texts of a control run in the direction of the language (from the
## right in Arabic); the autoload does it for every control added.
static func direct(node: Node) -> void:
    if node is Label or node is Button or node is LineEdit or node is RichTextLabel:
        node.set(
            "text_direction",
            Control.TEXT_DIRECTION_RTL if is_right_to_left() else Control.TEXT_DIRECTION_INHERITED
        )


static func _direct_all(node: Node) -> void:
    direct(node)
    for child in node.get_children():
        _direct_all(child)


static func is_right_to_left(locale: String = "") -> bool:
    return (current() if locale == "" else locale) in RIGHT_TO_LEFT


## A text to draw (CanvasItem.draw_string) laid out in the direction of the
## language: in Arabic it starts at the right even when it begins with a name
## in Latin letters (a right-to-left mark first).
static func directed(text: String) -> String:
    if text != "" and is_right_to_left():
        return "\u200f" + text
    return text
