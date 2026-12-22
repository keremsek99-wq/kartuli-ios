# Kvi conversation scenes: final set

96 Georgian dialogue lines in five scenes (restaurant 24, taxi 24, market 8, clothes shop 16, meeting someone 24), with one recording per line.

- `dialogues.json`: per line the number, scene, speaker, Georgian text, English and Turkish meaning, clip path, which recording round it comes from and the speech-to-text check.
- `clips/NN.mp3`: Azure neural voices, Eka at -18% and Giorgi at -25%, 24 kHz mono MP3.

Text: ChatGPT's v6 round (2026-12-21) with four lines reworded on 2026-12-22 (21, 22, 41, 48). Native review was taken as OK by Kerem on 2026-12-22. Azure's Georgian speech-to-text reads 94 of 96 lines back word for word. In 55 it hears a different verb (ჩაგითვალოთ) and 62 it splits into syllables; both are kept as written.

Recordings: lines 21, 22, 41 and 48 from `audio/kvi-dialogues-v8-out`, the rest from `audio/kvi-dialogues-v7-out`.

Not in the app yet. Whether the scenes go into 1.1 is decided at the 2027-01-08 gate.
