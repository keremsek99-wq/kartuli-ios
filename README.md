# Kartuli

An iPhone app that teaches you to read Georgian, script first. The first real word is read about a minute in.

Bundle `com.keremsekerci.kartuli`, team `Y2QMC43SDB`, minimum iOS 17. There is no account and no backend; progress is kept on the phone.

## What this build does

- Welcome, a reason picker, and your name shown in Georgian letters.
- Eleven lessons covering all 33 letters, most useful first (ა მ დ ე · ი ს ო · რ ლ ნ · ბ უ · კ ქ · გ ვ თ · პ ფ ტ · ზ ხ ყ · ღ შ ჩ · ც ძ წ · ჭ ჯ ჟ ჰ) and 53 words. Each lesson runs the same steps: meet the letters, read a real word and guess its meaning, spot the letter among look-alikes, trace it, then a win screen where the letters of your name light up.
- Home: letters harvested, the next lesson, and the cellar.
- The cellar (მარანი): each finished lesson seals its words in a qvevri. It rests 1, then 2, then 4 days. Opening it means recalling every word with no hints; a clean opening moves it up, a miss reseals it for a day, and after the last rest the words go to the table.

- The table (სუფრა): the words that made it through, and your seat (guest, cupbearer, toastmaster) by how many you have served.
- An optional local reminder when a qvevri has finished resting. At most one message per rest day; nothing is sent to a server.

There is no streak. Time away is rest, not a penalty.

## Known gaps

- **No recorded audio.** The speaker buttons use the system speech synthesizer, which only speaks Georgian if the device has a Georgian voice. Otherwise they are silent and the Latin hint carries the sound. Real recordings are the next content task.
- **Tracing is a first pass.** A trace passes when it covers most of the letter's outline without wandering. Stroke order is not checked. After two missed attempts the step can be skipped.
- **Name spelling is letter-based**, so names whose English spelling hides the sound come out wrong.
- **Content is unreviewed.** Letter order, sound hints and word meanings need a native speaker's check.
- Ear training for the sharp and breathy pairs (კ/ქ, პ/ფ, ტ/თ, წ/ც, ჭ/ჩ) needs recordings and is not built. Phrases, boss rounds, paywall and widgets are designed but not built.

## Tester options

Tap the ქ tile on Home.

- **Fast rest**: a qvevri rests one minute per day, so the whole cellar loop can be walked in a few minutes.
- **Erase progress and start over.**

## Project

`project.yml` is the source of truth (XcodeGen); the Xcode project is generated in CI and not committed.

```bash
brew install xcodegen
xcodegen generate
```

Logic that needs no Apple frameworks lives in `KartuliKit` (lesson data, name spelling, cellar scheduling, trace judging) and is covered by `swift test --package-path KartuliKit`.

Fonts: Noto Serif Georgian and Space Grotesk, both under the SIL Open Font License (texts in `Kartuli/Fonts`).

## Continuous integration

Both workflows run on `macos-26` with Xcode 26.5.

**CI** (`.github/workflows/ci.yml`) runs on pull requests and on pushes to `main`. It reads no secrets, runs the unit tests and compiles a Release build with signing off.

**TestFlight** (`.github/workflows/testflight.yml`) runs on pushes to `main` and on manual dispatch. If a secret is missing it still compiles an unsigned archive, lists what is missing and stops before upload.

## Secrets

| Secret | Use |
|---|---|
| `IOS_DIST_P12_BASE64`, `IOS_DIST_P12_PASSWORD` | Apple Distribution certificate |
| `PROFILE_APP_BASE64` | App Store profile for `com.keremsekerci.kartuli` |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64` | App Store Connect API key |
| `ASC_APP_ID` | Apple ID of the Kartuli app record |
| `APPLE_TEAM_ID` | `Y2QMC43SDB` |

## Still manual

1. Register the App ID `com.keremsekerci.kartuli` and create an App Store provisioning profile for it.
2. Create the app record in App Store Connect and note its Apple ID.
3. Add the secrets above to this repository.
4. Merge to `main` (or run the TestFlight workflow by hand), wait for processing, and add yourself as an internal tester.
