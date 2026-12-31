#!/usr/bin/env python3
"""
The translations of the game (translations/README.md): gettext, with English
as the source and the fallback.

* ``extract`` rebuilds translations/be_a_dolphin.pot from the code and the data:
  every literal passed to ``tr``, ``tr_n``, ``atr``, ``atr_n``,
  ``TranslationServer.translate`` and ``translate_plural`` in scenes/ (the
  context too, when it is a literal); every string of the declaration after a
  ``# i18n`` comment (``// i18n`` in C#: the texts kept in constants and
  translated where they are shown, such as ``Dives.LOOKS``; ``# i18n(context):``
  gives them a context), but the ids; the
  texts of the data (data/**/*.tres: the missions, the regions, the caves), by
  the fields of their classes (FIELDS); and the ``text`` of the scenes. A
  comment ``# TRANSLATORS: ...`` before a statement goes to the translators with
  its strings.
* ``merge`` brings every translations/<locale>.po up to date with the template:
  the same entries in the same order, each keeping its translation; a
  translation no longer asked for is kept at the end as an obsolete entry
  (``#~``), for reference.
* ``check`` (run by precommit.py) fails if the template is not what
  ``extract`` would write, or if a .po does not parse, has the wrong header or
  plural forms, is not merged with the template, or changes a placeholder
  (``{mira}``, ``%s``, ``%d``...) or a line break of a translated entry. An
  incomplete .po is allowed (the translations are being written), unless its
  locale is in COMPLETE_LOCALES or ``--strict`` is given. ``--locale de``
  checks the template and that one .po only (a translator's own).

Run: venv/bin/python dev/translations/translations.py extract|merge|check \
  [--strict] [--locale <locale>]
"""

import argparse
import dataclasses
import pathlib
import re
import sys
from typing import Dict, Iterator, List, Optional, Tuple

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
DIRECTORY = REPO_ROOT / "translations"
TEMPLATE = DIRECTORY / "be_a_dolphin.pot"

# The locales of the game (English is the source): the name of each in its
# own language and script (as the language picker shows it,
# scenes/language/languages.gd) and its plural forms (the gettext rule).
TWO_FORMS = "nplurals=2; plural=(n != 1);"
SLAVIC_FORMS = (
    "nplurals=3; plural=(n%10==1 && n%100!=11 ? 0 : "
    "n%10>=2 && n%10<=4 && (n%100<10 || n%100>=20) ? 1 : 2);"
)
LOCALES: Dict[str, Tuple[str, str]] = {
    "de": ("Deutsch", TWO_FORMS),
    "pl": (
        "Polski",
        "nplurals=3; plural=(n==1 ? 0 : " "n%10>=2 && n%10<=4 && (n%100<10 || n%100>=20) ? 1 : 2);",
    ),
    "it": ("Italiano", TWO_FORMS),
    "es": ("Español", TWO_FORMS),
    "fr": ("Français", "nplurals=2; plural=(n > 1);"),
    "sq": ("Shqip", TWO_FORMS),
    "tr": ("Türkçe", TWO_FORMS),
    "hr": ("Bosanski / Hrvatski / Srpski", SLAVIC_FORMS),
    "ar": (
        "العربية",
        "nplurals=6; plural=(n==0 ? 0 : n==1 ? 1 : n==2 ? 2 : "
        "n%100>=3 && n%100<=10 ? 3 : n%100>=11 ? 4 : 5);",
    ),
    "zh_CN": ("中文", "nplurals=1; plural=0;"),
    "ja": ("日本語", "nplurals=1; plural=0;"),
    "ko": ("한국어", "nplurals=1; plural=0;"),
    "hi": ("हिन्दी", "nplurals=2; plural=(n > 1);"),
    "ru": ("Русский", SLAVIC_FORMS),
}

# THE SWITCH: the locales whose translation must be complete. Add a locale
# here once its translation is done, so that a new text without its
# translation fails the check (a .po translated completely is held to it
# anyway). With --strict, every locale must be complete.
COMPLETE_LOCALES: List[str] = [
    "de",
    "pl",
    "it",
    "es",
    "fr",
    "sq",
    "tr",
    "hr",
    "ar",
    "zh_CN",
    "ja",
    "ko",
    "hi",
    "ru",
]

# Who the speaking characters are, by their id: what they are and whether a
# girl or a boy (translations/README.md, "Characters", is the same list for
# the translators). The comments of their lines say it ("Said by nona (Nona,
# a female dolphin)"), so that gendered verbs and adjectives agree.
UNSPECIFIED = "gender not given: avoid gendered forms, else masculine"
CHARACTERS: Dict[str, str] = {
    "nona": "Nona, a female dolphin, Mira's grandmother",
    "luna": "Luna, a female dolphin, Mira's mother",
    "brko": "Brko, a male dolphin",
    "iva": "Iva, a young female dolphin",
    "toni": "Toni, a young male dolphin",
    "mara": "Mara, a female dolphin, Pipo's mother",
    "pipo": "Pipo, a male calf",
    "lina": "Lina, a female calf, Pipo's sister",
    "vela": "Vela, a female dolphin who leads the cliff pod",
    "ruza": "Ruža, a young female dolphin",
    "grom": "Grom, a male dolphin who leads the far pod",
    "kisa": "Kiša, a young female dolphin",
    "val": "Val, a young male striped dolphin",
    "val_pod": "Val's family, striped dolphins (several; we)",
    "stina": "Stina, a female dolphin who leads the Kornati pod",
    "zora": "Zora, a young female dolphin, Stina's daughter",
    "bodo": "Bodo, a male calf, Stina's son",
    "kornati_calf": "Iskra, a female calf",
    "jadra": "Jadra, an old female dolphin",
    "maestral": "Maestral, an old male dolphin",
    "bonaca": "Bonaca, a female dolphin who leads the pod of the far islands",
    "pero": "Pero, a young male dolphin, Bonaca's son",
    "vis_calf": "Galeb, a male calf",
    "kora": "Kora, an old female loggerhead turtle",
    "jegi": "Jegi, an old female conger eel",
    "oki": "Oki, a female octopus",
    "gull": "the gull, a female gull",
    "kirnja": "Kirnja, an old male grouper",
    "vranka": "Vranka, a female shag",
    "sokolica": "Sokolica, a female falcon",
    "lada": "Lada, a young female loggerhead turtle",
    "perla": "Perla, a young female loggerhead turtle",
    "ston_turtle": "a young female loggerhead turtle",
    "vela_turtle": "a young female loggerhead turtle",
    "murina": "Murina, an old female moray eel",
    "medi": "Medi, a female Mediterranean monk seal (not a fish)",
    "tuna": "the tuna, a fish (the gender of the word in your language)",
    "devil_ray": "the devil ray, a fish (the gender of the word in your language)",
    "sunfish": "the sunfish, a fish (the gender of the word in your language)",
    "fin_whale": "the fin whale, a whale (the gender of the word in your language)",
    "sime": "Šime, an old fisherman (a man)",
    "bepo": "Bepo, a fisherman (a man)",
    "vela_luka_fisher": "Ante, an old fisherman (a man)",
    "kate": "Kate, a girl rowing with her grandmother",
    "nina": "Nina, a girl who fishes with her grandfather",
    "mussel_farmer": "the mussel farmer, a person (" + UNSPECIFIED + ")",
    "lim_farmer": "the mussel farmer of Lim, a person (" + UNSPECIFIED + ")",
    "ston_farmer": "the oyster farmer of Ston, a person (" + UNSPECIFIED + ")",
    "harbour_pilot": "the harbour pilot, a person (" + UNSPECIFIED + ")",
}
# What a character is, for the comment of its name, where its kind (which
# draws it) says less.
SPECIES = {
    "medi": "monk seal",
    "kirnja": "grouper",
    "fin_whale": "whale",
    "devil_ray": "ray",
}


def _who(character: str) -> str:
    """The id of a character, and who it is if it speaks (CHARACTERS)."""
    if character in CHARACTERS:
        return "%s (%s)" % (character, CHARACTERS[character])
    people = (
        "boat",
        "divers",
        "rangers",
        "ferry",
        "group",
        "falkusa",
        "barge",
        "hospital",
    )
    if character.endswith(people) or character.startswith("sailing") or character == "carrack":
        return "%s (people on a boat; %s)" % (character, UNSPECIFIED)
    return character


# The texts of the data: for the resources of each script (by its file
# name), the fields shown to the children, and what to tell the translators
# about them ({speaker} and {giver}: the field of the same resource).
STEP_FIELDS = {
    "objective": "What to do now (shown on the screen during the mission).",
    "hint": (
        "How to do it now, shown under what to do: the body's moves "
        '("the Swim line", "the Jump line": the lines over the camera picture).'
    ),
    "done_lines": "Said by {speaker} when this part of the mission is done.",
}
FIELDS: Dict[str, Dict[str, str]] = {
    "mission.gd": {
        "title": "The title of a mission.",
        "offer": "Said by {giver}, offering the mission.",
        "accept": "The player's answer that takes the mission (short).",
        "decline": "The player's answer that leaves the mission for later (short).",
    },
    "choice_step.gd": {
        **STEP_FIELDS,
        "lines": "Said by {speaker}, before the player chooses one of two answers.",
    },
    "choice_option.gd": {
        "answer": "An answer the player picks with an elbow (short, a few words).",
        "lines": "Said after the player chose this answer.",
    },
    "character_data.gd": {
        "name": "The name of a character of the sea (a {kind}): a proper name stays as it is.",
        "greetings": "Said by the character {id} when it has no mission for the player.",
    },
    "region_data.gd": {
        "title": "The name of a region of the sea (shown on the screen and the route to it).",
        "pod_titles": "The name of a pod of dolphins.",
    },
    "treasure.gd": {
        "name": 'A treasure, put into sentences as {{thing}} (e.g. "{{mira}} found {{thing}}!").',
        "fact": "Said when the treasure is brought: a true fact for children.",
    },
    "cave_data.gd": {"name": "The name of a sea cave, shown when the player swims in."},
}
STEP_DIRECTORY = "scenes/missions/steps/"

# Where the texts are: the code (but the test scenes) and the data.
CODE_GLOBS = ["scenes/**/*.gd", "scenes/**/*.cs"]
SCENE_GLOBS = ["scenes/**/*.tscn"]
DATA_GLOBS = ["data/**/*.tres"]
SKIPPED_DIRECTORIES = {"tests"}

TR_FUNCTIONS = {"tr": "single", "atr": "single", "tr_n": "plural", "atr_n": "plural"}
SERVER_FUNCTIONS = {"translate": "single", "translate_plural": "plural"}

# A string of an i18n declaration that is an id, a path or a format, not a text.
ID_RE = re.compile(r"[a-z0-9_./:%\-]*")

# The placeholders a translation must keep: {name} and the % formats.
PLACEHOLDER_RE = re.compile(r"\{[A-Za-z_][A-Za-z0-9_]*\}|%(?:\.\d+)?[sdfi%]")

# A choice of forms in a translation (scenes/language/grammar.gd): for whom the
# text speaks to ({you|...}: one boy, one girl, two with a boy, two girls; the
# last two may be left out), for a player spoken about ({mira|boy|girl},
# {niko|boy|girl}), or for a number ({caught|one|few|many}: as many forms as
# the language's Plural-Forms). A form may hold placeholders ({count}).
CHOICE_RE = re.compile(r"\{([a-z_]+)\|((?:[^{}]|\{[A-Za-z_]+\})*)\}")
PLAYER_CHOICES = {"you": (2, 4), "mira": (2, 2), "niko": (2, 2)}
# The placeholders which are numbers wherever the game fills them in, so a
# word may agree with them (Grammar.format; {first} and {second} are names in
# one text, {seconds} may be a decimal).
NUMBERS = {
    "count",
    "caught",
    "seconds",
    "picked",
    "sharks",
    "chased",
    "level",
    "groups",
    "called",
    "score",
    "points",
    "total",
    "number",
    "left",
    "found",
    "combo",
    "tags",
    "leaps",
    "xp",
    "through",
    "step",
    "saved",
    "rings",
    "metres",
    "best",
}
# The old Italian names of the Croatian places, which a translation does not
# use (translations/README.md, "Names and places": the names of the map), but
# where the English does (the Republic of Ragusa).
EXONYM_RE = re.compile(
    r"\b(Ragusa|Pola|Rovigno|Sebenico|Zara|Spalato|Lussino|Lussinpiccolo|Lussingrande|"
    r"Cherso|Veglia|Lesina|Curzola|Lissa|Arbe|Parenzo|Fiume|Traù|Brioni|Incoronata|"
    r"Lagosta|Meleda|Sansego|Unie|Neresine|Abbazia|Capodistria|Pirano|Fasana|Medolino)\b"
)
# Where the texts are filled in: every text of the game goes through
# Grammar.format, which picks the forms of the numbers (String.format would leave
# the choices standing).
FORMAT_RE = re.compile(r"(?<![A-Za-z_])(?:Grammar)?\.\s*format\(")

TEMPLATE_NOTE = (
    "Be a Dolphin: the texts of the game, for children 7 to 10.\n"
    "Made by dev/translations/translations.py extract; do not edit by hand.\n"
    "See translations/README.md."
)
PO_NOTE = (
    "Be a Dolphin: the texts of the game, for children 7 to 10, in %s.\n"
    "Write the translations into the msgstr; translations/README.md says how.\n"
    "The entries come from the template (dev/translations/translations.py merge)."
)


# --- The entries --------------------------------------------------------------------


@dataclasses.dataclass
class Entry:
    msgid: str
    context: str = ""
    plural: str = ""
    comments: List[str] = dataclasses.field(default_factory=list)
    references: List[str] = dataclasses.field(default_factory=list)
    # For a .po: the translation, or one per plural form.
    msgstr: List[str] = dataclasses.field(default_factory=list)
    obsolete: bool = False

    @property
    def key(self) -> Tuple[str, str]:
        return (self.context, self.msgid)

    def translated(self) -> bool:
        return bool(self.msgstr) and all(s != "" for s in self.msgstr)


class Catalog:
    """The entries in the order they were first met, merged by context and text."""

    def __init__(self) -> None:
        self.entries: Dict[Tuple[str, str], Entry] = {}

    def add(
        self,
        msgid: str,
        reference: str,
        context: str = "",
        plural: str = "",
        comment: str = "",
    ) -> None:
        if msgid.strip() == "":
            return
        key = (context, msgid)
        entry = self.entries.get(key)
        if entry is None:
            entry = Entry(msgid=msgid, context=context, plural=plural)
            self.entries[key] = entry
        if plural and not entry.plural:
            entry.plural = plural
        if comment and comment not in entry.comments:
            entry.comments.append(comment)
        if reference not in entry.references:
            entry.references.append(reference)


# --- Reading the code ---------------------------------------------------------------


@dataclasses.dataclass
class Token:
    kind: str  # "string", "name", "op", "comment", "newline", "other"
    text: str
    line: int
    # For a string: its prefix (&, ^, $, @, r).
    prefix: str = ""


def _unescape(body: str) -> str:
    if "\\" not in body:
        return body
    result = []
    k = 0
    while k < len(body):
        c = body[k]
        if c == "\\" and k + 1 < len(body):
            n = body[k + 1]
            simple = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "'": "'", "\\": "\\"}
            if n in simple:
                result.append(simple[n])
                k += 2
                continue
            if n == "u" and k + 5 < len(body) + 1:
                result.append(chr(int(body[k + 2 : k + 6], 16)))
                k += 6
                continue
            if n == "\n":
                k += 2
                continue
        result.append(c)
        k += 1
    return "".join(result)


_WORD_RE = re.compile(r"\w+")


def tokenize(text: str, csharp: bool = False) -> Iterator[Token]:
    """The tokens of GDScript (or C#) that matter here: strings, names,
    brackets and commas, comments and the ends of lines."""
    k = 0
    line = 1
    comment_start = "//" if csharp else "#"
    while k < len(text):
        c = text[k]
        if c == "\n":
            yield Token("newline", c, line)
            line += 1
            k += 1
            continue
        if c in " \t\r":
            k += 1
            continue
        if text.startswith(comment_start, k):
            end = text.find("\n", k)
            end = len(text) if end < 0 else end
            yield Token("comment", text[k:end], line)
            k = end
            continue
        if csharp and text.startswith("/*", k):
            end = text.find("*/", k)
            end = len(text) if end < 0 else end + 2
            line += text.count("\n", k, end)
            k = end
            continue
        prefix = ""
        if c in "&^$@r" and k + 1 < len(text) and text[k + 1] in "\"'":
            prefix = c
            k += 1
            c = text[k]
        elif csharp and text.startswith(("$@", "@$"), k) and text[k + 2 : k + 3] == '"':
            prefix = "$"
            k += 2
            c = text[k]
        if c in "\"'":
            start_line = line
            triple = text.startswith(c * 3, k)
            quote = c * 3 if triple else c
            j = k + len(quote)
            raw = prefix in ("r", "@")
            # (Most strings have no escape: straight to their end.)
            end = text.find(quote, j)
            if prefix != "@" and end >= 0 and text.find("\\", j, end) < 0:
                j = end
            while j < len(text) and not text.startswith(quote, j):
                if text[j] == "\\" and not raw:
                    j += 1
                elif raw and prefix == "@" and text.startswith('""', j):
                    j += 1
                j += 1
            body = text[k + len(quote) : j]
            line += body.count("\n")
            k = j + len(quote)
            value = body if raw else _unescape(body)
            if prefix == "@":
                value = body.replace('""', '"')
            yield Token("string", value, start_line, prefix)
            continue
        if c.isalpha() or c == "_":
            j = _WORD_RE.match(text, k).end()  # type: ignore
            yield Token("name", text[k:j], line)
            k = j
            continue
        if c in "()[]{},.+;":
            yield Token("op", c, line)
            k += 1
            continue
        if c == "\\" and text.startswith("\\\n", k):
            # A line continued.
            line += 1
            k += 2
            continue
        yield Token("other", c, line)
        k += 1


def _literal(tokens: List[Token]) -> Optional[str]:
    """The text of an argument made only of string literals joined by +."""
    parts = [t for t in tokens if t.kind not in ("newline", "comment")]
    if not parts or len(parts) % 2 == 0:
        return None
    text = []
    for index, token in enumerate(parts):
        if index % 2 == 0:
            if token.kind != "string" or token.prefix not in ("", "r", "@"):
                return None
            text.append(token.text)
        elif token.text != "+":
            return None
    return "".join(text)


def _arguments(tokens: List[Token], start: int) -> Tuple[List[List[Token]], int]:
    """The arguments of the call whose "(" is at `start`, and the index after ")"."""
    arguments: List[List[Token]] = [[]]
    depth = 0
    k = start + 1
    while k < len(tokens):
        token = tokens[k]
        if token.kind == "op" and token.text in "([{":
            depth += 1
        elif token.kind == "op" and token.text in ")]}":
            if depth == 0:
                return arguments, k + 1
            depth -= 1
        elif token.kind == "op" and token.text == "," and depth == 0:
            arguments.append([])
            k += 1
            continue
        arguments[-1].append(token)
        k += 1
    return arguments, k


def read_code(path: pathlib.Path, catalog: Catalog) -> None:
    reference = path.relative_to(REPO_ROOT).as_posix()
    csharp = path.suffix == ".cs"
    tokens = list(tokenize(path.read_text(encoding="utf-8"), csharp))
    marker_re = re.compile(r"^(?://|#+)\s*i18n(?:\(([^)]*)\))?(?::\s*(.*)|\s*$)")
    translators_re = re.compile(r"^(?://|#+)\s*TRANSLATORS:\s*(.*)$")
    # The comment for the translators, and whether the statement is an i18n
    # declaration, until the statement ends.
    pending_comment = ""
    pending_marker: Optional[Tuple[str, str]] = None
    marker_active: Optional[Tuple[str, str]] = None
    comment_active = ""
    depth = 0
    in_statement = False
    continuing = False
    k = 0
    while k < len(tokens):
        token = tokens[k]
        if token.kind == "comment":
            marker = marker_re.match(token.text)
            translators = translators_re.match(token.text)
            if marker and not in_statement:
                pending_marker = (
                    (marker.group(1) or "").strip(),
                    (marker.group(2) or "").strip(),
                )
                continuing = True
            elif translators and not in_statement:
                pending_comment = (pending_comment + " " + translators.group(1)).strip()
                continuing = True
            elif continuing and not in_statement:
                # The comment for the translators (or of the i18n marker) goes on.
                more = re.sub(r"^(?://|#+)\s*", "", token.text)
                if pending_marker is not None:
                    pending_marker = (
                        pending_marker[0],
                        (pending_marker[1] + " " + more).strip(),
                    )
                else:
                    pending_comment = (pending_comment + " " + more).strip()
            k += 1
            continue
        if token.kind == "newline":
            if in_statement and depth == 0 and not csharp:
                in_statement = False
                marker_active = None
                comment_active = ""
            k += 1
            continue
        continuing = False
        if not in_statement:
            in_statement = True
            marker_active = pending_marker
            comment_active = pending_comment
            pending_marker = None
            pending_comment = ""
        # (In C# the braces of the blocks hold statements: only the brackets
        # of the expressions count, and a statement ends at ; or a brace.)
        opening = "([" if csharp else "([{"
        closing = ")]" if csharp else ")]}"
        if token.kind == "op" and token.text in opening:
            depth += 1
        elif token.kind == "op" and token.text in closing:
            depth = max(0, depth - 1)
        elif csharp and token.kind == "op" and token.text in ";{}" and depth == 0:
            # (the strings of this token are already behind)
            in_statement = False
            marker_active = None
            comment_active = ""
            k += 1
            continue
        if marker_active is not None and token.kind == "string" and token.prefix in ("", "@"):
            if not ID_RE.fullmatch(token.text) and re.search(r"[A-Za-z]", token.text):
                context, about = marker_active
                comment = " ".join(c for c in (about, comment_active) if c)
                catalog.add(token.text, reference, context=context, comment=comment)
        # The calls of the translation functions.
        kind = None
        if token.kind == "name" and not csharp:
            if token.text in TR_FUNCTIONS and _next_is(tokens, k, "("):
                before = tokens[k - 1] if k > 0 else None
                # (not a function of that name declared here)
                if before is None or before.text != "func":
                    kind = TR_FUNCTIONS[token.text]
            elif (
                token.text in SERVER_FUNCTIONS
                and k >= 2
                and tokens[k - 1].text == "."
                and tokens[k - 2].text == "TranslationServer"
                and _next_is(tokens, k, "(")
            ):
                kind = SERVER_FUNCTIONS[token.text]
        if kind is not None:
            open_at = k + 1
            arguments, _ = _arguments(tokens, open_at)
            texts = [_literal(a) for a in arguments]
            if kind == "single" and texts and texts[0] is not None:
                context = texts[1] if len(texts) > 1 and texts[1] is not None else ""
                catalog.add(texts[0], reference, context=context, comment=comment_active)
            elif kind == "plural" and len(texts) >= 2 and texts[0] is not None:
                plural = texts[1] or ""
                context = texts[3] if len(texts) > 3 and texts[3] is not None else ""
                catalog.add(
                    texts[0],
                    reference,
                    context=context,
                    plural=plural,
                    comment=comment_active,
                )
        k += 1


def _next_is(tokens: List[Token], k: int, text: str) -> bool:
    return k + 1 < len(tokens) and tokens[k + 1].kind == "op" and tokens[k + 1].text == text


# --- Reading the data ---------------------------------------------------------------


def _godot_values(text: str) -> List[str]:
    """The strings of a value of a Godot text resource: a string, an array of
    strings, or the values (not the keys) of a dictionary."""
    tokens = [t for t in tokenize(text) if t.kind in ("string", "op", "other")]
    result = []
    for index, token in enumerate(tokens):
        if token.kind != "string" or token.prefix:
            continue
        following = tokens[index + 1] if index + 1 < len(tokens) else None
        if following is not None and following.text == ":":
            continue  # a key
        result.append(token.text)
    return result


def _sections(text: str) -> Iterator[Tuple[str, Dict[str, str]]]:
    """The sections of a Godot text resource: its heading and its properties
    (the value of each as text)."""
    heading = ""
    properties: Dict[str, str] = {}
    k = 0
    while k < len(text):
        end = text.find("\n", k)
        end = len(text) if end < 0 else end
        line = text[k:end]
        if line.startswith("["):
            if heading:
                yield heading, properties
            heading = line
            properties = {}
            k = end + 1
            continue
        match = re.match(r"^([A-Za-z_][A-Za-z0-9_/]*) = ", line)
        if not match:
            k = end + 1
            continue
        # The value runs on while a string or a bracket is open.
        j = k + len(match.group(0))
        depth = 0
        while j < len(text):
            c = text[j]
            if c == '"':
                j += 1
                while j < len(text) and text[j] != '"':
                    j += 2 if text[j] == "\\" else 1
            elif c in "([{":
                depth += 1
            elif c in ")]}":
                depth -= 1
            elif c == "\n" and depth <= 0:
                break
            j += 1
        properties[match.group(1)] = text[k + len(match.group(0)) : j]
        k = j + 1
    if heading:
        yield heading, properties


def read_data(path: pathlib.Path, catalog: Catalog) -> None:
    reference = path.relative_to(REPO_ROOT).as_posix()
    text = path.read_text(encoding="utf-8")
    scripts: Dict[str, str] = {}
    for heading, properties in _sections(text):
        found = re.match(r'\[ext_resource type="Script".*path="([^"]+)".*id="([^"]+)"', heading)
        if found:
            scripts[found.group(2)] = found.group(1)
            continue
        script = re.match(r'ExtResource\("([^"]+)"\)', properties.get("script", ""))
        if not script:
            continue
        path_of_script = scripts.get(script.group(1), "")
        name = path_of_script.rsplit("/", 1)[-1]
        fields = FIELDS.get(name)
        if fields is None and STEP_DIRECTORY in path_of_script:
            fields = STEP_FIELDS
        if fields is None:
            continue
        values = {key: _godot_values(value) for key, value in properties.items()}
        about = {
            key: (value[0] if value else "")
            for key, value in values.items()
            if key in ("speaker", "giver", "kind", "id")
        }
        about.setdefault("speaker", "")
        about.setdefault("giver", "")
        about.setdefault("kind", "dolphin")
        about.setdefault("id", "")
        if about["speaker"] == "":
            about["speaker"] = "the narrator (nobody)"
        else:
            about["speaker"] = _who(about["speaker"])
        if about["giver"]:
            about["giver"] = _who(about["giver"])
        about["kind"] = SPECIES.get(about["id"], about["kind"])
        if about["id"]:
            about["id"] = _who(about["id"])
        for field, comment in fields.items():
            for value in values.get(field, []):
                catalog.add(value, reference, comment=comment.format(**about))


def read_scene(path: pathlib.Path, catalog: Catalog) -> None:
    reference = path.relative_to(REPO_ROOT).as_posix()
    for _, properties in _sections(path.read_text(encoding="utf-8")):
        for field in ("text", "tooltip_text", "placeholder_text"):
            for value in _godot_values(properties.get(field, "")):
                catalog.add(value, reference)


def _files(globs: List[str]) -> List[pathlib.Path]:
    found = set()
    for pattern in globs:
        for path in REPO_ROOT.glob(pattern):
            relative = path.relative_to(REPO_ROOT)
            if SKIPPED_DIRECTORIES & set(relative.parts):
                continue
            found.add(path)
    return sorted(found)


def extract() -> Catalog:
    catalog = Catalog()
    for path in _files(CODE_GLOBS):
        read_code(path, catalog)
    for path in _files(SCENE_GLOBS):
        read_scene(path, catalog)
    for path in _files(DATA_GLOBS):
        read_data(path, catalog)
    return catalog


# --- Writing and reading .pot and .po -----------------------------------------------


def _quote(text: str) -> str:
    escaped = text.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t")
    if "\n" not in escaped:
        return '"%s"' % escaped
    # Broken after each line break, as gettext does.
    lines = escaped.split("\n")
    parts = [line + "\\n" for line in lines[:-1]] + ([lines[-1]] if lines[-1] else [])
    return '""\n' + "\n".join('"%s"' % p for p in parts)


def header(locale: str) -> str:
    if locale == "":
        language, forms = "", "nplurals=2; plural=(n != 1);"
    else:
        language, forms = locale, LOCALES[locale][1]
    fields = [
        "Project-Id-Version: Be a Dolphin",
        "Language: %s" % language,
        "MIME-Version: 1.0",
        "Content-Type: text/plain; charset=UTF-8",
        "Content-Transfer-Encoding: 8bit",
        "Plural-Forms: %s" % forms,
    ]
    if locale != "":
        fields.append("X-Language-Name: %s" % LOCALES[locale][0])
    return "".join(f + "\n" for f in fields)


def write_catalog(entries: List[Entry], locale: Optional[str]) -> str:
    """The text of the .pot (locale None) or of the .po of a locale."""
    out = []
    note = TEMPLATE_NOTE if locale is None else PO_NOTE % LOCALES[locale][0]
    for line in note.split("\n"):
        out.append("# " + line)
    out.append('msgid ""')
    out.append("msgstr " + _quote(header(locale or "")))
    nplurals = 2 if locale is None else _nplurals(LOCALES[locale][1])
    for entry in entries:
        out.append("")
        prefix = "#~ " if entry.obsolete else ""
        if not entry.obsolete:
            for comment in entry.comments:
                out.append("#. " + comment.replace("\n", " "))
            if entry.references:
                out.append("#: " + " ".join(entry.references))
        lines = []
        if entry.context:
            lines.append("msgctxt " + _quote(entry.context))
        lines.append("msgid " + _quote(entry.msgid))
        if entry.plural:
            lines.append("msgid_plural " + _quote(entry.plural))
            for n in range(nplurals):
                value = entry.msgstr[n] if n < len(entry.msgstr) else ""
                lines.append("msgstr[%d] %s" % (n, _quote(value)))
        else:
            value = entry.msgstr[0] if entry.msgstr else ""
            lines.append("msgstr " + _quote(value))
        for line in "\n".join(lines).split("\n"):
            out.append(prefix + line)
    return "\n".join(out) + "\n"


def _nplurals(forms: str) -> int:
    return int(re.search(r"nplurals\s*=\s*(\d+)", forms).group(1))


class PoError(Exception):
    pass


def parse_po(text: str) -> Tuple[str, List[Entry]]:
    """The header and the entries of a .po (the obsolete ones marked)."""
    entries: List[Entry] = []
    current: Optional[Entry] = None
    field: Optional[str] = None
    pending_comments: List[str] = []
    pending_references: List[str] = []

    def finish() -> None:
        nonlocal current
        if current is not None:
            entries.append(current)
        current = None

    def string_of(rest: str, number: int) -> str:
        rest = rest.strip()
        if len(rest) < 2 or not rest.startswith('"') or not rest.endswith('"'):
            raise PoError("line %d: a string in quotes expected: %s" % (number, rest))
        body = rest[1:-1]
        if re.search(r'(?<!\\)(?:\\\\)*"', body):
            raise PoError('line %d: an unescaped " in %s' % (number, rest))
        return _unescape(body)

    for number, raw in enumerate(text.split("\n"), 1):
        line = raw.rstrip("\r")
        obsolete = line.startswith("#~")
        if obsolete:
            line = line[2:].lstrip()
        if line.strip() == "":
            continue
        if line.startswith("#"):
            if line.startswith("#."):
                pending_comments.append(line[2:].strip())
            elif line.startswith("#:"):
                pending_references.extend(line[2:].split())
            continue
        keyword_match = re.match(
            r"^(msgctxt|msgid_plural|msgid|msgstr(?:\[(\d+)\])?)\s+(.*)$", line
        )
        if keyword_match:
            keyword = keyword_match.group(1)
            value = string_of(keyword_match.group(3), number)
            if keyword == "msgctxt" or (keyword == "msgid" and field != "msgctxt"):
                finish()
                field = None
                if current is None:
                    current = Entry(msgid="", obsolete=obsolete)
                    current.comments = pending_comments
                    current.references = pending_references
                    pending_comments, pending_references = [], []
            if current is None:
                raise PoError("line %d: %s before msgid" % (number, keyword))
            if keyword == "msgctxt":
                current.context = value
                field = "msgctxt"
            elif keyword == "msgid":
                current.msgid = value
                field = "msgid"
            elif keyword == "msgid_plural":
                current.plural = value
                field = "msgid_plural"
            else:
                index = int(keyword_match.group(2) or 0)
                if keyword_match.group(2) is not None and not current.plural:
                    raise PoError("line %d: msgstr[%d] without msgid_plural" % (number, index))
                if keyword_match.group(2) is None and current.plural:
                    raise PoError("line %d: msgstr without [n] for a plural" % number)
                if index != len(current.msgstr):
                    raise PoError("line %d: msgstr[%d] out of order" % (number, index))
                current.msgstr.append(value)
                field = "msgstr"
            continue
        if line.startswith('"'):
            if current is None or field is None:
                raise PoError("line %d: a string outside an entry" % number)
            value = string_of(line, number)
            if field == "msgctxt":
                current.context += value
            elif field == "msgid":
                current.msgid += value
            elif field == "msgid_plural":
                current.plural += value
            else:
                current.msgstr[-1] += value
            continue
        raise PoError("line %d: not understood: %s" % (number, line))
    finish()
    if not entries or entries[0].msgid != "" or entries[0].context != "":
        raise PoError('no header (msgid "") first')
    head = entries.pop(0)
    for entry in entries:
        if not entry.msgstr:
            raise PoError("no msgstr for %r" % entry.msgid)
    return (head.msgstr[0] if head.msgstr else ""), entries


def _header_fields(head: str) -> Dict[str, str]:
    result = {}
    for line in head.split("\n"):
        if ":" in line:
            key, value = line.split(":", 1)
            result[key.strip()] = value.strip()
    return result


# --- The commands -------------------------------------------------------------------


def command_extract() -> int:
    catalog = extract()
    DIRECTORY.mkdir(exist_ok=True)
    TEMPLATE.write_text(write_catalog(list(catalog.entries.values()), None), encoding="utf-8")
    strings, words = counts(list(catalog.entries.values()))
    print("Wrote %s: %d strings, %d words." % (TEMPLATE.relative_to(REPO_ROOT), strings, words))
    return 0


def counts(entries: List[Entry]) -> Tuple[int, int]:
    words = 0
    for entry in entries:
        for text in (entry.msgid, entry.plural):
            words += len(re.findall(r"[A-Za-zÀ-ž']+", PLACEHOLDER_RE.sub(" ", text)))
    return len(entries), words


def merged(template: List[Entry], locale: str, old: List[Entry]) -> List[Entry]:
    nplurals = _nplurals(LOCALES[locale][1])
    known = {e.key: e for e in old}
    result = []
    for entry in template:
        new = dataclasses.replace(entry, msgstr=[], obsolete=False)
        had = known.pop(entry.key, None)
        if had is not None and had.translated() and bool(had.plural) == bool(entry.plural):
            new.msgstr = list(had.msgstr)
        if entry.plural:
            new.msgstr = (new.msgstr + [""] * nplurals)[:nplurals]
        else:
            new.msgstr = new.msgstr[:1] or [""]
        result.append(new)
    for entry in old:
        if entry.key in known and entry.translated():
            result.append(dataclasses.replace(entry, obsolete=True, comments=[], references=[]))
    return result


def command_merge() -> int:
    _, template = parse_po(TEMPLATE.read_text(encoding="utf-8"))
    for locale in LOCALES:
        path = DIRECTORY / ("%s.po" % locale)
        old: List[Entry] = []
        if path.exists():
            _, old = parse_po(path.read_text(encoding="utf-8"))
        entries = merged(template, locale, old)
        path.write_text(write_catalog(entries, locale), encoding="utf-8")
        done = sum(1 for e in entries if not e.obsolete and e.translated())
        print("%s: %d of %d translated" % (path.relative_to(REPO_ROOT), done, len(template)))
    return 0


def placeholders(text: str) -> List[str]:
    return sorted(PLACEHOLDER_RE.findall(text))


# The pronouns of the first player (Session.words): a language may leave them
# out, use them where the English does not, or say the name ({mira}) instead.
PRONOUNS = {"{she}", "{She}", "{her}", "{hers}"}


def without_choices(text: str) -> str:
    """A translation with each choice replaced by its key as a placeholder (a
    number's choice stands for the number) and the placeholders of its forms."""

    def plain(match: "re.Match[str]") -> str:
        inner = " ".join(PLACEHOLDER_RE.findall(match.group(2)))
        if match.group(1) in PLAYER_CHOICES:
            return inner
        return "{%s} %s" % (match.group(1), inner)

    return CHOICE_RE.sub(plain, text)


def choice_problems(english: str, plural: str, translation: str, nplurals: int) -> List[str]:
    """What is wrong with the choices of a translation (CHOICE_RE)."""
    problems: List[str] = []
    wanted = set(placeholders(english)) | set(placeholders(plural))
    for match in CHOICE_RE.finditer(translation):
        key, forms = match.group(1), match.group(2).split("|")
        if key in PLAYER_CHOICES:
            least, most = PLAYER_CHOICES[key]
            if not least <= len(forms) <= most:
                problems.append(
                    "the choice {%s|...} has %d forms, it takes %d to %d"
                    % (key, len(forms), least, most)
                )
            continue
        if "{%s}" % key not in wanted:
            problems.append("the choice {%s|...} is for no number of the English" % key)
        elif key not in NUMBERS:
            problems.append(
                "the choice {%s|...} is not for a number (NUMBERS in "
                "dev/translations/translations.py)" % key
            )
        elif nplurals == 1:
            problems.append("the choice {%s|...}: the language has one form only" % key)
        elif len(forms) != nplurals:
            problems.append(
                "the choice {%s|...} has %d forms, the language has %d (Plural-Forms)"
                % (key, len(forms), nplurals)
            )
    if "|" in CHOICE_RE.sub("", translation) and re.search(r"\{[a-z_]+\|", translation):
        problems.append("a choice which does not parse ({key|form|form})")
    return problems


def unformatted_texts() -> List[str]:
    """The places of the code which fill in a text but not by Grammar.format."""
    problems: List[str] = []
    for pattern in CODE_GLOBS:
        for path in sorted(REPO_ROOT.glob(pattern)):
            if path.name == "grammar.gd" or SKIPPED_DIRECTORIES & set(path.parts):
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                code = line.split("#", 1)[0] if not line.lstrip().startswith("#") else ""
                for match in FORMAT_RE.finditer(code):
                    if not match.group(0).startswith("Grammar"):
                        problems.append(
                            "%s:%d: fills in a text with String.format; use Grammar.format "
                            "(it picks the forms of the numbers)"
                            % (path.relative_to(REPO_ROOT).as_posix(), number)
                        )
    return problems


def placeholders_differ(english: str, plural: str, translation: str) -> bool:
    """Whether a translation changes the placeholders of the English: it must
    keep every one (but the pronouns), add none, and keep the % formats in
    their number and order (they are filled in by position). A plural form may
    leave out the number (as many languages do in the form for one)."""
    wanted = set(placeholders(english)) | set(placeholders(plural))
    translation = without_choices(translation)
    got = set(placeholders(translation))
    formats = [p for p in PLACEHOLDER_RE.findall(english) if p.startswith("%")]
    if [p for p in PLACEHOLDER_RE.findall(translation) if p.startswith("%")] != formats:
        return True
    allowed = wanted | PRONOUNS
    if wanted & PRONOUNS:
        allowed.add("{mira}")
    if not got <= allowed:
        return True
    needed = set(placeholders(english)) - PRONOUNS
    if plural:
        # The count may be left out of a form (the form for one: "a fish").
        return not (needed - set(placeholders(plural)) <= got or needed <= got)
    return not needed <= got


def check_po(path: pathlib.Path, locale: str, template: List[Entry], strict: bool) -> List[str]:
    problems: List[str] = []
    name = path.relative_to(REPO_ROOT).as_posix()
    try:
        head, entries = parse_po(path.read_text(encoding="utf-8"))
    except (PoError, UnicodeDecodeError) as error:
        return ["%s: does not parse: %s" % (name, error)]
    fields = _header_fields(head)
    if fields.get("Language") != locale:
        problems.append("%s: the header says Language: %s" % (name, fields.get("Language")))
    forms = LOCALES[locale][1]
    if fields.get("Plural-Forms", "").replace(" ", "") != forms.replace(" ", ""):
        problems.append("%s: Plural-Forms should be %s" % (name, forms))
    if "charset=UTF-8" not in fields.get("Content-Type", ""):
        problems.append("%s: Content-Type should say charset=UTF-8" % name)
    nplurals = _nplurals(forms)
    live = [e for e in entries if not e.obsolete]
    keys = [e.key for e in live]
    wanted = [e.key for e in template]
    if keys != wanted:
        missing = len(set(wanted) - set(keys))
        extra = len(set(keys) - set(wanted))
        problems.append(
            "%s: not merged with the template (%d entries missing, %d not in it); run "
            "venv/bin/python dev/translations/translations.py merge" % (name, missing, extra)
        )
    seen = set()
    by_key = {e.key: e for e in template}
    untranslated = 0
    for entry in live:
        label = "%s: %r" % (
            name,
            entry.msgid if len(entry.msgid) < 60 else entry.msgid[:57] + "...",
        )
        if entry.key in seen:
            problems.append("%s: twice" % label)
        seen.add(entry.key)
        source = by_key.get(entry.key)
        if source is not None and bool(source.plural) != bool(entry.plural):
            problems.append("%s: plural in one, not in the other" % label)
        if entry.plural and len(entry.msgstr) != nplurals:
            problems.append(
                "%s: %d plural forms, the language has %d" % (label, len(entry.msgstr), nplurals)
            )
        if not entry.translated():
            untranslated += 1
            if any(entry.msgstr):
                problems.append("%s: some plural forms are empty" % label)
            continue
        for value in entry.msgstr:
            for problem in choice_problems(entry.msgid, entry.plural, value, nplurals):
                problems.append("%s: %s" % (label, problem))
            for exonym in sorted(
                set(EXONYM_RE.findall(value)) - set(EXONYM_RE.findall(entry.msgid))
            ):
                problems.append(
                    "%s: says %s; the places keep the names of the map" % (label, exonym)
                )
            if placeholders_differ(entry.msgid, entry.plural, value):
                problems.append(
                    "%s: placeholders %s, the English has %s"
                    % (
                        label,
                        " ".join(placeholders(value)) or "none",
                        " ".join(placeholders(entry.msgid)) or "none",
                    )
                )
            if value.count("\n") != entry.msgid.count("\n"):
                problems.append("%s: the line breaks differ from the English" % label)
            if value != value.strip() and entry.msgid == entry.msgid.strip():
                problems.append("%s: spaces at the start or the end" % label)
    complete = untranslated == 0 and live
    must_be_complete = strict or locale in COMPLETE_LOCALES
    if untranslated and must_be_complete:
        problems.append("%s: %d entries not translated" % (name, untranslated))
    if not complete:
        print("%s: %d of %d translated" % (name, len(live) - untranslated, len(live)))
    return problems


def command_check(strict: bool, only: Optional[str] = None) -> int:
    problems: List[str] = []
    expected = write_catalog(list(extract().entries.values()), None)
    if not TEMPLATE.exists() or TEMPLATE.read_text(encoding="utf-8") != expected:
        problems.append(
            "%s is not up to date with the code and the data; run "
            "venv/bin/python dev/translations/translations.py extract, then merge"
            % TEMPLATE.relative_to(REPO_ROOT)
        )
        template = parse_po(expected)[1]
    else:
        template = parse_po(TEMPLATE.read_text(encoding="utf-8"))[1]
    for locale in LOCALES:
        if only is not None and locale != only:
            continue
        path = DIRECTORY / ("%s.po" % locale)
        if not path.exists():
            problems.append("%s: missing" % path.relative_to(REPO_ROOT))
            continue
        problems.extend(check_po(path, locale, template, strict))
    for path in sorted(DIRECTORY.glob("*.po")):
        if path.stem not in LOCALES:
            problems.append("%s: not a locale of the game (LOCALES)" % path.name)
    problems.extend(unformatted_texts())
    # Every locale is loaded by the game (project.godot).
    project = (REPO_ROOT / "project.godot").read_text(encoding="utf-8")
    for locale in LOCALES:
        if '"res://translations/%s.po"' % locale not in project:
            problems.append("project.godot: translations/%s.po is not listed" % locale)
    for problem in problems:
        print("FAIL " + problem)
    if not problems:
        strings, words = counts(template)
        print("PASS translations: %d strings, %d words" % (strings, words))
    return 1 if problems else 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawTextHelpFormatter
    )
    parser.add_argument("command", choices=["extract", "merge", "check"])
    parser.add_argument(
        "--strict",
        action="store_true",
        help="With check: every translation must be complete.",
    )
    parser.add_argument(
        "--locale",
        choices=sorted(LOCALES),
        help="With check: check the template and this locale's .po only.",
    )
    args = parser.parse_args()
    if args.command == "extract":
        return command_extract()
    if args.command == "merge":
        return command_merge()
    return command_check(args.strict, args.locale)


if __name__ == "__main__":
    sys.exit(main())
