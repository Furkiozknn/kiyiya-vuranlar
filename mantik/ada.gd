class_name Ada
## Adanın biçimi ve bölgeleri. Ana hatlar sabit; kıyı çizgisi ve kaynak dağılımı tohuma göre değişir.
## Bölgeler: kumsal (güney ve kıyı şeridi), orman (orta), tepe (kuzeydoğu). Kumsal ile orman arasında
## sık bitki şeridi (tek geçit: sık sarmaşık), orman ile tepe arasında uçurum (tek geçit: ip merdiven).

const BOYUT := Vector2(3600, 2600)
const MERKEZ := Vector2(1800, 1300)

var tohum := 0
var tur := "palmiye" # Veri.ADALAR
var yon := 1.0 # -1: ada aynalanmış, tepe kuzeybatıda
var tepe_merkez := Vector2(3300, 100) # uçurum yayının merkezi
var kiyi := PackedVector2Array() # ada çokgeni (kum dahil)
var ic := PackedVector2Array() # kum şeridinin içi
var orman_cizgi := PackedVector2Array() # kumsal/orman sınırı (denizden denize)
var ucurum_cizgi := PackedVector2Array() # orman/tepe sınırı (denizden denize)
var orman_kapi := Vector2.ZERO
var ucurum_kapi := Vector2.ZERO
var baslangic := Vector2.ZERO
var sal_yeri := Vector2.ZERO
var tepe_sandik := Vector2.ZERO
var dere: Array = [] # dere noktaları (orman içinde)
var rng := RandomNumberGenerator.new()
## Kıyıya işaretli uzaklık ızgarası (karada artı, denizde eksi), hızlı sorgu için.
const HUCRE := 20.0
var _mesafe := PackedFloat32Array()
var _iz_w := 0
var _iz_h := 0
var _orman_kutu := Rect2()
var _ucurum_kutu := Rect2()


func kur(t: int, ada_turu: String = "palmiye") -> void:
	tohum = t
	tur = ada_turu if Veri.ADALAR.has(ada_turu) else "palmiye"
	yon = 1.0
	tepe_merkez = Vector2(3300, 100)
	rng.seed = t * 7919 + 13
	_orman_kutu = Rect2()
	_ucurum_kutu = Rect2()
	var bicim: Array = Veri.ADALAR[tur]["bicim"]
	kiyi = _kiyi_uret(bicim[0], bicim[1], bicim[2])
	ic = _kiyi_kucult(kiyi, 120.0)
	# Kumsal/orman sınırı: güneyde dalgalı bir çizgi.
	orman_cizgi = PackedVector2Array()
	var faz := rng.randf() * TAU
	for i in 25:
		var x := lerpf(-100.0, BOYUT.x + 100.0, i / 24.0)
		var y := 1640.0 + sin(x * 0.004 + faz) * 60.0 + sin(x * 0.011) * 22.0
		orman_cizgi.append(Vector2(x, y))
	# Orman/tepe sınırı: kuzeydoğuda yay biçimli uçurum.
	ucurum_cizgi = PackedVector2Array()
	for i in 21:
		var a := lerpf(PI * 1.05, PI * 0.45, i / 20.0)
		var p := Vector2(3300, 100) + Vector2(cos(a) * 1300.0, sin(a) * 900.0)
		if i > 0 and i < 20:
			p += Vector2(sin(i * 1.7 + faz) * 22.0, cos(i * 1.3) * 18.0)
		ucurum_cizgi.append(p)
	orman_kapi = _cizgi_uzerinde(orman_cizgi, 1500.0 + rng.randf_range(-160, 160))
	ucurum_kapi = _cizgi_uzerinde_t(ucurum_cizgi, 0.42 + rng.randf_range(-0.06, 0.06))
	baslangic = Vector2(1800 + rng.randf_range(-120, 120), 2150)
	baslangic = _karaya_cek(baslangic)
	sal_yeri = _kiyiya_yakin(Vector2(2500, 2500))
	tepe_sandik = _karaya_cek(Vector2(3050, 560))
	# Dere: ormanın batısından kıyıya inen kıvrımlı çizgi.
	dere = []
	var d0 := Vector2(1050 + rng.randf_range(-80, 80), 820)
	for i in 9:
		dere.append(d0 + Vector2(sin(i * 0.9 + faz) * 70.0 + i * 25.0, i * 90.0))
	if Veri.ADALAR[tur]["ayna"]:
		_aynala()
	_mesafe_izgarasi()
	_orman_kutu = _kutu(orman_cizgi)
	_ucurum_kutu = _kutu(ucurum_cizgi)


func _kutu(c: PackedVector2Array) -> Rect2:
	var k := Rect2(c[0], Vector2.ZERO)
	for p in c:
		k = k.expand(p)
	return k.grow(1.0)


## Bütün adayı doğu-batı ekseninde çevirir (çizgiler soldan sağa sıralı kalır).
func _aynala() -> void:
	yon = -1.0
	var cevir := func(p: Vector2) -> Vector2: return Vector2(BOYUT.x - p.x, p.y)
	for ad: String in ["kiyi", "ic", "orman_cizgi", "ucurum_cizgi"]:
		var yeni := PackedVector2Array()
		for p: Vector2 in get(ad):
			yeni.append(cevir.call(p))
		yeni.reverse()
		set(ad, yeni)
	for ad: String in ["orman_kapi", "ucurum_kapi", "baslangic", "sal_yeri", "tepe_sandik", "tepe_merkez"]:
		set(ad, cevir.call(get(ad)))
	dere = dere.map(cevir)


## Tepe yayını kapatan, haritanın dışındaki köşe.
func tepe_kose(pay: float) -> Vector2:
	return Vector2(BOYUT.x + pay, -pay) if yon > 0.0 else Vector2(-pay, -pay)


func _mesafe_izgarasi() -> void:
	# Önce kaba ızgara (80 px), sonra yalnız kıyıya yakın hücrelerde tam hesap.
	var kh := 80.0
	var kw := int(BOYUT.x / kh) + 2
	var kk := int(BOYUT.y / kh) + 2
	var kaba := PackedFloat32Array()
	kaba.resize(kw * kk)
	for y in kk:
		for x in kw:
			var p := Vector2(x * kh, y * kh)
			var d := _kiyi_uzaklik_tam(p)
			kaba[y * kw + x] = d if Geometry2D.is_point_in_polygon(p, kiyi) else -d
	_iz_w = int(BOYUT.x / HUCRE) + 1
	_iz_h = int(BOYUT.y / HUCRE) + 1
	_mesafe = PackedFloat32Array()
	_mesafe.resize(_iz_w * _iz_h)
	for y in _iz_h:
		for x in _iz_w:
			var p := Vector2(x * HUCRE, y * HUCRE)
			var fx := p.x / kh
			var fy := p.y / kh
			var ix := mini(int(fx), kw - 2)
			var iy := mini(int(fy), kk - 2)
			var a := lerpf(kaba[iy * kw + ix], kaba[iy * kw + ix + 1], fx - ix)
			var b := lerpf(kaba[(iy + 1) * kw + ix], kaba[(iy + 1) * kw + ix + 1], fx - ix)
			var k := lerpf(a, b, fy - iy)
			if absf(k) > 150.0:
				_mesafe[y * _iz_w + x] = k
			else:
				var d := _kiyi_uzaklik_tam(p)
				_mesafe[y * _iz_w + x] = d if Geometry2D.is_point_in_polygon(p, kiyi) else -d


## Gürültülü elips kıyı.
func _kiyi_uret(rx: float, ry: float, puruz: float) -> PackedVector2Array:
	var k := PackedVector2Array()
	var f1 := rng.randf() * TAU
	var f2 := rng.randf() * TAU
	var n := 96
	for i in n:
		var a := TAU * i / n
		var s := 1.0 + sin(a * 3.0 + f1) * puruz + sin(a * 7.0 + f2) * puruz * 0.5 + sin(a * 13.0) * puruz * 0.25
		k.append(MERKEZ + Vector2(cos(a) * rx, sin(a) * ry) * s)
	return k


func _kiyi_kucult(k: PackedVector2Array, d: float) -> PackedVector2Array:
	var sonuc := Geometry2D.offset_polygon(k, -d, Geometry2D.JOIN_ROUND)
	return sonuc[0] if not sonuc.is_empty() else k


func _cizgi_uzerinde(c: PackedVector2Array, x: float) -> Vector2:
	for i in c.size() - 1:
		if c[i].x <= x and c[i + 1].x >= x:
			var t := (x - c[i].x) / maxf(1.0, c[i + 1].x - c[i].x)
			return c[i].lerp(c[i + 1], t)
	return c[0]


func _cizgi_uzerinde_t(c: PackedVector2Array, t: float) -> Vector2:
	var f := t * (c.size() - 1)
	var i := clampi(int(f), 0, c.size() - 2)
	return c[i].lerp(c[i + 1], f - i)


func karada(p: Vector2, pay: float = 0.0) -> bool:
	return isaretli_mesafe(p) >= maxf(pay, 0.001)


## Çift doğrusal örneklenmiş işaretli kıyı uzaklığı.
func isaretli_mesafe(p: Vector2) -> float:
	if _mesafe.is_empty():
		return _kiyi_uzaklik_tam(p) * (1.0 if Geometry2D.is_point_in_polygon(p, kiyi) else -1.0)
	var fx := clampf(p.x / HUCRE, 0.0, _iz_w - 1.001)
	var fy := clampf(p.y / HUCRE, 0.0, _iz_h - 1.001)
	var x := int(fx)
	var y := int(fy)
	var tx := fx - x
	var ty := fy - y
	var a := lerpf(_mesafe[y * _iz_w + x], _mesafe[y * _iz_w + x + 1], tx)
	var b := lerpf(_mesafe[(y + 1) * _iz_w + x], _mesafe[(y + 1) * _iz_w + x + 1], tx)
	return lerpf(a, b, ty)


func kiyi_uzaklik(p: Vector2) -> float:
	return absf(isaretli_mesafe(p))


func _kiyi_uzaklik_tam(p: Vector2) -> float:
	var en := INF
	for i in kiyi.size():
		var a := kiyi[i]
		var b := kiyi[(i + 1) % kiyi.size()]
		en = minf(en, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return en


func _karaya_cek(p: Vector2) -> Vector2:
	var q := p
	for i in 60:
		if karada(q, 70.0):
			return q
		q = q.lerp(MERKEZ, 0.05)
	return q


func _kiyiya_yakin(p: Vector2) -> Vector2:
	var q := p
	for i in 80:
		if karada(q, 40.0):
			return q
		q = q.lerp(MERKEZ, 0.03)
	return q


## Bölge: "kumsal", "orman", "tepe".
func bolge(p: Vector2) -> String:
	if _cizgi_alti(orman_cizgi, p):
		return "kumsal"
	if _yay_ici(p):
		return "tepe"
	return "orman" # kuzey kıyı şeridi de ormandan geçilerek varılır


func _cizgi_alti(c: PackedVector2Array, p: Vector2) -> bool:
	return p.y > _cizgi_uzerinde(c, p.x).y


## Uçurum yayının içinde (kuzeydoğu) mi?
func _yay_ici(p: Vector2) -> bool:
	var poligon := PackedVector2Array(ucurum_cizgi)
	poligon.append(tepe_kose(200.0))
	return Geometry2D.is_point_in_polygon(p, poligon)


## Bir hareketin sınır çizgisini (kapı dışında) kesip kesmediği.
func sinir_keser(a: Vector2, b: Vector2, orman_acik: bool, ucurum_acik: bool) -> bool:
	if _kesisir(orman_cizgi, _orman_kutu, a, b, orman_kapi, 70.0 if orman_acik else -1.0):
		return true
	if _kesisir(ucurum_cizgi, _ucurum_kutu, a, b, ucurum_kapi, 46.0 if ucurum_acik else -1.0):
		return true
	return false


func _kesisir(c: PackedVector2Array, kutu: Rect2, a: Vector2, b: Vector2, kapi: Vector2, kapi_r: float) -> bool:
	# Adım, çizginin kutusunun dışındaysa kesişemez.
	if kutu.has_area() and not kutu.intersects(Rect2(a, b - a).abs().grow(1.0)):
		return false
	for i in c.size() - 1:
		var k: Variant = Geometry2D.segment_intersects_segment(a, b, c[i], c[i + 1])
		if k != null:
			if kapi_r > 0.0 and (k as Vector2).distance_to(kapi) < kapi_r:
				continue
			return true
	return false


## Rastgele bir noktayı istenen bölgede ve karada seçer.
func rastgele_nokta(bolge_adi: String, kiyi_pay: float = 60.0, deneme: int = 200) -> Vector2:
	for i in deneme:
		var p := Vector2(rng.randf_range(0, BOYUT.x), rng.randf_range(0, BOYUT.y))
		if karada(p, kiyi_pay) and bolge(p) == bolge_adi:
			if _sinira_uzak(p, 50.0):
				return p
	return baslangic


func _sinira_uzak(p: Vector2, d: float) -> bool:
	for c: PackedVector2Array in [orman_cizgi, ucurum_cizgi]:
		for i in c.size() - 1:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, c[i], c[i + 1])) < d:
				return false
	return true


## Kıyı şeridinde (sığ suya yakın) mi? Olta ve balık için.
func kiyi_seridinde(p: Vector2) -> bool:
	return karada(p) and kiyi_uzaklik(p) < 55.0
