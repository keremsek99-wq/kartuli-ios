"""Records the fix variants (at most 12) of .github/audio/kvi-dialogues-v7-fix.json (text alternatives for lines 21-22,
slower takes of lines 41, 48, 55 and 62) as 16 kHz WAV with Azure text-to-speech, then sends each through
Azure speech-to-text (ka-GE) and compares what it hears with the variant's own text.

Spending guard: one text-to-speech request per variant, never retried; stops on 401/403 or 3 failures.
Writes out/<id>.wav and out/report-fix.json.
"""
import json
import os
import re
import time
import unicodedata
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

variants = json.load(open(".github/audio/kvi-dialogues-v7-fix.json", encoding="utf-8"))["variants"]
if not 1 <= len(variants) <= 12:
    raise SystemExit("Unexpected batch")
key = os.environ["SPEECH_KEY"]
region = os.environ["SPEECH_REGION"].strip()
if not key or not re.fullmatch("[a-z0-9-]+", region):
    raise SystemExit("Speech configuration unavailable")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


client = urllib.request.build_opener(NoRedirect())
out = Path("out")
out.mkdir(exist_ok=True)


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


tts = f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1"
failures = []
for k, v in enumerate(variants):
    ssml = ("<speak version='1.0' xml:lang='ka-GE'>"
            f"<voice name='ka-GE-{v['speaker']}Neural'><prosody rate='{v['rate']}'>{escape(v['ka'])}</prosody></voice></speak>")
    req = urllib.request.Request(tts, data=ssml.encode("utf8"), method="POST", headers={
        "Ocp-Apim-Subscription-Key": key, "X-Microsoft-OutputFormat": "riff-16khz-16bit-mono-pcm",
        "Content-Type": "application/ssml+xml", "User-Agent": "kartuli-ios-audio"})
    if k:
        time.sleep(3.2)
    try:
        with client.open(req, timeout=35) as r:
            body = r.read()
        if len(body) < 2000 or not body.startswith(b"RIFF"):
            raise ValueError("invalid clip")
        (out / f"{v['id']}.wav").write_bytes(body)
    except Exception as exc:
        status = getattr(exc, "code", 0)
        print("TTS failed", v["id"], "status", status, flush=True)
        failures.append(v["id"])
        if status in (401, 403) or len(failures) >= 3:
            raise SystemExit("Stopped text to speech")

stt = (f"https://{region}.stt.speech.microsoft.com/speech/recognition/conversation/"
       "cognitiveservices/v1?language=ka-GE&format=detailed&profanity=raw")
report = []
for v in variants:
    entry = dict(v, heard="", lexical="", confidence=None, cer=None, status="no clip")
    wav = out / f"{v['id']}.wav"
    if wav.exists():
        for attempt in (1, 2):
            time.sleep(3.5)
            req = urllib.request.Request(stt, data=wav.read_bytes(), method="POST", headers={
                "Ocp-Apim-Subscription-Key": key, "Accept": "application/json",
                "Content-Type": "audio/wav; codecs=audio/pcm; samplerate=16000"})
            try:
                with client.open(req, timeout=40) as r:
                    res = json.loads(r.read().decode("utf8"))
                best = (res.get("NBest") or [{}])[0]
                entry.update(status=res.get("RecognitionStatus", ""), heard=best.get("Display") or res.get("DisplayText", ""),
                             lexical=best.get("Lexical", ""), confidence=best.get("Confidence"))
                entry["cer"] = cer(v["ka"], entry["lexical"] or entry["heard"])
                break
            except Exception as exc:
                code = getattr(exc, "code", 0)
                entry["status"] = f"error {code}"
                print("STT", v["id"], "attempt", attempt, "status", code, flush=True)
                if attempt == 1 and code in (401, 429):
                    time.sleep(65)
                    continue
                break
    report.append(entry)
    print(v["id"], entry["status"], entry["cer"], flush=True)

json.dump({"variants": report}, open(out / "report-fix.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
