class_name Dunya
## Oyunun bütün durumu ve kuralları. Görünümden ve girdi aygıtından bağımsızdır:
## her adımda oyuncu başına bir girdi sözlüğü alır (çevrimiçi eklemek için durum ile girdi ayrı).
## Girdi: {"hareket": Vector2, "etkiles": bool (basılı), "ye": bool (bu adımda basıldı), "uret": String (tarif id)}

var ada := Ada.new()
var rng := RandomNumberGenerator.new()
var t := 0.0 # oyunun başından beri geçen saniye
var nesneler: Array = []
var hayvanlar: Array = []
var yapilar: Array = []
var oyuncular: Array = []
var canta: Dictionary = {}
var aletler: Dictionary = {}
var olaylar: Array = []
var orman_acik := false
var ucurum_acik := false
var bitti := false
var kesfedilen: Dictionary = {"kumsal": true}
var ist: Dictionary = {}
var _sonraki_id := 1
var _gun_onceki := 1
var _gece_onceki := false
var _yagmur_sayac := 0.0
var _firtina_vurdu: Dictionary = {}
var zorluk := "normal"
var zirve := Vector2.ZERO # işaret ateşinin yeri (tepede açık bir nokta)
var gemi_gordu := 0.0 # 0..1: gemi işareti ne kadar gördü
var kacis_yolu := "" # sal | isaret
var _isaret_domuz_t := 0.0
var esya: Dictionary = {} # marketten gelenler: kimlik -> kademe ya da kalan adet
var kabuklar: Array = [] # {p, var}: kumsaldaki deniz kabukları
var bekler := 0 # ilk gün toplanan kabuk; ilk sabah cüzdana geçer (yeni ada açıp bedava kabuk toplanmasın)
## Nesne ızgarası: hücre -> nesne indeksleri (yakın sorgular için).
const KUR_MENZIL := 150.0 # yapı yeri seçilirken oyuncudan en çok uzaklık
const YERSIZ := Vector2(-9999, -9999)
const IZ := 128.0
const YAPI_R := {"ates": 16.0, "su_kabi": 16.0, "barinak": 40.0, "merdiven": 0.0, "isaret": 24.0}
const IP_X := 1500.0 # iki oyuncu arası en çok yatay uzaklık
const IP_Y := 780.0
var _izgara: Dictionary = {}
var _yenilen_t := -1.0
var _korku := {} # oyuncu konumu -> ateşin sıcağında mı (adım boyunca)
var _yakin := {} # hücre -> çevresindeki nesneler (nesne eklenince boşalır)


func kur(tohum: int, oyuncu_sayisi: int = 1, zor: String = "normal", ada_turu: String = "palmiye") -> void:
	zorluk = zor if Veri.ZORLUKLAR.has(zor) else "normal"
	rng.seed = tohum
	ada.kur(tohum, ada_turu)
	t = 0.0
	nesneler = []
	hayvanlar = []
	yapilar = []
	canta = {}
	aletler = {}
	olaylar = []
	orman_acik = false
	ucurum_acik = false
	bitti = false
	kesfedilen = {"kumsal": true}
	esya = {}
	kabuklar = []
	_firtina_vurdu = {}
	_izgara = {}
	_yakin = {}
	ist = {"toplanan": 0, "uretilen": 0, "bayilma": 0, "hasar": 0.0, "avlanan": 0, "yenilen": 0, "kesif_gun": {}}
	_dagit()
	zirve = _zirve_bul()
	gemi_gordu = 0.0
	kacis_yolu = ""
	oyuncular = []
	for i in oyuncu_sayisi:
		oyuncular.append(_yeni_oyuncu(ada.baslangic + Vector2(i * 40 - (oyuncu_sayisi - 1) * 20, 0)))
	_gun_onceki = 1
	_gece_onceki = false


## Marketten alınan ürünün kademesi (0: yok).
func guc(ad: String) -> int:
	return int(esya.get(ad, 0))


## Marketten getirilenlerle başla (kur'dan sonra bir kez).
func getir(getirilen: Dictionary) -> void:
	esya = getirilen.duplicate()
	if guc("kumanya") > 0:
		for o: Dictionary in oyuncular:
			o["tok"] = 100.0
			o["su"] = 100.0
	for u: Array in [["odun", {"dal": 6, "tas": 3}], ["halat", {"ip": 2}], ["zift", {"mesale": 2}]]:
		for e: String in u[1]:
			if guc(u[0]) > 0:
				canta[e] = int(canta.get(e, 0)) + int(u[1][e]) * guc(u[0])
	if guc("takim") > 0:
		aletler["bicak"] = true
		aletler["balta"] = true


## Kumsala deniz kabuklarını serper. Kendi rastgeleliği var: ada ve eski kayıtlar değişmez.
func kabuk_dok() -> void:
	kabuklar = []
	bekler = 0
	var r := RandomNumberGenerator.new()
	r.seed = ada.tohum * 31 + 7
	var aralik := 260.0
	for i in 6000:
		if kabuklar.size() >= Veri.KABUK_SAYI:
			break
		if i % 1500 == 1499:
			aralik *= 0.6
		var p := Vector2(r.randf_range(0, Ada.BOYUT.x), r.randf_range(0, Ada.BOYUT.y))
		if not ada.karada(p, 24.0) or ada.bolge(p) != "kumsal" or ada.kiyi_uzaklik(p) > 130.0:
			continue
		if kabuklar.any(func(k: Dictionary) -> bool: return p.distance_to(k["p"]) < aralik) \
				or yakin_nesneler(p).any(func(k: int) -> bool: return p.distance_to(nesneler[k]["p"]) < engel_r(nesneler[k]) + 30.0):
			continue
		kabuklar.append({"p": p, "var": true})
	kabuklar.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return ada.baslangic.distance_to(x["p"]) < ada.baslangic.distance_to(y["p"]))
	for i in kabuklar.size():
		kabuklar[i]["var"] = i < Veri.KABUK_SAYI / 2


## Seçili zorluğun ayarı.
func zr(k: String) -> float:
	return float(Veri.ZORLUKLAR[zorluk][k])


func _yeni_oyuncu(p: Vector2) -> Dictionary:
	return {"p": p, "yon": Vector2.UP, "can": 100.0, "tok": 80.0, "su": 75.0, "baygin": false, "baygin_t": 0.0,
		"hedef": -1, "hedef_tur": "", "is_t": 0.0, "hasar_t": 0.0, "saldiri_t": 0.0, "mesale": false,
		"hiz": Vector2.ZERO, "uyari_t": 0.0}


# ---------------------------------------------------------------- yerleşim

func _nesne_ekle(tur: String, p: Vector2, ek: Dictionary = {}) -> Dictionary:
	var n := {"id": _sonraki_id, "tur": tur, "p": p, "var": true, "dolu": true, "yenilen_t": 0.0}
	n.merge(ek)
	_sonraki_id += 1
	nesneler.append(n)
	var h := Vector2i(int(p.x / IZ), int(p.y / IZ))
	if not _izgara.has(h):
		_izgara[h] = []
	_izgara[h].append(nesneler.size() - 1)
	_yakin.clear()
	return n


## p çevresindeki nesne indeksleri (r en çok IZ).
func yakin_nesneler(p: Vector2) -> Array:
	var c := Vector2i(int(p.x / IZ), int(p.y / IZ))
	if _yakin.has(c):
		return _yakin[c]
	var sonuc: Array = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var h := c + Vector2i(dx, dy)
			if _izgara.has(h):
				sonuc.append_array(_izgara[h])
	_yakin[c] = sonuc
	return sonuc


func _dagit() -> void:
	var plan: Dictionary = Veri.ADALAR[ada.tur]["plan"]
	for b: String in plan:
		for tur: String in plan[b]:
			for i in int(plan[b][tur]):
				var p := _bos_nokta(b, 70.0 if tur in ["palmiye", "agac", "kayalik", "kaya"] else 40.0)
				_nesne_ekle(tur, p)
	_nesne_ekle("sik_sarmasik", ada.orman_kapi, {"acik": false})
	_nesne_ekle("sandik", ada.tepe_sandik, {"acik": false, "icerik": {"pusula": 1, "bez": 1, "ip": 1}})
	for i in ada.dere.size():
		_nesne_ekle("dere", ada.dere[i])
	for i in roundi(zr("yengec") * Veri.ADALAR[ada.tur]["yengec"]):
		_hayvan_ekle("yengec", _bos_nokta("kumsal", 40.0))
	for i in roundi(zr("domuz") * Veri.ADALAR[ada.tur]["domuz"]):
		_hayvan_ekle("domuz", _bos_nokta("orman", 60.0))


## Tepede, denize yakın ama çevresi açık nokta. Rastgelelik kullanmaz: eski kayıtlardaki ada değişmez.
func _zirve_bul() -> Vector2:
	var sec := ada.tepe_sandik
	var en := -INF
	for y in range(200, 1300, 50):
		for x in range(2300, 3400, 50):
			var p := Vector2(x if ada.yon > 0.0 else Ada.BOYUT.x - x, y)
			if not ada.karada(p, 110.0) or ada.bolge(p) != "tepe" or not ada._sinira_uzak(p, 110.0):
				continue
			var acik := minf(130.0, p.distance_to(ada.tepe_sandik) - 60.0)
			for k: int in yakin_nesneler(p):
				var n: Dictionary = nesneler[k]
				acik = minf(acik, (n["p"] as Vector2).distance_to(p) - engel_r(n))
			var puan := acik - absf(ada.kiyi_uzaklik(p) - 170.0) * 0.25
			if puan > en:
				en = puan
				sec = p
	return sec


func _bos_nokta(bolge: String, aralik: float) -> Vector2:
	var p := Vector2.ZERO
	for deneme in 30:
		p = ada.rastgele_nokta(bolge)
		if p.distance_to(ada.baslangic) < 90.0 or p.distance_to(ada.orman_kapi) < 90.0 or p.distance_to(ada.ucurum_kapi) < 90.0:
			continue
		if p.distance_to(ada.sal_yeri) < 80.0:
			continue
		var yakin := false
		for k: int in yakin_nesneler(p):
			var n: Dictionary = nesneler[k]
			if (n["p"] as Vector2).distance_squared_to(p) < aralik * aralik:
				yakin = true
				break
		if not yakin:
			return p
	return p


func _hayvan_ekle(tur: String, p: Vector2) -> Dictionary:
	var h := {"id": _sonraki_id, "tur": tur, "p": p, "ev": p, "can": Veri.HAYVANLAR[tur]["can"], "durum": "gez",
		"t": rng.randf_range(0.5, 2.5), "yon": Vector2.RIGHT.rotated(rng.randf() * TAU), "hedef": Vector2.ZERO,
		"vurus_t": 0.0, "olu_t": 0.0}
	_sonraki_id += 1
	hayvanlar.append(h)
	return h


# ---------------------------------------------------------------- zaman

func gun() -> int:
	return int(t / Veri.GUN_SN) + 1


func gun_ici() -> float:
	return fmod(t, Veri.GUN_SN)


func gece() -> bool:
	return gun_ici() >= Veri.GUNDUZ_SN


## Oyun saati (dakika, 0..1440). Gündüz 06:00-20:00, gece 20:00-06:00.
func saat_dk() -> float:
	var g := gun_ici()
	if g < Veri.GUNDUZ_SN:
		return 360.0 + g / Veri.GUNDUZ_SN * 840.0
	return fmod(1200.0 + (g - Veri.GUNDUZ_SN) / Veri.GECE_SN * 600.0, 1440.0)


## 0 öğle, 1 gece yarısı: görünüm için karanlık oranı.
func karanlik() -> float:
	var g := gun_ici()
	var gs := Veri.GUNDUZ_SN
	if g < 12.0 and t > Veri.GUN_SN:
		return 1.0 - g / 12.0 * 0.9 - 0.1 # şafak
	if g < gs - 18.0:
		return 0.0
	if g < gs:
		return (g - (gs - 18.0)) / 18.0 * 0.85
	return 0.85 + 0.15 * sin((g - gs) / Veri.GECE_SN * PI)


func hava() -> String:
	var g := gun()
	var sira: Array = Veri.ADALAR[ada.tur]["hava"]
	if g <= sira.size():
		return sira[g - 1]
	var r := RandomNumberGenerator.new()
	r.seed = ada.tohum * 31 + g
	return ["gunesli", "sicak", "yagmur", "firtina"][r.randi() % 4]


## Bu günün gecesi ufuktan gemi geçer mi?
func gemi_gunu() -> bool:
	return gun() >= 3 and gun() % 2 == 1 and hava() != "firtina"


func gemi_var() -> bool:
	return gece() and gemi_gunu()


## Geminin yeri: tepe kıyısının açığından, gece boyunca bir uçtan öbürüne.
func gemi_konum() -> Vector2:
	var kiyi := zirve
	var en := INF
	for q: Vector2 in ada.kiyi:
		if q.distance_to(zirve) < en:
			en = q.distance_to(zirve)
			kiyi = q
	var disari := (kiyi - zirve).normalized()
	var yan := disari.orthogonal()
	var s := clampf((gun_ici() - Veri.GUNDUZ_SN) / Veri.GECE_SN, 0.0, 1.0)
	return kiyi + disari * 120.0 + yan * lerpf(-620.0, 620.0, s)


func isaret() -> Dictionary:
	for y: Dictionary in yapilar:
		if y["tur"] == "isaret":
			return y
	return {}


func hava_veri() -> Dictionary:
	return Veri.HAVALAR[hava()]


# ---------------------------------------------------------------- adım

func adim(dt: float, girdiler: Array) -> void:
	if bitti:
		return
	olaylar = []
	t += dt
	_zaman_olaylari()
	for i in oyuncular.size():
		var g: Dictionary = girdiler[i] if i < girdiler.size() else {}
		_oyuncu_adim(i, dt, g)
	_hayvanlar_adim(dt)
	_yapilar_adim(dt)
	_isaret_adim(dt)
	if absf(t - _yenilen_t) > 0.0999: # yenilenme saniyede on kez yeter
		_yenilen_t = t
		_yenilenme()
	_bayilma_denetle(dt)


func _zaman_olaylari() -> void:
	var g := gun()
	if g != _gun_onceki:
		_gun_onceki = g
		olaylar.append({"tur": "sabah", "gun": g, "hava": hava()})
		for k: Dictionary in kabuklar:
			k["var"] = true
		var gelen := {}
		if guc("ag") > 0:
			gelen["balik"] = 1
		if guc("papagan") > 0:
			gelen["meyve"] = 2
		for e: String in gelen:
			canta[e] = int(canta.get(e, 0)) + int(gelen[e])
		if not gelen.is_empty():
			olaylar.append({"tur": "topladi", "esyalar": gelen, "p": oyuncular[0]["p"]})
		for y: Dictionary in yapilar:
			if y["tur"] == "su_kabi":
				y["su"] = mini(Veri.SU_KABI_KAPASITE, int(y["su"]) + 1)
		for o: Dictionary in oyuncular:
			o["mesale"] = false
		if g >= 2:
			_kiyi_sandigi(g)
	var gc := gece()
	if gc != _gece_onceki:
		_gece_onceki = gc
		if not gc:
			if gemi_gordu > 0.0:
				olaylar.append({"tur": "gemi_gitti"})
			gemi_gordu = 0.0
		if gc:
			olaylar.append({"tur": "gece"})
			_isaret_domuz_t = 3.0
			if gemi_gunu():
				olaylar.append({"tur": "gemi"})
			for o: Dictionary in oyuncular:
				if not o["mesale"] and int(canta.get("mesale", 0)) > 0:
					canta["mesale"] = int(canta["mesale"]) - 1
					o["mesale"] = true
					olaylar.append({"tur": "mesale_yandi"})
			if hava() == "firtina" and not _firtina_vurdu.has(g):
				_firtina_vurdu[g] = true
				_enkaz_vur()


## Her sabah kumsala küçük bir sandık vurur: yürümeye ve kıyıyı taramaya sebep.
func _kiyi_sandigi(g: int) -> void:
	var p := ada.rastgele_nokta("kumsal", 40.0)
	for i in 40:
		var q := ada.rastgele_nokta("kumsal", 30.0)
		if ada.kiyi_uzaklik(q) < 110.0:
			p = q
			break
	var secenek := [{"ip": 2}, {"hindistan": 2, "dal": 2}, {"mesale": 1, "lif": 2}, {"ip": 1, "kutuk": 2}, {"balik": 2}, {"tas": 3, "ip": 1}]
	var icerik: Dictionary = secenek[(g + ada.tohum) % secenek.size()]
	_nesne_ekle("sandik", p, {"acik": false, "icerik": icerik.duplicate(), "gunluk": true})
	olaylar.append({"tur": "kiyi_sandik", "p": p})


## Fırtına gecesi kumsala enkaz sandığı vurur (ilki yelken bezi taşır).
func _enkaz_vur() -> void:
	var p := ada.rastgele_nokta("kumsal", 50.0)
	for i in 40:
		var q := ada.rastgele_nokta("kumsal", 30.0)
		if ada.kiyi_uzaklik(q) < 90.0:
			p = q
			break
	var icerik := {"ip": 2, "dal": 3}
	if not _firtina_vurdu.has("bez"):
		_firtina_vurdu["bez"] = true
		icerik["bez"] = 1
	_nesne_ekle("sandik", p, {"acik": false, "icerik": icerik, "enkaz": true})
	for i in 6:
		_nesne_ekle("dal", _bos_nokta("kumsal", 30.0))
	olaylar.append({"tur": "enkaz", "p": p})


func _oyuncu_adim(i: int, dt: float, g: Dictionary) -> void:
	var o: Dictionary = oyuncular[i]
	o["hasar_t"] = maxf(0.0, float(o["hasar_t"]) - dt)
	o["saldiri_t"] = maxf(0.0, float(o["saldiri_t"]) - dt)
	o["uyari_t"] = maxf(0.0, float(o["uyari_t"]) - dt)
	if o["baygin"]:
		o["hiz"] = Vector2.ZERO
		return
	# İhtiyaçlar.
	var hv := hava_veri()
	o["tok"] = maxf(0.0, float(o["tok"]) - Veri.TOK_AZALMA * zr("ihtiyac") * dt)
	o["su"] = maxf(0.0, float(o["su"]) - Veri.SU_AZALMA * float(hv["su_carpan"]) * zr("ihtiyac") * (1.0 - 0.1 * guc("matara")) * dt)
	var usuyor: bool = gece() and not sicakta(o["p"]) and not o["mesale"]
	if o["tok"] <= 0.0 or o["su"] <= 0.0:
		_hasar(i, Veri.ACLIK_HASAR * dt, "aclik")
	elif o["tok"] > 50.0 and o["su"] > 50.0 and o["can"] < 100.0 and not usuyor:
		o["can"] = minf(100.0, float(o["can"]) + Veri.CAN_YENILENME * dt)
	if usuyor:
		_hasar(i, Veri.SOGUK_HASAR * float(hv["soguk"]) * zr("soguk") * (0.5 if guc("pelerin") > 0 else 1.0) * dt, "soguk")
	# Hareket.
	var h: Vector2 = g.get("hareket", Vector2.ZERO)
	if h.length() > 1.0:
		h = h.normalized()
	if h.length() > 0.02:
		o["yon"] = h.normalized()
	var hedef_hiz := h * Veri.OYUNCU_HIZ
	o["hiz"] = (o["hiz"] as Vector2).lerp(hedef_hiz, minf(1.0, dt * 14.0))
	if (o["hiz"] as Vector2).length() > 2.0:
		var yeni := _hareket_et(o["p"], o["hiz"] * dt, Veri.OYUNCU_R)
		# İki kişide ortak kamera için ip: birbirinden çok uzaklaşamazlar.
		if oyuncular.size() == 2:
			var diger: Vector2 = oyuncular[1 - i]["p"]
			var once := ((o["p"] as Vector2) - diger).abs()
			var sonra := (yeni - diger).abs()
			if sonra.x > IP_X and sonra.x > once.x:
				yeni.x = (o["p"] as Vector2).x
			if sonra.y > IP_Y and sonra.y > once.y:
				yeni.y = (o["p"] as Vector2).y
		o["p"] = yeni
	_kesif(o["p"])
	for k: Dictionary in kabuklar:
		if k["var"] and (o["p"] as Vector2).distance_squared_to(k["p"]) < Veri.KABUK_R * Veri.KABUK_R:
			k["var"] = false
			olaylar.append({"tur": "kabuk", "p": k["p"], "n": 1})
	# Yeme.
	if g.get("ye", false):
		ye(i)
	# Üretim.
	var u: String = g.get("uret", "")
	if u != "":
		var hata := uret(i, u, g.get("yer", YERSIZ))
		if hata != "":
			olaylar.append({"tur": "uyari", "oyuncu": i, "metin": hata})
	# Etkileşim (basılı tutma).
	if g.get("etkiles", false):
		_etkiles(i, dt)
	else:
		o["hedef"] = -1
		o["is_t"] = 0.0


func _kesif(p: Vector2) -> void:
	var b := ada.bolge(p)
	if not kesfedilen.has(b):
		kesfedilen[b] = true
		ist["kesif_gun"][b] = gun()
		olaylar.append({"tur": "yeni_bolge", "bolge": b})


## Isınma: yanan ateşin yakını ya da barınak.
func sicakta(p: Vector2) -> bool:
	for y: Dictionary in yapilar:
		if y["tur"] in ["ates", "isaret"] and float(y["yakit"]) > 0.0 and p.distance_to(y["p"]) < Veri.ATES_SICAKLIK_R:
			return true
		if y["tur"] == "barinak" and p.distance_to(y["p"]) < 90.0:
			return true
	for k: int in yakin_nesneler(p):
		if nesneler[k]["tur"] == "baca" and p.distance_to(nesneler[k]["p"]) < Veri.BACA_R:
			return true
	return false


## Kayarak hareket: önce tam, sonra eksenlerden biri, sonra eğik kıyı boyunca iki yana.
func _hareket_et(p: Vector2, d: Vector2, r: float) -> Vector2:
	if d.length() < 0.01:
		return p
	if gecilebilir(p, p + d, r):
		return p + d
	for deneme: Vector2 in [Vector2(d.x, 0), Vector2(0, d.y), d.rotated(0.6) * 0.8, d.rotated(-0.6) * 0.8]:
		if deneme.length() < 0.01:
			continue
		var q := p + deneme
		if gecilebilir(p, q, r):
			return q
	return p


func gecilebilir(a: Vector2, b: Vector2, r: float) -> bool:
	if not ada.karada(b, r * 0.6):
		return false
	if ada.sinir_keser(a, b, orman_acik, ucurum_acik):
		return false
	for k: int in yakin_nesneler(b):
		var n: Dictionary = nesneler[k]
		var np: Vector2 = n["p"]
		if np.distance_squared_to(b) > 10000.0: # en büyük engel 54, en büyük gövde 14
			continue
		var nr := engel_r(n)
		if nr <= 0.0:
			continue
		if np.distance_squared_to(b) < (nr + r) * (nr + r) and np.distance_squared_to(b) < np.distance_squared_to(a):
			return false
	for y: Dictionary in yapilar:
		var yr := float(y["r"])
		if yr > 0.0:
			var yp: Vector2 = y["p"]
			if yp.distance_squared_to(b) < (yr + r) * (yr + r) and yp.distance_squared_to(b) < yp.distance_squared_to(a):
				return false
	return true


func engel_r(n: Dictionary) -> float:
	var v: Dictionary = Veri.NESNELER[n["tur"]]
	var r := float(v.get("r", 0.0))
	if r <= 0.0:
		return 0.0
	if v.get("kapi", false) and n.get("acik", false) and n["tur"] == "sik_sarmasik":
		return 0.0
	if n["tur"] == "agac" and not n["dolu"]:
		return 10.0 # kütük
	return r


# ---------------------------------------------------------------- etkileşim

## Oyuncunun önündeki en uygun hedefi bulur: [tür, indeks].  tür: arkadas | hayvan | nesne | yapi | kiyi | ""
func hedef_bul(i: int) -> Array:
	var o: Dictionary = oyuncular[i]
	var p: Vector2 = o["p"]
	var on: Vector2 = p + (o["yon"] as Vector2) * 18.0
	for j in oyuncular.size():
		if j != i and oyuncular[j]["baygin"] and p.distance_to(oyuncular[j]["p"]) < Veri.ERISIM + 10.0:
			return ["arkadas", j]
	# İşaret ateşi sönmek üzereyse ya da mızrak yoksa, araya giren domuz kütük atmayı engellemez.
	for j in yapilar.size():
		var y: Dictionary = yapilar[j]
		if y["tur"] == "isaret" and (not aletler.has("mizrak") or float(y["yakit"]) < 5.0) and _yapi_etkilesilir(y) \
				and on.distance_to(y["p"]) - float(y["r"]) * 0.7 < Veri.ERISIM:
			return ["yapi", j]
	var en := INF
	var sec := ["", -1]
	for j in hayvanlar.size():
		var h: Dictionary = hayvanlar[j]
		if h["durum"] == "olu":
			continue
		var d := on.distance_to(h["p"]) - float(Veri.HAYVANLAR[h["tur"]]["r"])
		if d < Veri.ERISIM - 10.0 and d < en:
			en = d
			sec = ["hayvan", j]
	if sec[0] != "":
		return sec
	for j: int in yakin_nesneler(p):
		var n: Dictionary = nesneler[j]
		if not n["var"] or not etkilesilebilir(n):
			continue
		var d := on.distance_to(n["p"]) - engel_r(n) * 0.7
		if d < Veri.ERISIM and d < en:
			en = d
			sec = ["nesne", j]
	for j in yapilar.size():
		var y: Dictionary = yapilar[j]
		var d := on.distance_to(y["p"]) - float(y["r"]) * 0.7
		if d < Veri.ERISIM and d < en and _yapi_etkilesilir(y):
			en = d
			sec = ["yapi", j]
	if sec[0] == "" and aletler.has("olta") and ada.kiyi_seridinde(p) and not ada.karada(p + (o["yon"] as Vector2) * 70.0):
		return ["kiyi", 0]
	return sec


## hedef_bul sonucunun dünya konumu (yoksa çok uzak bir nokta).
func hedef_konum(h: Array) -> Vector2:
	match h[0]:
		"arkadas":
			return oyuncular[h[1]]["p"]
		"hayvan":
			return hayvanlar[h[1]]["p"]
		"nesne":
			return nesneler[h[1]]["p"]
		"yapi":
			return yapilar[h[1]]["p"]
	return Vector2(-99999, -99999)


func etkilesilebilir(n: Dictionary) -> bool:
	var v: Dictionary = Veri.NESNELER[n["tur"]]
	if v.get("dekor", false):
		return false
	if v.get("kapi", false):
		return not n.get("acik", false)
	if v.get("sinirsiz", false):
		return true
	return n["dolu"]


func _yapi_etkilesilir(y: Dictionary) -> bool:
	match y["tur"]:
		"ates":
			return int(canta.get("dal", 0)) >= 2 and float(y["yakit"]) < Veri.ATES_YAKIT_GUN * 0.7
		"su_kabi":
			return int(y["su"]) > 0
		"barinak":
			return gece()
		"isaret":
			return gemi_var() and int(canta.get("kutuk", 0)) >= 1 and float(y["yakit"]) < Veri.ISARET_DOLU - Veri.ISARET_KUTUK
	return false


## Hedefin toplama süresi ve eksik alet.
func is_suresi(tur: String, idx: int) -> float:
	match tur:
		"arkadas":
			return Veri.KALDIRMA_SN
		"hayvan":
			return float(Veri.HAYVANLAR[hayvanlar[idx]["tur"]].get("sure", 0.0))
		"nesne":
			return float(Veri.NESNELER[nesneler[idx]["tur"]]["sure"]) * (0.75 if guc("eldiven") > 0 else 1.0)
		"yapi":
			return 0.6 if yapilar[idx]["tur"] != "barinak" else 1.0
		"kiyi":
			return 3.0
	return 0.0


func _etkiles(i: int, dt: float) -> void:
	var o: Dictionary = oyuncular[i]
	var h := hedef_bul(i)
	if h[0] == "":
		o["hedef"] = -1
		o["is_t"] = 0.0
		return
	var anahtar: int = (h[1] as int) * 10 + ["arkadas", "hayvan", "nesne", "yapi", "kiyi"].find(h[0])
	if anahtar != o["hedef"]:
		o["hedef"] = anahtar
		o["hedef_tur"] = h[0]
		o["is_t"] = 0.0
	# Gereken alet.
	if h[0] == "nesne":
		var gerek: String = Veri.NESNELER[nesneler[h[1]]["tur"]].get("alet", "")
		if gerek != "" and not aletler.has(gerek):
			if o["uyari_t"] <= 0.0:
				o["uyari_t"] = 2.0
				olaylar.append({"tur": "uyari", "oyuncu": i, "metin": "%s gerekiyor." % Veri.ALETLER[gerek]})
			return
	if h[0] == "hayvan":
		var hay: Dictionary = hayvanlar[h[1]]
		if hay["tur"] == "domuz":
			_saldir(i, h[1])
			return
	o["is_t"] = float(o["is_t"]) + dt
	if o["is_t"] >= is_suresi(h[0], h[1]):
		o["is_t"] = 0.0
		o["hedef"] = -1
		match h[0]:
			"arkadas":
				_kaldir(h[1])
			"hayvan":
				_yakala(i, h[1])
			"nesne":
				_topla(i, h[1])
			"yapi":
				_yapi_kullan(i, h[1])
			"kiyi":
				_balik_tut(i)


func _ver(esyalar: Dictionary, p: Vector2) -> Dictionary:
	var alinan := {}
	for e: String in esyalar:
		var ar: Array = esyalar[e]
		var n := rng.randi_range(int(ar[0]), int(ar[1]))
		if n > 0:
			canta[e] = int(canta.get(e, 0)) + n
			alinan[e] = n
			ist["toplanan"] += n
	if not alinan.is_empty():
		olaylar.append({"tur": "topladi", "esyalar": alinan, "p": p})
	return alinan


func _topla(i: int, idx: int) -> void:
	var n: Dictionary = nesneler[idx]
	var v: Dictionary = Veri.NESNELER[n["tur"]]
	var oyuncu: Dictionary = oyuncular[i]
	if v.has("su"):
		oyuncu["su"] = minf(100.0, float(oyuncu["su"]) + float(v["su"]))
		olaylar.append({"tur": "icti", "oyuncu": i, "p": n["p"]})
		return
	if n["tur"] == "sik_sarmasik":
		n["acik"] = true
		orman_acik = true
		_ver(v["ver"], n["p"])
		olaylar.append({"tur": "kapi_acildi", "kapi": "orman", "p": n["p"]})
		return
	if n["tur"] == "sandik":
		n["acik"] = true
		var ic: Dictionary = n["icerik"]
		var ver := {}
		for e: String in ic:
			ver[e] = [ic[e], ic[e]]
		_ver(ver, n["p"])
		olaylar.append({"tur": "sandik", "p": n["p"], "icerik": ic})
		olaylar.append({"tur": "kabuk", "p": (n["p"] as Vector2) + Vector2(0, 26), "n": 2 if n.get("gunluk", false) else (3 if n.get("enkaz", false) else 5)})
		return
	_ver(v["ver"], n["p"])
	n["dolu"] = false
	if not v.get("kalir", false):
		n["var"] = false
	n["yenilen_t"] = t + float(v.get("yenilen", 1.0)) * Veri.GUN_SN
	if n["tur"] == "agac":
		if guc("kizak") > 0:
			_ver({"kutuk": [1, 1]}, (n["p"] as Vector2) + Vector2(0, 26))
		olaylar.append({"tur": "agac_devrildi", "p": n["p"]})


func _yenilenme() -> void:
	for n: Dictionary in nesneler:
		if not n["dolu"] and float(n["yenilen_t"]) > 0.0 and t >= float(n["yenilen_t"]):
			n["dolu"] = true
			n["var"] = true
			n["yenilen_t"] = 0.0
	for h: Dictionary in hayvanlar:
		if h["durum"] == "olu" and t >= float(h["olu_t"]):
			h["durum"] = "gez"
			h["can"] = Veri.HAYVANLAR[h["tur"]]["can"]
			h["p"] = h["ev"]


func _yapi_kullan(i: int, idx: int) -> void:
	var y: Dictionary = yapilar[idx]
	var o: Dictionary = oyuncular[i]
	match y["tur"]:
		"ates":
			canta["dal"] = int(canta["dal"]) - 2
			y["yakit"] = Veri.ATES_YAKIT_GUN
			olaylar.append({"tur": "ates_beslendi", "p": y["p"]})
		"su_kabi":
			y["su"] = int(y["su"]) - 1
			o["su"] = minf(100.0, float(o["su"]) + 30.0)
			olaylar.append({"tur": "icti", "oyuncu": i, "p": y["p"]})
		"barinak":
			uyu()
		"isaret":
			canta["kutuk"] = int(canta["kutuk"]) - 1
			if float(y["yakit"]) <= 0.0:
				olaylar.append({"tur": "isaret_yandi", "p": y["p"]})
			y["yakit"] = minf(Veri.ISARET_DOLU, float(y["yakit"]) + Veri.ISARET_KUTUK)
			olaylar.append({"tur": "ates_beslendi", "p": y["p"]})


## Barınakta uyu: sabaha atlar, can yenilenir, ihtiyaçlar biraz düşer.
func uyu() -> void:
	var kalan := Veri.GUN_SN - gun_ici()
	t += kalan + 0.01
	for o: Dictionary in oyuncular:
		o["baygin"] = false
		o["can"] = minf(100.0, float(o["can"]) + 40.0)
		o["tok"] = maxf(5.0, float(o["tok"]) - 12.0)
		o["su"] = maxf(5.0, float(o["su"]) - 12.0)
	for y: Dictionary in yapilar:
		if y["tur"] == "ates":
			y["yakit"] = maxf(0.0, float(y["yakit"]) - kalan / Veri.GUN_SN)
	olaylar.append({"tur": "uyudu"})
	_zaman_olaylari()


func _balik_tut(i: int) -> void:
	if rng.randf() < 0.75:
		_ver({"balik": [1, 1]}, oyuncular[i]["p"])
	else:
		olaylar.append({"tur": "uyari", "oyuncu": i, "metin": "Balık kaçtı."})


func _yakala(i: int, idx: int) -> void:
	var h: Dictionary = hayvanlar[idx]
	_ver(Veri.HAYVANLAR[h["tur"]]["ver"], h["p"])
	h["durum"] = "olu"
	h["olu_t"] = t + Veri.GUN_SN * 0.6
	ist["avlanan"] += 1


func _saldir(i: int, idx: int) -> void:
	var o: Dictionary = oyuncular[i]
	if o["saldiri_t"] > 0.0:
		return
	if not aletler.has("mizrak"):
		if o["uyari_t"] <= 0.0:
			o["uyari_t"] = 2.0
			olaylar.append({"tur": "uyari", "oyuncu": i, "metin": "Çıplak elle olmaz: mızrak gerek. Uzak dur!"})
		return
	o["saldiri_t"] = 0.6
	var h: Dictionary = hayvanlar[idx]
	h["can"] = int(h["can"]) - 1
	var itme: Vector2 = ((h["p"] as Vector2) - (o["p"] as Vector2)).normalized()
	h["p"] = _hareket_et(h["p"], itme * 40.0, 10.0)
	olaylar.append({"tur": "vurdu", "p": h["p"]})
	if h["can"] <= 0:
		_ver(Veri.HAYVANLAR["domuz"]["ver"], h["p"])
		h["durum"] = "olu"
		h["olu_t"] = t + Veri.GUN_SN * 1.5
		if h.get("isik", false):
			h["olu_t"] = INF # ışığa gelen domuz geri doğmaz, gece bitince silinir
		ist["avlanan"] += 1
	else:
		h["durum"] = "kac"
		h["t"] = 1.6
		h["yon"] = itme


func ye(i: int) -> String:
	var o: Dictionary = oyuncular[i]
	var sec := ""
	var en := -INF
	for e: String in canta:
		if int(canta[e]) <= 0 or not Veri.ESYALAR.has(e) or not Veri.ESYALAR[e].has("tok"):
			continue
		var v: Dictionary = Veri.ESYALAR[e]
		if e == "hindistan" and not aletler.has("bicak"):
			continue
		var ihtiyac_tok := 100.0 - float(o["tok"])
		var ihtiyac_su := 100.0 - float(o["su"])
		var fayda := minf(float(v["tok"]), ihtiyac_tok) + minf(float(v.get("su", 0.0)), ihtiyac_su) * 1.2
		fayda -= maxf(0.0, float(v["tok"]) - ihtiyac_tok) * 0.5 # israf
		if e in ["et_p", "balik_p"] and int(canta.get("erzak", 0)) < 1:
			fayda -= 8.0 # yol erzağı için saklanır
		if v.get("cig", false):
			fayda -= 12.0
		if fayda > en:
			en = fayda
			sec = e
	if sec == "":
		var metin := "Yiyecek yok."
		if int(canta.get("hindistan", 0)) > 0:
			metin = "Hindistancevizini açmak için taş bıçak gerek."
		olaylar.append({"tur": "uyari", "oyuncu": i, "metin": metin})
		return ""
	var v2: Dictionary = Veri.ESYALAR[sec]
	canta[sec] = int(canta[sec]) - 1
	o["tok"] = minf(100.0, float(o["tok"]) + float(v2["tok"]))
	o["su"] = minf(100.0, float(o["su"]) + float(v2.get("su", 0.0)))
	ist["yenilen"] += 1
	if v2.get("cig", false) and rng.randf() < 0.4:
		_hasar(i, 8.0, "cig")
		olaylar.append({"tur": "uyari", "oyuncu": i, "metin": "Çiğ yemek midene dokundu. Ateşte pişir."})
	olaylar.append({"tur": "yedi", "oyuncu": i, "esya": sec})
	return sec


# ---------------------------------------------------------------- üretim

func tarif(id: String) -> Dictionary:
	for tr: Dictionary in Veri.TARIFLER:
		if tr["id"] == id:
			return tr
	return {}


func malzeme_var(tr: Dictionary) -> bool:
	for e: String in tr["gerek"]:
		if int(canta.get(e, 0)) < int(tr["gerek"][e]):
			return false
	return true


## Tarif şu an yapılabilir mi? "" ya da engel metni döner.
## yer: oyuncunun seçtiği kurulum noktası; verilmezse yapı oyuncunun önüne kurulur.
## yer_bak false ise "serbest" yapının yeri denetlenmez (yer sonra seçilecek).
func uretim_engeli(i: int, id: String, yer: Vector2 = YERSIZ, yer_bak: bool = true) -> String:
	var tr := tarif(id)
	if tr.is_empty():
		return "Bilinmeyen tarif."
	var o: Dictionary = oyuncular[i]
	if tr["tur"] == "alet" and id != "mesale" and aletler.has(id):
		return "Zaten var."
	if id == "merdiven" and ucurum_acik:
		return "Merdiven kurulu."
	if id == "isaret" and not isaret().is_empty():
		return "Zaten kurulu."
	if not malzeme_var(tr):
		return "Malzeme eksik."
	match tr.get("yer", ""):
		"ucurum":
			if (o["p"] as Vector2).distance_to(ada.ucurum_kapi) > 150.0:
				return "Uçurumun dibindeki geçitte kurulur."
		"sal_yeri":
			if (o["p"] as Vector2).distance_to(ada.sal_yeri) > 170.0:
				return "Sal yerinde (kumsaldaki işaret) kurulur."
		"serbest":
			if yer_bak and _kurulum_yeri(o, yer).x < -9000.0:
				return "Burası uygun değil; açık bir yer bul."
		"zirve":
			if (o["p"] as Vector2).distance_to(zirve) > 150.0:
				return "Tepedeki taş halkada kurulur."
	if tr["tur"] == "pisir" and _yanan_ates(o["p"], 130.0).is_empty():
		return "Pişirmek için yanan ateşin yanında ol."
	return ""


func _kurulum_yeri(o: Dictionary, yer: Vector2 = YERSIZ) -> Vector2:
	var p: Vector2 = (o["p"] as Vector2) + (o["yon"] as Vector2) * 46.0
	if yer.x > -9000.0:
		p = yer
		# Seçilen yer elin altında ve aynı bölgede olmalı; oyuncunun üstüne kurulmaz.
		var uz := p.distance_to(o["p"])
		if uz > KUR_MENZIL + 1.0 or uz < 30.0 or ada.sinir_keser(o["p"], p, orman_acik, ucurum_acik) \
				or p.distance_to(zirve) < 70.0:
			return YERSIZ
	if not ada.karada(p, 40.0):
		return Vector2(-9999, -9999)
	for k: int in yakin_nesneler(p):
		var n: Dictionary = nesneler[k]
		if engel_r(n) > 0.0 and (n["p"] as Vector2).distance_to(p) < engel_r(n) + 34.0:
			return Vector2(-9999, -9999)
	for y: Dictionary in yapilar:
		if (y["p"] as Vector2).distance_to(p) < float(y["r"]) + 34.0:
			return Vector2(-9999, -9999)
	return p


func _yanan_ates(p: Vector2, r: float) -> Dictionary:
	for y: Dictionary in yapilar:
		if y["tur"] == "ates" and float(y["yakit"]) > 0.0 and p.distance_to(y["p"]) < r:
			return y
	return {}


func uret(i: int, id: String, yer: Vector2 = YERSIZ) -> String:
	var engel := uretim_engeli(i, id, yer)
	if engel != "":
		return engel
	var tr := tarif(id)
	var o: Dictionary = oyuncular[i]
	for e: String in tr["gerek"]:
		canta[e] = int(canta[e]) - int(tr["gerek"][e])
	ist["uretilen"] += 1
	match tr["tur"]:
		"alet":
			if id == "mesale":
				canta["mesale"] = int(canta.get("mesale", 0)) + 1
				if gece() and not o["mesale"]:
					canta["mesale"] = int(canta["mesale"]) - 1
					o["mesale"] = true
			else:
				aletler[id] = true
		"esya":
			canta[id] = int(canta.get(id, 0)) + 1
		"pisir":
			canta[id] = int(canta.get(id, 0)) + 1
		"yapi":
			var p := ada.ucurum_kapi if id == "merdiven" else (zirve if id == "isaret" else _kurulum_yeri(o, yer))
			var y := {"id": _sonraki_id, "tur": id, "p": p, "r": YAPI_R[id],
				"yakit": 0.0 if id == "isaret" else Veri.ATES_YAKIT_GUN, "su": 1}
			_sonraki_id += 1
			yapilar.append(y)
			if id == "merdiven":
				ucurum_acik = true
				olaylar.append({"tur": "kapi_acildi", "kapi": "ucurum", "p": p})
		"kacis":
			bitti = true
			kacis_yolu = "sal"
			olaylar.append({"tur": "kacis"})
	olaylar.append({"tur": "uretti", "oyuncu": i, "tarif": id, "p": o["p"]})
	return ""


# ---------------------------------------------------------------- hayvanlar

func _hayvanlar_adim(dt: float) -> void:
	var gc := gece()
	_korku = {}
	for h: Dictionary in hayvanlar:
		if h["durum"] == "olu":
			continue
		var yakin := _en_yakin_oyuncu(h["p"])
		var oi: int = yakin[0]
		var d: float = yakin[1]
		# Ekranın çok dışındaki hayvan saniyede on kez hesaplanır; geçen süre birikir, davranışı değişmez.
		var gecen: float = dt + float(h.get("birik", 0.0))
		if d > 1000.0 and gecen < 0.0999 and not h.get("isik", false):
			h["birik"] = gecen
			continue
		h["birik"] = 0.0
		_hayvan_adim(h, gecen, gc, oi, d)


func _hayvan_adim(h: Dictionary, dt: float, gc: bool, oi: int, d: float) -> void:
	h["vurus_t"] = maxf(0.0, float(h["vurus_t"]) - dt)
	var v: Dictionary = Veri.HAYVANLAR[h["tur"]]
	# Ateşin sıcak halkası hayvanları uzak tutar; meşale tutmaz, tersine ışığıyla çeker.
	var korkulu := false
	if oi >= 0:
		var op: Vector2 = oyuncular[oi]["p"]
		if not _korku.has(op): # aynı adımda her hayvan için yeniden aranmaz
			_korku[op] = sicakta(op) and not _barinakta(op)
		korkulu = _korku[op]
	h["t"] = float(h["t"]) - dt
	if h["tur"] == "yengec":
		_yengec(h, v, dt, gc, oi, d, korkulu)
	elif not (h.get("isik", false) and _isik_domuzu(h, v, dt)):
		_domuz(h, v, dt, gc, oi, d, korkulu)


## İşaret ateşinin ışığı tepeye domuz çeker: halkanın dışından belirip ateşe hücum ederler.
func _isaret_adim(dt: float) -> void:
	var y := isaret()
	if y.is_empty() or not gemi_var():
		hayvanlar = hayvanlar.filter(func(h: Dictionary) -> bool: return not h.get("isik", false)) if _isik_domuzu_var() else hayvanlar
		if not y.is_empty():
			y["yakit"] = 0.0
		return
	if float(y["yakit"]) <= 0.0:
		gemi_gordu = maxf(0.0, gemi_gordu - dt / Veri.ISARET_YANMA * 0.5)
		return
	y["yakit"] = maxf(0.0, float(y["yakit"]) - dt * (1.4 if float(hava_veri()["yagmur"]) > 0.0 else 1.0))
	if y["yakit"] <= 0.0:
		olaylar.append({"tur": "isaret_sondu", "p": y["p"]})
	gemi_gordu = minf(1.0, gemi_gordu + dt / (Veri.ISARET_YANMA * (0.75 if guc("ayna") > 0 else 1.0)))
	if gemi_gordu >= 1.0:
		bitti = true
		kacis_yolu = "isaret"
		olaylar.append({"tur": "kacis"})
		return
	_isaret_domuz_t -= dt
	if _isaret_domuz_t <= 0.0:
		_isaret_domuz_t = Veri.ISARET_DOMUZ_SN / zr("hayvan")
		for deneme in 12:
			var p := zirve + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(300.0, 380.0)
			if ada.karada(p, 30.0) and ada.bolge(p) == "tepe" and not ada.sinir_keser(p, zirve, false, false):
				var h := _hayvan_ekle("domuz", p)
				h["isik"] = true
				h["can"] = 2
				break


func _isik_domuzu_var() -> bool:
	for h: Dictionary in hayvanlar:
		if h.get("isik", false):
			return true
	return false


## Işığa gelen domuz: ateşe yürür, eşinir, hücum eder. Çarparsa ateşten yakıt dağılır.
func _isik_domuzu(h: Dictionary, v: Dictionary, dt: float) -> bool:
	var y := isaret()
	if y.is_empty() or float(y["yakit"]) <= 0.0:
		return false
	var hp: Vector2 = h["p"]
	if h["durum"] == "kos" and hp.distance_to(y["p"]) < float(v["r"]) + float(y["r"]) + 8.0:
		y["yakit"] = maxf(0.0, float(y["yakit"]) - Veri.ISARET_DEVIRME)
		h["durum"] = "kac"
		h["t"] = 1.3
		h["yon"] = (hp - (y["p"] as Vector2)).normalized()
		olaylar.append({"tur": "isaret_devrildi", "p": y["p"]})
		if y["yakit"] <= 0.0:
			olaylar.append({"tur": "isaret_sondu", "p": y["p"]})
		return true
	if h["durum"] != "gez":
		return false
	if hp.distance_to(y["p"]) < 210.0:
		h["durum"] = "hazirla"
		h["t"] = 0.9
		h["hedef"] = y["p"]
		olaylar.append({"tur": "domuz_uyari", "p": hp})
	else:
		h["yon"] = ((y["p"] as Vector2) - hp).normalized()
		h["p"] = _hareket_et(hp, (h["yon"] as Vector2) * float(v["hiz"]) * 1.7 * dt, 14.0)
	return true


func _barinakta(p: Vector2) -> bool:
	for y: Dictionary in yapilar:
		if y["tur"] == "barinak" and p.distance_to(y["p"]) < 90.0:
			return true
	return false


func _en_yakin_oyuncu(p: Vector2) -> Array:
	var en := INF
	var sec := -1
	for i in oyuncular.size():
		if oyuncular[i]["baygin"]:
			continue
		var d := p.distance_to(oyuncular[i]["p"])
		if d < en:
			en = d
			sec = i
	return [sec, en]


func _gez(h: Dictionary, hiz: float, dt: float, menzil: float) -> void:
	if h["t"] <= 0.0:
		h["t"] = rng.randf_range(1.0, 3.0)
		if (h["p"] as Vector2).distance_to(h["ev"]) > menzil:
			h["yon"] = ((h["ev"] as Vector2) - (h["p"] as Vector2)).normalized()
		else:
			h["yon"] = Vector2.RIGHT.rotated(rng.randf() * TAU) * (0.0 if rng.randf() < 0.3 else 1.0)
	h["p"] = _hareket_et(h["p"], (h["yon"] as Vector2) * hiz * dt, 10.0)


func _yengec(h: Dictionary, v: Dictionary, dt: float, gc: bool, oi: int, d: float, korkulu: bool) -> void:
	var menzil := 230.0
	if gc and oi >= 0 and oyuncular[oi]["mesale"]:
		menzil = 400.0 # meşale ışığı uzaktan görünür
	if gc and oi >= 0 and d < menzil and not korkulu:
		# Gece saldırgan: yaklaş ve kıskaçla.
		var op: Vector2 = oyuncular[oi]["p"]
		var yon := (op - (h["p"] as Vector2)).normalized()
		h["yon"] = yon
		h["durum"] = "saldir"
		if d > float(v["r"]) + Veri.OYUNCU_R + 2.0:
			h["p"] = _hareket_et(h["p"], yon * float(v["hiz"]) * 1.5 * dt, 8.0)
		elif h["vurus_t"] <= 0.0:
			h["vurus_t"] = 1.3
			_hasar(oi, float(v["hasar"]) * zr("hayvan"), "yengec")
			olaylar.append({"tur": "kiskac", "p": h["p"], "oyuncu": oi})
		return
	if gc:
		# Işık çeker: yanan ateşin halkasının hemen dışına toplanır.
		var ates := _yanan_ates(h["p"], 700.0)
		if not ates.is_empty():
			var fark: Vector2 = (h["p"] as Vector2) - (ates["p"] as Vector2)
			var hedef_uz := Veri.ATES_SICAKLIK_R + 45.0
			if absf(fark.length() - hedef_uz) > 20.0:
				var yon := -fark.normalized() if fark.length() > hedef_uz else fark.normalized()
				h["yon"] = yon
				h["p"] = _hareket_et(h["p"], yon * float(v["hiz"]) * 0.8 * dt, 8.0)
				h["durum"] = "isik"
				return
	if oi >= 0 and d < 80.0 and not gc:
		var kac := ((h["p"] as Vector2) - (oyuncular[oi]["p"] as Vector2)).normalized()
		h["p"] = _hareket_et(h["p"], kac * float(v["hiz"]) * 0.7 * dt, 8.0)
		h["durum"] = "kac"
		return
	h["durum"] = "gez"
	_gez(h, float(v["hiz"]) * 0.5, dt, 160.0)


## Domuz: fark eder, ayağını yere vurur (uyarı), düz bir hat boyunca saldırır, sonra soluklanır.
func _domuz(h: Dictionary, v: Dictionary, dt: float, gc: bool, oi: int, d: float, korkulu: bool) -> void:
	var gorus := 250.0 if gc else 190.0
	if gc and oi >= 0 and oyuncular[oi]["mesale"]:
		gorus = 400.0
	match h["durum"]:
		"hazirla":
			if h["t"] <= 0.0:
				h["durum"] = "kos"
				h["t"] = 1.0
				h["yon"] = ((h["hedef"] as Vector2) - (h["p"] as Vector2)).normalized()
			return
		"kos":
			var onceki: Vector2 = h["p"]
			h["p"] = _hareket_et(h["p"], (h["yon"] as Vector2) * float(v["kosu"]) * dt, 14.0)
			for i in oyuncular.size():
				var o: Dictionary = oyuncular[i]
				if not o["baygin"] and (h["p"] as Vector2).distance_to(o["p"]) < float(v["r"]) + Veri.OYUNCU_R and o["hasar_t"] <= 0.0:
					_hasar(i, float(v["hasar"]) * zr("hayvan"), "domuz")
					o["hasar_t"] = 1.0
					o["p"] = _hareket_et(o["p"], (h["yon"] as Vector2) * 50.0, Veri.OYUNCU_R)
					olaylar.append({"tur": "toslama", "p": o["p"], "oyuncu": i})
					h["t"] = 0.0
			if h["t"] <= 0.0 or onceki.distance_to(h["p"]) < 0.5:
				h["durum"] = "dinlen"
				h["t"] = 2.2
			return
		"dinlen":
			if h["t"] <= 0.0:
				h["durum"] = "gez"
			return
		"kac":
			h["p"] = _hareket_et(h["p"], (h["yon"] as Vector2) * float(v["hiz"]) * 2.0 * dt, 14.0)
			if h["t"] <= 0.0:
				h["durum"] = "dinlen"
				h["t"] = 1.0
			return
	if oi >= 0 and d < gorus and not korkulu and not oyuncular[oi]["baygin"]:
		h["durum"] = "hazirla"
		h["t"] = 0.9
		h["hedef"] = oyuncular[oi]["p"]
		olaylar.append({"tur": "domuz_uyari", "p": h["p"]})
		return
	if korkulu and oi >= 0 and d < gorus:
		h["yon"] = ((h["p"] as Vector2) - (oyuncular[oi]["p"] as Vector2)).normalized()
		h["p"] = _hareket_et(h["p"], (h["yon"] as Vector2) * float(v["hiz"]) * dt, 14.0)
		return
	_gez(h, float(v["hiz"]) * 0.6, dt, 260.0)


# ---------------------------------------------------------------- yapılar, hasar, bayılma

func _yapilar_adim(dt: float) -> void:
	var hv := hava_veri()
	var yagmur := float(hv["yagmur"]) > 0.0
	for y: Dictionary in yapilar:
		if y["tur"] == "ates" and float(y["yakit"]) > 0.0:
			var carpan := float(hv["ates"])
			if _barinakta(y["p"]):
				carpan = 1.0
			if guc("ocak") > 0:
				carpan *= 0.5
			y["yakit"] = maxf(0.0, float(y["yakit"]) - dt / Veri.GUN_SN * carpan)
			if y["yakit"] <= 0.0:
				olaylar.append({"tur": "ates_sondu", "p": y["p"]})
	if yagmur:
		_yagmur_sayac += dt
		if _yagmur_sayac >= 12.0:
			_yagmur_sayac = 0.0
			for y: Dictionary in yapilar:
				if y["tur"] == "su_kabi":
					y["su"] = mini(Veri.SU_KABI_KAPASITE, int(y["su"]) + 1)


func _hasar(i: int, miktar: float, neden: String) -> void:
	var o: Dictionary = oyuncular[i]
	if o["baygin"]:
		return
	o["can"] = float(o["can"]) - miktar
	ist["hasar"] += miktar
	if miktar >= 5.0:
		olaylar.append({"tur": "hasar", "oyuncu": i, "neden": neden, "miktar": miktar})
	if o["can"] <= 0.0 and guc("merhem") > 0:
		esya["merhem"] = guc("merhem") - 1
		o["can"] = Veri.MERHEM_CAN
		o["hasar_t"] = 1.5
		olaylar.append({"tur": "merhem", "oyuncu": i})
		return
	if o["can"] <= 0.0:
		o["can"] = 0.0
		o["baygin"] = true
		o["baygin_t"] = Veri.BAYGIN_SN
		ist["bayilma"] += 1
		olaylar.append({"tur": "bayildi", "oyuncu": i, "neden": neden})


func _kaldir(j: int) -> void:
	var o: Dictionary = oyuncular[j]
	o["baygin"] = false
	o["can"] = 35.0
	o["hasar_t"] = 1.5
	olaylar.append({"tur": "kaldirdi", "oyuncu": j})


func _bayilma_denetle(dt: float) -> void:
	var ayakta := 0
	for o: Dictionary in oyuncular:
		if not o["baygin"]:
			ayakta += 1
		else:
			o["baygin_t"] = float(o["baygin_t"]) - dt
	var uyandir := ayakta == 0
	for o: Dictionary in oyuncular:
		if o["baygin"] and o["baygin_t"] <= 0.0:
			uyandir = true
	if uyandir:
		_sabaha_uyan()


## Oyuncu burada durup yürüyebilir mi: deniz değil, içinde kaya ya da ağaç yok.
func _durulur(p: Vector2) -> bool:
	if not ada.karada(p, Veri.OYUNCU_R * 0.6):
		return false
	for k: int in yakin_nesneler(p):
		var r := engel_r(nesneler[k])
		if r > 0.0 and (nesneler[k]["p"] as Vector2).distance_to(p) < r + Veri.OYUNCU_R:
			return false
	return true


## Barınağın önü denize düşüyorsa çevresindeki ilk uygun yer; hiçbiri olmazsa kumsal.
func _uyanma_yeri(b: Vector2) -> Vector2:
	for uz: float in [60.0, 80.0, 100.0]:
		for a: float in [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
			var p := b + Vector2(0, uz).rotated(deg_to_rad(a))
			if _durulur(p) and not ada.sinir_keser(b, p, orman_acik, ucurum_acik):
				return p
	return ada.baslangic


## Bayılma cezası: ertesi sabah barınakta (yoksa kumsalda) uyanırsın; çantadaki
## kaynakların bir kısmı kaybolur (zorluğa göre: rahatta hiç, normalde yarısı; alet, bez, pusula kalır).
func _sabaha_uyan() -> void:
	var kalan := Veri.GUN_SN - gun_ici()
	t += kalan + 0.01
	var yer := ada.baslangic
	for y: Dictionary in yapilar:
		if y["tur"] == "barinak":
			yer = _uyanma_yeri(y["p"])
	var kayip := {}
	for e: String in canta.keys():
		if e in ["bez", "pusula"]:
			continue
		var n := int(canta[e])
		var k := int(floor(n * zr("kayip") * (1.0 - guc("sepet") / 3.0)))
		if k > 0:
			canta[e] = n - k
			kayip[e] = k
	for i in oyuncular.size():
		var o: Dictionary = oyuncular[i]
		o["baygin"] = false
		o["can"] = 60.0
		o["tok"] = maxf(float(o["tok"]), 40.0)
		o["su"] = maxf(float(o["su"]), 40.0)
		o["p"] = yer
		for yan: float in ([0.0] if i == 0 else [40.0, -40.0]):
			if _durulur(yer + Vector2(yan, 0)):
				o["p"] = yer + Vector2(yan, 0)
				break
		o["hasar_t"] = 2.0
	for y: Dictionary in yapilar:
		if y["tur"] == "ates":
			y["yakit"] = maxf(0.0, float(y["yakit"]) - kalan / Veri.GUN_SN)
	olaylar.append({"tur": "uyandi", "kayip": kayip})
	_zaman_olaylari()


# ---------------------------------------------------------------- kayıt

func sozluk() -> Dictionary:
	var ns: Array = []
	for n: Dictionary in nesneler:
		ns.append([n["id"], n["var"], n["dolu"], n["yenilen_t"], n.get("acik", false), n["tur"], n["p"].x, n["p"].y,
			n.get("icerik", {}), n.get("enkaz", false), n.get("gunluk", false)])
	var hs: Array = []
	for h: Dictionary in hayvanlar:
		if h.get("isik", false):
			continue
		hs.append([h["p"].x, h["p"].y, h["can"], h["durum"] == "olu", h["olu_t"]])
	var ys: Array = []
	for y: Dictionary in yapilar:
		ys.append({"tur": y["tur"], "x": y["p"].x, "y": y["p"].y, "yakit": y["yakit"], "su": y["su"]})
	var os: Array = []
	for o: Dictionary in oyuncular:
		os.append({"x": o["p"].x, "y": o["p"].y, "can": o["can"], "tok": o["tok"], "su": o["su"], "mesale": o["mesale"]})
	return {"surum": 1, "tohum": ada.tohum, "ada": ada.tur, "zorluk": zorluk, "t": t, "canta": canta.duplicate(), "aletler": aletler.keys(),
		"orman": orman_acik, "ucurum": ucurum_acik, "nesneler": ns, "hayvanlar": hs, "yapilar": ys,
		"oyuncular": os, "gemi": gemi_gordu, "kesif": kesfedilen.keys(), "ist": ist.duplicate(true), "firtina": _firtina_vurdu.keys(),
		"esya": esya.duplicate(), "bekler": bekler, "kabuk": kabuklar.map(func(k: Dictionary) -> Array: return [k["p"].x, k["p"].y, k["var"]])}


## Kayıttan yükler; bozuksa false döner ve durumu değiştirmez.
func yukle(v: Variant) -> bool:
	if not (v is Dictionary) or int(v.get("surum", 0)) != 1:
		return false
	for k: String in ["tohum", "t", "canta", "aletler", "nesneler", "hayvanlar", "yapilar", "oyuncular"]:
		if not v.has(k):
			return false
	if not (v["canta"] is Dictionary and v["nesneler"] is Array and v["oyuncular"] is Array and v["yapilar"] is Array):
		return false
	var os: Array = v["oyuncular"]
	if os.is_empty() or os.size() > 2:
		return false
	var yeni := Dunya.new()
	yeni.kur(int(v["tohum"]), os.size(), str(v.get("zorluk", "normal")), str(v.get("ada", "palmiye")))
	var ns: Array = v["nesneler"]
	# Fırtına sandıkları kayıtta ek nesne olarak gelir; sabit nesneler sayıca eşleşmeli.
	if ns.size() < yeni.nesneler.size():
		return false
	for i in ns.size():
		var s: Variant = ns[i]
		if not (s is Array) or (s as Array).size() < 5:
			return false
		if i >= yeni.nesneler.size():
			# Fırtınanın getirdiği nesneler (enkaz sandığı, dal).
			if (s as Array).size() < 9 or not Veri.NESNELER.has(str(s[5])) or not (s[8] is Dictionary):
				return false
			var ek := {}
			if str(s[5]) == "sandik":
				var ic := {}
				for e: Variant in s[8]:
					if Veri.ESYALAR.has(str(e)) or str(e) == "mesale":
						ic[str(e)] = int(s[8][e])
				var gunluk: bool = (s as Array).size() > 10 and bool(s[10])
				ek = {"acik": bool(s[4]), "icerik": ic, "enkaz": not gunluk, "gunluk": gunluk}
			var en := yeni._nesne_ekle(str(s[5]), Vector2(float(s[6]), float(s[7])), ek)
			en["var"] = bool(s[1])
			en["dolu"] = bool(s[2])
			en["yenilen_t"] = float(s[3])
			continue
		var n: Dictionary = yeni.nesneler[i]
		n["var"] = bool(s[1])
		n["dolu"] = bool(s[2])
		n["yenilen_t"] = float(s[3])
		if n.has("acik"):
			n["acik"] = bool(s[4])
	for k: Variant in v.get("firtina", []):
		yeni._firtina_vurdu[int(k) if (k is float or k is int) else str(k)] = true
	for e: Variant in v["canta"]:
		if Veri.ESYALAR.has(str(e)) or str(e) == "mesale":
			yeni.canta[str(e)] = maxi(0, int(v["canta"][e]))
	for a: Variant in v["aletler"]:
		if Veri.ALETLER.has(str(a)):
			yeni.aletler[str(a)] = true
	for y: Variant in v["yapilar"]:
		if not (y is Dictionary) or not YAPI_R.has(str(y.get("tur", ""))):
			return false
		yeni.yapilar.append({"id": yeni._sonraki_id, "tur": str(y["tur"]), "p": Vector2(float(y["x"]), float(y["y"])),
			"r": YAPI_R[str(y["tur"])],
			"yakit": float(y.get("yakit", 0.0)), "su": int(y.get("su", 0))})
		yeni._sonraki_id += 1
	for i in os.size():
		var s: Variant = os[i]
		if not (s is Dictionary):
			return false
		var o: Dictionary = yeni.oyuncular[i]
		o["p"] = Vector2(float(s.get("x", 0)), float(s.get("y", 0)))
		if not yeni.ada.karada(o["p"], Veri.OYUNCU_R * 0.6):   # kıyıda yürünmeyen dar şerit de sayılmaz
			o["p"] = yeni.ada.baslangic
		o["can"] = clampf(float(s.get("can", 100)), 1.0, 100.0)
		o["tok"] = clampf(float(s.get("tok", 80)), 0.0, 100.0)
		o["su"] = clampf(float(s.get("su", 80)), 0.0, 100.0)
		o["mesale"] = s.get("mesale") is bool and s["mesale"]
	yeni.t = maxf(0.0, float(v["t"]))
	yeni.orman_acik = bool(v.get("orman", false))
	yeni.ucurum_acik = bool(v.get("ucurum", false))
	for b: Variant in v.get("kesif", []):
		yeni.kesfedilen[str(b)] = true
	if v.get("ist") is Dictionary:
		for k: Variant in v["ist"]:
			if yeni.ist.has(str(k)):
				yeni.ist[str(k)] = v["ist"][k]
	if v.get("esya") is Dictionary:
		for u: Dictionary in Veri.MARKET:
			if int(v["esya"].get(u["id"], 0)) > 0:
				yeni.esya[u["id"]] = mini(int(v["esya"][u["id"]]), int(u["sinir"]))
	if v.get("kabuk") is Array:
		for k: Variant in v["kabuk"]:
			if k is Array and (k as Array).size() >= 3:
				yeni.kabuklar.append({"p": Vector2(float(k[0]), float(k[1])), "var": bool(k[2])})
	if yeni.kabuklar.is_empty():
		yeni.kabuk_dok()
	yeni.bekler = clampi(int(v.get("bekler", 0)), 0, 99)
	yeni.gemi_gordu = clampf(float(v.get("gemi", 0.0)), 0.0, 0.99)
	yeni._gun_onceki = yeni.gun()
	yeni._gece_onceki = yeni.gece()
	# Durumu bu nesneye aktar.
	zorluk = yeni.zorluk
	ada = yeni.ada
	rng = yeni.rng
	t = yeni.t
	nesneler = yeni.nesneler
	hayvanlar = yeni.hayvanlar
	yapilar = yeni.yapilar
	oyuncular = yeni.oyuncular
	canta = yeni.canta
	aletler = yeni.aletler
	orman_acik = yeni.orman_acik
	ucurum_acik = yeni.ucurum_acik
	kesfedilen = yeni.kesfedilen
	esya = yeni.esya
	kabuklar = yeni.kabuklar
	bekler = yeni.bekler
	ist = yeni.ist
	_izgara = yeni._izgara
	_yakin = {}
	bitti = false
	zirve = yeni.zirve
	gemi_gordu = yeni.gemi_gordu
	kacis_yolu = ""
	_sonraki_id = yeni._sonraki_id
	_gun_onceki = yeni._gun_onceki
	_gece_onceki = yeni._gece_onceki
	_firtina_vurdu = yeni._firtina_vurdu
	return true
