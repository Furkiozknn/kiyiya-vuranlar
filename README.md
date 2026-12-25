# Kıyıya Vuranlar

*English:* free browser game, [play it here](https://furkiozknn.github.io/kiyiya-vuranlar/). The menu has a Türkçe/English button.

Gemi battı, kumsala vurdun. Dal ve taş topla, alet yap, geceyi atlat, adayı keşfet; sal kurup kaç ya da tepede işaret ateşi yakıp geçen gemiyi çağır.
Tek kişi ya da aynı ekranda iki kişi oynanır; bir oyun 20-30 dakika sürer.

A short island survival game for the browser: gather, craft, survive the nights, then escape by raft or light a signal fire for a passing ship.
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
Yapılar için yer seçersin: yürüyerek ya da fareyle taşı, E ya da tıklamayla kur, Q ya da Esc ile vazgeç.

## Özellikler

- Üç bölge (kumsal, orman, tepe), 16 tarif, gece-gündüz, hava ve fırtına
- İki kaçış yolu: sal, ya da zirvede işaret ateşi. Gemi üçüncü günden sonra günaşırı gece geçer; ateşi kütükle besle, ışığa gelen domuzları uzak tut
- Gece soğuğu, gece saldıran yengeçler, önce uyarıp sonra hücum eden yaban domuzları
- "Sıradaki" kartı her an ne yapılacağını ve eksik malzemeyi gösterir
- Bayılınca oyun bitmez: ertesi sabah uyanırsın, çantanın bir kısmı gider (Rahat'ta hiç, Normal'de yarısı, Zor'da dörtte üçü)
- Üç zorluk: Rahat, Normal, Zor. Açlık, su, soğuk, hayvan hasarı ve hayvan sayısı buna göre değişir
- Market: kumsaldaki kabuklar üstünden geçince toplanır; standart ve özel ürünler, seviye kilidi ve alım sınırı vardır. Dört kademe: Standart, Nadir, Altın ve yalnız başarıyla açılan Efsane
- İki kişi aynı ekranda: ortak çanta, paylaşılan kamera, bayılan arkadaşı kaldırma
- İlerleme tarayıcıda saklanır; görseller kodla üretilir, ada sesleri gerçek kayıt
- Gündüz ve gece müziği: Abstraction (Tallbeard Studios), [FREE Music Loop Bundle](https://tallbeard.itch.io/music-loop-bundle), CC0

## Yerelde çalıştırma

Godot 4.7 ile `project.godot` dosyasını aç (Compatibility).

Mantık testleri: `godot --headless --path . -s res://testler/calistir.gd`

## Yapı

- `mantik/`: oyun kuralları (girdiden ve çizimden bağımsız), otomatik oyuncu
- `gorunum/`: palet, çizim, sahne, gece, arayüz, ses
- `ana.gd`: girdi, döngü, kayıt
- `testler/`: mantık testleri ve oyuncu profilleri
- `DURUM.md`: durum

## Bilinen eksikler

Prototip. Tek ada var, çevrimiçi oyun yok. Gerçek oyuncuyla denenmedi. Telefonda ekran tuşları var; yalnız telefon benzetiminde denendi.

## Sürüm

- `v0.1.0`: ilk oynanabilir prototip.
- `v0.2.0`: Rahat / Normal / Zor zorluk seçimi (açlık, soğuk, hayvanlar ve bayılma kaybı buna göre değişir).
- `v0.3.0`: ikinci kaçış yolu (işaret ateşi ve geçen gemi), yapı yeri seçme, gündüz/gece müziği.
- `v0.4.0`: telefon ve tablette ekran tuşları (yön çubuğu, düğmeler, duraklatma).
- `v0.5.0`: İngilizce arayüz (menüdeki düğme), genel ses seviyesi ve oyun sonunda skor paylaşma.
- `v0.5.1`: itch.io tam ekran düğmesi sağ alttaki ses ve paylaş düğmelerini örtmüyor.
- `v0.5.2`: telefonda üretim listesinin alt satırları (Sal, İşaret ateşi) seçilebiliyor; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- `v0.6.0`: ikinci ada: Duman Adası. Kara kum, az palmiye, çok domuz; buhar bacaları gece ısıtır. Her adanın en hızlı kurtuluş rekoru ayrı.
- `v0.6.1`: İngilizcede alet isteyen işlerin ipucu yarı Türkçe kalmıyor.
- `v0.6.2`: tablette akıcılık: ada, nesneler ve hayvanlar toplu çiziliyor, yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Üretim listesi açıkken can, açlık ve su görünür kalır, duraklatınca düğmeler görev kartını örtmez. Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.
- `v0.6.3`: Android geri tuşu oyun başlar başlamaz da duraklatır, sayfadan çıkarmaz.
- `v0.7.0`: kayıttan deniz sesi; "Nasıl oynanır" sayfasını köşe düğmeleri örtmez, geri tuşu menüye döner. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.
- `v0.8.0`: kısa ara sahneler: batan gemi, adada ilk gece, ufukta ilk gemi ve salla ya da gemiyle kaçış. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.
- `v0.9.0`: oyun tablette belirgin hızlandı (iki kişilik 24'ten 44 kareye). Kum, çimen, deniz ve dere dokulu; ağaç, taş ve palmiyeler daha ayrıntılı; gece ışığı sıcak. Kurallar ve kayıtlar aynı.
- `v0.10.0`: gerçek ses kayıtları: kumda ve otta adım, balta, devrilen ağaç, yaban domuzu, gece böcekleri, orman kuşları, yağmur, kamp ateşi ve ufuktaki geminin düdüğü.
- `v0.11.0`: market açıldı: 18 ürün, seviye kilidi ve alım sınırı var, kumsaldan toplanan deniz kabuğuyla alınır. Kıyı ağı, taş ocak, işaret aynası, kütük kızağı, papağan ve üç başlık bu oyuna özel. Yarım kalan oyunun ve rekorların durur.
- `v0.12.0`: marketteki ürünler dört kademeye ayrıldı: Standart, Nadir, Altın ve Efsane. İki yeni Efsane ürün kabukla alınmaz, başarıyla açılır: bir adadan kaçınca turkuaz yanan yakamoz ateşi, bütün adalardan kaçınca korsan şapkası. Aldıkların ve kabukların durur
- `v0.12.1`: ilk gün toplanan kabuklar ilk sabah cüzdana geçer; yeni ada açıp bedava kabuk toplanamaz, oyun bunu ilk kabukta söyler. Su kenarında yürürken takılmazsın. Android uygulaması hazırlandı.
- `v0.12.2`: kayıtlı adan varken yeni oyun açmak önce sorar, adan yanlışlıkla silinmez. Kabuklar cüzdana adayla birlikte kaydedilir; sayfa yenilenince aynı kabuk ikinci kez toplanamaz.
- `v0.12.3`: market iki şeyi açıkça yazar: tek seferlik ürünler yalnız yeni adada işe yarar, ilk gün topladığın kabuklar adanda bekler ve ilk sabah cüzdana geçer. Alınmış ürün, sıradaki kademesi kapalı diye "Kilitli" görünmez. Telefonda üretim satırları iki kat büyük: dokunmak seçer, Yap üretir. Duraklat düğmesi büyüdü, ipucu kumda da okunur.
- `v0.12.4`: telefonda geri tuşuyla durdurunca menüye ilk dokunuş kaybolmaz.
- `v0.12.5`: kıyıdaki barınakta bayılınca artık denizde uyanıp kilitlenmezsin, karada uyanırsın. Oyunu duraklatınca ilerleme kaydedilir, yanan meşale kayıttan devam edince sönmez. İki kişilik oyunda açık üretim paneli duraklatma menüsünün tıklamasını almaz. İngilizcede Türkçe kalan kabuk uyarıları çevrildi.
- `v0.12.6`: ilk bıçak ve ilk ateş için eksik malzemenin en yakınını sallanan ok gösterir, malzeme tamamlanınca hangi düğmeye basacağın yazar. Haber yazıları koyu şeritte, sarı kumda artık okunur. Telefonda yapının yerini seçerken klavye tuşu yazmaz.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).

Deniz sesi: Brooto, [Gentle Sea Waves](https://brooto.itch.io/gentle-sea-waves), CC0. Adımlar, kuşlar, böcekler, yağmur, ateş: Nox Sound, [Essentials Series](https://nox-sound-design.itch.io/essentials-series-sfx-nox-sound), CC0. Toplama, yeme, sandık: Ci, [400 Sounds Pack](https://ci.itch.io/400-sounds-pack), CC0. Balta (martinpufin), domuz (RorySmith), gemi düdüğü (kaoss012): radio aporee, archive.org, kamu malı. Gök gürültüsü: BlondPanda, Freesound, CC0. Ayrıntı: `ses/KAYNAK.txt`.
