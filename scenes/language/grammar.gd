class_name Grammar
extends RefCounted

## The forms of a translated text which depend on the players and on the
## numbers (translations/README.md, "Who is spoken to, and the numbers"; as in
## the sibling games). The English texts need none of it; a translation asks
## for them in its msgstr:
##
## * the form for whom the text speaks to: [code]{you|došao si|došla si|došli
##   ste|došle ste}[/code] picks the form for one boy dolphin, one girl
##   dolphin, two dolphins with a boy among them and two girl dolphins (the
##   last two may be left out: two girls then take the third form, else the
##   girl's; two dolphins with a boy the boy's). A text speaks to the first
##   player in the story, and to both in the two players' game (`addressed`
##   for one of them alone). A text which names only one of the two and has no
##   form for both speaks to that one: "{mira}! {you|Našao|Našla} si me".
## * the form for a player spoken about: [code]{mira|našao|našla}[/code] for
##   the first player's dolphin ([code]{mira}[/code], a boy or a girl, as the
##   player chose), [code]{niko|...}[/code] for the second's.
## * a word which agrees with a number: [code]{caught|ribu|ribe|riba}[/code]
##   picks the form for the number of [code]{caught}[/code] by the plural rule
##   of the language (`plural_index`; as many forms as the language has, in the
##   order of the Plural-Forms of its .po). A form may hold the number itself:
##   [code]{count|سمكة واحدة|سمكتان|{count} سمكات|...}[/code].
##
## The forms of the players are chosen when a text is translated
## (AddressedTranslation: in every text, wherever it is shown); those of the
## numbers when it is filled in (`format`, which every filled-in text of the
## game goes through instead of String.format).

## The keys of the choices of the players' forms, by the player (-1: whom the
## text speaks to).
const PLAYERS := {"you": -1, "mira": 0, "niko": 1}

## Whom the texts speak to: -1 for the players of the game (the first player
## in the story, both in the two players' game), or the index of the one player
## alone (`speaking_to`).
static var addressed := -1

## The dolphins (true: a girl) of the players, when there is no session (a
## test, the start screen before the session is made); empty to take them from
## the session (Session.current), else a girl.
static var females: Array[bool] = []

## Pick the longest form of every choice instead, so that a test can check that
## every form fits.
static var longest_forms := false

static var _player_choice := RegEx.create_from_string(
    "\\{(you|mira|niko)\\|((?:[^{}]|\\{[A-Za-z_]+\\})*)\\}"
)
static var _number_choice := RegEx.create_from_string(
    "\\{([a-z_]+)\\|((?:[^{}]|\\{[A-Za-z_]+\\})*)\\}"
)


## Fill a translated text: its choices of the numbers by the numbers among the
## arguments, then its placeholders (as String.format). A placeholder with no
## argument stays, for a later filling (World.remark fills in the players).
static func format(text: String, args: Dictionary = {}) -> String:
    text = address(text)
    if "|" in text:
        var result := ""
        var at := 0
        for match in _number_choice.search_all(text):
            var key := match.get_string(1)
            if not args.has(key) or not _is_number(args[key]):
                continue
            result += text.substr(at, match.get_start() - at)
            at = match.get_end()
            result += _pick(match.get_string(2).split("|"), plural_index(_number(args[key])))
        text = result + text.substr(at)
    return text.format(args)


## Replace the choices of the players' forms in a text by the forms for the
## players (AddressedTranslation does it in every translated text).
static func address(text: String) -> String:
    if not "|" in text:
        return text
    var named := _named(text)
    var result := ""
    var at := 0
    for match in _player_choice.search_all(text):
        result += text.substr(at, match.get_start() - at)
        at = match.get_end()
        var forms := match.get_string(2).split("|")
        var player: int = PLAYERS[match.get_string(1)]
        if player < 0 and forms.size() < 3 and addressed < 0:
            player = named
        result += _pick(
            forms, _addressed_index() if player < 0 else (1 if is_female(player) else 0)
        )
    return result + text.substr(at)


## The one player whose name is in a text, or -1 for none or both.
static func _named(text: String) -> int:
    var first := "{mira}" in text
    if first == ("{niko}" in text):
        return -1
    return 0 if first else 1


## Translate a text spoken to one player alone (`addressed`), e.g., the
## warning to the dolphin who swims away from the two players' region.
static func speaking_to(player: int, text: String, context := "") -> String:
    var before := addressed
    addressed = player
    var result := String(TranslationServer.translate(text, context))
    addressed = before
    return result


## Whether a player's dolphin is a girl.
static func is_female(player: int) -> bool:
    if not females.is_empty():
        return females[mini(player, females.size() - 1)]
    if Session.current != null:
        return Session.current.is_female(player)
    return true


## Which form of a [code]{you|...}[/code] choice the text takes: 0 for one boy,
## 1 for one girl, 2 for two with a boy among them, 3 for two girls.
static func addressed_index() -> int:
    return _addressed_index()


static func _addressed_index() -> int:
    var players: Array[int] = []
    if addressed >= 0:
        players.append(addressed)
    elif Session.current != null and Session.current.two_players:
        players.append_array([0, 1])
    else:
        players.append(0)
    if players.size() == 1:
        return 1 if is_female(players[0]) else 0
    for player in players:
        if not is_female(player):
            return 2
    return 3


## The form of a choice: a missing third or fourth form of [code]{you|...}[/code]
## falls back as `Grammar` says; a missing form of a number, the last.
static func _pick(forms: PackedStringArray, index: int) -> String:
    if longest_forms:
        var longest := ""
        for form in forms:
            if form.length() > longest.length():
                longest = form
        return longest
    if index == 3 and forms.size() < 4:
        index = 2 if forms.size() == 3 else 1
    if index == 2 and forms.size() < 3:
        index = 0
    return forms[clampi(index, 0, forms.size() - 1)]


static func _is_number(value: Variant) -> bool:
    if value is int or value is float:
        return true
    return value is String and (value as String).is_valid_float()


static func _number(value: Variant) -> int:
    if value is String:
        return int(float(value))
    return int(value)


## Which form of a word goes with a number in the language of the moment: the
## plural rule of its .po (Plural-Forms, dev/translations/translations.py).
static func plural_index(count: int, locale := "") -> int:
    var language := (TranslationServer.get_locale() if locale == "" else locale).get_slice("_", 0)
    var n := absi(count)
    match language:
        "fr", "hi":
            return 0 if n <= 1 else 1
        "ru", "hr", "sr", "bs":
            if n % 10 == 1 and n % 100 != 11:
                return 0
            if n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 10 or n % 100 >= 20):
                return 1
            return 2
        "pl":
            if n == 1:
                return 0
            if n % 10 >= 2 and n % 10 <= 4 and (n % 100 < 10 or n % 100 >= 20):
                return 1
            return 2
        "ar", "arb":
            if n <= 2:
                return n
            if n % 100 >= 3 and n % 100 <= 10:
                return 3
            if n % 100 >= 11:
                return 4
            return 5
        "zh", "ja", "ko":
            return 0
    return 0 if n == 1 else 1
