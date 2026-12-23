extends RefCounted
## Kıyıya Vuranlar'ın ara sahneleri: batan gemi, ada ve iki kaçış yolu. Adanın kendi çizimi; kamera `sahne.cekim`, ek çizim `sahne.ek`.
## Giriş ilk tek kişilik oyunda, ilk gece, geçen ilk gemi ve ilk bayılma birer kez; kaçış sahnesi her kaçışta (salla ya da gemiyle ayrı).

var ana
var _dalga := 0.0


func _init(a) -> void:
	ana = a


static func _y(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


func _bak(p: Vector2, yakin: float) -> void:
	var b: Vector2 = ana.sahne.get_viewport_rect().size
	ana.sahne.cekim = Vector3(p.x, p.y, yakin * minf(b.y / 720.0, b.x / 1280.0 * 1.55))      # dik ekranda kadrajın eni korunur


func _ac(l: Array, bitti: Callable, koru := 0.35) -> void:
	var eski: String = ana.mod
	ana.mod = "sahne"
	ana.arayuz.visible = false
	ana.ara.oyna(l, func() -> void:
		ana.sahne.cekim = null
		ana.sahne.ek = Callable()
		ana.ek_isik = []
		ana.gece.yagmur_siddet = 0.0
		ana.arayuz.visible = true
		ana.mod = eski
		bitti.call(), koru)


## Kıyının p'ye en yakın yerinden denize bakan yön.
func _kiyi(p: Vector2) -> Array:
	var en := INF
	var q: Vector2 = p
	for r: Vector2 in ana.dunya.ada.kiyi:
		if r.distance_to(p) < en:
			en = r.distance_to(p)
			q = r
	return [q, (q - p).normalized() if en > 1.0 else Vector2.DOWN]


func _tahtalar(c: CanvasItem, p: Vector2, t: float, n: int, yayil: float) -> void:
	for i in n:
		var q := p + Vector2(cos(i * 2.4) * yayil * (0.4 + 0.15 * i), sin(i * 1.7) * yayil * 0.45 + sin(t * 1.6 + i) * 2.5)
		c.draw_set_transform(q, i * 0.9 + sin(t * 0.9 + i) * 0.12)
		c.draw_rect(Rect2(-17, -4, 34, 9), Color(Renk.MUREKKEP, 0.25))
		c.draw_rect(Rect2(-18, -6, 34, 9), Renk.TAHTA.darkened(0.12 * (i % 3)))
	c.draw_set_transform(Vector2.ZERO)


## Sal: tahtalar, direk ve yelken; arkasında köpük izi.
func _sal(c: CanvasItem, p: Vector2, t: float, iz: Vector2) -> void:
	for k in 4:
		var q := p + iz * (34.0 + k * 26.0)
		c.draw_arc(q, 20.0 + k * 9.0, iz.angle() - 0.9, iz.angle() + 0.9, 12, Color(Renk.KOPUK, 0.4 - k * 0.09), 3.0)
	c.draw_set_transform(p, sin(t * 1.3) * 0.05)
	for k in 6:
		c.draw_rect(Rect2(-42 + k * 14, -14, 13, 34), Renk.TAHTA.darkened(0.1 * (k % 2)))
	c.draw_rect(Rect2(-44, -8, 88, 4), Renk.GOVDE)
	c.draw_rect(Rect2(-44, 10, 88, 4), Renk.GOVDE)
	c.draw_line(Vector2(6, 6), Vector2(6, -74), Renk.GOVDE, 5.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(10, -74), Vector2(50 + sin(t * 2.0) * 3.0, -22), Vector2(10, -12)]), Renk.KAGIT)
	c.draw_set_transform(Vector2.ZERO)


func giris(bitti: Callable) -> void:
	var tur: String = ana.ada_turu
	var d := Dunya.new()
	d.kur(1234, 1, "normal", tur)
	ana.dunya = d
	ana.arayuz.dunya = d
	ana.sahne.kur(d)
	var o: Dictionary = d.oyuncular[0]
	var kiyi := _kiyi(d.ada.baslangic)
	var kum: Vector2 = (kiyi[0] as Vector2) - (kiyi[1] as Vector2) * 26.0
	var deniz: Vector2 = (kiyi[0] as Vector2) + (kiyi[1] as Vector2) * 430.0
	var firtina := 1
	for g in range(1, 9):
		d.t = (g - 1) * Veri.GUN_SN + 1.0
		if d.hava() == "firtina":
			firtina = g
			break
	var simsek := [0.0, 0]
	_ac([
		{"sure": 4.2, "yazi": "Fırtına gemiyi yana yatırdı. Yardım çığlıklarını yalnız dalgalar duydu.", "gir": func() -> void:
				d.t = (firtina - 1) * Veri.GUN_SN + Veri.GUNDUZ_SN + 30.0
				o["p"] = deniz + Vector2(0, -4000)
				ana.gece.yagmur_siddet = 1.5
				ana.ses.cal("kapi", 0.45),
			"kare": func(k: float, t: float, dt: float) -> void:
				_dalga += dt
				if (simsek[1] == 0 and t > 1.1) or (simsek[1] == 1 and t > 2.9):
					simsek[1] += 1
					simsek[0] = 1.0
					ana.ses.cal("kapi", 0.4)
				simsek[0] = maxf(0.0, simsek[0] - dt * 2.6)
				var aci := lerpf(0.04, 0.62, _y(k)) + sin(t * 2.0) * 0.05
				var p := deniz + Vector2(sin(t * 0.9) * 8.0, 16.0 * k)
				ana.ek_isik = [Vector3(p.x, p.y, 250.0 + 900.0 * simsek[0]), Vector3(p.x + 120.0, p.y + 40.0, 130.0)]
				ana.sahne.ek = func(c: CanvasItem) -> void:
					for i in 9:      # kabaran dalgalar
						var q := deniz + Vector2(-420.0 + i * 105.0 + sin(_dalga * 1.1 + i) * 20.0, 70.0 + (i % 3) * 46.0 - sin(_dalga * 1.7 + i * 1.3) * 12.0)
						c.draw_arc(q, 34.0, PI * 1.1, PI * 1.9, 12, Color(Renk.KOPUK, 0.35), 3.5)
					_tahtalar(c, p + Vector2(110, 46), _dalga, 5, 60.0)
					c.draw_set_transform(p, aci, Vector2(1.25, 1.25))
					Cizim.gemi(c, Vector2.ZERO, _dalga, 0.0)
					c.draw_set_transform(p + Vector2(0, 34), 0.0)
					c.draw_colored_polygon(Cizim.cokgen(Vector2(0, 14), 118.0, 20, 0.0, 0.05, 2), Color(Renk.DENIZ_DERIN, 0.0 + 0.55 * k))
					c.draw_set_transform(Vector2.ZERO)
				_bak(p + Vector2(20, 0), lerpf(1.7, 1.35, _y(k)))},
		{"sure": 3.8, "yazi": "Sabah kumsalda uyandın. Gemiden geriye birkaç tahta kalmış.", "gir": func() -> void:
				ana.ek_isik = []
				ana.gece.yagmur_siddet = 0.0
				d.t = 2.0
				o["p"] = kum
				o["baygin"] = true
				ana.ses.cal("sabah"),
			"kare": func(k: float, t: float, _dt: float) -> void:
				o["baygin"] = k < 0.66
				o["yon"] = Vector2(-0.4, -1.0).normalized()
				ana.sahne.ek = func(c: CanvasItem) -> void:
					_tahtalar(c, kum + Vector2(64, 30), t, 4, 40.0)
					_tahtalar(c, (kiyi[0] as Vector2) + (kiyi[1] as Vector2) * 40.0 + Vector2(-60, 0), t, 4, 60.0)
				_bak(kum + Vector2(10, 4), lerpf(3.2, 2.1, _y(k)))},
		{"sure": 4.2, "yazi": "Ormanın ardında bir tepe var, tepede taştan bir ateş yeri. Sen ilk değilsin.",
			"kare": func(k: float, _t: float, _dt: float) -> void:
				ana.sahne.ek = Callable()
				o["baygin"] = false
				var a: Vector2 = kum.lerp(d.zirve, _y(clampf(k * 1.25, 0.0, 1.0)))
				_bak(a, lerpf(1.5, 0.85, sin(minf(k * 1.25, 1.0) * PI)) + 0.6 * _y(clampf(k * 1.25 - 0.25, 0.0, 1.0)))},
		{"sure": 4.0, "yazi": "Geceleri ateş seni ısıtır. Işığı da ötekileri çağırır.", "gir": func() -> void:
				d.t = Veri.GUNDUZ_SN + 26.0
				var f: Vector2 = d.ada.baslangic
				d.yapilar = [{"id": 900, "tur": "ates", "p": f, "yakit": 60.0, "r": 16.0}]
				o["p"] = f + Vector2(-46, 12)
				o["yon"] = Vector2.RIGHT
				d.hayvanlar = []
				for i in 7:
					var h := d._hayvan_ekle("yengec", f + Vector2.from_angle(TAU * i / 7.0 + 0.4) * (330.0 + (i % 3) * 34.0))
					h["durum"] = "isik"
				ana.ses.cal("gece"),
			"kare": func(k: float, _t: float, dt: float) -> void:
				var f: Vector2 = d.yapilar[0]["p"]
				for h: Dictionary in d.hayvanlar:
					var yon: Vector2 = (f - h["p"]).normalized()
					h["yon"] = yon
					if f.distance_to(h["p"]) > 205.0:
						h["p"] += yon * 42.0 * dt
				_bak(f, lerpf(2.2, 1.35, _y(k)))},
	], bitti)


func gece(bitti: Callable) -> void:
	var p: Vector2 = ana.dunya.oyuncular[0]["p"]
	_ac([{"sure": 3.6, "yazi": "İlk gece. Kum soğuyor, karanlıkta ince ayak sesleri var.", "gir": func() -> void: ana.ses.cal("gece"),
		"kare": func(k: float, _t: float, _dt: float) -> void: _bak(p, lerpf(2.3, 1.05, _y(k)))}], bitti, 0.8)


func gemi(bitti: Callable) -> void:
	var g: Vector2 = ana.dunya.gemi_konum()
	var z: Vector2 = ana.dunya.zirve
	var var_mi: bool = not ana.dunya.isaret().is_empty()
	_ac([
		{"sure": 3.2, "yazi": "Ufukta bir ışık. Buradan gemi geçiyor.", "gir": func() -> void: ana.ses.cal("uyari", 0.5),
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(g + Vector2(30.0 - 40.0 * k, 0), lerpf(1.2, 2.0, _y(k)))},
		{"sure": 3.4, "yazi": "Tepedeki ateş yansa seni görürler. Şimdi yak!" if var_mi else "Tepedeki taş halka bunun için. Bir dahaki geçişe hazır ol.",
			"kare": func(k: float, _t: float, _dt: float) -> void:
				ana.ek_isik = [Vector3(z.x, z.y, 150.0 * _y(minf(1.0, k * 2.0)))]
				_bak(g.lerp(z, _y(minf(1.0, k * 1.6))), lerpf(1.6, 1.9, k))},
	], bitti, 0.8)


func bayilma(bitti: Callable) -> void:
	var o: Dictionary = ana.dunya.oyuncular[0]
	_ac([
		{"sure": 3.4, "yazi": "Gözlerin karardı. Uyandığında yine sabahtı.", "gir": func() -> void: o["baygin"] = true,
			"kare": func(k: float, _t: float, _dt: float) -> void:
				o["baygin"] = k < 0.75
				_bak(o["p"], lerpf(3.4, 2.4, _y(k)))},
		{"sure": 3.2, "yazi": "Ada acele etmiyor. Sen de adım adım git.", "gir": func() -> void: o["baygin"] = false,
			"kare": func(k: float, _t: float, _dt: float) -> void: _bak(o["p"], lerpf(2.2, 1.0, _y(k)))},
	], func() -> void:
		o["baygin"] = false
		bitti.call(), 0.6)


func kacis(bitti: Callable) -> void:
	var d: Dunya = ana.dunya
	var sakla := [d.t, []]
	for o: Dictionary in d.oyuncular:
		sakla[1].append(o["p"])
	var geri := func() -> void:
		d.t = sakla[0]
		for i in d.oyuncular.size():
			d.oyuncular[i]["p"] = sakla[1][i]
			d.oyuncular[i]["hiz"] = Vector2.ZERO
		bitti.call()
	if d.kacis_yolu == "isaret":
		var g := d.gemi_konum()
		d.gemi_gordu = 1.0
		_ac([
			{"sure": 3.6, "yazi": "Gemi rotasını kırdı. Ateşini gördüler.", "gir": func() -> void: ana.ses.cal("uyari", 0.45),
				"kare": func(k: float, _t: float, _dt: float) -> void:
					if not d.isaret().is_empty():
						d.isaret()["yakit"] = 20.0
					ana.ek_isik = [Vector3(g.x, g.y, 190.0 + 160.0 * _y(k))]
					_bak(d.zirve.lerp(g, _y(minf(1.0, k * 1.4))), lerpf(1.5, 1.9, k))},
			{"sure": 3.8, "yazi": "Arkanda bir ada kaldı, tepesinde hâlâ yanan bir ateş.",
				"kare": func(k: float, _t: float, _dt: float) -> void:
					for i in d.oyuncular.size():
						d.oyuncular[i]["p"] = g + Vector2(34 + i * 16, -28)
					ana.ek_isik = [Vector3(g.x, g.y, 350.0)]
					_bak(g.lerp((g + d.zirve) * 0.5, _y(k)), lerpf(1.8, 0.8, _y(k)))},
		], geri, 0.6)
		return
	var kiyi := _kiyi(d.ada.sal_yeri)
	var yon: Vector2 = kiyi[1]
	var yer := [kiyi[0] as Vector2]
	var surdur := func(t: float, dt: float, hiz: float) -> void:
		yer[0] += yon * hiz * dt
		for i in d.oyuncular.size():
			d.oyuncular[i]["p"] = yer[0] + Vector2(-22 + i * 34, -2 + sin(t * 1.3) * 1.5)
			d.oyuncular[i]["yon"] = yon
			d.oyuncular[i]["hiz"] = Vector2.ZERO
		ana.sahne.ek = func(c: CanvasItem) -> void: _sal(c, yer[0], t, -yon)
	_ac([
		{"sure": 3.6, "yazi": "Sal tuttu. Rüzgâr arkandan itiyor.", "gir": func() -> void:
				d.t = floorf(d.t / Veri.GUN_SN) * Veri.GUN_SN + 5.0      # şafak
				if d.t < Veri.GUN_SN:
					d.t += Veri.GUN_SN,
			"kare": func(k: float, t: float, dt: float) -> void:
				d.t += dt * 0.9
				surdur.call(t, dt, 46.0)
				_bak(yer[0], lerpf(2.4, 1.6, _y(k)))},
		{"sure": 3.8, "yazi": "Ada önce küçüldü, sonra bir çizgi oldu. Kimse arkasına bakmadı." if d.oyuncular.size() > 1 else "Ada önce küçüldü, sonra bir çizgi oldu. Dönüp bakmadın.",
			"kare": func(k: float, t: float, dt: float) -> void:
				d.t += dt * 0.9
				surdur.call(t + 3.6, dt, 60.0)
				_bak(yer[0] - yon * 300.0 * _y(k), lerpf(1.5, 0.45, _y(k)))},
	], geri, 0.6)
