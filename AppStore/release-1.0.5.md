# Kartuli 1.0.5 — App Store Connect text

**Status (09.12.2026):** entered in App Store Connect with Kerem's approval. Version 1.0.5 is "Prepare for Submission" with build 4901, the What's New texts, the description edits, the review notes and the screenshots below. It is **not** submitted for review. The machine-readable copy is `AppStore/release-1.0.5.json`, applied by `scripts/asc_release.py` (workflow "App Store page", branches `asc/**`).

The live 1.0.4 descriptions differ from `release-1.0.3.md` (bulleted lists without full stops, a widget line), so the JSON matches the live text; where this file and the JSON differ, the JSON is what was entered.

1.0.5 changes three things the current store text describes, so these lines become wrong once 1.0.5 is live:

1. **Interface language.** The descriptions name English, Turkish and Russian (German, Ukrainian and Spanish pages say the app is in English). 1.0.5 adds Italian, Spanish, German and Ukrainian.
2. **"Your progress stays on your device."** 1.0.5 also keeps a copy in the learner's own iCloud (key-value storage). PRIVACY.md needs the same change (separate pull request).
3. **"Two recorded voices" / "the Georgian recording".** The voices are generated with Azure AI Speech. Kerem's decision (9 Dec 2026): delete the voices line in every language; the recording line is reworded.

Promotional text, name, subtitle and keywords stay as they are (108 words and 36 sentences are unchanged).

Italian and Spanish (Spain) were added by Kerem with 1.0.4; their current descriptions are not in this repo. Their lines below are written fresh: check them against the live text before replacing anything.

## What's New

English (U.S.) and English (U.K.)
```
The app now speaks Italian, Spanish, German and Ukrainian too: menus, lessons and meanings follow your iPhone's language.
Your progress is kept in your own iCloud: reinstall the app or move to a new iPhone and carry on where you stopped.
Leave a lesson halfway and pick it up later from the same step.
Restore your purchase from Profile, with a clear message when it is done.
A simpler home screen, and locked lessons now say when they open.
Italian, Spanish, German and Ukrainian names are now written correctly in Georgian letters.
```

Turkish
```
Uygulama artık İtalyanca, İspanyolca, Almanca ve Ukraynaca da: menüler, dersler ve anlamlar iPhone'unun diline göre gösterilir.
İlerlemen kendi iCloud hesabında da saklanır: uygulamayı yeniden yüklesen ya da yeni iPhone'a geçsen kaldığın yerden devam edersin.
Dersten yarıda çıkarsan sonra aynı adımdan devam edersin.
Satın alımını Profil'den geri yükleyebilirsin; işlem bitince açık bir mesaj görürsün.
Daha sade bir ana ekran; kilitli dersler ne zaman açılacaklarını söylüyor.
İtalyanca, İspanyolca, Almanca ve Ukraynaca isimler artık Gürcü harfleriyle doğru yazılıyor.
```

Russian
```
Приложение теперь также на итальянском, испанском, немецком и украинском: меню, уроки и значения слов показываются на языке вашего iPhone.
Прогресс хранится и в вашем iCloud: переустановите приложение или перейдите на новый iPhone и продолжайте с того же места.
Выйдите из урока на полпути и вернитесь позже к тому же шагу.
Восстановить покупку теперь можно в профиле, с понятным сообщением о результате.
Главный экран стал проще, а закрытые уроки показывают, когда откроются.
Итальянские, испанские, немецкие и украинские имена теперь правильно записываются грузинскими буквами.
```

German
```
Die App spricht jetzt Deutsch: Menüs, Lektionen und Bedeutungen folgen der Sprache deines iPhones. Neu sind auch Italienisch, Spanisch und Ukrainisch.
Dein Fortschritt liegt auch in deiner eigenen iCloud: Installierst du die App neu oder wechselst du das iPhone, machst du dort weiter, wo du aufgehört hast.
Verlässt du eine Lektion mittendrin, geht es später am selben Schritt weiter.
Den Kauf stellst du jetzt im Profil wieder her, mit einer klaren Meldung, wenn es geklappt hat.
Ein aufgeräumter Startbildschirm, und gesperrte Lektionen sagen, wann sie sich öffnen.
Deutsche Namen werden jetzt richtig in georgischer Schrift geschrieben.
```

Ukrainian
```
Застосунок тепер українською: меню, уроки й значення слів показуються мовою вашого iPhone. Також додано італійську, іспанську та німецьку.
Прогрес зберігається і у вашому iCloud: перевстановіть застосунок або перейдіть на новий iPhone і продовжуйте з того самого місця.
Вийдіть з уроку на півдорозі й поверніться пізніше до того самого кроку.
Відновити покупку тепер можна в профілі, з чітким повідомленням про результат.
Головний екран став простішим, а закриті уроки показують, коли відкриються.
Українські імена тепер правильно записуються грузинськими літерами.
```

Spanish (Mexico) and Spanish (Spain)
```
La app ahora está en español: menús, lecciones y significados siguen el idioma de tu iPhone. También en italiano, alemán y ucraniano.
Tu progreso también se guarda en tu propio iCloud: si reinstalas la app o cambias de iPhone, sigues donde lo dejaste.
Si sales de una lección a medias, luego continúas en el mismo paso.
Restaura tu compra desde el Perfil, con un mensaje claro cuando termine.
Una pantalla de inicio más sencilla, y las lecciones bloqueadas dicen cuándo se abren.
Los nombres en español ahora se escriben correctamente en letras georgianas.
```

Italian
```
L'app ora è in italiano: menu, lezioni e significati seguono la lingua del tuo iPhone. Anche in spagnolo, tedesco e ucraino.
I tuoi progressi sono salvati anche nel tuo iCloud: se reinstalli l'app o cambi iPhone, riprendi da dove avevi lasciato.
Se esci da una lezione a metà, poi riprendi dallo stesso passaggio.
Ripristina l'acquisto dal Profilo, con un messaggio chiaro quando è fatto.
Una schermata principale più semplice, e le lezioni bloccate dicono quando si aprono.
I nomi italiani ora si scrivono correttamente in lettere georgiane.
```

## Description: lines to replace

Each pair is "current line" then "new line"; a single line marked "Delete" is removed. Everything else in the description stays. The current lines are the ones in `release-1.0.3.md`.

### English (U.S.) and English (U.K.)
```
Menus and explanations follow your iPhone's language: English, Turkish or Russian.
Menus and explanations follow your iPhone's language: English, Turkish, Russian, German, Italian, Spanish or Ukrainian.
```
```
Record yourself and hear your voice next to the Georgian recording.
Record yourself and compare your voice with the Georgian one.
```
```
No account, no ads, no tracking. Your progress stays on your device. Voice takes never leave it.
No account, no ads, no tracking. Your progress stays on your device and in your own iCloud. Voice takes never leave the device.
```
```
Two recorded voices, female and male.
```
Delete this line (and the empty line before it).

### Turkish
```
Menüler ve açıklamalar iPhone'unun dilinde: Türkçe, İngilizce veya Rusça.
Menüler ve açıklamalar iPhone'unun dilinde: Türkçe, İngilizce, Rusça, Almanca, İtalyanca, İspanyolca veya Ukraynaca.
```
```
Kendi sesini kaydet ve Gürcüce kaydın yanında dinle.
Kendi sesini kaydet ve Gürcüce sesle karşılaştır.
```
```
Hesap yok, reklam yok, takip yok. İlerlemen cihazında kalır. Ses kayıtların cihazdan çıkmaz.
Hesap yok, reklam yok, takip yok. İlerlemen cihazında ve kendi iCloud hesabında kalır. Ses kayıtların cihazdan çıkmaz.
```
```
Kadın ve erkek olmak üzere iki kayıtlı ses.
```
Delete this line (and the empty line before it).

### Russian
```
Kartuli учит читать и говорить по-грузински с нуля, уроками по три-четыре минуты. Меню и пояснения — на языке вашего iPhone: русском, английском или турецком.
Kartuli учит читать и говорить по-грузински с нуля, уроками по три-четыре минуты. Меню и пояснения — на языке вашего iPhone: русском, украинском, английском, немецком, итальянском, испанском или турецком.
```
```
Запишите себя и сравните свой голос с грузинской записью.
Запишите себя и сравните свой голос с грузинским.
```
```
Без аккаунта, без рекламы, без отслеживания. Прогресс хранится на устройстве. Записи голоса его не покидают.
Без аккаунта, без рекламы, без отслеживания. Прогресс хранится на устройстве и в вашем iCloud. Записи голоса не покидают устройство.
```
```
Два записанных голоса: женский и мужской.
```
Delete this line (and the empty line before it).

### German
```
Kartuli bringt dir bei, Georgisch von null an zu lesen und auszusprechen, in Lektionen von drei bis vier Minuten. Die App selbst ist auf Englisch (außerdem auf Türkisch und Russisch); die Wörter erklären sich über Bild, Ton und Übung.
Kartuli bringt dir bei, Georgisch von null an zu lesen und auszusprechen, in Lektionen von drei bis vier Minuten. Menüs und Erklärungen folgen der Sprache deines iPhones: Deutsch, Englisch, Italienisch, Spanisch, Ukrainisch, Türkisch oder Russisch.
```
```
Nimm dich auf und höre deine Stimme neben der georgischen Aufnahme.
Nimm dich auf und vergleiche deine Stimme mit der georgischen.
```
```
Kein Konto, keine Werbung, kein Tracking. Dein Fortschritt bleibt auf deinem Gerät. Sprachaufnahmen verlassen es nie.
Kein Konto, keine Werbung, kein Tracking. Dein Fortschritt bleibt auf deinem Gerät und in deiner eigenen iCloud. Sprachaufnahmen verlassen das Gerät nie.
```
```
Zwei aufgenommene Stimmen, weiblich und männlich.
```
Delete this line (and the empty line before it).

### Ukrainian
```
Kartuli вчить читати й вимовляти грузинською з нуля, уроками по три-чотири хвилини. Інтерфейс застосунку англійською мовою (також доступні турецька та російська).
Kartuli вчить читати й вимовляти грузинською з нуля, уроками по три-чотири хвилини. Меню й пояснення — мовою вашого iPhone: українською, англійською, німецькою, італійською, іспанською, турецькою або російською.
```
```
Запишіть себе й порівняйте свій голос із грузинським записом.
Запишіть себе й порівняйте свій голос із грузинським.
```
```
Без облікового запису, без реклами, без стеження. Прогрес зберігається на пристрої. Записи голосу його не залишають.
Без облікового запису, без реклами, без стеження. Прогрес зберігається на пристрої та у вашому iCloud. Записи голосу не залишають пристрій.
```
```
Два записані голоси: жіночий і чоловічий.
```
Delete this line (and the empty line before it).

### Spanish (Mexico)
```
Kartuli te enseña a leer y pronunciar georgiano desde cero, con lecciones de tres a cuatro minutos. La app está en inglés (también en turco y ruso).
Kartuli te enseña a leer y pronunciar georgiano desde cero, con lecciones de tres a cuatro minutos. Los menús y las explicaciones siguen el idioma de tu iPhone: español, inglés, italiano, alemán, ucraniano, turco o ruso.
```
```
Grábate y escucha tu voz junto a la grabación en georgiano.
Grábate y compara tu voz con la georgiana.
```
```
Sin cuenta, sin anuncios, sin seguimiento. Tu progreso se queda en tu dispositivo. Las grabaciones de voz nunca salen de él.
Sin cuenta, sin anuncios, sin seguimiento. Tu progreso se queda en tu dispositivo y en tu propio iCloud. Las grabaciones de voz nunca salen del dispositivo.
```
```
Dos voces grabadas, femenina y masculina.
```
Delete this line (and the empty line before it).

### Spanish (Spain) (from the live text)
```
Los menús y las explicaciones siguen el idioma de tu iPhone: inglés, turco o ruso.
Los menús y las explicaciones siguen el idioma de tu iPhone: español, inglés, italiano, alemán, ucraniano, turco o ruso.
```
```
Grábate y escucha tu voz junto a la grabación en georgiano
Grábate y compara tu voz con la georgiana
```
```
Tu progreso se queda en tu dispositivo. Las grabaciones de voz nunca salen de él.
Tu progreso se queda en tu dispositivo y en tu propio iCloud. Las grabaciones de voz nunca salen del dispositivo.
```
```
Dos voces grabadas, femenina y masculina.
```
Delete this line (and the empty line before it).

### Italian (from the live text)
```
Menu e spiegazioni seguono la lingua del tuo iPhone: inglese, turco o russo.
Menu e spiegazioni seguono la lingua del tuo iPhone: italiano, inglese, spagnolo, tedesco, ucraino, turco o russo.
```
```
Registrati e ascolta la tua voce accanto alla registrazione in georgiano
Registrati e confronta la tua voce con quella georgiana
```
```
I tuoi progressi restano sul dispositivo. Le registrazioni vocali non lo lasciano mai.
I tuoi progressi restano sul dispositivo e nel tuo iCloud. Le registrazioni vocali non lasciano mai il dispositivo.
```
```
Due voci registrate, femminile e maschile.
```
Delete this line (and the empty line before it).

## Notes for App Review (replace the current notes)
```
Kartuli teaches the Georgian alphabet, 108 words and 36 sentences. No account or sign-in is needed.

- Microphone: used only in the "cellar" when the user taps "Record yourself (optional)". The take is a temporary local file, never uploaded, erased on the next word and when the screen closes.
- Notifications: local only, to say that a jar is ready to open. The request appears after the first lesson is finished.
- iCloud: progress is mirrored to the user's own iCloud key-value storage so it survives a reinstall or a new iPhone. Nothing is sent to us.
- In-app purchase: one non-consumable, "Kartuli Full". The paywall appears when a locked lesson is tapped (lesson 4 on Home after finishing lesson 3) and from Profile. "Restore purchase" is on the paywall and in Profile.
- All audio was generated with Azure AI Speech and is bundled in the app. Apart from StoreKit and iCloud key-value storage, the app makes no network requests.
```

## App privacy label

Stays "Data Not Collected". Varsayım: progress in the user's own iCloud is not data collected by the developer (we cannot read it).

## Screenshots (uploaded to the 1.0.5 page, APP_IPHONE_61 set as in 1.0.4)

`AppStore/screenshots/<lang>/`, 1206x2622, for the 6.9-inch slot. Regenerate with `python3 AppStore/screenshots/generate.py`.

| Localization | Folder |
|---|---|
| English (U.S.), English (U.K.) | `en` |
| Turkish | `tr` |
| Russian | `ru` |
| Italian | `it` |
| Spanish (Mexico), Spanish (Spain) | `es` |
| German | `de` |
| Ukrainian | `uk` |

Changes from the 1.0.3 set:
- Italian, Spanish, German and Ukrainian get their own images (they showed the English ones).
- Order: read, **your name** (was 6th), home, cellar, spell, sentences.
- Words inside the phone come from the app's own translations, so they match 1.0.5.
- Home matches 1.0.5: labelled Profile, "Words learned: 12", "Reviews ready: 3", sentences 1 / 9 (was "12 on the table", "3 qvevri ready", 1 / 5).
- No headline mentions recorded voices.

## Before submitting

- Build 4901 is selected.
- Submit only after Kerem's approval.
