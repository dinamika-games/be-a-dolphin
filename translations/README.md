# Translations

The game is written in English. English is the source language and also the
fallback: any text without a translation shows in English. The translations
are gettext files:

| File | What it is |
|---|---|
| `be_a_dolphin.pot` | The template: every text a child sees (about 1800 texts, 18 000 words). It is made by `dev/translations/translations.py extract`, so never edit it by hand. |
| `<locale>.po` | One translation per language. It holds every entry of the template, each with an empty `msgstr` to fill in. |

| Locale | Language (as the globe shows it) | Plural forms |
|---|---|---|
| `de` | Deutsch | 2 |
| `pl` | Polski | 3 |
| `it` | Italiano | 2 |
| `es` | Español | 2 |
| `fr` | Français | 2 (0 and 1 take the singular) |
| `sq` | Shqip | 2 |
| `tr` | Türkçe | 2 |
| `hr` | Bosanski / Hrvatski / Srpski: one Latin-script translation for all three | 3 |
| `ar` | العربية | 6 |
| `zh_CN` | 中文 (Simplified) | 1 |
| `ja` | 日本語 | 1 |
| `ko` | 한국어 | 1 |
| `hi` | हिन्दी | 2 (0 and 1 take the singular) |
| `ru` | Русский | 3 |

The globe in the top right corner of the start screen picks the language. The
choice applies at once and is remembered in `user://settings.cfg`, not in the
voyage. The first time the game starts, it uses the computer's language if the
game has it, otherwise English.

## Translating one language

1. **Edit only your own file, `translations/<locale>.po`, and in it only the
   `msgstr` lines.** Leave `msgid`, `msgid_plural`, `msgctxt`, the `#` comments,
   the header and the order of the entries as they are. Never run `extract`
   or `merge` yourself: other translators are editing their own files at the
   same time. If the template has changed, the maintainer merges.
2. Read the `#.` comments above an entry. They say where the text appears, who
   says it, and what goes into its placeholders. The `#:` lines name the
   source file, if you need more context: `data/missions/*.tres` hold the
   missions (title, offer, the lines of each step), and `scenes/` holds the
   code.
3. An entry can stay empty while you work: the game then shows the English. A
   file is finished when every entry is translated (`check --strict`, below).
4. Run the check (below) and fix everything it reports.

The file is UTF-8. Write a `"` inside a text as `\"`, and a line break as
`\n`. A long text may continue over several quoted lines, which are joined:

```po
msgid "Mira, help me! My ball fell in the water."
msgstr ""
"Mira, hilf mir! Mein Ball ist "
"ins Wasser gefallen."
```

## Who reads it, and how it should sound

- The players are **children of 7 to 10**, many of them just learning to
  read. Write short, simple sentences with everyday words, as a warm and
  cheerful children's book or cartoon would. Avoid formal and bureaucratic
  words, and keep loanwords out unless children use them.
- The game addresses the child **informally**: *du* (de), *ty* (pl, ru), *tu*
  (it, es, fr), *ti* (hr), *ti* (sq), *sen* (tr), *tum* (hi; not *aap*, not
  *tu*), plain/casual forms in ja (not keigo), 해요체 in ko, 你 in zh_CN, and
  the second person singular in ar (Modern Standard Arabic, simple).
- The child **is the dolphin**. The player's dolphin is called `{mira}` (the
  name the child gave it; by default Mira). In two-player games the second
  dolphin is `{niko}`. Townsfolk talk *to* the dolphin, and the dolphin's pod
  are its family and friends.
- Keep the length close to the English. Buttons and titles have fixed space,
  so keep them short; sentences in speech bubbles wrap. Where the English is
  terse ("Not now.", "Back", "Quit"), the translation should be too.
- Keep the mood: praise is generous (children must always feel rewarded), and
  danger is never frightening.
- Use the punctuation of your language: «» or „“ quotes, ¿¡ in Spanish, a
  space before ! ? : ; in French, 。！？ in Chinese and Japanese, ، and ؟ in
  Arabic, । in Hindi if you like.

## Placeholders

Text in braces is filled in by the game: `{mira}`, `{niko}`, `{name}`,
`{count}`, `{thing}`, `{town}`, `{seconds}`, `{score}`, `{level}` and so on.
Also `%s`.

- **Keep every placeholder, spelled exactly the same.** Never translate the
  word inside the braces. You may move it anywhere in the sentence.
- The check fails if a placeholder is missing, added or misspelled. There
  are two exceptions:
  - The pronoun placeholders `{she}`, `{She}`, `{her}` and `{hers}` (the
    dolphin, which can be a girl or a boy) may be left out, or replaced with
    `{mira}`, where your language does not need a pronoun.
  - In a plural entry, the singular form may drop the count, as in "one ring
    to go".
- `%s` placeholders must stay in the same order.
- `{thing}` is a noun phrase that is translated on its own, such as "a Roman
  amphora", and then put into a sentence such as "{mira} found {thing}!". The
  comment of each says which sentence it goes into. Translate `{thing}` in the
  form that fits those sentences: for languages with cases, the case those
  sentences need (usually the accusative). For languages without articles,
  drop the "a".
- `{name}` (in a few texts, a player or a character) can be a girl or a boy
  the game does not tell: write those sentences without gendered endings.

## A girl or a boy, one dolphin or two

The player chooses whether the dolphin is a girl or a boy (`{mira}` is the
first player's dolphin, `{niko}` the second's; the English avoids the
difference). Where your language needs different words for a girl and a boy,
**write both, as a choice in braces**, and the game picks the right one
(scenes/language/grammar.gd):

- `{you|boy|girl|two|two girls}` for the dolphin the text **speaks to**
  ("you"). In the story that is the one player; in the two players' game
  (the race and the mission together) it is both of them. The forms are for
  one boy, one girl, two dolphins with a boy among them and two girls; the
  last two may be left out where no text for two needs them (two girls then
  take the third form, or the girl's if there is none; two dolphins with a
  boy the boy's). A text which names only `{mira}` (or only `{niko}`) and has
  just the first two forms speaks to that one dolphin, also in the two
  players' game.
  **The texts of a mission** (its title, what to do, how, and what is said on
  the way, but not its offer) are also read by two children who play it
  together: every word that speaks to them needs its form for two there
  (`{you|Schwimm|Schwimm|Schwimmt} zum Netz.`), unless the text names one of
  them. With one player nothing changes. In Hindi, *tum* serves for both.
- `{mira|boy|girl}` for the first player's dolphin **spoken about**,
  `{niko|boy|girl}` for the second's: exactly two forms.

```po
msgid "You found it! Bring it to Nona."
msgstr "{you|Našao si|Našla si|Našli ste|Našle ste} ga! Odnesi ga Noni."

msgid "{mira} found {thing}! Bring it to {who}."
msgstr "{mira} je {mira|našao|našla} {thing}! Odnesi to {who}."
```

Put only the words which change into the choice, not the whole sentence
(`{you|dobar|dobra}`, not two copies of the line). A choice is not
nested in another, and holds no braces but placeholders such as `{count}`.
Mira's grandmother calls her "granddaughter" only in a choice too:
`{you|unuče|unuko}`. The characters keep their own genders (the table below).

## Numbers

In a text with a number placeholder (`{count}`, `{caught}`, `{seconds}`,
`{picked}`, `{level}`, `{score}`…), a word which agrees with the number is a
choice of its forms: **the number's placeholder, then one form for each plural
form of your language**, in the order of `Plural-Forms` (below):

```po
msgid "Catch a fish: {caught} of {count}."
msgstr "Ulovi ribu: {caught} od {count}."

msgid "Leap for the people on the beach of Čikat: {count} leaps."
msgstr "Skoči za ljude na plaži Čikat: {count} {count|skok|skoka|skokova}."
```

A form may hold the number itself, where your language puts it differently in
the forms (Arabic: `{count|…|قفزة واحدة|قفزتان|{count} قفزات|{count} قفزة|{count} قفزة}`).
Use a choice only where the grammar needs it: "{caught} of {count}" needs none.
Chinese, Japanese and Korean have one form and need no choices. The check
fails on a choice with the wrong number of forms or on a placeholder which is
not a number.

## Plurals

Entries with a `msgid_plural` have one `msgstr[n]` per plural form of your
language. The header of your file says how many there are (`Plural-Forms`),
and the file already has the right number of empty `msgstr[n]` lines. Fill
in every one of them:

```po
msgid "{left} ring to go"
msgid_plural "{left} rings to go"
msgstr[0] "noch {left} Ring"
msgstr[1] "noch {left} Ringe"
```

In Polish, Russian and Croatian, `[0]` is for 1, 21, 31…, `[1]` for 2–4,
22–24…, and `[2]` for the rest. In Arabic the forms are for 0, 1, 2, 3–10,
11–99 and 100–102. Chinese, Japanese and Korean have just `msgstr[0]`.

## Names and places

- **Croatian place names stay as they are**: Lošinj, Cres, Ilovik, Susak,
  Unije, Veli Lošinj, Mali Lošinj, Nerezine, Rovinj, Kornati, Šibenik, Vis,
  Korčula, Dubrovnik and so on, with their letters (č ć š ž đ), **never an
  exonym** (Dubrovnik, not Ragusa; Pula, not Pola; Lošinj, not Lussino): the
  children see the same names on the map and on the signs. In non-Latin
  scripts, transliterate them the usual way for your language.
- **People's and animals' names stay**, transliterated in non-Latin scripts:
  Mira, Niko, Oki, Nona, the townsfolk, the boats.
- The winds keep their local names, transliterated in other scripts:
  **Bura** (the cold, gusty north-east wind), **Jugo** (the warm, wet south
  wind) and **Maestral** (the gentle summer breeze from the sea). If your
  language has its own established name for the wind (the bora), you may use
  it.
- Real things keep their real names in your language, for example the Roman
  amphora and the steamship Baron Gautsch.

## Characters

Who is a girl and who is a boy, so that every language agrees: use these
genders for gendered verbs, adjectives, pronouns and family words in the
lines they say and in the lines about them. The comment of every line says
who speaks it ("Said by nona (Nona, a female dolphin, …)"), from the same
list (`CHARACTERS` in `dev/translations/translations.py`).

| Name (id) | What | Gender | Note |
|---|---|---|---|
| `{mira}` | dolphin, the player | female by default | Can be a girl or a boy: prefer neutral forms, else feminine (Placeholders). |
| `{niko}` | dolphin, the second player | male by default | Mira's cousin; prefer neutral forms, else masculine. |
| Nona (`nona`) | dolphin | female | Mira's grandmother, the oldest of the pod, leads it. |
| Luna (`luna`) | dolphin | female | Mira's mother. |
| Brko (`brko`) | dolphin | male | A big male, the best hunter. |
| Iva (`iva`) | dolphin | female | Young, Mira's age, a friend at tag. |
| Toni (`toni`) | dolphin | male | Young, Mira's age, a friend at tag. |
| Mara (`mara`) | dolphin | female | Pipo's and Lina's mother. |
| Pipo (`pipo`) | dolphin calf | male | Always swims off on his own. |
| Lina (`lina`) | dolphin calf | female | Mara's newborn, Pipo's sister. |
| Vela (`vela`) | dolphin | female | Leads the cliff pod of Osor. |
| Ruža (`ruza`) | dolphin | female | Young, of the cliff pod. |
| Grom (`grom`) | dolphin | male | Leads the far pod. |
| Mali | dolphin calf | male | Grom's calf, lost in a net long ago (spoken of, never seen). |
| Kiša (`kisa`) | dolphin | female | Young, of the far pod. |
| Val (`val`) | striped dolphin | male | The young stranger from the south; "Val's family" (`val_pod`) are several. |
| Stina (`stina`) | dolphin | female | Leads the Kornati pod. |
| Zora (`zora`) | dolphin | female | Stina's daughter. |
| Bodo (`bodo`) | dolphin calf | male | Stina's son, Zora's little brother. |
| Iskra (`kornati_calf`) | dolphin calf | female | Of the Kornati pod. |
| Jadra (`jadra`) | dolphin | female | Old, of the Brijuni, Nona's friend. |
| Maestral (`maestral`) | dolphin | male | Old, alone in the channel of Korčula. Not the wind of the same name. |
| Bonaca (`bonaca`) | dolphin | female | Leads the pod of the far islands (Vis). |
| Pero (`pero`) | dolphin | male | Young, Bonaca's son. |
| Galeb (`vis_calf`) | dolphin calf | male | Of the pod of the far islands. |
| Kora (`kora`) | loggerhead turtle | female | Old, knows every seagrass meadow. |
| Lada (`lada`) | loggerhead turtle | female | Young, of the Kornati. |
| Perla (`perla`) | loggerhead turtle | female | Young, with a radio tag. |
| the young loggerheads (`ston_turtle`, `vela_turtle`) | loggerhead turtle | female | |
| Jegi (`jegi`) | conger eel | female | Old, lives in her cave. |
| Murina (`murina`) | moray eel | female | Old, of Dubrovnik, Jegi's friend. |
| Oki (`oki`) | octopus | female | |
| Kirnja (`kirnja`) | grouper (a fish) | male | Old, speaks in riddles. |
| Medi (`medi`) | Mediterranean monk seal | female | Not a fish: a seal, shy, later a mother. |
| the gull (`gull`) | gull | female | The gull of Susak (and of the old harbour of Dubrovnik). |
| Vranka (`vranka`) | shag (a sea bird) | female | |
| Sokolica (`sokolica`) | falcon | female | Speaks for the falcons of Svetac. |
| Šime (`sime`) | fisherman | male | Old, of Sali; has a grandson. |
| Bepo (`bepo`) | fisherman | male | Of Banjole. |
| Ante (`vela_luka_fisher`) | fisherman | male | Old, of Vela Luka. |
| Kate (`kate`) | girl | female | Rows with her grandmother (female). |
| Nina (`nina`) | girl | female | Fishes with her grandfather (male). |
| the mussel farmer, the mussel farmer of Lim, the oyster farmer of Ston, the harbour pilot | a person | not given | Avoid gendered forms; where your language needs one, masculine. |
| the boats (the yellow boat, the rangers, the divers, the boatmen, the kayaks, …) | people | not given | Mostly speak as "we". Avoid gendered forms; else masculine (plural). |
| the tuna, the devil ray, the sunfish, the fin whale | fish, whale | not given | The grammatical gender of the animal's word in your language. |

## Words of the game

| English | What it means |
|---|---|
| pod | The dolphin's family group. Several pods live in the sea ("the cliff pod"). Use the usual zoological word if your language has one; otherwise use a family or group word. |
| reputation, Trusted, Known… | What a pod or a town thinks of the dolphin (msgctxt `pod`). |
| mission | A task someone gives the dolphin ("I'll do it!" / "Not now."). |
| a superman, bank | Body moves in front of the camera. In a superman, the child lies on their belly and lifts the chest and the head. To bank is to tilt to turn. Call them what a PE teacher would. |
| level | The dolphin's level (it grows with experience). |
| voyage | One saved game (a playthrough). |
| show | Leaps and tricks for the people in a harbour, for points. |
| find, treasure, wreck | Things found while diving, and the sunken ships. |
| echo, whistle, blow | Dolphin echolocation, whistles to call others, and the breath out of the blowhole. |

## Checking

Run these from the repository root:

```sh
# Your file: placeholders, plural forms, line breaks, the header.
venv/bin/python dev/translations/translations.py check --locale <locale>

# The same, and also fail on every entry not yet translated (when you finish).
venv/bin/python dev/translations/translations.py check --locale <locale> --strict

# The game's fonts draw every letter you used (takes a minute or two).
$GODOT --headless --path . --script dev/rules/test_translations.gd -- --no-camera
```

The last check runs Godot. If it reports a character no font draws (a rare
CJK character, say), prefer a common character. Only the maintainer rebuilds
the fonts (`venv/bin/python dev/translations/make_fonts.py`, which keeps the
characters of the .po files). `precommit.py` runs both
checks.

Every message names the entry it is about. Fix every `FAIL` line. The line
`translations/<locale>.po: N of 1814 translated` is only progress.

## For the maintainers

- **Translatable text in code:** wrap it in `tr()`, `tr_n()` (with a count),
  or `TranslationServer.translate()` / `translate_plural()` in static code.
  Translate the template first, then format:
  `tr("{name} found it!").format({"name": name})`. Do not translate ids, save
  keys, event names or log lines.
- **Constants of texts** (translated where they are shown): put
  `# i18n: <comment for the translators>` on the line before the
  declaration, or `# i18n(<context>): …` to give them a `msgctxt`. Every
  string in it that is not an id is extracted.
- **A note for the translators** before any statement:
  `# TRANSLATORS: …`.
- **The texts of the data** (`data/**/*.tres`) are extracted by the fields of
  their classes (`FIELDS` in `dev/translations/translations.py`).
- **After changing texts:** run `venv/bin/python
  dev/translations/translations.py extract`, then `merge`. Translations
  whose English is gone stay at the end of each .po as obsolete (`#~`)
  entries, for reference.
- **Once a language is finished**, add its locale to `COMPLETE_LOCALES` in
  `dev/translations/translations.py`. From then on, the check fails whenever
  that language is missing a translation.
- **Arabic** runs as the locale `arb` inside the game (`Languages.SERVED` in
  `scenes/language/languages.gd`). That keeps Godot from mirroring the
  hand-placed screens. Only the texts run from the right, and the letters are
  joined.
