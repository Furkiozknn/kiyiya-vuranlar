extends Node2D
## Dünya görünümü: kâğıt katmanlı ada zemini (bir kez çizilir), y'ye göre sıralı nesneler, kamera.

var dunya: Dunya
var kamera := Camera2D.new()
var zemin: Node2D
var katman: Node2D
var zaman := 0.0
var yazilar_acik := true
var sabit_zoom := 0.0 # >0 ise kamera bu yakınlıkta kalır (tanıtım görseli)
var parcaciklar: Array = [] # {p, v, omur, renk, r}
var cekim = null # ara sahne kamerası: Vector3(x, y, yakınlık); null: oyunun kendi kamerası
var ek := Callable() # ara sahnede dünyaya eklenen çizim: (CanvasItem)
var hayalet: Array = [] # yeri seçilen yapı: {tur, p, uygun, oyuncu}
var _yazilar: Array = [] # {p, metin, omur, renk}
const Kayit := preload("kayit.gd")
const DURGUN := ["dal", "tas", "palmiye", "cali", "sarmasik", "meyve_cali", "agac", "cakmak", "yuva", "sik_sarmasik", "sandik", "kaya", "kayalik"]
const SALIN := {"palmiye": 1.3, "agac": 0.9}   # rüzgârda salınma hızı (Cizim'dekiyle aynı)
var _zemin_ag: Array = []
var _aglar := {}                                # nesne ağları: [id, dolu, açık, salınım basamağı] -> ArrayMesh
var _kopuk := {}                                # kıyı köpüğü çizgileri: genişlik basamağı -> noktalar


func kur(d: Dunya) -> void:
	dunya = d
	if zemin == null:
		zemin = Node2D.new()
		zemin.draw.connect(_zemin_ciz)
		add_child(zemin)
		katman = Node2D.new()
		katman.draw.connect(_katman_ciz)
		add_child(katman)
		kamera.position_smoothing_enabled = true
		kamera.position_smoothing_speed = 6.0
		add_child(kamera)
		kamera.make_current()
	parcaciklar = []
	_yazilar = []
	_aglar = {}
	_kopuk = {}
	zemin.queue_redraw()
	kamera.position = d.oyuncular[0]["p"]
	kamera.reset_smoothing()


func zemini_yenile() -> void:
	zemin.queue_redraw()


func _process(dt: float) -> void:
	if dunya == null:
		return
	zaman += dt
	# Kamera: oyuncuların ortası; iki kişide ikisini de sığdıracak kadar uzaklaş.
	var orta := Vector2.ZERO
	var en_k := Vector2(INF, INF)
	var en_b := Vector2(-INF, -INF)
	for o: Dictionary in dunya.oyuncular:
		orta += o["p"]
		en_k = en_k.min(o["p"])
		en_b = en_b.max(o["p"])
	orta /= dunya.oyuncular.size()
	kamera.position = orta
	var ekran := get_viewport_rect().size
	var hedef_zoom := 1.0
	if dunya.oyuncular.size() > 1:
		var fark := en_b - en_k + Vector2(420, 320)
		hedef_zoom = clampf(minf(ekran.x / fark.x, ekran.y / fark.y), 0.62, 1.0)
	if sabit_zoom > 0.0:
		hedef_zoom = sabit_zoom
	var z := lerpf(kamera.zoom.x, hedef_zoom, minf(1.0, dt * 3.0))
	kamera.zoom = Vector2(z, z)
	kamera.position_smoothing_enabled = cekim == null
	if cekim != null:
		kamera.position = Vector2(cekim.x, cekim.y)
		kamera.zoom = Vector2(cekim.z, cekim.z)
	for p: Dictionary in parcaciklar:
		p["p"] += p["v"] * dt
		p["v"] *= 0.92
		p["omur"] -= dt
	parcaciklar = parcaciklar.filter(func(p: Dictionary) -> bool: return p["omur"] > 0.0)
	for y: Dictionary in _yazilar:
		y["p"] += Vector2(0, -28) * dt
		y["omur"] -= dt
	_yazilar = _yazilar.filter(func(y: Dictionary) -> bool: return y["omur"] > 0.0)
	katman.queue_redraw()


## Görünür alan (dünya koordinatı).
func gorunur() -> Rect2:
	var ekran := get_viewport_rect().size / kamera.zoom
	return Rect2(kamera.get_screen_center_position() - ekran * 0.5, ekran).grow(90.0)


func parcacik(p: Vector2, renk: Color, adet: int = 6, guc: float = 90.0) -> void:
	for i in adet:
		var a := randf() * TAU
		parcaciklar.append({"p": p, "v": Vector2(cos(a), sin(a) - 0.6) * guc * randf_range(0.5, 1.0),
			"omur": randf_range(0.35, 0.7), "renk": renk, "r": randf_range(2.0, 4.0)})


func yazi(p: Vector2, metin: String, renk: Color = Renk.KAGIT) -> void:
	if not yazilar_acik:
		return
	_yazilar.append({"p": p + Vector2(0, -30), "metin": metin, "omur": 1.1, "renk": renk})


# ---------------------------------------------------------------- zemin

func _kaydir(pts: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var s := PackedVector2Array()
	for q in pts:
		s.append(q + d)
	return s


func _katman(c, pts: PackedVector2Array, renk: Color, golge: float = 8.0) -> void:
	if pts.size() < 3:
		return
	if golge > 0.0:
		c.draw_colored_polygon(_kaydir(pts, Vector2(golge * 0.5, golge)), Renk.GOLGE)
	c.draw_colored_polygon(pts, renk)


func _zemin_ciz() -> void:
	var c := Kayit.new()
	var a := dunya.ada
	c.draw_rect(Rect2(-2000, -2000, Ada.BOYUT.x + 4000, Ada.BOYUT.y + 4000), Renk.DENIZ_DERIN)
	for k: Array in [[260.0, Renk.DENIZ], [110.0, Renk.DENIZ.lerp(Renk.SIG, 0.5)], [45.0, Renk.SIG]]:
		for parca in Geometry2D.offset_polygon(a.kiyi, k[0], Geometry2D.JOIN_ROUND):
			c.draw_colored_polygon(parca, k[1])
	# Kum
	var kul := a.tur == "duman"
	var cimen := Renk.KUL_CIMEN if kul else Renk.CIMEN
	var orman := Renk.KUL_ORMAN if kul else Renk.ORMAN
	_katman(c, a.kiyi, Renk.KUL_KUM if kul else Renk.KUM, 10.0)
	# Çimenlik iç alan (kumsal bölgesinin üstü): ada içi ile kumsal çizgisi üstünün kesişimi.
	var ust := PackedVector2Array(a.orman_cizgi)
	ust.append(Vector2(Ada.BOYUT.x + 200, -300))
	ust.append(Vector2(-200, -300))
	var cim := Geometry2D.intersect_polygons(a.ic, ust)
	for parca in cim:
		_katman(c, parca, cimen, 6.0)
		for parca2 in Geometry2D.offset_polygon(parca, -40.0, Geometry2D.JOIN_ROUND):
			_katman(c, parca2, orman.lerp(cimen, 0.45), 6.0)
	# Tepe: üç basamaklı kâğıt yığını.
	var yay := PackedVector2Array(a.ucurum_cizgi)
	yay.append(a.tepe_kose(300.0))
	var tepe := Geometry2D.intersect_polygons(a.kiyi, yay)
	for parca in tepe:
		for i in 3:
			for p2 in Geometry2D.offset_polygon(parca, -i * 70.0 - (0.0 if i == 0 else 10.0), Geometry2D.JOIN_ROUND):
				var renk := (Renk.KUL_TEPE if kul else Renk.TEPE).lerp(Renk.KAYA_KOYU if kul else Renk.KAYA, i * 0.25)
				if i == 0:
					c.draw_colored_polygon(_kaydir(p2, Vector2(0, 16)), Renk.KAYA_KOYU)
				_katman(c, _kaydir(p2, Vector2(0, -i * 6.0)), renk, 10.0)
	# Krater: zirvenin ortasında kor.
	if kul:
		var kr := Vector2(520, 330)
		c.draw_colored_polygon(Cizim.cokgen(kr, 92.0, 14, 0.2, 0.12, 4), Renk.KAYA_KOYU)
		c.draw_colored_polygon(Cizim.cokgen(kr + Vector2(0, 5), 66.0, 13, 0.5, 0.12, 6), Renk.TEHLIKE.darkened(0.25))
		c.draw_colored_polygon(Cizim.cokgen(kr + Vector2(2, 8), 40.0, 11, 0.1, 0.14, 2), Renk.ATES)
	_zemin_ag = [c.ag()]
	zemin.draw_mesh(_zemin_ag[0], null)
	# Uçurum kenarı.
	zemin.draw_polyline(a.ucurum_cizgi, Renk.KAYA_KOYU, 6.0, true)
	# Dere
	var dere := PackedVector2Array(a.dere)
	var son: Vector2 = a.dere[a.dere.size() - 1]
	dere.append(son + Vector2(30, 140))
	zemin.draw_polyline(_kaydir(dere, Vector2(3, 5)), Renk.GOLGE, 22.0, true)
	zemin.draw_polyline(dere, Renk.SU.darkened(0.15), 20.0, true)
	zemin.draw_polyline(dere, Renk.SU, 12.0, true)
	c = Kayit.new()
	# Kumsal ile orman arasındaki sık çalı şeridi (geçit dışında).
	for i in range(0, 260):
		var q := _cizgi_noktasi(a.orman_cizgi, i / 259.0)
		if not a.karada(q, 10.0) or q.distance_to(a.orman_kapi) < 70.0:
			continue
		var r := 17.0 + sin(i * 2.7) * 5.0
		c.draw_circle(q + Vector2(4, 8), r, Renk.GOLGE)
	for i in range(0, 260):
		var q := _cizgi_noktasi(a.orman_cizgi, i / 259.0)
		if not a.karada(q, 10.0) or q.distance_to(a.orman_kapi) < 70.0:
			continue
		var r := 17.0 + sin(i * 2.7) * 5.0
		c.draw_circle(q + Vector2(0, sin(i * 1.3) * 5.0), r, Renk.ORMAN_KOYU if i % 3 else Renk.ORMAN)
	# Sal yeri işareti: kazık ve bez parçası.
	var s := a.sal_yeri
	c.draw_line(s + Vector2(3, 5), s + Vector2(3, -35), Renk.GOLGE, 5.0)
	c.draw_line(s, s + Vector2(0, -40), Renk.GOVDE, 5.0)
	c.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -40), s + Vector2(24, -33), s + Vector2(0, -26)]), Renk.TEHLIKE)
	for k in 3:
		c.draw_line(s + Vector2(-30 + k * 22, 22), s + Vector2(-14 + k * 22, 30), Renk.GOVDE, 4.0)
	_zemin_ag.append(c.ag())
	zemin.draw_mesh(_zemin_ag[1], null)


## Kıyıdan uzaklık çizgisi; çeyrek piksellik basamaklarla saklanır.
func _kopuk_cizgi(uzak: float) -> PackedVector2Array:
	var k := roundi(uzak * 4.0)
	if not _kopuk.has(k):
		_kopuk[k] = _kapali(Geometry2D.offset_polygon(dunya.ada.kiyi, k * 0.25, Geometry2D.JOIN_ROUND))
	return _kopuk[k]


## Hareketsiz nesnenin ağı bir kez kurulur; salınanlar yarım piksellik basamaklarla.
func _nesne_ciz(c: CanvasItem, n: Dictionary) -> void:
	if not n["tur"] in DURGUN:
		var k := Kayit.new()
		Cizim.nesne(k, n, zaman)
		k.bas(c)
		return
	var bas := 0
	if SALIN.has(n["tur"]):
		bas = roundi(sin(zaman * SALIN[n["tur"]] + int(n["id"])) * 4.0)
	var ad := [n["id"], n["tur"], n["dolu"], n.get("acik", false), bas]
	if not _aglar.has(ad):
		var k := Kayit.new()
		var kopya := n.duplicate()
		kopya["p"] = Vector2.ZERO
		Cizim.nesne(k, kopya, (asin(bas / 4.0) - int(n["id"])) / float(SALIN.get(n["tur"], 1.0)))
		_aglar[ad] = k.ag()
	c.draw_mesh(_aglar[ad], null, Transform2D(0.0, n["p"]))


func _cizgi_noktasi(cz: PackedVector2Array, t: float) -> Vector2:
	var f := t * (cz.size() - 1)
	var i := clampi(int(f), 0, cz.size() - 2)
	return cz[i].lerp(cz[i + 1], f - i)


# ---------------------------------------------------------------- dinamik katman

func _katman_ciz() -> void:
	var c := katman
	var a := dunya.ada
	var alan := gorunur()
	# Kıyı köpüğü: dalgayla nefes alan iki halka.
	var nefes := 0.5 + 0.5 * sin(zaman * 1.1)
	c.draw_polyline(_kopuk_cizgi(10.0 + nefes * 8.0), Color(Renk.KOPUK, 0.55 - nefes * 0.25), 3.0, true)
	c.draw_polyline(_kopuk_cizgi(28.0 + nefes * 14.0), Color(Renk.KOPUK, 0.22), 2.0, true)
	var kt := Kayit.new()
	Cizim.tas_halka(kt, dunya.zirve)
	kt.bas(c)
	if dunya.gemi_var():
		var gp := dunya.gemi_konum()
		if alan.grow(120.0).has_point(gp):
			Cizim.gemi(c, gp, zaman, dunya.gemi_gordu)
	if ek.is_valid():
		ek.call(c)
	var liste: Array = []
	for n: Dictionary in dunya.nesneler:
		if (n["var"] or n["tur"] in ["agac", "palmiye", "cali", "meyve_cali", "yuva"]) and alan.has_point(n["p"]):
			if not n["var"] and n["tur"] in ["cali"]:
				continue
			liste.append([(n["p"] as Vector2).y, 0, n])
	for y: Dictionary in dunya.yapilar:
		if alan.has_point(y["p"]):
			liste.append([(y["p"] as Vector2).y, 1, y])
	for h: Dictionary in dunya.hayvanlar:
		if alan.has_point(h["p"]):
			liste.append([(h["p"] as Vector2).y, 2, h])
	for i in dunya.oyuncular.size():
		liste.append([(dunya.oyuncular[i]["p"] as Vector2).y, 3, i])
	liste.sort_custom(func(x: Array, z: Array) -> bool: return x[0] < z[0])
	var gc := dunya.gece()
	for e: Array in liste:
		match e[1]:
			0:
				_nesne_ciz(c, e[2])
			1:
				var k := Kayit.new()
				Cizim.yapi(k, e[2], zaman)
				k.bas(c)
			2:
				var k := Kayit.new()
				Cizim.hayvan(k, e[2], zaman, gc)
				k.bas(c)
			3:
				var i: int = e[2]
				var o: Dictionary = dunya.oyuncular[i]
				var oran := 0.0
				if o["hedef"] >= 0 and o["is_t"] > 0.0:
					var h := dunya.hedef_bul(i)
					var sure: float = dunya.is_suresi(h[0], h[1]) if h[0] != "" else 0.0
					if sure > 0.0:
						oran = clampf(float(o["is_t"]) / sure, 0.0, 1.0)
				var k := Kayit.new()
				Cizim.oyuncu(k, o, i, zaman, oran)
				k.bas(c)
	for y: Dictionary in hayalet:
		var renk: Color = Color("9fe07a") if y["uygun"] else Renk.TEHLIKE
		var hp: Vector2 = y["p"]
		# Etki alanı: ateşin sıcak halkası, barınağın yağmurdan koruduğu yer.
		var etki: float = {"ates": Veri.ATES_SICAKLIK_R, "barinak": 90.0}.get(y["tur"], 0.0)
		if etki > 0.0:
			c.draw_circle(hp, etki, Color(renk, 0.10))
			c.draw_arc(hp, etki, 0, TAU, 48, Color(renk, 0.55), 2.0, true)
		Cizim.yapi(c, {"tur": y["tur"], "p": hp, "yakit": 0.0, "su": 0}, zaman)
		c.draw_circle(hp, float(Dunya.YAPI_R[y["tur"]]) + 12.0, Color(renk, 0.28))
		c.draw_arc(hp, float(Dunya.YAPI_R[y["tur"]]) + 12.0, 0, TAU, 32, renk, 3.0, true)
	# Hedef vurgusu: etkileşilebilir en yakın şeyin altında ince halka.
	for i in dunya.oyuncular.size() if cekim == null else 0:
		var o: Dictionary = dunya.oyuncular[i]
		if o["baygin"]:
			continue
		var h := dunya.hedef_bul(i)
		var hp := hedef_konum(h)
		if hp.x > -9000.0:
			c.draw_arc(hp + Vector2(0, 6), 22.0 + sin(zaman * 5.0) * 2.0, 0, TAU, 28, Color(Renk.OYUNCU[i % 2], 0.85), 2.5, true)
	# Oyuncu işareti: ağaç altında kalsa da yeri görünsün.
	for i in dunya.oyuncular.size() if cekim == null else 0:
		var o: Dictionary = dunya.oyuncular[i]
		var q: Vector2 = (o["p"] as Vector2) + Vector2(0, -50 - sin(zaman * 4.0) * 3.0)
		var renk: Color = Renk.OYUNCU[i % 2]
		var uc := PackedVector2Array([q + Vector2(-7, -8), q + Vector2(7, -8), q + Vector2(0, 2)])
		c.draw_colored_polygon(uc, Renk.MUREKKEP)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, -7), q + Vector2(5, -7), q + Vector2(0, 0)]), renk)
	for p: Dictionary in parcaciklar:
		c.draw_circle(p["p"], p["r"], Color(p["renk"], clampf(p["omur"] * 2.0, 0.0, 1.0)))
	var f := ThemeDB.fallback_font
	for y: Dictionary in _yazilar:
		var renk: Color = y["renk"]
		var al := clampf(float(y["omur"]) * 1.6, 0.0, 1.0)
		c.draw_string_outline(f, y["p"] + Vector2(-60, 0), tr(y["metin"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 4, Color(Renk.MUREKKEP, al))
		c.draw_string(f, y["p"] + Vector2(-60, 0), tr(y["metin"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(renk, al))


func _kapali(parcalar: Array) -> PackedVector2Array:
	if parcalar.is_empty():
		return PackedVector2Array()
	var p: PackedVector2Array = parcalar[0]
	var k := PackedVector2Array(p)
	k.append(p[0])
	return k


func hedef_konum(h: Array) -> Vector2:
	var p := dunya.hedef_konum(h)
	return p if p.x > -90000.0 else Vector2(-9999, -9999)
