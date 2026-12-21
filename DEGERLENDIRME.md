# Kıyıya Vuranlar: değerlendirme (18.12.2026, sürüm 0.1)

**Genel puan: 6/10.** Çekirdek döngü, tehlike ve sonu olan kısa sezon çalışıyor. İki kişilik aynı ekran var. Eksikleri: içerik az (tek ada, tek kaçış yolu), insan oyuncuyla oynatılmadı, çevrimiçi yok.

## 0.2: zorluk seçimi (19.12.2026)

**Neden bu eksik:** REKABET.md'deki 4 şikâyetten üçünün karşılığı vardı:
- Angarya için tek çanta.
- Bitiş için sal.
- Öğretim için "Sıradaki" kartı.

Zorluk şikâyetinin karşılığı yoktu. Bu şikâyet iki uçta: "tehlike yok" ve "fazla cezalandırıcı". Tek bir ayar ikisine birden cevap veremiyordu.

**Ne eklendi:**
- Menüde Rahat / Normal / Zor seçimi; ayar dosyasında ve oyun kaydında saklanıyor.
- Normal, 0.1 ile aynı.
- Kademeler değiştirir: açlık/su hızı, soğuk, hayvan hasarı, yengeç/domuz sayısı ve bayılınca kaybolan çanta payı (hiç / yarı / dörtte üç). Ayrıntılı tablo DURUM.md'de.

**Ölçüm** (bot, 3 tohum):

| Zorluk | Profil | Bayılma | Hasar | Süre |
|---|---|---|---|---|
| Rahat | sıradan | 0-1 | 8-100 | 14-22 dk |
| Rahat | acemi | 0 | 0-86 | 15 dk |
| Rahat | 2b iki kişi | 0 | 43-145 | 14 dk |
| Zor | sıradan | 2-5 | 243-485 | 15-28 dk |
| Zor | acemi | 3-7 | 335-638 | 28-29 dk (9 gün) |
| Zor | hırslı | 0-1 | 260-360 | 14-16 dk |
| Zor | 2b iki kişi | 1-10 | 268-872 | 14-16 dk |

- Bütün koşular kaçışla bitti; bayılma oyunu bitirmiyor, tasarım gereği.
- Zorda acemi bot kaçabiliyor ama süre ikiye katlanıyor.
- Rahatta tehlike var ama bayılma neredeyse yok.

**Testler:**
- Mantık 109/109. 7 yeni zorluk denetimi var: hayvan sayısı, açlık hızı, bayılma kaybı, kayıtta saklanma, bilinmeyen değer.
- Tıklama 16/16.
- Menü 960x540 ve 640x360'ta sığıyor.

**Puan:** 6,5/10 (0.1'de 6).


## Nasıl ölçüldü

- **Mantık testleri:** `testler/calistir.gd`, 102 doğrulama, 0 kalan.
- **Gerçek girdi testi:** `ana.gd --tikla`, 16/16 geçti. Fare tıklaması ve tuş olayları `push_input` ile verildi. Test, fare paneldeyken klavye seçiminin ezilmesi hatasını yakaladı; düzeltildi.
- **Profiller:** `testler/profiller.gd`, 8 profil + iki kişilik (2b), her biri 3 tohum, toplam 27 tam oyun. Botlar beceri (tehlikeden kaçma) ve akıl (plan, zamanında yeme) değerleriyle ayrışıyor.
- **Bot ile insan farkı:** bot haritayı ve tarifleri bildiği için insandan hızlı. Ölçülen süreleri insan için **~1,5-2 ile çarp**.
- **Kare hızı:** 960x540 pencere, `--disable-vsync`. 2 kişi gündüz ort. 64 fps (en kötü %1: 36). Tek kişi gece ort. 89 fps (en kötü %1: 65). Hedef 60, alt sınır 30: tutuyor, 2 kişide sınıra yakın.
- **Bu makinedeki sınırlar:** ses ve tarayıcı (web dışa aktarımı) burada denenmedi.

## Profiller (bot, 3 tohum)

| Profil | Kaçtı | Süre (dk) | Bayılma | Hasar | En uzun "yenisiz" süre |
|---|---|---|---|---|---|
| Sıradan | 3/3 | 14,9-35,7 | 0-6 | 84-630 | 76-210 sn |
| Acemi | 3/3 | 14,7-17,9 | 0-1 | 162-180 | 66-132 sn |
| Hırslı | 3/3 | 14,3-15,1 | 0-2 | 180-336 | 84-127 sn |
| Hikâye | 3/3 | 14,6-14,9 | 0 | 52-206 | 60-130 sn |
| Keşifçi | 3/3 | 14,5-19,2 | 0-3 | 62-446 | 107-186 sn |
| Harcayan | 3/3 | 14,6-17,8 | 1-3 | 140-244 | 83-210 sn |
| İdareli | 3/3 | 14,3-14,5 | 0-2 | 116-444 | 118-162 sn |
| Yayıncı | 3/3 | 14,4-28,2 | 0-1 | 96-250 | 101-190 sn |
| 2b iki kişi | 3/3 | 14,2-14,5 | 0-3 | 190-434 | 118-135 sn |

Tablo "ateş ışığı hem korur hem çeker" kuralından sonraki ölçümdür (Beşinci grup dersi). Kural tehlikeyi artırdı: bayılma 0-3'ten 0-6'ya, en uzun oyun 23'ten 36 dakikaya çıktı. Uzun boşluklar (186-210 sn) bayılıp toparlanılan koşularda görülüyor.

**İlk 30 saniye:** her koşuda ilk üretim (taş bıçak) 3-22. saniyede yapıldı.

**Okuma:**

- **Süre:** bot çoğunlukla 14-19 dakikada kaçıyor (en uzun 36); insanda bu 20-30+ dakikaya denk düşer, yani hedefin içinde.
- **Alt sınır:** kaçışın en erken zamanını 4. gün gecesinin fırtınası belirliyor. İkinci yelken bezi yalnız fırtınanın kıyıya attığı enkaz sandığından çıkıyor.
- **Tehlike gerçek:** her oyunda 18-135 tehlike anı yaşandı (domuz uyarısı, hücum, gece yengeci). 27 oyunun 15'inde en az bir bayılma oldu.
- **Bayılma cezası:** ertesi sabah uyanırsın, kaynakların yarısı gider, gün kaybedilir. Oyun kilitlenmez: bez, pusula ve aletler kalır.
- **Profil farkı az:** botların beceri ve akıl ayarı sonucu az değiştiriyor. Bot davranışı profilleri tam yansıtmıyor; asıl fark insanla oynanınca görülür.
- **Kural ihlali:** "2 dakikadan uzun yenisiz süre olmasın" kuralı birçok koşuda 127-210 sn ile aşıldı. Bunlar botun her şeyi bitirip fırtınayı beklediği günlerdi. Her sabah kıyıya vuran küçük sandık bu boşluğu 210 sn'den 150 sn'ye indirdi. İnsan yavaş ilerlediği için beklemeye daha az düşer.

## İki kişi (2b)

- **Doğrulanan:** paylaşılan kamera ikisini de sığdıracak kadar uzaklaşıyor (en çok 0,62). Ortak çanta ve bayılan arkadaşı kaldırmak testte doğrulandı.
- **Bulunan ve düzeltilen hata:** iki bot iki kayalık arasındaki cebe sıkışıp açlıktan bayılıyordu. Botun takılınca sapma yönü düzeltildi.
- **Sınırlama:** oyuncular arasında ip var (birbirinden en çok 1500x780 px uzaklaşabilirler); ekranı bölme yok. İki kişi ayrı yerlerde iş yapmak isterse bu sınır onları bağlar.

## Rakiplerle karşılaştırma

| | Kıyıya Vuranlar | Driftwood Isles | Aground | Raft / Stranded Deep |
|---|---|---|---|---|
| Başlama | menüde tek tık, 30 sn içinde ilk alet | sinema (atlanır) + karakter | ~2 dk yükleme ve sinema | kurulum |
| Hedef açık mı | "Sıradaki" kartı ve malzeme sayacı | günlük görev | zayıf (wiki) | zayıf |
| Süre / son | 20-30 dk, sal ile biter | saatler, gemiyle biter | saatler | saatler, sonu zayıf |
| Tehlike | gece soğuğu, ışığa toplanan yengeç, uyarıp hücum eden domuz | fırtına, gelgit | soğuk, yorgunluk | köpekbalığı |
| İki kişi | aynı ekran | yok | karışık | çevrimiçi |
| Görünüm | 2B kâğıt kesiği, sıcak palet | 3B stilize | piksel yan görünüm | 3B |

**Önde olduklarımız:**

- Hızlı başlangıç.
- Hedefi her an görünür.
- Kısa ve sonu belli.
- Aynı ekranda iki kişi.
- Tarayıcıda, kurulumsuz.

**Geride olduklarımız:**

- **İçerik derinliği:** tek ada, 15 tarif, tek kaçış.
- **Çeşitlilik:** hayvan çeşidi az; inşa yeri seçilemiyor.
- **Yeniden oynanabilirlik:** ada tohumla değişiyor ama yapı aynı.
- **Müzik:** yok; yalnız efektler ve dalga sesi var.

## Kendi oynayış notları (ekran görüntüleri ve gerçek girdi testinden)

- **Başlangıç:** ilk ekran güneşli kumsal, hedef kartı ve "E basılı: Dal topla" ipucu görünüyor. Oyunun ilk şafağı kaldırıldı; artık karanlık açılmıyor.
- **Üretim paneli:** 15 tarifin hepsi tek ekranda. Malzeme sayısı yeşil/kırmızı, önerilen tarif yıldızla işaretli, engel nedeni ("Pişirmek için yanan ateşin yanında ol") yazılı.
- **Gece:** ateş ve meşale ışık delikleri açıyor, sabaha kalan süre sayılıyor, gece yaklaşınca uyarı yanıp sönüyor.
- **Okunurluk:** 960x540'ta (0,75 ölçek) en küçük yazı 13-14 px'e düşüyor. Okunuyor ama sınırda.
