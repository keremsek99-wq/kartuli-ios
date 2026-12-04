#!/usr/bin/env python3
"""Find recordings by native Georgian speakers for every letter, word and sentence in the course.

Searches Wikimedia Commons for Lingua Libre recordings (files named "LL-Q8108 (kat)-<speaker>-<text>.wav")
and Wiktionary-style recordings ("Ka-<text>.ogg"), downloads every match, converts it to a trimmed,
loudness-matched MP3 in native/, and writes native-report.md and native-report.json with the speaker,
licence and source page of each file. All of these recordings are under free licences that require
attribution; the JSON keeps what the credits screen needs.

Runs on GitHub Actions (the workspace cannot reach Commons).
"""
import json
import os
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = [
    os.path.join(ROOT, "KartuliKit", "Sources", "KartuliKit", name)
    for name in ("Curriculum.swift", "Phrasebook.swift")
]
OUT = os.path.join(ROOT, "native")
API = "https://commons.wikimedia.org/w/api.php"
UA = "KartuliAudioFinder/1.1 (https://github.com/keremsek99-wq/kartuli-ios/issues) python-urllib"
VOWELS = set("აეიოუ")

# The traditional letter names, which native speakers record when they read the alphabet aloud.
LETTER_NAMES = {
    "ა": "ანი", "ბ": "ბანი", "გ": "განი", "დ": "დონი", "ე": "ენი", "ვ": "ვინი", "ზ": "ზენი",
    "თ": "თანი", "ი": "ინი", "კ": "კანი", "ლ": "ლასი", "მ": "მანი", "ნ": "ნარი", "ო": "ონი",
    "პ": "პარი", "ჟ": "ჟანი", "რ": "რაე", "ს": "სანი", "ტ": "ტარი", "უ": "უნი", "ფ": "ფარი",
    "ქ": "ქანი", "ღ": "ღანი", "ყ": "ყარი", "შ": "შინი", "ჩ": "ჩინი", "ც": "ცანი", "ძ": "ძილი",
    "წ": "წილი", "ჭ": "ჭარი", "ხ": "ხანი", "ჯ": "ჯანი", "ჰ": "ჰაე",
}


def texts():
    source = ""
    for path in SOURCES:
        with open(path, encoding="utf-8") as handle:
            source += handle.read()
    ordered = []
    for item in re.findall(r'(?:Letter|Word|Phrase)\(\s*"([^"]+)"', source):
        if item not in ordered:
            ordered.append(item)
    return ordered


def norm(text):
    text = text.replace("_", " ")
    text = re.sub(r"[?!.,;:«»\"'’]", "", text)
    return re.sub(r"\s+", " ", text).strip()


def api(params):
    params = dict(params, format="json", formatversion="2")
    url = API + "?" + urllib.parse.urlencode(params)
    for attempt in range(5):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(request, timeout=60) as response:
                return json.load(response)
        except Exception as error:  # network hiccup or rate limit
            print("retry", attempt, error, file=sys.stderr)
            time.sleep(3 * (attempt + 1))
    raise SystemExit("Commons API unreachable")


def all_files(prefix):
    names = []
    params = {"action": "query", "list": "allimages", "aiprefix": prefix, "ailimit": "500"}
    while True:
        data = api(params)
        names += [item["name"] for item in data.get("query", {}).get("allimages", [])]
        cont = data.get("continue")
        if not cont:
            return names
        params.update(cont)


def first_georgian(text):
    for index, ch in enumerate(text):
        if "ა" <= ch <= "ჿ":
            return index
    return -1


def index_files():
    """Map normalized Georgian text to the Commons files that say it."""
    found = {}
    for name in all_files("LL-Q8108_(kat)-"):
        rest = name[len("LL-Q8108_(kat)-"):]
        stem = os.path.splitext(rest)[0]
        cut = first_georgian(stem)
        if cut <= 0:
            continue
        speaker = stem[:cut].rstrip("-_")
        found.setdefault(norm(stem[cut:]), []).append({"file": name, "speaker": speaker, "source": "Lingua Libre"})
    for name in all_files("Ka-"):
        stem = os.path.splitext(name[3:])[0]
        if first_georgian(stem) != 0:
            continue
        found.setdefault(norm(stem), []).append({"file": name, "speaker": "Wiktionary", "source": "Commons"})
    return found


def details(files):
    info = {}
    for start in range(0, len(files), 40):
        batch = files[start:start + 40]
        data = api({
            "action": "query", "prop": "imageinfo", "iiprop": "url|extmetadata",
            "titles": "|".join("File:" + name for name in batch),
        })
        for page in data.get("query", {}).get("pages", []):
            ii = (page.get("imageinfo") or [{}])[0]
            meta = ii.get("extmetadata", {})
            clean = lambda key: re.sub(r"<[^>]+>", "", meta.get(key, {}).get("value", "")).strip()
            info[page["title"][5:].replace(" ", "_")] = {
                "url": ii.get("url"),
                "page": ii.get("descriptionurl"),
                "license": clean("LicenseShortName"),
                "artist": clean("Artist"),
            }
    return info


def download(url, path):
    """Fetch one file politely: Wikimedia answers 429 when asked too fast, so wait and retry."""
    for attempt in range(6):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(request, timeout=120) as response, open(path, "wb") as handle:
                handle.write(response.read())
            return True
        except urllib.error.HTTPError as error:
            wait = int(error.headers.get("Retry-After") or 0) or 10 * (attempt + 1)
            print("download", error.code, "waiting", wait, file=sys.stderr)
            time.sleep(min(wait, 90))
        except Exception as error:
            print("download", error, file=sys.stderr)
            time.sleep(5)
    return False


def convert(src, dst):
    # Mono, trimmed at both ends, loudness matched so every clip plays at the same level.
    filters = (
        "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,"
        "areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.12,areverse,"
        "loudnorm=I=-18:TP=-2:LRA=11"
    )
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-af", filters, "-ac", "1", "-ar", "44100", "-b:a", "96k", dst],
        check=True,
    )


def code(text):
    return "-".join(format(ord(ch), "x") for ch in text)


def main():
    os.makedirs(OUT, exist_ok=True)
    index = index_files()
    print("indexed", sum(len(v) for v in index.values()), "recordings of", len(index), "texts")

    wanted = []
    for text in texts():
        keys = [norm(text)]
        if len(text) == 1:
            if text not in VOWELS:
                keys.append(text + "ა")
            if text in LETTER_NAMES:
                keys.append(LETTER_NAMES[text])
        wanted.append((text, keys))

    matches = {}
    for text, keys in wanted:
        for key in keys:
            for hit in index.get(key, []):
                matches.setdefault(text, []).append(dict(hit, says=key))

    meta = details(sorted({hit["file"] for hits in matches.values() for hit in hits}))
    tmp = os.path.join(OUT, "_raw")
    os.makedirs(tmp, exist_ok=True)
    for text, hits in matches.items():
        for hit in hits:
            hit.update(meta.get(hit["file"], {}))
            if not hit.get("url"):
                continue
            raw = os.path.join(tmp, re.sub(r"[^A-Za-z0-9._-]", "_", hit["file"]))
            if not download(hit["url"], raw):
                hit["error"] = "download failed"
                continue
            speaker = re.sub(r"[^A-Za-z0-9]", "", hit["speaker"]) or "unknown"
            mp3 = "native_%s_%s.mp3" % (speaker.lower(), code(hit["says"]))
            convert(raw, os.path.join(OUT, mp3))
            hit["clip"] = mp3
            time.sleep(2)
    subprocess.run(["rm", "-rf", tmp])

    speakers = {}
    for hits in matches.values():
        for hit in hits:
            speakers[hit["speaker"]] = speakers.get(hit["speaker"], 0) + 1

    letters = [t for t, _ in wanted if len(t) == 1]
    others = [t for t, _ in wanted if len(t) > 1]
    lines = [
        "# Native recordings found on Wikimedia Commons",
        "",
        "- letters with a recording (syllable, letter name or the letter): %d of %d" % (sum(1 for t in letters if t in matches), len(letters)),
        "- words and sentences with a recording: %d of %d" % (sum(1 for t in others if t in matches), len(others)),
        "- recordings downloaded: %d" % sum(1 for hits in matches.values() for h in hits if h.get("clip")),
        "",
        "## Speakers",
        "",
    ]
    lines += ["- %s: %d" % (name, count) for name, count in sorted(speakers.items(), key=lambda kv: -kv[1])]
    lines += ["", "## By item", "", "| item | found | says | speakers |", "|---|---|---|---|"]
    for text, _ in wanted:
        hits = matches.get(text, [])
        lines.append("| %s | %d | %s | %s |" % (
            text, len(hits), ", ".join(sorted({h["says"] for h in hits})), ", ".join(sorted({h["speaker"] for h in hits}))))
    with open(os.path.join(ROOT, "native-report.md"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    with open(os.path.join(ROOT, "native-report.json"), "w", encoding="utf-8") as handle:
        json.dump(matches, handle, ensure_ascii=False, indent=1)
    print("\n".join(lines[:8]))


if __name__ == "__main__":
    main()
