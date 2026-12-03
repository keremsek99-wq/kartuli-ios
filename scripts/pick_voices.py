#!/usr/bin/env python3
"""Turns an audio check report into Kartuli/Audio/voices.json: which voice the app may use for which clip.

Rules:
- A lone letter is always played in one voice (the one the recognizer read back more often across all
  letters), so a letter never sounds different from one tap to the next.
- A word or sentence that only one voice got read back exactly is played in that voice only.
- Everything else may be played in either voice.

Usage: scripts/pick_voices.py path/to/audio-report.json
"""

import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    with open(sys.argv[1], encoding="utf-8") as handle:
        rows = json.load(handle)
    voices = sorted({row["voice"] for row in rows})
    letters = [row for row in rows if len(row["text"]) == 1]
    score = {voice: sum(1 for row in letters if row["voice"] == voice and row["match"]) for voice in voices}
    letter_voice = max(voices, key=lambda voice: score[voice])
    picked = {}
    for text in dict.fromkeys(row["text"] for row in rows):
        if len(text) == 1:
            picked[text] = [letter_voice]
            continue
        good = [row["voice"] for row in rows if row["text"] == text and row["match"]]
        if len(good) == 1:
            picked[text] = good
    out = os.path.join(ROOT, "Kartuli", "Audio", "voices.json")
    with open(out, "w", encoding="utf-8") as handle:
        json.dump(picked, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")
    single = {text: voice for text, voice in picked.items() if len(text) > 1}
    print(f"letters: {letter_voice} only (read back {score})")
    print(f"words and sentences limited to one voice: {len(single)}")
    for text, voice in single.items():
        print(f"  {text}: {voice[0]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
