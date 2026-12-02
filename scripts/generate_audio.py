#!/usr/bin/env python3
"""Generate one spoken clip per letter and word, in each Georgian neural voice.

Reads the Georgian strings out of KartuliKit's Curriculum.swift and Phrasebook.swift, asks Azure AI Speech for an MP3
of each, and writes them to Kartuli/Audio as <voice>_<code points>.mp3. Existing clips are kept,
so a re-run only fills gaps. Never prints the key.
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = [
    os.path.join(ROOT, "KartuliKit", "Sources", "KartuliKit", name)
    for name in ("Curriculum.swift", "Phrasebook.swift")
]
OUT = os.path.join(ROOT, "Kartuli", "Audio")

VOICES = {"eka": "ka-GE-EkaNeural", "giorgi": "ka-GE-GiorgiNeural"}
# Slower than conversational speed: these clips teach reading, one item at a time.
RATE = "-18%"
PAUSE = float(os.environ.get("AUDIO_PAUSE_SECONDS", "3.2"))
VOWELS = set("აეიოუ")
# A consonant synthesized on its own comes out clipped or distorted (რ and ლ worst of all), so a
# lone consonant is spoken with ა, the way the letters are sounded out aloud: რ is heard as "რა".
# The clip keeps the letter's own file name.
LETTER_RATE = "-28%"


def spoken(text):
    if len(text) == 1 and text not in VOWELS:
        return text + "ა"
    return text


def texts():
    source = ""
    for path in SOURCES:
        with open(path, encoding="utf-8") as handle:
            source += handle.read()
    found = re.findall(r'(?:Letter|Word|Phrase)\(\s*"([^"]+)"', source)
    ordered = []
    for item in found:
        if item not in ordered:
            ordered.append(item)
    return ordered


def clip_name(voice, text):
    return voice + "_" + "-".join(format(ord(ch), "x") for ch in text) + ".mp3"


def synthesize(key, region, voice_id, text):
    rate = LETTER_RATE if len(text) == 1 else RATE
    ssml = (
        "<speak version='1.0' xml:lang='ka-GE'>"
        f"<voice name='{voice_id}'><prosody rate='{rate}'>{escape(spoken(text))}</prosody></voice>"
        "</speak>"
    )
    request = urllib.request.Request(
        f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1",
        data=ssml.encode("utf-8"),
        method="POST",
        headers={
            "Ocp-Apim-Subscription-Key": key,
            "Content-Type": "application/ssml+xml",
            "X-Microsoft-OutputFormat": "audio-24khz-48kbitrate-mono-mp3",
            "User-Agent": "kartuli-ios-audio",
        },
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read()


def main():
    key = os.environ.get("AZURE_SPEECH_KEY", "")
    region = os.environ.get("AZURE_SPEECH_REGION", "")
    if not key or not region:
        print("Missing AZURE_SPEECH_KEY or AZURE_SPEECH_REGION. Add both as repository secrets, then run again.")
        return 2
    os.makedirs(OUT, exist_ok=True)
    items = texts()
    print(f"{len(items)} items, {len(VOICES)} voices")
    made, kept, failed = 0, 0, []
    manifest = {}
    for text in items:
        manifest[text] = {}
        for voice, voice_id in VOICES.items():
            name = clip_name(voice, text)
            path = os.path.join(OUT, name)
            if os.path.exists(path) and os.path.getsize(path) > 1000:
                kept += 1
                manifest[text][voice] = os.path.getsize(path)
                continue
            audio = None
            for attempt in range(4):
                try:
                    audio = synthesize(key, region, voice_id, text)
                    break
                except urllib.error.HTTPError as error:
                    if error.code in (401, 403):
                        print(f"The speech service refused the key or region (HTTP {error.code}).")
                        return 3
                    wait = 20 if error.code == 429 else 5
                    print(f"  retry {attempt + 1} for {name}: HTTP {error.code}")
                    time.sleep(wait)
                except (urllib.error.URLError, TimeoutError) as error:
                    print(f"  retry {attempt + 1} for {name}: {type(error).__name__}")
                    time.sleep(5)
            if audio is None or len(audio) < 1000:
                failed.append(name)
                continue
            with open(path, "wb") as handle:
                handle.write(audio)
            manifest[text][voice] = len(audio)
            made += 1
            time.sleep(PAUSE)
    with open(os.path.join(OUT, "manifest.json"), "w", encoding="utf-8") as handle:
        json.dump(manifest, handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")
    print(f"made {made}, kept {kept}, failed {len(failed)}")
    for name in failed:
        print(f"  failed: {name}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
