"""Images for the In-App Event "33 Letters in January": the event card (1920x1080) and the event details
page (1080x1920). Kvi, happy, with the 33 Georgian letters flying out of the jar. No words: the App Store lays
the event name and description over the lower part, so that part stays quiet.

Usage: python3 AppStore/event/generate.py   (writes card.png and details.png next to this file)
"""
import importlib.util
import math
import os
import random
import subprocess
import tempfile

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("shots", os.path.join(HERE, "..", "screenshots", "generate.py"))
shots = importlib.util.module_from_spec(spec)
spec.loader.exec_module(shots)

ALPHABET = "ა ბ გ დ ე ვ ზ თ ი კ ლ მ ნ ო პ ჟ რ ს ტ უ ფ ქ ღ ყ შ ჩ ც ძ წ ჭ ხ ჯ ჰ".split()
COLOURS = ["amber", "vine", "sky", "violet", "pom"]


def tile(glyph, x, y, size, turn, colour, fade):
    return (f'<div class="tile p3 {colour}" style="position:absolute;left:{x - size / 2:.0f}px;top:{y - size / 2:.0f}px;'
            f'width:{size:.0f}px;height:{size:.0f}px;font-size:{size * 0.62:.0f}px;border-radius:{size * 0.28:.0f}px;'
            f'box-shadow:0 {size * 0.08:.0f}px 0 var(--e);transform:rotate({turn:.1f}deg);opacity:{fade:.2f}">{glyph}</div>')


def spread(items, jar_x, jar_y, keep_out, width, height, floor):
    """Pushes tiles apart, and out of Kvi's circle, until none overlap; keeps them on the image above the floor."""
    for _ in range(4000):
        moved = False
        for i, a in enumerate(items):
            for b in items[i + 1:]:
                dx, dy = b["x"] - a["x"], b["y"] - a["y"]
                gap = (a["size"] + b["size"]) / 2 * 1.32
                dist = math.hypot(dx, dy) or 0.01
                if dist < gap - 1:
                    push = (gap - dist) / 2
                    a["x"] -= dx / dist * push; a["y"] -= dy / dist * push
                    b["x"] += dx / dist * push; b["y"] += dy / dist * push
                    moved = True
            dx, dy = a["x"] - jar_x, a["y"] - jar_y
            dist = math.hypot(dx, dy) or 0.01
            need = keep_out + a["size"] * 0.75
            if dist < need - 1:
                a["x"] = jar_x + dx / dist * need; a["y"] = jar_y + dy / dist * need
                moved = True
            half = a["size"] * 0.75
            a["x"] = min(max(a["x"], half + 12), width - half - 12)
            a["y"] = min(max(a["y"], half + 12), floor - half)
        if not moved:
            return
    raise SystemExit("tiles still overlap")


def scene(width, height, jar_x, jar_y, jar_size, rings, floor):
    """Kvi at (jar_x, jar_y); the letters on loose ellipses around it, bigger and brighter near the jar."""
    rng = random.Random(33)
    letters = list(ALPHABET)
    rng.shuffle(letters)
    items, index = [], 0
    for count, rx, ry, size, fade, start in rings:
        for n in range(count):
            angle = start + 2 * math.pi * n / count + rng.uniform(-0.12, 0.12)
            items.append(dict(
                x=jar_x + rx * math.cos(angle) * rng.uniform(0.92, 1.08),
                y=jar_y + ry * math.sin(angle) * rng.uniform(0.9, 1.1),
                size=size * rng.uniform(0.85, 1.15), turn=rng.uniform(-18, 18),
                colour=COLOURS[index % len(COLOURS)], fade=fade * rng.uniform(0.8, 1.0), glyph=letters[index]))
            index += 1
    assert index == 33, index
    spread(items, jar_x, jar_y, jar_size * 0.5, width, height, floor)
    parts = [tile(t["glyph"], t["x"], t["y"], t["size"], t["turn"], t["colour"], t["fade"]) for t in items]
    glow = (f'<div style="position:absolute;left:{jar_x - jar_size * 1.3:.0f}px;top:{jar_y - jar_size * 1.3:.0f}px;'
            f'width:{jar_size * 2.6:.0f}px;height:{jar_size * 2.6:.0f}px;border-radius:50%;'
            f'background:radial-gradient(closest-side,rgba(240,178,62,.34),rgba(21,16,26,0) 72%)"></div>')
    jar = (f'<div style="position:absolute;left:{jar_x - jar_size / 2:.0f}px;top:{jar_y - jar_size / 2:.0f}px">'
           f'{shots.kvi("happy", jar_size)}</div>')
    shade = ('<div style="position:absolute;left:0;right:0;bottom:0;height:38%;'
             'background:linear-gradient(rgba(21,16,26,0),rgba(21,16,26,.85))"></div>')
    css = shots.CSS.replace("width:1320px;height:2868px", f"width:{width}px;height:{height}px")
    return (f'<!doctype html><meta charset="utf-8"><style>{css}</style><body>{glow}'
            + "".join(parts) + jar + shade + "</body>")


def render(html, width, height, path):
    with tempfile.TemporaryDirectory() as tmp:
        page, shot = os.path.join(tmp, "page.html"), os.path.join(tmp, "shot.png")
        with open(page, "w", encoding="utf-8") as handle:
            handle.write(html)
        subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                        "--force-device-scale-factor=1", f"--window-size={width},{height}", f"--screenshot={shot}",
                        f"file://{page}"], capture_output=True, check=True)
        Image.open(shot).convert("RGB").save(path)
        print(path)


if __name__ == "__main__":
    # Card: the App Store writes the event name over the bottom, so Kvi and the letters sit in the upper part.
    render(scene(1920, 1080, 960, 400, 430, [
        (11, 400, 250, 108, 1.0, -math.pi / 2),
        (22, 760, 360, 84, 0.7, -math.pi / 2 + 0.15),
    ], floor=820), 1920, 1080, os.path.join(HERE, "card.png"))
    # Details page: tall; the name and description go over the lower third.
    render(scene(1080, 1920, 540, 740, 460, [
        (11, 360, 400, 112, 1.0, -math.pi / 2),
        (22, 480, 690, 88, 0.7, -math.pi / 2 + 0.15),
    ], floor=1480), 1080, 1920, os.path.join(HERE, "details.png"))
