#!/usr/bin/env python3
"""Build the Georgian alphabet web page (web/alphabet/) from the app's own data.

Letters, Latin values, sound hints and example words come from KartuliKit's Curriculum.swift; their
translations from Localization/content.json; the voice of each clip from Kartuli/Audio/voices.json. The page
uses the same machine-made audio as the app and says so. One page per app language, linked with hreflang.

    python3 scripts/build_alphabet_page.py            # writes web/alphabet/
    python3 scripts/build_alphabet_page.py --base https://example.org/georgian-alphabet/

With --base the build also writes sitemap.xml (the seven canonical pages) and, when the site sits at the root
of its host, robots.txt pointing to it. 404.html is always written: Cloudflare Pages then answers an unknown
address with 404 and that page, instead of 200 and the English page.

Nothing here is sent anywhere: the page has no scripts from other sites, no cookies and no analytics.
"""
import argparse
import html
import json
import os
import re
import shutil
import subprocess
import sys
from urllib.parse import urlparse

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "web", "alphabet")
APP_STORE = "https://apps.apple.com/app/id6841826845"

# content.json lists translations in this order.
CONTENT_ORDER = ["tr", "ru", "it", "es", "de", "uk"]
LANGS = ["en", "tr", "ru", "de", "it", "es", "uk"]

# The traditional names of the 33 letters.
NAMES = {
    "ა": "ani", "ბ": "bani", "გ": "gani", "დ": "doni", "ე": "eni", "ვ": "vini", "ზ": "zeni", "თ": "tani",
    "ი": "ini", "კ": "k’ani", "ლ": "lasi", "მ": "mani", "ნ": "nari", "ო": "oni", "პ": "p’ari", "ჟ": "zhani",
    "რ": "rae", "ს": "sani", "ტ": "t’ari", "უ": "uni", "ფ": "pari", "ქ": "kani", "ღ": "ghani", "ყ": "q’ari",
    "შ": "shini", "ჩ": "chini", "ც": "tsani", "ძ": "dzili", "წ": "ts’ili", "ჭ": "ch’ari", "ხ": "khani",
    "ჯ": "jani", "ჰ": "hae",
}

# Sharp (ejective) letters next to their breathy partners, then the two throat sounds.
PAIRS = [("კ", "ქ"), ("პ", "ფ"), ("ტ", "თ"), ("წ", "ც"), ("ჭ", "ჩ")]
THROAT = ["ყ", "ხ", "ღ"]

T = {
    "en": {
        "title": "Georgian Alphabet: all 33 letters with sound",
        "description": "The 33 letters of the Georgian alphabet (Mkhedruli) with their sounds, names and an example word each. Tap to listen, or print the chart.",
        "h1": "The Georgian alphabet",
        "lead": "Georgian is written in Mkhedruli, an alphabet of 33 letters. There are no capital letters, and each letter keeps one sound wherever it stands. Tap a letter to hear it.",
        "print": "Print the chart",
        "name": "name",
        "example": "for example",
        "tricky_h": "The sounds English doesn’t have",
        "tricky_p": "Five pairs differ only in air. The left letter is said sharply, with no puff of air after it; the right one is breathy, like an English k, p, t, ts or ch. Three more come from the throat.",
        "cta_h": "Read your first Georgian word in a minute.",
        "cta_p": "Kvi teaches these letters in lessons of three to four minutes, in the order that lets you read real words soonest. The first three lessons are free.",
        "cta_b": "Get Kvi on the App Store",
        "audio": "The sounds are machine-made with Azure AI Speech, the same ones the app uses.",
        "privacy": "No cookies, no tracking.",
        "play": "Play",
        "notfound": "This page does not exist.",
    },
    "tr": {
        "title": "Gürcü Alfabesi: 33 harfin hepsi, sesleriyle",
        "description": "Gürcü alfabesinin (Mhedruli) 33 harfi: okunuşları, adları ve her biri için örnek bir kelime. Dinlemek için dokun ya da tabloyu yazdır.",
        "h1": "Gürcü alfabesi",
        "lead": "Gürcüce, 33 harfli Mhedruli alfabesiyle yazılır. Büyük harf yoktur ve her harf nerede durursa dursun tek bir sesi korur. Duymak için bir harfe dokun.",
        "print": "Tabloyu yazdır",
        "name": "adı",
        "example": "örnek",
        "tricky_h": "Türkçede olmayan sesler",
        "tricky_p": "Beş çift yalnızca nefeste ayrılır. Soldaki harf sert söylenir, ardından nefes çıkmaz; sağdaki nefeslidir, Türkçedeki k, p, t, ts ya da ç gibi. Üç ses de boğazdan gelir.",
        "cta_h": "İlk Gürcüce kelimeni bir dakikada oku.",
        "cta_p": "Kvi bu harfleri üç-dört dakikalık derslerle, gerçek kelimeleri en erken okumanı sağlayan sırayla öğretir. İlk üç ders ücretsiz.",
        "cta_b": "Kvi'yi App Store'dan indir",
        "audio": "Sesler Azure AI Speech ile makinede üretildi; uygulamadaki seslerle aynı.",
        "privacy": "Çerez yok, takip yok.",
        "play": "Dinle",
        "notfound": "Bu sayfa yok.",
    },
    "ru": {
        "title": "Грузинский алфавит: все 33 буквы со звуком",
        "description": "33 буквы грузинского алфавита (мхедрули): произношение, названия и пример слова для каждой. Нажмите, чтобы послушать, или распечатайте таблицу.",
        "h1": "Грузинский алфавит",
        "lead": "Грузинский пишется мхедрули — алфавитом из 33 букв. Заглавных букв нет, и каждая буква везде читается одинаково. Нажмите на букву, чтобы услышать её.",
        "print": "Распечатать таблицу",
        "name": "название",
        "example": "пример",
        "tricky_h": "Звуки, которых нет в русском",
        "tricky_p": "Пять пар различаются только выдохом. Левая буква произносится резко, без выдоха после неё; правая — с придыханием, как английские k, p, t, ts или ch. Ещё три звука идут из горла.",
        "cta_h": "Прочитай первое грузинское слово за минуту.",
        "cta_p": "Kvi учит этим буквам уроками по три-четыре минуты, в порядке, который позволяет как можно раньше читать настоящие слова. Первые три урока бесплатны.",
        "cta_b": "Скачать Kvi в App Store",
        "audio": "Звуки созданы машинным синтезом Azure AI Speech — те же, что в приложении.",
        "privacy": "Без cookie и без отслеживания.",
        "play": "Слушать",
        "notfound": "Такой страницы нет.",
    },
    "de": {
        "title": "Georgisches Alphabet: alle 33 Buchstaben mit Aussprache",
        "description": "Die 33 Buchstaben des georgischen Alphabets (Mchedruli) mit Aussprache, Namen und je einem Beispielwort. Zum Anhören tippen oder die Tabelle drucken.",
        "h1": "Das georgische Alphabet",
        "lead": "Georgisch wird in Mchedruli geschrieben, einem Alphabet mit 33 Buchstaben. Es gibt keine Großbuchstaben, und jeder Buchstabe behält überall denselben Laut. Tippe auf einen Buchstaben, um ihn zu hören.",
        "print": "Tabelle drucken",
        "name": "Name",
        "example": "Beispiel",
        "tricky_h": "Laute, die es im Deutschen nicht gibt",
        "tricky_p": "Fünf Paare unterscheiden sich nur im Hauch. Der linke Buchstabe wird scharf gesprochen, ohne Hauch danach; der rechte behaucht, wie ein deutsches k, p, t, z oder tsch. Drei weitere Laute kommen aus der Kehle.",
        "cta_h": "Lies dein erstes georgisches Wort in einer Minute.",
        "cta_p": "Kvi bringt dir diese Buchstaben in Lektionen von drei bis vier Minuten bei, in der Reihenfolge, mit der du am schnellsten echte Wörter liest. Die ersten drei Lektionen sind kostenlos.",
        "cta_b": "Kvi im App Store laden",
        "audio": "Die Laute sind maschinell mit Azure AI Speech erzeugt, dieselben wie in der App.",
        "privacy": "Keine Cookies, kein Tracking.",
        "play": "Anhören",
        "notfound": "Diese Seite gibt es nicht.",
    },
    "it": {
        "title": "Alfabeto georgiano: tutte le 33 lettere con la pronuncia",
        "description": "Le 33 lettere dell'alfabeto georgiano (mkhedruli) con pronuncia, nome e una parola di esempio ciascuna. Tocca per ascoltare o stampa la tabella.",
        "h1": "L'alfabeto georgiano",
        "lead": "Il georgiano si scrive in mkhedruli, un alfabeto di 33 lettere. Non ci sono maiuscole e ogni lettera mantiene lo stesso suono ovunque si trovi. Tocca una lettera per ascoltarla.",
        "print": "Stampa la tabella",
        "name": "nome",
        "example": "esempio",
        "tricky_h": "I suoni che l'italiano non ha",
        "tricky_p": "Cinque coppie si distinguono solo per il soffio. La lettera a sinistra si pronuncia secca, senza soffio d'aria dopo; quella a destra è aspirata, come k, p, t, ts o ch in inglese. Altri tre suoni vengono dalla gola.",
        "cta_h": "Leggi la tua prima parola georgiana in un minuto.",
        "cta_p": "Kvi insegna queste lettere in lezioni da tre o quattro minuti, nell'ordine che ti fa leggere parole vere il prima possibile. Le prime tre lezioni sono gratuite.",
        "cta_b": "Scarica Kvi dall'App Store",
        "audio": "I suoni sono generati automaticamente con Azure AI Speech, gli stessi dell'app.",
        "privacy": "Niente cookie, nessun tracciamento.",
        "play": "Ascolta",
        "notfound": "Questa pagina non esiste.",
    },
    "es": {
        "title": "Alfabeto georgiano: las 33 letras con su sonido",
        "description": "Las 33 letras del alfabeto georgiano (mjedruli) con su pronunciación, su nombre y una palabra de ejemplo cada una. Toca para escuchar o imprime la tabla.",
        "h1": "El alfabeto georgiano",
        "lead": "El georgiano se escribe en mjedruli, un alfabeto de 33 letras. No hay mayúsculas y cada letra conserva el mismo sonido esté donde esté. Toca una letra para oírla.",
        "print": "Imprimir la tabla",
        "name": "nombre",
        "example": "ejemplo",
        "tricky_h": "Los sonidos que el español no tiene",
        "tricky_p": "Cinco parejas se distinguen solo por el aire. La letra de la izquierda se dice seca, sin soplo de aire después; la de la derecha es aspirada, como k, p, t, ts o ch en inglés. Otros tres sonidos salen de la garganta.",
        "cta_h": "Lee tu primera palabra en georgiano en un minuto.",
        "cta_p": "Kvi enseña estas letras en lecciones de tres a cuatro minutos, en el orden que te deja leer palabras reales cuanto antes. Las tres primeras lecciones son gratis.",
        "cta_b": "Descarga Kvi en el App Store",
        "audio": "Los sonidos están generados por máquina con Azure AI Speech, los mismos que usa la app.",
        "privacy": "Sin cookies ni rastreo.",
        "play": "Escuchar",
        "notfound": "Esta página no existe.",
    },
    "uk": {
        "title": "Грузинська абетка: усі 33 літери зі звуком",
        "description": "33 літери грузинської абетки (мхедрулі): вимова, назви та приклад слова для кожної. Натисніть, щоб послухати, або роздрукуйте таблицю.",
        "h1": "Грузинська абетка",
        "lead": "Грузинська пишеться мхедрулі — абеткою з 33 літер. Великих літер немає, і кожна літера скрізь звучить однаково. Натисніть на літеру, щоб почути її.",
        "print": "Роздрукувати таблицю",
        "name": "назва",
        "example": "приклад",
        "tricky_h": "Звуки, яких немає в українській",
        "tricky_p": "П'ять пар відрізняються лише видихом. Ліва літера вимовляється різко, без видиху після неї; права — з придихом, як англійські k, p, t, ts або ch. Ще три звуки йдуть із горла.",
        "cta_h": "Прочитай перше грузинське слово за хвилину.",
        "cta_p": "Kvi навчає цих літер уроками по три-чотири хвилини, у порядку, що дає змогу якнайшвидше читати справжні слова. Перші три уроки безкоштовні.",
        "cta_b": "Завантажити Kvi в App Store",
        "audio": "Звуки створено машинним синтезом Azure AI Speech — ті самі, що в застосунку.",
        "privacy": "Без cookie і без стеження.",
        "play": "Слухати",
        "notfound": "Такої сторінки немає.",
    },
}


def clip_name(glyph):
    return "-".join(f"{ord(c):x}" for c in glyph)


def load():
    src = open(os.path.join(ROOT, "KartuliKit/Sources/KartuliKit/Curriculum.swift"), encoding="utf-8").read()
    letters = {}
    # Each round introduces one or two letters with one word: that word is their example.
    for block in re.findall(r"Round\((.*?)\n\s*\)", src, flags=re.S):
        found = re.findall(r'Letter\("([^"]+)",\s*"([^"]+)",\s*"([^"]*)"\)', block)
        word = re.search(r'word:\s*Word\("([^"]+)",\s*"([^"]+)",\s*"([^"]*)"\)', block)
        for glyph, latin, hint in found:
            if glyph not in letters:
                letters[glyph] = {"glyph": glyph, "latin": latin, "hint": hint,
                                  "word": word.groups() if word else None}
    if len(letters) != 33:
        sys.exit(f"expected 33 letters, found {len(letters)}")
    content = json.load(open(os.path.join(ROOT, "Localization/content.json"), encoding="utf-8"))
    voices = json.load(open(os.path.join(ROOT, "Kartuli/Audio/voices.json"), encoding="utf-8"))
    return letters, content, voices


def translate(content, text, lang):
    if lang == "en":
        return text
    row = content.get(text)
    if not row:
        sys.exit(f"no translation for {text!r}")
    return row[CONTENT_ORDER.index(lang)]


def audio_file(voices, glyph):
    voice = (voices.get(glyph) or ["eka"])[0]
    path = os.path.join(ROOT, "Kartuli", "Audio", f"{voice}_{clip_name(glyph)}.mp3")
    if not os.path.exists(path):
        sys.exit(f"no clip for {glyph} ({path})")
    return path


def page(lang, letters, content, base):
    t = T[lang]
    e = html.escape
    order = sorted(letters, key=lambda g: ord(g))
    prefix = "" if lang == "en" else "../"
    cards = []
    for g in order:
        L = letters[g]
        w = L["word"]
        word_html = ""
        if w:
            meaning = translate(content, w[2], lang)
            word_html = (f'<p class="word"><span class="lbl">{e(t["example"])}</span> '
                         f'<button class="say" data-src="{prefix}audio/w-{clip_name(w[0])}.mp3" aria-label="{e(t["play"])}: {e(w[1])}">'
                         f'<span lang="ka">{e(w[0])}</span></button> {e(w[1])} · {e(meaning)}</p>')
        cards.append(
            f'<li class="card"><button class="glyph" data-src="{prefix}audio/l-{clip_name(g)}.mp3" '
            f'aria-label="{e(t["play"])}: {e(L["latin"])}"><span lang="ka">{e(g)}</span></button>'
            f'<p class="latin">{e(L["latin"])}</p>'
            f'<p class="name"><span class="lbl">{e(t["name"])}</span> {e(NAMES[g])}</p>'
            f'<p class="hint">{e(translate(content, L["hint"], lang))}</p>{word_html}</li>'
        )
    pairs = "".join(
        f'<li><button class="pair" data-src="{prefix}audio/l-{clip_name(a)}.mp3"><span lang="ka">{e(a)}</span> {e(letters[a]["latin"])}</button>'
        f'<span class="vs">·</span>'
        f'<button class="pair soft" data-src="{prefix}audio/l-{clip_name(b)}.mp3"><span lang="ka">{e(b)}</span> {e(letters[b]["latin"])}</button></li>'
        for a, b in PAIRS)
    throat = "".join(
        f'<li><button class="pair" data-src="{prefix}audio/l-{clip_name(g)}.mp3"><span lang="ka">{e(g)}</span> {e(letters[g]["latin"])}</button>'
        f'<span class="hint">{e(translate(content, letters[g]["hint"], lang))}</span></li>' for g in THROAT)
    alternates = ""
    if base:
        for code in LANGS:
            href = base if code == "en" else f"{base}{code}/"
            alternates += f'<link rel="alternate" hreflang="{code}" href="{e(href)}">\n'
        alternates += f'<link rel="alternate" hreflang="x-default" href="{e(base)}">\n'
        canonical = base if lang == "en" else f"{base}{lang}/"
        alternates += f'<link rel="canonical" href="{e(canonical)}">\n'
    switcher = " ".join(
        (f'<b>{code.upper()}</b>' if code == lang else
         f'<a href="{"" if lang == "en" else "../"}{"" if code == "en" else code + "/"}index.html" hreflang="{code}" lang="{code}">{code.upper()}</a>')
        for code in LANGS)
    return f"""<!DOCTYPE html>
<html lang="{lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{e(t["title"])}</title>
<meta name="claude:search" content="A reference page for the 33 letters of the Georgian alphabet (Mkhedruli). Each letter card plays its sound and shows its Latin value, traditional name and an example word; a printable chart and the sharp and breathy sound pairs follow. Dark cellar colours with amber letters.">
<meta name="description" content="{e(t["description"])}">
<meta property="og:title" content="{e(t["title"])}">
<meta property="og:description" content="{e(t["description"])}">
<meta property="og:type" content="website">
<meta name="apple-itunes-app" content="app-id=6841826845">
{alternates}<link rel="icon" href="{prefix}icon-64.png">
<link rel="apple-touch-icon" href="{prefix}icon-180.png">
<link rel="stylesheet" href="{prefix}style.css">
</head>
<body>
<header class="top"><span class="brand">Kvi</span><nav class="langs">{switcher}</nav></header>
<main>
<h1>{e(t["h1"])}</h1>
<p class="lead">{e(t["lead"])}</p>
<p class="actions"><button class="print" onclick="window.print()">{e(t["print"])}</button></p>
<ol class="grid">
{chr(10).join(cards)}
</ol>
<section class="tricky">
<h2>{e(t["tricky_h"])}</h2>
<p>{e(t["tricky_p"])}</p>
<ul class="pairs">{pairs}</ul>
<ul class="pairs throat">{throat}</ul>
</section>
<section class="cta">
<h2>{e(t["cta_h"])}</h2>
<p>{e(t["cta_p"])}</p>
<a class="store" href="{APP_STORE}">{e(t["cta_b"])}</a>
</section>
</main>
<footer><p>{e(t["audio"])}</p><p>{e(t["privacy"])}</p></footer>
<script>
const player = new Audio();
document.addEventListener('click', (event) => {{
  const button = event.target.closest('[data-src]');
  if (!button) return;
  player.src = button.dataset.src;
  player.play().catch(() => {{}});
}});
</script>
</body>
</html>
"""


STYLE = """@font-face{font-family:"Noto Serif Georgian";src:url(fonts/georgian.woff2) format("woff2");font-weight:100 900;font-display:swap}
@font-face{font-family:"Space Grotesk";src:url(fonts/grotesk.woff2) format("woff2");font-weight:300 700;font-display:swap}
:root{--night:#15101A;--cellar:#211A28;--raised:#2C2334;--line:#3A3044;--text:#F4EEF0;--muted:#B9ADBD;--amber:#F0B23E;--vine:#4CC38A;--sky:#62B0FF}
*{box-sizing:border-box}
html{background:var(--night);color:var(--text);font:17px/1.5 "Space Grotesk",system-ui,-apple-system,sans-serif}
body{margin:0}
[lang=ka]{font-family:"Noto Serif Georgian",serif}
.top{display:flex;justify-content:space-between;align-items:center;max-width:1100px;margin:0 auto;padding:18px 20px}
.brand{color:var(--amber);font-weight:700;font-size:20px;letter-spacing:.02em}
.langs{font-size:13px;color:var(--muted)}
.langs a{color:var(--muted);text-decoration:none;margin-left:8px}
.langs b{color:var(--text);margin-left:8px}
main{max-width:1100px;margin:0 auto;padding:0 20px 40px}
h1{font-size:clamp(32px,6vw,54px);line-height:1.05;margin:24px 0 12px;font-weight:700}
h2{font-size:26px;margin:0 0 10px}
.lead{color:var(--muted);max-width:640px;font-size:18px;margin:0 0 18px}
button{font:inherit;color:inherit;cursor:pointer}
.print{background:var(--raised);border:1px solid var(--line);border-radius:14px;padding:10px 16px}
.grid{list-style:none;padding:0;margin:24px 0 48px;display:grid;grid-template-columns:repeat(auto-fill,minmax(160px,1fr));gap:12px}
.card{background:var(--cellar);border:1px solid var(--line);border-radius:22px;padding:14px 14px 16px}
.card p{margin:4px 0}
.glyph{display:block;width:100%;background:none;border:0;padding:4px 0 0;text-align:left}
.glyph span{font-size:64px;line-height:1.1;color:var(--amber)}
.latin{font-weight:700;font-size:20px}
.lbl{color:var(--muted);font-size:12px;text-transform:uppercase;letter-spacing:.06em}
.name{font-size:15px}
.hint{color:var(--muted);font-size:14px}
.word{font-size:14px;border-top:1px solid var(--line);padding-top:8px;margin-top:8px!important}
.say{background:none;border:0;padding:0;color:var(--sky);font-size:18px}
.tricky,.cta{background:var(--cellar);border:1px solid var(--line);border-radius:26px;padding:24px;margin:0 0 20px}
.tricky p{color:var(--muted);max-width:720px}
.pairs{list-style:none;padding:0;margin:14px 0 0;display:flex;flex-wrap:wrap;gap:10px}
.pairs li{display:flex;align-items:center;gap:8px;background:var(--raised);border-radius:16px;padding:8px 12px}
.pair{background:none;border:0;padding:0;font-weight:700}
.pair span{font-size:28px;color:var(--amber);margin-right:4px}
.pair.soft span{color:var(--vine)}
.vs{color:var(--muted)}
.throat .hint{max-width:220px}
.cta h2{color:var(--amber)}
.store{display:inline-block;margin-top:8px;background:var(--amber);color:var(--night);font-weight:700;text-decoration:none;border-radius:16px;padding:14px 20px}
footer{max-width:1100px;margin:0 auto;padding:0 20px 40px;color:var(--muted);font-size:13px}
footer p{margin:4px 0}
a.brand{text-decoration:none}
.missing{list-style:none;padding:0;margin:0;font-size:18px}
.missing li{padding:10px 0;border-top:1px solid var(--line);color:var(--muted)}
.missing a{color:var(--amber)}
@media print{
 html{background:#fff;color:#000;font-size:11px}
 .top,.actions,.tricky,.cta,footer,.word{display:none}
 main{padding:0}
 h1{font-size:24px;margin:0 0 6px}
 .lead{display:none}
 .grid{grid-template-columns:repeat(6,1fr);gap:6px;margin:0}
 .card{background:#fff;border:1px solid #999;border-radius:8px;padding:6px;break-inside:avoid}
 .glyph span{color:#000;font-size:40px}
 .hint,.lbl{color:#444}
 .latin{font-size:14px}
}
"""


def canonical_urls(base):
    """The canonical URL of each language page, in LANGS order, the same ones the pages declare."""
    return [base if code == "en" else f"{base}{code}/" for code in LANGS]


def sitemap(base):
    """The seven canonical pages. hreflang stays in the pages themselves (Google reads either; one place to keep)."""
    urls = "".join(f"  <url><loc>{html.escape(url)}</loc></url>\n" for url in canonical_urls(base))
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
            f"{urls}</urlset>\n")


def robots(base):
    return f"User-agent: *\nAllow: /\n\nSitemap: {base}sitemap.xml\n"


def not_found(base):
    """The page for an address that does not exist, in every language, linking to the seven pages.
    Links are absolute paths: the page answers at any depth (/x, /tr/x/y)."""
    e = html.escape
    root = (urlparse(base).path or "/") if base else "/"
    if not root.endswith("/"):
        root += "/"
    items = "\n".join(
        f'<li lang="{code}">{e(T[code]["notfound"])} <a href="{root}{"" if code == "en" else code + "/"}" hreflang="{code}">{e(T[code]["h1"])}</a></li>'
        for code in LANGS)
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>404 · Kvi</title>
<link rel="icon" href="{root}icon-64.png">
<link rel="stylesheet" href="{root}style.css">
</head>
<body>
<header class="top"><a class="brand" href="{root}">Kvi</a></header>
<main>
<h1>404</h1>
<ul class="missing">
{items}
</ul>
</main>
</body>
</html>
"""


def fonts(out):
    os.makedirs(os.path.join(out, "fonts"), exist_ok=True)
    jobs = [("NotoSerifGeorgian.ttf", "georgian.woff2", "U+0020-007E,U+00A0-00FF,U+2018-201F,U+2026,U+10A0-10FF"),
            ("SpaceGrotesk.ttf", "grotesk.woff2", "U+0020-007E,U+00A0-024F,U+0400-04FF,U+2010-2027,U+2032")]
    for src, dst, unicodes in jobs:
        subprocess.run([sys.executable, "-m", "fontTools.subset", os.path.join(ROOT, "Kartuli", "Fonts", src),
                        f"--unicodes={unicodes}", "--flavor=woff2", "--layout-features=*",
                        f"--output-file={os.path.join(out, 'fonts', dst)}"], check=True)
    for lic in ("OFL-NotoSerifGeorgian.txt", "OFL-SpaceGrotesk.txt"):
        shutil.copy(os.path.join(ROOT, "Kartuli", "Fonts", lic), os.path.join(out, "fonts", lic))


def icon(out):
    """The app icon, small, for the browser tab and the home screen."""
    from PIL import Image
    src = os.path.join(ROOT, "Kartuli", "Assets.xcassets", "AppIcon.appiconset", "AppIcon.png")
    with Image.open(src) as im:
        for size in (64, 180):
            im.convert("RGB").resize((size, size), Image.LANCZOS).save(os.path.join(out, f"icon-{size}.png"))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--base", default="", help="public URL of the English page, ending in /, for hreflang and canonical links")
    args = parser.parse_args()
    letters, content, voices = load()
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(os.path.join(OUT, "audio"))
    for g, L in letters.items():
        shutil.copy(audio_file(voices, g), os.path.join(OUT, "audio", f"l-{clip_name(g)}.mp3"))
        if L["word"]:
            shutil.copy(audio_file(voices, L["word"][0]), os.path.join(OUT, "audio", f"w-{clip_name(L['word'][0])}.mp3"))
    with open(os.path.join(OUT, "style.css"), "w", encoding="utf-8") as f:
        f.write(STYLE)
    fonts(OUT)
    icon(OUT)
    for lang in LANGS:
        folder = OUT if lang == "en" else os.path.join(OUT, lang)
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, "index.html"), "w", encoding="utf-8") as f:
            f.write(page(lang, letters, content, args.base))
    with open(os.path.join(OUT, "404.html"), "w", encoding="utf-8") as f:
        f.write(not_found(args.base))
    extra = ["404.html"]
    if args.base:
        if not args.base.endswith("/"):
            sys.exit("--base must end in /")
        with open(os.path.join(OUT, "sitemap.xml"), "w", encoding="utf-8") as f:
            f.write(sitemap(args.base))
        extra.append("sitemap.xml")
        # Crawlers read robots.txt only at the root of a host.
        if urlparse(args.base).path in ("", "/"):
            with open(os.path.join(OUT, "robots.txt"), "w", encoding="utf-8") as f:
                f.write(robots(args.base))
            extra.append("robots.txt")
        else:
            print("the site is not at the root of its host: no robots.txt; list sitemap.xml in the host's robots.txt")
    print(f"wrote {OUT}: {len(LANGS)} pages, {len(os.listdir(os.path.join(OUT, 'audio')))} clips, {', '.join(extra)}")


if __name__ == "__main__":
    main()
