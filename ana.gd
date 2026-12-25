extends Node2D
## Oyun döngüsü: girdiyi oyuncu girdisine çevirir, Dunya'yı adımlar, olayları görünüme ve sese aktarır.
## Oyun durumu (Dunya) girdiden ayrıdır: her oyuncu için {"hareket","etkiles","ye","uret"} sözlüğü verilir.

const KAYIT := "user://issiz_kayit.json"

var dunya: Dunya
var sahne: Node2D
var gece: CanvasLayer
var arayuz: Control
var ses: Node
var mod := "menu"
var oyuncu_sayisi := 1
var ada_turu := "palmiye" # Veri.ADALAR (ayar dosyasında saklanır)
var rekorlar := {} # ada -> en kısa kaçış (sn)
var zorluk := "normal" # rahat, normal, zor (ayar dosyasında saklanır)
var _botlar: Array = [] # menü arka planı ya da otomatik oyun
var _tuslar: Dictionary = {}
var _basildi: Dictionary = {}
var _bekleyen_uret: Array = ["", ""]
var _bekleyen_yer: Array = [Dunya.YERSIZ, Dunya.YERSIZ]
var _sarsinti := 0.0
var _args: Dictionary = {}
var _oto := false
var _kayit_t := 0.0


var dokun: CanvasLayer # telefon tuşları
var market: CanvasLayer            # menüde ve bitişte kabukla alışveriş
var _puan_bas := 0                 # oyun başındaki seviye puanı
var ortak: CanvasLayer             # dil, ses seviyesi, paylaşma
var ara: CanvasLayer               # ara sahne bantları ve yazısı
var sahneler
var ek_isik: Array = []            # ara sahnede ışık: Vector3(dünya x, y, yarıçap)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").split("=", true, 1)
		_args[k[0]] = k[1] if k.size() > 1 else "1"
	sahne = preload("res://gorunum/sahne.gd").new()
	add_child(sahne)
	gece = preload("res://gorunum/gece.gd").new()
	add_child(gece)
	var ust := CanvasLayer.new()
	ust.layer = 10
	add_child(ust)
	arayuz = preload("res://gorunum/arayuz.gd").new()
	arayuz.hedefler = sahne._hedef
	ust.add_child(arayuz)
	arayuz.istek.connect(_istek)
	arayuz.web = OS.has_feature("web") or OS.has_feature("android")   # çıkış düğmesi yok
	ses = preload("res://gorunum/ses.gd").new()
	add_child(ses)
	dokun = preload("res://gorunum/dokunmatik.gd").new()
	dokun.duzen = _dokun_duzen
	dokun.cubuk_gizli = func() -> bool: return arayuz.panel_oyuncu == 0   # üretim listesi çubuğun üstüne gelir
	dokun.tiklanir = func(p: Vector2) -> bool: return arayuz._dugmeler.any(func(d: Array) -> bool: return (d[0] as Rect2).has_point(p))
	dokun.durak_yeri = Vector2.ZERO # göstergede zaten var
	add_child(dokun)
	ortak = preload("res://gorunum/ortak.gd").new()
	ortak.taban = 1.5
	ortak.adres = "https://furkiozknn.github.io/kiyiya-vuranlar/"
	ortak.kaynak = ["Abstraction · FREE Music Loop Bundle · tallbeard.itch.io · CC0", "Brooto · Gentle Sea Waves · brooto.itch.io · CC0",
		"Nox Sound · Essentials Series · nox-sound-design.itch.io · CC0", "Ci · 400 Sounds Pack · ci.itch.io · CC0",
		"martinpufin, RorySmith, kaoss012 · radio aporee · archive.org · Public Domain", "BlondPanda · Freesound · CC0"]
	ortak.menude = func() -> bool: return mod != "sahne" and arayuz.mod in ["menu", "duraklat"] and not market.acik
	ortak.alt_ekran = func() -> bool: return arayuz.mod in ["nasil", "onay"] or market.acik
	ortak.ana_menude = func() -> bool: return mod == "menu" and arayuz.mod == "menu" and not market.acik
	ortak.ara_ver = func() -> void: _istek("duraklat", null)
	ortak.paylas = _paylas_metni
	add_child(ortak)
	_market_kur()
	ara = preload("res://gorunum/ara_sahne.gd").new()
	add_child(ara)
	sahneler = preload("res://gorunum/ara_sahneler.gd").new(self)
	_ayar_yukle()
	if _args.has("boyut"):
		var b: PackedStringArray = str(_args["boyut"]).split("x")
		get_window().size = Vector2i(int(b[0]), int(b[1]))
	_menuye_don()
	if _args.has("ikon"):
		_ikon_ciz()
	elif _args.has("ekran") or _args.has("olc"):
		_otomatik_baslat()
	elif _args.has("tikla"):
		_tikla_testi()


# ---------------------------------------------------------------- market

func _market_kur() -> void:
	market = preload("res://gorunum/market.gd").new()
	market.urunler = Veri.MARKET
	market.depo = {}
	market.para_adi = "kabuk"
	market.esikler = Veri.MARKET_ESIK
	market.puan = func() -> int: return int(market.depo.get("puan", 0))
	market.basari = _basari
	market.puan_yolu = "Her sabah 10, her üretim 1, adadan kaçış 50 puan. Seviye yükseldikçe yeni ürün açılır."
	market.kaydet = _ayar_kaydet
	market.yazi = ThemeDB.fallback_font
	market.renk = {"zemin": Color("2b2238"), "kart": Color("3a2e4b"), "kenar": Color("66557a"), "yazi": Renk.YAZI, "soluk": Color("d3c5b4"), "vurgu": Renk.ALTIN, "uyari": Color("ff9484")}
	market.ses = func(ad: String) -> void: ses.cal("sandik" if ad == "al" else "tik", 0.6 if ad == "olmaz" else 1.0, -4.0)
	market.simge = Cizim.urun
	market.kapaninca = func() -> void:
		arayuz.visible = true
		arayuz.para = market.para()
		_tuslar = {}
		_giydir()
	add_child(market)


## Yeni oyuna götürülenler: tek seferlikler çantadan çıkar. Denemeler kayda dokunmaz.
func _getirilen() -> Dictionary:
	var c := {}
	for u: Dictionary in Veri.MARKET:
		var n: int = market.kullan(u["id"]) if u.get("tek", false) and _args.is_empty() else market.adet(u["id"])
		if n > 0:
			c[u["id"]] = n
	_ayar_kaydet()
	return c


## Efsane ürünün başarısı tamam mı: bir adadan ya da bütün adalardan kaçmış olmak.
func _basari(id: String) -> bool:
	return rekorlar.size() >= (1 if id == "alev_deniz" else Veri.ADA_SIRA.size())


func _efsaneler() -> Array:
	return Veri.MARKET.filter(func(u: Dictionary) -> bool: return u.get("kd", "") == "e" and _basari(u["id"])).map(func(u: Dictionary) -> String: return u["ad"])


func _giydir() -> void:
	Cizim.alev = market.secili("alev")
	for o: Dictionary in dunya.oyuncular:
		o["sapka"] = market.secili("sapka")
		o["papagan"] = market.adet("papagan") > 0


## Seviye puanı ekler; seviye atlayınca oyuncuya söyler.
func _puan(n: int) -> void:
	var once: int = market.sev()
	market.depo["puan"] = int(market.depo.get("puan", 0)) + n
	if market.sev() > once:
		arayuz.bildir("Seviye %d! Markette yeni ürünler açıldı." % market.sev(), Renk.ALTIN)


# ---------------------------------------------------------------- akış

func _menuye_don() -> void:
	mod = "menu"
	dunya = Dunya.new()
	dunya.kur(1234, 1, "normal", ada_turu)
	_botlar = [Bot.new(0.9, 0.9, 7)]
	_giydir()
	sahne.kur(dunya)
	arayuz.dunya = dunya
	arayuz.mod = "menu"
	arayuz.para = market.para()
	arayuz.kayit_var = FileAccess.file_exists(KAYIT)
	arayuz.panel_oyuncu = -1
	arayuz.yerlesen = ["", ""]
	ses.dalga(true)


func yeni_oyun(n: int, tohum: int = -1) -> void:
	oyuncu_sayisi = n
	dunya = Dunya.new()
	dunya.kur(tohum if tohum >= 0 else randi() % 100000, n, zorluk, ada_turu)
	dunya.kabuk_dok()
	dunya.getir(_getirilen())
	_puan_bas = market.puan.call()
	_oyunu_ac()
	arayuz.bildir("Gemi battı. Kıyıya vurdun.", Renk.ALTIN)
	arayuz.bildir("Dal ve taş topla: E basılı tut.", Renk.YAZI)
	if ada_turu == "duman":
		arayuz.bildir("Buhar bacaları gece de ısıtır.", Renk.YAZI)


func _oyunu_ac() -> void:
	_botlar = []
	_oto = false
	_tuslar = {}
	_bekleyen_uret = ["", ""]
	arayuz.yerlesen = ["", ""]
	oyuncu_sayisi = dunya.oyuncular.size()
	_giydir()
	sahne.kur(dunya)
	arayuz.dunya = dunya
	arayuz.mod = "oyun"
	arayuz.panel_oyuncu = -1
	mod = "oyun"
	ses.dalga(true)


func _istek(eylem: String, veri: Variant) -> void:
	ses.cal("tik")
	match eylem:
		"yeni":
			if mod == "menu" and arayuz.kayit_var and arayuz.mod != "onay": # kayıtlı ada sorulmadan silinmez
				arayuz.onay_kisi = int(veri)
				arayuz.mod = "onay"
			elif int(veri) == 1 and _args.is_empty() and ara.ilk("giris"):
				sahneler.giris(yeni_oyun.bind(1))
			else:
				yeni_oyun(int(veri))
		"hikaye":
			sahneler.giris(_menuye_don)
		"market":
			arayuz.visible = false
			market.para_yolu = _kabuk_yolu()
			market.ac()
		"devam":
			if _kayit_yukle():
				for u: Dictionary in Veri.MARKET:          # sonradan alınan kalıcılar da işler
					if not u.get("tek", false) and market.adet(u["id"]) > 0:
						dunya.esya[u["id"]] = market.adet(u["id"])
				_puan_bas = market.puan.call()
				_oyunu_ac()
				arayuz.bildir("Kaldığın yerden devam.", Renk.ALTIN)
			else:
				arayuz.kayit_var = false
		"nasil":
			arayuz.set_meta("onceki", arayuz.mod)
			arayuz.mod = "nasil"
		"geri":
			arayuz.mod = "menu" if arayuz.mod == "onay" else arayuz.get_meta("onceki", "menu")
		"ada":
			var adalar: Array = Veri.ADA_SIRA
			ada_turu = adalar[(adalar.find(ada_turu) + 1) % adalar.size()]
			arayuz.ada_turu = ada_turu
			_ayar_kaydet()
			_menuye_don()
		"zorluk":
			var sira: Array = Veri.ZORLUK_SIRA
			zorluk = sira[(sira.find(zorluk) + 1) % sira.size()]
			arayuz.zorluk = zorluk
			_ayar_kaydet()
		"ses":
			# açık > müziksiz > kapalı
			if ses.acik and ses.muzik_acik:
				ses.muzik_acik = false
			elif ses.acik:
				ses.acik = false
			else:
				ses.acik = true
				ses.muzik_acik = true
			arayuz.ses_acik = ses.acik
			arayuz.muzik_acik = ses.muzik_acik
			ses.dalga(ses.acik)
			_ayar_kaydet()
		"cikis":
			get_tree().quit()
		"duraklat":
			if mod == "oyun":
				_kaydet()   # sekme ya da uygulama buradan kapatılırsa ilerleme kaybolmasın
				mod = "duraklat"
				arayuz.mod = "duraklat"
		"surdur":
			mod = "oyun"
			arayuz.mod = "oyun"
		"menu":
			if dunya != null and not dunya.bitti and mod in ["oyun", "duraklat"]:
				_kaydet()
			_menuye_don()
		"uret":
			var a: Array = veri
			var kim := int(a[0])
			var tr := dunya.tarif(str(a[1]))
			if tr.get("yer", "") == "serbest" and dunya.uretim_engeli(kim, str(a[1]), Dunya.YERSIZ, false) == "":
				# Yapının yeri seçilir: panel kapanır, hayalet oyuncuyla (ya da fareyle) gezer.
				arayuz.yerlesen[kim] = str(a[1])
				arayuz.panel_oyuncu = -1
				arayuz.fare_oynadi = false
			else:
				_bekleyen_uret[kim] = str(a[1])
		"tarif_sec":                          # parmakla satıra dokunmak yalnız seçer
			arayuz.secili = int(veri)
		"yer_koy":
			_yer_koy(int(veri))


## Seçilen yapının kurulacağı nokta: fare kullanıldıysa (tek kişi) farenin yeri, yoksa oyuncunun önü.
func _kurulum_noktasi(i: int) -> Vector2:
	var o: Dictionary = dunya.oyuncular[i]
	var p: Vector2 = o["p"]
	if oyuncu_sayisi == 1 and arayuz.fare_oynadi:
		var w: Vector2 = sahne.get_viewport().get_canvas_transform().affine_inverse() * (arayuz.fare_konum() as Vector2)
		return p + (w - p).limit_length(Dunya.KUR_MENZIL)
	return p + (o["yon"] as Vector2) * 74.0


func _yer_koy(i: int) -> void:
	var id: String = arayuz.yerlesen[i]
	var p := _kurulum_noktasi(i)
	var engel := dunya.uretim_engeli(i, id, p)
	if engel != "":
		arayuz.bildir(engel, Renk.ATES)
		return
	_bekleyen_uret[i] = id
	_bekleyen_yer[i] = p
	arayuz.yerlesen[i] = ""


# ---------------------------------------------------------------- girdi

func _tus_kodu(e: InputEventKey) -> int:
	var k := int(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
	if k in [KEY_SHIFT, KEY_CTRL] and e.location == KEY_LOCATION_RIGHT:
		k += 1000000
	return k


func _unhandled_input(e: InputEvent) -> void:
	if market.acik or not (e is InputEventKey):
		return
	var k := _tus_kodu(e)
	if e.pressed and not e.echo:
		_tuslar[k] = true
		_basildi[k] = true
		_tus_eylemi(k)
	elif not e.pressed:
		_tuslar.erase(k)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_tuslar = {}
		if mod == "oyun":
			_kaydet()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and mod in ["oyun", "duraklat"]:
		_kaydet()


func _tus_eylemi(k: int) -> void:
	if k == KEY_ESCAPE:
		if arayuz.mod in ["nasil", "onay"]:
			_istek("geri", null)
		elif mod == "oyun" and arayuz.yerlesen != ["", ""]:
			arayuz.yerlesen = ["", ""]
		elif mod == "oyun" and arayuz.panel_oyuncu >= 0:
			arayuz.panel_oyuncu = -1
		elif mod == "oyun":
			_istek("duraklat", null)
		elif mod == "duraklat":
			_istek("surdur", null)
		elif mod == "son":
			_istek("menu", null)
		return
	if arayuz.mod == "onay" and k in [KEY_ENTER, KEY_SPACE]:
		_istek("geri", null)
		return
	if mod == "menu" and arayuz.mod == "menu" and k in [KEY_ENTER, KEY_SPACE]:
		_istek("devam" if arayuz.kayit_var else "yeni", 1)
		return
	if mod == "son" and k in [KEY_ENTER, KEY_SPACE]:
		_istek("yeni", oyuncu_sayisi)
		return
	if mod != "oyun" or _oto:
		return
	var tek := oyuncu_sayisi == 1
	# Yer seçme: etkileşim tuşu kurar, üretim tuşu vazgeçer, yürüme tuşu fareyi bırakır.
	if arayuz.yerlesen[0] != "":
		if k in [KEY_E, KEY_SPACE] or (tek and k in [KEY_ENTER, KEY_KP_ENTER]):
			_yer_koy(0)
			return
		if k in [KEY_Q, KEY_TAB]:
			arayuz.yerlesen[0] = ""
			return
		if k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			arayuz.fare_oynadi = false
	if not tek and arayuz.yerlesen[1] != "":
		if k in [KEY_ENTER, KEY_KP_ENTER]:
			_yer_koy(1)
			return
		if k == KEY_CTRL + 1000000:
			arayuz.yerlesen[1] = ""
			return
	# Üretim paneli: aç/kapa ve gezinme.
	if k in [KEY_Q, KEY_TAB]:
		arayuz.panel_ac(0)
	elif k == KEY_CTRL + 1000000 and not tek:
		arayuz.panel_ac(1)
	var p: int = arayuz.panel_oyuncu
	if p == 0:
		if k == KEY_W or (tek and k == KEY_UP):
			arayuz.panel_sec(-1)
		elif k == KEY_S or (tek and k == KEY_DOWN):
			arayuz.panel_sec(1)
		elif k in [KEY_E, KEY_SPACE] or (tek and k in [KEY_ENTER, KEY_KP_ENTER]):
			arayuz.panel_onayla()
	elif p == 1:
		if k == KEY_UP:
			arayuz.panel_sec(-1)
		elif k == KEY_DOWN:
			arayuz.panel_sec(1)
		elif k in [KEY_ENTER, KEY_KP_ENTER]:
			arayuz.panel_onayla()


## Oyun sonunda paylaşılacak cümle.
func _paylas_metni() -> String:
	return "Kıyıya Vuranlar'da adadan %d. günde kaçtım. Sen kaç günde kurtulursun?" % dunya.gun() if mod == "son" and not _oto else ""

## Telefonda ekranda görünecek tuşlar.
func _dokun_duzen() -> Array:
	if mod != "oyun" or _oto:
		return []
	if arayuz.yerlesen[0] != "":
		return [{"ad": "Kur", "tus": KEY_E}, {"ad": "Vazgeç", "tus": KEY_Q}]
	if arayuz.panel_oyuncu == 0:
		return [{"ad": "Yap", "tus": KEY_E}, {"ad": "Kapat", "tus": KEY_Q}]
	return [{"ad": "Kullan", "tus": KEY_E}, {"ad": "Üret", "tus": KEY_Q}, {"ad": "Ye", "tus": KEY_F}]


func _basili(kodlar: Array) -> bool:
	for k: int in kodlar:
		if _tuslar.has(k):
			return true
	return false


func _yeni_basildi(kodlar: Array) -> bool:
	for k: int in kodlar:
		if _basildi.has(k):
			return true
	return false


func _girdiler() -> Array:
	var tek := oyuncu_sayisi == 1
	var sonuc: Array = []
	var semalar := [
		{"sol": [KEY_A], "sag": [KEY_D], "yukari": [KEY_W], "asagi": [KEY_S], "etkiles": [KEY_E, KEY_SPACE], "ye": [KEY_F]},
		{"sol": [KEY_LEFT], "sag": [KEY_RIGHT], "yukari": [KEY_UP], "asagi": [KEY_DOWN], "etkiles": [KEY_ENTER, KEY_KP_ENTER], "ye": [KEY_SHIFT + 1000000]},
	]
	if tek:
		for a: String in ["sol", "sag", "yukari", "asagi", "etkiles", "ye"]:
			semalar[0][a] = semalar[0][a] + semalar[1][a]
	for i in oyuncu_sayisi:
		var s: Dictionary = semalar[i]
		var g := {"hareket": Vector2.ZERO, "etkiles": false, "ye": false, "uret": _bekleyen_uret[i], "yer": _bekleyen_yer[i]}
		_bekleyen_uret[i] = ""
		_bekleyen_yer[i] = Dunya.YERSIZ
		if arayuz.panel_oyuncu != i:
			var h := Vector2(float(_basili(s["sag"])) - float(_basili(s["sol"])), float(_basili(s["asagi"])) - float(_basili(s["yukari"])))
			g["hareket"] = h.normalized() if h.length() > 0.0 else h
			g["etkiles"] = _basili(s["etkiles"]) and arayuz.yerlesen[i] == ""
		g["ye"] = _yeni_basildi(s["ye"])
		sonuc.append(g)
	return sonuc


# ---------------------------------------------------------------- döngü

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	ortak.kose.y = 1.0 if arayuz.mod == "duraklat" else 0.0      # duraklatınca görev kartını örtmesin
	arayuz.dokunmatik = dokun._dokunuldu
	if mod == "menu":
		dunya.adim(dt, [_botlar[0].girdi(dunya, dt)])
		dunya.olaylar = []
		if dunya.bitti or dunya.t > 900.0:
			dunya.kur(randi() % 1000, 1)
			sahne.kur(dunya)
	elif mod == "oyun":
		var g: Array = []
		if _oto:
			for b: Bot in _botlar:
				g.append(b.girdi(dunya, dt))
		else:
			g = _girdiler()
		dunya.adim(dt, g)
		_olaylari_isle()
		_kayit_t += dt
		var olay: Array = dunya.olaylar.map(func(o: Dictionary) -> String: return o["tur"])
		if dunya.bitti:
			if _args.is_empty() and not _oto:
				sahneler.kacis(_bitir)
			else:
				_bitir()
		elif oyuncu_sayisi == 1 and _args.is_empty() and not _oto:
			for ad: Array in [["uyandi", "bayilma"], ["gemi", "gemi"], ["gece", "gece"]]:
				if ad[0] in olay and ara.ilk(ad[1]):
					sahneler.call(ad[1], func() -> void: _tuslar = {})
					break
	_basildi = {}
	_gorunum_guncelle(dt)


func _gorunum_guncelle(dt: float) -> void:
	sahne.ok_acik = mod == "oyun" and not _oto
	if dunya == null:
		return
	ses.muzik_guncelle(dunya.gece() and mod != "son", dt, 0.55 if mod == "duraklat" else 1.0)
	ses.ortam(dunya, dt, mod in ["oyun", "sahne"], mod == "oyun")
	sahne.hayalet = []
	if mod == "sahne":
		arayuz._bildirim = arayuz._bildirim.filter(func(b: Dictionary) -> bool: b["omur"] = maxf(b["omur"], 1.6); return true)      # haberler sahneden sonra okunsun
	if mod in ["oyun", "duraklat"]:
		for i in dunya.oyuncular.size():
			var id: String = arayuz.yerlesen[i]
			if id == "":
				continue
			if dunya.oyuncular[i]["baygin"] or not dunya.malzeme_var(dunya.tarif(id)):
				arayuz.yerlesen[i] = ""
				continue
			var hp := _kurulum_noktasi(i)
			sahne.hayalet.append({"tur": id, "p": hp, "uygun": dunya.uretim_engeli(i, id, hp) == "", "oyuncu": i})
	_sarsinti = maxf(0.0, _sarsinti - dt * 2.5)
	sahne.kamera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _sarsinti * 14.0
	var koyu := dunya.karanlik() * 0.86
	var isiklar: Array = []
	if koyu > 0.01:
		var ct := sahne.get_viewport().get_canvas_transform()
		var z: float = sahne.kamera.zoom.x
		for y: Dictionary in dunya.yapilar:
			if y["tur"] == "ates" and float(y["yakit"]) > 0.0:
				var titre: float = 1.0 + sin(Time.get_ticks_msec() * 0.011 + y["id"]) * 0.04
				isiklar.append(Vector3((ct * (y["p"] as Vector2)).x, (ct * (y["p"] as Vector2)).y, Veri.ATES_SICAKLIK_R * 1.25 * z * titre))
			elif y["tur"] == "isaret" and float(y["yakit"]) > 0.0:
				isiklar.push_front(Vector3((ct * (y["p"] as Vector2)).x, (ct * (y["p"] as Vector2)).y, 460.0 * z))
		for e: Vector3 in ek_isik:
			var ep: Vector2 = ct * Vector2(e.x, e.y)
			isiklar.push_front(Vector3(ep.x, ep.y, e.z * z))
		if dunya.gemi_var():
			var gp: Vector2 = ct * dunya.gemi_konum()
			isiklar.push_front(Vector3(gp.x, gp.y, 190.0 * z))
		if dunya.ada.tur == "duman":
			var alan: Rect2 = sahne.gorunur()
			for n: Dictionary in dunya.nesneler:
				if n["tur"] == "baca" and alan.has_point(n["p"]):
					var bp: Vector2 = ct * (n["p"] as Vector2)
					isiklar.append(Vector3(bp.x, bp.y, Veri.BACA_R * 0.9 * z))
		for o: Dictionary in dunya.oyuncular:
			var sp: Vector2 = ct * (o["p"] as Vector2)
			isiklar.append(Vector3(sp.x, sp.y, (150.0 if o["mesale"] else 72.0) * z))
	var hv := dunya.hava_veri()
	var siddet := float(hv["yagmur"]) * (1.6 if dunya.hava() == "firtina" else 1.0)
	gece.guncelle(koyu, isiklar, siddet if mod != "menu" else siddet * 0.5, dt)


func _olaylari_isle() -> void:
	for o: Dictionary in dunya.olaylar:
		var p: Vector2 = o.get("p", Vector2.ZERO)
		match o["tur"]:
			"topladi":
				ses.cal("topla", randf_range(0.95, 1.15), -7.0)
				ses.malzeme(o["esyalar"])
				var parcalar: Array = []
				for e: String in o["esyalar"]:
					parcalar.append("+%d %s" % [int(o["esyalar"][e]), Veri.ESYALAR[e]["ad"]])
				sahne.yazi(p, ", ".join(parcalar), Renk.KAGIT)
				sahne.parcacik(p, Renk.KUM, 5, 70.0)
			"agac_devrildi":
				ses.cal("devrildi")
				sahne.parcacik(p + Vector2(0, -26), Renk.ORMAN, 14, 160.0)
				_sarsinti = maxf(_sarsinti, 0.25)
			"uretti":
				_puan(1)
				ses.cal("uret")
				sahne.parcacik(p, Renk.ALTIN, 12, 130.0)
				var tr := dunya.tarif(o["tarif"])
				if tr["tur"] != "kacis":
					arayuz.bildir("%s hazır!" % tr["ad"], Color("9fe07a"))
			"uyari":
				if float(dunya.oyuncular[int(o["oyuncu"])]["uyari_t"]) <= 0.0:
					pass
				arayuz.bildir(o["metin"], Renk.ATES)
				ses.cal("tik", 0.6)
			"hasar":
				ses.cal("hasar")
				sahne.yazi(dunya.oyuncular[int(o["oyuncu"])]["p"], "-%d" % maxi(1, int(round(float(o["miktar"])))), Renk.TEHLIKE)
			"toslama":
				arayuz.flas()
				ses.cal("vurdu", 0.75)
				_sarsinti = 1.0
				sahne.parcacik(p, Renk.KUM_KOYU, 16, 200.0)
			"kiskac":
				arayuz.flas()
				_sarsinti = maxf(_sarsinti, 0.35)
			"domuz_uyari":
				ses.cal("uyari")
			"vurdu":
				ses.cal("vurdu")
				sahne.parcacik(p, Renk.TEHLIKE, 8, 140.0)
			"bayildi":
				var kim := "Bayıldın!" if oyuncu_sayisi == 1 else "%d. oyuncu bayıldı! Kaldırın!" % (int(o["oyuncu"]) + 1)
				arayuz.bildir(kim, Renk.TEHLIKE)
				_sarsinti = 0.8
			"kaldirdi":
				arayuz.bildir("Ayağa kalktı!", Color("9fe07a"))
			"uyandi":
				var kayip_var := not (o["kayip"] as Dictionary).is_empty()
				arayuz.bildir("Kampta uyandın. " + ("Çantanın bir kısmı kayboldu." if kayip_var else "Çantan yerinde."), Renk.ATES)
				ses.cal("sabah", 0.8)
			"uyudu":
				arayuz.bildir("Barınakta sabaha kadar uyudun.", Renk.SUSUZ)
			"kabuk":
				dunya.bekler += int(o["n"]) # cüzdana ada kaydıyla birlikte geçer (_kaydet)
				ses.cal("topla", 1.4, -6.0)
				sahne.yazi(p, "+%d kabuk" % int(o["n"]), Renk.ALTIN)
				sahne.parcacik(p, Renk.KOPUK, 6, 80.0)
				if dunya.bekler == int(o["n"]):
					if dunya.gun() == 1:
						arayuz.bildir("İlk günün kabukları ilk sabah cüzdana geçer.", Renk.ALTIN)
					elif market.para() == 0:
						arayuz.bildir("Kabuklar menüdeki markette harcanır.", Renk.ALTIN)
			"merhem":
				ses.cal("ye")
				arayuz.bildir("Tuz merhemi seni ayakta tuttu.", Color("9fe07a"))
			"sabah":
				_puan(Veri.PUAN_SABAH)
				ses.cal("sabah")
				if dunya.bekler > 0 and int(o["gun"]) == 2:
					arayuz.bildir("%d kabuk cüzdana geçti, menüdeki markette harcanır." % dunya.bekler, Renk.ALTIN)
				var hv: Dictionary = Veri.HAVALAR[o["hava"]]
				arayuz.bildir("Gün %d: %s" % [int(o["gun"]), hv["ad"]], Renk.ALTIN)
				if o["hava"] == "firtina":
					arayuz.bildir("Fırtına geliyor: gece ateşi bol yakıt ister.", Renk.ATES)
				elif o["hava"] == "sicak":
					arayuz.bildir("Kavurucu sıcak: su çabuk biter.", Renk.ATES)
				if dunya.gemi_gunu():
					arayuz.bildir("Ufukta duman var: bu gece bir gemi geçecek.", Renk.ALTIN)
				_kaydet()
			"gece":
				ses.cal("gece")
				arayuz.bildir("Gece çöktü. Ateş ısıtır ama ışığı yengeçleri çeker.", Renk.SUSUZ)
			"gemi":
				ses.cal("gemi")
				arayuz.bildir("Ufukta bir gemi! " + ("İşaret ateşini yak." if not dunya.isaret().is_empty() else "Tepede işaret ateşi olsaydı görürdü."), Renk.ALTIN)
			"gemi_gitti":
				arayuz.bildir("Gemi uzaklaştı. İki gece sonra yine geçer.", Renk.SUSUZ)
			"isaret_yandi":
				ses.cal("kapi", 0.8)
				ses.cal("ates", 0.8)
				sahne.parcacik(p, Renk.ALTIN, 24, 220.0)
				arayuz.bildir("İşaret yandı! Işık domuzları da çekiyor.", Renk.ATES)
			"isaret_devrildi":
				ses.cal("hasar", 0.8)
				_sarsinti = maxf(_sarsinti, 0.5)
				sahne.parcacik(p, Renk.ATES, 18, 230.0)
				arayuz.bildir("Domuz ateşi dağıttı!", Renk.TEHLIKE)
			"isaret_sondu":
				arayuz.bildir("İşaret söndü! Kütük at.", Renk.TEHLIKE)
			"mesale_yandi":
				ses.cal("ates", 1.2)
				arayuz.bildir("Meşale yandı.", Renk.ALTIN)
			"ates_sondu":
				if dunya.gece():
					arayuz.bildir("Ateş söndü! Dal at.", Renk.TEHLIKE)
			"ates_beslendi":
				ses.cal("ates")
				sahne.parcacik(p, Renk.ATES, 8, 90.0)
			"yeni_bolge":
				var ad: String = {"orman": "Orman", "tepe": "Tepe", "kumsal": "Kumsal"}[o["bolge"]]
				arayuz.bildir("Yeni bölge: %s" % ad, Renk.ALTIN)
			"kapi_acildi":
				ses.cal("kapi")
				arayuz.bildir("Ormana yol açıldı!" if o["kapi"] == "orman" else "Tepeye çıkış kuruldu!", Renk.ALTIN)
				sahne.parcacik(p, Renk.ORMAN, 20, 180.0)
			"enkaz":
				arayuz.bildir("Fırtına kıyıya bir sandık attı!", Renk.ALTIN)
			"kiyi_sandik":
				arayuz.bildir("Gece dalgalar kumsala bir sandık bıraktı.", Renk.ALTIN)
			"sandik":
				var adlar: Array = []
				for e: String in o["icerik"]:
					adlar.append(Veri.ESYALAR[e]["ad"])
				arayuz.bildir("Sandıktan: " + ", ".join(adlar), Renk.ALTIN)
				ses.cal("sandik")
			"icti":
				ses.cal("su")
			"yedi":
				ses.cal("ye")
			"kacis":
				ses.cal("zafer")


func _bitir() -> void:
	mod = "son"
	if FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)
	var s := dunya.ist
	var g := dunya.gun()
	var derece := "Kaptan" if g <= 4 else ("Usta denizci" if g <= 6 else "Azimli kazazede")
	if int(s["bayilma"]) == 0:
		derece += ", hiç bayılmadan"
	var tur := dunya.ada.tur
	var kazanc: int = Veri.KABUK_KACIS[dunya.zorluk]
	market.para_ekle(kazanc + dunya.bekler)
	dunya.bekler = 0
	_puan(Veri.PUAN_KACIS)
	_ayar_kaydet()
	var eski_efsane := _efsaneler()
	var yeni_rekor: bool = not _oto and (not rekorlar.has(tur) or dunya.t < float(rekorlar[tur]))
	if yeni_rekor:
		rekorlar[tur] = dunya.t
		_ayar_kaydet()
	var acilan: Array = (_efsaneler().filter(func(a: String) -> bool: return a not in eski_efsane) + market.acilanlar(_puan_bas, market.puan.call())).slice(0, 3).map(func(a: String) -> String: return tr(a))
	arayuz.bitis({"ada": tur, "rekor": yeni_rekor, "gun": g, "dakika": int(dunya.t / 60.0), "toplanan": s["toplanan"], "uretilen": s["uretilen"],
		"avlanan": s["avlanan"], "bayilma": s["bayilma"], "derece": derece, "yol": dunya.kacis_yolu, "oyuncu": oyuncu_sayisi,
		"kabuk": kazanc, "sev": market.sev(), "yeni": ", ".join(acilan)})


# ---------------------------------------------------------------- kayıt

func _kaydet() -> void:
	if dunya == null or dunya.bitti or _oto or mod == "menu":
		return
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f:
		# Kabuk cüzdana yalnız ada kaydıyla geçer: yenilenen sayfa aynı kabuğu iki kez veremez. İlk günün kabuğu ilk sabahı bekler.
		if dunya.gun() > 1 and dunya.bekler > 0:
			market.para_ekle(dunya.bekler)
			dunya.bekler = 0
		f.store_string(JSON.stringify(dunya.sozluk()))
	_ayar_kaydet() # seviye puanı ve kabuklar oyunla birlikte


## Marketteki açıklama: ilk günün kabuğu cüzdana ilk sabah geçer, o zamana dek kayıtlı adada bekler.
func _kabuk_yolu() -> String:
	if arayuz.kayit_var and FileAccess.file_exists(KAYIT):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
		var n := int((v as Dictionary).get("bekler", 0)) if v is Dictionary else 0
		if n > 0:
			return "Adandaki %d kabuk ilk sabah cüzdana geçer." % n
	return "Kabuk kumsalda, sandıklarda ve kaçışta kazanılır."


func _kayit_yukle() -> bool:
	if not FileAccess.file_exists(KAYIT):
		return false
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
	var d := Dunya.new()
	if not d.yukle(v):
		return false
	dunya = d
	return true


func _ayar_kaydet() -> void:
	if not _args.is_empty():
		return # denemeler oyuncunun kaydına dokunmaz
	var c := ConfigFile.new()
	c.set_value("ayar", "ses", ses.acik)
	c.set_value("ayar", "muzik", ses.muzik_acik)
	c.set_value("ayar", "zorluk", zorluk)
	c.set_value("ayar", "ada", ada_turu)
	c.set_value("market", "depo", market.depo)
	for a: String in rekorlar:
		c.set_value("rekor", a, rekorlar[a])
	c.save("user://issiz_ayar.cfg")


func _ayar_yukle() -> void:
	var c := ConfigFile.new()
	if c.load("user://issiz_ayar.cfg") == OK:
		ses.acik = bool(c.get_value("ayar", "ses", true))
		ses.muzik_acik = bool(c.get_value("ayar", "muzik", true))
		zorluk = str(c.get_value("ayar", "zorluk", "normal"))
		if not Veri.ZORLUKLAR.has(zorluk):
			zorluk = "normal"
		ada_turu = str(c.get_value("ayar", "ada", "palmiye"))
		if not Veri.ADALAR.has(ada_turu):
			ada_turu = "palmiye"
		for a: String in Veri.ADA_SIRA:
			var r := float(c.get_value("rekor", a, 0.0))
			if r > 0.0:
				rekorlar[a] = r
		var dp: Variant = c.get_value("market", "depo", {})
		if dp is Dictionary:
			market.depo.merge(dp, true)
		if not market.depo.has("puan"):
			market.depo["puan"] = (Veri.PUAN_KACIS + 50) * rekorlar.size() # marketten önceki kaçışlar da sayılır
	arayuz.ses_acik = ses.acik
	arayuz.muzik_acik = ses.muzik_acik
	arayuz.zorluk = zorluk
	arayuz.ada_turu = ada_turu
	arayuz.rekorlar = rekorlar


# ---------------------------------------------------------------- otomasyon (ekran görüntüsü, ölçüm, gerçek girdi testi)

func _otomatik_baslat() -> void:
	ses.acik = false
	ses.dalga(false)
	var n := int(_args.get("kisi", "1"))
	if _args.get("mod", "") == "menu":
		await _bekle(1.5)
		_ekran_al()
		return
	if _args.get("mod", "") == "market": # --mod=market [--sekme=1]; --mod=son: bitiş ekranı
		market.depo.merge({"para": 24, "puan": 236, "gor": 3, "al": {"odun": 2, "matara": 1, "sapka_cicek": 1}, "sec": {"sapka": "sapka_cicek"}}, true)
		market.para_yolu = _kabuk_yolu() if not _args.has("bekler") else "Adandaki %d kabuk ilk sabah cüzdana geçer." % int(_args["bekler"])
		arayuz.visible = false
		market.ac(int(_args.get("sekme", "0")))
		await _bekle(1.0)
		_ekran_al()
		return
	if _args.get("mod", "") == "kabuk": # kumsalda kabuk, başlık ve papağan
		market.depo.merge({"al": {"papagan": 1, "sapka_korsan": 1, "alev_deniz": 1}, "sec": {"sapka": "sapka_korsan", "alev": "alev_deniz"}}, true)
		yeni_oyun(1, 3)
		dunya.oyuncular[0]["p"] = (dunya.kabuklar[1]["p"] as Vector2) + Vector2(50, 0)
		await _bekle(1.0)
		_ekran_al()
		return
	if _args.get("mod", "") == "onay": # kayıtlı ada varken yeni oyun sorusu
		arayuz.kayit_var = true
		_istek("yeni", 1)
		await _bekle(1.0)
		_ekran_al()
		return
	if _args.get("mod", "") == "nasil":
		_istek("nasil", null)
		await _bekle(1.0)
		_ekran_al()
		return
	if _args.get("mod", "") == "son":
		yeni_oyun(1, 3)
		_oto = true
		market.depo["puan"] = 90
		_puan_bas = 0
		dunya.t = 900.0
		_bitir()
		await _bekle(1.0)
		_ekran_al()
		return
	ada_turu = _args.get("ada", ada_turu)
	yeni_oyun(n, int(_args.get("tohum", "3")))
	_oto = true
	for i in n:
		_botlar.append(Bot.new(0.85, 0.9, 11 + i, i))
		_botlar[i].yol = _args.get("yol", "sal")
	var hedef := float(_args.get("sn", "20"))
	while dunya.t < hedef and not dunya.bitti:
		var g: Array = []
		for b: Bot in _botlar:
			g.append(b.girdi(dunya, 0.1))
		dunya.adim(0.1, g)
	dunya.olaylar = []
	_oto = not _args.has("elle") # --elle: bot buraya kadar oynar, sonrası klavyeyle
	sahne.kur(dunya)
	arayuz._bildirim = []
	if _args.has("panel"):
		arayuz.panel_ac(0)
	if _args.has("baca"): # oyuncuyu bir buhar bacasının yanına koyar
		for bn: Dictionary in dunya.nesneler:
			if bn["tur"] == "baca":
				dunya.oyuncular[0]["p"] = bn["p"] + Vector2(60, 30)
				break
		_botlar = []
	if _args.has("temiz"):
		arayuz.visible = false
		sahne.yazilar_acik = false
	if _args.has("zoom"):
		sahne.sabit_zoom = float(_args["zoom"])
		sahne.kamera.zoom = Vector2.ONE * sahne.sabit_zoom
	if _args.has("olc"):
		await _olc(float(_args["olc"]))
		return
	await _bekle(float(_args.get("bekle", "2.0")))
	_ekran_al()


## Tanıtım ikonu: oyunun çizim diliyle küçük bir ada sahnesi (ekranın ortasında 512x512).
func _ikon_ciz() -> void:
	ses.acik = false
	ses.dalga(false)
	sahne.visible = false
	arayuz.visible = false
	gece.visible = false
	var ust := CanvasLayer.new()
	ust.layer = 20
	add_child(ust)
	var n := Node2D.new()
	ust.add_child(n)
	var merkez := get_viewport().get_visible_rect().size * 0.5
	n.draw.connect(func() -> void:
		var o := merkez
		n.draw_rect(Rect2(o - Vector2(256, 256), Vector2(512, 512)), Renk.DENIZ)
		for k in 4:
			var y := -200.0 + k * 120.0
			n.draw_arc(o + Vector2(-140 + k * 70, y), 40.0, PI * 1.1, PI * 1.9, 12, Color(Renk.KOPUK, 0.25), 3.0)
		var ada := Cizim.cokgen(o + Vector2(0, 40), 190.0, 40, 0.0, 0.05, 3)
		var sig := Cizim.cokgen(o + Vector2(0, 40), 222.0, 40, 0.0, 0.05, 3)
		n.draw_colored_polygon(sig, Renk.SIG)
		Cizim.golge_poligon(n, ada, 2.0)
		n.draw_colored_polygon(ada, Renk.KUM)
		var cim := Cizim.cokgen(o + Vector2(-30, -10), 120.0, 30, 0.0, 0.08, 5)
		Cizim.golge_poligon(n, cim, 1.2)
		n.draw_colored_polygon(cim, Renk.CIMEN)
		n.draw_colored_polygon(Cizim.cokgen(o + Vector2(-40, -20), 80.0, 26, 0.0, 0.08, 6), Renk.ORMAN.lerp(Renk.CIMEN, 0.45))
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Cizim.agac(n, o + Vector2(-95, -40), 3, true, 0.0, 1.5)
		Cizim.palmiye(n, o + Vector2(110, 40), 2, true, 0.0, 1.8)
		Cizim.ates(n, o + Vector2(-10, 110), 1.5, 0.4)
		var oy := {"p": o + Vector2(50, 120), "baygin": false, "hiz": Vector2.ZERO, "yon": Vector2.LEFT, "hasar_t": 0.0, "mesale": false}
		n.draw_set_transform(oy["p"], 0.0, Vector2(2.2, 2.2))
		oy["p"] = Vector2.ZERO
		Cizim.oyuncu(n, oy, 0, 0.0, 0.0)
		n.draw_set_transform(Vector2.ZERO)
		# Sal: tahta ve yelken, kıyıda.
		var s := o + Vector2(-120, 190)
		for k in 5:
			n.draw_rect(Rect2(s + Vector2(-50 + k * 20, -12), Vector2(18, 34)), Renk.TAHTA.darkened(0.08 * (k % 2)))
		n.draw_line(s + Vector2(0, 10), s + Vector2(0, -70), Renk.GOVDE, 5.0)
		n.draw_colored_polygon(PackedVector2Array([s + Vector2(4, -70), s + Vector2(52, -8), s + Vector2(4, -8)]), Renk.KAGIT)
	)
	n.queue_redraw()
	await _bekle(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var kirp := img.get_region(Rect2i(Vector2i(merkez) - Vector2i(256, 256), Vector2i(512, 512)))
	kirp.save_png(str(_args["ikon"]))
	printerr("IKON ", _args["ikon"])
	get_tree().quit()


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _ekran_al() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(str(_args["ekran"]))
	printerr("EKRAN ", _args["ekran"], " ", img.get_size())
	get_tree().quit()


func _olc(sn: float) -> void:
	var kareler: Array = []
	var bas := Time.get_ticks_usec()
	var son := bas
	while (Time.get_ticks_usec() - bas) < sn * 1000000.0:
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		kareler.append((simdi - son) / 1000.0)
		son = simdi
	kareler.sort()
	var ort := 0.0
	for k: float in kareler:
		ort += k
	ort /= kareler.size()
	var yuzde1: float = kareler[int(kareler.size() * 0.99)]
	printerr("OLCUM pencere=%s kare=%d ort_fps=%.1f en_kotu_%%1_fps=%.1f" % [str(get_window().size), kareler.size(), 1000.0 / ort, 1000.0 / yuzde1])
	get_tree().quit()


## Gerçek girdi testi: menüye tıklar, tuşlarla yürür, toplar, paneli açıp fareyle üretir.
func _tikla_testi() -> void:
	ses.acik = false
	var sonuc: Array = []
	await _bekle(0.5)
	# 1) Menü: "Tek kişi" düğmesine fareyle tıkla.
	var hedef := await _dugme_bul("yeni", 1)
	sonuc.append(["menü düğmesi bulundu", hedef.x > 0])
	await _tikla(hedef)
	await _bekle(0.3)
	sonuc.append(["tıklayınca oyun başladı", mod == "oyun"])
	dunya.kur(5, 1)
	sahne.kur(dunya)
	arayuz.dunya = dunya
	# 2) Tuşla yürü.
	var p0: Vector2 = dunya.oyuncular[0]["p"]
	await _tus(KEY_D, 0.6)
	sonuc.append(["D ile sağa yürüdü", (dunya.oyuncular[0]["p"] as Vector2).x > p0.x + 40.0])
	# 3) En yakın dala git ve E basılı tutarak topla.
	var dal := _en_yakin("dal")
	dunya.oyuncular[0]["p"] = (dal["p"] as Vector2) + Vector2(0, 34)
	dunya.oyuncular[0]["yon"] = Vector2.UP
	await _tus(KEY_W, 0.05)
	await _tus(KEY_E, 0.8)
	sonuc.append(["E basılı tutunca dal toplandı", int(dunya.canta.get("dal", 0)) >= 1])
	# 4) Üretim paneli: Q ile aç, bıçak satırına fareyle tıkla.
	dunya.canta["tas"] = 2
	dunya.canta["dal"] = 1
	await _tus(KEY_Q, 0.05)
	await _bekle(0.1)
	sonuc.append(["Q ile panel açıldı", arayuz.panel_oyuncu == 0])
	var satir := await _dugme_bul("uret", [0, "bicak"])
	await _tikla(satir)
	await _bekle(0.15)
	sonuc.append(["fareyle bıçak üretildi", dunya.aletler.has("bicak")])
	# 5) Klavyeyle üretim: W/S ile ip'e git, E ile yap.
	dunya.canta["lif"] = 2
	arayuz.secili = 0
	for k in 3:
		await _tus(KEY_S, 0.03)
	sonuc.append(["S ile seçim ip'e indi", Veri.TARIFLER[arayuz.secili]["id"] == "ip"])
	await _tus(KEY_E, 0.03)
	await _bekle(0.1)
	sonuc.append(["E ile ip yapıldı", int(dunya.canta.get("ip", 0)) == 1])
	await _tus(KEY_Q, 0.03)
	sonuc.append(["Q ile panel kapandı", arayuz.panel_oyuncu == -1])
	# 6) F ile ye.
	dunya.canta["meyve"] = 1
	dunya.oyuncular[0]["tok"] = 30.0
	await _tus(KEY_F, 0.05)
	sonuc.append(["F ile meyve yendi", int(dunya.canta.get("meyve", 0)) == 0])
	# 7) Esc duraklatır, Devam düğmesi sürdürür.
	await _tus(KEY_ESCAPE, 0.05)
	sonuc.append(["Esc duraklattı", mod == "duraklat"])
	await _tikla(await _dugme_bul("surdur", null))
	sonuc.append(["Devam düğmesi", mod == "oyun"])
	# 8) Duraklat menüsünden kaydet ve menüye dön; devam et ile yükle.
	dunya.canta["kutuk"] = 7
	await _tus(KEY_ESCAPE, 0.05)
	await _tikla(await _dugme_bul("menu", null))
	sonuc.append(["menüye döndü, kayıt var", mod == "menu" and FileAccess.file_exists(KAYIT)])
	await _bekle(0.1)
	await _tikla(await _dugme_bul("devam", null))
	sonuc.append(["devam et kaydı yükledi", mod == "oyun" and int(dunya.canta.get("kutuk", 0)) == 7])
	# Kabuk: kaydedilmeden yenilenen sayfa aynı kabuğu ikinci kez vermez, kaydedilen cüzdanda kalır.
	dunya.t = Veri.GUN_SN + 5.0
	await _bekle(0.2)
	_kaydet()
	var para0: int = market.para()
	for k in 2:
		dunya.kabuklar[0]["var"] = true
		dunya.oyuncular[0]["p"] = dunya.kabuklar[0]["p"]
		await _bekle(0.2)
		sonuc.append(["2. günde kabuk alındı", not dunya.kabuklar[0]["var"] and dunya.bekler == 1])
		if k == 0:
			_istek("devam", null) # sayfa yenilendi: son kayıttan sürer
			sonuc.append(["kayıtsız kabuk cüzdana yazılmadı", market.para() == para0 and dunya.bekler == 0])
	_kaydet()
	_istek("devam", null)
	sonuc.append(["kayıtla cüzdana geçti, kabuk geri gelmedi", market.para() == para0 + 1 and dunya.bekler == 0 and not dunya.kabuklar[0]["var"]])
	# İlk günün kabuğu cüzdanda görünmez; market onun adada beklediğini söyler, geçince söylemez.
	sonuc.append(["bekleyen kabuk yokken market yalnız kazanma yolunu yazdı", _kabuk_yolu().begins_with("Kabuk kumsalda")])
	var t0: float = dunya.t
	dunya.t = 5.0
	dunya.bekler = 3
	_kaydet()
	sonuc.append(["market adada bekleyen 3 kabuğu yazdı", _kabuk_yolu() == "Adandaki 3 kabuk ilk sabah cüzdana geçer." and market.para() == para0 + 1])
	dunya.bekler = 0
	dunya.t = t0
	_kaydet()
	# 9) İki kişilik: ikinci oyuncu oklarla yürür, Enter ile toplar.
	_istek("menu", null)
	await _bekle(0.1)
	# Kayıtlı ada varken yeni oyun önce sorar; Vazgeç, Esc ve Enter kaydı bırakır.
	var ada0 := FileAccess.get_file_as_string(KAYIT)
	await _tikla(await _dugme_bul("yeni", 1))
	await _bekle(0.1)
	sonuc.append(["kayıt varken yeni oyun sordu", mod == "menu" and arayuz.mod == "onay"])
	await _tikla(await _dugme_bul("geri", null))
	sonuc.append(["Vazgeç menüye döndü", mod == "menu" and arayuz.mod == "menu"])
	for k: int in [KEY_ESCAPE, KEY_ENTER]:
		_istek("yeni", 1)
		await _tus(k, 0.05)
		sonuc.append(["%s sorudan menüye döndü" % OS.get_keycode_string(k), mod == "menu" and arayuz.mod == "menu"])
	sonuc.append(["kayıtlı ada duruyor", ada0 != "" and FileAccess.get_file_as_string(KAYIT) == ada0])
	await _bekle(0.1)
	await _tikla(await _dugme_bul("yeni", 2))
	await _bekle(0.1)
	await _tikla(await _dugme_bul("yeni", 2))
	await _bekle(0.2)
	sonuc.append(["Yeni ada aç iki kişilik oyunu açtı", mod == "oyun" and dunya.oyuncular.size() == 2])
	dunya.kur(5, 2)
	sahne.kur(dunya)
	arayuz.dunya = dunya
	var q0: Vector2 = dunya.oyuncular[1]["p"]
	var a0: Vector2 = dunya.oyuncular[0]["p"]
	await _tus(KEY_LEFT, 0.5)
	sonuc.append(["2. oyuncu sola yürüdü, 1. yerinde", (dunya.oyuncular[1]["p"] as Vector2).x < q0.x - 30.0 and (dunya.oyuncular[0]["p"] as Vector2).distance_to(a0) < 2.0])
	var dal2 := _en_yakin("dal")
	dunya.hayvanlar = []      # yanından geçen yengeç hedefi çalmasın
	dunya.oyuncular[1]["p"] = (dal2["p"] as Vector2) + Vector2(0, 34)
	dunya.oyuncular[1]["yon"] = Vector2.UP
	var h1 := dunya.hedef_bul(1)
	await _tus(KEY_ENTER, 0.9)
	sonuc.append(["2. oyuncu Enter ile topladı", int(dunya.canta.get("dal", 0)) >= 1])
	if int(dunya.canta.get("dal", 0)) < 1:
		printerr("  hedef=", h1, " canta=", dunya.canta, " p1=", dunya.oyuncular[1]["p"], " dal=", dal2["p"])
	# 10) Parmakla: satıra dokunmak yalnız seçer, Yap düğmesi üretir; duraklat düğmesi büyür.
	yeni_oyun(1, 5)
	dunya.hayvanlar = []
	var dar: float = arayuz._dur_yeri().size.x
	await _parmak(arayuz.size * Vector2(0.55, 0.35))
	await _bekle(0.1)
	sonuc.append(["parmak ekran tuşlarını açtı, duraklat büyüdü", dokun.aktif and arayuz._dur_yeri().size.x > dar + 20.0])
	dunya.canta = {"lif": 2}
	await _parmak(_ekran_tusu("Üret"))
	await _parmak(await _dugme_bul("tarif_sec", 3))
	await _bekle(0.1)
	sonuc.append(["satıra dokunmak ipi yalnız seçti", arayuz.panel_oyuncu == 0 and arayuz.secili == 3 and int(dunya.canta.get("ip", 0)) == 0 and int(dunya.canta["lif"]) == 2])
	await _parmak(_ekran_tusu("Yap"))
	await _bekle(0.1)
	sonuc.append(["Yap düğmesi ipi üretti", int(dunya.canta.get("ip", 0)) == 1])
	await _parmak(_ekran_tusu("Kapat"))
	await _parmak(await _dugme_bul("duraklat", null))
	sonuc.append(["duraklat düğmesi parmakla durdurdu", mod == "duraklat" and arayuz.panel_oyuncu == -1])
	# 11) Parmak daha kalkmadan başlayan oyun geri tuşuyla durunca Devam ilk dokunuşta çalışır.
	await _dokun(await _dugme_bul("surdur", null))
	_istek("duraklat", null)
	await _bekle(0.2)
	await _dokun(await _dugme_bul("surdur", null))
	sonuc.append(["geri tuşundan sonra Devam ilk dokunuşta sürdürdü", mod == "oyun"])
	if FileAccess.file_exists(KAYIT):
		DirAccess.remove_absolute(KAYIT)
	var gecen := 0
	for s: Array in sonuc:
		printerr(("GECTI " if s[1] else "KALDI ") + str(s[0]))
		if s[1]:
			gecen += 1
	printerr("TIKLA SONUC %d/%d" % [gecen, sonuc.size()])
	get_tree().quit(0 if gecen == sonuc.size() else 1)


func _en_yakin(tur: String) -> Dictionary:
	var p: Vector2 = dunya.oyuncular[0]["p"]
	var en := INF
	var sec := {}
	for n: Dictionary in dunya.nesneler:
		if n["tur"] == tur and n["var"] and p.distance_to(n["p"]) < en and dunya.ada.bolge(n["p"]) == "kumsal":
			en = p.distance_to(n["p"])
			sec = n
	return sec


func _dugme_bul(eylem: String, veri: Variant) -> Vector2:
	await get_tree().process_frame
	await get_tree().process_frame
	for d: Array in arayuz._dugmeler:
		if d[1] == eylem and d[2] == veri:
			return (d[0] as Rect2).get_center()
	return Vector2(-1, -1)


func _tikla(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	get_viewport().push_input(m, true)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.pressed = true
	get_viewport().push_input(e, true)
	await get_tree().process_frame
	var b := e.duplicate()
	b.pressed = false
	get_viewport().push_input(b, true)
	await get_tree().process_frame
	await get_tree().process_frame


func _parmak(p: Vector2) -> void:
	for bas: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = p
		e.pressed = bas
		get_viewport().push_input(e, true)
		await _bekle(0.05)


## Motorun kendi yolundan dokunuş: menüde işe yarayan fare taklidi de denenir.
func _dokun(p: Vector2) -> void:
	for bas: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = get_viewport().get_final_transform() * p
		e.pressed = bas
		Input.parse_input_event(e)
		await _bekle(0.1)


func _ekran_tusu(ad: String) -> Vector2:
	for d: Dictionary in dokun._dugmeler:
		if d["ad"] == ad:
			return d["p"]
	return Vector2(-1, -1)


func _tus(k: Key, sure: float) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	get_viewport().push_input(e, true)
	await _bekle(sure)
	var b := e.duplicate()
	b.pressed = false
	get_viewport().push_input(b, true)
	await get_tree().process_frame
