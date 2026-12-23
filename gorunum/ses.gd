extends Node
## Ada sesleri gerçek kayıt (ses/KAYNAK.txt), arayüz tınıları kodla üretilir; hepsi havuzdan çalınır.

const ORAN := 22050
var acik := true
var muzik_acik := true
## Müzik: Abstraction (CC0), bkz. muzik/KAYNAK.txt. Gündüz ve gece parçası birbirine geçer.
const MUZIK := {"gunduz": preload("res://muzik/gunduz.ogg"), "gece": preload("res://muzik/gece.ogg")}
const MUZIK_DB := {"gunduz": -15.0, "gece": -13.0}
var _muzik: Dictionary = {} # ad -> {"c": AudioStreamPlayer, "g": 0..1}
var _sesler: Dictionary = {}
var _havuz: Array = []
var _sira := 0
var _dalga := AudioStreamPlayer.new()
const ORTAM := {"bocek": preload("res://ses/bocek.ogg"), "kuslar": preload("res://ses/kuslar.ogg"),
	"yagmur": preload("res://ses/yagmur.ogg"), "ates": preload("res://ses/kamp_atesi.ogg")}
const MALZEME := {"dal": "odun", "kutuk": "odun", "tas": "tas", "cakmak": "tas", "hindistan": "odun", "yaprak": "yaprak", "lif": "yaprak", "meyve": "yaprak", "yumurta": "yaprak"}
const ADIM_BOYU := 62.0
var _ortam: Dictionary = {} # ad -> {"c": AudioStreamPlayer, "g": 0..1}
var _yol: Dictionary = {}     # oyuncu -> son adımdan beri alınan yol
var _balta_t: Dictionary = {}


func _ready() -> void:
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_havuz.append(p)
	_sesler["topla"] = _uret(0.09, func(t: float) -> float: return _kare(t, 520.0 + t * 2400.0) * 0.25 * _zarf(t, 0.09))
	_sesler["uret"] = _uret(0.32, func(t: float) -> float:
		var f := 440.0 if t < 0.1 else (554.0 if t < 0.2 else 659.0)
		return sin(t * TAU * f) * 0.35 * _zarf(fmod(t, 0.1) + 0.0, 0.1))
	_sesler["hasar"] = _uret(0.25, func(t: float) -> float: return (_kare(t, 160.0 - t * 300.0) * 0.3 + _gurultu() * 0.2) * _zarf(t, 0.25))
	_sesler["gece"] = _uret(0.9, func(t: float) -> float: return (sin(t * TAU * 196.0) + sin(t * TAU * 233.0) * 0.6) * 0.18 * _zarf(t, 0.9))
	_sesler["sabah"] = _uret(0.7, func(t: float) -> float:
		var f := 523.0 if t < 0.2 else (659.0 if t < 0.4 else 784.0)
		return sin(t * TAU * f) * 0.28 * _zarf(t, 0.7))
	_sesler["kapi"] = _uret(0.6, func(t: float) -> float: return (sin(t * TAU * 392.0) * 0.25 + sin(t * TAU * 588.0) * 0.2) * _zarf(t, 0.6))
	_sesler["zafer"] = _uret(1.4, func(t: float) -> float:
		var notalar := [523.0, 659.0, 784.0, 1046.0]
		var f: float = notalar[mini(3, int(t / 0.2))]
		return (sin(t * TAU * f) * 0.3 + sin(t * TAU * f * 0.5) * 0.15) * _zarf(t, 1.4))
	_sesler["tik"] = _uret(0.04, func(t: float) -> float: return sin(t * TAU * 900.0) * 0.25 * _zarf(t, 0.04))
	# Gerçek kayıtlar (bkz. ses/KAYNAK.txt); çeşitlerden her seferinde biri çalar.
	_sesler["balta"] = [preload("res://ses/balta1.ogg"), preload("res://ses/balta2.ogg"), preload("res://ses/balta3.ogg")]
	_sesler["devrildi"] = preload("res://ses/devrildi.ogg")
	_sesler["odun"] = [preload("res://ses/odun1.ogg"), preload("res://ses/odun2.ogg")]
	_sesler["yaprak"] = [preload("res://ses/yaprak1.ogg"), preload("res://ses/yaprak2.ogg")]
	_sesler["tas"] = preload("res://ses/tas.ogg")
	_sesler["vurdu"] = [preload("res://ses/vurdu1.ogg"), preload("res://ses/vurdu2.ogg")]
	_sesler["uyari"] = [preload("res://ses/domuz1.ogg"), preload("res://ses/domuz2.ogg"), preload("res://ses/domuz3.ogg")]
	_sesler["ates"] = preload("res://ses/ates_yak.ogg")
	_sesler["ye"] = preload("res://ses/ye.ogg")
	_sesler["su"] = preload("res://ses/ic.ogg")
	_sesler["sandik"] = preload("res://ses/sandik.ogg")
	_sesler["gok"] = preload("res://ses/gok.ogg")
	_sesler["gemi"] = preload("res://ses/gemi_dudugu.ogg")
	_sesler["kum"] = [preload("res://ses/kum1.ogg"), preload("res://ses/kum2.ogg"), preload("res://ses/kum3.ogg")]
	_sesler["ot"] = [preload("res://ses/ot1.ogg"), preload("res://ses/ot2.ogg"), preload("res://ses/ot3.ogg")]
	for ad: String in ORTAM:
		var o := AudioStreamPlayer.new()
		var kayit: AudioStreamOggVorbis = ORTAM[ad]
		kayit.loop = true
		o.stream = kayit
		add_child(o)
		_ortam[ad] = {"c": o, "g": 0.0}
	# Kıyıya vuran dalga: gerçek kayıt, uçları kaynaştırılmış döngü (Brooto, CC0; bkz. ses/KAYNAK.txt).
	var deniz: AudioStreamOggVorbis = preload("res://ses/dalga.ogg")
	deniz.loop = true
	_dalga.stream = deniz
	_dalga.volume_db = -6.0
	add_child(_dalga)
	for ad: String in MUZIK:
		var m := AudioStreamPlayer.new()
		var parca: AudioStreamOggVorbis = MUZIK[ad]
		parca.loop = true
		m.stream = parca
		m.volume_db = -60.0
		add_child(m)
		_muzik[ad] = {"c": m, "g": 0.0}


## Her kare: istenen parçaya yumuşak geçiş. Susan parça durur, sesi açılınca kaldığı yerden sürer.
func muzik_guncelle(gece: bool, dt: float, guc: float = 1.0) -> void:
	for ad: String in _muzik:
		var k: Dictionary = _muzik[ad]
		var c: AudioStreamPlayer = k["c"]
		var hedef := guc if acik and muzik_acik and (ad == "gece") == gece else 0.0
		k["g"] = move_toward(float(k["g"]), hedef, dt / 2.5)
		if float(k["g"]) <= 0.001:
			if c.playing:
				c.stream_paused = true
			continue
		if c.stream_paused:
			c.stream_paused = false
		if not c.playing:
			c.play()
		c.volume_db = float(MUZIK_DB[ad]) + linear_to_db(float(k["g"]))


func _kare(t: float, f: float) -> float:
	return 1.0 if fmod(t * f, 1.0) < 0.5 else -1.0


func _gurultu() -> float:
	return randf_range(-1.0, 1.0)


func _zarf(t: float, sure: float) -> float:
	return clampf(minf(t / 0.01, 1.0) * (1.0 - t / sure), 0.0, 1.0)


func _uret(sure: float, f: Callable) -> AudioStreamWAV:
	var n := int(sure * ORAN)
	var veri := PackedByteArray()
	veri.resize(n * 2)
	for i in n:
		veri.encode_s16(i * 2, int(clampf(f.call(float(i) / ORAN), -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = ORAN
	s.data = veri
	return s


func cal(ad: String, perde: float = 1.0, db: float = 0.0) -> void:
	if not acik or not _sesler.has(ad):
		return
	var p: AudioStreamPlayer = _havuz[_sira]
	_sira = (_sira + 1) % _havuz.size()
	var ses_: Variant = _sesler[ad]
	p.stream = (ses_ as Array).pick_random() if ses_ is Array else ses_
	p.volume_db = db
	p.pitch_scale = perde * randf_range(0.95, 1.05)
	p.play()


## Toplanan eşyanın kendi sesi: odun tıkırtısı, taş, yaprak hışırtısı.
func malzeme(esyalar: Dictionary) -> void:
	for e: String in esyalar:
		if MALZEME.has(e):
			cal(MALZEME[e], 1.0, -5.0)
			return


## Her kare: gece böcekleri, gündüz kuşlar, yağmur, yakındaki ateş; yürürken adım, ağaç keserken balta.
func ortam(d: Dunya, dt: float, sahnede: bool, oyunda: bool) -> void:
	var hedef := {"bocek": 0.0, "kuslar": 0.0, "yagmur": 0.0, "ates": 0.0}
	if acik and sahnede:
		var yagmur := float(d.hava_veri()["yagmur"])
		hedef["yagmur"] = yagmur * (0.9 if d.hava() == "firtina" else 0.6)
		if yagmur <= 0.0:
			if d.gece():
				hedef["bocek"] = 1.0
			else:
				hedef["kuslar"] = 0.4 if d.ada.bolge(d.oyuncular[0]["p"]) == "kumsal" else 1.0
		for y: Dictionary in d.yapilar:
			if y["tur"] in ["ates", "isaret"] and float(y["yakit"]) > 0.0:
				for o: Dictionary in d.oyuncular:
					hedef["ates"] = maxf(hedef["ates"], 1.0 - (o["p"] as Vector2).distance_to(y["p"]) / 320.0)
	for ad: String in _ortam:
		var k: Dictionary = _ortam[ad]
		var c: AudioStreamPlayer = k["c"]
		k["g"] = move_toward(float(k["g"]), hedef[ad], dt / 1.5)
		if float(k["g"]) <= 0.01:
			if c.playing:
				c.stop()
			continue
		if not c.playing:
			c.play()
		c.volume_db = linear_to_db(float(k["g"])) - 3.0
	if not oyunda:
		return
	for i in d.oyuncular.size():
		var o: Dictionary = d.oyuncular[i]
		var hiz := (o["hiz"] as Vector2).length()
		_yol[i] = float(_yol.get(i, 0.0)) + (hiz * dt if hiz > 40.0 else 0.0)
		if _yol[i] >= ADIM_BOYU:
			_yol[i] = 0.0
			cal("kum" if d.ada.bolge(o["p"]) == "kumsal" else "ot", 1.0, -4.0)
		_balta_t[i] = maxf(0.0, float(_balta_t.get(i, 0.0)) - dt)
		if float(o["is_t"]) > 0.0 and o.get("hedef_tur", "") == "nesne" and _balta_t[i] <= 0.0:
			if d.nesneler[int(o["hedef"]) / 10]["tur"] == "agac":
				_balta_t[i] = 0.45
				cal("balta")


func dalga(cal_: bool) -> void:
	if cal_ and acik and not _dalga.playing:
		_dalga.play()
	elif (not cal_ or not acik) and _dalga.playing:
		_dalga.stop()
