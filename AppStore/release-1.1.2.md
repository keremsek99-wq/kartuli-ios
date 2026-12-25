# 1.1.2 store page: more places to be found

Spec: `release-1.1.2.json`. Draft: `"submit": false`, `"build": "TBD"`. Not before 31.12.2026: until then the 1.0.9 name and keyword change is being measured, and new keywords would mix into that reading.

## Where Kvi is found today

App Store Connect Analytics, the 90 days to 23.12.2026 (Kvi is live for only the last weeks of them):

| | |
|---|---|
| Impressions | 1,410 |
| Product page views | 234 (16.6% of impressions) |
| First-time downloads | 63 (27% of page views) |
| In-app purchases | 1 (USD 6 proceeds) |
| Source of page views | App Store search 100%. Browse, app referrer and web referrer: none |

At these rates 1,000 impressions bring about USD 5 (assumption: the 2% download-to-paid rate rests on one purchase). The lever is how often Kvi shows up, not the page.

## What 1.0.9 already did, and is not touched here

Name, subtitle and keywords were rebuilt in en-US, tr, ru, de-DE and uk. Apple indexes more than one language per storefront ([App Store localizations](https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations)), and the fields already use that:

- The United States also reads the Spanish (Mexico), French, Portuguese (Brazil) and Russian fields: es-MX, fr-FR and pt-BR hold extra English words.
- English (U.K.) is the default language in Georgia, Kazakhstan, Armenia, Azerbaijan, Israel, Poland and Türkiye, and is indexed in Russia, Germany and France: the en-GB field holds Russian and Turkish words as well as English ones.

None of these fields changes in 1.1.2. After 31.12 they are judged by impressions per storefront, and only the weak ones change.

## What 1.1.2 adds

New localizations only. Existing ones get What's New and nothing else.

### Hebrew (he): Israel

Israel's App Store indexes English (U.K.) and Hebrew. Israel was Georgia's fourth market in 2025: 293,699 visits, up 28%, and third by tourism revenue. Kvi has no Hebrew yet.

- Name: `Kvi: גאורגית והאלפבית הגאורגי` (29)
- Subtitle: `לקרוא ולדבר בשיעורים של 4 דק׳` (29)
- Keywords: `גאורגיה,טביליסי,בטומי,שפה,אותיות,ללמוד,מילים,משפטים,טיול,כתב,קריאה,דיבור,קרטולי,שיעורים,מתחילים`
- Description: the English one in Hebrew. Its second paragraph says the app itself is in English and six other languages, with no Hebrew interface yet.

### Polish (pl): Poland

Poland's App Store indexes English (U.K.) and Polish. Poland sent 64,000 to 80,000 visits in 2025 depending on the count, up about 20%, second in the EU after Germany.

- Name: `Kvi: Język gruziński, alfabet` (29)
- Subtitle: `Lekcje czytania po 4 minuty` (27)
- Keywords: `gruzja,kaukaz,litery,nauka,słówka,zwroty,rozmówki,podróż,wakacje,pismo,kurs,mówienie,wymowa,gruzini`
- Description: the English one in Polish, saying the same about the app's languages.

### Five more keyword fields for the United States

The US storefront also indexes Korean, Vietnamese, Chinese (Traditional), Chinese (Simplified) and Arabic. Kvi has none of them, so 500 characters of US keywords are unused. Each new localization copies the English page and carries English words that no other US-indexed field uses:

| Field | Words | Idea |
|---|---|---|
| ko | kakheti, kazbegi, gudauri, mestia, svaneti, borjomi, mtskheta, sighnaghi, ushguli, signagi, kakhetian | places travellers go |
| vi | flashcards, listening, vocab, polyglot, caucasian, glyphs, syllables, phonics, alfabet, ena, beginners | how people describe learning |
| zh-Hant | supra, qvevri, chacha, khachapuri, churchkhela, tamada, lari, cheers, toast, feast, winery | words the app teaches around the table |
| zh-Hans | mxedruli, mtavruli, asomtavruli, nuskhuri, georgien, georgiano, gruzinski, gurcuce, georgisch | other spellings and names of the script |
| ar | citizenship, residence, relocate, abroad, nomad, newcomer, immigrant, emigrate, move, living, expats | people moving to Georgia |

These lists are a first cut. Apple gives search popularity only through Apple Search Ads (an account costs nothing until a campaign runs): check the words there and drop those with no searches before submitting. The `ar` list is the riskiest: a search for "citizenship" should not lead people to expect exam preparation, and the page does not promise it.

## Checks

- The read-only run on `asc/release-1.1.2-dry` (25.12.2026, build 6802 as a stand-in) passes: lengths, and no keyword repeats the name, the subtitle or another US-indexed field.
- A whole `"description"` for a new language needs the release script from this pull request; the read-only run used the old script and showed the English text for he and pl.
- Hebrew and Polish text was written by Claude. A native speaker's look is worth having before it ships, as for any store text in a new language.

## Before submitting

1. 31.12.2026: read the 1.0.9 comparison (`studio-hq/metrics/store-changes.md`).
2. Deploy the funnel worker (`onboarding_step`, `reason_picked`) before the build goes to review.
3. Set `"build"` to the 1.1.2 build from main, run `asc/release-1.1.2-dry`, then `"submit": true` with Kerem's approval.
