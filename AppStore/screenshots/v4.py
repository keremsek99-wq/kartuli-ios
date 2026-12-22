"""Store screenshots, 1.0.9 system (Kvi): a bold colour per frame, a two-line headline, a big phone showing the
real app, and one object that steps out of the phone (letter tiles, a walnut string, Kvi, a street sign).

The phones show the CI simulator screenshots of the app itself (the shots/latest branch), so every word on
them is the app's own text in that language. No ratings, download counts or prices appear anywhere.

Usage: python3 AppStore/screenshots/v4.py <shots folder> [en tr ru it es de uk]
Writes v4/<lang>/1.png ... 7.png (1206x2622, rendered at 1320x2868), v4/<lang>-strip.png and
v4/<lang>-search.png (the first three frames as App Store search shows them).
"""
import importlib.util
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
_spec = importlib.util.spec_from_file_location("shots", os.path.join(HERE, "generate.py"))
g = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(g)

W, H = 1320, 2868
FONTS = os.path.join(ROOT, "Kartuli", "Fonts")
LATIN = os.path.join(FONTS, "SpaceGrotesk.ttf")
GEORGIAN = os.path.join(FONTS, "NotoSerifGeorgian.ttf")
CYRILLIC = "/usr/share/fonts/opentype/inter/Inter-Bold.otf"  # Space Grotesk has no Cyrillic; Chrome falls back to Inter
INK, PAPER, NIGHT = "#15101A", "#F4EEF0", "#15101A"

# (app screen, background, headline ink, highlighted line colour)
FRAMES = [
    ("firstwin", "#F0B23E", INK, "#8E2741"),
    ("name", "#8E2741", PAPER, "#F0B23E"),
    ("home", NIGHT, PAPER, "#F0B23E"),
    ("cellar", "#C9A27A", INK, "#8E2741"),
    ("signs", "#62B0FF", INK, "#8E2741"),
    ("sayit", "#4CC38A", INK, INK),
    ("paywall", NIGHT, PAPER, "#F0B23E"),
]
HELLO = '<span class="ge">გამარჯობა!</span>'
HEADLINES = {
    "en": [("Read Georgian", "in one minute."), ("Write your name", "in Georgian."), ("One lesson,", "one walnut."),
           ("Words come back", "before you forget."), ("Read the signs", "on every street."), ("Say it today:", HELLO),
           ("One payment.", "No subscription.")],
    "tr": [("Bir dakikada", "Gürcüce oku."), ("Adını", "Gürcüce yaz."), ("Bir ders,", "bir ceviz."),
           ("Kelimeler", "unutmadan döner."), ("Sokaktaki", "tabelaları oku."), ("Bugün söyle:", HELLO),
           ("Tek ödeme.", "Abonelik yok.")],
    "ru": [("Читай по-грузински", "с первой минуты."), ("Напиши своё имя", "по-грузински."), ("Один урок —", "один орех."),
           ("Слова вернутся,", "пока не забыл."), ("Читай вывески", "на каждой улице."), ("Скажи сегодня:", HELLO),
           ("Один платёж.", "Без подписки.")],
    "it": [("Leggi il georgiano", "in un minuto."), ("Scrivi il tuo nome", "in georgiano."), ("Una lezione,", "una noce."),
           ("Le parole tornano", "prima di scordarle."), ("Leggi le insegne", "in ogni strada."), ("Dillo oggi:", HELLO),
           ("Un pagamento.", "Nessun abbonamento.")],
    "es": [("Lee georgiano", "en un minuto."), ("Escribe tu nombre", "en georgiano."), ("Una lección,", "una nuez."),
           ("Las palabras vuelven", "antes de olvidarlas."), ("Lee los letreros", "de cada calle."), ("Dilo hoy:", HELLO),
           ("Un solo pago.", "Sin suscripción.")],
    "de": [("Georgisch lesen", "in einer Minute."), ("Schreib deinen Namen", "auf Georgisch."), ("Eine Lektion,", "eine Walnuss."),
           ("Wörter kommen zurück,", "bevor du sie vergisst."), ("Lies die Schilder", "auf jeder Straße."), ("Sag es heute:", HELLO),
           ("Einmal zahlen.", "Kein Abo.")],
    "uk": [("Читай грузинською", "з першої хвилини."), ("Напиши своє ім'я", "грузинською."), ("Один урок —", "один горіх."),
           ("Слова повертаються,", "поки не забув."), ("Читай вивіски", "на кожній вулиці."), ("Скажи сьогодні:", HELLO),
           ("Один платіж.", "Без підписки.")],
}
# მამა in each language, as the app's own first lesson translates it.
FATHER = {"en": "father", "tr": "baba", "ru": "папа", "it": "papà", "es": "papá", "de": "Vater", "uk": "тато"}
CHEERS = {"en": "cheers", "tr": "şerefe", "ru": "за здоровье", "it": "salute", "es": "salud", "de": "prost", "uk": "будьмо"}
FACTS = {"en": ("33 letters", "22 lessons", "7 languages"), "tr": ("33 harf", "22 ders", "7 dil"),
         "ru": ("33 буквы", "22 урока", "7 языков"), "it": ("33 lettere", "22 lezioni", "7 lingue"),
         "es": ("33 letras", "22 lecciones", "7 idiomas"), "de": ("33 Buchstaben", "22 Lektionen", "7 Sprachen"),
         "uk": ("33 літери", "22 уроки", "7 мов")}
# The name each language's CI screenshots type, in the Georgian letters the app spells it with.
NAME_GLYPHS = {"en": "ნინო", "tr": "აიშე", "ru": "ირინა", "it": "ჯულია", "es": "ხოსე", "de": "შტეფან", "uk": "ოლჰა"}
# App Store search shows the name and the subtitle (release-1.0.9.json).
LISTING = {"en": ("Kvi: Learn Georgian Alphabet", "Read & speak in 4-min lessons"),
           "tr": ("Kvi: Gürcüce ve Gürcü Alfabesi", "4 dakikalık derslerle öğren"),
           "ru": ("Kvi: Грузинский язык и алфавит", "Учим читать за 4 минуты"),
           "it": ("Kvi: Georgiano e alfabeto", "Impara a leggere in 4 minuti"),
           "es": ("Kvi: Georgiano y su alfabeto", "Aprende a leer en 4 minutos"),
           "de": ("Kvi: Georgisch & Alphabet", "In 4 Minuten lesen lernen"),
           "uk": ("Kvi: Грузинська мова, алфавіт", "Уроки по 4 хвилини на день")}

CSS = f"""
@font-face{{font-family:G;src:url('file://{GEORGIAN}');font-weight:100 900}}
@font-face{{font-family:S;src:url('file://{LATIN}');font-weight:300 700}}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:{W}px;height:{H}px;overflow:hidden;position:relative;font-family:S,Inter,sans-serif}}
.ge{{font-family:G;font-weight:700;letter-spacing:0}}
.cap{{position:absolute;left:84px;right:60px;top:150px;font-weight:700;line-height:1.02;letter-spacing:-4px}}
.phone{{position:absolute;left:206px;width:908px;border-radius:124px;background:#0C080F;padding:24px;
  box-shadow:0 0 0 5px #4A3D55,0 60px 120px rgba(21,16,26,.38)}}
.phone img{{display:block;width:860px;border-radius:100px}}
.st{{position:absolute;z-index:3;width:max-content}}
.pill{{display:inline-block;padding:22px 34px;border-radius:999px;background:{INK};color:{PAPER};font-size:40px;font-weight:700;margin-right:18px}}
"""


def font_for(text):
    if any("Ⴀ" <= ch <= "ჿ" for ch in text):
        return ImageFont.truetype(GEORGIAN, 100), 0
    if any("Ѐ" <= ch <= "ӿ" for ch in text):
        return ImageFont.truetype(CYRILLIC, 100), 4
    font = ImageFont.truetype(LATIN, 100)
    font.set_variation_by_name("Bold")
    return font, 4


def headline_size(lines, largest=150, room=1150):
    """The largest size up to 150 px at which every line fits (letter-spacing -4 px, not on Georgian)."""
    widest = 0.0
    for line in lines:
        plain = line.replace(HELLO, "გამარჯობა!")
        font, spacing = font_for(plain)
        widest = max(widest, font.getlength(plain) - spacing * (len(plain) - 1))
    return min(largest, int(100 * room / widest))


def walnut(width, kind="dipped"):
    fill, groove = {"dipped": ("#8E2741", "#5E1428"), "raw": ("#C9A27A", "#8A6A48")}[kind]
    shine = '<ellipse cx="10" cy="7" rx="3.5" ry="2" fill="#FFFFFF" fill-opacity=".3"/>' if kind == "dipped" else ""
    return (f'<svg width="{width}" height="{width * 0.74:.0f}" viewBox="0 0 30 22" style="display:block">'
            f'<ellipse cx="15" cy="11" rx="13" ry="10" fill="{fill}"/>'
            f'<path d="M6 9 Q10 6 15 9 Q20 12 24 9" stroke="{groove}" stroke-width="1.7" fill="none" stroke-linecap="round"/>{shine}</svg>')


def strand(count, width, kinds=None, thread="#8C7A98"):
    """A churchkhela hanging from a hook."""
    kinds = kinds or ["dipped"] * count
    nuts = "".join(f'<div style="margin-top:-{width * 0.12:.0f}px">{walnut(width, k)}</div>' for k in kinds)
    return (f'<div style="width:{width}px"><svg width="{width * 0.5:.0f}" height="{width * 0.6:.0f}" viewBox="0 0 22 26" '
            f'style="display:block;margin-left:{width * 0.25:.0f}px"><path d="M11 26 V12 a6 6 0 1 1 6 -6" stroke="{thread}" '
            f'stroke-width="2.5" fill="none" stroke-linecap="round"/></svg><div style="position:relative">'
            f'<div style="position:absolute;left:50%;top:0;bottom:0;width:5px;margin-left:-2.5px;background:{thread}"></div>{nuts}</div></div>')


JAR = "M34 22 C10 30 4 56 14 80 C22 98 38 112 50 116 C62 112 78 98 86 80 C96 56 90 30 66 22 Z"


def jar(width, mood, body, edge, lid):
    """Kvi, the qvevri with a face."""
    eyes = {"sleep": '<path d="M35 63 Q41 68 47 63" stroke="#15101A" stroke-width="3.2" fill="none" stroke-linecap="round"/>'
                     '<path d="M53 63 Q59 68 65 63" stroke="#15101A" stroke-width="3.2" fill="none" stroke-linecap="round"/>'
                     '<circle cx="50" cy="77" r="2.6" fill="none" stroke="#15101A" stroke-width="2.4"/>',
            "happy": '<path d="M35 64 Q41 56 47 64" stroke="#15101A" stroke-width="3.2" fill="none" stroke-linecap="round"/>'
                     '<path d="M53 64 Q59 56 65 64" stroke="#15101A" stroke-width="3.2" fill="none" stroke-linecap="round"/>'
                     '<path d="M42 74 Q50 88 58 74 Z" fill="#15101A"/>'}[mood]
    cid = f"j{mood}{width}"
    return (f'<svg width="{width}" height="{width * 1.2:.0f}" viewBox="0 0 100 120" style="display:block;overflow:visible;'
            f'filter:drop-shadow(0 24px 30px rgba(21,16,26,.3))"><defs><clipPath id="{cid}"><path d="{JAR}"/></clipPath></defs>'
            f'<g clip-path="url(#{cid})"><rect width="100" height="120" fill="{edge}"/><rect y="44" width="100" height="80" fill="{body}"/></g>'
            f'<rect x="34" y="8" width="32" height="12" rx="5" fill="{lid}"/>{eyes}'
            '<ellipse cx="30" cy="72" rx="6" ry="3.6" fill="#F0627E" opacity=".6"/><ellipse cx="70" cy="72" rx="6" ry="3.6" fill="#F0627E" opacity=".6"/></svg>')


def sticker(html, left, top, rotate=0):
    return f'<div class="st" style="left:{left}px;top:{top}px;transform:rotate({rotate}deg)">{html}</div>'


def sign(text, size, plate):
    return (f'<div style="padding:{size * 0.22:.0f}px {size * 0.5:.0f}px;border-radius:30px;background:{plate};'
            f'border:20px solid #C9A27A;box-shadow:0 40px 0 rgba(21,16,26,.25)"><span class="ge" '
            f'style="font-size:{size}px;color:{PAPER};line-height:1.15">{text}</span></div>')


def extras(n, lang):
    """The object that steps out of the phone on frame n, and where the phone sits (its top edge)."""
    if n == 1:
        tiles = "".join(f'<span class="ge" style="display:inline-flex;width:138px;height:160px;margin-right:16px;border-radius:40px;'
                        f'background:{INK};color:#F0B23E;align-items:center;justify-content:center;font-size:92px;'
                        f'box-shadow:0 14px 0 #5E1428">{c}</span>' for c in "მამა")
        card = (f'<div style="white-space:nowrap;width:max-content;background:{PAPER};border-radius:60px;padding:38px 30px 34px 46px;'
                f'box-shadow:0 50px 90px rgba(21,16,26,.35)">{tiles}<div style="margin-top:22px;font-size:58px;font-weight:700;'
                f'color:{INK}">= {FATHER[lang]}</div></div>')
        pills = "".join(f'<span class="pill">{fact}</span>' for fact in FACTS[lang])
        return sticker(card, 600, 650, 6) + f'<div class="st" style="left:84px;top:500px">{pills}</div>', 880
    if n == 2:
        glyphs = NAME_GLYPHS[lang]
        size = min(240, int(1150 / len(glyphs)) - 28)
        tiles = "".join(f'<span class="ge" style="display:inline-flex;width:{size}px;height:{size * 1.15:.0f}px;margin-right:24px;'
                        f'border-radius:{size * 0.27:.0f}px;background:#F0B23E;color:{INK};align-items:center;justify-content:center;'
                        f'font-size:{size * 0.62:.0f}px;box-shadow:0 22px 0 #B07A14;transform:rotate({r}deg)">{c}</span>'
                        for c, r in zip(glyphs, [-6, 4, -3, 7, -5, 3]))
        return sticker(f'<div style="white-space:nowrap">{tiles}</div>', 110, 560), 980
    if n == 3:
        return (sticker(strand(9, 140, ["dipped"] * 6 + ["raw"] * 3), 1160, 560)
                + sticker(strand(7, 120), 30, 1640)), 860
    if n == 4:
        return (sticker(jar(380, "sleep", "#6B52C9", "#4A3D55", "#A58BFF"), -20, 1880, -8)
                + sticker(jar(270, "happy", "#F0B23E", "#B07A14", PAPER), 1010, 700, 10)), 900
    if n == 5:
        return sticker(sign("ტაქსი", 130, INK), 690, 690, 7), 980
    if n == 6:
        bubble = (f'<div style="background:{INK};color:{PAPER};border-radius:80px 80px 80px 20px;padding:44px 58px;'
                  f'box-shadow:0 40px 80px rgba(21,16,26,.3);white-space:nowrap"><div class="ge" style="font-size:96px;color:#F0B23E">'
                  f'გაუმარჯოს!</div><div style="font-size:46px;color:#B9ADBD;margin-top:6px">gaumarjos · {CHEERS[lang]}</div></div>')
        return sticker(bubble, 470, 690, 5), 960
    # 7: the whole string dipped; the phone sits low, so the paywall's price button stays below the frame.
    nuts = "".join(f'<span style="position:relative;margin-right:8px">{walnut(150)}</span>' for _ in range(9))
    string = (f'<div style="position:relative;display:flex;align-items:center;white-space:nowrap">'
              f'<span style="position:absolute;left:-200px;right:-200px;top:50%;height:8px;margin-top:-4px;background:#8C7A98"></span>{nuts}</div>')
    return sticker(string, -40, 720, -4), 1320


def frame_html(n, lang, shot):
    _, bg, ink, accent = FRAMES[n - 1]
    first, second = HEADLINES[lang][n - 1]
    size = headline_size([line for pair in HEADLINES[lang] for line in pair])
    things, top = extras(n, lang)
    return (f'<!doctype html><meta charset="utf-8"><style>{CSS}</style><body style="background:{bg}">'
            f'<div class="cap" style="font-size:{size}px;color:{ink}">{first}<br><span style="color:{accent}">{second}</span></div>'
            f'<div class="phone" style="top:{top}px"><img src="file://{shot}"></div>{things}</body>')


def search_mock(frames, lang, dark):
    """The App Store search result: icon, name, subtitle and the first three screenshots."""
    page, text, grey = ((0, 0, 0), (245, 245, 247), (142, 142, 147)) if dark else ((255, 255, 255), (20, 20, 22), (110, 110, 115))
    scale, width = 3, 390 * 3
    shot_w = (width - 2 * 20 * scale - 2 * 8 * scale) // 3
    shot_h = int(shot_w * 2622 / 1206)
    img = Image.new("RGB", (width, (20 + 64 + 14) * scale + shot_h + 24 * scale), page)
    icon = Image.open(os.path.join(ROOT, "Kartuli", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png")).convert("RGB")
    icon = icon.resize((64 * scale, 64 * scale), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, icon.width, icon.height), radius=15 * scale, fill=255)
    img.paste(icon, (20 * scale, 20 * scale), mask)
    draw = ImageDraw.Draw(img)
    name, subtitle = LISTING[lang]
    cyr = any("Ѐ" <= ch <= "ӿ" for ch in name + subtitle)
    face = CYRILLIC if cyr else LATIN
    draw.text((96 * scale, 26 * scale), name, fill=text, font=ImageFont.truetype(face, 16 * scale))
    draw.text((96 * scale, 50 * scale), subtitle, fill=grey, font=ImageFont.truetype(face, 13 * scale))
    for i, frame in enumerate(frames[:3]):
        shot = frame.resize((shot_w, shot_h), Image.LANCZOS)
        m = Image.new("L", shot.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, shot_w, shot_h), radius=10 * scale, fill=255)
        img.paste(shot, (20 * scale + i * (shot_w + 8 * scale), (20 + 64 + 14) * scale), m)
    return img


def render(shots, lang):
    out = os.path.join(HERE, "v4", lang)
    os.makedirs(out, exist_ok=True)
    frames = []
    with tempfile.TemporaryDirectory() as tmp:
        for n, (screen, *_rest) in enumerate(FRAMES, start=1):
            shot = os.path.abspath(os.path.join(shots, f"{lang}-{screen}.png"))
            assert os.path.exists(shot), shot
            page, png = os.path.join(tmp, f"{n}.html"), os.path.join(tmp, f"{n}.png")
            open(page, "w", encoding="utf-8").write(frame_html(n, lang, shot))
            subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                            "--allow-file-access-from-files", "--force-device-scale-factor=1", f"--window-size={W},{H}",
                            f"--screenshot={png}", f"file://{page}"], capture_output=True, check=True)
            frame = Image.open(png).convert("RGB").resize((1206, 2622), Image.LANCZOS)
            frame.save(os.path.join(out, f"{n}.png"))
            frames.append(frame)
    pw, gap = 420, 30
    ph = int(pw * 2622 / 1206)
    strip = Image.new("RGB", (len(frames) * pw + (len(frames) - 1) * gap, ph), (60, 56, 64))
    for i, frame in enumerate(frames):
        strip.paste(frame.resize((pw, ph), Image.LANCZOS), (i * (pw + gap), 0))
    strip.save(os.path.join(HERE, "v4", f"{lang}-strip.png"))
    light, dark = search_mock(frames, lang, False), search_mock(frames, lang, True)
    both = Image.new("RGB", (light.width * 2 + 40, light.height), (90, 90, 96))
    both.paste(light, (0, 0))
    both.paste(dark, (light.width + 40, 0))
    both.save(os.path.join(HERE, "v4", f"{lang}-search.png"))
    print(lang)


if __name__ == "__main__":
    shots_dir = sys.argv[1]
    for language in sys.argv[2:] or ["en"]:
        render(shots_dir, language)
