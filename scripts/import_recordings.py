#!/usr/bin/env python3
"""Turns a native speaker's recordings into the app's clips.

Usage: scripts/import_recordings.py <folder>

The folder holds one file per item, named by the number in docs/recording-script.csv
(017.m4a, 17.wav, 017-dedа.mp3 … any audio format ffmpeg reads; only the leading number counts).
Each file is trimmed, levelled and saved as Kartuli/Audio/native_<code points>.mp3, and voices.json
is updated so the app plays the native recording for that item instead of the synthetic voices.
Items without a file keep their current clips. Prints what is still missing.
"""
import csv
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "Kartuli", "Audio")
SCRIPT = os.path.join(ROOT, "docs", "recording-script.csv")
FILTER = (
    "highpass=f=70,"
    "silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.06,"
    "areverse,silenceremove=start_periods=1:start_threshold=-42dB:start_silence=0.15,areverse,"
    "loudnorm=I=-18:TP=-2:LRA=11"
)


def code(text):
    return "-".join(format(ord(ch), "x") for ch in text)


def main():
    if len(sys.argv) != 2 or not os.path.isdir(sys.argv[1]):
        print(__doc__)
        return 2
    folder = sys.argv[1]
    with open(SCRIPT, encoding="utf-8") as handle:
        items = {int(row["number"]): row["texts"].split("|") for row in csv.DictReader(handle)}
    files = {}
    for name in sorted(os.listdir(folder)):
        match = re.match(r"^0*(\d+)", name)
        if match and int(match.group(1)) in items:
            files[int(match.group(1))] = os.path.join(folder, name)

    with open(os.path.join(AUDIO, "voices.json"), encoding="utf-8") as handle:
        allowed = json.load(handle)
    done = 0
    for number, path in sorted(files.items()):
        for text in items[number]:
            out = os.path.join(AUDIO, f"native_{code(text)}.mp3")
            subprocess.run(
                ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", path, "-af", FILTER,
                 "-ac", "1", "-ar", "24000", "-b:a", "64k", "-codec:a", "libmp3lame", out],
                check=True,
            )
            allowed[text] = ["native"]
        done += 1
    with open(os.path.join(AUDIO, "voices.json"), "w", encoding="utf-8") as handle:
        json.dump(allowed, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")
    missing = [f"{n:03d} {t[0]}" for n, t in sorted(items.items()) if n not in files]
    print(f"imported {done} of {len(items)}")
    if missing:
        print("still synthetic:", ", ".join(missing))
    return 0


if __name__ == "__main__":
    sys.exit(main())
