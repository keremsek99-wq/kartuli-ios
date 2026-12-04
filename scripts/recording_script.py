#!/usr/bin/env python3
"""Writes the numbered list a native Georgian speaker reads aloud, one item per file.

Output: docs/recording-script.md (to send to the speaker) and docs/recording-script.csv (the number,
the Georgian text and what to say). scripts/import_recordings.py reads the same numbering, so a
file named 017.m4a becomes item 17's clip.
"""
import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_audio as gen  # noqa: E402

DOCS = os.path.join(gen.ROOT, "docs")


def items():
    """(number, course texts that share the recording, what the speaker says).

    A letter and a word that sound the same (the letter დ is said "და", which is also the word "and")
    are recorded once.
    """
    grouped = {}
    for text in gen.texts():
        grouped.setdefault(gen.spoken(text), []).append(text)
    return [(n, texts, say) for n, (say, texts) in enumerate(grouped.items(), start=1)]


def main():
    os.makedirs(DOCS, exist_ok=True)
    rows = items()
    with open(os.path.join(DOCS, "recording-script.csv"), "w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["number", "texts", "say"])
        for n, texts, say in rows:
            writer.writerow([f"{n:03d}", "|".join(texts), say])
    letters = [t for r in rows for t in r[1] if len(t) == 1]
    lines = [
        "# Kartuli: recording list",
        "",
        f"{len(rows)} short items for a Georgian-learning app. One audio file per item, named by its number "
        "(001.m4a, 002.m4a …). A phone's voice memo app is enough.",
        "",
        "How to record",
        "",
        "- A quiet room, phone about 20 cm from the mouth, the same place and distance for every item.",
        "- Say each item once, clearly, at a calm teaching pace, as you would to a beginner. Natural Georgian, not exaggerated.",
        "- Leave about one second of silence before and after.",
        "- Letters: say the sound with ა, the way children learn them (კა, პა, ტა, ყა …). Vowels on their own.",
        "- Questions with question intonation.",
        "- If a take is not right, record it again and keep only the good one.",
        "",
        f"{len(letters)} of the items are letters; they are marked below.",
        "",
        "| # | say | |",
        "|---|---|---|",
    ]
    for n, texts, say in rows:
        note = ", ".join("letter " + t for t in texts if len(t) == 1)
        lines.append(f"| {n:03d} | {say} | {note} |")
    with open(os.path.join(DOCS, "recording-script.md"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    print(f"{len(rows)} items written to docs/recording-script.md and .csv")


if __name__ == "__main__":
    main()
