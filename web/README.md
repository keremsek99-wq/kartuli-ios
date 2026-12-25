# Web

## alphabet/

A static page with the 33 Georgian letters: sound, traditional name, one example word each, a printable chart, and a link to Kvi on the App Store. One page per app language (en, tr, ru, de, it, es, uk), linked with hreflang.

Built from the app's own data, never edited by hand:

```
python3 scripts/build_alphabet_page.py                                   # local preview
python3 scripts/build_alphabet_page.py --base https://<host>/<path>/     # before publishing: adds canonical and hreflang URLs
```

- Letters, Latin values, hints and example words: `KartuliKit/Sources/KartuliKit/Curriculum.swift`. Translations: `Localization/content.json`. The page text in each language: `T` in the script.
- Audio: the app's machine-made clips (Azure `ka-GE`, voice per `Kartuli/Audio/voices.json`). The page says they are machine-made.
- Fonts: Noto Serif Georgian and Space Grotesk, subset to woff2, with their OFL licences.
- No cookies, no analytics, no third-party requests.

Publishing is a separate decision (Kerem): it puts the page on the open web. Any static host works; the folder is self-contained.
