"""Sends every clip in out/clips through Azure speech-to-text (ka-GE) and compares what it hears with the
script. Writes out/report.json: per line the text heard, its confidence and the character error rate
(letters only, punctuation ignored). Needs ffmpeg for the 16 kHz WAV that the short-audio API takes.
"""
import json
import os
import re
import subprocess
import time
import unicodedata
import urllib.request
from pathlib import Path

spec = json.load(open(os.environ.get("SPEC", ".github/audio/kvi-dialogues-v7.json"), encoding="utf-8"))
key = os.environ["SPEECH_KEY"]
region = os.environ["SPEECH_REGION"].strip()
if not key or not re.fullmatch("[a-z0-9-]+", region):
    raise SystemExit("Speech configuration unavailable")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


client = urllib.request.build_opener(NoRedirect())


def words(text):
    text = unicodedata.normalize("NFC", text)
    return "".join(c if "\u10d0" <= c <= "\u10ff" else " " for c in text).split()


def cer(ref, hyp):
    a, b = " ".join(words(ref)), " ".join(words(hyp))
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i]
        for j, cb in enumerate(b, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca != cb)))
        prev = cur
    return round(prev[-1] / max(1, len(a)), 3)


endpoint = (f"https://{region}.stt.speech.microsoft.com/speech/recognition/conversation/"
            "cognitiveservices/v1?language=ka-GE&format=detailed&profanity=raw")
report, failed = [], 0
for line in spec["lines"]:
    entry = dict(line, heard="", lexical="", confidence=None, cer=None, status="no clip")
    mp3 = Path("out/clips") / f"{line['n']:02d}.mp3"
    if mp3.exists() and failed < 5:
        wav = subprocess.run(["ffmpeg", "-v", "error", "-i", str(mp3), "-ac", "1", "-ar", "16000", "-f", "wav", "-"],
                             capture_output=True, check=True).stdout
        req = urllib.request.Request(endpoint, data=wav, method="POST", headers={
            "Ocp-Apim-Subscription-Key": key, "Accept": "application/json",
            "Content-Type": "audio/wav; codecs=audio/pcm; samplerate=16000"})
        time.sleep(1.5)
        try:
            with client.open(req, timeout=40) as r:
                res = json.loads(r.read().decode("utf8"))
            best = (res.get("NBest") or [{}])[0]
            entry.update(status=res.get("RecognitionStatus", ""), heard=best.get("Display") or res.get("DisplayText", ""),
                         lexical=best.get("Lexical", ""), confidence=best.get("Confidence"))
            entry["cer"] = cer(line["ka"], entry["lexical"] or entry["heard"])
        except Exception as exc:
            code = getattr(exc, "code", 0)
            entry["status"] = f"error {code}"
            failed += 1
            if code in (401, 403):
                failed = 5
    report.append(entry)
    if line["n"] % 16 == 0:
        print("Transcribed", line["n"], "of 96", flush=True)

json.dump({"rate": spec["rate"], "lines": report}, open("out/report.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
scored = [e for e in report if e["cer"] is not None]
print("transcribed", len(scored), "exact", sum(1 for e in scored if e["cer"] == 0),
      "over 0.15", sum(1 for e in scored if e["cer"] > 0.15), "errors", failed, flush=True)
