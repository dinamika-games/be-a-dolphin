#!/usr/bin/env python3
"""
Make the fonts of the languages whose letters the game's own font (Godot's
Open Sans SemiBold, which has the Latin and the Cyrillic letters) lacks: Noto
Sans Arabic, Devanagari (Hindi), SC (Chinese), JP and KR, at the weight of
Open Sans SemiBold (600), into assets/fonts/. Languages (scenes/language/
languages.gd) adds them to the game's font as fallbacks.

The Chinese, Japanese and Korean fonts are cut down to the characters in common
use (GB 2312 level 1, JIS X 0208 level 1 with the kana, KS X 1001's 2,350
syllables) and every character of translations/*.po, so that they weigh a few
megabytes rather than tens: after a translation changes, run this again (the
check, dev/rules/test_translations.gd, names a character a font lacks).
Arabic and Devanagari are kept whole (all their letters and their shaping).

The sources, the variable fonts of Google Fonts (SIL Open Font License 1.1),
are downloaded once into .cache/fonts/.

Run: venv/bin/python -I dev/translations/make_fonts.py
"""

import pathlib
import re
import sys
import urllib.parse
import urllib.request
from typing import Dict, Iterable, Set

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
CACHE = REPO_ROOT / ".cache" / "fonts"
OUTPUT = REPO_ROOT / "assets" / "fonts"
TRANSLATIONS = REPO_ROOT / "translations"
LANGUAGES = REPO_ROOT / "scenes" / "language" / "languages.gd"

SOURCE_URL = "https://github.com/google/fonts/raw/main/ofl/%s/%s"
# The weight of Godot's default font, Open Sans SemiBold.
WEIGHT = 600


def _block(first: int, last: int) -> Set[int]:
    return set(range(first, last + 1))


def _codec_range(codec: str, first_row: int, last_row: int) -> Set[int]:
    """The characters of the rows of a two-byte EUC code table."""
    result = set()
    for row in range(first_row, last_row + 1):
        for cell in range(0xA1, 0xFF):
            try:
                result.add(ord(bytes([row, cell]).decode(codec)))
            except (UnicodeDecodeError, TypeError):
                pass
    return result


CJK_COMMON = _block(0x3000, 0x303F) | _block(0xFF00, 0xFFEF) | _block(0x2190, 0x2193)
FONTS: Dict[str, dict] = {
    "NotoSansArabic": {
        "directory": "notosansarabic",
        "file": "NotoSansArabic[wdth,wght].ttf",
        "keep": None,  # whole
    },
    "NotoSansDevanagari": {
        "directory": "notosansdevanagari",
        "file": "NotoSansDevanagari[wdth,wght].ttf",
        "keep": None,
    },
    "NotoSansSC": {
        "directory": "notosanssc",
        "file": "NotoSansSC[wght].ttf",
        # GB 2312 level 1: the 3,755 hanzi in common use (rows 0xB0 to 0xD7).
        "keep": CJK_COMMON
        | _codec_range("gb2312", 0xB0, 0xD7)
        | _codec_range("gb2312", 0xA1, 0xA3),
    },
    "NotoSansJP": {
        "directory": "notosansjp",
        "file": "NotoSansJP[wght].ttf",
        # The kana and JIS X 0208 level 1: the 2,965 kanji in common use.
        "keep": CJK_COMMON
        | _block(0x3040, 0x30FF)
        | _block(0x31F0, 0x31FF)
        | _codec_range("euc_jp", 0xB0, 0xCF)
        | _codec_range("euc_jp", 0xA1, 0xA5),
    },
    "NotoSansKR": {
        "directory": "notosanskr",
        "file": "NotoSansKR[wght].ttf",
        # KS X 1001: the 2,350 syllables in common use, and the letters.
        "keep": CJK_COMMON
        | _block(0x3130, 0x318F)
        | _codec_range("euc_kr", 0xB0, 0xC8),
    },
}


def _download(name: str, spec: dict) -> pathlib.Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / spec["file"]
    if not path.exists():
        url = SOURCE_URL % (spec["directory"], urllib.parse.quote(spec["file"]))
        print("Downloading %s" % url)
        with urllib.request.urlopen(url) as response:
            path.write_bytes(response.read())
    licence = CACHE / ("%s_OFL.txt" % name)
    if not licence.exists():
        with urllib.request.urlopen(
            SOURCE_URL % (spec["directory"], "OFL.txt")
        ) as response:
            licence.write_bytes(response.read())
    return path


def used_characters() -> Set[int]:
    """Every character of the translations and of the names of the languages."""
    result: Set[int] = set()
    texts: Iterable[pathlib.Path] = list(TRANSLATIONS.glob("*.po"))
    for path in [*texts, LANGUAGES]:
        if path.exists():
            text = path.read_text(encoding="utf-8")
            # Only what is between quotes (the translations, the names).
            for found in re.findall(r'"((?:[^"\\]|\\.)*)"', text):
                result.update(ord(c) for c in found)
    return {c for c in result if c > 0x7F}


def make(name: str, spec: dict, used: Set[int]) -> pathlib.Path:
    font = TTFont(_download(name, spec))
    axes = {axis.axisTag: axis for axis in font["fvar"].axes}
    location = {"wght": WEIGHT}
    if "wdth" in axes:
        location["wdth"] = 100
    font = instancer.instantiateVariableFont(font, location)
    cmap = set(font.getBestCmap())
    keep = cmap if spec["keep"] is None else (spec["keep"] | used) & cmap
    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_languages = ["*"]
    options.notdef_outline = True
    options.glyph_names = False
    options.hinting = False
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=sorted(keep))
    subsetter.subset(font)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    path = OUTPUT / ("%s-SemiBold.ttf" % name)
    font.save(path)
    print(
        "%s: %d characters, %d kB" % (path.name, len(keep), path.stat().st_size // 1024)
    )
    (OUTPUT / ("%s_OFL.txt" % name)).write_bytes(
        (CACHE / ("%s_OFL.txt" % name)).read_bytes()
    )
    return path


def main() -> int:
    used = used_characters()
    for name, spec in FONTS.items():
        make(name, spec, used)
    return 0


if __name__ == "__main__":
    sys.exit(main())
