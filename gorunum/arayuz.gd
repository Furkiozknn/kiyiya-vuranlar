extends Control
## Bütün arayüz: menüler, oyun içi gösterge, üretim paneli, bildirimler, bitiş ekranı.
## Fare tıklaması event.position ile çözülür; düğme alanları bölüm çizilirken kurulur.
## Gösterge bölüm bölüm ayrı düğümlerdedir: bir bölüm yalnız imzası (gösterdiği değerler) değişince yeniden çizilir.

signal istek(eylem: String, veri: Variant)

const Kayit := preload("kayit.gd")
var _simgeler := {}
var mod := "menu" # menu, nasil, oyun, duraklat, son
var dunya: Dunya
var kayit_var := false
var onay_kisi := 1 # "onay" ekranında açılmak istenen yeni oyunun kişi sayısı
var para := 0 # markette harcanan kabuk
var ses_acik := true
var muzik_acik := true
var yerlesen: Array = ["", ""] # oyuncu başına yeri seçilen yapı (tarif id)
var fare_oynadi := false # yer seçerken fare kullanıldı mı
var zorluk := "normal"
var ada_turu := "palmiye"
var rekorlar := {}
var web := false
var dokunmatik := false # ekran tuşları açık: üretim satırları, duraklat ve ipucu parmağa göre büyür
var panel_oyuncu := -1
var secili := 0
var zaman := 0.0
var hedefler: Array = []       # sahnenin o karede bulduğu hedefler (oyuncu başına)
var _dugmeler: Array:          # [Rect2, eylem, veri], çizim sırasıyla
	get:
		var t: Array = []
		for ad: String in BOLUM:
			t.append_array(_basilir[ad])
		return t
const BOLUM := ["cerceve", "kart", "gun", "gunes", "hedef", "canta", "gemi", "ipucu", "haber", "panel", "dur", "ust"]
var _basilir := {}
var _dugum := {}
var _imza := {}
var _c: Kayit                  # o an çizilen bölümün kaydı: şekiller tek çizim, yazılar en sonda art arda
var _yazilar: Array = []
var _bolum := "ust"
var _oneri: Dictionary = {"metin": "", "tarif": ""}
var _oneri_t := 0.0
var _kare := false
var _fare := Vector2(-1, -1)
var _bildirim: Array = [] # {metin, omur, renk}
var _son_ozet: Dictionary = {}
var _font: Font
var _canlanma := {} # bar animasyonu: "i_alan" -> gösterilen değer
var _flas := 0.0
var _satirlar: Array = [] # üretim paneli satırları: [Rect2, sıra]

const TUS := [{"etkiles": "E", "ye": "F", "uret": "Q", "yukari": "W", "asagi": "S"},
	{"etkiles": "Enter", "ye": "Sağ Shift", "uret": "Sağ Ctrl", "yukari": "Yukarı", "asagi": "Aşağı"}]


func _ready() -> void:
	_font = ThemeDB.fallback_font
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for ad: String in BOLUM:
		var n := Control.new()
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.draw.connect(_bolum_ciz.bind(ad))
		add_child(n)
		_dugum[ad] = n
		_basilir[ad] = []


func _process(dt: float) -> void:
	zaman += dt
	_flas = maxf(0.0, _flas - dt)
	for b: Dictionary in _bildirim:
		b["omur"] -= dt
	_bildirim = _bildirim.filter(func(b: Dictionary) -> bool: return b["omur"] > 0.0)
	_yenile(dt)


func bildir(metin: String, renk: Color = Renk.YAZI) -> void:
	for b: Dictionary in _bildirim:
		if b["metin"] == metin:
			b["omur"] = 3.2
			return
	_bildirim.append({"metin": metin, "omur": 3.2, "renk": renk})
	if _bildirim.size() > 4:
		_bildirim.pop_front()


func flas() -> void:
	_flas = 0.35


func bitis(ozet: Dictionary) -> void:
	_son_ozet = ozet
	mod = "son"
	panel_oyuncu = -1


func panel_ac(i: int) -> void:
	if panel_oyuncu == i:
		panel_oyuncu = -1
		return
	panel_oyuncu = i
	secili = _onerilen_sira()


func _onerilen_sira() -> int:
	var r := Rehber.siradaki(dunya)
	for k in Veri.TARIFLER.size():
		if Veri.TARIFLER[k]["id"] == r["tarif"]:
			return k
	return 0


func panel_sec(yon: int) -> void:
	secili = posmod(secili + yon, Veri.TARIFLER.size())


func panel_onayla() -> void:
	if panel_oyuncu >= 0:
		istek.emit("uret", [panel_oyuncu, Veri.TARIFLER[secili]["id"]])


# ---------------------------------------------------------------- girdi

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_fare = e.position
		fare_oynadi = true
		if panel_oyuncu >= 0:
			for s: Array in _satirlar:
				if (s[0] as Rect2).has_point(e.position):
					secili = s[1]
	elif e is InputEventMouseButton and e.pressed:
		_fare = e.position
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and panel_oyuncu >= 0:
			panel_sec(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and panel_oyuncu >= 0:
			panel_sec(1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			for d: Array in (_dugmeler if mod == "oyun" else _basilir["ust"]):   # açık menünün altındaki panel basılmaz
				if (d[0] as Rect2).has_point(e.position):
					istek.emit(d[1], d[2])
					accept_event()
					return
			if mod == "oyun" and yerlesen[0] != "":
				fare_oynadi = true
				istek.emit("yer_koy", 0)
				accept_event()


func _dugme(r: Rect2, metin: String, eylem: String, veri: Variant = null, boy: int = 22, vurgu: bool = false) -> void:
	_basilir[_bolum].append([r, eylem, veri])
	var ust := r.has_point(_fare)
	var taban := Renk.ALTIN if vurgu else Renk.KAGIT
	_c.draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.3))
	_c.draw_rect(r, taban.lightened(0.12) if ust else taban)
	_c.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 5), Vector2(r.size.x, 5)), taban.darkened(0.18))
	_yazi(r.position + Vector2(0, r.size.y * 0.5 + boy * 0.36), metin, boy, Renk.MUREKKEP, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _yazi(p: Vector2, metin: String, boy: int, renk: Color, gen: float = -1.0, hiza := HORIZONTAL_ALIGNMENT_LEFT, kenar := 0) -> void:
	_yazilar.append([p, tr(metin), boy, renk, gen, hiza, kenar])


func _panel(r: Rect2, renk: Color = Renk.PANEL) -> void:
	_c.draw_rect(Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.25))
	_c.draw_rect(r, renk)
	_c.draw_rect(r, Renk.PANEL_KENAR, false, 2.0)


# ---------------------------------------------------------------- çizim

func _bolum_ciz(ad: String) -> void:
	_c = Kayit.new()
	_yazilar = []
	_bolum_kur(ad)
	var n: Control = _dugum[ad]
	_c.bas(n)
	for y: Array in _yazilar:
		if y[6] > 0:
			n.draw_string_outline(_font, y[0], y[1], y[5], y[4], y[2], y[6], Color(Renk.MUREKKEP, (y[3] as Color).a))
	for y: Array in _yazilar:
		n.draw_string(_font, y[0], y[1], y[5], y[4], y[2], y[3])


func _bolum_kur(ad: String) -> void:
	_bolum = ad
	_basilir[ad] = []
	var e := size
	var oyunda := mod in ["oyun", "duraklat"] and dunya != null
	if ad == "ust":
		match mod:
			"menu":
				_menu(e)
			"nasil":
				_nasil(e)
			"onay":
				_onay(e)
			"duraklat":
				_duraklat(e)
			"son":
				_son(e)
	elif oyunda:
		match ad:
			"cerceve":
				var a := _tehlike()
				if a > 0.0:
					_cerceve(e, Color(Renk.TEHLIKE, a))
			"kart":
				for i in dunya.oyuncular.size():
					_oyuncu_karti(Vector2(14, 14 + i * 92), i)
			"gun":
				_gun_karti(e)
			"gunes":
				_gunes()
			"hedef":
				_hedef_karti(e)
			"canta":
				_canta(e)
			"gemi":
				if _gemi_gecesi():
					_gemi_karti(e)
			"ipucu":
				for i in dunya.oyuncular.size():
					_ipucu(e, i)
			"haber":
				var y := 128.0 + (24.0 if _gemi_gecesi() else 0.0)
				for b: Dictionary in _bildirim:
					var al := clampf(float(b["omur"]) * 2.0, 0.0, 1.0)
					var gen := _font.get_string_size(tr(b["metin"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28.0
					_c.draw_rect(Rect2(e.x * 0.5 - gen * 0.5, y - 21, gen, 29), Color(Renk.MUREKKEP, 0.8 * al)) # sarı yazı sarı kumda seçilmiyordu
					_yazi(Vector2(e.x * 0.5 - 360, y), b["metin"], 20, Color(b["renk"], al), 720, HORIZONTAL_ALIGNMENT_CENTER, 6)
					y += 32
			"panel":
				if panel_oyuncu >= 0:
					_uretim_paneli(e)
			"dur":
				_dugme(_dur_yeri(), "II", "duraklat", null, 28 if dokunmatik else 18)
				if dokunmatik:
					_basilir[_bolum][-1][0] = _dur_yeri().grow(12.0)      # parmak payı


func _yenile(dt: float) -> void:
	var oyunda := mod in ["oyun", "duraklat"] and dunya != null
	var genel := [size, TranslationServer.get_locale(), oyunda, dokunmatik]
	_denetle("ust", [genel, mod, _fare if mod != "oyun" else Vector2.ZERO, kayit_var, para, ses_acik, muzik_acik, zorluk, ada_turu, rekorlar.hash(), web, _son_ozet.hash()])
	if not oyunda:
		for ad: String in BOLUM:
			if ad != "ust":
				_denetle(ad, [genel])
		return
	_kare = not _kare                              # değerler iki karede bir denetlenir
	if _kare and _imza.get("dur", [[]])[0] == genel:
		return
	dt *= 2.0
	var d := dunya
	_oneri_t -= dt
	if _oneri_t <= 0.0:
		_oneri_t = 0.2
		_oneri = Rehber.siradaki(d)
	var hizli := int(zaman * 4.0) % 2
	var kart: Array = [genel]
	var ipucu: Array = [genel]
	for i in d.oyuncular.size():
		var o: Dictionary = d.oyuncular[i]
		kart.append_array([o["baygin"], o["mesale"]])
		for alan: String in ["can", "tok", "su"]:
			var deger: float = o[alan]
			var anahtar := "%d_%s" % [i, alan]
			var g: float = lerpf(float(_canlanma.get(anahtar, deger)), deger, 1.0 - pow(0.85, dt * 60.0))
			_canlanma[anahtar] = g
			kart.append_array([int(deger), int(g * 0.8), hizli if deger < 25.0 else 0])
		ipucu.append_array([o["baygin"], panel_oyuncu == i, yerlesen[i], hedef_metni(i)])
	ipucu.append(d.ist["uretilen"] == 0 and d.t < 90.0)
	var a := _tehlike()
	var canta := [d.canta.hash(), d.aletler.hash()]
	_denetle("cerceve", [genel, int(a * 60.0)])
	_denetle("kart", kart)
	_denetle("gun", [genel, d.gun(), int(d.saat_dk()), d.hava(), d.gece(), int(zaman * 2.0) % 2 if Veri.GUNDUZ_SN - d.gun_ici() < 40.0 else 0])
	_denetle("gunes", [genel, d.hava(), d.gece()])
	var gn: Control = _dugum["gunes"]
	gn.pivot_offset = Vector2(size.x * 0.5 - 120, 45)
	gn.rotation = zaman * 0.4
	_denetle("hedef", [genel, _oneri["metin"], _oneri["tarif"], canta, panel_oyuncu, yerlesen[0]])
	_denetle("canta", [genel, canta, panel_oyuncu == 0, _fare if _fare.y > size.y - 70.0 else Vector2.ZERO])
	_denetle("gemi", [genel, _gemi_gecesi(), int(d.gemi_gordu * 200.0), int(float(d.isaret()["yakit"]) * 4.0), int(zaman * 5.0) % 2] if _gemi_gecesi() else [genel])
	_denetle("ipucu", ipucu)
	var haber: Array = [genel, _gemi_gecesi()]
	for b: Dictionary in _bildirim:
		haber.append_array([b["metin"], int(clampf(float(b["omur"]) * 2.0, 0.0, 1.0) * 20.0)])
	_denetle("haber", haber)
	_denetle("panel", [genel, panel_oyuncu, secili, int(zaman * 12.0)] if panel_oyuncu >= 0 else [genel])
	_denetle("dur", [genel, _dur_yeri().has_point(_fare)])


func _dur_yeri() -> Rect2:
	return Rect2(size.x * 0.5 + 170, 14, 76, 62) if dokunmatik else Rect2(size.x * 0.5 + 170, 14, 40, 40)


func _denetle(ad: String, imza: Array) -> void:
	if _imza.get(ad) != imza:
		_imza[ad] = imza
		_dugum[ad].queue_redraw()


func _gemi_gecesi() -> bool:
	return dunya.gemi_var() and not dunya.isaret().is_empty()


## Tehlike çerçevesinin gücü: düşük can ya da darbe.
func _tehlike() -> float:
	var en_dusuk := 100.0
	for o: Dictionary in dunya.oyuncular:
		if not o["baygin"]:
			en_dusuk = minf(en_dusuk, float(o["can"]))
	if en_dusuk < 35.0 or _flas > 0.0:
		return clampf((0.35 - en_dusuk / 100.0) * (0.6 + 0.4 * sin(zaman * 6.0)) + _flas, 0.0, 0.55)
	return 0.0


## Güneş simgesi dönen ayrı düğümdedir; gün kartı dönüş için yeniden çizilmez.
func _gunes() -> void:
	var hava: String = dunya.hava()
	if dunya.gece() or not hava in ["gunesli", "sicak"]:
		return
	var p := Vector2(size.x * 0.5 - 120, 45)
	var renk := Renk.ALTIN if hava == "gunesli" else Renk.ATES
	for k in 8:
		var y := Vector2.from_angle(TAU * k / 8.0)
		_c.draw_line(p + y * 13.0, p + y * 18.0, renk, 2.5)
	_c.draw_circle(p, 10.0, renk)


func _baslik(merkez: Vector2, boy: int) -> void:
	var metin := "Kıyıya Vuranlar"
	var gen := 900.0
	var p := merkez + Vector2(-gen * 0.5, 0)
	for k in 3:
		var renk: Color = [Renk.ORMAN_KOYU, Renk.ATES, Renk.KUM][k]
		_yazi(p + Vector2(0, (2 - k) * 5.0), metin, boy, renk, gen, HORIZONTAL_ALIGNMENT_CENTER)
	_yazi(p + Vector2(0, -2), metin, boy, Renk.KAGIT, gen, HORIZONTAL_ALIGNMENT_CENTER)


func _menu(e: Vector2) -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, e), Color(0.1, 0.08, 0.16, 0.12))
	var x := e.x * 0.5
	_panel(Rect2(x - 230, 236, 460, 354 + (66 if kayit_var else 0)), Color(0.165, 0.13, 0.21, 0.55))
	_baslik(Vector2(x, 150), 72)
	_yazi(Vector2(x - 400, 196), "Gemi battı. Sal kur ya da geçen gemiyi çağır.", 22, Renk.KAGIT, 800, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var y := 250.0
	var w := 340.0
	if kayit_var:
		_dugme(Rect2(x - w * 0.5, y, w, 54), "Kaldığın yerden devam", "devam", null, 24, true)
		y += 66
	_dugme(Rect2(x - w * 0.5, y, w, 54), "Tek kişi", "yeni", 1, 24, not kayit_var)
	y += 66
	var tek_ekran := OS.has_feature("android")      # iki kişi klavye ister
	if not tek_ekran:
		_dugme(Rect2(x - w * 0.5, y, w * 0.4, 54), "İki kişi", "yeni", 2, 20)
	_dugme(Rect2(x - w * (0.5 if tek_ekran else 0.06), y, w * (1.0 if tek_ekran else 0.56), 54), "Market  ·  %d kabuk" % para, "market", null, 18)
	y += 66
	_dugme(Rect2(x - w * 0.5, y, w * 0.48, 48), "Nasıl oynanır", "nasil", null, 20)
	_dugme(Rect2(x + w * 0.02, y, w * 0.48, 48), _ses_adi(), "ses", null, 20)
	y += 60
	_dugme(Rect2(x - 200, y, 224, 46), "Ada: " + str(Veri.ADALAR[ada_turu]["ad"]), "ada", null, 18)
	_dugme(Rect2(x + 32, y, 168, 46), "Zorluk: " + str(Veri.ZORLUKLAR[zorluk]["ad"]), "zorluk", null, 18)
	y += 56
	var bilgi: String = tr(str(Veri.ADALAR[ada_turu]["bilgi"]))
	if rekorlar.has(ada_turu):
		var sn := int(rekorlar[ada_turu])
		bilgi = tr("En hızlı kaçış: %d. gün, %d dk") % [int(sn / Veri.GUN_SN) + 1, int(sn / 60.0)]
	_yazi(Vector2(x - 225, y + 12), bilgi, 15, Renk.KAGIT, 450, HORIZONTAL_ALIGNMENT_CENTER, 4)
	y += 28
	if not web:
		_dugme(Rect2(x + w * 0.02, y, w * 0.48, 44), "Çıkış", "cikis", null, 20)
	_dugme(Rect2(x - w * (0.25 if web else 0.5), y, w * 0.48, 44), "Hikâye", "hikaye", null, 20)
	_yazi(Vector2(16, e.y - 16), "1. oyuncu: WASD + E/F/Q     2. oyuncu: oklar + Enter/Sağ Shift/Sağ Ctrl", 16, Renk.KAGIT, -1, HORIZONTAL_ALIGNMENT_LEFT, 5)


## Kayıtlı ada varken yeni oyun: tek kayıt yeri olduğu için eski ada silinir, önce sorulur.
func _onay(e: Vector2) -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, e), Color(0.08, 0.06, 0.14, 0.55))
	var x := e.x * 0.5
	_panel(Rect2(x - 300, 236, 600, 226))
	_yazi(Vector2(x - 280, 290), "Kayıtlı bir adan var", 30, Renk.ALTIN, 560, HORIZONTAL_ALIGNMENT_CENTER)
	_yazi(Vector2(x - 280, 334), "Yeni ada açarsan kayıtlı adan silinir.", 20, Renk.YAZI, 560, HORIZONTAL_ALIGNMENT_CENTER)
	_dugme(Rect2(x - 270, 380, 260, 54), "Vazgeç", "geri", null, 22, true)
	_dugme(Rect2(x + 10, 380, 260, 54), "Yeni ada aç", "yeni", onay_kisi, 22)


func _ses_adi() -> String:
	return "Ses: " + (("açık" if muzik_acik else "müziksiz") if ses_acik else "kapalı")


func fare_konum() -> Vector2:
	return _fare


func _nasil(e: Vector2) -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, e), Color(0.1, 0.08, 0.16, 0.6))
	var gen := minf(e.x - 60.0, 1190.0)
	var r := Rect2((e.x - gen) * 0.5, 16, gen, e.y - 84)
	_panel(r)
	var satirlar := [
		["Amaç", "Adadan kaç. İki yol var: sal yerinde salı kur ya da tepeden gemiyi çağır. İkisi için de ormanı ve tepeyi aç."],
		["Toplama", "Bir şeye yönel ve E'yi basılı tut. Halka dolunca alırsın. Bazı işler alet ister."],
		["Kabuklar", "Kumsaldaki kabuklar üstünden geçince toplanır, her sabah yenilenir. İlk günün kabukları ilk sabah cüzdana geçer. Menüdeki markette harcanır."],
		["Üretim", "Q üretim listesini açar. W/S ile seç, E ile yap. Yapının yerini yürüyerek ya da fareyle seç, E ya da tıkla: kur."],
		["İşaret ateşi", "3., 5., 7. gün gecesi gemi geçer (fırtınada geçmez). Tepede ateşi yak, kütük atarak yanık tut. Domuzlar ateşi dağıtır: mızrakla kov."],
		["Yemek ve su", "F en iyi yiyeceği yer. Çiğ et midene dokunur: ateşte pişir. Su için dere, palmiye ya da yağmur toplayıcı."],
		["Gece", "Gece soğuktur. Ateşin halkası ısıtır ve korur, ama ışığı yengeçleri çevresine toplar. Meşale de ısıtır, ışığı ise hayvanları uzaktan çeker."],
		["Adalar", "Menüden seç. Palmiye Adası boldur. Duman Adası'nda palmiye az, domuz çoktur; buhar bacaları gece ısıtır ve yengeç çekmez."],
		["Tehlike", "Yaban domuzu önce eşinir (ünlem), sonra düz hücum eder. Kenara kaç ya da mızrakla vur."],
		["Bayılmak", "Canın biterse bayılırsın; ertesi sabah uyanır, çantadakilerin yarısını kaybedersin. İki kişide arkadaşın E ile kaldırır."],
		["İki kişi", "2. oyuncu oklar, Enter (etkileş), Sağ Shift (ye), Sağ Ctrl (üretim). Çanta ortaktır."],
	]
	var y := r.position.y + 50
	y -= 6
	_yazi(Vector2(r.position.x, r.position.y + 36), "Nasıl oynanır", 28, Renk.ALTIN, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for s: Array in satirlar:
		y += 11
		_yazi(Vector2(r.position.x + 28, y + 18), s[0], 19, Renk.ALTIN)
		var satir := _sar(s[1], 18, r.size.x - 215)
		for k in satir.size():
			_yazi(Vector2(r.position.x + 190, y + 18 + k * 23), satir[k], 18, Renk.YAZI)
		y += maxf(1, satir.size()) * 23
	_dugme(Rect2(e.x * 0.5 - 110, e.y - 60, 220, 46), "Geri", "geri", null, 22, true)


func _sar(metin: String, boy: int, gen: float) -> PackedStringArray:
	metin = tr(metin)
	var sonuc := PackedStringArray()
	var satir := ""
	for k in metin.split(" "):
		var deneme := k if satir == "" else satir + " " + k
		if _font.get_string_size(deneme, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > gen and satir != "":
			sonuc.append(satir)
			satir = k
		else:
			satir = deneme
	if satir != "":
		sonuc.append(satir)
	return sonuc


func _duraklat(e: Vector2) -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, e), Color(0.08, 0.06, 0.14, 0.55))
	var x := e.x * 0.5
	_yazi(Vector2(x - 300, 220), "Duraklatıldı", 40, Renk.KAGIT, 600, HORIZONTAL_ALIGNMENT_CENTER, 8)
	_dugme(Rect2(x - 150, 260, 300, 52), "Devam", "surdur", null, 24, true)
	_dugme(Rect2(x - 150, 324, 300, 48), "Nasıl oynanır", "nasil", null, 20)
	_dugme(Rect2(x - 150, 384, 300, 48), _ses_adi(), "ses", null, 20)
	_dugme(Rect2(x - 150, 444, 300, 48), "Kaydet ve ana menü", "menu", null, 20)


func _son(e: Vector2) -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, e), Color(0.95, 0.6, 0.3, 0.18))
	var x := e.x * 0.5
	_baslik(Vector2(x, 140), 60)
	_yazi(Vector2(x - 400, 196), ("Sal dalgaları aştı. Ufukta bir gemi!" if _son_ozet.get("yol", "sal") == "sal" else "Gemi işaret ateşini gördü. Filika geliyor!"), 26, Renk.KAGIT, 800, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var r := Rect2(x - 260, 226, 520, 298)
	_panel(r)
	var s: Dictionary = _son_ozet
	var satirlar := [
		["Ada", str(Veri.ADALAR[s.get("ada", "palmiye")]["ad"]) + (" · yeni rekor" if s.get("rekor", false) else "")],
		["Adada geçen", "%d gün, %d dakika" % [int(s.get("gun", 1)), int(s.get("dakika", 0))]],
		["Toplanan", str(int(s.get("toplanan", 0)))],
		["Üretilen", str(int(s.get("uretilen", 0)))],
		["Avlanan", str(int(s.get("avlanan", 0)))],
		["Bayılma", str(int(s.get("bayilma", 0)))],
		["Kaçış", "Sal" if s.get("yol", "sal") == "sal" else "İşaret ateşi"],
		["Kabuk", "+%d · Seviye %d" % [int(s.get("kabuk", 0)), int(s.get("sev", 1))]],
		["Derece", str(s.get("derece", ""))],
	]
	for k in satirlar.size():
		_yazi(Vector2(r.position.x + 36, r.position.y + 38 + k * 30), satirlar[k][0], 21, Renk.YAZI_SOLUK)
		_yazi(Vector2(r.position.x + 36, r.position.y + 38 + k * 30), satirlar[k][1], 21, Renk.ALTIN if k == 8 else Renk.YAZI, r.size.x - 72, HORIZONTAL_ALIGNMENT_RIGHT)
	_dugme(Rect2(x - 260, 532, 200, 52), "Yeniden oyna", "yeni", _son_ozet.get("oyuncu", 1), 20, true)
	_dugme(Rect2(x - 50, 532, 150, 52), "Market", "market", null, 20)
	_dugme(Rect2(x + 110, 532, 150, 52), "Ana menü", "menu", null, 20)
	if s.get("yeni", "") != "":
		_yazi(Vector2(x - 400, 612), tr("Markette yeni: %s") % s["yeni"], 18, Renk.ALTIN, 800, HORIZONTAL_ALIGNMENT_CENTER, 5)


# ---------------------------------------------------------------- oyun içi gösterge

## Gemi gecesi: geminin işareti ne kadar gördüğü ve ateşin kalan yakıtı.
func _gemi_karti(e: Vector2) -> void:
	var y := dunya.isaret()
	var r := Rect2(e.x * 0.5 - 150, 80, 310, 44)
	_panel(r)
	var yakit := float(y["yakit"])
	_yazi(r.position + Vector2(10, 18), "Gemi gördü", 14, Renk.YAZI)
	_c.draw_rect(Rect2(r.position + Vector2(100, 7), Vector2(200, 12)), Color(0, 0, 0, 0.4))
	_c.draw_rect(Rect2(r.position + Vector2(100, 7), Vector2(200 * dunya.gemi_gordu, 12)), Renk.ALTIN)
	_yazi(r.position + Vector2(10, 37), "Ateş" if yakit > 0.0 else "Ateş sönük!", 14, Renk.YAZI if yakit > 0.0 else Renk.TEHLIKE)
	_c.draw_rect(Rect2(r.position + Vector2(100, 27), Vector2(200, 10)), Color(0, 0, 0, 0.4))
	_c.draw_rect(Rect2(r.position + Vector2(100, 27), Vector2(200 * clampf(yakit / Veri.ISARET_DOLU, 0.0, 1.0), 10)), Renk.ATES if yakit > 6.0 or int(zaman * 5.0) % 2 == 0 else Renk.TEHLIKE)


func _cerceve(e: Vector2, renk: Color) -> void:
	var k := 26.0
	var s := Color(renk, 0.0)
	_c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(e.x, 0), Vector2(e.x, k), Vector2(0, k)]), PackedColorArray([renk, renk, s, s]))
	_c.draw_polygon(PackedVector2Array([Vector2(0, e.y - k), Vector2(e.x, e.y - k), Vector2(e.x, e.y), Vector2(0, e.y)]), PackedColorArray([s, s, renk, renk]))
	_c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(k, 0), Vector2(k, e.y), Vector2(0, e.y)]), PackedColorArray([renk, s, s, renk]))
	_c.draw_polygon(PackedVector2Array([Vector2(e.x - k, 0), Vector2(e.x, 0), Vector2(e.x, e.y), Vector2(e.x - k, e.y)]), PackedColorArray([s, renk, renk, s]))


func _oyuncu_karti(p: Vector2, i: int) -> void:
	var o: Dictionary = dunya.oyuncular[i]
	var r := Rect2(p, Vector2(262, 82))
	_panel(r)
	_c.draw_circle(p + Vector2(22, 22), 11.0, Renk.OYUNCU[i % 2])
	_yazi(p + Vector2(40, 28), "%d. oyuncu" % (i + 1) if dunya.oyuncular.size() > 1 else "Kazazede", 17, Renk.YAZI)
	if o["baygin"]:
		_yazi(p + Vector2(40, 56), "Baygın! Arkadaşın kaldırsın", 16, Renk.TEHLIKE)
		return
	if o["mesale"]:
		_c.draw_set_transform(p + Vector2(240, 20), 0.0, Vector2(0.9, 0.9))
		_simge("esya_simge", "mesale")
		_c.draw_set_transform(Vector2.ZERO)
	var alanlar := [["can", Renk.CAN], ["tok", Renk.TOK], ["su", Renk.SUSUZ]]
	for k in 3:
		var alan: String = alanlar[k][0]
		var deger: float = o[alan]
		var anahtar := "%d_%s" % [i, alan]
		var g: float = _canlanma.get(anahtar, deger)
		var bx := p.x + 14 + k * 82
		var by := p.y + 44
		_simge_ihtiyac(Vector2(bx + 8, by + 12), alan)
		var dusuk := deger < 25.0
		var renk: Color = alanlar[k][1]
		if dusuk and int(zaman * 4.0) % 2 == 0:
			renk = renk.lightened(0.4)
		_c.draw_rect(Rect2(bx + 20, by + 5, 54, 14), Color(0, 0, 0, 0.4))
		_c.draw_rect(Rect2(bx + 20, by + 5, 54 * clampf(g / 100.0, 0.0, 1.0), 14), renk)
		_yazi(Vector2(bx + 20, by + 34), str(int(deger)), 14, Renk.TEHLIKE if dusuk else Renk.YAZI_SOLUK, 54, HORIZONTAL_ALIGNMENT_CENTER)


## Eşya ve alet simgeleri: ağı bir kez kurulur (bkz. kayit.gd).
func _simge(islev: String, ad: String) -> void:
	var k := islev + ad
	if not _simgeler.has(k):
		var c := Kayit.new()
		if islev == "alet_simge":
			Cizim.alet_simge(c, ad, Vector2.ZERO, 1.0)
		else:
			Cizim.esya_simge(c, ad, Vector2.ZERO, 1.0)
		_simgeler[k] = c
	_c.ekle(_simgeler[k])


func _simge_ihtiyac(p: Vector2, alan: String) -> void:
	match alan:
		"can":
			_c.draw_circle(p + Vector2(-3, -2), 4.5, Renk.CAN)
			_c.draw_circle(p + Vector2(3, -2), 4.5, Renk.CAN)
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(-7.5, 0), p + Vector2(7.5, 0), p + Vector2(0, 8)]), Renk.CAN)
		"tok":
			_c.draw_circle(p + Vector2(-2, -1), 6.0, Renk.TOK)
			_c.draw_line(p + Vector2(2, 3), p + Vector2(7, 8), Renk.KAGIT, 2.5)
		"su":
			_c.draw_circle(p + Vector2(0, 2), 5.5, Renk.SUSUZ)
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4.8, 0), p + Vector2(0, -9), p + Vector2(4.8, 0)]), Renk.SUSUZ)


func _gun_karti(e: Vector2) -> void:
	var d := dunya
	var r := Rect2(e.x * 0.5 - 150, 14, 310, 62)
	_panel(r)
	var dk := int(d.saat_dk())
	var metin := "Gün %d   %02d:%02d" % [d.gun(), (dk / 60) % 24, dk % 60]
	_yazi(r.position + Vector2(60, 28), metin, 20, Renk.YAZI)
	var hv := d.hava_veri()
	_yazi(r.position + Vector2(60, 52), str(hv["ad"]), 16, Renk.YAZI_SOLUK)
	_hava_simge(r.position + Vector2(30, 31), d.hava(), d.gece())
	# Geceye kalan süre: gerilim işareti.
	var kalan := Veri.GUNDUZ_SN - d.gun_ici()
	if not d.gece() and kalan < 40.0:
		_yazi(r.position + Vector2(150, 52), "Gece yaklaşıyor", 15, Renk.ATES if int(zaman * 2.0) % 2 == 0 else Renk.ALTIN, 150, HORIZONTAL_ALIGNMENT_RIGHT)
	elif d.gece():
		var sabah := Veri.GUN_SN - d.gun_ici()
		_yazi(r.position + Vector2(150, 52), "Sabaha %d sn" % int(sabah), 15, Renk.SUSUZ, 150, HORIZONTAL_ALIGNMENT_RIGHT)
	# Gün çubuğu
	var oran := d.gun_ici() / Veri.GUN_SN
	var gx := r.position.x + 8
	var gy := r.position.y + r.size.y - 6
	var gw := r.size.x - 16
	var gunduz_w := gw * Veri.GUNDUZ_SN / Veri.GUN_SN
	_c.draw_rect(Rect2(gx, gy, gunduz_w, 3), Renk.ALTIN.darkened(0.2))
	_c.draw_rect(Rect2(gx + gunduz_w, gy, gw - gunduz_w, 3), Renk.GECE.lightened(0.2))
	_c.draw_rect(Rect2(gx + gw * oran - 2, gy - 3, 4, 9), Renk.KAGIT)


func _hava_simge(p: Vector2, hava: String, gece: bool) -> void:
	if gece:
		_c.draw_circle(p, 12.0, Renk.KAGIT)
		_c.draw_circle(p + Vector2(5, -4), 10.0, Renk.PANEL)
	if hava in ["yagmur", "firtina"]:
		_c.draw_circle(p + Vector2(-6, 0), 8.0, Renk.YAZI_SOLUK)
		_c.draw_circle(p + Vector2(4, -3), 10.0, Renk.YAZI_SOLUK)
		_c.draw_rect(Rect2(p + Vector2(-12, 0), Vector2(24, 7)), Renk.YAZI_SOLUK)
		for k in 3:
			_c.draw_line(p + Vector2(-8 + k * 7, 11), p + Vector2(-10 + k * 7, 18), Renk.SUSUZ, 2.0)
		if hava == "firtina":
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(2, 6), p + Vector2(-3, 14), p + Vector2(1, 14), p + Vector2(-2, 21), p + Vector2(6, 11), p + Vector2(2, 11)]), Renk.ALTIN)


func _hedef_karti(e: Vector2) -> void:
	var r := _oneri
	var x := e.x - 14 - 340
	var satir := _sar(r["metin"], 18, 312)
	var tr: Dictionary = dunya.tarif(r["tarif"]) if r["tarif"] != "" else {}
	var tamam: bool = not tr.is_empty() and panel_oyuncu < 0 and yerlesen[0] == "" and dunya.malzeme_var(tr)
	var h := 40.0 + satir.size() * 24.0 + (44.0 if not tr.is_empty() else 0.0) + (24.0 if tamam else 0.0)
	var kart := Rect2(x, 14, 340, h)
	_panel(kart)
	_yazi(kart.position + Vector2(14, 22), "SIRADAKİ", 13, Renk.ALTIN)
	for k in satir.size():
		_yazi(kart.position + Vector2(14, 46 + k * 24), satir[k], 18, Renk.YAZI)
	if not tr.is_empty():
		var px := kart.position.x + 14
		var py := kart.position.y + 40 + satir.size() * 24 + 18
		for m: String in tr["gerek"]:
			var var_: int = int(dunya.canta.get(m, 0))
			var gerek: int = int(tr["gerek"][m])
			_c.draw_set_transform(Vector2(px + 10, py), 0.0, Vector2(0.85, 0.85))
			_simge("esya_simge", m)
			_c.draw_set_transform(Vector2.ZERO)
			_yazi(Vector2(px + 24, py + 6), "%d/%d" % [mini(var_, gerek), gerek], 16, Color("9fe07a") if var_ >= gerek else Renk.YAZI_SOLUK)
			px += 74
		if tamam:
			_yazi(kart.position + Vector2(14, h - 12), "Malzeme tamam: Q ile listeyi aç", 17, Color("9fe07a"))


func _canta(e: Vector2) -> void:
	var d := dunya
	var ogeler: Array = []
	for a: String in Veri.ALETLER:
		if d.aletler.has(a):
			ogeler.append(["alet", a, 0])
	for k: String in d.canta:
		if int(d.canta[k]) > 0:
			ogeler.append(["esya", k, int(d.canta[k])])
	if ogeler.is_empty():
		return
	var s := 46.0
	var w := ogeler.size() * s + 12
	var x := e.x * 0.5 - w * 0.5
	if panel_oyuncu == 0:                         # üretim listesinin altında kalmasın
		x = maxf(x, 494.0 if d.oyuncular.size() == 1 else 766.0)
	var y := e.y - s - 16
	_panel(Rect2(x, y, w, s + 6))
	for k in ogeler.size():
		var o: Array = ogeler[k]
		var c := Vector2(x + 6 + k * s + s * 0.5, y + 3 + s * 0.5)
		_c.draw_rect(Rect2(c - Vector2(s, s) * 0.5 + Vector2(3, 3), Vector2(s - 6, s - 6)), Color(1, 1, 1, 0.06) if o[0] == "esya" else Color(Renk.ALTIN, 0.18))
		_c.draw_set_transform(c + Vector2(0, -3), 0.0, Vector2(1.0, 1.0))
		if o[0] == "alet":
			_simge("alet_simge", o[1])
		else:
			_simge("esya_simge", o[1])
		_c.draw_set_transform(Vector2.ZERO)
		if o[0] == "esya":
			_yazi(c + Vector2(-20, 20), str(o[2]), 15, Renk.YAZI, 40, HORIZONTAL_ALIGNMENT_RIGHT, 4)
	# Fare ile üzerine gelince ad.
	if Rect2(x, y, w, s + 6).has_point(_fare):
		var k := clampi(int((_fare.x - x - 6) / s), 0, ogeler.size() - 1)
		var o: Array = ogeler[k]
		var ad: String = Veri.ALETLER[o[1]] if o[0] == "alet" else str(Veri.ESYALAR.get(o[1], {"ad": o[1]})["ad"])
		_yazi(Vector2(x, y - 10), ad, 17, Renk.KAGIT, w, HORIZONTAL_ALIGNMENT_CENTER, 5)


func hedef_metni(i: int) -> String:
	var d := dunya
	var h: Array = hedefler[i] if i < hedefler.size() else d.hedef_bul(i)
	match h[0]:
		"arkadas":
			return "Arkadaşını kaldır"
		"hayvan":
			return "Yengeç yakala" if d.hayvanlar[h[1]]["tur"] == "yengec" else ("Mızrakla vur" if d.aletler.has("mizrak") else "Domuz! Uzak dur")
		"kiyi":
			return "Balık tut"
		"yapi":
			match d.yapilar[h[1]]["tur"]:
				"ates":
					return "Ateşe dal at (2 dal)"
				"su_kabi":
					return "Su iç"
				"barinak":
					return "Sabaha kadar uyu"
				"isaret":
					return "Ateşe kütük at (%d kütük)" % int(d.canta.get("kutuk", 0))
		"nesne":
			var n: Dictionary = d.nesneler[h[1]]
			var adlar := {"dal": "Dal topla", "tas": "Taş topla", "palmiye": "Hindistancevizi topla", "cali": "Yaprak topla",
				"sarmasik": "Lif kes", "meyve_cali": "Meyve topla", "agac": "Ağaç kes", "cakmak": "Çakmaktaşı al",
				"yuva": "Yumurta al", "dere": "Su iç", "sik_sarmasik": "Sarmaşığı kes", "sandik": "Sandığı aç"}
			var alet: String = Veri.NESNELER[n["tur"]].get("alet", "")
			var m: String = adlar.get(n["tur"], "Etkileş")
			if alet != "" and not d.aletler.has(alet):
				m += " (%s gerek)" % Veri.ALETLER[alet]
			return m
	return ""


func _ipucu(e: Vector2, i: int) -> void:
	var o: Dictionary = dunya.oyuncular[i]
	if o["baygin"] or panel_oyuncu == i:
		return
	var m := hedef_metni(i)
	var tus: Dictionary = TUS[i]
	var y := e.y - 96
	var x := e.x * 0.5 - 300 + (0.0 if dunya.oyuncular.size() == 1 else (-260.0 if i == 0 else 260.0))
	var metin := ""
	if yerlesen[i] != "":
		metin = "%s: yürüyerek yerini seç" % dunya.tarif(yerlesen[i])["ad"] if dokunmatik else "%s yerini seç   %s: kur   %s: vazgeç" % [dunya.tarif(yerlesen[i])["ad"], tus["etkiles"], tus["uret"]]
	elif m != "":
		metin = "%s basılı: %s" % [tus["etkiles"], m]
	elif dunya.oyuncular.size() == 1 and dunya.ist["uretilen"] == 0 and dunya.t < 90.0:
		metin = "Q: Üretim   F: Ye"
	if metin == "":
		return
	# Koyu şerit: yazı sarı kumda da ormanda da okunur; kenarı oyuncunun rengindedir.
	var boy := 24 if dokunmatik else 18
	var gen := _font.get_string_size(tr(metin), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + 32.0
	var r := Rect2(x + 300.0 - gen * 0.5, y - boy - 5.0, gen, boy + 16.0)
	_c.draw_rect(r, Color(Renk.MUREKKEP, 0.8))
	_c.draw_rect(r, Color(Renk.OYUNCU[i % 2], 0.9), false, 2.0)
	_yazi(Vector2(r.position.x, y), metin, boy, Renk.KAGIT, gen, HORIZONTAL_ALIGNMENT_CENTER)


func _tarif_simge(id: String, tur: String, c: Vector2, olcek := 1.0) -> void:
	_c.draw_set_transform(c, 0.0, Vector2(0.9, 0.9) * olcek)
	match tur:
		"alet":
			_simge("alet_simge", id)
		"esya", "pisir":
			_simge("esya_simge", id)
		"yapi":
			_c.draw_set_transform(c, 0.0, Vector2(0.42, 0.42) * olcek)
			match id:
				"ates":
					Cizim.ates(_c, Vector2(0, 8), 1.5, zaman)
				"su_kabi":
					Cizim.su_kabi(_c, Vector2(0, 12), 3)
				"barinak":
					Cizim.barinak(_c, Vector2(0, 4))
				"merdiven":
					Cizim.merdiven(_c, Vector2(0, 8))
				"isaret":
					Cizim.isaret(_c, Vector2(0, 14), 0.0, zaman)
		"kacis":
			_c.draw_colored_polygon(PackedVector2Array([Vector2(-14, 6), Vector2(14, 6), Vector2(10, 12), Vector2(-10, 12)]), Renk.TAHTA)
			_c.draw_line(Vector2(0, 6), Vector2(0, -14), Renk.GOVDE, 2.0)
			_c.draw_colored_polygon(PackedVector2Array([Vector2(1, -14), Vector2(12, 2), Vector2(1, 2)]), Renk.KAGIT)
	_c.draw_set_transform(Vector2.ZERO)


## Parmakla üretim: iki sütun, iki kat yüksek satır. Dokunmak yalnız seçer, sağ alttaki Yap düğmesi üretir.
## Seçilen tarifin elde olan / gereken malzemesi altta yazar.
func _uretim_paneli_dokun(e: Vector2) -> void:
	var n := Veri.TARIFLER.size()
	var sira := ceili(n * 0.5)
	var alt_h := 112.0
	var r := Rect2(14 if dunya.oyuncular.size() == 1 else 286, 102, 470, e.y - 108.0)
	var satir_h := minf((r.size.y - 42.0 - alt_h) / sira, 72.0)
	r.size.y = 42.0 + sira * satir_h + alt_h
	_panel(r, Color(0.13, 0.1, 0.18, 0.95))
	_yazi(r.position + Vector2(14, 30), "Üretim", 23, Renk.ALTIN)
	_yazi(r.position + Vector2(14, 29), "dokun: seç   Yap: üret", 17, Renk.YAZI_SOLUK, r.size.x - 28, HORIZONTAL_ALIGNMENT_RIGHT)
	var oner: String = Rehber.siradaki(dunya)["tarif"]
	var gen := (r.size.x - 18.0) * 0.5
	_satirlar = []
	for k in n:
		var tr_: Dictionary = Veri.TARIFLER[k]
		var kutu := Rect2(r.position.x + 7 + (k / sira) * (gen + 4.0), r.position.y + 42.0 + (k % sira) * satir_h, gen, satir_h - 4.0)
		var engel := dunya.uretim_engeli(0, tr_["id"], Dunya.YERSIZ, false)
		_satirlar.append([kutu, k])
		_basilir[_bolum].append([kutu, "tarif_sec", k])
		_c.draw_rect(kutu, Color(Renk.ALTIN, 0.24) if k == secili else (Color(0.62, 0.88, 0.48, 0.14) if engel == "" else Color(1, 1, 1, 0.05)))
		if k == secili:
			_c.draw_rect(kutu, Renk.ALTIN, false, 2.0)
		var orta := kutu.size.y * 0.5
		_tarif_simge(tr_["id"], tr_["tur"], kutu.position + Vector2(24, orta), 1.25)
		var soluk := engel in ["Zaten var.", "Zaten kurulu.", "Merdiven kurulu."]
		_yazi(kutu.position + Vector2(46, orta - 5.0), tr(tr_["ad"]) + ("  *" if tr_["id"] == oner else ""), 19, Renk.YAZI_SOLUK if soluk else (Renk.KAGIT if engel == "" else Renk.YAZI.darkened(0.15)), gen - 48.0)
		var cesit: int = (tr_["gerek"] as Dictionary).size()
		_malzeme(tr_["gerek"], kutu.position + Vector2(46, orta + 13.0), minf(46.0, (gen - 48.0) / cesit), 15 if cesit < 4 else 13, false)
	var sec: Dictionary = Veri.TARIFLER[secili]
	var alt := r.position.y + 42.0 + sira * satir_h
	var eng := dunya.uretim_engeli(0, sec["id"], Dunya.YERSIZ, false)
	var acikla := _sar(str(sec.get("aciklama", "")), 17, r.size.x - 28)
	for k in acikla.size():
		_yazi(Vector2(r.position.x + 14, alt + 19 + k * 20), acikla[k], 17, Renk.YAZI)
	_malzeme(sec["gerek"], Vector2(r.position.x + 14, alt + 62.0), 86.0, 18, true)
	_yazi(Vector2(r.position.x + 14, alt + 100), "Hazır! E ile yap." if eng == "" else eng, 18, Color("9fe07a") if eng == "" else Renk.ATES, r.size.x - 28)


## Tarifin malzemeleri yan yana: simge ve sayı. eldeki: "3/6" yazar, yoksa yalnız gereken sayı.
func _malzeme(gerek: Dictionary, p: Vector2, adim: float, boy: int, eldeki: bool) -> void:
	for m: String in gerek:
		var var_: int = int(dunya.canta.get(m, 0))
		var g: int = int(gerek[m])
		_c.draw_set_transform(p + Vector2(boy * 0.5, 0), 0.0, Vector2(0.045, 0.045) * boy)
		_simge("esya_simge", m)
		_c.draw_set_transform(Vector2.ZERO)
		_yazi(p + Vector2(boy + 5.0, boy * 0.36), "%d/%d" % [mini(var_, g), g] if eldeki else str(g), boy, Color("9fe07a") if var_ >= g else Color("f08a7a"))
		p.x += adim


func _uretim_paneli(e: Vector2) -> void:
	if dokunmatik and panel_oyuncu == 0:
		_uretim_paneli_dokun(e)
		return
	var i := panel_oyuncu
	var tus: Dictionary = TUS[i]
	var satir_h := 29.0
	var n := Veri.TARIFLER.size()
	var r := Rect2(14 if i == 0 else e.x - 14 - 470, 104, 470, 70 + n * satir_h + 70)
	if dunya.oyuncular.size() > 1 and i == 0:      # iki kişinin can, açlık ve su kartları açıkta kalsın
		r.position.x = 286
	if r.end.y > e.y - 8:
		r.position.y = maxf(10.0, e.y - 8 - r.size.y)
	_panel(r, Color(0.13, 0.1, 0.18, 0.95))
	_yazi(r.position + Vector2(16, 30), "Üretim" + ("" if dunya.oyuncular.size() == 1 else " (%d. oyuncu)" % (i + 1)), 22, Renk.ALTIN)
	_yazi(r.position + Vector2(16, 30), "%s/%s seç  %s yap  %s kapat" % [tus["yukari"], tus["asagi"], tus["etkiles"], tus["uret"]], 14, Renk.YAZI_SOLUK, r.size.x - 32, HORIZONTAL_ALIGNMENT_RIGHT)
	var oner: String = Rehber.siradaki(dunya)["tarif"]
	_satirlar = []
	for k in n:
		var tr: Dictionary = Veri.TARIFLER[k]
		var y := r.position.y + 48 + k * satir_h
		var satir := Rect2(r.position.x + 8, y, r.size.x - 16, satir_h - 3)
		var engel := dunya.uretim_engeli(i, tr["id"], Dunya.YERSIZ, false)
		var olur := engel == ""
		_satirlar.append([satir, k])
		if k == secili:
			_c.draw_rect(satir, Color(Renk.ALTIN, 0.22))
			_c.draw_rect(satir, Renk.ALTIN, false, 1.5)
		elif olur:
			_c.draw_rect(satir, Color(0.62, 0.88, 0.48, 0.10))
		_basilir[_bolum].append([satir, "uret", [i, tr["id"]]])
		_tarif_simge(tr["id"], tr["tur"], satir.position + Vector2(18, 14))
		var ad: String = tr["ad"]
		if tr["id"] == oner:
			ad += "  *"
		var soluk := engel in ["Zaten var.", "Zaten kurulu."] or engel == "Merdiven kurulu."
		_yazi(satir.position + Vector2(38, 21), ad, 17, Renk.YAZI_SOLUK if soluk else (Renk.KAGIT if olur else Renk.YAZI.darkened(0.15)))
		var px := satir.position.x + 210
		for m: String in tr["gerek"]:
			var var_: int = int(dunya.canta.get(m, 0))
			var gerek: int = int(tr["gerek"][m])
			_c.draw_set_transform(Vector2(px + 8, satir.position.y + 14), 0.0, Vector2(0.62, 0.62))
			_simge("esya_simge", m)
			_c.draw_set_transform(Vector2.ZERO)
			_yazi(Vector2(px + 18, satir.position.y + 20), str(gerek), 15, Color("9fe07a") if var_ >= gerek else Color("f08a7a"))
			px += 46
	# Seçili tarifin açıklaması ve engeli.
	var sec: Dictionary = Veri.TARIFLER[secili]
	var alt := r.position.y + 48 + n * satir_h + 8
	var eng := dunya.uretim_engeli(i, sec["id"], Dunya.YERSIZ, false)
	var acikla := _sar(str(sec.get("aciklama", "")), 16, r.size.x - 32)
	for k in acikla.size():
		_yazi(Vector2(r.position.x + 16, alt + 16 + k * 19), acikla[k], 16, Renk.YAZI)
	_yazi(Vector2(r.position.x + 16, alt + 25 + maxi(1, acikla.size()) * 19), "Hazır! %s ile yap." % tus["etkiles"] if eng == "" else eng, 16, Color("9fe07a") if eng == "" else Renk.ATES, r.size.x - 32)
