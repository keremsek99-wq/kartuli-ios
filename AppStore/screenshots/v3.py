"""Store screenshots, 1.0.8 system: one short benefit line, one big readable phone, Kvi on every frame.

Built on what store tests keep finding: most visitors see only the first three screenshots (in search results),
short benefit captions and bold graphics beat long feature lists, and a character on every screenshot helps.
No decoration: background, caption, phone, Kvi. The same layout on all six frames.

Usage: python3 AppStore/screenshots/v3.py [night|amber] [en ...] [--install]
Writes v3/<theme>/<lang>/<n>.png (1206x2622) and v3/<theme>-<lang>-search.png (how the first three look in search).
--install also copies the set into AppStore/screenshots/<lang>/, where the release specs upload from.
The store set since 1.0.8 is: python3 AppStore/screenshots/v3.py amber en tr ru it es de uk --install
"""
import importlib.util
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
spec = importlib.util.spec_from_file_location("shots", os.path.join(HERE, "generate.py"))
g = importlib.util.module_from_spec(spec)
spec.loader.exec_module(g)

W, H = 1320, 2868
THEMES = {
    # background, caption ink, highlighted line, phone outline
    "night": ("#15101A", "#F4EEF0", "#F0B23E", "#4A3D55"),
    "amber": ("#F0B23E", "#15101A", "#15101A", "#15101A"),
}
# (app screen, Kvi mood, Kvi tone, caption). The caption's second line is the highlighted one.
FRAMES = [
    ("1-read", "happy", "amber"),
    ("6-name", "wake", "amber"),
    ("2-marani", "wake", "amber"),
    ("3-cellar", "think", "amber"),
    ("4-spell", "calm", "served"),
    ("5-sentence", "happy", "served"),
]
CAPTIONS = {
    "en": [("Read Georgian", "in minute one"), ("Your name,", "in Georgian"), ("Words return", "right on time"),
           ("Say it", "before you see it"), ("Never the same", "lesson twice"), ("Read real", "sentences")],
    "tr": [("İlk dakikada", "Gürcüce oku"), ("Adın,", "Gürcüce"), ("Kelimeler döner,", "tam zamanında"),
           ("Önce söyle,", "sonra gör"), ("Hiçbir ders", "aynı değil"), ("Gerçek", "cümleleri oku")],
    "ru": [("Читайте по-грузински", "с первой минуты"), ("Ваше имя", "по-грузински"), ("Слова возвращаются", "вовремя"),
           ("Скажите,", "прежде чем увидите"), ("Ни одного", "одинакового урока"), ("Читайте", "настоящие фразы")],
    "it": [("Leggi il georgiano", "dal primo minuto"), ("Il tuo nome", "in georgiano"), ("Le parole tornano", "al momento giusto"),
           ("Dillo", "prima di vederlo"), ("Mai la stessa", "lezione due volte"), ("Leggi frasi", "vere")],
    "es": [("Lee georgiano", "desde el minuto uno"), ("Tu nombre,", "en georgiano"), ("Las palabras vuelven", "justo a tiempo"),
           ("Dilo", "antes de verlo"), ("Nunca la misma", "lección dos veces"), ("Lee frases", "reales")],
    "de": [("Georgisch lesen", "ab Minute eins"), ("Dein Name", "auf Georgisch"), ("Wörter kommen", "pünktlich zurück"),
           ("Sag es,", "bevor du es siehst"), ("Keine Lektion", "ist wie die andere"), ("Lies echte", "Sätze")],
    "uk": [("Читайте грузинською", "з першої хвилини"), ("Ваше ім'я", "грузинською"), ("Слова повертаються", "вчасно"),
           ("Скажіть,", "перш ніж побачите"), ("Жодного", "однакового уроку"), ("Читайте", "справжні речення")],
}
FONT = os.path.join(ROOT, "Kartuli", "Fonts", "SpaceGrotesk.ttf")
CYRILLIC_FONT = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"  # Space Grotesk has no Cyrillic; Chrome falls back to Inter


def caption_size(caption, largest=150, room=1170):
    """The largest size up to 150 px at which both lines fit the frame (letter-spacing -4 px as in the CSS)."""
    if any("\u0400" <= ch <= "\u04FF" for line in caption for ch in line):
        font = ImageFont.truetype(CYRILLIC_FONT, largest)
    else:
        font = ImageFont.truetype(FONT, largest)
        font.set_variation_by_name("Bold")
    widest = max(font.getlength(line) - 4 * (len(line) - 1) for line in caption)
    return min(largest, int(largest * room / widest))


def frame_html(theme, source, mood, tone, caption, size):
    bg, ink, accent, outline = THEMES[theme]
    css = g.CSS.replace("VAR", "#F0B23E").replace("ACC", accent).replace(
        "body{width:1320px;height:2868px;background:#15101A", f"body{{width:1320px;height:2868px;background:{bg}")
    first, second = caption
    body = g.S[source][4]
    return (f'<!doctype html><meta charset="utf-8"><style>{css}'
            f'.cap{{position:absolute;left:60px;right:60px;top:{170 + (150 - size)}px;text-align:center;font-weight:700;font-size:{size}px;'
            f'line-height:1.02;letter-spacing:-4px;color:{ink}}}.cap b{{color:{accent}}}'
            f'.big{{position:absolute;left:50%;top:680px;width:433px;margin-left:-216.5px;transform:scale(2.72);transform-origin:top center;'
            f'border-radius:62px;background:#0C080F;padding:20px;box-shadow:0 0 0 2px {outline},0 40px 90px rgba(0,0,0,.35)}}'
            f'</style><body><div class="cap">{first}<br><b>{second}</b></div>'
            f'<div class="big"><div class="scr"><div class="island"></div>{body}</div></div>'
            + (f'<div style="position:absolute;right:20px;top:500px;width:360px;height:360px;border-radius:50%;background:#15101A;z-index:4"></div>'
               if theme == "amber" else "")
            + f'<div style="position:absolute;right:35px;top:525px;z-index:4">{g.kvi(mood, 330, tone)}</div>'
            f'<div style="position:absolute;left:0;right:0;bottom:0;height:420px;z-index:5;'
            f'background:linear-gradient(rgba(0,0,0,0),{bg} 85%)"></div></body>')


def search_mock(frames, theme_bg, dark):
    """The App Store search result: icon, name, and the first three screenshots side by side."""
    page = (0, 0, 0) if dark else (255, 255, 255)
    text = (245, 245, 247) if dark else (20, 20, 22)
    grey = (142, 142, 147)
    scale = 3  # draw at 3x of a 390 pt wide phone
    width = 390 * scale
    shot_w = (width - 2 * 20 * scale - 2 * 8 * scale) // 3
    shot_h = int(shot_w * 2622 / 1206)
    height = (20 + 64 + 14) * scale + shot_h + 24 * scale
    img = Image.new("RGB", (width, height), page)
    icon = Image.open(os.path.join(ROOT, "Kartuli", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png")).convert("RGB")
    icon = icon.resize((64 * scale, 64 * scale), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, icon.width, icon.height), radius=15 * scale, fill=255)
    img.paste(icon, (20 * scale, 20 * scale), mask)
    draw = ImageDraw.Draw(img)
    font = os.path.join(ROOT, "Kartuli", "Fonts", "SpaceGrotesk.ttf")
    draw.text((96 * scale, 28 * scale), "Kartuli: Learn Georgian", fill=text, font=ImageFont.truetype(font, 17 * scale))
    draw.text((96 * scale, 52 * scale), "Education", fill=grey, font=ImageFont.truetype(font, 14 * scale))
    draw.rounded_rectangle((width - 20 * scale - 74 * scale, 36 * scale, width - 20 * scale, 66 * scale), radius=15 * scale,
                           fill=(44, 44, 46) if dark else (238, 238, 240))
    draw.text((width - 20 * scale - 52 * scale, 41 * scale), "Get", fill=(10, 132, 255), font=ImageFont.truetype(font, 15 * scale))
    for n, frame in enumerate(frames[:3]):
        shot = frame.resize((shot_w, shot_h), Image.LANCZOS)
        m = Image.new("L", shot.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, shot_w, shot_h), radius=10 * scale, fill=255)
        img.paste(shot, (20 * scale + n * (shot_w + 8 * scale), (20 + 64 + 14) * scale), m)
    return img


def render(theme, lang):
    out = os.path.join(HERE, "v3", theme, lang)
    os.makedirs(out, exist_ok=True)
    words = g.words_for(lang)
    words["NAMETILES"] = g.tiles(words["glyphs"], 62, "raised").replace("--i,#15101A", "--i")
    frames = []
    size = min(caption_size(c) for c in CAPTIONS[lang])  # one size for the whole set
    with tempfile.TemporaryDirectory() as tmp:
        for n, ((source, mood, tone), caption) in enumerate(zip(FRAMES, CAPTIONS[lang]), start=1):
            html = frame_html(theme, source, mood, tone, caption, size)
            for key, value in words.items():
                html = html.replace(f"@@{key}@@", value)
            assert "@@" not in html
            page, shot = os.path.join(tmp, f"{n}.html"), os.path.join(tmp, f"{n}.png")
            open(page, "w", encoding="utf-8").write(html)
            subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                            "--force-device-scale-factor=1", f"--window-size={W},{H}", f"--screenshot={shot}",
                            f"file://{page}"], capture_output=True, check=True)
            frame = Image.open(shot).convert("RGB").resize((1206, 2622), Image.LANCZOS)
            frame.save(os.path.join(out, f"{n}.png"))
            frames.append(frame)
    light = search_mock(frames, THEMES[theme][0], dark=False)
    dark = search_mock(frames, THEMES[theme][0], dark=True)
    both = Image.new("RGB", (light.width * 2 + 40, light.height), (90, 90, 96))
    both.paste(light, (0, 0))
    both.paste(dark, (light.width + 40, 0))
    both.save(os.path.join(HERE, "v3", f"{theme}-{lang}-search.png"))
    pw, gap = 480, 36
    ph = int(pw * 2622 / 1206)
    strip = Image.new("RGB", (6 * pw + 5 * gap, ph), (32, 28, 36))
    for i, frame in enumerate(frames):
        strip.paste(frame.resize((pw, ph), Image.LANCZOS), (i * (pw + gap), 0))
    strip.save(os.path.join(HERE, "v3", f"{theme}-{lang}-strip.png"))
    if "--install" in sys.argv:
        names = ["1-read", "2-name", "3-marani", "4-cellar", "5-spell", "6-sentence"]
        for frame, name in zip(frames, names):
            frame.save(os.path.join(HERE, lang, f"{name}.png"))
    print(theme, lang)


if __name__ == "__main__":
    args = sys.argv[1:]
    themes = [a for a in args if a in THEMES] or list(THEMES)
    langs = [a for a in args if a in CAPTIONS] or ["en"]
    for theme in themes:
        for lang in langs:
            render(theme, lang)
