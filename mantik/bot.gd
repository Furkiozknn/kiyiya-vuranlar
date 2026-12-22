class_name Bot
extends RefCounted
## Otomatik oyuncu: Dunya'ya gerçek oyuncu gibi girdi sözlüğü üretir (test ve profil ölçümü için).
## beceri: tehlikeden kaçma ve tepki; akil: plan (ateşi geceden önce kurma, zamanında yeme).

var beceri := 0.8
var yol := "sal" # sal | isaret: hangi kaçışı dener
var akil := 0.8
var rng := RandomNumberGenerator.new()
var oyuncu := 0
var hedef_p := Vector2.ZERO
var hedef_ad := ""
var _son_p := Vector2.ZERO
var _takili_t := 0.0
var _dolan_t := 0.0
var _dolan_yon := Vector2.ZERO
var _kacis_t := 0.0
var _kacis_yon := Vector2.ZERO
var _avare_t := 0.0
var _uret_bekle := 0.0
## Plan sırası: tarif id ya da özel hedef.
const PLAN := ["bicak", "ates", "kapi", "balta", "su_kabi", "barinak", "merdiven", "tepe_sandik", "mizrak", "olta", "erzak", "sal"]
const KAYNAK := {
	"dal": ["dal"], "tas": ["tas"], "yaprak": ["cali"], "lif": ["sarmasik", "cali"], "kutuk": ["agac"],
	"cakmak": ["cakmak"], "hindistan": ["palmiye"], "meyve": ["meyve_cali"], "yumurta": ["yuva"],
}


func _init(b: float = 0.8, a: float = 0.8, tohum: int = 1, oyuncu_no: int = 0) -> void:
	beceri = b
	akil = a
	rng.seed = tohum
	oyuncu = oyuncu_no


func girdi(d: Dunya, dt: float) -> Dictionary:
	var o: Dictionary = d.oyuncular[oyuncu]
	var g := {"hareket": Vector2.ZERO, "etkiles": false, "ye": false, "uret": ""}
	if o["baygin"]:
		return g
	_uret_bekle = maxf(0.0, _uret_bekle - dt)
	var p: Vector2 = o["p"]
	if yol == "isaret" and d.gemi_var() and not d.isaret().is_empty():
		return _isaret_nobeti(d, g, p, dt)
	# 1) Tehlike: saldırmaya hazırlanan ya da koşan domuzdan yana kaç.
	_kacis_t = maxf(0.0, _kacis_t - dt)
	if _kacis_t > 0.0:
		g["hareket"] = _kacis_yon
		return g
	for h: Dictionary in d.hayvanlar:
		if h["tur"] != "domuz" or h["durum"] == "olu":
			continue
		var uz := p.distance_to(h["p"])
		if h["durum"] in ["hazirla", "kos"] and uz < 280.0:
			if d.aletler.has("mizrak") and uz < 70.0 and rng.randf() < akil:
				_yuz(g, p, h["p"])
				g["etkiles"] = true
				return g
			if rng.randf() < beceri * dt * 6.0:
				var yon: Vector2 = ((h["p"] as Vector2) - p).normalized()
				_kacis_yon = yon.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
				_kacis_t = 0.7
				g["hareket"] = _kacis_yon
				return g
	# 2) Baygın arkadaş.
	for j in d.oyuncular.size():
		if j != oyuncu and d.oyuncular[j]["baygin"]:
			return _git_ve_etkiles(d, g, p, d.oyuncular[j]["p"], dt)
	# 3) Pişir, ye, iç.
	var tok: float = o["tok"]
	var su: float = o["su"]
	var esik := lerpf(15.0, 55.0, akil)
	if (tok < esik or su < esik) and _yiyecek_var(d):
		if _uret_bekle <= 0.0:
			g["ye"] = true
			_uret_bekle = 1.0
	for cig: String in ["et", "balik", "yengec"]:
		if int(d.canta.get(cig, 0)) > 0 and d.uretim_engeli(oyuncu, cig + "_p") == "" and _uret_bekle <= 0.0:
			g["uret"] = cig + "_p"
			_uret_bekle = 0.4
			return g
	if su < esik:
		var kaynak := _su_kaynagi(d, p)
		if kaynak.x > -9000.0:
			return _git_ve_etkiles(d, g, p, kaynak, dt)
	if tok < esik and not _yiyecek_var(d):
		var yem := _en_yakin_nesne(d, p, ["palmiye", "meyve_cali", "yuva"])
		if yem.x > -9000.0:
			return _git_ve_etkiles(d, g, p, yem, dt)
	# 4) Gece: ateşe ya da barınağa.
	var kalan_gunduz := Veri.GUNDUZ_SN - d.gun_ici()
	var gece_yakin := d.gece() or kalan_gunduz < lerpf(2.0, 22.0, akil)
	if gece_yakin:
		for y: Dictionary in d.yapilar:
			if y["tur"] == "barinak" and d.gece():
				return _git_ve_etkiles(d, g, p, y["p"], dt)
		var ates := _en_yakin_ates(d, p)
		if not ates.is_empty():
			if float(ates["yakit"]) < 0.4 and int(d.canta.get("dal", 0)) >= 2:
				return _git_ve_etkiles(d, g, p, ates["p"], dt)
			if p.distance_to(ates["p"]) > Veri.ATES_SICAKLIK_R * 0.6:
				return _git(d, g, p, ates["p"], dt)
			if d.gece():
				return g
		elif d.uretim_engeli(oyuncu, "ates") == "" and _uret_bekle <= 0.0:
			g["uret"] = "ates"
			_uret_bekle = 0.5
			return g
	# Akılsız oyuncu bazen amaçsız dolaşır.
	_avare_t = maxf(0.0, _avare_t - dt)
	if _avare_t > 0.0:
		g["hareket"] = _dolan_yon
		return g
	if rng.randf() < (1.0 - akil) * dt * 0.15:
		_avare_t = rng.randf_range(2.0, 6.0)
		_dolan_yon = Vector2.RIGHT.rotated(rng.randf() * TAU)
	# 5) Plan.
	if int(d.canta.get("lif", 0)) >= 2 and _ip_gerek(d) > int(d.canta.get("ip", 0)) and _uret_bekle <= 0.0:
		g["uret"] = "ip"
		_uret_bekle = 0.3
		return g
	if int(d.canta.get("mesale", 0)) < d.oyuncular.size() and d.gun() >= 2 and d.uretim_engeli(oyuncu, "mesale") == "" \
			and int(d.canta.get("lif", 0)) > 4 and akil > 0.5 and _uret_bekle <= 0.0:
		g["uret"] = "mesale"
		_uret_bekle = 0.3
		return g
	var adim := _plan_adimi(d)
	hedef_ad = adim
	match adim:
		"kapi":
			return _git_ve_etkiles(d, g, p, d.ada.orman_kapi + Vector2(0, 40), dt)
		"tepe_sandik":
			if d.ucurum_acik:
				return _git_ve_etkiles(d, g, p, d.ada.tepe_sandik, dt)
		"erzak":
			return _erzak(d, g, p, dt)
		"sal":
			return _sal(d, g, p, dt)
		"kutuk":
			if int(d.canta.get("kutuk", 0)) < 9:
				return _eksik_topla(d, g, p, {"kutuk": 9}, dt)
			return _git(d, g, p, d.zirve + Vector2(0, 60), dt) if p.distance_to(d.zirve) > 120.0 else g
		"bitti":
			return g
		_:
			var tr := d.tarif(adim)
			if not tr.is_empty():
				var engel := d.uretim_engeli(oyuncu, adim)
				if engel == "" and _uret_bekle <= 0.0:
					g["uret"] = adim
					_uret_bekle = 0.5
					return g
				if d.malzeme_var(tr):
					if tr.get("yer", "") == "ucurum":
						return _git(d, g, p, d.ada.ucurum_kapi + Vector2(-30 * d.ada.yon, 40), dt)
					if tr.get("yer", "") == "zirve":
						return _git(d, g, p, d.zirve, dt)
					if tr.get("yer", "") == "serbest":
						# Uygun yer bulamadıysa biraz yürü.
						g["hareket"] = Vector2.RIGHT.rotated(rng.randf() * TAU)
						return g
				return _eksik_topla(d, g, p, tr["gerek"], dt)
	return _eksik_topla(d, g, p, {"dal": 6, "lif": 4}, dt)


## Gemi gecesi: ateşi besler, yaklaşan domuza mızrakla vurur.
func _isaret_nobeti(d: Dunya, g: Dictionary, p: Vector2, dt: float) -> Dictionary:
	var y := d.isaret()
	if d.aletler.has("mizrak") and float(y["yakit"]) > 6.0 and rng.randf() < beceri:
		for h: Dictionary in d.hayvanlar:
			if h.get("isik", false) and h["durum"] != "olu" and p.distance_to(h["p"]) < 150.0:
				return _git_ve_etkiles(d, g, p, h["p"], dt)
	if float(y["yakit"]) < Veri.ISARET_DOLU - Veri.ISARET_KUTUK and int(d.canta.get("kutuk", 0)) > 0:
		return _git_ve_etkiles(d, g, p, y["p"], dt)
	if p.distance_to(y["p"]) > 90.0:
		return _git(d, g, p, y["p"], dt)
	return g


func _plan_adimi(d: Dunya) -> String:
	if yol == "isaret" and d.ucurum_acik and d.aletler.has("mizrak"):
		return "isaret" if d.isaret().is_empty() else "kutuk"
	for a: String in PLAN:
		match a:
			"kapi":
				if not d.orman_acik:
					return a
			"ates", "su_kabi", "barinak":
				var var_mi := false
				for y: Dictionary in d.yapilar:
					if y["tur"] == a:
						var_mi = true
				if not var_mi:
					return a
			"merdiven":
				if not d.ucurum_acik:
					return a
			"tepe_sandik":
				for n: Dictionary in d.nesneler:
					if n["tur"] == "sandik" and not n.get("enkaz", false) and not n.get("gunluk", false) and not n["acik"]:
						return a
			"erzak":
				if int(d.canta.get("erzak", 0)) < 1:
					return a
			"sal":
				return "sal" if not d.bitti else "bitti"
			_:
				if not d.aletler.has(a):
					if a == "mizrak" and int(d.canta.get("cakmak", 0)) == 0 and not d.ucurum_acik and akil < 0.6:
						continue
					return a
	return "bitti"


## Yol erzağı: av eti, balık, hindistancevizi; ateşte pişir, sonra üret.
func _erzak(d: Dunya, g: Dictionary, p: Vector2, dt: float) -> Dictionary:
	if d.uretim_engeli(oyuncu, "erzak") == "" and _uret_bekle <= 0.0:
		g["uret"] = "erzak"
		_uret_bekle = 0.5
		return g
	var ates := _en_yakin_ates(d, p)
	var cig_var := int(d.canta.get("et", 0)) > 0 and int(d.canta.get("et_p", 0)) < 1 \
		or int(d.canta.get("balik", 0)) > 0 and int(d.canta.get("balik_p", 0)) < 1
	if cig_var and not ates.is_empty():
		if float(ates["yakit"]) <= 0.0:
			if int(d.canta.get("dal", 0)) < 2:
				return _eksik_topla(d, g, p, {"dal": 2}, dt)
			return _git_ve_etkiles(d, g, p, ates["p"], dt)
		return _git(d, g, p, ates["p"], dt)
	if int(d.canta.get("et_p", 0)) < 1 and int(d.canta.get("et", 0)) < 1:
		var en := INF
		var hedef := Vector2(-9999, -9999)
		for h: Dictionary in d.hayvanlar:
			if h["tur"] == "domuz" and h["durum"] != "olu" and _ulasilir(d, h["p"]) and p.distance_to(h["p"]) < en:
				en = p.distance_to(h["p"])
				hedef = h["p"]
		if hedef.x > -9000.0:
			return _git_ve_etkiles(d, g, p, hedef, dt)
	if int(d.canta.get("balik_p", 0)) < 1 and int(d.canta.get("balik", 0)) < 1:
		return _balik(d, g, p, dt)
	return _eksik_topla(d, g, p, {"hindistan": 2}, dt)


func _balik(d: Dunya, g: Dictionary, p: Vector2, dt: float) -> Dictionary:
	var en := INF
	var kiyi := Vector2.ZERO
	for q: Vector2 in d.ada.kiyi:
		var ic := q + (Ada.MERKEZ - q).normalized() * 40.0
		if d.ada.bolge(ic) == "kumsal" and d.ada.karada(ic, 18.0) and _ulasilir(d, ic) and p.distance_to(ic) < en:
			en = p.distance_to(ic)
			kiyi = q
	var dur := kiyi + (Ada.MERKEZ - kiyi).normalized() * 40.0
	if p.distance_to(dur) > 24.0:
		return _git(d, g, p, dur, dt)
	g["hareket"] = (kiyi - p).normalized() * 0.03
	g["etkiles"] = true
	return g


func _tepe_sandik_kapali(d: Dunya) -> bool:
	for n: Dictionary in d.nesneler:
		if n["tur"] == "sandik" and not n.get("enkaz", false) and not n.get("gunluk", false) and not n["acik"]:
			return true
	return false


func _ip_gerek(d: Dunya) -> int:
	var n := 0
	if not d.aletler.has("mizrak"):
		n = 1
	if not _yapi_var(d, "barinak"):
		n += 2
	if not d.ucurum_acik:
		n += 3
	if not d.aletler.has("olta"):
		n += 2
	n += 6
	return n


func _yapi_var(d: Dunya, tur: String) -> bool:
	for y: Dictionary in d.yapilar:
		if y["tur"] == tur:
			return true
	return false


func _sal(d: Dunya, g: Dictionary, p: Vector2, dt: float) -> Dictionary:
	if int(d.canta.get("bez", 0)) < 2:
		for n: Dictionary in d.nesneler:
			if n["tur"] == "sandik" and not n["acik"] and n["var"] and _ulasilir(d, n["p"]):
				return _git_ve_etkiles(d, g, p, n["p"], dt)
	var tr := d.tarif("sal")
	if d.malzeme_var(tr):
		if d.uretim_engeli(oyuncu, "sal") == "" and _uret_bekle <= 0.0:
			g["uret"] = "sal"
			_uret_bekle = 0.5
			return g
		return _git(d, g, p, d.ada.sal_yeri, dt)
	var gerek: Dictionary = tr["gerek"].duplicate()
	gerek.erase("bez")
	gerek.erase("pusula")
	gerek.erase("erzak")
	var eksik := false
	for e: String in gerek:
		if int(d.canta.get(e, 0)) < int(gerek[e]):
			eksik = true
	if not eksik:
		# Bez bekleniyor (fırtına): yiyecek ve yakıt biriktir.
		return _eksik_topla(d, g, p, {"dal": 10, "hindistan": 4, "yaprak": 8}, dt)
	return _eksik_topla(d, g, p, gerek, dt)


func _eksik_topla(d: Dunya, g: Dictionary, p: Vector2, gerek: Dictionary, dt: float) -> Dictionary:
	for e: String in gerek:
		var ihtiyac := int(gerek[e])
		if int(d.canta.get(e, 0)) >= ihtiyac:
			continue
		var kaynaklar: Array = []
		if e == "ip":
			kaynaklar = KAYNAK["lif"]
		elif KAYNAK.has(e):
			kaynaklar = KAYNAK[e]
		else:
			continue
		var hedef := _en_yakin_nesne(d, p, kaynaklar)
		if hedef.x > -9000.0:
			return _git_ve_etkiles(d, g, p, hedef, dt)
	# Hiçbir şey bulunamadı: rastgele dolaş.
	g["hareket"] = _dolan_yon if _dolan_yon != Vector2.ZERO else Vector2.UP
	if rng.randf() < dt:
		_dolan_yon = Vector2.RIGHT.rotated(rng.randf() * TAU)
	return g


func _yiyecek_var(d: Dunya) -> bool:
	for e: String in d.canta:
		if int(d.canta[e]) > 0 and Veri.ESYALAR.has(e) and Veri.ESYALAR[e].has("tok"):
			if e == "hindistan" and not d.aletler.has("bicak"):
				continue
			return true
	return false


func _su_kaynagi(d: Dunya, p: Vector2) -> Vector2:
	var en := INF
	var sec := Vector2(-9999, -9999)
	for y: Dictionary in d.yapilar:
		if y["tur"] == "su_kabi" and int(y["su"]) > 0 and p.distance_to(y["p"]) < en:
			en = p.distance_to(y["p"])
			sec = y["p"]
	if d.orman_acik:
		for n: Dictionary in d.nesneler:
			if n["tur"] == "dere" and p.distance_to(n["p"]) < en:
				en = p.distance_to(n["p"])
				sec = n["p"]
	if sec.x < -9000.0 or en > 900.0:
		var pal := _en_yakin_nesne(d, p, ["palmiye"])
		if pal.x > -9000.0 and d.aletler.has("bicak"):
			return pal
	return sec


func _en_yakin_ates(d: Dunya, p: Vector2) -> Dictionary:
	var en := INF
	var sec := {}
	for y: Dictionary in d.yapilar:
		if y["tur"] == "ates" and p.distance_to(y["p"]) < en:
			en = p.distance_to(y["p"])
			sec = y
	return sec


func _ulasilir(d: Dunya, q: Vector2) -> bool:
	var b := d.ada.bolge(q)
	if b == "orman" and not d.orman_acik:
		return false
	if b == "tepe" and (not d.ucurum_acik or not d.orman_acik):
		return false
	return true


func _en_yakin_nesne(d: Dunya, p: Vector2, turler: Array) -> Vector2:
	var en := INF
	var sec := Vector2(-9999, -9999)
	for n: Dictionary in d.nesneler:
		if not n["var"] or not (n["tur"] in turler) or not d.etkilesilebilir(n):
			continue
		var gerek: String = Veri.NESNELER[n["tur"]].get("alet", "")
		if gerek != "" and not d.aletler.has(gerek):
			continue
		var q: Vector2 = n["p"]
		if not _ulasilir(d, q):
			continue
		var uz := p.distance_to(q)
		if d.ada.bolge(q) != d.ada.bolge(p):
			uz += 400.0
		if uz < en:
			en = uz
			sec = q
	return sec


func _yuz(g: Dictionary, p: Vector2, q: Vector2) -> void:
	g["hareket"] = (q - p).normalized() * 0.03


func _git_ve_etkiles(d: Dunya, g: Dictionary, p: Vector2, q: Vector2, dt: float) -> Dictionary:
	var uz := p.distance_to(q)
	if uz < Veri.ERISIM * 0.75 or (uz < 120.0 and d.hedef_konum(d.hedef_bul(oyuncu)).distance_to(q) < 2.0):
		_yuz(g, p, q)
		g["etkiles"] = true
		return g
	return _git(d, g, p, q, dt)


## Bölge geçitlerinden geçerek hedefe yürür; takılırsa yana sapar.
func _git(d: Dunya, g: Dictionary, p: Vector2, q: Vector2, dt: float) -> Dictionary:
	var ara := _ara_nokta(d, p, q)
	var yon := (ara - p).normalized()
	_dolan_t = maxf(0.0, _dolan_t - dt)
	if _dolan_t > 0.0:
		yon = (_dolan_yon + yon * 0.3).normalized()
	else:
		if p.distance_to(_son_p) < 40.0 * dt:
			_takili_t += dt
		else:
			_takili_t = 0.0
		if _takili_t > 0.35:
			_takili_t = 0.0
			_dolan_t = rng.randf_range(0.4, 1.1)
			# Yana ya da geriye: iki engel arasındaki ceplerden de çıkar.
			_dolan_yon = yon.rotated(rng.randf_range(PI * 0.4, PI * 1.6))
	_son_p = p
	g["hareket"] = yon
	return g


func _ara_nokta(d: Dunya, p: Vector2, q: Vector2) -> Vector2:
	var bp := d.ada.bolge(p)
	var bq := d.ada.bolge(q)
	if bp == bq:
		return q
	var ok := d.ada.orman_kapi
	var uk := d.ada.ucurum_kapi
	var gecit := Vector2.ZERO
	if bp == "kumsal":
		gecit = ok
	elif bp == "tepe":
		gecit = uk
	elif bq == "kumsal":
		gecit = ok
	else:
		gecit = uk
	# Geçitten karşı tarafa doğru it.
	var karsi := Vector2.ZERO
	if gecit == ok:
		karsi = Vector2(0, -70) if bp == "kumsal" else Vector2(0, 70)
	else:
		var merkez := d.ada.tepe_merkez
		var disari := (uk - merkez).normalized()
		karsi = -disari * 60.0 if bp != "tepe" else disari * 60.0
	if p.distance_to(gecit) < 50.0:
		return gecit + karsi
	return gecit - karsi * 0.6
