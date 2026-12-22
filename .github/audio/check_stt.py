"""Speech-to-text check of the v7 clips (.github/audio/v7-ogg/NN.ogg, Opus made from audio/kvi-dialogues-v7-out).

Azure short-audio speech-to-text, ka-GE, one request per clip, 3.5 s apart (the free tier takes about
20 requests a minute). On 401 or 429 it waits 65 s and asks once more for that clip; it stops after
3 failures in a row. Writes out/report-stt.json: per line the text heard, confidence and the character
error rate against the script (letters only, punctuation and capitals ignored).
"""
import json
import os
import re
import time
import unicodedata
import urllib.request
from pathlib import Path

spec = json.load(open(".github/audio/kvi-dialogues-v7.json", encoding="utf-8"))
key = os.environ["SPEECH_KEY"]
region = os.environ["SPEECH_REGION"].strip()
if not key or not re.fullmatch("[a-z0-9-]+", region):
    raise SystemExit("Speech configuration unavailable")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


client = urllib.request.build_opener(NoRedirect())


def words(text):
    text = unicodedata.normalize("NFC", text).lower()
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


def ask(audio):
    req = urllib.request.Request(endpoint, data=audio, method="POST", headers={
        "Ocp-Apim-Subscription-Key": key, "Accept": "application/json",
        "Content-Type": "audio/ogg; codecs=opus"})
    with client.open(req, timeout=40) as r:
        return json.loads(r.read().decode("utf8"))


report, in_a_row = [], 0
for line in spec["lines"]:
    entry = dict(line, heard="", lexical="", confidence=None, cer=None, status="not asked")
    clip = Path(".github/audio/v7-ogg") / f"{line['n']:02d}.ogg"
    if in_a_row < 3 and clip.exists():
        audio = clip.read_bytes()
        for attempt in (1, 2):
            time.sleep(3.5)
            try:
                res = ask(audio)
                best = (res.get("NBest") or [{}])[0]
                entry.update(status=res.get("RecognitionStatus", ""),
                             heard=best.get("Display") or res.get("DisplayText", ""),
                             lexical=best.get("Lexical", ""), confidence=best.get("Confidence"))
                entry["cer"] = cer(line["ka"], entry["lexical"] or entry["heard"])
                in_a_row = 0
                break
            except Exception as exc:
                code = getattr(exc, "code", 0)
                entry["status"] = f"error {code}"
                print("line", line["n"], "attempt", attempt, "status", code, flush=True)
                if attempt == 1 and code in (401, 429):
                    time.sleep(65)
                    continue
                in_a_row += 1
                break
    report.append(entry)
    if line["n"] % 16 == 0:
        print("Checked", line["n"], "of 96", flush=True)

Path("out").mkdir(exist_ok=True)
json.dump({"rate": spec["rate"], "lines": report}, open("out/report-stt.json", "w", encoding="utf-8"),
          ensure_ascii=False, indent=1)
scored = [e for e in report if e["cer"] is not None]
print("transcribed", len(scored), "exact", sum(1 for e in scored if e["cer"] == 0),
      "over 0.15", sum(1 for e in scored if e["cer"] > 0.15), flush=True)
