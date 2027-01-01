# Kvi: privacy policy

Last updated: 15 December 2026

Kvi (called "Kartuli: Learn Georgian" before version 1.0.9) is an app for learning to read and speak Georgian. It is built so that it has no need of your personal data.

## What the app collects

Kvi has no accounts, no advertising and no third-party tracking code. It does not send your progress, your name, a device identifier, or anything else that could identify you.

From version 1.0.7 the app can send anonymous usage counts, so it is possible to see, in total, how many people finish the free lessons and how many reach the purchase screen. A count is not tied to a person. Each report contains only:

- what happened, from a fixed list (for example a lesson was finished, or the purchase screen was opened)
- the app version
- the region code from the device's language and region settings, such as "US" — not a precise location, and not from GPS
- the language the app is shown in
- for a lesson, its number, and in the first three lessons which step was reached (for example "meet1" or "trace")
- whether the app was opened again on the day after its first launch, or two to seven days after it (each once per install; the date of the first launch stays on the device)
- that a "Your name in Georgian" card was made or shared (never the name; the card, its image and its video are made on the device, and only you send them)
- for the purchase screen, which part of the app opened it (a lesson, sentences, a sign round, Profile, the plan after the first lesson, Say it today, or the note at the end of the free lessons)
- for the first run, which of the two screens before lesson 1 was shown (welcome or name), but never the name you type
- for the plan after the first lesson, which reason you picked (family, travel, roots or the script), or that you kept the one already selected
- the calendar day, in UTC
- whether the install is from the App Store or TestFlight (a debug build is marked as such, and debug builds do not send unless that is turned on)

There is no user or device identifier and no advertising identifier. The reports are not linked to a person. They go to our own server, not to an analytics company. If that server's address is not set in the app, nothing is sent. A report that could not be sent stays on the phone until it can, and it is only another copy of the same coarse count.

From version 1.0.5 a copy of your progress is kept in your own iCloud account (see below); we cannot read it.

## What stays on your device, and in your iCloud

- **Your progress and the name you type in.** Both are stored on your device, in the app's own storage. "Erase progress and start over" in Profile deletes them without deleting the app.
- **A copy in your iCloud (version 1.0.5 and later).** If you are signed in to iCloud, the app also keeps a copy of the same progress and name in your own iCloud key-value storage, so a reinstall or a new iPhone can carry on where you stopped. Apple stores it in your iCloud account; we have no access to it. Deleting the app does not delete this copy; "Erase progress and start over" replaces it with an empty one. You can also turn iCloud off for Kvi in your iPhone's iCloud settings.
- **Voice takes.** In the cellar you can choose to record yourself saying a word so you can hear it next to the Georgian voice. The take is a temporary file on your device. It is never uploaded, and it is erased when you move to the next word and when you close the jar. The microphone is used only while you are recording, and only if you tap the record button and allow it.
- **Reminders.** If you allow notifications, the app schedules them on your device to tell you when a jar is ready to open. No server is involved.
- **Anonymous counts not yet sent.** A short queue of the usage counts described above, and a note of which ones this install has already recorded, so the same install is not counted twice. This stays in the app's own storage on the device. It is not copied to iCloud. "Erase progress and start over" does not delete it; deleting the app does.

## Purchases

The one-time purchase is handled by Apple. Kvi learns only whether the purchase is owned on your Apple account; it never sees your payment details and stores nothing about the purchase outside your device.

The anonymous counts above can include that the purchase screen was opened, that its button was tapped, and that a purchase succeeded, was put on hold for approval, failed, was cancelled, or that a previous purchase was restored. In the Russia App Store only, they can include that the purchase screen showed its note about payments there (once per install). For a failed purchase they can also include its broad kind (no connection, purchases switched off on the device, not sold in this storefront, an App Store error, a purchase that could not be verified, or other). They do not include the price, the receipt, the error message, or the Apple account.

## Audio

The Georgian audio in the app was generated ahead of time with a speech synthesis service and ships inside the app. Playing them sends nothing anywhere.

## Children

Kvi does not collect information that identifies anyone, including children.

## Changes

If this policy changes, the new version will be published at this address with a new date.

## Contact

Questions about this policy: open an issue at https://github.com/keremsek99-wq/kartuli-ios/issues
