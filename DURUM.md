# Kıyıya Vuranlar (13. Issız ada): durum

**Sürüm:** 0.2 (19.12.2026: zorluk seçimi; 0.1 yayında)  
**Son yedek:** `_yedek\issiz-ada_20261218-184801_isik-kurali.zip`

## Oyun

Gemi battı, kumsala vurdun. Önce dal ve taş toplayıp bıçak yaparsın. Sonra:

- Sık sarmaşığı kesip ormanı açarsın.
- Balta, yağmur toplayıcı ve barınak yaparsın.
- İp merdivenle tepeye çıkıp pusulayı bulursun.
- Kaba yelkeni ya dokursun ya da fırtınanın kıyıya attığı sandıktan alırsın.
- Sal yerinde salı kurup kaçarsın.

Oyun hakkında:

- **Bölgeler:** 3 (kumsal, orman, tepe).
- **Tarifler:** 15.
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
  - `arayuz.gd`: menü, gösterge, üretim paneli.
  - `ses.gd`: kodla ses.
- `ana.gd`: girdi → oyuncu girdisi, döngü, kayıt (`user://issiz_kayit.json`), otomasyon bayrakları.
- `testler/calistir.gd`: mantık testleri. `godot --headless --path . -s res://testler/calistir.gd`

## Test ve ölçüm

- **Mantık:** `testler/calistir.gd` 102/0. Ada, sınırlar, toplama, alet, üretim, yer koşulları, ihtiyaçlar, soğuk, hayvanlar, bayılma, kayıt (bozuk kayıt dahil), bot oyunları.
- **Profiller:** `testler/profiller.gd`, 8 profil + 2b × 3 tohum. 27/27 kaçış, bot çoğunlukla 14-19 dk, en uzun 36 dk. Ayrıntı `DEGERLENDIRME.md`.
- **Gerçek girdi:** `godot --path . -- --tikla`, 16/16 (menü tıklama, yürüme, basılı toplama, panel, fare ve klavye üretimi, yeme, duraklat, kayıt-devam, 2. oyuncu).
- **Kare hızı (960x540, vsync kapalı):**
  - 2 kişi, 2. gün: ort. 64 fps, en kötü %1'lik dilim 36 fps.
  - Tek kişi, gece: ort. 89 fps, en kötü %1'lik dilim 65 fps.
- **Ekran ve tanıtım çekimi:** `godot --path . -- --ekran=dosya.png --sn=60 [--kisi=2] [--panel] [--temiz] [--zoom=2]`.
- **Ölçüm:** `--olc=20 --boyut=960x540`.

## Bilinen eksikler

- **İnsanla denenmedi:** süreler bot ölçümünden tahmin.
- **Ses ve web:** ses (kodla üretilen) burada dinlenmedi; web dışa aktarımı denenmedi. Dışa aktarma ayarı ana oturumda.
- **Müzik yok.** İnşa yeri seçilemiyor (yapı oyuncunun önüne kurulur).
- **Kamera:** iki kişi arasında ip var (yatay 1500, dikey 780 px); ekranı bölme yok.

## Çevrimiçi nasıl eklenir

Dunya yalnızca oyuncu girdisi sözlüklerini (`hareket`, `etkiles`, `ye`, `uret`) alıp adımlar. Sunucu ya da ev sahibi Dunya'yı çalıştırır, istemcilerden yalnız bu sözlükleri alır.
Her karede `sozluk()` ile durum (ya da yalnız oyuncu, hayvan ve değişen nesne farkları) istemcilere gönderilir; istemci yalnızca çizer.
