"""Store screenshots, search-card draft (v5): the 1.0.9 system (v4) with a new first three frames, the ones App Store
search shows. release-1.1.3.json points en-US and en-GB here; nothing is uploaded until that release is run.

What changes against v4 (reasons in AppStore/search-card-draft.md):
1. "Read Georgian in one minute." keeps its message; the მამა card is twice as large and the three small fact pills go
   (unreadable at search size, and "7 languages" read as seven languages to learn).
2. New: "Then follow a conversation." The restaurant conversation from the app (1.1), with two of its lines stepping
   out of the phone. It answers the question an alphabet search leaves open: does it go past the letters?
3. "Write your name in Georgian." moves from 2nd to 3rd and shows the name card (1.1.3), large enough to read in search.
"One lesson, one walnut." leaves the first three and closes the set before the payment frame. Two backgrounds change
so that no two neighbours match (its Home capture leaves out the January card, so the set does not date): the street-sign frame (sky in v4, now frame 2's colour) and the payment frame.

Every Georgian line and translation is the app's own (Conversations.swift, lessons, CI screenshots). No ratings,
download counts, rankings or prices appear anywhere.

Usage: python3 AppStore/screenshots/v5.py <shots folder> [en]
Writes v5/<lang>/1.png ... 8.png (1206x2622), v5/<lang>-strip.png, v5/<lang>-search.png (light and dark) and
v5/<lang>-before-after.png (v4 against v5 in the search result, light).
"""
import importlib.util
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("v4", os.path.join(HERE, "v4.py"))
v4 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(v4)

INK, PAPER, AMBER, WINE, SKY = v4.INK, v4.PAPER, "#F0B23E", "#8E2741", "#62B0FF"

# (app screen, background, headline ink, highlighted line colour, v4 frame whose object steps out, or None for new)
FRAMES = [
    ("firstwin", AMBER, INK, WINE, None),
    ("conversation", SKY, INK, WINE, None),
    ("namecard", WINE, PAPER, AMBER, None),
    ("cellar", "#C9A27A", INK, WINE, 4),
    ("signs", "#E8DCCB", INK, WINE, 5),
    ("sayit", "#4CC38A", INK, INK, 6),
    ("home", v4.NIGHT, PAPER, AMBER, 3),
    ("paywall", "#2C2334", PAPER, AMBER, 7),
]
HEADLINES = {
    "en": [("Read Georgian", "in one minute."), ("Then follow a", "conversation."), ("Write your name", "in Georgian."),
           ("Words come back", "before you forget."), ("Read the signs", "on every street."), ("Say it today:", v4.HELLO),
           ("One lesson,", "one walnut."), ("One payment.", "No subscription.")],
}
# Two lines of "At the restaurant" (Conversations.swift, lines 9 and 10) and the roles the app gives them.
DIALOGUE = {"en": (("Waitress", "რას ინებებთ?", "What would you like?"),
                   ("You", "ხუთი ხინკალი გვინდა.", "We'd like five khinkali."))}
# The search result: name unchanged, subtitle as drafted (option A in search-card-draft.md).
LISTING = {"en": ("Kvi: Learn Georgian Alphabet", "Letters, words, conversations")}


def first_frame(lang):
    """მამა = father, large enough to read in the search result. The phone sits lower: its words list repeats the win."""
    tiles = "".join(f'<span class="ge" style="display:inline-flex;width:206px;height:236px;margin-right:22px;border-radius:56px;'
                    f'background:{INK};color:{AMBER};align-items:center;justify-content:center;font-size:138px;'
                    f'box-shadow:0 18px 0 #5E1428">{c}</span>' for c in "მამა")
    card = (f'<div style="white-space:nowrap;width:max-content;background:{PAPER};border-radius:80px;padding:52px 34px 46px 56px;'
            f'box-shadow:0 60px 110px rgba(21,16,26,.35)">{tiles}<div style="margin-top:30px;font-size:92px;font-weight:700;'
            f'color:{INK};letter-spacing:-2px">= {v4.FATHER[lang]}</div></div>')
    return v4.sticker(card, 96, 520, -4), 1230


def bubble(role, georgian, english, dark, align, size):
    bg, fg, sub, label = ((INK, AMBER, "#B9ADBD", "#8C7A98") if dark else (AMBER, INK, "#5E1428", "#7A4E0A"))
    corner = "80px 80px 80px 22px" if align == "left" else "80px 80px 22px 80px"
    return (f'<div style="background:{bg};border-radius:{corner};padding:34px 54px 40px;white-space:nowrap;width:max-content;'
            f'box-shadow:0 44px 90px rgba(21,16,26,.32)"><div style="font-size:40px;font-weight:700;color:{label};'
            f'letter-spacing:1px;text-transform:uppercase">{role}</div><div class="ge" style="font-size:{size}px;color:{fg};'
            f'line-height:1.25;margin-top:4px">{georgian}</div><div style="font-size:52px;font-weight:700;color:{sub};'
            f'margin-top:2px">{english}</div></div>')


def second_frame(lang):
    """Two lines of the restaurant conversation in front of the conversation screen."""
    (r1, g1, e1), (r2, g2, e2) = DIALOGUE[lang]
    return (v4.sticker(bubble(r1, g1, e1, True, "left", 92), 70, 520, -3)
            + v4.sticker(bubble(r2, g2, e2, False, "right", 76), 96, 905, 2)), 1330


def third_frame(lang):
    """The name card itself: the written name is the picture, so nothing competes with it. Kvi looks over the edge."""
    return v4.sticker(v4.jar(250, "happy", "#F0B23E", "#B07A14", PAPER), 1030, 470, 10), 640


def frame_html(n, lang, shot, size):
    screen, bg, ink, accent, old = FRAMES[n - 1]
    first, second = HEADLINES[lang][n - 1]
    if old is None:
        things, top = {1: first_frame, 2: second_frame, 3: third_frame}[n](lang)
    else:
        things, top = v4.extras(old, lang)
    return (f'<!doctype html><meta charset="utf-8"><style>{v4.CSS}</style><body style="background:{bg}">'
            f'<div class="cap" style="font-size:{size}px;color:{ink}">{first}<br><span style="color:{accent}">{second}</span></div>'
            f'<div class="phone" style="top:{top}px"><img src="file://{shot}"></div>{things}</body>')


def render(shots, lang):
    out = os.path.join(HERE, "v5", lang)
    os.makedirs(out, exist_ok=True)
    size = v4.headline_size([line for pair in HEADLINES[lang] for line in pair])
    frames = []
    with tempfile.TemporaryDirectory() as tmp:
        for n, (screen, *_rest) in enumerate(FRAMES, start=1):
            shot = os.path.abspath(os.path.join(shots, f"{lang}-{screen}.png"))
            assert os.path.exists(shot), shot
            page, png = os.path.join(tmp, f"{n}.html"), os.path.join(tmp, f"{n}.png")
            open(page, "w", encoding="utf-8").write(frame_html(n, lang, shot, size))
            subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                            "--allow-file-access-from-files", "--force-device-scale-factor=1", f"--window-size={v4.W},{v4.H}",
                            f"--screenshot={png}", f"file://{page}"], capture_output=True, check=True)
            frame = Image.open(png).convert("RGB").resize((1206, 2622), Image.LANCZOS)
            frame.save(os.path.join(out, f"{n}.png"))
            frames.append(frame)
    pw, gap = 420, 30
    ph = int(pw * 2622 / 1206)
    strip = Image.new("RGB", (len(frames) * pw + (len(frames) - 1) * gap, ph), (60, 56, 64))
    for i, frame in enumerate(frames):
        strip.paste(frame.resize((pw, ph), Image.LANCZOS), (i * (pw + gap), 0))
    strip.save(os.path.join(HERE, "v5", f"{lang}-strip.png"))

    old_listing = v4.LISTING[lang]
    v4.LISTING[lang] = LISTING[lang]
    light, dark = v4.search_mock(frames, lang, False), v4.search_mock(frames, lang, True)
    v4.LISTING[lang] = old_listing
    both = Image.new("RGB", (light.width * 2 + 40, light.height), (90, 90, 96))
    both.paste(light, (0, 0))
    both.paste(dark, (light.width + 40, 0))
    both.save(os.path.join(HERE, "v5", f"{lang}-search.png"))

    # Before and after, as the search result shows them: the live v4 frames and listing against this draft.
    before_frames = [Image.open(os.path.join(HERE, "v4", lang, f"{n}.png")).convert("RGB") for n in (1, 2, 3)]
    before = v4.search_mock(before_frames, lang, False)
    label_h = 120
    sheet = Image.new("RGB", (before.width * 2 + 60, before.height + label_h), (255, 255, 255))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(v4.LATIN, 54)
    font.set_variation_by_name("Bold")
    draw.text((60, 36), "Live (1.0.9 to 1.1.1)", fill=(110, 110, 115), font=font)
    draw.text((before.width + 120, 36), "Draft", fill=(110, 110, 115), font=font)
    sheet.paste(before, (0, label_h))
    sheet.paste(light, (before.width + 60, label_h))
    draw.line((before.width + 30, label_h, before.width + 30, sheet.height), fill=(220, 220, 224), width=4)
    sheet.save(os.path.join(HERE, "v5", f"{lang}-before-after.png"))
    print(lang, "headline", size, "px")


if __name__ == "__main__":
    shots_dir = sys.argv[1]
    for language in sys.argv[2:] or ["en"]:
        render(shots_dir, language)
