# Arama sonucu kartı: taslak (29.12.2026)

Kerem'in onayıyla hazırlanan taslak. App Store Connect'te hiçbir şey değişmedi; `release-*.json` dosyaları hâlâ `v4` ekran görüntülerini gösteriyor. Görseller: `screenshots/v5/en-before-after.png` (şu anki kart ve taslak yan yana), `screenshots/v5/en-search.png` (açık ve koyu tema), `screenshots/v5/en/1.png` ile `8.png` arası (tam set). Üreten betik: `screenshots/v5.py`.

Kapsam: İngilizce (en-US). Aynı İngilizce ekran görüntüleri fr-FR, pt-BR ve 1.1.2 ile gelecek he, pl, ko, vi, zh-Hant, zh-Hans, ar sayfalarında da gösteriliyor. Diğer 6 dil, yön seçildikten sonra yapılacak.

## 1. Durum

- İletilen veri: 26.12.2026'ya kadar 1.281 gösterim, 43 tıklama, %3,4. Hangi döneme ait olduğu bu taslakta bilinmiyor.
- `release-1.1.2.md` içindeki App Store Connect verisiyle (23.12'ye kadar 90 gün) örtüşmüyor: orada 1.410 gösterim, 234 sayfa görüntüleme (%16,6), 63 indirme (gösterimin %4,5'i) var. Sayfa görüntülemelerinin tamamı aramadan geliyor.
- Varsayım: %3,4 gösterim → indirme dokunuşu oranı; sayfaya geçiş oranı değil. Hangisi olduğu teyit edilmeli. İki oranı da etkileyen şey aynı: kartta görünen ad, alt başlık ve ilk 3 ekran görüntüsü. Aramada GET butonu kartın üstünde olduğu için indirme sayfa açılmadan da gelebiliyor.
- Şu anki kart (1.0.9'dan beri):
  - Ad: `Kvi: Learn Georgian Alphabet` (28)
  - Alt başlık: `Read & speak in 4-min lessons` (29)
  - İlk 3 ekran: "Read Georgian in one minute." / "Write your name in Georgian." / "One lesson, one walnut."

## 2. Kritik sorunlar

1. **3. kare bir yabancıya bir şey söylemiyor.** "One lesson, one walnut." uygulamanın iç metaforu; aramadan gelen biri bunun ne demek olduğunu bilmiyor. Kartın üçte biri boşa gidiyor.
2. **Kart sadece harfleri vaat ediyor.** Aramada yan yana çıkan uygulamaların çoğu da "Georgian Alphabet" diyor: Learn Georgian Alphabet!, Letters.ge, Anbani, Learn Easy Georgian. Kvi'yi ayıran şey harflerden sonrası: 108 kelime, 36 cümle, 5 konuşma. Bunun kartta hiç izi yok.
3. **1. karedeki küçük bilgi etiketleri okunmuyor.** "33 letters · 22 lessons · 7 languages" kart boyutunda okunamıyor. "7 languages" de "7 dil öğretiyor" gibi anlaşılabilir; aslında arayüz dilini anlatıyor.
4. **Telefon içindeki yazılar okunmuyor.** Kartta okunabilen tek şey iki satırlık başlık ve telefondan taşan büyük nesne. Mesaj bu ikisinde taşınmalı.

## 3. Taslak

### Ad (30): değişmiyor

`Kvi: Learn Georgian Alphabet` (28)

Neden:
- Adın arama ağırlığı en yüksek. Üç ana kelimeyi (learn, georgian, alphabet) zaten taşıyor.
- Kelime bazında gösterim verisi yok (veri gerektirir). Değiştirmek sıralamayı riske atar ve karşılığında kanıtlanmış bir kazanç yok.

### Alt başlık (30)

| | Metin | Karakter | Not |
|---|---|---|---|
| Şu an | `Read & speak in 4-min lessons` | 29 | Format anlatıyor (4 dakikalık ders), içerik değil |
| **A (önerilen)** | `Letters, words, conversations` | 29 | Harflerden konuşmaya giden yolu söylüyor, 2. kareyle aynı dili kullanıyor |
| B | `Read & speak from day one` | 25 | Anahtar kelime değişikliği gerektirmez, daha az fark yaratır |

A seçilirse en-US anahtar kelimelerinde bir takas yapılır:
- `letters` ve `words` alt başlığa geçtiği için anahtar kelime alanından çıkar; ikisi de alt başlıktan dizinlenmeye devam eder.
- Yerlerine `read` ve `speak` girer; şu an alt başlıktan dizinleniyorlar, çıkarlarsa kaybolurlar.
- Sonuç:
  - Şu an (96): `language,letters,mkhedruli,write,vocabulary,travel,tbilisi,qartuli,georgia,kartuli,words,phrases`
  - Taslak (93): `language,mkhedruli,write,vocabulary,travel,tbilisi,qartuli,georgia,kartuli,phrases,read,speak`
- Dizinlenen kelime seti küçülmüyor, `conversations` ekleniyor.
- Kaybolanlar: `4-min` ve `lessons`. İkisi de genel kelimeler; açıklamada ve promosyon metninde duruyor.

en-GB'nin kendi anahtar kelime alanı farklı (Rusça ve Türkçe kelimeler de taşıyor). O yüzden en-GB alt başlığı ancak o alan okunduktan sonra değiştirilir.

Alt başlığa ve ada fiyat ya da "abonelik yok" gibi ifadeler konmadı. Apple'ın 2.3.7 kuralı ad, alt başlık, ekran görüntüsü ve önizlemelerde fiyat ve koşul istemiyor.

### İlk 3 ekran görüntüsü

| Sıra | Başlık | Taşan nesne | Telefonda | Neden |
|---|---|---|---|---|
| 1 | Read Georgian / in one minute. | მამა = father kartı, eskisinin iki katı büyük | 1. dersin bitiş ekranı ("You just read Georgian") | "Bu yazıyı okuyabilir miyim?" sorusuna cevap. Bilgi etiketleri kaldırıldı |
| 2 | Then follow a / conversation. | Restoran konuşmasından iki satır: Garson "რას ინებებთ? What would you like?", Sen "ხუთი ხინკალი გვინდა. We'd like five khinkali." | Konuşma ekranı (At the restaurant) | Yeni kare. "Harflerden sonrası var mı?" sorusuna cevap ve rakiplerden ayıran nokta |
| 3 | Write your name / in Georgian. | Yok; telefon daha büyük | Adın Gürcüce kartı (1.1.3) | 2. sıradan 3.'ye indi; 01.01.2027'de eski isim ekranının yerine isim kartı geldi. Kişisel kanca |

Setin geri kalanı:
- 4–6 aynı sırayla devam ediyor: kelimeler geri döner, tabelalar, bugün söyle.
- 7: "One lesson, one walnut."
- 8: "One payment. No subscription." 1.0.9'da onaylanmış kare, değişmedi.
- Komşu kareler aynı renkte olmasın diye tabela karesinin zemini maviden açık kuma, ödeme karesininki koyu mora çevrildi.

### Dürüstlük kontrolü

- Sahte istatistik, yorum, puan, indirme sayısı, sıralama ya da "#1" yok. Fiyat da yok.
- Her Gürcüce satır ve çevirisi uygulamanın kendi içeriği: `Conversations.swift` restoran satırları 9 ve 10 ile 1. dersin kelimesi მამა. Konuşma metninin anadil kontrolünü Kerem 22.12'de tamam saymıştı.
- "in one minute" uygulamanın kendi karşılama ekranındaki iddia ("Read your first Georgian word in a minute").
- Ses kaydı iddiası yok.
- Konuşmalar Kartuli Full içeriği (11. dersten sonra açılıyor). Karede ücretsiz olduğu söylenmiyor. Açıklama zaten ilk üç dersin ücretsiz olduğunu yazıyor.

## 4. Zamanlama ve ölçüm

- **31.12'den önce yayına girmemeli.**
  - 1.0.9'un ad, alt başlık ve ekran görüntüsü kıyası 31.12'de okunuyor.
  - Stüdyo kuralı: aynı kaldıraç 14 günde bir kez değişir.
- **Önerilen sıra:**
  1. Ekran görüntüleri 1.1.2 ile birlikte gider. 1.1.2'nin değiştirdiği şey yeni diller ve anahtar kelimeler, yani gösterim kaldıracı. Ekran görüntüleri dönüşüm kaldıracı; kural farklı kaldıraçların aynı sürümde gitmesine izin veriyor.
  2. Alt başlık ve anahtar kelime takası en az 14 gün sonra 1.1.3 ile gider. Böylece 1.1.2'nin gösterim okuması karışmaz.
- **Ölçüm:**
  - App Store Connect, kaynak "App Store Search".
  - Gösterim → sayfa görüntüleme ve gösterim → ilk indirme, değişiklikten önceki ve sonraki 14 gün.
  - Türkiye ayrı okunur (stüdyo kuralı).
- **Karışan etkiler:** "33 Letters in January" In-App Event'i (01–31.01) ve yılbaşı sezonu aynı pencereye düşüyor.
- **Tespit edilebilirlik:**
  - Varsayım: 01–10.12'deki gibi günde ~27 gösterim, yani 14 günde ~380.
  - O zaman %3,4'lük bir oranın istatistik olarak anlamlı sayılması için 14 günlük öncesi/sonrası karşılaştırmasında oranın ~%6'ya, yani neredeyse iki katına çıkması gerekiyor. Daha küçük bir değişim sadece yön gösterir.
- **Product Page Optimization (A/B testi):** Sürüm gerektirmeden ekran görüntüsü test etmeye ve aramada da göstermeye izin veriyor. Ama Apple'ın kendi örneğinde %5'lik farkı %90 güvenle görmek ~174.000 gösterim istiyor. Bu trafikte sonuç vermez.

## 5. Beklenen etki

- Kesin bir artış tahmini yazılmadı; veri yok.
- Hassasiyet (Varsayım: günde ~27 gösterim, indirme → satın alma ~%2, satın alma başına ~USD 6 gelir; %2 tek satın almaya dayanıyor ve çok zayıf):
  - Gösterim → indirmede her +1 puan ayda ~8 indirme ekler.
  - Bu da ayda ~USD 1 gelir eder.
- Para etkisi küçük; asıl kaldıraç gösterim sayısı. Bu iş, 1.1.2'nin yeni dilleri ve Ocak etkinliği gösterimi artırdığında daha iyi dönüştüren bir kart için.
- Maliyet: para yok, bir sürüm gönderimi ve diğer 6 dil için çeviri artı anadil kontrolü.
- Geri dönüş: bir sonraki sürümde `v4`'e dönülebilir.

## 6. Riskler

- **Alt başlık A:** Bir alt başlık ve anahtar kelime değişikliği, alan dışında kalan kelimelerden gelen gösterimi düşürebilir.
  - Sinyal: değişiklikten sonraki 14 günde arama gösteriminde düşüş.
  - Önlem: takas dizinlenen kelime setini koruyacak şekilde kuruldu.
- **İnceleme:** Ekran görüntüleri uygulamanın gerçek ekranlarını gösteriyor (2.3.3). Fiyat ya da koşul ilk 3 karede yok (2.3.7). Red riski düşük.
- **Yöne güven:** "Konuşma karesi tıklamayı artırır" bir hipotez. Bu trafikte kanıtlanamaz, sadece yönü görülebilir.
- **Tarih:** `v5` 7. karesindeki "33 letters in January" kartı 01.01.2027'de çıkarıldı; yeni ekran tarihsiz. `v4`'te (diğer diller) kart duruyor ve Ocak'tan sonra eskir; Şubat öncesi yenilenmeli.

## Yayın için gerekenler (yapılmadı, her biri onay ister)

1. Kerem yönü seçer (alt başlık A/B, kare sırası).
2. Diğer 6 dil: 2. kare başlığının çevirisi ve anadil kontrolü; konuşma satırlarının çevirileri `Localization/content.json` içinde zaten var.
3. `release-1.1.2.json` içinde `screenshots` → `v5/<dil>`. Alt başlık ve anahtar kelime takası ise `release-1.1.3.json` içinde.
4. `asc/release-*-dry` ile salt okunur kontrol, ardından Kerem'in onayıyla gönderim.
