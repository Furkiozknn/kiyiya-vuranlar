extends RefCounted
## Durgun nesneler (ağaç, taş, çalı...) yatay bantlar hâlinde hazır ağlarda durur: bant başına tek çizim.
## Bir nesne değişince (toplandı, yeniden bitti) yalnız onun bandı yenilenir. Oyuncu ya da hayvan bir nesnenin
## arkasındaysa o bant o karede tek tek, y sırasıyla çizilir: arkasında kalan arkada görünür.

const Kayit := preload("kayit.gd")
const BANT := 56.0
const TUR := ["dal", "tas", "palmiye", "cali", "sarmasik", "meyve_cali", "agac", "cakmak", "yuva", "sik_sarmasik", "sandik", "kaya", "kayalik"]
const KALAN := ["agac", "palmiye", "cali", "meyve_cali", "yuva"]      # toplanınca da görünür
const YASSI := ["dal", "tas", "sarmasik", "cakmak", "yuva"]      # yere yapışık: önünde durulmaz
const SALIN := {"palmiye": 1.3, "agac": 0.9}      # Cizim'deki salınma hızı
var dunya
var _bant: Array = []            # bant -> nesne sıraları (y sıralı)
var _ag: Array = []              # bant -> ArrayMesh ya da null
var _kod := PackedInt32Array()
var _tek := {}                   # nesne -> ArrayMesh
var _parca := {}                 # [nesne, kod] -> [köşe, salınım, renk]
var _say := 0
var _hazir := 0
var _sira := 0


func kur(d) -> void:
	dunya = d
	_parca = {}
	_dizil()


func _dizil() -> void:
	_bant = []
	_ag = []
	_tek = {}
	_hazir = 0
	for i in int(Ada.BOYUT.y / BANT) + 2:
		_bant.append([])
		_ag.append(null)
	_kod.resize(dunya.nesneler.size())
	for i in dunya.nesneler.size():
		var n: Dictionary = dunya.nesneler[i]
		_kod[i] = _koda(n)
		if n["tur"] in TUR:
			_bant[bant(n["p"].y)].append(i)
	for b: Array in _bant:
		b.sort_custom(func(x: int, y: int) -> bool: return dunya.nesneler[x]["p"].y < dunya.nesneler[y]["p"].y)


func bant(y: float) -> int:
	return clampi(int(y / BANT), 0, _bant.size() - 1)


func _koda(n: Dictionary) -> int:
	return int(n["var"]) | int(n["dolu"]) << 1 | int(n.get("acik", false)) << 2


func _bak(i: int) -> void:
	var n: Dictionary = dunya.nesneler[i]
	var k := _koda(n)
	if k != _kod[i]:
		_kod[i] = k
		_tek.erase(i)
		_ag[bant(n["p"].y)] = null


## Her karede: oyuncuların çevresi hemen, geri kalan nesneler sırayla denetlenir; bekleyen bir bant hazırlanır.
func guncelle() -> void:
	var adet: int = dunya.nesneler.size()
	if adet != _kod.size():
		_dizil()
	_sira += 1
	var o: Dictionary = dunya.oyuncular[_sira % dunya.oyuncular.size()]
	if _sira % 4 < 2:
		for i: int in dunya.yakin_nesneler(o["p"]):
			_bak(i)
	for k in mini(5, adet):
		_say = (_say + 1) % adet
		_bak(_say)
	if _hazir < _bant.size():
		if _ag[_hazir] == null:
			_bant_kur(_hazir)
		_hazir += 1


func _gorunur(i: int) -> bool:
	return _kod[i] & 1 or (dunya.nesneler[i]["tur"] in KALAN and dunya.nesneler[i]["tur"] != "cali")


func _ucgen(i: int) -> Array:
	var ad := Vector2i(i, _kod[i])
	if _parca.has(ad):
		return _parca[ad]
	var n: Dictionary = dunya.nesneler[i]
	var k := Kayit.new()
	var u := PackedVector2Array()
	if SALIN.has(n["tur"]):
		var h: float = SALIN[n["tur"]]
		Cizim.nesne(k, n, -int(n["id"]) / h)                         # salınımın ortası
		var uc := Kayit.new()
		Cizim.nesne(uc, n, (PI * 0.5 - int(n["id"])) / h)            # salınımın ucu
		u.resize(k.v.size())
		if uc.v.size() == k.v.size():
			for j in u.size():
				var f := uc.v[j] - k.v[j]
				u[j] = f if f.length() < 5.0 else Vector2.ZERO
	else:
		Cizim.nesne(k, n, 0.0)
		u.resize(k.v.size())
	_parca[ad] = [k.v, u, k.r]
	return _parca[ad]


func _agla(liste: Array) -> ArrayMesh:
	var v := PackedVector2Array()
	var u := PackedVector2Array()
	var r := PackedColorArray()
	for i: int in liste:
		if _gorunur(i):
			var p := _ucgen(i)
			v.append_array(p[0])
			u.append_array(p[1])
			r.append_array(p[2])
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_COLOR] = r
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _bant_kur(b: int) -> void:
	_ag[b] = _agla(_bant[b])


## hareketli: y sıralı [y, x, çizen Callable].
func ciz(c: CanvasItem, alan: Rect2, hareketli: Array) -> void:
	var h := 0
	var son := bant(alan.end.y)
	for b in range(bant(alan.position.y), son + 1):
		var sinir := (b + 1) * BANT if b < son else INF
		var ilk := h
		while h < hareketli.size() and float(hareketli[h][0]) < sinir:
			h += 1
		var dip := false
		if h > ilk:
			for i: int in _bant[b]:
				var yer: Vector2 = dunya.nesneler[i]["p"]
				if yer.y <= float(hareketli[ilk][0]) or dunya.nesneler[i]["tur"] in YASSI:
					continue
				for q in range(ilk, h):
					if yer.y > float(hareketli[q][0]) and absf(float(hareketli[q][1]) - yer.x) < 78.0:
						dip = true
						break
				if dip:
					break
		if not dip:
			if not _bant[b].is_empty():
				if _ag[b] == null:
					_bant_kur(b)
				c.draw_mesh(_ag[b], null)
			for q in range(ilk, h):
				(hareketli[q][2] as Callable).call()
			continue
		var s := ilk
		for i: int in _bant[b]:
			var p: Vector2 = dunya.nesneler[i]["p"]
			if p.x < alan.position.x or p.x > alan.end.x or not _gorunur(i):
				continue
			while s < h and float(hareketli[s][0]) < p.y:
				(hareketli[s][2] as Callable).call()
				s += 1
			if not _tek.has(i):
				_tek[i] = _agla([i])
			c.draw_mesh(_tek[i], null)
		while s < h:
			(hareketli[s][2] as Callable).call()
			s += 1
