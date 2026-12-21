# Kıyıya Vuranlar

Gemi battı, kumsala vurdun. Dal ve taş topla, alet yap, geceyi atlat, adayı keşfet ve bir sal kurup kaç.
Tek kişi ya da aynı ekranda iki kişi oynanır; bir oyun 20-30 dakika sürer.

A short island survival game for the browser: gather, craft, survive the nights and build a raft to escape.
Solo or two players on one screen. Made with Godot 4.7.

**Oyna / Play:** https://furkiozknn.github.io/kiyiya-vuranlar/ · [itch.io](https://furkiozknn.itch.io/kiyiya-vuranlar)

![Kıyıya Vuranlar](yayin-gorsel/afis.png)

## Kontroller

| Eylem | 1. oyuncu | 2. oyuncu |
|---|---|---|
| Yürü | W A S D | Ok tuşları |
| Topla / kullan (basılı tut) | E ya da Boşluk | Enter |
| Ye | F | Sağ Shift |
| Üretim paneli | Q ya da Tab | Sağ Ctrl |
| Duraklat | Esc | Esc |

Üretim panelinde W/S ile seç, E ile yap; fareyle de tıklanır.

## Özellikler

- Üç bölge (kumsal, orman, tepe), 15 tarif, gece-gündüz, hava ve fırtına
- Gece soğuğu, gece saldıran yengeçler, önce uyarıp sonra hücum eden yaban domuzları
- "Sıradaki" kartı her an ne yapılacağını ve eksik malzemeyi gösterir
- Bayılınca oyun bitmez: ertesi sabah uyanırsın, çantanın bir kısmı gider (Rahat'ta hiç, Normal'de yarısı, Zor'da dörtte üçü)
- Üç zorluk: Rahat, Normal, Zor. Açlık, su, soğuk, hayvan hasarı ve hayvan sayısı buna göre değişir
- İki kişi aynı ekranda: ortak çanta, paylaşılan kamera, bayılan arkadaşı kaldırma
- İlerleme tarayıcıda saklanır; bütün görseller ve sesler kodla üretilir

## Yerelde çalıştırma

Godot 4.7 ile `project.godot` dosyasını aç (Compatibility).

Mantık testleri: `godot --headless --path . -s res://testler/calistir.gd`

## Yapı

- `mantik/`: oyun kuralları (girdiden ve çizimden bağımsız), otomatik oyuncu
- `gorunum/`: palet, çizim, sahne, gece, arayüz, ses
- `ana.gd`: girdi, döngü, kayıt
- `testler/`: mantık testleri ve oyuncu profilleri
- `DURUM.md`: durum, `DEGERLENDIRME.md`: oyuncu profilleriyle değerlendirme, `REKABET.md`: rakip incelemesi

## Bilinen eksikler

Prototip. Tek ada ve tek kaçış yolu var, müzik yok, çevrimiçi oyun yok. Gerçek oyuncuyla ve telefonda denenmedi.

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip.
- `v0.2.0`: Rahat / Normal / Zor zorluk seçimi (açlık, soğuk, hayvanlar ve bayılma kaybı buna göre değişir).

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
