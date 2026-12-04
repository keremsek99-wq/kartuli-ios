#!/usr/bin/env python3
"""Records the items the voices get wrong on their own by cutting them out of a longer utterance.

A neural voice that says ხა, ყა or პური wrongly in isolation often says the same sound correctly
inside a word or a sentence it can plan as a whole (ხაზი, ყავა, პური მინდა). For each item this
script synthesizes the item inside a carrier, with a short pause on the side where it will be cut,
splits the audio at that pause, keeps the item's part, and accepts it only if the Georgian speech
recognizer hears the item in the cut-out clip on its own.

Environment: AZURE_SPEECH_KEY, AZURE_SPEECH_REGION; optional ONLY_TEXTS="ხ|ყ|..." to limit the run.
Writes the clips into Kartuli/Audio, updates voices.json, and reports in carrier-takes.md.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from xml.sax.saxutils import escape

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import best_takes as best  # noqa: E402
import generate_audio as gen  # noqa: E402
import verify_audio as ver  # noqa: E402

PAUSE = float(os.environ.get("AUDIO_PAUSE_SECONDS", "3.2"))
VOICE_ORDER = ["eka", "giorgi"]

# Words the voices were heard saying correctly, whose first syllable is the letter's sound.
PRIMERS = {
    "ხ": ["ხაზი", "ხალხი", "ხანი"],
    "ყ": ["ყავა", "ყანა", "ყალბი"],
    "ღ": ["ღამე", "ღარიბი", "ღალა"],
    "პ": ["პაპა", "პარკი", "პასუხი"],
    "ბ": ["ბაბუა", "ბანკი", "ბარი"],
    "ი": ["ია", "ირემი", "ისარი"],
    "უ": ["უბანი", "უნდა", "ური"],
}
DEFAULT_ITEMS = ["ხ", "ყ", "ღ", "პ", "ი", "უ", "პური", "ბ"]


def carriers(text):
    """(ssml body, which part to keep: 'first' or 'last', what the recognizer should hear)."""
    say = gen.spoken(text)
    e = escape(say)
    out = []
    if len(text) == 1:
        for word in PRIMERS.get(text, []):
            w = escape(word)
            out += [
                (f"{w}<break time='350ms'/>{e}", "last", say),
                (f"{w}<break time='350ms'/>{e}.", "last", say),
                (f"{e}<break time='250ms'/>{w}", "first", say),
            ]
        out += [
            (f"ეს არის<break time='300ms'/>{e}.", "last", say),
            (f"{e}<break time='250ms'/>{e}<break time='250ms'/>{e}", "last", say),
        ]
    else:
        out += [
            (f"{e}<break time='250ms'/>მინდა", "first", say),
            (f"ეს არის<break time='300ms'/>{e}.", "last", say),
            (f"ეს {e}<break time='300ms'/>არის", "first_word_dropped", say),
            (f"{e}<break time='250ms'/>{e}", "first", say),
        ]
    return out


def synth(key, region, voice_id, body, rate):
    ssml = (
        "<speak version='1.0' xml:lang='ka-GE'>"
        f"<voice name='{voice_id}'><prosody rate='{rate}'>{body}</prosody></voice></speak>"
    )
    import urllib.request
    import urllib.error
    for _ in range(4):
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


def silences(path):
    """[(start, end)] of silent stretches, from ffmpeg's silencedetect."""
    log = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", path, "-af", "silencedetect=noise=-38dB:d=0.12", "-f", "null", "-"],
        capture_output=True, text=True,
    ).stderr
    starts = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", log)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log)]
    return list(zip(starts, ends))


def duration(path):
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", path],
        capture_output=True, text=True,
    ).stdout.strip()
    return float(out or 0)


def cut(src, dst, keep):
    total = duration(src)
    # Inner pauses only: ignore silence touching the start or the end of the file.
    inner = [(s, e) for s, e in silences(src) if s > 0.08 and e < total - 0.05]
    if not inner:
        return False
    if keep == "first":
        s, _ = max(inner, key=lambda p: p[1] - p[0]) if len(inner) > 1 else inner[0]
        start, end = 0.0, s
    elif keep == "first_word_dropped":
        # "ეს X<pause>არის": keep from after the short gap following ეს to the long pause.
        long = max(inner, key=lambda p: p[1] - p[0])
        before = [p for p in inner if p[1] <= long[0]]
        start = before[-1][1] if before else 0.0
        end = long[0]
    else:
        _, e = max(inner, key=lambda p: p[1] - p[0]) if len(inner) > 1 else inner[-1]
        start, end = e, total
    if end - start < 0.12:
        return False
    tmp = dst + ".tmp.mp3"
    subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", src, "-ss", f"{start:.3f}", "-to", f"{end:.3f}",
         "-af", "afade=t=in:d=0.01,areverse,afade=t=in:d=0.03,areverse", tmp],
        check=True,
    )
    best.trim(tmp, dst)
    os.remove(tmp)
    return True


def main():
    key = os.environ.get("AZURE_SPEECH_KEY", "")
    region = os.environ.get("AZURE_SPEECH_REGION", "")
    if not key or not region:
        print("AZURE_SPEECH_KEY and AZURE_SPEECH_REGION must be set.")
        return 2
    items = [t for t in os.environ.get("ONLY_TEXTS", "").split("|") if t] or DEFAULT_ITEMS
    voices_path = os.path.join(gen.OUT, "voices.json")
    with open(voices_path, encoding="utf-8") as handle:
        allowed = json.load(handle)
    rows = []
    with tempfile.TemporaryDirectory() as scratch:
        for text in items:
            print(f"{text!r}", flush=True)
            winner = None
            for voice in VOICE_ORDER:
                for body, keep, expected in carriers(text):
                    for rate in ("-15%", "0%"):
                        audio = synth(key, region, gen.VOICES[voice], body, rate)
                        time.sleep(PAUSE)
                        if not audio:
                            continue
                        raw = os.path.join(scratch, "raw.mp3")
                        piece = os.path.join(scratch, "piece.mp3")
                        with open(raw, "wb") as handle:
                            handle.write(audio)
                        if not cut(raw, piece, keep):
                            continue
                        status, heard = ver.recognize(key, region, ver.wav_bytes(piece))
                        time.sleep(PAUSE)
                        ok = best.heard_right(heard, expected)
                        print(f"    {voice} {rate} {body!r} [{keep}] -> {heard!r} {'OK' if ok else ''}", flush=True)
                        if ok:
                            os.replace(piece, os.path.join(gen.OUT, gen.clip_name(voice, text)))
                            winner = (voice, body, rate, heard)
                            break
                    if winner:
                        break
                if winner:
                    break
            if winner:
                voice, body, rate, heard = winner
                if len(text) == 1:
                    allowed[text] = [voice]
                else:
                    allowed[text] = [voice]
                rows.append({"text": text, "passed": True, "voice": voice, "carrier": body, "rate": rate, "heard": heard})
            else:
                rows.append({"text": text, "passed": False})
    with open(voices_path, "w", encoding="utf-8") as handle:
        json.dump(allowed, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")
    lines = ["# Carrier takes", ""]
    for r in rows:
        if r["passed"]:
            lines.append(f"- {r['text']}: fixed, {r['voice']}, cut from `{r['carrier']}` at {r['rate']} (heard {r['heard']!r})")
        else:
            lines.append(f"- {r['text']}: still no take heard correctly")
    with open(os.path.join(gen.ROOT, "carrier-takes.md"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    print("\n".join(lines))
    return 0


if __name__ == "__main__":
    sys.exit(main())
