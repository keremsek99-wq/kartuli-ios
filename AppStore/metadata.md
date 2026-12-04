# App Store listing: Kartuli 1.0.0

Text to paste into App Store Connect. Character limits are Apple's.

## Name (30)
Kartuli: Learn Georgian

## Subtitle (30)
Read Georgian in minutes a day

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
georgian,learn georgian,kartuli,alphabet,tbilisi,georgia,language,mkhedruli,letters,read,qartuli

## Support URL
https://github.com/keremsek99-wq/kartuli-ios/issues

## Privacy policy URL
https://github.com/keremsek99-wq/kartuli-ios/blob/main/PRIVACY.md

## Category
Primary: Education. Secondary: Reference.

## Age rating
Answer the questionnaire truthfully; the rating follows from it. One answer needs thought: the word list teaches "wine" and "beer" as vocabulary and the app's theme is a wine cellar, so "Alcohol, tobacco or drug use or references" should be "Infrequent/Mild", not "None". Everything else is "None" / "No".

## App privacy ("nutrition label")
Data collection: **No, we do not collect data from this app.**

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
- All audio was generated with Azure AI Speech and is bundled in the app. Apart from StoreKit, the app makes no network requests.

## Screenshots
`AppStore/screenshots/`, six images at 1320 × 2868 (iPhone 6.9-inch), in upload order: 1-read, 2-home, 3-cellar, 4-spell, 5-sentence, 6-name.

They are drawn, not captured: `generate.py` rebuilds each screen in HTML with the app's own fonts and colours and renders it with headless Chrome. Before each release, compare them with the real screens; Apple expects screenshots to show the app as it is.
