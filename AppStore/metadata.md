# App Store listing: Kartuli 1.0.0

Text to paste into App Store Connect. Character limits are Apple's.

## Name (30)
Kartuli: Learn Georgian

## Subtitle (30)
Alphabet, words & phrases

## Promotional text (170)
Learn the 33 Georgian letters, your first 78 words and 19 sentences. No streaks to break: what you learn rests in a wine jar and comes back when it is time to recall it.

## Description (4000)
Georgian looks impossible until someone shows you that მამა is four letters you can read in a minute.

Kartuli teaches you to read and say Georgian from zero, in lessons of three to four minutes.

WHAT YOU LEARN
• All 33 letters of the Georgian alphabet, in the order that lets you read real words soonest
• 78 everyday words: family, food and drink, numbers, greetings, days
• 19 short sentences built only from letters you already know
• Your own name in Georgian letters, lighting up as you learn each one

HOW A LESSON WORKS
• Meet a letter, hear it, trace it
• Read a real word and work out what it means
• Practise three ways that take turns: find the letter among look-alikes, spell the word, pair letters with their sounds
• Train your ear: hear a letter, pick it
• Older letters come back at the start of every lesson, so they stay

NO STREAKS
Most apps punish you for missing a day. Kartuli borrows from the Georgian wine cellar instead. The words of each lesson are sealed in a qvevri, a clay wine jar. It rests for a day, then two, then four. When it is ready you open it and recall every word with no hints. Words you remember move to the table. Time away is ageing, not a broken streak.

MORE TO DO
• Street signs: read ten signs in a row and earn up to three stars
• Sentences: complete short sentences such as "Where is the door?" and "I want coffee"
• Record yourself and hear your voice next to the Georgian recording
• Tap any letter to see it up close with the words that use it

FREE TO START
The first three lessons, their words and the first sentence unit are free. One payment unlocks the rest: no subscription, nothing to cancel.

PRIVATE BY DESIGN
No account, no ads, no tracking. Your progress stays on your device. Voice takes never leave it.

Two recorded voices, female and male.

## Keywords (100)
language,letters,mkhedruli,read,write,speak,vocabulary,lessons,travel,tbilisi,qartuli,course,georgia

Words already in the name or subtitle (georgian, learn, kartuli, alphabet, words, phrases) are not repeated: Apple indexes them from there.

## Support URL
https://github.com/keremsek99-wq/kartuli-ios/issues

## Privacy policy URL
https://github.com/keremsek99-wq/kartuli-ios/blob/main/PRIVACY.md

## Category
Primary: Education. Secondary: Reference.

## Age rating
Answer the questionnaire truthfully; the rating follows from it. One answer needs thought: the word list teaches "wine" and "beer" as vocabulary and the app's theme is a wine cellar, so "Alcohol, tobacco or drug use or references" should be "Infrequent/Mild", not "None". Everything else is "None" / "No".

## App privacy ("nutrition label")
From the 1.0.7 submission, answer **Yes, we collect data from this app.**

- **Usage Data → Product Interaction.** Anonymous counts of what people do in the app (a lesson finished, the purchase screen opened, a purchase or restore). Not linked to the user's identity. Not used for tracking.
- **Location → Coarse Location.** The region code from the device's language and region settings (such as US). Not GPS and not looked up from an IP address. Not linked to the user's identity. Not used for tracking.
- Do not declare Device ID, User ID, or Advertising Data.
- Tracking: **No.**

The counts are posted to `https://kartuli-funnel.ilmek-oyun.workers.dev/e`. A report is the event name, the app version, that region code, the language the app is shown in, the UTC day, and whether the install is the App Store or TestFlight. A lesson event also has the lesson number, and in the first three lessons the step reached (from 1.1.1). The purchase-screen event also has which part of the app opened it (a lesson, sentences, a sign round, Profile, the plan, Say it today, or the note at the end of the free lessons). From 1.1.2 the first run also reports which of the two screens before lesson 1 was shown (welcome or name, never the typed name), and the plan reports the reason picked (family, travel, roots, the script, or kept as preselected). All of this is still Usage Data → Product Interaction: the label does not change. There is no device identifier and no user identifier. The policy text is `PRIVACY.md`.

## Price
The app is free to download.

## In-app purchase (create in App Store Connect before submitting)
- Type: **Non-consumable**
- Reference name: Kartuli Full
- Product ID: `com.keremsekerci.kartuli.full` (must match exactly; it is `Access.productID` in the code)
- Price: suggested USD 6.99 (see the pricing note in the pull request that added the paywall)
- Display name (30): Kartuli Full
- Description (45): All 33 letters, every word and sentence
- Family Sharing: on
- Review screenshot: the paywall screen
- Review note: Unlocks lessons 4 to 16, sentence units 2 to 5 and the street-sign rounds. Lessons 1 to 3 and the first sentence unit are free. One payment, no subscription.

A first in-app purchase has to be submitted together with an app version, from the version page ("In-App Purchases and Subscriptions" section).

## What's new
First release.

## Notes for App Review
Kartuli teaches the Georgian alphabet, 78 words and 19 sentences. No account or sign-in is needed.

- Microphone: used only in the "cellar" when the user taps "Record yourself (optional)". The take is a temporary local file, never uploaded, erased on the next word and when the screen closes.
- Notifications: local only, to say that a jar is ready to open. The request appears after the first lesson is finished.
- To reach the cellar quickly: finish lesson 1 (about three minutes). The jar opens the next day.
- In-app purchase: one non-consumable, "Kartuli Full". The paywall appears when a locked lesson is tapped (lesson 4 on Home after finishing lesson 3) and from Profile. "Restore a purchase" is on the paywall.
- All audio was generated with Azure AI Speech and is bundled in the app. StoreKit talks to the App Store for the purchase and restore. From version 1.0.7 the app also sends anonymous usage counts to our own server at `https://kartuli-funnel.ilmek-oyun.workers.dev/e`. A count is the event name, the app version, the region code from Settings, the app's language, the UTC day, and App Store or TestFlight. Lesson counts include the lesson number. The purchase screen count includes which part of the app opened it. There is no account, no device identifier, and no advertising identifier. Progress, the typed name, and voice recordings stay on the device (progress may also sit in the user's own iCloud, which we cannot read). Debug builds do not send these counts.

## Screenshots needed (not in this repository)
iPhone 6.9-inch, 1320 × 2868 or 1290 × 2796, at least three. Suggested: the name screen, a lesson (read a word), the cellar, a sentence unit, Home with the lesson path.

## Localizations (since 1.0.1)
The app itself is in English; the store page is also in Turkish and Russian, and the Turkish and Russian descriptions say so.

- Turkish: name "Kartuli: Gürcüce Öğren", subtitle "Alfabe, kelimeler ve cümleler", keywords "gürcü,dil,dili,harfler,tiflis,batum,gürcistan,seyahat,okuma,yazma,konuşma,ders,georgian,mkhedruli".
- Russian: name "Kartuli: учим грузинский", subtitle "Алфавит, слова и фразы", keywords "язык,буквы,учить,изучение,грузия,тбилиси,батуми,чтение,письмо,разговорник,уроки,картули,georgian".
- Screenshots are shared with English for now.
