"""Store screenshots in English, Turkish, Russian, Italian, Spanish, German and Ukrainian.

Draws each screen as an HTML mock-up in the app's design, renders it with headless Chrome at 1320x2868 and
saves 1206x2622 PNGs (the size App Store Connect accepts for this slot) to AppStore/screenshots/<lang>/.
Words shown inside the phone come from Localization/*.json, so they match the app; headlines are written here.
Usage: python3 AppStore/screenshots/generate.py [en tr ru it es de uk]
"""
import json, os, subprocess, sys, tempfile
from PIL import Image
ROOT=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
F=os.path.join(ROOT,"Kartuli","Fonts")
CSS=f"""
@font-face{{font-family:G;src:url('file://{F}/NotoSerifGeorgian.ttf');font-weight:100 900}}
@font-face{{font-family:S;src:url('file://{F}/SpaceGrotesk.ttf');font-weight:300 700}}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:1320px;height:2868px;background:#15101A;overflow:hidden;font-family:S,Inter,sans-serif;color:#F4EEF0;position:relative}}
.glow{{position:absolute;left:50%;top:-420px;width:1700px;height:1300px;margin-left:-850px;border-radius:50%;background:radial-gradient(closest-side,VAR 0%,rgba(21,16,26,0) 70%);opacity:.34}}
h1{{position:relative;font-size:118px;line-height:1.04;font-weight:700;letter-spacing:-2px;text-align:center}}
h1 b{{color:ACC;font-weight:700}}
.sub{{position:relative;margin:34px 24px 0;text-align:center;font-size:46px;font-weight:500;color:#B9ADBD;line-height:1.25}}
.phone{{position:absolute;left:50%;top:690px;width:433px;margin-left:-216.5px;transform:scale(2.6);transform-origin:top center;border-radius:62px;background:#0C080F;padding:20px;box-shadow:0 0 0 2px #4A3D55,0 30px 80px rgba(0,0,0,.6)}}
.scr{{width:393px;height:852px;border-radius:44px;background:#15101A;overflow:hidden;position:relative;padding:62px 24px 0}}
.island{{position:absolute;left:50%;top:12px;width:120px;height:34px;margin-left:-60px;border-radius:20px;background:#000}}
.ge{{font-family:G;font-weight:700}}
.head{{position:absolute;left:96px;right:96px;top:150px}}
.nw{{white-space:nowrap}}
.row{{display:flex;align-items:center}}
.bar{{height:12px;border-radius:6px;background:#2C2334;flex:1;overflow:hidden}}.bar i{{display:block;height:100%;border-radius:6px;background:#F0B23E}}
.x{{width:44px;height:44px;font-size:24px;color:#B9ADBD;display:flex;align-items:center;justify-content:center;font-weight:700}}
.t{{font-size:30px;font-weight:700;margin-top:20px}}
.card{{background:#211A28;border-radius:32px;padding:22px 14px;margin-top:18px;text-align:center}}
.btn{{border-radius:28px;display:flex;align-items:center;justify-content:center;font-weight:700;position:relative;margin-bottom:8px}}
.p3{{box-shadow:0 8px 0 var(--e);background:var(--f);color:var(--i,#15101A)}}
.amber{{--f:#F0B23E;--e:#B07A14}}.vine{{--f:#4CC38A;--e:#2C8F60}}.sky{{--f:#62B0FF;--e:#2F78C4}}.violet{{--f:#A58BFF;--e:#6B52C9}}.pom{{--f:#F0627E;--e:#B33A56}}.raised{{--f:#2C2334;--e:#0C080F;--i:#F4EEF0}}
.tile{{width:64px;height:64px;border-radius:18px;font-family:G;font-weight:700;font-size:40px;display:flex;align-items:center;justify-content:center}}
.muted{{color:#B9ADBD}}.lab{{font-size:13px;letter-spacing:1px;color:#B9ADBD;font-weight:500}}
.foot{{position:absolute;left:24px;right:24px;bottom:34px}}
.chip{{background:#211A28;border-radius:20px;padding:9px 14px;font-size:15px;font-weight:700}}
.grid2{{display:grid;grid-template-columns:1fr 1fr;gap:21px 14px;margin-top:14px}}
"""
SPK='<svg width="22" height="22" viewBox="0 0 24 24" fill="#15101A"><path d="M3 9v6h4l5 4V5L7 9H3zm12.5 3a4 4 0 0 0-2.3-3.6v7.2a4 4 0 0 0 2.3-3.6zM13.2 3.3v2.1a7 7 0 0 1 0 13.2v2.1a9 9 0 0 0 0-17.4z"/></svg>'
def qv(level,w,clay="#211A28",liq="#F0B23E",lid="#4A3D55"):
    y=20+ (1-level)*76
    return f'''<svg width="{w}" height="{w}" viewBox="0 0 100 100"><defs><clipPath id="c{int(level*100)}{w}"><path d="M40 12 L60 12 C60 30 84 40 84 62 A34 34 0 0 1 16 62 C16 40 40 30 40 12 Z"/></clipPath></defs><path d="M40 12 L60 12 C60 30 84 40 84 62 A34 34 0 0 1 16 62 C16 40 40 30 40 12 Z" fill="{clay}"/><rect x="0" y="{y}" width="100" height="100" fill="{liq}" clip-path="url(#c{int(level*100)}{w})"/><rect x="32" y="6" width="36" height="7" rx="3.5" fill="{lid}"/></svg>'''
def top(done):
    return f'<div class="row" style="gap:12px"><div class="x">✕</div><div class="bar"><i style="width:{done}%"></i></div></div>'
def tiles(word,size=64,cls="amber"):
    return '<div class="row" style="gap:6px;justify-content:center">'+''.join(f'<div class="tile p3 {cls}" style="width:{size}px;height:{size}px;font-size:{size*0.62}px;box-shadow:0 5px 0 var(--e)">{c}</div>' for c in word)+'</div>'

S={}
S["1-read"]=("@@h1@@","@@s1@@","#F0B23E","#F0B23E",
 top(34)+'<div class="t">@@read@@</div><div class="card">'+tiles("მამა")+f'<div class="row" style="gap:12px;justify-content:center;margin-top:18px"><div class="btn p3 sky" style="width:52px;height:52px;border-radius:26px;box-shadow:0 5px 0 var(--e);margin:0">{SPK}</div><div style="font-size:30px;font-weight:700;letter-spacing:1.5px">mama</div></div></div>'
 '<div style="font-size:22px;font-weight:700;margin-top:20px">@@means@@</div><div class="row" style="gap:14px;margin-top:14px"><div class="btn p3 vine" style="flex:1;height:120px;font-size:19px">@@father@@</div><div class="btn p3 raised" style="flex:1;height:120px;font-size:19px">@@mother@@</div></div>'
 '<div class="foot"><div style="font-size:19px;font-weight:700;color:#4CC38A;margin-bottom:12px">@@yes@@</div><div class="btn p3 amber" style="height:66px;font-size:19px">@@next@@</div></div>')
nodes=''.join(f'<div style="display:flex;align-items:center">'+('<div style="width:18px;height:4px;background:%s;margin-bottom:22px"></div>'%("#2C8F60" if st!="l" else "#3A3044") if i else '')+f'<div style="text-align:center"><div class="ge" style="width:56px;height:56px;border-radius:28px;display:flex;align-items:center;justify-content:center;font-size:20px;background:{dict(d="#4CC38A",n="#F0B23E",l="#2C2334")[st]};box-shadow:0 5px 0 {dict(d="#2C8F60",n="#B07A14",l="#0C080F")[st]};color:{"#74677A" if st=="l" else "#15101A"}">{g}</div><div style="font-size:12px;margin-top:11px;color:{"#F0B23E" if st=="n" else "#B9ADBD"}">{i+1}</div></div></div>' for i,(g,st) in enumerate([("ამ","d"),("ის","d"),("რლ","d"),("ბუ","n"),("კქ","l"),("გვ","l")]))
S["2-home"]=("@@h2@@","@@s2@@","#A58BFF","#A58BFF",
 '<div class="row" style="justify-content:space-between"><div class="row" style="gap:10px"><div class="tile p3 amber" style="width:44px;height:44px;border-radius:14px;font-size:26px;box-shadow:0 5px 0 var(--e)">@@initial@@</div><div style="font-size:16px;font-weight:700">@@profile@@</div></div><div class="chip" style="color:#4CC38A">@@table@@</div></div>'
 f'<div style="text-align:center;margin-top:8px">{qv(0.30,150)}<div style="margin-top:2px"><span style="font-size:40px;font-weight:700;color:#F0B23E">10</span> <span style="font-size:22px;font-weight:700;color:#B9ADBD">/ 33</span></div><div class="lab" style="margin-top:4px">@@harvested@@</div></div>'
 f'<div style="display:flex;margin-top:18px;overflow:hidden">{nodes}</div>'
 f'<div class="row" style="margin-top:14px;height:64px;border-radius:20px;background:#2C2334;border:2.5px solid #F0B23E;padding:0 14px;gap:10px">{qv(0.8,38,"#B07A14","#F0B23E","#F4EEF0")}<div style="font-size:16px;font-weight:700;flex:1">@@ready@@</div><div style="color:#F0B23E;font-weight:700;font-size:20px">›</div></div>'
 '<div class="btn p3 amber" style="height:66px;font-size:19px;margin-top:20px;gap:12px">@@lesson4@@ <span class="ge" style="font-size:24px">ბ უ</span></div>'
 '<div class="row" style="justify-content:space-between;margin-top:22px"><div style="font-size:16px;font-weight:700">@@sentences@@</div><div style="font-size:15px;font-weight:700;color:#A58BFF">1 / 9</div></div>'
 '<div class="row" style="margin-top:10px;height:58px;border-radius:18px;background:#211A28;border:2px solid #A58BFF;padding:0 12px;gap:12px"><div style="width:36px;height:36px;border-radius:18px;background:#A58BFF"></div><div style="flex:1"><div class="ge" style="font-size:18px;font-weight:600">სად არის …?</div><div style="font-size:12px" class="muted">@@whereis@@</div></div><div style="color:#A58BFF;font-weight:700">›</div></div>')
S["3-cellar"]=("@@h3@@","@@s3@@","#F0627E","#F0627E",
 top(40)+'<div class="card" style="margin-top:20px;padding:26px 16px 30px"><div class="lab">@@nohints@@</div><div style="font-size:40px;font-weight:700;margin-top:18px">@@wine@@</div>'
 f'<div style="margin-top:22px">{qv(0.9,170,"#4A3D55","#6B52C9","#A58BFF")}</div><div class="lab" style="margin-top:18px">@@word2@@</div></div>'
 '<div class="foot"><div class="btn p3 violet" style="height:58px;font-size:16px;border-radius:20px;box-shadow:0 6px 0 var(--e);margin-bottom:20px">●&nbsp;&nbsp;@@record@@</div><div class="btn p3 amber" style="height:66px;font-size:19px">@@lift@@</div></div>')
sl=''.join(f'<div class="ge" style="width:38px;height:52px;border-radius:12px;background:#15101A;display:flex;align-items:center;justify-content:center;font-size:30px;color:#F0B23E;position:relative">{c}'+('' if c!=' ' else '<i style="position:absolute;left:8px;right:8px;bottom:8px;height:3px;border-radius:2px;background:#4A3D55"></i>')+'</div>' for c in "მადლ   ")
tl=''.join(f'<div class="btn p3 raised ge" style="height:78px;font-size:34px;border-radius:20px;box-shadow:0 7px 0 var(--e);opacity:{op}">{c}</div>' for c,op in [("ო",1),("ლ",.18),("ბ",1),("მ",.18),("ა",1),("დ",.18),("რ",1),("ა",.18),("ნ",1)])
S["4-spell"]=("@@h4@@","@@s4@@","#4CC38A","#4CC38A",
 top(62)+'<div class="t">@@spell@@</div>'+f'<div class="card"><div class="row" style="gap:12px;justify-content:center"><div style="font-size:26px;font-weight:700">@@thanks@@</div><div class="btn p3 sky" style="width:44px;height:44px;border-radius:22px;box-shadow:0 5px 0 var(--e);margin:0">{SPK}</div></div><div class="row" style="gap:6px;justify-content:center;margin-top:16px">{sl}</div><div style="height:22px;margin-top:14px"></div></div>'
 f'<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:17px 10px;margin-top:20px">{tl}</div>'
 '<div class="foot"><div style="font-size:19px;font-weight:700;color:#B9ADBD;margin-bottom:12px">@@inorder@@</div><div class="btn p3 amber" style="height:66px;font-size:19px;opacity:.4">@@next@@</div></div>')
opts=''.join(f'<div class="btn p3 {cls} ge" style="height:66px;font-size:28px;font-weight:600;border-radius:24px;box-shadow:0 7px 0 var(--e);margin-bottom:19px">{w}</div>' for w,cls in [("არის","raised"),("მინდა","vine"),("ვარ","raised")])
S["5-sentence"]=("@@h5@@","@@s5@@","#62B0FF","#62B0FF",
 top(48)+'<div class="t">@@sayit@@</div>'+f'<div class="card" style="padding:24px 14px"><div style="font-size:22px;font-weight:700" class="muted">@@coffee@@</div><div class="ge" style="font-size:34px;margin-top:16px">ყავა <span style="color:#4CC38A">მინდა</span></div><div class="row" style="gap:12px;justify-content:center;margin-top:16px"><div class="btn p3 sky" style="width:44px;height:44px;border-radius:22px;box-shadow:0 5px 0 var(--e);margin:0">{SPK}</div><div style="font-size:19px;font-weight:700;letter-spacing:1px">q’ava minda</div></div></div><div style="margin-top:20px">{opts}</div>'
 '<div class="foot"><div style="font-size:19px;font-weight:700;color:#4CC38A;margin-bottom:12px">@@thatsit@@</div><div class="btn p3 amber" style="height:66px;font-size:19px">@@next@@</div></div>')
S["6-name"]=("@@h6@@","@@s6@@","#F0B23E","#F0B23E",
 top(100)+'<div class="t">@@name@@</div><div style="height:68px;border-radius:22px;background:#211A28;border:2.5px solid #F0B23E;margin-top:18px;display:flex;align-items:center;padding:0 20px;font-size:26px;font-weight:700">@@person@@</div>'
 '<div class="card" style="margin-top:18px;height:330px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:22px"><div class="lab">@@ingeorgian@@</div>'+'@@NAMETILES@@'+'<div style="font-size:17px;font-weight:700;color:#F0B23E;line-height:1.35">@@cantread@@</div></div>'
 '<div class="foot"><div class="btn p3 amber" style="height:66px;font-size:19px">@@start@@</div></div>')

# Headlines, sub-lines and the few mock-up words that are not app strings. h6/s6 is the name screen.
HEAD = {
 "en": dict(
  h1="Read Georgian in your <b>first minute</b>", s1="Four letters in, you read a real word.",
  h2="No streaks. Your words <b>rest like wine.</b>", s2="Each lesson is sealed in a qvevri and comes back when it is time to recall it.",
  h3="Say it <b>before</b> you see it", s3="Open a rested jar and recall every word with no hints. Record yourself and compare.",
  h4="Spell it, match it, <b>hear it, trace it</b>", s4="Practice changes from round to round, so no two lessons feel the same.",
  h5="Real sentences from <b>letters you know</b>", s5="Short sentences, each built only from what you have already learned.",
  h6="See your name in <b>Georgian</b>", s6="Its letters light up one by one as you learn them.",
  word2="WORD 2 OF 5", person="Nino", glyphs="ნინო"),
 "tr": dict(
  h1="İlk dakikada <b>Gürcüce oku</b>", s1="Dört harf öğren, gerçek bir kelime oku.",
  h2="Kelimelerin <b>şarap gibi dinlenir</b>", s2="Seri baskısı yok. Her ders bir küpe mühürlenir, hatırlama zamanı gelince geri döner.",
  h3="Görmeden <b>önce söyle</b>", s3="Dinlenmiş küpü aç, her kelimeyi ipucu olmadan hatırla. Kendini kaydet, karşılaştır.",
  h4="Yaz, eşleştir, <b>dinle, üzerinden geç</b>", s4="Alıştırmalar her turda değişir, hiçbir ders diğerinin aynısı değil.",
  h5="Bildiğin harflerden <b>gerçek cümleler</b>", s5="Kısa cümleler, hepsi yalnızca öğrendiklerinden kurulu.",
  h6="Adını <b>Gürcüce</b> gör", s6="Harfleri öğrendikçe tek tek yanar.",
  word2="KELİME 2 / 5", person="Ayşe", glyphs="აიშე"),
 "ru": dict(
  h1="Грузинский <b>с первой минуты</b>", s1="Четыре буквы, и ты уже читаешь настоящее слово.",
  h2="Слова <b>зреют, как вино</b>", s2="Без серий. Урок запечатан в кувшин и вернётся, когда пора вспомнить.",
  h3="Скажи, <b>прежде чем увидишь</b>", s3="Открой настоявшийся кувшин и вспомни слова без подсказок. Запиши себя и сравни.",
  h4="Собери, сопоставь, <b>послушай, обведи</b>", s4="Упражнения меняются от раунда к раунду, уроки не повторяются.",
  h5="Настоящие фразы <b>из знакомых букв</b>", s5="Короткие фразы, только из уже изученного.",
  h6="Твоё имя <b class=\"nw\">по-грузински</b>", s6="Буквы загораются одна за другой, по мере изучения.",
  word2="СЛОВО 2 ИЗ 5", person="Ирина", glyphs="ირინა"),
 "it": dict(
  h1="Leggi il georgiano <b>dal primo minuto</b>", s1="Quattro lettere e leggi già una parola vera.",
  h2="Niente serie. Le parole <b>riposano come il vino.</b>", s2="Ogni lezione viene sigillata in un qvevri e torna quando è ora di ricordarla.",
  h3="Dillo <b>prima</b> di vederlo", s3="Apri un'anfora riposata e ricorda ogni parola senza aiuti. Registrati e confronta.",
  h4="Componi, abbina, <b>ascolta, ripassa</b>", s4="Gli esercizi cambiano a ogni giro: nessuna lezione è uguale all'altra.",
  h5="Frasi vere con <b>lettere che conosci</b>", s5="Frasi brevi, costruite solo con ciò che hai già imparato.",
  h6="Il tuo nome <b>in georgiano</b>", s6="Le sue lettere si accendono una a una mentre le impari.",
  word2="PAROLA 2 DI 5", person="Giulia", glyphs="ჯულია"),
 "es": dict(
  h1="Lee georgiano <b>en tu primer minuto</b>", s1="Con cuatro letras ya lees una palabra real.",
  h2="Sin rachas. Tus palabras <b>reposan como el vino.</b>", s2="Cada lección se sella en un qvevri y vuelve cuando toca recordarla.",
  h3="Dilo <b>antes</b> de verlo", s3="Abre una tinaja reposada y recuerda cada palabra sin pistas. Grábate y compara.",
  h4="Deletrea, une, <b>escucha, traza</b>", s4="La práctica cambia en cada ronda: ninguna lección se repite.",
  h5="Frases reales con <b>letras que conoces</b>", s5="Frases cortas, hechas solo con lo que ya aprendiste.",
  h6="Tu nombre <b>en georgiano</b>", s6="Sus letras se iluminan una a una mientras las aprendes.",
  word2="PALABRA 2 DE 5", person="José", glyphs="ხოსე"),
 "de": dict(
  h1="Georgisch lesen <b>ab der ersten Minute</b>", s1="Vier Buchstaben, und du liest ein echtes Wort.",
  h2="Keine Serien. Deine Wörter <b>reifen wie Wein.</b>", s2="Jede Lektion wird in einem Qvevri versiegelt und kommt zurück, wenn es Zeit zum Erinnern ist.",
  h3="Sag es, <b>bevor</b> du es siehst", s3="Öffne einen gereiften Krug und erinnere dich ohne Hilfe an jedes Wort. Nimm dich auf und vergleiche.",
  h4="Bilden, verbinden, <b>hören, nachzeichnen</b>", s4="Die Übungen wechseln von Runde zu Runde, keine Lektion gleicht der anderen.",
  h5="Echte Sätze aus <b>Buchstaben, die du kennst</b>", s5="Kurze Sätze, nur aus dem, was du schon gelernt hast.",
  h6="Dein Name <b>auf Georgisch</b>", s6="Seine Buchstaben leuchten nacheinander auf, während du sie lernst.",
  word2="WORT 2 VON 5", person="Lena", glyphs="ლენა"),
 "uk": dict(
  h1="Грузинська <b>з першої хвилини</b>", s1="Чотири літери, і ти вже читаєш справжнє слово.",
  h2="Слова <b>визрівають, як вино</b>", s2="Без серій. Урок запечатують у глечик, і він повертається, коли час пригадати.",
  h3="Скажи, <b>перш ніж побачиш</b>", s3="Відкрий глечик, що настоявся, і пригадай слова без підказок. Запиши себе й порівняй.",
  h4="Склади, зістав, <b>послухай, обведи</b>", s4="Вправи змінюються від раунду до раунду, уроки не повторюються.",
  h5="Справжні фрази <b>зі знайомих літер</b>", s5="Короткі фрази лише з уже вивченого.",
  h6="Твоє ім'я <b class=\"nw\">грузинською</b>", s6="Літери засвічуються одна за одною, щойно ти їх вивчаєш.",
  word2="СЛОВО 2 З 5", person="Ольга", glyphs="ოლჰა"),
}
LANGS = ["tr", "ru", "it", "es", "de", "uk"]
LOC = {}
for _name in ("ui", "content"):
    LOC.update(json.load(open(os.path.join(ROOT, "Localization", f"{_name}.json"), encoding="utf-8")))
# Mock-up token -> the app's English string (the key in Localization/*.json).
APP = dict(read="Read it out loud", means="It means…", father="father", mother="mother", next="Next",
           profile="Profile", harvested="LETTERS HARVESTED", sentences="Sentences", whereis="Where is…?",
           nohints="NO HINTS · SAY IT IN GEORGIAN", wine="wine", record="Record yourself (optional)",
           lift="I said it · lift the lid", spell="Spell it", thanks="thank you", inorder="Tap the letters in order",
           sayit="Say it in Georgian", coffee="I want coffee", thatsit="That's it.", name="What’s your name?",
           ingeorgian="IN GEORGIAN", cantread="You can’t read it yet.\nGive it 3 minutes.", start="Start lesson 1")


def app(lang, key, *args):
    text = key if lang == "en" else LOC[key][LANGS.index(lang)]
    for n, arg in enumerate(args, 1):
        text = text.replace(f"%{n}$@", str(arg)).replace(f"%{n}$lld", str(arg))
    for arg in args:
        text = text.replace("%@", str(arg), 1).replace("%lld", str(arg), 1)
    return text


def words_for(lang):
    words = {k: app(lang, v) for k, v in APP.items()}
    words["cantread"] = words["cantread"].replace("\n", "<br>")
    words["yes"] = app(lang, "Yes. %@ is %@", '<span class="ge">მამა</span>', app(lang, "father"))
    words["table"] = app(lang, "Words learned: %lld", 12)
    words["ready"] = app(lang, "Reviews ready: %lld", 3)
    words["lesson4"] = app(lang, "Lesson %lld", 4)
    words.update(HEAD[lang])
    words["initial"] = HEAD[lang]["glyphs"][0]
    return words


# Store order: the name screen moves up to second place.
ORDER = [("1-read", "1-read"), ("6-name", "2-name"), ("2-home", "3-home"), ("3-cellar", "4-cellar"),
         ("4-spell", "5-spell"), ("5-sentence", "6-sentence")]


def render(lang):
    words = words_for(lang)
    words["NAMETILES"] = tiles(words["glyphs"], 62, "raised").replace("--i,#15101A", "--i")
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), lang)
    os.makedirs(out, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for source, name in ORDER:
            h, sub, glow, acc, body = S[source]
            html = (f'<!doctype html><meta charset="utf-8"><style>{CSS.replace("VAR", glow).replace("ACC", acc)}</style>'
                    f'<body><div class="glow"></div><div class="head"><h1>{h}</h1><div class="sub">{sub}</div></div>'
                    f'<div class="phone"><div class="scr"><div class="island"></div>{body}</div></div></body>')
            for key, value in words.items():
                html = html.replace(f"@@{key}@@", value)
            assert "@@" not in html, f"{lang} {name}: untranslated token"
            page = os.path.join(tmp, f"{name}.html")
            shot = os.path.join(tmp, f"{name}.png")
            with open(page, "w", encoding="utf-8") as handle:
                handle.write(html)
            subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
                            "--force-device-scale-factor=1", "--window-size=1320,2868", f"--screenshot={shot}",
                            f"file://{page}"], capture_output=True, check=True)
            Image.open(shot).convert("RGB").resize((1206, 2622), Image.LANCZOS).save(os.path.join(out, f"{name}.png"))
            print(lang, name)


if __name__ == "__main__":
    for lang in sys.argv[1:] or ["en", "tr", "ru", "it", "es", "de", "uk"]:
        render(lang)
