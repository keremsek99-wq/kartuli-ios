# Kvi (formerly Kartuli)

The App Store name is "Kvi: Learn Georgian Alphabet" from 1.0.9. The repository, the bundle ID and the in-app purchase "Kartuli Full" keep the old name.

An iPhone app that teaches you to read Georgian, script first. The first real word is read about a minute in.

Bundle `com.keremsekerci.kartuli`, team `Y2QMC43SDB`, minimum iOS 17. There is no account. Progress stays on the phone, with a copy in the learner's own iCloud. Anonymous usage counts are sent to `https://kartuli-funnel.ilmek-oyun.workers.dev/e`. Clearing `KartuliFunnelEndpoint` turns that off. See `PRIVACY.md` and `telemetry-worker/README.md`.

## What this build does

- Welcome, a reason picker, and your name shown in Georgian letters.
- Eleven lessons covering all 33 letters, most useful first (ა მ დ ე · ი ს ო · რ ლ ნ · ბ უ · კ ქ · გ ვ თ · პ ფ ტ · ზ ხ ყ · ღ შ ჩ · ც ძ წ · ჭ ჯ ჟ ჰ) and 53 words. Each lesson runs the same steps: meet the letters, read a real word and guess its meaning, a warm-up that pairs four older letters with their sounds (least-practised first, so all letters keep coming back), one practice step that takes turns from round to round and lesson to lesson (spot the letter among look-alikes, spell the word from loose letters, or pair letters with their sounds), a reading round for each of the lesson's extra words, one more try at any word read wrong, hear a letter and pick it (three questions, sound-alike pairs offered against each other), then a win screen where the letters of your name light up, which also says when the words come back. A short "Sealed" screen follows only while the reminder question is still open.
- Sentences: five short units ("This is…", "Where is…?", "I am…", "I want…", "Do you want…?", 19 sentences) that open after lessons 3, 5, 6, 8 and 10. Each one: meet the frame, fill the missing word, then listen and pick the meaning. A finished unit is sealed in its own qvevri and comes back through the same rests as the words.
- Word packs: after the alphabet, lessons 12 to 16 teach five words each and no new letters (numbers 1 to 10, hello and thanks, at the table, today and tomorrow). Same flow as a letter lesson, with spelling in place of the look-alike drill.
- Street signs: four rounds of ten signs (after lessons 4, 8, 11 and 16). A learned word is shown on a wall sign; pick what it says. No lives, a combo that lasts only for the round, and up to three stars from signs read right.
- Home: letters harvested, a path of all eleven lessons (finished ones can be played again), the cellar and the sentence units.
- Letters: tapping a letter on Home opens it up close, with its sound and the words you already know that use it.
- Free and paid: lessons 1 to 3 and the first sentence unit are free. One non-consumable purchase (`com.keremsekerci.kartuli.full`, StoreKit 2, no server) unlocks the rest. The rules are in `KartuliKit/Access.swift`; the paywall counts what it offers from the content itself.
- Profile (the round button, top left): your name in Georgian, your seat, counts of letters, served words, resting qvevri and days played, the reminder setting, and erase with a confirmation.
- The cellar (მარანი): each finished lesson seals its words in a qvevri. It rests 1, then 2, then 4 days. The first opening asks what each word means (the skill the lesson taught); later openings ask you to say the Georgian. Either way it means recalling every word with no hints (optionally recording yourself, then hearing your take next to the Georgian clip; the take never leaves the device and is erased when the jar closes); a clean opening moves it up, a miss reseals it for a day, and after the last rest the words go to the table.

- The table (სუფრა): the words that made it through, and your seat (guest, cupbearer, toastmaster) by how many you have served.
- An optional local reminder when a qvevri has finished resting. At most one message per rest day; nothing is sent to a server.

There is no streak. Time away is rest, not a penalty.

## Known gaps

- **Audio is machine-generated and unreviewed.** `scripts/generate_audio.py` asks Azure AI Speech for one clip per letter, word and sentence in two Georgian neural voices (Eka and Giorgi); the app alternates between them. A lone consonant is recorded with ა (რ is heard as "რა") because consonants synthesized alone came out distorted. The **Audio check** workflow (`scripts/verify_audio.py`, push to `audio/verify`) sends every clip to Azure's Georgian speech recognition and writes what it heard to `audio-report.md` on the `audio/report` branch. `scripts/pick_voices.py` turns that report into `Kartuli/Audio/voices.json`: letters are played in one voice only, and a word that only one voice got read back is played in that voice. The recognizer is a rough judge of very short clips, so a miss on a single syllable is a warning, not proof. A native speaker has not checked the clips: that matters most for the sharp/breathy pairs, which the listening round relies on. Clips are trimmed with `scripts/trim_audio.sh` after generation.
- **Recording is untested on a device.** The take-and-compare step in the cellar compiles and passes CI, but CI cannot use a microphone.
- **Reading rounds offer four meanings** from lesson 2 (two in lesson 1, whose first word is built on an either-or surprise).
- **Tracing is a first pass.** A trace passes when it covers most of the letter's outline without wandering. Stroke order is not checked. After two missed attempts the step can be skipped.
- **Name spelling is letter-based**, so names whose English spelling hides the sound come out wrong. In Profile, a letter with a sharp or breathy twin can be switched by tapping it.
- **Content is unreviewed.** Letter order, sound hints, word meanings and all 19 sentences need a native speaker's check.
- The sign rounds stand in for the designed boss round, without its illustrated street.

## Tester options

Open Profile (the round button at the top left of Home), tap the word "Profile" seven times, and scroll to Testing. "Open every lesson" marks the remaining lessons as done.

- **Fast rest**: a qvevri rests one minute per day, so the whole cellar loop can be walked in a few minutes.
- **Erase progress and start over.**

## Project

`project.yml` is the source of truth (XcodeGen); the Xcode project is generated in CI and not committed.

```bash
brew install xcodegen
xcodegen generate
```

Logic that needs no Apple frameworks lives in `KartuliKit` (lesson data, name spelling, cellar scheduling, trace judging, and the anonymous count queue) and is covered by `swift test --package-path KartuliKit`.

Anonymous counts: `KartuliFunnelEndpoint` is `https://kartuli-funnel.ilmek-oyun.workers.dev/e`. Clearing that key turns sending off. A DEBUG build does not send unless `KartuliFunnelDebug` is true (or the `kartuli.funnel.debug` default is set), and those events are marked `env=debug`. TestFlight is marked `env=testflight`. The worker, the D1 table and the deploy steps are in `telemetry-worker/`.

Fonts: Noto Serif Georgian and Space Grotesk, both under the SIL Open Font License (texts in `Kartuli/Fonts`).

## Continuous integration

Both workflows run on `macos-26` with Xcode 26.5.

**CI** (`.github/workflows/ci.yml`) runs on pull requests and on pushes to `main`. It reads no secrets, runs the unit tests and compiles a Release build with signing off. A second job, on Ubuntu, tests and type-checks the funnel worker.

**TestFlight** (`.github/workflows/testflight.yml`) runs on pushes to `main` and on manual dispatch. If a secret is missing it still compiles an unsigned archive, lists what is missing and stops before upload.

The **Retry** workflow (`.github/workflows/retry.yml`) starts a CI or TestFlight run again, up to three attempts, when GitHub cancels it before any step ran for lack of a macOS runner.

## Audio

The **Audio** workflow (`.github/workflows/audio.yml`) runs on manual dispatch or when a branch named `audio/request` is pushed. It generates any missing clips into `Kartuli/Audio`, checks their lengths, and pushes the result to the `audio/generated` branch for a pull request. It needs two more secrets: `AZURE_SPEECH_KEY` and `AZURE_SPEECH_REGION` (an Azure AI Speech resource; the free tier covers this many times over).

## Secrets

| Secret | Use |
|---|---|
| `IOS_DIST_P12_BASE64`, `IOS_DIST_P12_PASSWORD` | Apple Distribution certificate |
| `PROFILE_APP_BASE64` | No longer used. The app and widget profiles are fetched, or created once, with the App Store Connect key (`scripts/asc_signing.py`); the app's carries iCloud key-value storage for progress. |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64` | App Store Connect API key |
| `ASC_APP_ID` | Apple ID of the Kartuli app record |
| `APPLE_TEAM_ID` | `Y2QMC43SDB` |

## Still manual

1. Register the App ID `com.keremsekerci.kartuli` and create an App Store provisioning profile for it.
2. Create the app record in App Store Connect and note its Apple ID.
3. Add the secrets above to this repository.
4. Merge to `main` (or run the TestFlight workflow by hand), wait for processing, and add yourself as an internal tester.
