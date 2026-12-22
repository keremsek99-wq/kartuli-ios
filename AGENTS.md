# Working in this repo (for AI agents: ChatGPT/Codex, Claude, Cursor)

This is the iOS app **Kvi: Learn Georgian Alphabet** (formerly Kartuli). Bundle ID `com.keremsekerci.kartuli`, App Store app 6841826845. The repo is public.

Kerem decides. Agents propose, then act only on what he approved.

## Ask Kerem first (one line, then wait)

- Pushing to `main`, merging a pull request, deleting a branch or a file.
- Anything that writes to App Store Connect: pushing an `asc/release-*` or `asc/prices-*` branch without `-dry`, submissions, prices, In-App Events, store text or screenshots.
- Anything that spends money: Azure speech, paid tools, ads.
- Sending messages or posting anywhere.

## How work is done

- Work on a branch (`feature/…`, `fix/…`, `chore/…`) and open a pull request to `main`. Never push to `main`.
- Commit messages: English, conventional commits (`feat:`, `fix:`, `chore:`, `docs:`).
- Builds: TestFlight via `.github/workflows/testflight.yml` (workflow_dispatch). Build number = run number × 100 + attempt.

## App Store branches are tools, not workspaces

- A push to `asc/release-<version>` or `asc/prices-<version>` runs `.github/workflows/asc-release.yml` against App Store Connect with the spec `AppStore/<kind>-<version>.json`. A name ending in `-dry` only reads.
- Do not change `scripts/asc_*.py` on an `asc/*` branch. Change the scripts by pull request to `main`.
- To see where the app stands (versions, review, events, builds), run the read-only status instead of making a branch:
  `gh workflow run asc-release.yml -f mode=status`

## Audio

- Lesson and conversation audio is machine-made (Azure `ka-GE` Eka and Giorgi). Store text must not claim recorded voices.
- Speech costs money: one run per approved batch, no retries of a submitted line, stop on 401/403.
- Outputs go to an `audio/*-out` branch (readable by every agent) rather than a short-lived artifact only.
- Georgian text and pronunciation need a native speaker's check before they ship.

## Never

- Print or commit secrets or keys.
- Put personal contact data or business numbers in this repo (they live in the private studio repo).
- Change the price, the paywall or the "Kartuli Full" purchase without Kerem's approval. Family Sharing stays off.
