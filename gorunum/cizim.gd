class_name Cizim
## c: CanvasItem ya da aynı draw_* işlevlerini toplayan kayit.gd.
## Nesne, hayvan, yapı ve karakter çizimleri. Kâğıt kesiği dili: önce ofsetli gölge, sonra düz katmanlar,
## en üstte ince açık vurgu. Ölçek s ile küçültülebilir (arayüz simgeleri için).


static func golge_daire(c, p: Vector2, r: float, s: float = 1.0) -> void:
	c.draw_circle(p + Renk.GOLGE_OFSET * s, r, Renk.GOLGE)


static func golge_poligon(c, pts: PackedVector2Array, s: float = 1.0) -> void:
	var g := PackedVector2Array()
	for q in pts:
		g.append(q + Renk.GOLGE_OFSET * s)
	c.draw_colored_polygon(g, Renk.GOLGE)


static func cokgen(merkez: Vector2, r: float, n: int, aci: float = 0.0, puruz: float = 0.0, tohum: int = 0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := aci + TAU * i / n
		var rr := r * (1.0 + sin(i * 2.3 + tohum * 1.7) * puruz)
		pts.append(merkez + Vector2(cos(a), sin(a)) * rr)
	return pts


## Yaprak kümesi: kenarı lob lob dalgalı daire.
static func lobut(merkez: Vector2, r: float, tohum: int, basik: float = 1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var lob := 6 + tohum % 3
	for i in lob * 4:
		var a := TAU * i / (lob * 4) + tohum
		var rr := r * (0.93 + 0.08 * absf(sin(a * lob * 0.5)) + 0.05 * sin(a * 2.0 + tohum * 1.7))
		pts.append(merkez + Vector2(cos(a), sin(a) * basik) * rr)
	return pts


## Kümenin üstüne serpilen küçük yaprak vuruşları.
static func yapraklar(c, merkez: Vector2, r: float, tohum: int, adet: int, renk: Color, s: float = 1.0) -> void:
	for i in adet:
		var a := i * 2.399 + tohum
		var q := merkez + Vector2(cos(a), sin(a)) * r * sqrt((i + 0.5) / adet)
		var y := Vector2.from_angle(a * 1.7 + tohum) * 3.4 * s
		var g := y.orthogonal() * 0.42
		c.draw_colored_polygon(PackedVector2Array([q - y, q + g, q + y, q - g]), renk)


static func nesne(c, n: Dictionary, zaman: float, s: float = 1.0) -> void:
	var p: Vector2 = n["p"]
	var tohum: int = int(n["id"])
	var dolu: bool = n["dolu"]
	match n["tur"]:
		"dal":
			dal(c, p, tohum, s)
		"tas":
			tas(c, p, tohum, s)
		"palmiye":
			palmiye(c, p, tohum, dolu, zaman, s)
		"cali":
			cali(c, p, tohum, dolu, s)
		"sarmasik":
			sarmasik(c, p, tohum, dolu, s)
		"meyve_cali":
			meyve_cali(c, p, tohum, dolu, s)
		"agac":
			agac(c, p, tohum, dolu, zaman, s)
		"cakmak":
			cakmak(c, p, tohum, s)
		"yuva":
			yuva(c, p, dolu, s)
		"dere":
			pass
		"sik_sarmasik":
			sik_sarmasik(c, p, n.get("acik", false), zaman)
		"sandik":
			sandik(c, p, n.get("acik", false), s)
		"baca":
			baca(c, p, tohum, zaman, s)
		"kaya":
			kaya(c, p, tohum, 22.0 * s, s)
		"kayalik":
			kaya(c, p, tohum, 30.0 * s, s)
			kaya(c, p + Vector2(22, 10) * s, tohum + 3, 18.0 * s, s)


static func dal(c, p: Vector2, t: int, s: float = 1.0) -> void:
	var a := t * 0.9
	var d := Vector2(cos(a), sin(a) * 0.5) * 14.0 * s
	c.draw_line(p - d + Renk.GOLGE_OFSET * s * 0.5, p + d + Renk.GOLGE_OFSET * s * 0.5, Renk.GOLGE, 5.0 * s)
	c.draw_line(p - d, p + d, Renk.GOVDE, 4.5 * s)
	c.draw_line(p + d * 0.2, p + d * 0.2 + Vector2(d.y, -d.x).normalized() * 7.0 * s, Renk.GOVDE, 3.0 * s)
	c.draw_line(p - d * 0.9, p + d * 0.6, Renk.TAHTA, 1.5 * s)


static func tas(c, p: Vector2, t: int, s: float = 1.0) -> void:
	var pts := cokgen(p, 9.0 * s, 7, t * 0.4, 0.18, t)
	golge_poligon(c, pts, s * 0.6)
	c.draw_colored_polygon(pts, Renk.KAYA)
	c.draw_colored_polygon(cokgen(p + Vector2(-2, -2) * s, 5.0 * s, 6, t, 0.15, t), Renk.KAYA.lightened(0.25))


static func kaya(c, p: Vector2, t: int, r: float, s: float = 1.0) -> void:
	var pts := cokgen(p, r, 8, t * 0.3, 0.16, t)
	golge_poligon(c, pts, s * 1.3)
	c.draw_colored_polygon(pts, Renk.KAYA_KOYU)
	c.draw_colored_polygon(cokgen(p + Vector2(-r * 0.15, -r * 0.2), r * 0.78, 8, t * 0.3, 0.14, t + 1), Renk.KAYA)
	c.draw_colored_polygon(cokgen(p + Vector2(-r * 0.3, -r * 0.35), r * 0.35, 6, t, 0.1, t + 2), Renk.KAYA.lightened(0.22))
	var ca := t * 1.9
	var q := p + Vector2(r * 0.12, r * 0.02)
	c.draw_polyline(PackedVector2Array([q, q + Vector2(cos(ca), sin(ca)) * r * 0.3, q + Vector2(cos(ca + 0.5), sin(ca + 0.5)) * r * 0.58]), Renk.KAYA_KOYU.darkened(0.15), 1.6 * s)
	c.draw_polyline(PackedVector2Array([p + Vector2(-r * 0.52, -r * 0.32), p + Vector2(-r * 0.36, -r * 0.62), p + Vector2(-r * 0.02, -r * 0.7)]), Renk.KAYA.lightened(0.45), 1.6 * s)
	if t % 3 == 0:
		yapraklar(c, p + Vector2(r * 0.45, r * 0.42), r * 0.3, t, 5, Renk.ORMAN, s)


## Buhar bacası: kızgın ağızlı kaya öbeği, yükselen buhar ve ısıttığı halka.
static func baca(c, p: Vector2, t: int, zaman: float, s: float = 1.0) -> void:
	if s >= 1.0:
		c.draw_circle(p, Veri.BACA_R, Color(Renk.ATES, 0.05 + 0.02 * sin(zaman * 1.6 + t)))
		c.draw_arc(p, Veri.BACA_R, 0, TAU, 40, Color(Renk.ATES, 0.22), 2.0, true)
	for k in 5:
		var a := TAU * k / 5.0 + t
		kaya(c, p + Vector2(cos(a) * 17.0, sin(a) * 11.0) * s, t + k, 11.0 * s, s)
	c.draw_colored_polygon(cokgen(p, 11.0 * s, 9, t, 0.1, t), Renk.TEHLIKE.darkened(0.3))
	c.draw_circle(p, 6.0 * s, Renk.ATES)
	for k in 4:
		var u := fmod(zaman * 0.45 + k * 0.25 + t * 0.13, 1.0)
		c.draw_circle(p + Vector2(sin(u * 5.0 + k + t) * 9.0, -8.0 - u * 62.0) * s, (6.0 + u * 13.0) * s, Color(Renk.KAGIT, 0.34 * (1.0 - u)))


static func palmiye(c, p: Vector2, t: int, dolu: bool, zaman: float, s: float = 1.0) -> void:
	var egim := Vector2(sin(t * 1.3) * 18.0, -46.0) * s
	var tepe := p + egim
	c.draw_set_transform(p + Vector2(egim.x + 14, egim.y * 0.25 + 10) * s, 0.0, Vector2(1.0, 0.55))
	c.draw_circle(Vector2.ZERO, 26.0 * s, Color(Renk.GOLGE, 0.16))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(p + Vector2(3, 3) * s, 6.0 * s, Renk.GOLGE)
	c.draw_line(p, tepe, Renk.GOVDE, 8.0 * s)
	c.draw_line(p + Vector2(-2.4, 0) * s, tepe + Vector2(-2.4, 0) * s, Renk.GOVDE.lightened(0.22), 2.0 * s)
	for k in 4:
		c.draw_line(p.lerp(tepe, k / 4.0) + Vector2(-4, 0) * s, p.lerp(tepe, k / 4.0) + Vector2(4, 0) * s, Renk.GOVDE.darkened(0.25), 2.0 * s)
	var salin := sin(zaman * 1.3 + t) * 0.06
	for i in 7:
		var a := TAU * i / 7.0 + t * 0.5 + salin
		var uc := tepe + Vector2(cos(a), sin(a) * 0.75) * 34.0 * s
		var dik := Vector2(-sin(a), cos(a)) * 7.0 * s
		var yr := Renk.ORMAN if i % 2 == 0 else Renk.CIMEN.darkened(0.08)
		var yaprak := PackedVector2Array([tepe, tepe.lerp(uc, 0.28) + dik * 0.95, tepe.lerp(uc, 0.42) + dik * 0.72, tepe.lerp(uc, 0.56) + dik * 0.98, tepe.lerp(uc, 0.70) + dik * 0.55, tepe.lerp(uc, 0.82) + dik * 0.62, uc,
			tepe.lerp(uc, 0.74) - dik * 0.42, tepe.lerp(uc, 0.62) - dik * 0.26, tepe.lerp(uc, 0.48) - dik * 0.5, tepe.lerp(uc, 0.30) - dik * 0.34])
		c.draw_colored_polygon(yaprak, yr)
		c.draw_line(tepe, tepe.lerp(uc, 0.86), yr.lightened(0.28), 1.3 * s)
	if dolu:
		for i in 3:
			c.draw_circle(tepe + Vector2(cos(i * 2.1), sin(i * 2.1)) * 6.0 * s, 4.5 * s, Renk.GOVDE.darkened(0.2))


static func cali(c, p: Vector2, t: int, dolu: bool, s: float = 1.0) -> void:
	var r := (13.0 if dolu else 8.0) * s
	golge_daire(c, p, r * 1.1, s * 0.6)
	c.draw_circle(p + Vector2(-r * 0.5, 0), r * 0.8, Renk.ORMAN)
	c.draw_circle(p + Vector2(r * 0.5, 0), r * 0.8, Renk.ORMAN)
	c.draw_colored_polygon(lobut(p + Vector2(0, -r * 0.45), r * 0.9, t), Renk.CIMEN)
	yapraklar(c, p + Vector2(0, r * 0.1), r * 0.9, t, 6, Renk.ORMAN_KOYU, s)
	yapraklar(c, p + Vector2(-r * 0.15, -r * 0.6), r * 0.5, t + 1, 6, Renk.YAPRAK_ACIK, s)


static func sarmasik(c, p: Vector2, t: int, dolu: bool, s: float = 1.0) -> void:
	var renk := Renk.ORMAN_KOYU if dolu else Renk.ORMAN_KOYU.lerp(Renk.KUM_KOYU, 0.5)
	var onceki := p + Vector2(-16, 4) * s
	for i in 7:
		var q := p + Vector2(-16 + i * 5.5, sin(i * 1.4 + t) * 6.0) * s
		c.draw_line(onceki, q, renk, 2.5 * s)
		if dolu and i % 2 == 0:
			c.draw_circle(q + Vector2(0, -4) * s, 3.5 * s, Renk.ORMAN)
		onceki = q


static func meyve_cali(c, p: Vector2, t: int, dolu: bool, s: float = 1.0) -> void:
	cali(c, p, t, true, s)
	if dolu:
		for i in 5:
			var q := p + Vector2(cos(i * 1.9 + t), sin(i * 1.9 + t) * 0.7) * 9.0 * s + Vector2(0, -4) * s
			c.draw_circle(q, 3.2 * s, Color("c8326b"))
			c.draw_circle(q + Vector2(-1, -1) * s, 1.1 * s, Color(1, 1, 1, 0.6))


static func agac(c, p: Vector2, t: int, dolu: bool, zaman: float, s: float = 1.0) -> void:
	if not dolu:
		golge_daire(c, p, 11.0 * s, s * 0.5)
		c.draw_circle(p, 10.0 * s, Renk.GOVDE)
		c.draw_circle(p, 7.0 * s, Renk.TAHTA)
		c.draw_arc(p, 4.0 * s, 0, TAU, 12, Renk.GOVDE, 1.0 * s)
		return
	var r := (34.0 + (t % 5) * 3.0) * s
	var tepe := p + Vector2(0, -26) * s
	c.draw_circle(tepe + Vector2(16, 22) * s, r * 0.92, Color(Renk.GOLGE, 0.2))
	c.draw_line(p, tepe, Renk.GOVDE, 9.0 * s)
	var salin := Vector2(sin(zaman * 0.9 + t) * 1.5, 0) * s
	# Üç kâğıt katmanı: koyu taban, orta, açık tepe.
	c.draw_colored_polygon(lobut(tepe + salin * 0.5, r * 1.02, t), Renk.ORMAN_KOYU)
	yapraklar(c, tepe + Vector2(r * 0.1, r * 0.16) + salin * 0.7, r * 0.86, t, 14, Renk.ORMAN_KOYU.lightened(0.10), s * 1.3)
	c.draw_colored_polygon(lobut(tepe + Vector2(-r * 0.08, -r * 0.14) + salin, r * 0.78, t + 1), Renk.ORMAN)
	yapraklar(c, tepe + Vector2(-r * 0.05, -r * 0.1) + salin * 1.1, r * 0.7, t + 3, 14, Renk.ORMAN.lightened(0.14), s * 1.3)
	c.draw_colored_polygon(lobut(tepe + Vector2(-r * 0.2, -r * 0.3) + salin * 1.4, r * 0.42, t + 2), Renk.CIMEN)
	yapraklar(c, tepe + Vector2(-r * 0.22, -r * 0.34) + salin * 1.5, r * 0.36, t + 5, 7, Renk.YAPRAK_ACIK, s * 1.3)


static func cakmak(c, p: Vector2, t: int, s: float = 1.0) -> void:
	var pts := PackedVector2Array([p + Vector2(-8, 4) * s, p + Vector2(-2, -9) * s, p + Vector2(7, -3) * s, p + Vector2(5, 6) * s])
	golge_poligon(c, pts, s * 0.5)
	c.draw_colored_polygon(pts, Color("3d4a63"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-2, -9) * s, p + Vector2(7, -3) * s, p + Vector2(1, -2) * s]), Color("7f93b8"))


static func yuva(c, p: Vector2, dolu: bool, s: float = 1.0) -> void:
	golge_daire(c, p, 12.0 * s, s * 0.5)
	c.draw_circle(p, 12.0 * s, Renk.TAHTA.darkened(0.2))
	c.draw_circle(p, 8.0 * s, Renk.GOVDE.darkened(0.3))
	if dolu:
		c.draw_circle(p + Vector2(-3, 0) * s, 3.6 * s, Renk.KAGIT)
		c.draw_circle(p + Vector2(3, 1) * s, 3.6 * s, Color("e8ecd8"))


static func sik_sarmasik(c, p: Vector2, acik: bool, zaman: float) -> void:
	if acik:
		for i in 6:
			var q := p + Vector2(-50 + i * 20, 20 + sin(i) * 8)
			c.draw_line(q, q + Vector2(6, -8), Renk.ORMAN_KOYU, 3.0)
		return
	for i in 9:
		var q := p + Vector2(cos(i * 0.7) * 44.0, sin(i * 1.3) * 22.0)
		golge_daire(c, q, 20.0)
	for i in 9:
		var q := p + Vector2(cos(i * 0.7) * 44.0, sin(i * 1.3) * 22.0)
		c.draw_circle(q, 21.0, Renk.ORMAN_KOYU)
	for i in 9:
		var q := p + Vector2(cos(i * 0.7 + 0.4) * 36.0, sin(i * 1.3 + 0.4) * 16.0 - 8.0)
		c.draw_circle(q, 12.0, Renk.ORMAN)
	for i in 5:
		var a := zaman * 0.0 + i * 1.25
		c.draw_arc(p + Vector2(cos(a) * 26.0, sin(a) * 10.0 - 6.0), 14.0, a, a + 2.4, 8, Renk.YAPRAK_ACIK, 2.0)


static func sandik(c, p: Vector2, acik: bool, s: float = 1.0) -> void:
	var r := Rect2(p + Vector2(-16, -10) * s, Vector2(32, 20) * s)
	c.draw_rect(Rect2(r.position + Renk.GOLGE_OFSET * s, r.size), Renk.GOLGE)
	c.draw_rect(r, Renk.TAHTA)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 6 * s)), Renk.TAHTA.darkened(0.2))
	c.draw_rect(Rect2(p + Vector2(-2, -6) * s, Vector2(4, 6) * s), Renk.ALTIN)
	if acik:
		c.draw_rect(Rect2(p + Vector2(-16, -22) * s, Vector2(32, 9) * s), Renk.TAHTA.darkened(0.35))
		c.draw_rect(Rect2(p + Vector2(-12, -6) * s, Vector2(24, 4) * s), Renk.MUREKKEP)


# ---------------------------------------------------------------- hayvanlar

static func hayvan(c, h: Dictionary, zaman: float, gece: bool) -> void:
	if h["durum"] == "olu":
		return
	var p: Vector2 = h["p"]
	var yon: Vector2 = h["yon"]
	if yon.length() < 0.1:
		yon = Vector2.RIGHT
	if h["tur"] == "yengec":
		yengec(c, p, yon, zaman + h["id"], gece and h["durum"] in ["saldir", "isik"])
	else:
		domuz(c, p, yon, zaman, h["durum"], float(h["t"]))


static func yengec(c, p: Vector2, yon: Vector2, z: float, kizgin: bool) -> void:
	golge_daire(c, p, 11.0, 0.6)
	var renk := Color("e2603c")
	for i in 3:
		for k in [-1, 1]:
			var a := Vector2(k * 9, -3 + i * 4)
			c.draw_line(p + a * 0.5, p + a + Vector2(k * 4, sin(z * 12.0 + i) * 2.0), renk.darkened(0.3), 2.0)
	c.draw_colored_polygon(cokgen(p, 10.0, 10, 0, 0.0), renk)
	c.draw_circle(p + Vector2(-9, -9), 5.0, renk)
	c.draw_circle(p + Vector2(9, -9), 5.0, renk)
	var goz := Renk.TEHLIKE if kizgin else Renk.MUREKKEP
	c.draw_circle(p + Vector2(-3, -6), 2.0, goz)
	c.draw_circle(p + Vector2(3, -6), 2.0, goz)


static func domuz(c, p: Vector2, yon: Vector2, z: float, durum: String, t: float) -> void:
	var sag := yon.x >= 0.0
	var k := 1.0 if sag else -1.0
	var titre := Vector2.ZERO
	if durum == "hazirla":
		titre = Vector2(sin(z * 60.0) * 1.5, 0)
	var q := p + titre
	golge_daire(c, q, 22.0, 1.0)
	if durum == "kos":
		for i in 3:
			c.draw_line(q - yon * (28 + i * 8) + Vector2(0, -6 + i * 6), q - yon * (40 + i * 10) + Vector2(0, -6 + i * 6), Color(1, 1, 1, 0.5), 2.0)
	var govde := Color("6b4a3a")
	c.draw_colored_polygon(cokgen(q, 20.0, 12, 0, 0.0), govde)
	c.draw_set_transform(Vector2.ZERO)
	var bas := q + Vector2(k * 18, -4)
	c.draw_circle(bas, 11.0, govde.lightened(0.08))
	c.draw_circle(bas + Vector2(k * 9, 2), 5.0, Color("d49a8a"))
	c.draw_line(bas + Vector2(k * 7, 6), bas + Vector2(k * 13, 1), Renk.KAGIT, 2.5)
	c.draw_circle(bas + Vector2(k * 3, -4), 2.0, Renk.TEHLIKE if durum in ["hazirla", "kos"] else Renk.MUREKKEP)
	c.draw_colored_polygon(PackedVector2Array([q + Vector2(-6, -18), q + Vector2(6, -18), q + Vector2(0, -24)]), govde.darkened(0.3))
	if durum == "hazirla":
		# Uyarı: ünlem ve toz.
		c.draw_circle(q + Vector2(0, -44), 11.0, Renk.TEHLIKE)
		c.draw_rect(Rect2(q + Vector2(-2, -52), Vector2(4, 10)), Renk.KAGIT)
		c.draw_rect(Rect2(q + Vector2(-2, -40), Vector2(4, 3)), Renk.KAGIT)
		for i in 3:
			c.draw_circle(q + Vector2(-k * (18 + i * 7), 16 + sin(z * 20 + i) * 2), 4.0 - i, Color(0.85, 0.75, 0.6, 0.7))


# ---------------------------------------------------------------- yapılar

static func yapi(c, y: Dictionary, zaman: float) -> void:
	var p: Vector2 = y["p"]
	match y["tur"]:
		"ates":
			ates(c, p, float(y["yakit"]), zaman)
		"su_kabi":
			su_kabi(c, p, int(y["su"]))
		"barinak":
			barinak(c, p)
		"merdiven":
			merdiven(c, p)
		"isaret":
			isaret(c, p, float(y["yakit"]), zaman)


## İşaret ateşi: çatılmış kütük kule; yanınca alev ve göğe uzayan duman.
static func isaret(c, p: Vector2, yakit: float, z: float) -> void:
	golge_daire(c, p, 26.0, 1.0)
	for i in 4:
		var y := 8.0 - i * 9.0
		var w := 26.0 - i * 3.0
		c.draw_line(p + Vector2(-w, y), p + Vector2(w, y), Renk.GOVDE.darkened(0.15 * (i % 2)), 7.0)
		c.draw_circle(p + Vector2(-w, y), 3.8, Renk.TAHTA)
		c.draw_circle(p + Vector2(w, y), 3.8, Renk.TAHTA)
	if yakit <= 0.0:
		return
	var guc := clampf(yakit / Veri.ISARET_DOLU, 0.35, 1.0)
	c.draw_circle(p + Vector2(0, -20), 90.0 * guc, Color(1.0, 0.6, 0.25, 0.14))
	for i in 9:
		var t := fmod(z * 0.35 + i / 9.0, 1.0)
		c.draw_circle(p + Vector2(sin(z + i * 1.7) * 10.0 + t * 46.0, -50.0 - t * 190.0), 9.0 + t * 24.0, Color(0.93, 0.88, 0.84, 0.30 * (1.0 - t)))
	for i in 3:
		var h := (74.0 - i * 20.0) * guc * (1.0 + sin(z * 9.0 + i * 2.0) * 0.1)
		var w := (25.0 - i * 6.0) * (0.6 + 0.4 * guc)
		var renk: Color = [Renk.ATES, Renk.ALTIN, Color("fff1c1")][i]
		var o := p + Vector2(0, -22)
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-w, 0), o + Vector2(-w * 0.45, -h * 0.5), o + Vector2(sin(z * 7.0 + i) * 6.0, -h), o + Vector2(w * 0.5, -h * 0.45), o + Vector2(w, 0), o + Vector2(0, w * 0.4)]), renk)


## Gece açıktan geçen gemi: kâğıt gövde, ışıklı pencereler.
static func gemi(c, p: Vector2, z: float, gordu: float) -> void:
	var q := p + Vector2(0, sin(z * 1.4) * 3.0)
	c.draw_colored_polygon(PackedVector2Array([q + Vector2(-84, 14), q + Vector2(84, 14), q + Vector2(70, 26), q + Vector2(-70, 26)]), Color(Renk.KOPUK, 0.25))
	c.draw_colored_polygon(PackedVector2Array([q + Vector2(-78, -12), q + Vector2(82, -12), q + Vector2(64, 16), q + Vector2(-66, 16)]), Color("3b3350"))
	c.draw_rect(Rect2(q + Vector2(-78, -12), Vector2(160, 5)), Renk.TEHLIKE)
	c.draw_rect(Rect2(q + Vector2(-46, -34), Vector2(74, 22)), Renk.KAGIT)
	c.draw_rect(Rect2(q + Vector2(-8, -58), Vector2(18, 25)), Renk.TEHLIKE)
	c.draw_rect(Rect2(q + Vector2(-8, -58), Vector2(18, 6)), Renk.MUREKKEP)
	for k in 5:
		c.draw_circle(q + Vector2(-38 + k * 14, -23), 3.6, Renk.ALTIN)
	if gordu > 0.0:
		# İşareti fark ettikçe projektörü adaya döner.
		c.draw_circle(q + Vector2(66, -18), 7.0 + 5.0 * gordu, Color(1.0, 0.95, 0.7, 0.35 + 0.5 * gordu))


## Taş halka: işaret ateşinin yeri.
static func tas_halka(c, p: Vector2) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var q := p + Vector2(cos(a) * 40.0, sin(a) * 26.0)
		golge_daire(c, q, 6.0, 0.5)
		c.draw_circle(q, 6.5, Renk.KAGIT_KOYU if i % 2 else Renk.KAYA)


static var alev := "" # marketten: kamp ateşinin rengi
const ALEV := {"": [Renk.ATES, Renk.ALTIN, Color("fff1c1")], "alev_deniz": [Color("1fb5a8"), Color("6ff0d2"), Color("eafff6")]}


static func ates(c, p: Vector2, yakit: float, z: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var q := p + Vector2(cos(a) * 16.0, sin(a) * 10.0)
		golge_daire(c, q, 5.0, 0.4)
		c.draw_circle(q, 5.5, Renk.KAYA)
	c.draw_line(p + Vector2(-10, 4), p + Vector2(10, -2), Renk.GOVDE, 4.0)
	c.draw_line(p + Vector2(-9, -3), p + Vector2(10, 4), Renk.GOVDE.darkened(0.2), 4.0)
	if yakit <= 0.0:
		c.draw_circle(p, 6.0, Color("8a8580"))
		return
	var guc := clampf(yakit / Veri.ATES_YAKIT_GUN, 0.35, 1.0)
	c.draw_circle(p, 34.0 * guc, Color(1.0, 0.6, 0.25, 0.12) if alev == "" else Color(0.2, 0.95, 0.8, 0.16))
	for i in 3:
		var h := (22.0 - i * 6.0) * guc * (1.0 + sin(z * 9.0 + i * 2.0) * 0.12)
		var w := (9.0 - i * 2.2) * guc
		var renk: Color = ALEV[alev][i]
		var alev := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(sin(z * 7.0 + i) * 2.0, -h), p + Vector2(w, 0), p + Vector2(0, w * 0.5)])
		c.draw_colored_polygon(alev, renk)


static func su_kabi(c, p: Vector2, su: int) -> void:
	for k in [-1, 1]:
		c.draw_line(p + Vector2(k * 12, 10), p + Vector2(k * 8, -12), Renk.GOVDE, 3.0)
	golge_daire(c, p, 14.0, 0.5)
	c.draw_colored_polygon(cokgen(p + Vector2(0, -8), 15.0, 10, 0.0, 0.0), Renk.ORMAN)
	c.draw_colored_polygon(cokgen(p + Vector2(0, -9), 11.0, 10, 0.0, 0.0), Renk.ORMAN_KOYU)
	var oran := float(su) / Veri.SU_KABI_KAPASITE
	if oran > 0.0:
		c.draw_colored_polygon(cokgen(p + Vector2(0, -9), 10.0 * oran, 10, 0.0, 0.0), Renk.SU)


static func barinak(c, p: Vector2) -> void:
	var cati := PackedVector2Array([p + Vector2(-46, 18), p + Vector2(0, -36), p + Vector2(46, 18)])
	golge_poligon(c, cati, 1.6)
	c.draw_colored_polygon(cati, Renk.TAHTA.darkened(0.15))
	for i in 4:
		var y := -24.0 + i * 11.0
		var g := 46.0 * (y + 36.0) / 54.0
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-g, y), p + Vector2(g, y), p + Vector2(g * 0.9, y + 8), p + Vector2(-g * 0.9, y + 8)]),
			Renk.ORMAN if i % 2 == 0 else Renk.CIMEN.darkened(0.1))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 18), p + Vector2(0, -4), p + Vector2(12, 18)]), Renk.MUREKKEP.lightened(0.1))


static func merdiven(c, p: Vector2) -> void:
	for k in [-1, 1]:
		c.draw_line(p + Vector2(k * 10, -50), p + Vector2(k * 10, 30), Renk.TAHTA, 3.0)
	for i in 7:
		c.draw_line(p + Vector2(-10, -44 + i * 12), p + Vector2(10, -44 + i * 12), Renk.GOVDE, 3.0)


# ---------------------------------------------------------------- karakter

static func oyuncu(c, o: Dictionary, i: int, zaman: float, is_oran: float) -> void:
	var p: Vector2 = o["p"]
	var renk: Color = Renk.OYUNCU[i % 2]
	if o["baygin"]:
		golge_daire(c, p, 16.0)
		c.draw_colored_polygon(cokgen(p, 18.0, 12, 0.0, 0.0), renk.darkened(0.2))
		c.draw_circle(p + Vector2(-14, -2), 8.0, Renk.TEN)
		var oran := clampf(float(o["baygin_t"]) / Veri.BAYGIN_SN, 0.0, 1.0)
		c.draw_arc(p + Vector2(0, -34), 12.0, -PI / 2, -PI / 2 + TAU * oran, 24, Renk.TEHLIKE, 3.0)
		return
	var hiz: float = (o["hiz"] as Vector2).length()
	var adim := sin(zaman * 14.0) * minf(1.0, hiz / 120.0)
	var yon: Vector2 = o["yon"]
	var q := p + Vector2(0, -absf(adim) * 3.0)
	if o["hasar_t"] > 0.0 and int(zaman * 16.0) % 2 == 0:
		renk = Renk.KAGIT
	golge_daire(c, p + Vector2(0, 4), 13.0, 0.7)
	# Ayaklar
	c.draw_circle(q + Vector2(-5, 10 + adim * 3.0), 4.0, Renk.MUREKKEP.lightened(0.2))
	c.draw_circle(q + Vector2(5, 10 - adim * 3.0), 4.0, Renk.MUREKKEP.lightened(0.2))
	# Gövde ve baş
	c.draw_colored_polygon(cokgen(q + Vector2(0, -2), 12.0, 12, 0.0, 0.0), renk)
	c.draw_circle(q + Vector2(0, -16) + yon * 2.0, 8.5, Renk.TEN)
	# Marketten alınan başlık, yoksa hasır şapka ya da bandana.
	if o.get("sapka", "") != "":
		baslik(c, o["sapka"], q + Vector2(0, -20) + yon * 1.5, 1.0)
	elif i % 2 == 0:
		c.draw_colored_polygon(cokgen(q + Vector2(0, -20) + yon * 1.5, 12.0, 14, 0.0, 0.0, 0), Color("e7c06a"))
		c.draw_colored_polygon(cokgen(q + Vector2(0, -22) + yon * 1.5, 6.5, 10, 0.0, 0.0, 0), Color("d4a94e"))
	else:
		c.draw_colored_polygon(cokgen(q + Vector2(0, -21) + yon * 1.5, 8.5, 10, 0.0, 0.0, 0), Color("2f7d8c"))
	if o.get("papagan", false):
		papagan(c, q + Vector2(-11.0 if yon.x >= 0.0 else 11.0, -12.0 + sin(zaman * 5.0) * 0.8), 1.0 if yon.x >= 0.0 else -1.0)
	if o["mesale"]:
		var el := q + Vector2(yon.x * 12.0 + 8.0, -6)
		c.draw_line(el, el + Vector2(0, -16), Renk.GOVDE, 3.0)
		c.draw_circle(el + Vector2(0, -19), 5.0 + sin(zaman * 11.0) * 1.0, Renk.ATES)
		c.draw_circle(el + Vector2(0, -20), 2.5, Renk.ALTIN)
	if is_oran > 0.0:
		c.draw_arc(q + Vector2(0, -40), 11.0, 0, TAU, 24, Color(0, 0, 0, 0.35), 4.0)
		c.draw_arc(q + Vector2(0, -40), 11.0, -PI / 2, -PI / 2 + TAU * is_oran, 24, Renk.KAGIT, 4.0)


static func baslik(c, ad: String, p: Vector2, s: float) -> void:
	match ad:
		"sapka_bandana":
			c.draw_colored_polygon(cokgen(p + Vector2(0, -1) * s, 9.0 * s, 12, 0.0, 0.0, 0), Renk.TEHLIKE)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(7, 0) * s, p + Vector2(15, -4) * s, p + Vector2(14, 5) * s]), Renk.TEHLIKE.darkened(0.2))
			for k in 3:
				c.draw_circle(p + Vector2(-5 + k * 5, -2 - (k % 2) * 3) * s, 1.3 * s, Renk.KAGIT)
		"sapka_cicek":
			c.draw_colored_polygon(cokgen(p, 8.5 * s, 12, 0.0, 0.0, 0), Color("6b4430"))
			for k in 7:
				var q := p + Vector2(cos(k * TAU / 7.0) * 9.0, sin(k * TAU / 7.0) * 6.5) * s
				c.draw_circle(q, 3.4 * s, [Color("ff8fb0"), Renk.ALTIN, Renk.KAGIT][k % 3])
				c.draw_circle(q, 1.2 * s, Renk.ATES)
		"sapka_kaptan":
			c.draw_colored_polygon(cokgen(p + Vector2(0, 3) * s, 10.0 * s, 14, 0.0, 0.0, 0), Renk.MUREKKEP)
			c.draw_colored_polygon(cokgen(p + Vector2(0, -3) * s, 10.5 * s, 14, 0.0, 0.0, 0), Renk.KAGIT)
			c.draw_rect(Rect2(p + Vector2(-9, 2) * s, Vector2(18, 3) * s), Renk.ALTIN)
			c.draw_circle(p + Vector2(0, -2) * s, 2.4 * s, Renk.ALTIN)
		"sapka_korsan":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 3) * s, p + Vector2(-12, -5) * s, p + Vector2(-5, -9) * s, p + Vector2(0, -11) * s, p + Vector2(5, -9) * s, p + Vector2(12, -5) * s, p + Vector2(16, 3) * s, p + Vector2(0, 6) * s]), Color("2a1c38"))
			c.draw_polyline(PackedVector2Array([p + Vector2(-16, 3) * s, p + Vector2(-12, -5) * s, p + Vector2(-5, -9) * s, p + Vector2(0, -11) * s, p + Vector2(5, -9) * s, p + Vector2(12, -5) * s, p + Vector2(16, 3) * s]), Renk.ALTIN, 1.8 * s)
			c.draw_line(p + Vector2(-4.5, 2.5) * s, p + Vector2(4.5, -0.5) * s, Renk.KAGIT, 1.5 * s)
			c.draw_line(p + Vector2(4.5, 2.5) * s, p + Vector2(-4.5, -0.5) * s, Renk.KAGIT, 1.5 * s)
			c.draw_circle(p + Vector2(0, -3.4) * s, 3.0 * s, Renk.KAGIT)
			for k: float in [-1.0, 1.0]:
				c.draw_circle(p + Vector2(k * 1.1, -3.6) * s, 0.75 * s, Color("2a1c38"))


static func papagan(c, p: Vector2, yon: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-2 * yon, 3), p + Vector2(-7 * yon, 11), p + Vector2(1 * yon, 5)]), Renk.DENIZ)
	c.draw_colored_polygon(cokgen(p + Vector2(0, 1), 5.0, 10, 0.0, 0.0, 0), Renk.TEHLIKE)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4 * yon, -1), p + Vector2(1 * yon, 0), p + Vector2(-3 * yon, 6)]), Renk.ALTIN)
	c.draw_circle(p + Vector2(1.5 * yon, -5), 3.6, Renk.TEHLIKE)
	c.draw_circle(p + Vector2(2.4 * yon, -5.5), 1.0, Renk.KAGIT)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(4.5 * yon, -6.5), p + Vector2(8 * yon, -4), p + Vector2(4.5 * yon, -3.5)]), Renk.ALTIN)


## Kumdaki deniz kabuğu: yelpaze, üç renk.
static func kabuk(c, p: Vector2, tur: int, s: float = 1.0) -> void:
	var renk: Color = [Color("ff9e8a"), Renk.KAGIT, Color("c79be0")][tur % 3]
	c.draw_circle(p + Vector2(2, 4) * s, 9.0 * s, Renk.GOLGE)
	var yel := PackedVector2Array([p + Vector2(0, 8) * s])
	for k in 9:
		var a := -PI + k * PI / 8.0
		yel.append(p + Vector2(cos(a) * 10.5, sin(a) * 9.5 + (0.0 if k % 2 else 1.4)) * s)
	c.draw_colored_polygon(yel, renk)
	for k in 4:
		var a := -PI * 0.86 + k * PI * 0.24
		c.draw_line(p + Vector2(0, 7) * s, p + Vector2(cos(a) * 8.6, sin(a) * 7.8) * s, renk.darkened(0.28), 1.3 * s)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 6) * s, p + Vector2(4, 6) * s, p + Vector2(2, 10) * s, p + Vector2(-2, 10) * s]), renk.darkened(0.15))


# ---------------------------------------------------------------- arayüz simgeleri

## Market kartındaki resim (ölçü: 15 birim yarıçap).
static func urun(ct: Control, id: String, r: Rect2) -> void:
	var c := preload("kayit.gd").new()
	var p := r.get_center()
	var s := r.size.x / 30.0
	match id:
		"kumanya":
			c.draw_rect(Rect2(p + Vector2(-11, -5) * s, Vector2(13, 16) * s), Renk.TAHTA)
			c.draw_rect(Rect2(p + Vector2(-11, -5) * s, Vector2(13, 4) * s), Renk.GOVDE)
			c.draw_colored_polygon(cokgen(p + Vector2(7, 5) * s, 6.5 * s, 12, 0.0, 0.0), Renk.SU)
			c.draw_rect(Rect2(p + Vector2(5, -6) * s, Vector2(4, 6) * s), Renk.SU.darkened(0.3))
		"odun":
			for k in 3:
				c.draw_line(p + Vector2(-12, 7 - k * 6) * s, p + Vector2(12, 4 - k * 6) * s, Renk.GOVDE.lightened(k * 0.09), 5.0 * s)
			c.draw_line(p + Vector2(-2, -11) * s, p + Vector2(1, 11) * s, Renk.KAGIT, 2.5 * s)
		"halat":
			esya_simge(c, "ip", p, s * 1.25)
		"zift":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -5) * s, p + Vector2(10, -5) * s, p + Vector2(8, 12) * s, p + Vector2(-8, 12) * s]), Renk.TAHTA)
			c.draw_colored_polygon(cokgen(p + Vector2(0, -5) * s, 9.0 * s, 12, 0.0, 0.0), Color("4b3d5e"))
			c.draw_line(p + Vector2(2, -4) * s, p + Vector2(7, -12) * s, Renk.GOVDE.lightened(0.2), 3.0 * s)
			c.draw_circle(p + Vector2(7, -12) * s, 3.2 * s, Renk.ATES)
		"takim":
			alet_simge(c, "balta", p + Vector2(-4, 0) * s, s)
			alet_simge(c, "bicak", p + Vector2(7, 3) * s, s * 0.8)
		"merhem":
			c.draw_rect(Rect2(p + Vector2(-9, -4) * s, Vector2(18, 15) * s), Color("e9ddf2"))
			c.draw_rect(Rect2(p + Vector2(-10, -9) * s, Vector2(20, 5) * s), Renk.TAHTA)
			c.draw_rect(Rect2(p + Vector2(-1.8, -1) * s, Vector2(3.6, 9) * s), Renk.TEHLIKE)
			c.draw_rect(Rect2(p + Vector2(-4.5, 1.7) * s, Vector2(9, 3.6) * s), Renk.TEHLIKE)
		"matara":
			c.draw_colored_polygon(cokgen(p + Vector2(0, 2) * s, 10.5 * s, 16, 0.0, 0.0), Color("c9794a"))
			c.draw_colored_polygon(cokgen(p + Vector2(0, 2) * s, 6.5 * s, 14, 0.0, 0.0), Color("e09a68"))
			c.draw_rect(Rect2(p + Vector2(-3, -13) * s, Vector2(6, 6) * s), Renk.GOVDE)
		"sepet":
			c.draw_arc(p + Vector2(0, -1) * s, 10.0 * s, -PI, 0, 16, Renk.GOVDE, 2.5 * s)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -2) * s, p + Vector2(12, -2) * s, p + Vector2(9, 12) * s, p + Vector2(-9, 12) * s]), Renk.TAHTA)
			for k in 3:
				c.draw_line(p + Vector2(-10.5 + k * 0.6, 1.5 + k * 3.6) * s, p + Vector2(10.5 - k * 0.6, 1.5 + k * 3.6) * s, Renk.GOVDE, 1.4 * s)
		"eldiven":
			c.draw_rect(Rect2(p + Vector2(-7, -3) * s, Vector2(13, 11) * s), Renk.ALTIN)
			for k in 4:
				c.draw_line(p + Vector2(-5.5 + k * 3.4, -3) * s, p + Vector2(-5.5 + k * 3.4, -10 + absf(k - 1.5)) * s, Renk.ALTIN, 3.0 * s)
			c.draw_line(p + Vector2(6, 3) * s, p + Vector2(11, -2) * s, Renk.ALTIN, 3.4 * s)
			c.draw_rect(Rect2(p + Vector2(-8, 8) * s, Vector2(15, 4) * s), Renk.TEHLIKE)
		"ag":
			for k in 5:
				c.draw_line(p + Vector2(-12, -12 + k * 6) * s, p + Vector2(12, -12 + k * 6) * s, Renk.KAGIT_KOYU, 1.2 * s)
				c.draw_line(p + Vector2(-12 + k * 6, -12) * s, p + Vector2(-12 + k * 6, 12) * s, Renk.KAGIT_KOYU, 1.2 * s)
			esya_simge(c, "balik", p, s * 1.1)
		"ocak":
			for k in 7:
				var a := k * TAU / 7.0
				c.draw_circle(p + Vector2(cos(a) * 10.0, 5 + sin(a) * 6.0) * s, 3.6 * s, Renk.KAYA)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 6) * s, p + Vector2(-4, -4) * s, p + Vector2(0, -13) * s, p + Vector2(5, -3) * s, p + Vector2(6, 6) * s]), Renk.ATES)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 6) * s, p + Vector2(0, -4) * s, p + Vector2(3, 6) * s]), Renk.ALTIN)
		"pelerin":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -11) * s, p + Vector2(4, -11) * s, p + Vector2(12, 12) * s, p + Vector2(4, 9) * s, p + Vector2(-4, 12) * s, p + Vector2(-12, 9) * s]), Renk.KAGIT)
			c.draw_line(p + Vector2(-1, -9) * s, p + Vector2(-4, 10) * s, Renk.KAGIT_KOYU.darkened(0.15), 1.5 * s)
			c.draw_line(p + Vector2(2, -9) * s, p + Vector2(5, 8) * s, Renk.KAGIT_KOYU.darkened(0.15), 1.5 * s)
			c.draw_circle(p + Vector2(0, -10) * s, 2.6 * s, Renk.ALTIN)
		"ayna":
			c.draw_colored_polygon(cokgen(p + Vector2(-1, -2) * s, 9.5 * s, 16, 0.0, 0.0), Renk.ALTIN)
			c.draw_colored_polygon(cokgen(p + Vector2(-1, -2) * s, 7.0 * s, 16, 0.0, 0.0), Color("cfeaf5"))
			c.draw_line(p + Vector2(-4, 1) * s, p + Vector2(2, -6) * s, Color.WHITE, 2.0 * s)
			c.draw_line(p + Vector2(-1, 7) * s, p + Vector2(-1, 13) * s, Renk.GOVDE.lightened(0.15), 3.5 * s)
			for k in 3:
				c.draw_line(p + Vector2(9, -7 + k * 4) * s, p + Vector2(14, -10 + k * 5) * s, Renk.ALTIN, 1.6 * s)
		"kizak":
			esya_simge(c, "kutuk", p + Vector2(0, 0) * s, s * 0.9)
			esya_simge(c, "kutuk", p + Vector2(-2, -7) * s, s * 0.75)
			c.draw_line(p + Vector2(-13, 9) * s, p + Vector2(9, 9) * s, Renk.ALTIN, 2.6 * s)
			c.draw_line(p + Vector2(9, 9) * s, p + Vector2(14, 3) * s, Renk.ALTIN, 2.6 * s)
		"papagan":
			var k := preload("kayit.gd").new()
			k.draw_set_transform(p + Vector2(0, -1) * s, 0.0, Vector2.ONE * s * 1.7)
			papagan(k, Vector2.ZERO, 1.0)
			k.bas(ct)
			return
		"alev_deniz":
			for k in 7:
				var a := k * TAU / 7.0
				c.draw_circle(p + Vector2(cos(a) * 10.0, 7 + sin(a) * 5.0) * s, 3.2 * s, Renk.KAYA)
			for k in 3:
				var b := 1.0 - k * 0.28
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(-7 * b, 7) * s, p + Vector2(-5 * b, 7 - 10 * b) * s, p + Vector2(0, 7 - 21 * b) * s, p + Vector2(6 * b, 7 - 9 * b) * s, p + Vector2(7 * b, 7) * s]), ALEV[id][k])
		"sapka_bandana", "sapka_cicek", "sapka_kaptan", "sapka_korsan":
			c.draw_circle(p + Vector2(0, 5) * s, 9.0 * s, Renk.TEN)
			baslik(c, id, p + Vector2(0, -1) * s, s * 1.15)
	c.bas(ct)


static func esya_simge(c, e: String, p: Vector2, s: float) -> void:
	match e:
		"dal":
			dal(c, p, 2, s)
		"tas":
			tas(c, p, 3, s)
		"yaprak":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, 6) * s, p + Vector2(0, -10) * s, p + Vector2(10, 6) * s, p + Vector2(0, 2) * s]), Renk.ORMAN)
			c.draw_line(p + Vector2(0, 6) * s, p + Vector2(0, -6) * s, Renk.ORMAN_KOYU, 1.5 * s)
		"lif":
			for k in 3:
				c.draw_arc(p + Vector2(-4 + k * 4, 0) * s, 8.0 * s, PI * 0.6, PI * 1.6, 8, Renk.CIMEN.darkened(0.2), 2.0 * s)
		"ip":
			c.draw_arc(p, 9.0 * s, 0, TAU, 16, Renk.TAHTA, 3.0 * s)
			c.draw_arc(p, 5.0 * s, 0, TAU, 12, Renk.TAHTA.darkened(0.2), 3.0 * s)
		"kutuk":
			c.draw_rect(Rect2(p + Vector2(-12, -5) * s, Vector2(24, 10) * s), Renk.GOVDE)
			c.draw_circle(p + Vector2(12, 0) * s, 5.0 * s, Renk.TAHTA)
		"cakmak":
			cakmak(c, p, 1, s)
		"bez":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 9) * s, p + Vector2(-9, -10) * s, p + Vector2(10, 9) * s]), Renk.KAGIT)
			c.draw_line(p + Vector2(-9, 10) * s, p + Vector2(-9, -11) * s, Renk.GOVDE, 2.0 * s)
		"pusula":
			c.draw_circle(p, 10.0 * s, Renk.ALTIN)
			c.draw_circle(p, 7.5 * s, Renk.KAGIT)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7) * s, p + Vector2(2.5, 0) * s, p + Vector2(-2.5, 0) * s]), Renk.TEHLIKE)
		"hindistan":
			c.draw_circle(p, 9.0 * s, Renk.GOVDE.darkened(0.2))
			c.draw_circle(p + Vector2(-2, -2) * s, 3.0 * s, Renk.GOVDE.lightened(0.15))
		"meyve":
			c.draw_circle(p + Vector2(-4, 2) * s, 5.0 * s, Color("c8326b"))
			c.draw_circle(p + Vector2(4, 1) * s, 5.0 * s, Color("a82a5e"))
		"yumurta":
			c.draw_colored_polygon(cokgen(p, 8.0 * s, 10, 0.0, 0.0), Renk.KAGIT)
		"yengec":
			yengec(c, p, Vector2.RIGHT, 0.0, false)
		"balik", "balik_p":
			var renk := Color("7fb3c9") if e == "balik" else Color("d98a4a")
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, 0) * s, p + Vector2(0, -6) * s, p + Vector2(8, 0) * s, p + Vector2(0, 6) * s]), renk)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(8, 0) * s, p + Vector2(13, -5) * s, p + Vector2(13, 5) * s]), renk)
		"et", "et_p", "yengec_p":
			var renk2 := Color("d9707a") if e == "et" else Color("b8643c")
			c.draw_circle(p + Vector2(-2, 0) * s, 8.0 * s, renk2)
			c.draw_line(p + Vector2(4, 3) * s, p + Vector2(11, 8) * s, Renk.KAGIT, 3.0 * s)
		"erzak":
			c.draw_circle(p + Vector2(0, 3) * s, 9.0 * s, Renk.KAGIT_KOYU)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -5) * s, p + Vector2(0, -12) * s, p + Vector2(5, -5) * s]), Renk.KAGIT_KOYU)
			c.draw_line(p + Vector2(-5, -4) * s, p + Vector2(5, -4) * s, Renk.GOVDE, 2.0 * s)
		"mesale":
			c.draw_line(p + Vector2(0, 10) * s, p + Vector2(0, -4) * s, Renk.GOVDE, 3.0 * s)
			c.draw_circle(p + Vector2(0, -7) * s, 5.0 * s, Renk.ATES)
		_:
			c.draw_circle(p, 6.0 * s, Renk.YAZI_SOLUK)


static func alet_simge(c, a: String, p: Vector2, s: float) -> void:
	match a:
		"bicak":
			c.draw_line(p + Vector2(-8, 8) * s, p + Vector2(-2, 2) * s, Renk.GOVDE, 4.0 * s)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 3) * s, p + Vector2(9, -9) * s, p + Vector2(1, 5) * s]), Color("7f93b8"))
		"balta":
			c.draw_line(p + Vector2(-8, 10) * s, p + Vector2(4, -8) * s, Renk.GOVDE, 3.5 * s)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -12) * s, p + Vector2(11, -6) * s, p + Vector2(4, 0) * s]), Renk.KAYA)
		"mizrak":
			c.draw_line(p + Vector2(-10, 10) * s, p + Vector2(7, -7) * s, Renk.GOVDE, 3.0 * s)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(5, -5) * s, p + Vector2(12, -12) * s, p + Vector2(9, -3) * s]), Color("3d4a63"))
		"olta":
			c.draw_line(p + Vector2(-9, 10) * s, p + Vector2(8, -10) * s, Renk.GOVDE, 2.5 * s)
			c.draw_line(p + Vector2(8, -10) * s, p + Vector2(10, 6) * s, Renk.KAGIT, 1.0 * s)
		_:
			esya_simge(c, a, p, s)
