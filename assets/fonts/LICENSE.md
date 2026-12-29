# The fonts of the languages

The game's own font is Godot's default, Open Sans SemiBold (SIL Open Font License 1.1, built into the engine), which has the Latin letters (also of Polish, Turkish, Albanian, Croatian) and the Cyrillic ones. The fonts here add the letters it lacks; `Languages` (`scenes/language/languages.gd`) gives them to the game's font as fallbacks. They are made by `dev/translations/make_fonts.py` from the variable fonts of [Google Fonts](https://github.com/google/fonts) (downloaded once into `.cache/fonts/`), at the weight of Open Sans SemiBold (600), the Chinese, Japanese and Korean ones cut down to the characters in common use and those of `translations/*.po`.

All are under the SIL Open Font License, Version 1.1 (the text of each beside it, `<font>_OFL.txt`): Arabic and Devanagari Copyright 2022 The Noto Project Authors (https://github.com/notofonts/arabic, .../devanagari); SC, JP and KR Copyright 2014-2021 Adobe (http://www.adobe.com/), with Reserved Font Name "Source" (they keep their Noto names). They are modified (instanced at one weight and subset), as the licence allows; they are not sold by themselves.

* `NotoSansArabic-SemiBold.ttf`: [Noto Sans Arabic](https://fonts.google.com/noto/specimen/Noto+Sans+Arabic), whole (Arabic, العربية).
* `NotoSansDevanagari-SemiBold.ttf`: [Noto Sans Devanagari](https://fonts.google.com/noto/specimen/Noto+Sans+Devanagari), whole (Hindi, हिन्दी).
* `NotoSansSC-SemiBold.ttf`: [Noto Sans SC](https://fonts.google.com/noto/specimen/Noto+Sans+SC), the 3,755 hanzi of GB 2312 level 1 (simplified Chinese, 中文); also the arrows the game's font lacks.
* `NotoSansJP-SemiBold.ttf`: [Noto Sans JP](https://fonts.google.com/noto/specimen/Noto+Sans+JP), the kana and the 2,965 kanji of JIS X 0208 level 1 (Japanese, 日本語).
* `NotoSansKR-SemiBold.ttf`: [Noto Sans KR](https://fonts.google.com/noto/specimen/Noto+Sans+KR), the 2,350 Hangul syllables of KS X 1001 (Korean, 한국어).
