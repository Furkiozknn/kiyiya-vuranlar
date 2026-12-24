class_name Veri
## Oyunun sabit verisi: eşyalar, tarifler, nesne türleri, zaman ve ihtiyaç ayarları.

# --- Zaman (gerçek saniye) ---
const GUNDUZ_SN := 150.0
const GECE_SN := 60.0
const GUN_SN := GUNDUZ_SN + GECE_SN
## Oyun saati 06:00'da başlar; gündüz 06:00-20:00, gece 20:00-06:00.

# --- İhtiyaçlar (100 üzerinden, saniye başına) ---
const TOK_AZALMA := 100.0 / 380.0
const SU_AZALMA := 100.0 / 290.0
const ACLIK_HASAR := 1.2 # tok ya da su sıfırsa saniyede can kaybı
const SOGUK_HASAR := 0.55 # gece ateşten ve barınaktan uzakta
const CAN_YENILENME := 0.6 # tok ve su yarıdan fazlaysa
const ATES_SICAKLIK_R := 190.0
const BAYGIN_SN := 25.0 # iki kişilikte arkadaşın kaldırma süresi
const KALDIRMA_SN := 2.0

## Zorluk: ihtiyaç ve soğuk hızı, hayvan hasarı, bayılınca kaybolan çanta oranı, hayvan sayısı.
## Rakip incelemesindeki şikâyet iki uçta: "tehlike yok" ve "fazla cezalandırıcı". Oyuncu seçsin.
const ZORLUKLAR := {
	"rahat": {"ad": "Rahat", "ihtiyac": 0.7, "soguk": 0.6, "hayvan": 0.6, "kayip": 0.0, "yengec": 7, "domuz": 4},
	"normal": {"ad": "Normal", "ihtiyac": 1.0, "soguk": 1.0, "hayvan": 1.0, "kayip": 0.5, "yengec": 10, "domuz": 6},
	"zor": {"ad": "Zor", "ihtiyac": 1.35, "soguk": 1.4, "hayvan": 1.4, "kayip": 0.75, "yengec": 14, "domuz": 8},
}
const ZORLUK_SIRA := ["rahat", "normal", "zor"]

## Adalar. bicim: kıyı yarıçapları ve pürüz; ayna: tepe kuzeybatıda; plan: bölgelere dağılan nesneler;
## hayvan: zorluktaki hayvan sayısına çarpan; hava: ilk günlerin havası.
const ADA_SIRA := ["palmiye", "duman"]
const ADALAR := {
	"palmiye": {"ad": "Palmiye Adası", "bilgi": "Bol palmiye, sakin orman.", "bicim": [1520.0, 1020.0, 0.07], "ayna": false,
		"yengec": 1.0, "domuz": 1.0, "hava": ["gunesli", "sicak", "yagmur", "firtina", "gunesli", "sicak", "yagmur", "firtina"],
		"plan": {
			"kumsal": {"dal": 26, "tas": 18, "palmiye": 14, "cali": 7, "sarmasik": 4, "kaya": 10},
			"orman": {"agac": 42, "cali": 18, "sarmasik": 18, "meyve_cali": 11, "dal": 14, "tas": 7, "cakmak": 3, "kayalik": 6},
			"tepe": {"cakmak": 9, "tas": 14, "yuva": 6, "kayalik": 14, "agac": 6, "cali": 4},
		}},
	"duman": {"ad": "Duman Adası", "bilgi": "Kara kum, az palmiye, çok domuz. Bacalar gece ısıtır.", "bicim": [1440.0, 1060.0, 0.1], "ayna": true,
		"yengec": 0.8, "domuz": 1.35, "hava": ["gunesli", "yagmur", "sicak", "firtina", "gunesli", "yagmur", "sicak", "firtina"],
		"plan": {
			"kumsal": {"dal": 24, "tas": 26, "palmiye": 7, "cali": 6, "sarmasik": 4, "kaya": 16, "baca": 2},
			"orman": {"agac": 38, "cali": 18, "sarmasik": 18, "meyve_cali": 14, "dal": 16, "tas": 10, "cakmak": 6, "kayalik": 10, "baca": 3},
			"tepe": {"cakmak": 14, "tas": 18, "yuva": 8, "kayalik": 16, "agac": 5, "cali": 3, "baca": 2},
		}},
}
const BACA_R := 120.0 # buhar bacasının ısıttığı halka

const OYUNCU_HIZ := 175.0
const OYUNCU_R := 16.0
const ERISIM := 62.0 # etkileşim uzaklığı

# --- Eşyalar ---
const ESYALAR := {
	"dal": {"ad": "Dal"},
	"tas": {"ad": "Taş"},
	"yaprak": {"ad": "Yaprak"},
	"lif": {"ad": "Lif"},
	"kutuk": {"ad": "Kütük"},
	"cakmak": {"ad": "Çakmaktaşı"},
	"ip": {"ad": "İp"},
	"bez": {"ad": "Yelken bezi"},
	"pusula": {"ad": "Pusula"},
	"erzak": {"ad": "Yol erzağı"},
	"mesale": {"ad": "Meşale"},
	"hindistan": {"ad": "Hindistancevizi", "tok": 18.0, "su": 22.0},
	"meyve": {"ad": "Yabani meyve", "tok": 10.0, "su": 6.0},
	"yumurta": {"ad": "Kuş yumurtası", "tok": 14.0, "su": 0.0},
	"yengec": {"ad": "Çiğ yengeç", "tok": 6.0, "su": 0.0, "cig": true},
	"balik": {"ad": "Çiğ balık", "tok": 8.0, "su": 0.0, "cig": true},
	"et": {"ad": "Çiğ et", "tok": 8.0, "su": 0.0, "cig": true},
	"yengec_p": {"ad": "Yengeç kızartması", "tok": 30.0, "su": 0.0},
	"balik_p": {"ad": "Balık ızgara", "tok": 38.0, "su": 4.0},
	"et_p": {"ad": "Et kebabı", "tok": 50.0, "su": 0.0},
}

## Aletler oyuncuda değil takımda tutulur (ortak çanta).
const ALETLER := {
	"bicak": "Taş bıçak", "balta": "Balta", "mizrak": "Mızrak", "olta": "Olta", "mesale": "Meşale",
}

## Tarifler. tur: alet | yapi | esya | pisir | kacis
## yer: yapı için kurulma koşulu (serbest | ucurum | sal_yeri), pisir için ateş yanında olmak.
const TARIFLER := [
	{"id": "bicak", "ad": "Taş bıçak", "tur": "alet", "gerek": {"tas": 2, "dal": 1},
		"aciklama": "Sarmaşık keser, hindistancevizi açar."},
	{"id": "ates", "ad": "Kamp ateşi", "tur": "yapi", "yer": "serbest", "gerek": {"dal": 4, "tas": 3},
		"aciklama": "Gece ısıtır ve pişirir. Halkası korur, ışığı yengeçleri çevresine toplar."},
	{"id": "balta", "ad": "Balta", "tur": "alet", "gerek": {"dal": 2, "tas": 2, "lif": 2},
		"aciklama": "Ağaç keser: kütük."},
	{"id": "ip", "ad": "İp", "tur": "esya", "gerek": {"lif": 2}, "aciklama": "Sal, merdiven ve aletler için."},
	{"id": "su_kabi", "ad": "Yağmur toplayıcı", "tur": "yapi", "yer": "serbest", "gerek": {"yaprak": 4, "dal": 3},
		"aciklama": "Yağmurda dolar, her sabah çiy toplar."},
	{"id": "mizrak", "ad": "Mızrak", "tur": "alet", "gerek": {"dal": 3, "cakmak": 2, "ip": 1},
		"aciklama": "Domuza karşı. Av eti verir."},
	{"id": "olta", "ad": "Olta", "tur": "alet", "gerek": {"dal": 2, "ip": 2},
		"aciklama": "Kıyıda balık tut."},
	{"id": "mesale", "ad": "Meşale", "tur": "alet", "gerek": {"dal": 1, "lif": 1},
		"aciklama": "Bir gece ısıtır. Ama ışığı yengeçleri ve domuzları uzaktan çeker."},
	{"id": "barinak", "ad": "Barınak", "tur": "yapi", "yer": "serbest", "gerek": {"kutuk": 6, "yaprak": 8, "ip": 3},
		"aciklama": "Gece uyu, yağmurdan korun, bayılınca burada uyan."},
	{"id": "merdiven", "ad": "İp merdiven", "tur": "yapi", "yer": "ucurum", "gerek": {"ip": 4, "kutuk": 2},
		"aciklama": "Uçurumun dibinde kur: tepeye çıkış."},
	{"id": "yengec_p", "ad": "Yengeç kızartması", "tur": "pisir", "gerek": {"yengec": 1}, "aciklama": "Ateş başında."},
	{"id": "balik_p", "ad": "Balık ızgara", "tur": "pisir", "gerek": {"balik": 1}, "aciklama": "Ateş başında."},
	{"id": "et_p", "ad": "Et kebabı", "tur": "pisir", "gerek": {"et": 1}, "aciklama": "Ateş başında."},
	{"id": "erzak", "ad": "Yol erzağı", "tur": "esya", "gerek": {"et_p": 1, "balik_p": 1, "hindistan": 2},
		"aciklama": "Denizde günlerce yetecek yiyecek. Av eti ve balık ister."},
	{"id": "sal", "ad": "Sal", "tur": "kacis", "yer": "sal_yeri", "gerek": {"kutuk": 10, "ip": 6, "bez": 2, "pusula": 1, "erzak": 1},
		"aciklama": "Sal yerinde kur ve adadan kaç."},
	{"id": "isaret", "ad": "İşaret ateşi", "tur": "yapi", "yer": "zirve", "gerek": {"kutuk": 6, "tas": 6, "ip": 3},
		"aciklama": "Tepede kur. Gemi geçen gece yak ve söndürme: kurtulursun."},
]

## Dünyadaki nesne türleri.
## r: çarpışma yarıçapı (0: içinden geçilir), sure: toplama süresi (sn),
## alet: gereken alet, ver: {esya: [en az, en çok]}, yenilen: yeniden büyüme (gün), kalir: toplanınca kalır mı.
const NESNELER := {
	"dal": {"r": 0.0, "sure": 0.6, "ver": {"dal": [1, 1]}, "yenilen": 1.0},
	"tas": {"r": 0.0, "sure": 0.7, "ver": {"tas": [1, 1]}, "yenilen": 1.5},
	"palmiye": {"r": 18.0, "sure": 1.3, "ver": {"hindistan": [1, 2]}, "yenilen": 1.2, "kalir": true},
	"cali": {"r": 0.0, "sure": 1.0, "ver": {"yaprak": [2, 2], "lif": [0, 1]}, "yenilen": 1.0},
	"sarmasik": {"r": 0.0, "sure": 1.3, "alet": "bicak", "ver": {"lif": [3, 3]}, "yenilen": 1.0},
	"meyve_cali": {"r": 0.0, "sure": 0.7, "ver": {"meyve": [2, 3]}, "yenilen": 1.0, "kalir": true},
	"agac": {"r": 22.0, "sure": 3.0, "alet": "balta", "ver": {"kutuk": [2, 2], "yaprak": [1, 2]}, "yenilen": 2.0, "kalir": true},
	"cakmak": {"r": 0.0, "sure": 1.0, "ver": {"cakmak": [1, 1]}, "yenilen": 2.0},
	"yuva": {"r": 0.0, "sure": 0.8, "ver": {"yumurta": [1, 2]}, "yenilen": 1.5, "kalir": true},
	"dere": {"r": 0.0, "sure": 1.0, "su": 35.0, "kalir": true, "sinirsiz": true},
	"sik_sarmasik": {"r": 54.0, "sure": 2.2, "alet": "bicak", "ver": {"lif": [3, 3]}, "kapi": true},
	"sandik": {"r": 20.0, "sure": 1.5, "kapi": true},
	"kaya": {"r": 26.0, "dekor": true},
	"kayalik": {"r": 34.0, "dekor": true},
	"baca": {"r": 20.0, "dekor": true},
}

## Hayvanlar.
const HAYVANLAR := {
	"yengec": {"r": 12.0, "can": 1, "hiz": 60.0, "hasar": 6.0, "ver": {"yengec": [1, 1]}, "sure": 0.5},
	"domuz": {"r": 22.0, "can": 3, "hiz": 70.0, "kosu": 330.0, "hasar": 24.0, "ver": {"et": [2, 3]}},
}

## Hava. su_carpan: susuzluk hızı, soguk: gece soğuğu çarpanı, ates: ateşin yakıt tüketim çarpanı.
const HAVALAR := {
	"gunesli": {"ad": "Güneşli", "su_carpan": 1.0, "soguk": 1.0, "ates": 1.0, "yagmur": 0.0},
	"sicak": {"ad": "Kavurucu sıcak", "su_carpan": 1.5, "soguk": 0.6, "ates": 1.0, "yagmur": 0.0},
	"yagmur": {"ad": "Yağmurlu", "su_carpan": 0.8, "soguk": 1.4, "ates": 2.0, "yagmur": 1.0},
	"firtina": {"ad": "Fırtına", "su_carpan": 0.8, "soguk": 1.9, "ates": 3.0, "yagmur": 1.0},
}
## Günlere göre hava: ADALAR.hava (gün 1'den). Fırtına gecesi kıyıya enkaz sandığı vurur.

const ATES_YAKIT_GUN := 1.5 # kamp ateşi bu kadar gün yanar; 2 dal ile tazelenir
const SU_KABI_KAPASITE := 4

# --- İşaret ateşi: ikinci kaçış yolu. Tek günlerin gecesi (3, 5, 7...) ufuktan gemi geçer; fırtınada geçmez. ---
const ISARET_YANMA := 36.0 # geminin görmesi için ateşin toplam yanması gereken süre (sn)
const ISARET_KUTUK := 8.0 # bir kütük bu kadar saniye yakar
const ISARET_DOLU := 24.0
const ISARET_DEVIRME := 5.0 # domuz ateşe çarpınca dağılan yakıt (sn)
const ISARET_DOMUZ_SN := 9.0 # ışığa bu aralıkla domuz gelir (zorluğa göre değişir)

# --- Market: kumsaldan toplanan deniz kabuğuyla alınır. "tek" olanlar yeni oyunun başında harcanır, ötekiler kalıcıdır. ---
const MARKET := [
	{"id": "kumanya", "ad": "Gemici kumanyası", "acik": "Yalnız yeni adada: karnın tok, susuzluğun geçmiş başlarsın.", "fiyat": 4, "sev": 1, "sinir": 1, "tek": true},
	{"id": "odun", "ad": "Kuru odun bağı", "acik": "Yalnız yeni adada: çantanda 6 dal ve 3 taşla başlarsın.", "fiyat": 3, "sev": 1, "sinir": 2, "tek": true},
	{"id": "halat", "ad": "Halat kangalı", "acik": "Yalnız yeni adada: çantanda 2 iple başlarsın.", "fiyat": 4, "sev": 1, "sinir": 2, "tek": true},
	{"id": "zift", "ad": "Zift kovası", "acik": "Yalnız yeni adada: çantanda 2 meşaleyle başlarsın.", "fiyat": 5, "sev": 2, "sinir": 1, "tek": true},
	{"id": "takim", "ad": "Marangoz takımı", "acik": "Yalnız yeni adada: taş bıçak ve baltayla başlarsın.", "fiyat": 10, "sev": 2, "sinir": 1, "tek": true},
	{"id": "merhem", "ad": "Tuz merhemi", "acik": "Yalnız yeni adada: canın bitince bir kez 50 canla ayakta kalırsın.", "fiyat": 8, "sev": 3, "sinir": 2, "tek": true},
	{"id": "matara", "ad": "Bakır matara", "acik": "Kalıcı: her kademe susuzluğu onda bir yavaşlatır.", "fiyat": [12, 20, 32], "sev": [2, 4, 6], "sinir": 3},
	{"id": "sepet", "ad": "Sağlam sepet", "acik": "Kalıcı: bayılınca kaybın her kademede üçte bir azalır.", "fiyat": [12, 22], "sev": [2, 5], "sinir": 2},
	{"id": "sapka_bandana", "ad": "Kızıl bandana", "acik": "Görünüş: başında kızıl bandana olur.", "fiyat": 12, "sev": 2, "sinir": 1, "ozel": true, "kd": "n", "grup": "sapka"},
	{"id": "eldiven", "ad": "Tamirci eldiveni", "acik": "Kalıcı: her şeyi dörtte bir daha çabuk toplarsın.", "fiyat": 18, "sev": 2, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "ag", "ad": "Kıyı ağı", "acik": "Kalıcı: her sabah çantana 1 balık girer.", "fiyat": 22, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "ocak", "ad": "Taş ocak", "acik": "Kalıcı: kamp ateşi iki kat uzun yanar.", "fiyat": 22, "sev": 3, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "sapka_cicek", "ad": "Çiçek tacı", "acik": "Görünüş: başında ada çiçeklerinden taç olur.", "fiyat": 16, "sev": 4, "sinir": 1, "ozel": true, "kd": "n", "grup": "sapka"},
	{"id": "pelerin", "ad": "Yelken pelerin", "acik": "Kalıcı: gece soğuğu canını yarı hızda alır.", "fiyat": 28, "sev": 4, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "ayna", "ad": "İşaret aynası", "acik": "Kalıcı: gemi işaret ateşini dörtte bir daha çabuk görür.", "fiyat": 32, "sev": 5, "sinir": 1, "ozel": true, "kd": "n"},
	{"id": "sapka_kaptan", "ad": "Kaptan şapkası", "acik": "Görünüş: başında batan geminin kaptan şapkası olur.", "fiyat": 28, "sev": 6, "sinir": 1, "ozel": true, "kd": "a", "grup": "sapka"},
	{"id": "kizak", "ad": "Kütük kızağı", "acik": "Kalıcı: her ağaçtan 1 kütük fazla çıkar.", "fiyat": 36, "sev": 6, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "papagan", "ad": "Papağan", "acik": "Kalıcı: omzunda gezer, her sabah 2 yabani meyve getirir.", "fiyat": 50, "sev": 7, "sinir": 1, "ozel": true, "kd": "a"},
	{"id": "alev_deniz", "ad": "Yakamoz ateşi", "acik": "Görünüş: kamp ateşi turkuaz alevle yanar.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "alev", "kd": "e", "kosul": "Bir adadan kaç"},
	{"id": "sapka_korsan", "ad": "Korsan şapkası", "acik": "Görünüş: başında altın şeritli korsan şapkası olur.", "fiyat": 0, "sev": 1, "sinir": 1, "ozel": true, "grup": "sapka", "kd": "e", "kosul": "Bütün adalardan kaç"},
]
const MARKET_ESIK := [20, 60, 120, 210, 330, 480, 680] # 2-8. seviye için gereken puan
const PUAN_SABAH := 10
const PUAN_KACIS := 50
const KABUK_KACIS := {"rahat": 10, "normal": 15, "zor": 25}
const KABUK_SAYI := 10 # kumsalda; ilk gün yarısı, sonra her sabah hepsi yenilenir
const KABUK_R := 32.0 # üstünden geçince toplanır
const MERHEM_CAN := 50.0
