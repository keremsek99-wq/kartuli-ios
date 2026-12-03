#!/usr/bin/env python3
"""Checks the generated clips by ear, with a machine's ear.

Every clip in Kartuli/Audio is sent to Azure's Georgian speech recognition and what it hears is
compared with what the clip is supposed to say. Nobody on the project can judge Georgian
pronunciation by listening, so this is the nearest thing to an independent check: a clip that a
recognizer cannot read back is a clip a learner should not be taught from.

A lone letter is recorded as a syllable (see generate_audio.py), so it is judged against that
syllable. Very short clips are hard for any recognizer; a miss on a letter is a warning, a miss on
a word or sentence is a finding.

Environment: AZURE_SPEECH_KEY, AZURE_SPEECH_REGION. Needs ffmpeg. Writes audio-report.json and
audio-report.md into the repository root.
"""

import json
import os
import subprocess
import sys
import time
import unicodedata
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_audio as gen  # noqa: E402

PAUSE = float(os.environ.get("AUDIO_PAUSE_SECONDS", "3.2"))


def wav_bytes(path):
    """16 kHz mono PCM with a little silence on both sides, which short clips need to be heard at all."""
    return subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", path,
         "-af", "adelay=350:all=1,apad=pad_dur=0.5", "-ac", "1", "-ar", "16000", "-f", "wav", "-"],
        check=True, capture_output=True,
    ).stdout


def recognize(key, region, audio):
    url = (f"https://{region}.stt.speech.microsoft.com/speech/recognition/conversation/cognitiveservices/v1"
           "?language=ka-GE&format=detailed&profanity=raw")
    request = urllib.request.Request(url, data=audio, method="POST", headers={
        "Ocp-Apim-Subscription-Key": key,
        "Content-Type": "audio/wav; codecs=audio/pcm; samplerate=16000",
        "Accept": "application/json",
    })
    for attempt in range(4):
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                body = json.loads(response.read().decode("utf-8"))
            best = (body.get("NBest") or [{}])[0]
            return body.get("RecognitionStatus", ""), best.get("Lexical", "") or body.get("DisplayText", "")
        except urllib.error.HTTPError as error:
            if error.code in (429, 500, 502, 503) and attempt < 3:
                time.sleep(8 * (attempt + 1))
                continue
            return f"HTTP {error.code}", ""
        except Exception as error:  # noqa: BLE001
            if attempt < 3:
                time.sleep(5)
                continue
            return type(error).__name__, ""
    return "failed", ""


def plain(text):
    """Letters only, so punctuation and spacing do not count as a difference."""
    return "".join(ch for ch in unicodedata.normalize("NFC", text) if unicodedata.category(ch).startswith("L"))


def main():
    key = os.environ.get("AZURE_SPEECH_KEY", "")
    region = os.environ.get("AZURE_SPEECH_REGION", "")
    if not key or not region:
        print("AZURE_SPEECH_KEY and AZURE_SPEECH_REGION must be set.")
        return 2
    rows = []
    for text in gen.texts():
        expected = gen.spoken(text)
        for voice in gen.VOICES:
            path = os.path.join(gen.OUT, gen.clip_name(voice, text))
            if not os.path.exists(path):
                rows.append({"text": text, "voice": voice, "expected": expected, "heard": "", "status": "missing", "match": False})
                continue
            status, heard = recognize(key, region, wav_bytes(path))
            rows.append({"text": text, "voice": voice, "expected": expected, "heard": heard, "status": status,
                         "match": plain(heard) == plain(expected)})
            print(f"{voice:7} {text!r:32} -> {heard!r} [{status}]", flush=True)
            time.sleep(PAUSE)

    with open(os.path.join(gen.ROOT, "audio-report.json"), "w", encoding="utf-8") as handle:
        json.dump(rows, handle, ensure_ascii=False, indent=1)

    def kind(text):
        return "letter" if len(text) == 1 else ("sentence" if " " in text else "word")

    lines = ["# Audio check", "",
             "What Azure's Georgian speech recognition heard in each clip, against what the clip should say.", ""]
    for group in ("letter", "word", "sentence"):
        for voice in gen.VOICES:
            part = [row for row in rows if kind(row["text"]) == group and row["voice"] == voice]
            hit = sum(1 for row in part if row["match"])
            lines.append(f"- {group}s, {voice}: {hit} of {len(part)} read back exactly")
    lines += ["", "## Not read back exactly", "", "| clip | voice | should say | heard | status |", "|---|---|---|---|---|"]
    for row in rows:
        if not row["match"]:
            lines.append(f"| {row['text']} | {row['voice']} | {row['expected']} | {row['heard'] or '(nothing)'} | {row['status']} |")
    with open(os.path.join(gen.ROOT, "audio-report.md"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    print("\n".join(lines[:12]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
