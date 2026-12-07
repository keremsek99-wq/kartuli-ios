#!/usr/bin/env python3
"""Keeps only clips that a Georgian speech recognizer reads back correctly, re-recording the rest.

The neural voices often blur Georgian's ejective and aspirated consonants when a syllable or a short
word is spoken on its own (კა heard as გა, პური as ფური, ჭიქა as ჩიქა). For every letter, word and
sentence this script:

1. checks the clip already bundled for each voice;
2. if the recognizer does not hear the right thing, synthesizes alternative takes (other speeds,
   sentence intonation, the syllable said twice) and keeps the first one it hears correctly;
3. writes Kartuli/Audio/voices.json so the app only plays takes that passed, and lists in
   best-takes.md every item no take could fix. Those items need a human recording.

A lone letter is judged as its syllable (consonant + ა). Letters stay in one voice where possible,
so a letter sounds the same on every tap.

Environment: AZURE_SPEECH_KEY, AZURE_SPEECH_REGION. Needs ffmpeg.
"""
import json
import os
import subprocess
import sys
import tempfile
import time
import unicodedata
import urllib.error
import urllib.request
from xml.sax.saxutils import escape

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_audio as gen  # noqa: E402
import verify_audio as ver  # noqa: E402

PAUSE = float(os.environ.get("AUDIO_PAUSE_SECONDS", "3.2"))
VOICE_ORDER = ["eka", "giorgi"]


def plain(text):
    return "".join(ch for ch in unicodedata.normalize("NFC", text) if unicodedata.category(ch).startswith("L"))


def squash(text):
    """Drops a held vowel (საა) and a trailing breath (ეჰ), which are not mispronunciations."""
    out = []
    for ch in text:
        if not out or out[-1] != ch:
            out.append(ch)
    return "".join(out)


def heard_right(heard, expected):
    h, e = plain(heard), plain(expected)
    if h == e:
        return True
    if not e.endswith("ჰ") and h.endswith("ჰ"):
        h = h[:-1]
    return squash(h) == squash(e)


def candidates(text):
    """(what to synthesize, speaking rate, what the recognizer should hear)."""
    if len(text) == 1:
        syl = gen.spoken(text)
        return [
            (syl, "-28%", syl),
            (syl, "-12%", syl),
            (syl, "0%", syl),
            (syl + ".", "-15%", syl),
            (syl + ", " + syl, "-15%", syl + syl),
            (syl + "! " + syl + ".", "-10%", syl + syl),
        ]
    if " " in text:
        return [(text, "-18%", text), (text, "-8%", text), (text, "0%", text)]
    return [
        (text, "-18%", text),
        (text, "-8%", text),
        (text + ".", "-12%", text),
        (text, "0%", text),
        (text + "!", "-10%", text),
    ]


def synth(key, region, voice_id, spoken, rate):
    ssml = (
        "<speak version='1.0' xml:lang='ka-GE'>"
        f"<voice name='{voice_id}'><prosody rate='{rate}'>{escape(spoken)}</prosody></voice></speak>"
    )
    for attempt in range(4):
        try:
            request = urllib.request.Request(
                f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1",
                data=ssml.encode("utf-8"), method="POST",
                headers={
                    "Ocp-Apim-Subscription-Key": key,
                    "Content-Type": "application/ssml+xml",
                    "X-Microsoft-OutputFormat": "audio-24khz-48kbitrate-mono-mp3",
                    "User-Agent": "kartuli-ios-audio",
                },
            )
            with urllib.request.urlopen(request, timeout=60) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            time.sleep(20 if error.code == 429 else 5)
        except Exception:  # noqa: BLE001
            time.sleep(5)
    return None


def trim(src, dst):
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", src, "-af",
         "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.04,areverse,"
         "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.12,areverse",
         "-ac", "1", "-ar", "24000", "-b:a", "48k", "-codec:a", "libmp3lame", dst],
        check=True,
    )


def listen(key, region, path):
    status, heard = ver.recognize(key, region, ver.wav_bytes(path))
    time.sleep(PAUSE)
    return heard


def best_for(key, region, text, voice, scratch):
    """Returns (passed, how, heard) after leaving the best take at the bundled path."""
    path = os.path.join(gen.OUT, gen.clip_name(voice, text))
    expected_now = gen.spoken(text)
    if os.path.exists(path):
        heard = listen(key, region, path)
        if heard_right(heard, expected_now):
            return True, "kept", heard
    else:
        heard = ""
    last = heard
    for spoken, rate, expected in candidates(text):
        audio = synth(key, region, gen.VOICES[voice], spoken, rate)
        time.sleep(PAUSE)
        if not audio or len(audio) < 800:
            continue
        raw = os.path.join(scratch, "raw.mp3")
        cut = os.path.join(scratch, "cut.mp3")
        with open(raw, "wb") as handle:
            handle.write(audio)
        trim(raw, cut)
        heard = listen(key, region, cut)
        last = heard
        print(f"    try {voice} {spoken!r} {rate} -> {heard!r}", flush=True)
        if heard_right(heard, expected):
            os.replace(cut, path)
            return True, f"{spoken} at {rate}", heard
    return False, "", last


def main():
    key = os.environ.get("AZURE_SPEECH_KEY", "")
    region = os.environ.get("AZURE_SPEECH_REGION", "")
    if not key or not region:
        print("AZURE_SPEECH_KEY and AZURE_SPEECH_REGION must be set.")
        return 2
    only = [t for t in os.environ.get("ONLY_TEXTS", "").split("|") if t]
    listed = os.path.join(gen.ROOT, "audio-only.txt")
    if not only and os.path.exists(listed):
        with open(listed, encoding="utf-8") as handle:
            only = [line.strip() for line in handle if line.strip()]
    items = only or gen.texts()
    voices_path = os.path.join(gen.OUT, "voices.json")
    with open(voices_path, encoding="utf-8") as handle:
        allowed = json.load(handle)

    rows = []
    with tempfile.TemporaryDirectory() as scratch:
        for text in items:
            print(f"{text!r}", flush=True)
            if len(text) == 1:
                # One voice per letter: the first voice that can produce a take heard correctly.
                result = None
                for voice in VOICE_ORDER:
                    passed, how, heard = best_for(key, region, text, voice, scratch)
                    rows.append({"text": text, "voice": voice, "passed": passed, "how": how, "heard": heard})
                    if passed:
                        result = voice
                        break
                if result:
                    allowed[text] = [result]
                continue
            good = []
            for voice in VOICE_ORDER:
                passed, how, heard = best_for(key, region, text, voice, scratch)
                rows.append({"text": text, "voice": voice, "passed": passed, "how": how, "heard": heard})
                if passed:
                    good.append(voice)
            if len(good) == 1:
                allowed[text] = good
            elif len(good) == 2:
                allowed.pop(text, None)

    with open(voices_path, "w", encoding="utf-8") as handle:
        json.dump(allowed, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")

    fixed = sorted({r["text"] for r in rows if r["passed"] and r["how"] != "kept"})
    unresolved = sorted({r["text"] for r in rows} - {r["text"] for r in rows if r["passed"]})
    lines = [
        "# Best takes", "",
        f"- items checked: {len({r['text'] for r in rows})}",
        f"- re-recorded and now heard correctly: {len(fixed)}",
        f"- no take heard correctly (needs a human recording): {len(unresolved)}", "",
        "## Re-recorded", "",
    ]
    lines += [f"- {t}: " + "; ".join(f"{r['voice']} ({r['how']})" for r in rows if r["text"] == t and r["passed"]) for t in fixed]
    lines += ["", "## Still wrong", "", "| item | voice | last heard |", "|---|---|---|"]
    for t in unresolved:
        for r in rows:
            if r["text"] == t:
                lines.append(f"| {t} | {r['voice']} | {r['heard'] or '(nothing)'} |")
    with open(os.path.join(gen.ROOT, "best-takes.md"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    with open(os.path.join(gen.ROOT, "best-takes.json"), "w", encoding="utf-8") as handle:
        json.dump(rows, handle, ensure_ascii=False, indent=1)
    print("\n".join(lines[:6]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
