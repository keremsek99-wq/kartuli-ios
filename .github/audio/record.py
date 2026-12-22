"""Records the lines of kvi-dialogues-v7.json with Azure text-to-speech into out/clips/NN.mp3.

Spending guard: one request per line, never retried; stops on 401/403 or after 3 failures.
"""
import json
import os
import re
import time
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

spec = json.load(open(os.environ.get("SPEC", ".github/audio/kvi-dialogues-v7.json"), encoding="utf-8"))
lines, rates = spec["lines"], spec["rate"]
if len(lines) != spec.get("count", 96):
    raise SystemExit("Unexpected batch")
key = os.environ["SPEECH_KEY"]
region = os.environ["SPEECH_REGION"].strip()
if not key or not re.fullmatch("[a-z0-9-]+", region):
    raise SystemExit("Speech configuration unavailable")


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


client = urllib.request.build_opener(NoRedirect())
clips = Path("out/clips")
clips.mkdir(parents=True, exist_ok=True)
endpoint = f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1"
failures = []
for k, line in enumerate(lines):
    ssml = ("<speak version='1.0' xml:lang='ka-GE'>"
            f"<voice name='ka-GE-{line['speaker']}Neural'><prosody rate='{rates[line['speaker']]}'>"
            f"{escape(line['ka'])}</prosody></voice></speak>")
    req = urllib.request.Request(endpoint, data=ssml.encode("utf8"), method="POST", headers={
        "Ocp-Apim-Subscription-Key": key, "X-Microsoft-OutputFormat": "audio-24khz-48kbitrate-mono-mp3",
        "Content-Type": "application/ssml+xml", "User-Agent": "kartuli-ios-audio"})
    if k:
        time.sleep(3.2)  # stays under a twenty-per-minute quota
    try:
        with client.open(req, timeout=35) as r:
            body = r.read()
        if len(body) < 1000 or not (body.startswith(b"ID3") or body[0] == 255):
            raise ValueError("invalid clip")
        (clips / f"{line['n']:02d}.mp3").write_bytes(body)
    except Exception as exc:
        status = getattr(exc, "code", 0)
        print("TTS failed line", line["n"], "status", status, flush=True)
        failures.append(line["n"])
        if status in (401, 403) or len(failures) >= 3:
            raise SystemExit("Stopped text to speech")
    if line["n"] % 16 == 0:
        print("Recorded", line["n"], flush=True)
print("Clips", len(list(clips.glob("*.mp3"))), "failed", failures, flush=True)
