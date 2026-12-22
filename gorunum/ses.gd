extends Node
## Kodla üretilen kısa sesler (iş parçacığı yok): bir kez örneklenir, havuzdan çalınır.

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


func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_havuz.append(p)
	_sesler["topla"] = _uret(0.09, func(t: float) -> float: return _kare(t, 520.0 + t * 2400.0) * 0.25 * _zarf(t, 0.09))
	_sesler["kes"] = _uret(0.12, func(t: float) -> float: return _gurultu() * 0.4 * _zarf(t, 0.12) + sin(t * TAU * 140.0) * 0.3 * _zarf(t, 0.08))
	_sesler["uret"] = _uret(0.32, func(t: float) -> float:
		var f := 440.0 if t < 0.1 else (554.0 if t < 0.2 else 659.0)
		return sin(t * TAU * f) * 0.35 * _zarf(fmod(t, 0.1) + 0.0, 0.1))
	_sesler["hasar"] = _uret(0.25, func(t: float) -> float: return (_kare(t, 160.0 - t * 300.0) * 0.3 + _gurultu() * 0.2) * _zarf(t, 0.25))
	_sesler["uyari"] = _uret(0.3, func(t: float) -> float: return _kare(t, 90.0 + sin(t * 60.0) * 20.0) * 0.35 * _zarf(t, 0.3))
	_sesler["ye"] = _uret(0.18, func(t: float) -> float: return _gurultu() * 0.25 * absf(sin(t * TAU * 18.0)) * _zarf(t, 0.18))
	_sesler["su"] = _uret(0.22, func(t: float) -> float: return sin(t * TAU * (300.0 + sin(t * 70.0) * 120.0)) * 0.3 * _zarf(t, 0.22))
	_sesler["ates"] = _uret(0.4, func(t: float) -> float: return _gurultu() * 0.3 * _zarf(t, 0.4) * (0.5 + 0.5 * sin(t * 90.0)))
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
	# Sürekli dalga uğultusu: döngülü kahverengi gürültü.
	var veri := PackedByteArray()
	var n := ORAN * 3
	veri.resize(n * 2)
	var son := 0.0
	for i in n:
		son = clampf(son + randf_range(-1.0, 1.0) * 0.06, -1.0, 1.0)
		var dalga := 0.55 + 0.45 * sin(TAU * i / n * 2.0)
		veri.encode_s16(i * 2, int(son * dalga * 4200.0))
	var akis := AudioStreamWAV.new()
	akis.format = AudioStreamWAV.FORMAT_16_BITS
	akis.mix_rate = ORAN
	akis.data = veri
	akis.loop_mode = AudioStreamWAV.LOOP_FORWARD
	akis.loop_end = n
	_dalga.stream = akis
	_dalga.volume_db = -10.0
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


func cal(ad: String, perde: float = 1.0) -> void:
	if not acik or not _sesler.has(ad):
		return
	var p: AudioStreamPlayer = _havuz[_sira]
	_sira = (_sira + 1) % _havuz.size()
	p.stream = _sesler[ad]
	p.pitch_scale = perde * randf_range(0.95, 1.05)
	p.play()


func dalga(cal_: bool) -> void:
	if cal_ and acik and not _dalga.playing:
		_dalga.play()
	elif (not cal_ or not acik) and _dalga.playing:
		_dalga.stop()
