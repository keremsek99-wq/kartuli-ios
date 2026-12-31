# Kartuli funnel counts

Anonymous aggregate counters for the Kartuli iPhone app. The worker adds up reports. It does not store a person, a device, or an IP address.

This folder is not deployed by CI. Deploy it yourself when you want the counts.

## What gets stored

One D1 row per combination of:

| Column | Meaning |
|---|---|
| `name` | Event name, from the allow-list below |
| `version` | App marketing version, such as `1.0.8` |
| `region` | Two-letter region code from the language settings, or `ZZ` |
| `lang` | UI language subtag, such as `en`. The app ships `en`, `de`, `es`, `it`, `ru`, `tr`, and `uk` |
| `env` | `appstore`, `testflight`, or `debug` |
| `day` | UTC calendar day, `yyyy-MM-dd` |
| `lesson` | Lesson number for `lesson_completed` and `lesson_step`, otherwise `0` |
| `source` | For `paywall_shown`: `lesson`, `phrase`, `sign`, `profile`, `plan` (the plan after lesson 1, from 1.0.9), `say` (the "Say it today" words, from 1.0.9) or `limit` (the note at the end of lesson 3, from 1.1.1). For `lesson_step`: the step, such as `meet1`, `find2`, `trace` or `win`. For `onboarding_step` (from 1.1.2): `welcome` or `name`. For `reason_picked` (from 1.1.2): `family`, `travel`, `roots`, `script`, or `unchosen` when the preselected reason was kept. Otherwise empty |
| `n` | How many reports fell in that bucket |

A report that does not match the allow-list is ignored. Fields other than the ones above are ignored, so a client bug cannot start storing an identifier.

The connecting IP is hashed and used only as an in-memory rate-limit key (120 requests a minute per address, per isolate). It is not written to D1 and not written to the worker log. The log line for a successful post is `{"msg":"ingest","accepted":N}`.

## Endpoints

`POST /e`

```json
{
  "events": [
    {
      "name": "lesson_completed",
      "version": "1.0.8",
      "region": "US",
      "lang": "en",
      "env": "appstore",
      "day": "2026-12-14",
      "lesson": 3
    }
  ]
}
```

At most 20 events, and at most 8 KB. `Content-Type` must be `application/json`. A well-formed batch returns `200` and `{"accepted": N}` where N is how many events were counted. Invalid events inside an otherwise well-formed batch are skipped. Malformed JSON returns `400`. A flood returns `429`.

`GET /summary`

Requires `Authorization: Bearer <SUMMARY_TOKEN>`. The token is a Worker secret. It is not in this repo.

```json
{ "funnel": [ { "name": "lesson_completed", "lesson": 1, "env": "appstore", "n": 40 } ] }
```

Query `env=appstore` to drop TestFlight and debug. Query `version=1.0.8` to one version. `detail=1` returns the separate region, language, version and day buckets (up to 2000 rows) instead of the rolled-up funnel.

`GET /health` returns `{"ok":true}` and no counts.

## Events

Same list as `FunnelEvent.allowedNames` in `KartuliKit/Sources/KartuliKit/Funnel.swift`:

- `first_launch`
- `app_open`
- `onboarding_done`
- `lesson_completed` (requires `lesson`, 1 through 64)
- `free_limit_reached`
- `paywall_shown` (requires `source`: `lesson`, `phrase`, `sign`, `profile`, `plan`, `say` or `limit`)
- `buy_tapped`
- `purchase_success`
- `purchase_failed`
- `purchase_cancelled`
- `purchase_pending` (from 1.1.2: the App Store put the purchase on hold, such as Ask to Buy; its later approval is sent as `purchase_success`)
- `purchase_error` (from 1.1.2; requires `source`: `verification`, `network`, `not_allowed`, `unavailable`, `system` or `other`; no `lesson`). Sent next to `purchase_failed`, which stays the total, so a server without this event still counts every failure
- `storefront_note` (from 1.1.2; requires `source`: `rus`; no `lesson`). The paywall showed the note for the Russia App Store, where Apple takes no new payments; queued once per install
- `returned` (from 1.1.2; requires `source`: `d1` or `d2_7`, UTC days since the first launch; no `lesson`). Queued once per install and window, only for installs whose `first_launch` was counted by 1.1.2 or later, so divide by their `first_launch`
- `name_card_created`, `name_card_shared` (after 1.1.2; no `lesson` or `source`). "Your name in Georgian": a card was made; the share sheet reported a card sent or saved. Every time, never the name
- `restore_tapped`
- `restore_success`
- `lesson_step` (from 1.1.1; requires `lesson`, 1 through 3, and `source`: a step kind with its round, `meet`, `read`, `find`, `spell`, `match` or `extra` followed by 1 to 9, or `warmup`, `retry`, `ear`, `trace` or `win`)
- `onboarding_step` (from 1.1.2; requires `source`: `welcome` or `name`; no `lesson`)
- `reason_picked` (from 1.1.2; requires `source`: `family`, `travel`, `roots`, `script` or `unchosen`; no `lesson`)

On the phone, `first_launch`, `onboarding_done`, `free_limit_reached`, and each lesson number are queued once per install. From 1.1.1, `paywall_shown` is queued once per install and source, `buy_tapped` once per install, and each `lesson_step` once per install, lesson and step, so these count people, not openings. From 1.1.2, each `onboarding_step` is queued once per install and screen, `reason_picked` once per install, and `storefront_note` once per install and storefront; before 1.1.1 a paywall and a Buy tap were counted every time, so compare them by version. `app_open` is queued once per UTC day. The others are queued every time. Until 1.1.2 an update from a version without counts (1.0.6 or older) was counted as a `first_launch`; from 1.1.2 an install that starts with progress already there is not. Erasing progress does not reset those once-per-install flags.

## Deploy

1. `cd telemetry-worker && npm ci`
2. `npx wrangler login`
3. `npx wrangler d1 create kartuli-funnel`
4. `database_id` in `wrangler.toml` is the deployed database `kartuli-funnel` (`61f7e53e-2134-41a5-b3f0-74ae9772ff58`). Replace it only if you create a new database.
5. `npx wrangler d1 migrations apply kartuli-funnel --remote`
6. Choose a long random token and set it without writing it into the repo:

   ```bash
   npx wrangler secret put SUMMARY_TOKEN
   ```

7. `npx wrangler deploy`
8. `KartuliFunnelEndpoint` in `Kartuli/Info.plist` is `https://kartuli-funnel.ilmek-oyun.workers.dev/e`. It must stay `https`. Clear the key to turn sending off.
9. Read the App Store funnel:

   ```bash
   curl -sS -H "Authorization: Bearer $SUMMARY_TOKEN" \
     "https://kartuli-funnel.ilmek-oyun.workers.dev/summary?env=appstore"
   ```

Do not commit `.dev.vars` or the token. For a local worker:

```bash
echo 'SUMMARY_TOKEN=local-dev-only' > .dev.vars
npx wrangler d1 migrations apply kartuli-funnel --local
npx wrangler dev
```

`npm test` checks validation, the rate limit, and the token compare. `npm run check` regenerates `worker-configuration.d.ts` (gitignored) and type-checks the worker.

D1's free allocation covers this. Rows are counters, not one row per report.

## Limits

Anyone who can see the ingest URL can post counts. The app has to contain that URL, so the totals can be inflated. The rate limit only slows that down. There is no client secret: a secret shipped in the app is not a secret, and a per-install id is what this design does not collect. Read the numbers as a rough funnel, and keep `env=testflight` and `env=debug` out of the App Store total (`?env=appstore`).
