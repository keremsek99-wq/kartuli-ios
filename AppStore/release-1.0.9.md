# 1.0.9 store page: the app becomes Kvi

Spec: `release-1.0.9.json`. It is a draft: `"submit": false`. Screenshots come from `AppStore/screenshots/v4/<lang>` (7 frames, made by `v4.py` from the CI simulator screenshots).

## Why the name changes

At least three other apps already use "Kartuli" in their names (Kartuli / Georgian Alphabet, Kartuli - грузинский алфавит, Kartulingo), so ours did not stand out in search results.

Kvi is the app's mascot, the qvevri jar. A three-letter brand leaves room in the 30-character name for "Alphabet". The name is the field Apple weighs most, so "georgian alphabet" moves there from the subtitle. That frees the subtitle for read, speak and lessons.

"kartuli" and "qartuli" stay searchable through the keyword field. The bundle ID, the repository and the purchase "Kartuli Full" keep their names. Renaming the purchase would mean another review of it, and "Kartuli Full" reads as "the full Georgian".

## Names (30) and subtitles (30)

| Locale | Name | Subtitle |
|---|---|---|
| en-US, en-GB, fr-FR, pt-BR | Kvi: Learn Georgian Alphabet (28) | Read & speak in 4-min lessons (29) |
| tr | Kvi: Gürcüce ve Gürcü Alfabesi (30) | 4 dakikalık derslerle öğren (27) |
| ru | Kvi: Грузинский язык и алфавит (30) | Учим читать за 4 минуты (23) |
| de-DE | Kvi: Georgisch & Alphabet (25) | In 4 Minuten lesen lernen (25) |
| uk | Kvi: Грузинська мова, алфавіт (29) | Уроки по 4 хвилини на день (26) |
| es-MX, es-ES | Kvi: Georgiano y su alfabeto (28) | Aprende a leer en 4 minutos (27) |
| it | Kvi: Georgiano e alfabeto (25) | Impara a leggere in 4 minuti (28) |

"4 minutes" is the plan screen's own figure for one lesson.

## Keywords

New keyword fields are set for en-US, tr, ru, de-DE and uk. Words that moved into the name or subtitle are taken out. The old name and subtitle words come back in: kartuli, words, phrases, alfabe, слова, фразы, wörter, sätze. None of the new keyword fields repeats a word from another field or from the new en-US name. The release script checks this again before it changes anything. The other locales keep their keywords.

## Descriptions

`"rename"` changes the word Kartuli to Kvi in every description and promotional text and leaves "Kartuli Full" alone. A dry run prints how many places changed per locale and shows the full en-US description.

## Before submitting

1. Build: 6301 (TestFlight, 1.0.9 from `feature/learning-plan`, with the new name) or a later one from main after the merge.
2. Screenshots: `v4/` (done). If the app screens change before release, run `v4.py` again on the new shots.
3. Run the dry run (`asc/release-1.0.9-dry`), then set `"submit": true` with Kerem's approval.
