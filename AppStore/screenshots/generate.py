import os, subprocess
F=os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "Kartuli", "Fonts")
CSS=f"""
@font-face{{font-family:G;src:url('file://{F}/NotoSerifGeorgian.ttf');font-weight:100 900}}
@font-face{{font-family:S;src:url('file://{F}/SpaceGrotesk.ttf');font-weight:300 700}}
*{{box-sizing:border-box;margin:0;padding:0}}
body{{width:1320px;height:2868px;background:#15101A;overflow:hidden;font-family:S;color:#F4EEF0;position:relative}}
.glow{{position:absolute;left:50%;top:-420px;width:1700px;height:1300px;margin-left:-850px;border-radius:50%;background:radial-gradient(closest-side,VAR 0%,rgba(21,16,26,0) 70%);opacity:.34}}
h1{{position:absolute;left:96px;right:96px;top:150px;font-size:118px;line-height:1.04;font-weight:700;letter-spacing:-2px;text-align:center}}
h1 b{{color:ACC;font-weight:700}}
.sub{{position:absolute;left:120px;right:120px;top:470px;text-align:center;font-size:46px;font-weight:500;color:#B9ADBD;line-height:1.25}}
.phone{{position:absolute;left:50%;top:690px;width:433px;margin-left:-216.5px;transform:scale(2.6);transform-origin:top center;border-radius:62px;background:#0C080F;padding:20px;box-shadow:0 0 0 2px #4A3D55,0 30px 80px rgba(0,0,0,.6)}}
.scr{{width:393px;height:852px;border-radius:44px;background:#15101A;overflow:hidden;position:relative;padding:62px 24px 0}}
.island{{position:absolute;left:50%;top:12px;width:120px;height:34px;margin-left:-60px;border-radius:20px;background:#000}}
.ge{{font-family:G;font-weight:700}}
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
S["1-read"]=("Read Georgian in your <b>first minute</b>","Four letters in, you read a real word.","#F0B23E","#F0B23E",
 top(34)+'<div class="t">Read it out loud</div><div class="card">'+tiles("მამა")+f'<div class="row" style="gap:12px;justify-content:center;margin-top:18px"><div class="btn p3 sky" style="width:52px;height:52px;border-radius:26px;box-shadow:0 5px 0 var(--e);margin:0">{SPK}</div><div style="font-size:30px;font-weight:700;letter-spacing:1.5px">mama</div></div></div>'
 '<div style="font-size:22px;font-weight:700;margin-top:20px">It means…</div><div class="row" style="gap:14px;margin-top:14px"><div class="btn p3 vine" style="flex:1;height:120px;font-size:19px">father</div><div class="btn p3 raised" style="flex:1;height:120px;font-size:19px">mother</div></div>'
 '<div class="foot"><div style="font-size:19px;font-weight:700;color:#4CC38A;margin-bottom:12px">Yes. <span class="ge">მამა</span> is father</div><div class="btn p3 amber" style="height:66px;font-size:19px">Next</div></div>')
nodes=''.join(f'<div style="display:flex;align-items:center">'+('<div style="width:18px;height:4px;background:%s;margin-bottom:22px"></div>'%("#2C8F60" if st!="l" else "#3A3044") if i else '')+f'<div style="text-align:center"><div class="ge" style="width:56px;height:56px;border-radius:28px;display:flex;align-items:center;justify-content:center;font-size:20px;background:{dict(d="#4CC38A",n="#F0B23E",l="#2C2334")[st]};box-shadow:0 5px 0 {dict(d="#2C8F60",n="#B07A14",l="#0C080F")[st]};color:{"#74677A" if st=="l" else "#15101A"}">{g}</div><div style="font-size:12px;margin-top:11px;color:{"#F0B23E" if st=="n" else "#B9ADBD"}">{i+1}</div></div></div>' for i,(g,st) in enumerate([("ამ","d"),("ის","d"),("რლ","d"),("ბუ","n"),("კქ","l"),("გვ","l")]))
S["2-home"]=("No streaks. Your words <b>rest like wine.</b>","Each lesson is sealed in a qvevri and comes back when it is time to recall it.","#A58BFF","#A58BFF",
 '<div class="row" style="justify-content:space-between"><div class="tile p3 amber" style="width:44px;height:44px;border-radius:14px;font-size:26px;box-shadow:0 5px 0 var(--e)">ნ</div><div class="chip" style="color:#4CC38A">12 on the table</div></div>'
 f'<div style="text-align:center;margin-top:8px">{qv(0.30,150)}<div style="margin-top:2px"><span style="font-size:40px;font-weight:700;color:#F0B23E">10</span> <span style="font-size:22px;font-weight:700;color:#B9ADBD">/ 33</span></div><div class="lab" style="margin-top:4px">LETTERS HARVESTED</div></div>'
 f'<div style="display:flex;margin-top:18px;overflow:hidden">{nodes}</div>'
 f'<div class="row" style="margin-top:14px;height:64px;border-radius:20px;background:#2C2334;border:2.5px solid #F0B23E;padding:0 14px;gap:10px">{qv(0.8,38,"#B07A14","#F0B23E","#F4EEF0")}<div style="font-size:16px;font-weight:700;flex:1">3 qvevri ready to open</div><div style="color:#F0B23E;font-weight:700;font-size:20px">›</div></div>'
 '<div class="btn p3 amber" style="height:66px;font-size:19px;margin-top:20px;gap:12px">Lesson 4 <span class="ge" style="font-size:24px">ბ უ</span></div>'
 '<div class="row" style="justify-content:space-between;margin-top:22px"><div style="font-size:16px;font-weight:700">Sentences</div><div style="font-size:15px;font-weight:700;color:#A58BFF">1 / 5</div></div>'
 '<div class="row" style="margin-top:10px;height:58px;border-radius:18px;background:#211A28;border:2px solid #A58BFF;padding:0 12px;gap:12px"><div style="width:36px;height:36px;border-radius:18px;background:#A58BFF"></div><div style="flex:1"><div class="ge" style="font-size:18px;font-weight:600">სად არის …?</div><div style="font-size:12px" class="muted">Where is…?</div></div><div style="color:#A58BFF;font-weight:700">›</div></div>')
S["3-cellar"]=("Say it <b>before</b> you see it","Open a rested jar and recall every word with no hints. Record yourself and compare.","#F0627E","#F0627E",
 top(40)+'<div class="card" style="margin-top:20px;padding:26px 16px 30px"><div class="lab">NO HINTS · SAY IT IN GEORGIAN</div><div style="font-size:40px;font-weight:700;margin-top:18px">wine</div>'
 f'<div style="margin-top:22px">{qv(0.9,170,"#4A3D55","#6B52C9","#A58BFF")}</div><div class="lab" style="margin-top:18px">WORD 2 OF 5</div></div>'
 '<div class="foot"><div class="btn p3 violet" style="height:58px;font-size:16px;border-radius:20px;box-shadow:0 6px 0 var(--e);margin-bottom:20px">●&nbsp;&nbsp;Record yourself (optional)</div><div class="btn p3 amber" style="height:66px;font-size:19px">I said it · lift the lid</div></div>')
sl=''.join(f'<div class="ge" style="width:38px;height:52px;border-radius:12px;background:#15101A;display:flex;align-items:center;justify-content:center;font-size:30px;color:#F0B23E;position:relative">{c}'+('' if c!=' ' else '<i style="position:absolute;left:8px;right:8px;bottom:8px;height:3px;border-radius:2px;background:#4A3D55"></i>')+'</div>' for c in "მადლ   ")
tl=''.join(f'<div class="btn p3 raised ge" style="height:78px;font-size:34px;border-radius:20px;box-shadow:0 7px 0 var(--e);opacity:{op}">{c}</div>' for c,op in [("ო",1),("ლ",.18),("ბ",1),("მ",.18),("ა",1),("დ",.18),("რ",1),("ა",.18),("ნ",1)])
S["4-spell"]=("Spell it, match it, <b>hear it, trace it</b>","Practice changes from round to round, so no two lessons feel the same.","#4CC38A","#4CC38A",
 top(62)+'<div class="t">Spell it</div>'+f'<div class="card"><div class="row" style="gap:12px;justify-content:center"><div style="font-size:26px;font-weight:700">thank you</div><div class="btn p3 sky" style="width:44px;height:44px;border-radius:22px;box-shadow:0 5px 0 var(--e);margin:0">{SPK}</div></div><div class="row" style="gap:6px;justify-content:center;margin-top:16px">{sl}</div><div style="height:22px;margin-top:14px"></div></div>'
 f'<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:17px 10px;margin-top:20px">{tl}</div>'
 '<div class="foot"><div style="font-size:19px;font-weight:700;color:#B9ADBD;margin-bottom:12px">Tap the letters in order</div><div class="btn p3 amber" style="height:66px;font-size:19px;opacity:.4">Next</div></div>')
opts=''.join(f'<div class="btn p3 {cls} ge" style="height:66px;font-size:28px;font-weight:600;border-radius:24px;box-shadow:0 7px 0 var(--e);margin-bottom:19px">{w}</div>' for w,cls in [("არის","raised"),("მინდა","vine"),("ვარ","raised")])
S["5-sentence"]=("Real sentences from <b>letters you know</b>","Nineteen short sentences, each built only from what you have already learned.","#62B0FF","#62B0FF",
 top(48)+'<div class="t">Say it in Georgian</div>'+f'<div class="card" style="padding:24px 14px"><div style="font-size:22px;font-weight:700" class="muted">I want coffee</div><div class="ge" style="font-size:34px;margin-top:16px">ყავა <span style="color:#4CC38A">მინდა</span></div><div class="row" style="gap:12px;justify-content:center;margin-top:16px"><div class="btn p3 sky" style="width:44px;height:44px;border-radius:22px;box-shadow:0 5px 0 var(--e);margin:0">{SPK}</div><div style="font-size:19px;font-weight:700;letter-spacing:1px">q’ava minda</div></div></div><div style="margin-top:20px">{opts}</div>'
 '<div class="foot"><div style="font-size:19px;font-weight:700;color:#4CC38A;margin-bottom:12px">That’s it.</div><div class="btn p3 amber" style="height:66px;font-size:19px">Next</div></div>')
S["6-name"]=("See your name in <b>Georgian</b>","Its letters light up one by one as you learn them.","#F0B23E","#F0B23E",
 top(100)+'<div class="t">What’s your name?</div><div style="height:68px;border-radius:22px;background:#211A28;border:2.5px solid #F0B23E;margin-top:18px;display:flex;align-items:center;padding:0 20px;font-size:26px;font-weight:700">Nino</div>'
 '<div class="card" style="margin-top:18px;height:330px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:22px"><div class="lab">IN GEORGIAN</div>'+tiles("ნინო",62,"raised").replace('--i,#15101A','--i').replace('class="tile p3 raised"','class="tile p3 raised" data-n')+'<div style="font-size:17px;font-weight:700;color:#F0B23E;line-height:1.35">You can’t read it yet.<br>Give it 3 minutes.</div></div>'
 '<div class="foot"><div class="btn p3 amber" style="height:66px;font-size:19px">Start lesson 1</div></div>')
for name,(h,sub,glow,acc,body) in S.items():
    html=f'<!doctype html><meta charset="utf-8"><style>{CSS.replace("VAR",glow).replace("ACC",acc)}</style><body><div class="glow"></div><h1>{h}</h1><div class="sub">{sub}</div><div class="phone"><div class="scr"><div class="island"></div>{body}</div></div></body>'
    open(f"{name}.html","w").write(html)
    subprocess.run(["google-chrome","--headless=new","--no-sandbox","--disable-gpu","--hide-scrollbars","--force-device-scale-factor=1",f"--window-size=1320,2868",f"--screenshot={os.getcwd()}/{name}.png",f"file://{os.getcwd()}/{name}.html"],capture_output=True)
    print(name, os.path.exists(f"{name}.png"))
