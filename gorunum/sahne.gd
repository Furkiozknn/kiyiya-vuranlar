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
var ok_acik := false # eksik malzeme oku yalnız oyun sırasında (menü arkasındaki bot oyununda değil)
var _eksik: Array = []
var _eksik_t := 0.0
var _yazilar: Array = [] # {p, metin, omur, renk}
const Kayit := preload("kayit.gd")
const Orgu := preload("orgu.gd")
var _zemin_ag: Array = []                       # [kara, su, çit ve işaretler]
var _su: Node2D
var _cit: Node2D
var _zemin_m: ShaderMaterial
var _ruzgar: ShaderMaterial
var _alt: Node2D                                # nesnelerin altında kalan hareketli çizim: gemi, ara sahne eki
var _ust: Node2D                                # nesnelerin üstü: imler, parçacıklar, yazılar
var _duzen := preload("duzen.gd").new()         # durgun nesnelerin hazır ağları
var _hedef: Array = []                          # oyuncu başına o karenin hedefi
var _yengec := {}                               # [adım, kızgın] -> ağ
var _yapi_ag := {}                              # değişmeyen yapılar: [tür, su] -> ağ

var _kabuk_ag := {}                             # üç renk deniz kabuğu


func kur(d: Dunya) -> void:
	dunya = d
	if zemin == null:
		zemin = Node2D.new()
		zemin.draw.connect(_zemin_ciz)
		var kara := ShaderMaterial.new()
		kara.shader = preload("zemin.gdshader")
		zemin.material = kara
		_su = Node2D.new()
		_su.draw.connect(func() -> void: _su.draw_mesh(_zemin_ag[1], null))
		_zemin_m = ShaderMaterial.new()
		_zemin_m.shader = preload("su.gdshader")
		for r: Array in [["sig", Renk.SIG], ["orta", Renk.DENIZ.lerp(Renk.SIG, 0.5)], ["deniz", Renk.DENIZ], ["derin", Renk.DENIZ_DERIN], ["kopuk", Renk.KOPUK]]:
			_zemin_m.set_shader_parameter(r[0], r[1])
		for m: ShaderMaterial in [kara, _zemin_m]:
			m.set_shader_parameter("doku", preload("res://doku/zemin.png"))
		_su.material = _zemin_m
		_cit = Node2D.new()
		_cit.draw.connect(func() -> void: _cit.draw_mesh(_zemin_ag[2], null))
		add_child(zemin)
		add_child(_su)
		add_child(_cit)
		_alt = Node2D.new()
		_alt.draw.connect(_alt_ciz)
		add_child(_alt)
		# Yalnız ağ çizilen katmanın sınırı ağın konumunu saymaz, ekran dışı sanılıp atlanır: sınır elle verilir.
		RenderingServer.canvas_item_set_custom_rect(_alt.get_canvas_item(), true, Rect2(-3000, -3000, Ada.BOYUT.x + 6000, Ada.BOYUT.y + 6000))
		katman = Node2D.new()
		_ruzgar = ShaderMaterial.new()
		_ruzgar.shader = preload("ruzgar.gdshader")
		katman.material = _ruzgar
		katman.draw.connect(_katman_ciz)
		add_child(katman)
		_ust = Node2D.new()
		_ust.draw.connect(_ust_ciz)
		add_child(_ust)
		kamera.position_smoothing_enabled = true
		kamera.position_smoothing_speed = 6.0
		add_child(kamera)
		kamera.make_current()
	parcaciklar = []
	_yazilar = []
	_duzen.kur(d)
	_zemin_ag = _zemin_kur()
	for n: Node2D in [zemin, _su, _cit]:
		n.queue_redraw()
	kamera.position = d.oyuncular[0]["p"]
	kamera.reset_smoothing()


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
	_hedef.clear()
	for i in dunya.oyuncular.size():
		_hedef.append(dunya.hedef_bul(i))
	_duzen.guncelle()
	_zemin_m.set_shader_parameter("zaman", zaman)
	_ruzgar.set_shader_parameter("zaman", zaman)
	_alt.queue_redraw()
	katman.queue_redraw()
	_ust.queue_redraw()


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


func _katman(c, pts: PackedVector2Array, renk: Color, golge: float = 8.0, m := 0) -> void:
	if pts.size() < 3:
		return
	if golge > 0.0:
		c.malzeme(0)
		c.draw_colored_polygon(_kaydir(pts, Vector2(golge * 0.5, golge)), Renk.GOLGE)
	c.malzeme(m)
	c.draw_colored_polygon(pts, renk)
	c.malzeme(0)


## Kıyının dışa ötelenmiş hâli (merkezden dışarı); ada merkezden bakınca yıldız biçimli olduğundan kendini kesmez.
func _oteleme(uzak: float) -> PackedVector2Array:
	var s := PackedVector2Array()
	for q in _kiyi():
		s.append(q + (q - Ada.MERKEZ).normalized() * uzak)
	return s


## Kapalı kıyı çizgisi, köşeleri yuvarlatılmış.
func _kiyi() -> PackedVector2Array:
	var k := dunya.ada.kiyi
	var n := k.size()
	var s := PackedVector2Array()
	for i in n:
		for t in 3:
			s.append(k[i].cubic_interpolate(k[(i + 1) % n], k[(i - 1 + n) % n], k[(i + 2) % n], t / 3.0))
	s.append(s[0])
	return s


func _zemin_ciz() -> void:
	zemin.draw_mesh(_zemin_ag[0], null)


## Bir zemin katmanı, üstünü tamamen örten katmanların altı boş bırakılarak: aynı piksel üç kez boyanmasın.
## Adayı düşey dilimlere böler ki örten katman dilimin içinde delik açmasın.
func _oyuk(c, pts: PackedVector2Array, ortenler: Array, renk: Color, m: int) -> void:
	c.malzeme(m)
	var gen := 450.0
	for i in range(-1, int(Ada.BOYUT.x / gen) + 2):
		var x := i * gen
		var kalan := Geometry2D.intersect_polygons(pts, PackedVector2Array([Vector2(x, -900), Vector2(x + gen, -900), Vector2(x + gen, 3500), Vector2(x, 3500)]))
		for o: PackedVector2Array in ortenler:
			var yeni: Array[PackedVector2Array] = []
			for k in kalan:
				var kes := Geometry2D.clip_polygons(k, o)
				yeni.append_array([k] if kes.any(func(q: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(q)) else kes)
			kalan = yeni
		for k in kalan:
			c.draw_colored_polygon(k, renk)
	c.malzeme(0)


func _zemin_kur() -> Array:
	var c := Orgu.new()
	var a := dunya.ada
	var kul := a.tur == "duman"
	var cimen := Renk.KUL_CIMEN if kul else Renk.CIMEN
	var orman := Renk.KUL_ORMAN if kul else Renk.ORMAN
	var ust := PackedVector2Array(a.orman_cizgi)
	ust.append(Vector2(Ada.BOYUT.x + 200, -300))
	ust.append(Vector2(-200, -300))
	var yay := PackedVector2Array(a.ucurum_cizgi)
	yay.append(a.tepe_kose(300.0))
	var tepe := Geometry2D.intersect_polygons(a.kiyi, yay)
	var cim := Geometry2D.intersect_polygons(a.ic, ust)
	var ormanlik: Array = []
	var tepe_ici: Array = []
	var cim_ici: Array = []
	var orman_ici: Array = []
	for p in tepe:
		tepe_ici.append_array(Geometry2D.offset_polygon(p, -14.0))
	for p in cim:
		cim_ici.append_array(Geometry2D.offset_polygon(p, -14.0))
		ormanlik.append_array(Geometry2D.offset_polygon(p, -40.0, Geometry2D.JOIN_ROUND))
	for p: PackedVector2Array in ormanlik:
		orman_ici.append_array(Geometry2D.offset_polygon(p, -14.0))
	# Kum: kıyının biraz dışına taşar, dalga çekilince de altında kum var.
	_oyuk(c, _oteleme(26.0).slice(0, -1), cim_ici + tepe_ici, Renk.KUL_KUM if kul else Renk.KUM, Orgu.KUM)
	# Çimenlik iç alan (kumsal bölgesinin üstü): ada içi ile kumsal çizgisi üstünün kesişimi.
	for p in cim:
		_oyuk(c, _kaydir(p, Vector2(3, 6)), cim_ici, Renk.GOLGE, 0)
		_oyuk(c, p, orman_ici + tepe_ici, cimen, Orgu.CIMEN)
	for p: PackedVector2Array in ormanlik:
		_oyuk(c, _kaydir(p, Vector2(3, 6)), orman_ici, Renk.GOLGE, 0)
		_oyuk(c, p, tepe_ici, orman.lerp(cimen, 0.45), Orgu.CIMEN)
	# Tepe: üç basamaklı kâğıt yığını.
	for parca in tepe:
		for i in 3:
			for p2 in Geometry2D.offset_polygon(parca, -i * 70.0 - (0.0 if i == 0 else 10.0), Geometry2D.JOIN_ROUND):
				var renk := (Renk.KUL_TEPE if kul else Renk.TEPE).lerp(Renk.KAYA_KOYU if kul else Renk.KAYA, i * 0.25)
				if i == 0:
					c.draw_colored_polygon(_kaydir(p2, Vector2(0, 16)), Renk.KAYA_KOYU)
				_katman(c, _kaydir(p2, Vector2(0, -i * 6.0)), renk, 10.0, Orgu.KAYA)
	# Krater: zirvenin ortasında kor.
	if kul:
		var kr := Vector2(520, 330)
		c.draw_colored_polygon(Cizim.cokgen(kr, 92.0, 14, 0.2, 0.12, 4), Renk.KAYA_KOYU)
		c.draw_colored_polygon(Cizim.cokgen(kr + Vector2(0, 5), 66.0, 13, 0.5, 0.12, 6), Renk.TEHLIKE.darkened(0.25))
		c.draw_colored_polygon(Cizim.cokgen(kr + Vector2(2, 8), 40.0, 11, 0.1, 0.14, 2), Renk.ATES)
	# Uçurum kenarı.
	c.draw_polyline(a.ucurum_cizgi, Renk.KAYA_KOYU, 6.0, true)
	c.draw_polyline(_kaydir(a.ucurum_cizgi, Vector2(0, -4)), Renk.KAYA.lightened(0.2), 2.0, true)
	# Dere
	var dn := PackedVector2Array(a.dere)
	dn.append((a.dere[-1] as Vector2) + Vector2(30, 140))
	var yol := PackedVector2Array()
	for i in dn.size() - 1:
		for t in 6:
			yol.append(dn[i].cubic_interpolate(dn[i + 1], dn[maxi(i - 1, 0)], dn[mini(i + 2, dn.size() - 1)], t / 6.0))
	yol.append(dn[-1])
	var sol := PackedVector2Array()
	var sag := PackedVector2Array()
	var us := PackedVector2Array()
	var ug := PackedVector2Array()
	var boy := 0.0
	for i in yol.size():
		var yon := (yol[mini(i + 1, yol.size() - 1)] - yol[maxi(i - 1, 0)]).normalized().orthogonal()
		var en := 11.5 + sin(i * 0.9) * 1.6
		if i > 0:
			boy += yol[i].distance_to(yol[i - 1])
		sol.append(yol[i] + yon * en)
		sag.append(yol[i] - yon * en)
		us.append(Vector2(80.0 + boy / 140.0, 1.0))
		ug.append(Vector2(80.0 + boy / 140.0, -1.0))
	c.draw_polyline(_kaydir(yol, Vector2(3, 5)), Renk.GOLGE, 24.0, true)
	var aglar: Array = [c.ag()]
	c = Orgu.new()
	c.serit(sol, sag, us, ug)
	# Deniz: kıyıdan açığa giden şerit. İç kenarı kumun üstüne taşar; dalga orada gidip gelir.
	var once := _oteleme(-36.0)
	var o_u := -36.0
	for uzak: float in [0.0, 60.0, 280.0, 2600.0]:
		var dis := _oteleme(uzak)
		var ua := PackedVector2Array()
		var ub := PackedVector2Array()
		for i in dis.size():
			ua.append(Vector2(52.0, o_u))
			ub.append(Vector2(52.0, uzak))
		c.serit(once, dis, ua, ub)
		once = dis
		o_u = uzak
	aglar.append(c.ag())
	c = Orgu.new()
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
		var m := q + Vector2(0, sin(i * 1.3) * 5.0)
		var y := Renk.ORMAN_KOYU if i % 3 else Renk.ORMAN
		c.draw_colored_polygon(Cizim.lobut(m, r, i), y)
		c.draw_colored_polygon(Cizim.lobut(m + Vector2(-r * 0.2, -r * 0.28), r * 0.6, i + 2), y.lightened(0.10))
		Cizim.yapraklar(c, m, r * 0.72, i, 5, y.lightened(0.26))
	# Sal yeri işareti: kazık ve bez parçası.
	var s := a.sal_yeri
	c.draw_line(s + Vector2(3, 5), s + Vector2(3, -35), Renk.GOLGE, 5.0)
	c.draw_line(s, s + Vector2(0, -40), Renk.GOVDE, 5.0)
	c.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -40), s + Vector2(24, -33), s + Vector2(0, -26)]), Renk.TEHLIKE)
	for k in 3:
		c.draw_line(s + Vector2(-30 + k * 22, 22), s + Vector2(-14 + k * 22, 30), Renk.GOVDE, 4.0)
	Cizim.tas_halka(c, dunya.zirve)
	aglar.append(c.ag())
	return aglar


func _cizgi_noktasi(cz: PackedVector2Array, t: float) -> Vector2:
	var f := t * (cz.size() - 1)
	var i := clampi(int(f), 0, cz.size() - 2)
	return cz[i].lerp(cz[i + 1], f - i)


# ---------------------------------------------------------------- dinamik katman

func _alt_ciz() -> void:
	if dunya.gemi_var():
		var gp := dunya.gemi_konum()
		if gorunur().grow(120.0).has_point(gp):
			Cizim.gemi(_alt, gp, zaman, dunya.gemi_gordu)
	var alan := gorunur()
	for i in dunya.kabuklar.size():
		var kb: Dictionary = dunya.kabuklar[i]
		if kb["var"] and alan.has_point(kb["p"]):
			if not _kabuk_ag.has(i % 3):
				var k := Kayit.new()
				Cizim.kabuk(k, Vector2.ZERO, i, 1.1)
				_kabuk_ag[i % 3] = k.ag()
			_alt.draw_mesh(_kabuk_ag[i % 3], null, Transform2D(0.0, kb["p"]))
	if ek.is_valid():
		ek.call(_alt)


func _katman_ciz() -> void:
	var alan := gorunur()
	var liste: Array = []
	if dunya.ada.tur == "duman":
		for n: Dictionary in dunya.nesneler:
			if n["tur"] == "baca" and n["var"] and alan.has_point(n["p"]):
				liste.append([(n["p"] as Vector2).y, (n["p"] as Vector2).x, _tek_ciz.bind(func(k) -> void: Cizim.nesne(k, n, zaman))])
	for y: Dictionary in dunya.yapilar:
		if alan.has_point(y["p"]):
			liste.append([(y["p"] as Vector2).y, (y["p"] as Vector2).x, _yapi_ciz.bind(y)])
	for h: Dictionary in dunya.hayvanlar:
		if h["durum"] != "olu" and alan.has_point(h["p"]):
			liste.append([(h["p"] as Vector2).y, (h["p"] as Vector2).x, _hayvan_ciz.bind(h)])
	for i in dunya.oyuncular.size():
		liste.append([(dunya.oyuncular[i]["p"] as Vector2).y, (dunya.oyuncular[i]["p"] as Vector2).x, _oyuncu_ciz.bind(i)])
	liste.sort_custom(func(x: Array, z: Array) -> bool: return x[0] < z[0])
	_duzen.ciz(katman, alan, liste)


func _tek_ciz(ne: Callable) -> void:
	var k := Kayit.new()
	ne.call(k)
	k.bas(katman)


## Yengecin sekiz adımı hazır ağdır; ada kıyısında çok yengeç olur.
func _hayvan_ciz(h: Dictionary) -> void:
	if h["tur"] != "yengec":
		_tek_ciz(func(k) -> void: Cizim.hayvan(k, h, zaman, dunya.gece()))
		return
	var ad := Vector2i(int(fposmod((zaman + h["id"]) * 12.0, TAU) / TAU * 8.0) % 8, int(dunya.gece() and h["durum"] in ["saldir", "isik"]))
	if not _yengec.has(ad):
		var k := Kayit.new()
		Cizim.yengec(k, Vector2.ZERO, Vector2.RIGHT, ad.x * TAU / 8.0 / 12.0, ad.y == 1)
		_yengec[ad] = k.ag()
	katman.draw_mesh(_yengec[ad], null, Transform2D(0.0, h["p"]))


func _yapi_ciz(y: Dictionary) -> void:
	if y["tur"] in ["ates", "isaret"]:
		_tek_ciz(func(k) -> void: Cizim.yapi(k, y, zaman))
		return
	var ad := [y["tur"], int(y.get("su", 0))]
	if not _yapi_ag.has(ad):
		var k := Kayit.new()
		var kopya := y.duplicate()
		kopya["p"] = Vector2.ZERO
		Cizim.yapi(k, kopya, 0.0)
		_yapi_ag[ad] = k.ag()
	katman.draw_mesh(_yapi_ag[ad], null, Transform2D(0.0, y["p"]))


func _oyuncu_ciz(i: int) -> void:
	var o: Dictionary = dunya.oyuncular[i]
	var oran := 0.0
	if o["hedef"] >= 0 and o["is_t"] > 0.0:
		var h: Array = _hedef[i] if i < _hedef.size() else ["", -1]
		var sure: float = dunya.is_suresi(h[0], h[1]) if h[0] != "" else 0.0
		if sure > 0.0:
			oran = clampf(float(o["is_t"]) / sure, 0.0, 1.0)
	_tek_ciz(func(k) -> void: Cizim.oyuncu(k, o, i, zaman, oran))


func _ust_ciz() -> void:
	var c := Kayit.new(_ust)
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
		var hp := hedef_konum(_hedef[i] if i < _hedef.size() else ["", -1])
		if hp.x > -9000.0:
			c.draw_arc(hp + Vector2(0, 6), 22.0 + sin(zaman * 5.0) * 2.0, 0, TAU, 28, Color(Renk.OYUNCU[i % 2], 0.85), 2.5, true)
	# İlk bıçak ve ilk ateş: eksik malzemenin en yakınını sallanan ok gösterir.
	for ip: Vector2 in _eksik_yerleri() if ok_acik and cekim == null else []:
		var q := ip + Vector2(0, -24 - absf(sin(zaman * 3.5)) * 7.0)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(-12, -14), q + Vector2(12, -14), q + Vector2(0, 5)]), Renk.MUREKKEP)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -12), q + Vector2(8, -12), q + Vector2(0, 1)]), Renk.ALTIN)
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
	c.bas(_ust)
	var f := ThemeDB.fallback_font
	for y: Dictionary in _yazilar:
		var renk: Color = y["renk"]
		var al := clampf(float(y["omur"]) * 1.6, 0.0, 1.0)
		c.draw_string_outline(f, y["p"] + Vector2(-60, 0), tr(y["metin"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, 4, Color(Renk.MUREKKEP, al))
		c.draw_string(f, y["p"] + Vector2(-60, 0), tr(y["metin"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(renk, al))


## İlk iki tarifin (bıçak, ateş) eksik malzemelerinden oyuncuya en yakın olanların yeri.
func _eksik_yerleri() -> Array:
	if zaman < _eksik_t:
		return _eksik
	_eksik_t = zaman + 0.2
	_eksik = []
	var id: String = Rehber.siradaki(dunya)["tarif"]
	if not id in ["bicak", "ates"]:
		return _eksik
	var gerek: Dictionary = dunya.tarif(id)["gerek"]
	var p: Vector2 = dunya.oyuncular[0]["p"]
	for m: String in gerek:
		if int(dunya.canta.get(m, 0)) >= int(gerek[m]):
			continue
		var en := INF
		var yer := Vector2.ZERO
		for n: Dictionary in dunya.nesneler:
			if n["tur"] == m and n["var"] and n["dolu"] and p.distance_squared_to(n["p"]) < en:
				en = p.distance_squared_to(n["p"])
				yer = n["p"]
		if en < INF:
			_eksik.append(yer)
	return _eksik


func hedef_konum(h: Array) -> Vector2:
	var p := dunya.hedef_konum(h)
	return p if p.x > -90000.0 else Vector2(-9999, -9999)
