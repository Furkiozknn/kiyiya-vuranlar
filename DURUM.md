# Kıyıya Vuranlar (13. Issız ada): durum

**Sürüm:** 0.12.2 (23.12.2026: yeni ada sorusu ve kabuk kaydı)  
**Son yedek:** `_yedek\issiz-ada_20261218-184801_isik-kurali.zip`

## Oyun

Gemi battı, kumsala vurdun. Önce dal ve taş toplayıp bıçak yaparsın. Sonra:

- Sık sarmaşığı kesip ormanı açarsın.
- Balta, yağmur toplayıcı ve barınak yaparsın.
- İp merdivenle tepeye çıkıp pusulayı bulursun.
- Kaba yelkeni ya dokursun ya da fırtınanın kıyıya attığı sandıktan alırsın.
- Sal yerinde salı kurup kaçarsın **ya da (0.3)** zirvedeki taş halkaya işaret ateşi kurarsın (6 kütük, 6 taş, 3 ip).
  - Gemi 3. günden sonra günaşırı gece geçer, fırtınada gelmez. Ateş gemi görene kadar 36 sn yanık kalmalı; kütükle beslenir (en çok 24 sn'lik yakıt).
  - Işık domuz çeker; domuz ateşi 5 sn'de devirir. Kaçırırsan iki gece sonra yeniden denersin.

Oyun hakkında:

- **Bölgeler:** 3 (kumsal, orman, tepe).
- **Tarifler:** 16.
- **Yer seçme (0.3):** yapı seçilince önizleme çıkar (etki halkasıyla); yürü ya da fareyle taşı, E/tıkla kur, Q/Esc vazgeç.
- **Müzik (0.3):** gündüz ve gece döngüsü, CC0 (`muzik/KAYNAK.txt`). Ses düğmesi Açık / Müziksiz / Kapalı.
- **Gün:** 3,5 dakika (gündüz 150 sn, gece 60 sn).
- **Hava:** güneşli, sıcak, yağmur, fırtına.
- **Tehlikeler:** gece soğuğu, gece saldıran yengeçler, önce uyarıp sonra hücum eden yaban domuzları.
- **Işık hem korur hem çeker:** ateşin sıcak halkası korur ama ışığı yengeçleri halkanın dışına toplar. Meşale ısıtır ama ışığı hayvanları uzaktan çeker (yengeç 400, domuz 400 px).
- **Bayılma:** ertesi sabah uyanırsın, çantanın yarısı gider (Normal).
- **Zorluk (0.2):** menüde Rahat / Normal / Zor; ayar dosyasında ve oyun kaydında saklanır.

  | | Rahat | Normal | Zor |
  |---|---|---|---|
  | Açlık ve susuzluk hızı | ×0,7 | ×1 | ×1,35 |
  | Gece soğuğu | ×0,6 | ×1 | ×1,4 |
  | Hayvan hasarı | ×0,6 | ×1 | ×1,4 |
  | Yengeç / domuz | 7 / 4 | 10 / 6 | 14 / 8 |
  | Bayılınca kaybolan çanta | hiç | yarısı | dörtte üçü |

  Neden: rakip yorumlarındaki zorluk şikâyeti iki uçta ("tehlike yok" ve "fazla cezalandırıcı"); tek ayar ikisine birden cevap veremiyordu.
- **Hedef süre:** 20-30 dakika.
- **Ara sahneler (0.8):** batan gemi (giriş; ilk tek kişilik oyunda bir kez, sonra menüde Hikâye), ilk gece, ilk gemi ve ilk bayılma (birer kez), salla ya da gemiyle kaçış. Kod `gorunum/ara_sahneler.gd`, bant ve yazı `gorunum/ara_sahne.gd`; kamera `sahne.cekim`, ek çizim `sahne.ek`. Dokunma ya da tuş geçer; iki kişilikte yalnız kaçış sahnesi oynar, bayraklı otomatik koşularda hiçbiri oynamaz.
- **İki kişi:** aynı ekranda, ortak çanta, paylaşılan ve uzaklaşan kamera. Bayılan arkadaş kaldırılabilir.

## Dosyalar

- `mantik/`: oyun durumu, girdiden ayrı.
  - `veri.gd`: sayılar ve tarifler.
  - `ada.gd`: ada üretimi ve bölgeler.
  - `dunya.gd`: kurallar, kayıt.
  - `bot.gd`: otomatik oyuncu.
  - `rehber.gd`: "sıradaki adım".
  - `sim.gd`: botla tam oyun.
- `gorunum/`:
  - `renk.gd`: tek palet.
  - `cizim.gd`: kâğıt kesiği çizimler.
  - `sahne.gd`: dünya ve kamera.
  - `gece.gd`: ışık delikli gece ve yağmur.
  - `duzen.gd`: durgun nesneler yatay bantlar hâlinde hazır ağda; yalnız değişen bant yenilenir, salınma `ruzgar.gdshader` içinde (0.9).
  - `orgu.gd`, `zemin.gdshader`, `su.gdshader`, `doku/zemin.png`: malzemeli zemin, dalga ve dere akışı; doku kodla üretildi (0.9).
  - `kayit.gd`: çizim kaydı; gösterge bölümleri yalnız değerleri değişince yeniden çizilir (`arayuz.gd` `_yenile`).
  - `arayuz.gd`: menü, gösterge, üretim paneli.
  - `ses.gd`: kodla efekt, müzik geçişi.
- `ana.gd`: girdi → oyuncu girdisi, döngü, kayıt (`user://issiz_kayit.json`), otomasyon bayrakları.
- `testler/calistir.gd`: mantık testleri. `godot --headless --path . -s res://testler/calistir.gd`

## Test ve ölçüm

- **Mantık:** `testler/calistir.gd` 155/0 (22.12; `HIZLI=1` bot oyunlarını atlar). Ada, sınırlar, toplama, alet, üretim, yer koşulları, ihtiyaçlar, soğuk, hayvanlar, bayılma, kayıt (bozuk kayıt dahil), bot oyunları.
- **Profiller:** `testler/profiller.gd`, 8 profil + 2b × 3 tohum. 27/27 kaçış, bot çoğunlukla 14-19 dk, en uzun 36 dk (0.2). 0.3 ile sıradan, acemi, hırslı: 9/9 salla, 14-36 dk. İşaret ateşiyle (`YOL=isaret`, 4 profil) 11/12, 17-31 dk: sıradan bir oyunda 45 dk içinde kaçamadı.
- **Gerçek girdi:** `godot --path . -- --tikla`, 16/16 (menü tıklama, yürüme, basılı toplama, panel, fare ve klavye üretimi, yeme, duraklat, kayıt-devam, 2. oyuncu).
- **Kare hızı (960x540, vsync kapalı):**
  - 2 kişi, 2. gün: ort. 64 fps, en kötü %1'lik dilim 36 fps.
  - Tek kişi, gece: ort. 89 fps, en kötü %1'lik dilim 65 fps.
- **Ekran ve tanıtım çekimi:** `godot --path . -- --ekran=dosya.png --sn=60 [--kisi=2] [--panel] [--temiz] [--zoom=2] [--yol=isaret] [--elle]` (`--elle`: bot `--sn` saniyeye kadar oynar, sonrası klavyeyle).
- **Ölçüm:** `--olc=20 --boyut=960x540`.

## Bilinen eksikler

- **İnsanla denenmedi:** süreler bot ölçümünden tahmin.
- **Ses:** kulakla dinlenmedi; yalnız müziğin tarayıcıda çaldığı ölçüldü.
- **Tek ada** var.
- **Kamera:** iki kişi arasında ip var (yatay 1500, dikey 780 px); ekranı bölme yok.

## Çevrimiçi nasıl eklenir

Dunya yalnızca oyuncu girdisi sözlüklerini (`hareket`, `etkiles`, `ye`, `uret`, `yer`) alıp adımlar. Sunucu ya da ev sahibi Dunya'yı çalıştırır, istemcilerden yalnız bu sözlükleri alır.
Her karede `sozluk()` ile durum (ya da yalnız oyuncu, hayvan ve değişen nesne farkları) istemcilere gönderilir; istemci yalnızca çizer.

## Dokunmatik (v0.4.0, 22.12.2026)
- `dokunmatik.gd` dokunuşu klavye tuşuna çevirir; düğmeler `ana.gd`/`main.gd` içindeki `_dokun_duzen` ile seçilir. Üretilen tuşlar `ekran_tusu` meta işareti taşır (cihaz no değiştirilirse InputMap eşleşmez).
- 844x390 ve dik ekran benzetiminde denendi; gerçek telefonda denenmedi.

## Dil, ses, paylaşma (v0.5.0, 22.12.2026)
- dokunmatik.gd ile aynı klasördeki `ortak.gd`, `dil.gd`, `ceviri.gd`. Kodda Türkçe metin anahtardır; yeni metin ekleyince `ceviri` tablosuna İngilizcesi de eklenir (`#` sayı, `{}` herhangi metin, sıra aynı kalmalı).
- Çevrilmemiş metinler: `godot --path . -- --dil=en` kapanırken `EKSIK` satırı yazar.

## v0.5.2 (22.12.2026)
- Telefonda üretim listesinin alt satırları (Sal, İşaret ateşi) seçilebiliyor; telefonda dokunmatik anlatım ve yerleşim, İngilizce arayüzde kalan Türkçeler, ses düzeyi dengesi.
- Dokunmatikte ayrı metin: çeviri tablosunda `DOKUNMA`. Paylaşma düğmesi tıklanarak denendi.

## v0.6.0 (22.12.2026)
- Ikinci ada: Duman Adası. Kara kum, az palmiye, çok domuz; buhar bacaları gece ısıtır. Her adanın en hızlı kurtuluş rekoru ayrı.
- Adalar: `Veri.ADALAR`/`ADA_SIRA`, `Ada.kur(t, tur)`, kayıt alanı `ada`. Eski adanın yerleşimi birebir aynı. Görüntü: `-- --ada=duman --baca=1`. Botların hepsi iki adadan da kurtuluyor, Duman biraz daha zor.

## v0.6.1 (22.12.2026)
- İngilizcede alet isteyen işlerin ipucu yarı Türkçe kalmıyor.

## v0.6.2 (22.12.2026)
- Tablette akıcılık: ada, nesneler ve hayvanlar toplu çiziliyor, yavaş aygıtta çözünürlük kendiliğinden iner (Görüntü: Otomatik / Net / Hafif). Üretim listesi açıkken can, açlık ve su görünür kalır, duraklatınca düğmeler görev kartını örtmez. Dik tutunca uyarı oyunu durdurur ve oyuna girmeyi engellemez, Android geri tuşu duraklatır, menüde sürüm yazar.

## v0.6.3 (22.12.2026)
- Android geri tuşu oyun başlar başlamaz da duraklatır, sayfadan çıkarmaz.

## v0.7.0 (23.12.2026)
- Kayıttan deniz sesi; "Nasıl oynanır" sayfasını köşe düğmeleri örtmez, geri tuşu menüye döner. Menüdeki sürüm yazısına dokununca hazır varlıkların kaynakları açılır.

## v0.8.0 (23.12.2026)
- Kısa ara sahneler: batan gemi, adada ilk gece, ufukta ilk gemi ve salla ya da gemiyle kaçış. Dokunuş ya da tuş hemen geçer; girişi menüdeki Hikâye düğmesi yeniden oynatır.

## v0.9.0 (23.12.2026)
- Oyun tablette belirgin hızlandı (iki kişilik 24'ten 44 kareye). Kum, çimen, deniz ve dere dokulu; ağaç, taş ve palmiyeler daha ayrıntılı; gece ışığı sıcak. Kurallar ve kayıtlar aynı.

## v0.10.0 (23.12.2026): gerçek sesler

- `ses/` 30 yeni OGG (~590 KB). `ses.gd`: `cal(ad, perde, db)` dizi verilen sesten birini seçer; `malzeme()` toplanan eşyaya göre odun/taş/yaprak; `ortam()` her kare böcek, kuş, yağmur, ateş düzeyini, adımı ve balta vuruşunu yönetir. Havuz 8'den 14'e çıktı.
- Arayüz tınıları (hazır, sabah, gece, zafer, yol açıldı) kodla üretilir.
- Bot oyunu sesli kaydedilip düzeyler önceki sürümle karşılaştırıldı; kulakla dinlenmedi.

## v0.11.0 (23.12.2026): market

- Menüde ve bitiş ekranında **Market** (`gorunum/market.gd`, ortak bileşen; ürünler `Veri.MARKET`, eşikler `Veri.MARKET_ESIK`, resimler `Cizim.urun`). Kayıt `issiz_ayar.cfg` içinde `[market] depo` = para, puan, al, sec, gor.
- **Para: deniz kabuğu.** `Dunya.kabuklar`: kumsalda 10 yer (ilk gün 5'i dolu), üstünden geçince toplanır, her sabah yenilenir. Sandık 2 (gündelik), 3 (enkaz), 5 (tepe); kaçış 10/15/25 (zorluğa göre). Kendi rastgeleliği var: ada ve eski kayıtlar aynı kalır.
- **Seviye puanı:** sabah 10, üretim 1, kaçış 50. Eski oyuncuda rekoru olan her ada için 100 puan verilir.
- Tek seferlikler yeni oyunun başında harcanır (`Dunya.getir`), kalıcılar yarım kalan oyunda da işler. Ürünler ve kabuklar oyun kaydına yazılır (`esya`, `kabuk`); bu alanları olmayan kayıt da açılır.
- `--ekran`, `--tikla` gibi denemeler `issiz_ayar.cfg`'ye artık yazmaz. Yeni denemeler: `--mod=market [--sekme=1]`, `--mod=kabuk`, `--mod=son`, `--mod=nasil`.
- Tuzak: yalnız `draw_mesh` çizen katmanda Godot ağın konumunu sınıra saymıyor ve katmanı ekran dışı sanıp atlıyor; `_alt` için `canvas_item_set_custom_rect` verildi.

## v0.12.0 (23.12.2026): market kademeleri
- Ürün alanları `kd` ("n", "a", "e"; yoksa Standart) ve `kosul`. Efsane: `ana._basari(id)`, kaçılan ada sayısı `rekorlar` kaydından okunur; eski kaçışlar sayılır. Yeni açılan efsane bitiş ekranındaki "Markette yeni" satırına da yazılır.
- Ateşin rengi `Cizim.alev`, başlık `sapka` grubu: yalnız görünüş. Eski ürün kimlikleri, fiyatlar ve kilitler değişmedi.
- `--mod=kabuk` artık korsan şapkası ve yakamoz ateşiyle açılır.

## v0.12.1 (23.12.2026): kabuk düzeltmesi ve Android
- Karakter testinin bulgusu düzeltildi: yeni ada açıp ilk günün 5 kabuğunu toplayarak sınırsız kabuk alınıyordu. İlk günün kabukları `dunya.bekler`'de tutulur (kayda yazılır), ilk sabah ya da kaçışta cüzdana geçer.
- Android: `ortak.gd` geri tuşu (ana menüde çıkar, başka yerde Esc), arkaya atılınca duraklatma, paylaşma menüsü, "Görüntü" ayarı, gizlilik metni. Paket betiği `D:\Claude Code\android\godot-yap.py` (`--dene` hızlı deneme APK'sı); izin yok, satış kodu yok. Kullanılmayan dosya bulunmadı.
- Paket adı `io.github.furkiozknn.kiyiyavuranlar`. Uygulamada iki kişi (klavye ister) ve Çıkış yok.
- Telefon düzeltmeleri (altı oyunda ortak): geri ve ses tuşları klavye sayılmaz (`klavye()`; yoksa ekran düğmeleri kalkıyordu), kaynaklar penceresini açan dokunuş onu kapatmaz.
- Galaxy Tab A7: tam çözünürlükte 60 kare/sn; dokunmatik, geri tuşu, arkaya atma ve kayıttan devam denendi. `_hareket_et` eğik kıyıda iki yana da kayar.

## v0.12.2 (23.12.2026): karakter testinin iki bulgusu
- Tek kayıt yeri var; kayıtlı ada varken "Tek kişi" ya da "İki kişi" sormadan yeni ada açıyor, eski ada ilk kayıtta siliniyordu. Artık `arayuz.mod == "onay"` ekranı sorar (`onay_kisi` kişi sayısını tutar); Vazgeç, Esc, Enter ve geri tuşu menüye döner. Görüntüsü: `--mod=onay`.
- 2. günden sonra alınan kabuk cüzdana hemen, ada ise yalnız sabahları yazılıyordu; yenilenen sayfa aynı kabuğu yeniden veriyordu. Artık her kabuk `dunya.bekler`'de birikir ve cüzdana yalnız `_kaydet()` içinde, ada kaydıyla birlikte geçer. Kabuk başına bütün adayı yazmak seçilmedi: bir yazım bilgisayarda 7 ms sürüyor, tablette takılma yapar.
- `--tikla` 26/26: kabuk ve soru adımları eklendi. Denemeleri `APPDATA`'yı geçici klasöre çevirerek koş; `--tikla` sonunda kayıtlı adayı siler.

## v0.12.3 (24.12.2026): market yazıları ve telefon düzeni
- Tek seferlik altı ürünün açıklaması "Yalnız yeni adada:" ile başlar (`Veri.MARKET`).
- Cüzdan 0 görünürken adada bekleyen kabuk: `ana.gd` `_kabuk_yolu()` kayıtlı adadaki `bekler` sayısını okur, market açılırken `market.para_yolu` satırına yazar.
- Ortak `market.gd`: alınmış üründe sıradaki kademe seviyeye takılıysa kart sönmez, düğme "Alındı" yazar, satırda gereken seviye durur.
- Bakılacak ekran: `--ekran=<dosya> --mod=market --bekler=3`.
- Telefon: ekran tuşları açıkken `arayuz.dokunmatik` doğru olur. Üretim listesi `_uretim_paneli_dokun` ile iki sütun ve iki kat yüksek satır (29 dp); satıra dokunmak yalnız seçer (`tarif_sec`), sağ alttaki Yap üretir, seçilen tarifin eldeki/gereken malzemesi altta yazar. Duraklat 38x31 dp, çevresinde 6 dp pay (`_dur_yeri`).
- İpucu koyu bir şeridin üstünde, kâğıt rengi; kenarı oyuncunun renginde. Eskiden pembe yazı sarı kumda seçilmiyordu.
- `--tikla` 32/32 (son dördü parmakla).

## v0.12.4 (24.12.2026): kaybolan ilk dokunuş
- Hata (tablette görüldü): oyunu parmakla başlatıp geri tuşuyla durdurunca "Devam"a ilk dokunuş kayboluyordu. Menü parmak basınca çalışıyor, oyun başlayınca `dokunmatik.gd` fare taklidini parmak kalkmadan kapatıyordu; motor o parmağı hep basılı sanıyordu.
- Düzeltme: taklit, basılan parmak kalkana kadar açık kalır. Yarım kalan fare basışı `_birak()` içinde ekran dışında bırakılır.
- Test: `--tikla` "geri tuşundan sonra Devam ilk dokunuşta sürdürdü" (eski dosyayla kalıyor).
- Aynı dosyanın eski hâli Buz Hattı, Zombi Salgını ve Ocak Nöbeti'nde duruyor; düğmesi parmak kalkınca çalışan Buz Hattı etkilenmiyor. Sonraki güncellemelerinde bu dosya kopyalanır.

## v0.12.5 (25.12.2026)
- Kıyıdaki barınakta bayılınca artık denizde uyanıp kilitlenmezsin, karada uyanırsın. Oyunu duraklatınca ilerleme kaydedilir, yanan meşale kayıttan devam edince sönmez. İki kişilik oyunda açık üretim paneli duraklatma menüsünün tıklamasını almaz. İngilizcede Türkçe kalan kabuk uyarıları çevrildi.

## İlk dakika düzeltmeleri (25.12.2026, v0.12.6 ile yayında)
- Haber yazıları koyu şeridin üstünde; sarı yazı sarı kumda seçilmiyordu.
- İlk bıçak ve ilk ateş için eksik malzemenin en yakınını sallanan ok gösterir (`sahne._eksik_yerleri`, `ok_acik`). Ateş kurulunca biter.
- Sıradaki kartı malzeme tamamlanınca "Malzeme tamam: Üret düğmesine bas" der (klavyede Q).
- Yapı yeri seçerken telefonda "E: kur, Q: vazgeç" yazmaz.
- `testler/calistir.gd` yalnız `mantik/` dosyalarını yükler: `gorunum/` içindeki derleme hatasında da geçer. Arayüz değişince `--tikla` da koşulmalı.

## v0.12.6 (25.12.2026)
- İlk bıçak ve ilk ateş için eksik malzemenin en yakınını sallanan ok gösterir, malzeme tamamlanınca hangi düğmeye basacağın yazar. Haber yazıları koyu şeritte, sarı kumda artık okunur. Telefonda yapının yerini seçerken klavye tuşu yazmaz.
