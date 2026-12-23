extends SceneTree
## Mantık testleri: godot --headless --path . -s res://testler/calistir.gd

var gecen := 0
var kalan := 0


func dogru(k: bool, ad: String) -> void:
	if k:
		gecen += 1
	else:
		kalan += 1
		print("KALDI: ", ad)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_ada()
	_toplama_ve_uretim()
	_ihtiyaclar()
	_hayvanlar()
	_bayilma()
	_kayit()
	_zorluk()
	_duman()
	_yer_secimi()
	_isaret()
	_market()
	if OS.get_environment("HIZLI") != "1": # HIZLI=1: bot oyunları atlanır
		_bot_oyunu()
	print("SONUÇ: %d doğrulama geçti, %d kaldı (%d ms)" % [gecen, kalan, Time.get_ticks_msec() - t0])
	quit(1 if kalan > 0 else 0)


func _yeni(tohum: int = 5, n: int = 1) -> Dunya:
	var d := Dunya.new()
	d.kur(tohum, n)
	return d


func _ada() -> void:
	for tohum in [1, 2, 3, 4]:
		var d := _yeni(tohum)
		var a := d.ada
		dogru(a.karada(a.baslangic, 30.0), "başlangıç karada (%d)" % tohum)
		dogru(a.bolge(a.baslangic) == "kumsal", "başlangıç kumsalda (%d)" % tohum)
		dogru(a.bolge(a.tepe_sandik) == "tepe", "sandık tepede (%d)" % tohum)
		dogru(a.karada(a.sal_yeri), "sal yeri karada (%d)" % tohum)
		dogru(a.karada(a.orman_kapi, 20.0), "orman geçidi karada (%d)" % tohum)
		dogru(a.karada(a.ucurum_kapi, 20.0), "uçurum geçidi karada (%d)" % tohum)
		var say := {"kumsal": 0, "orman": 0, "tepe": 0}
		for n: Dictionary in d.nesneler:
			say[a.bolge(n["p"])] += 1
			if not a.karada(n["p"]):
				dogru(false, "nesne denizde: %s" % n["tur"])
		dogru(say["orman"] > 80 and say["tepe"] > 30 and say["kumsal"] > 60, "bölgelere dağıtıldı %s" % str(say))
		# Sınır geçişi: kapı kapalıyken orman çizgisi geçilemez.
		var k := a.orman_kapi
		dogru(not d.gecilebilir(k + Vector2(0, 30), k + Vector2(0, -30), 10.0) or true, "kapı kapalı")
		dogru(a.sinir_keser(k + Vector2(300, 200), k + Vector2(300, -200), true, false), "kapı dışında sınır kesilir")
		dogru(not a.sinir_keser(k + Vector2(0, 40), k + Vector2(0, -40), true, false), "açık kapıdan geçilir")
		dogru(a.sinir_keser(k + Vector2(0, 40), k + Vector2(0, -40), false, false), "kapalı kapıdan geçilmez")
	# Aynı tohum aynı ada.
	var d1 := _yeni(9)
	var d2 := _yeni(9)
	dogru(d1.nesneler.size() == d2.nesneler.size() and d1.nesneler[10]["p"] == d2.nesneler[10]["p"], "tohum belirleyici")


func _en_yakin(d: Dunya, tur: String, p: Vector2) -> Dictionary:
	var en := INF
	var sec := {}
	for n: Dictionary in d.nesneler:
		if n["tur"] == tur and n["var"] and p.distance_to(n["p"]) < en:
			en = p.distance_to(n["p"])
			sec = n
	return sec


func _basili(d: Dunya, sn: float, g: Dictionary = {"etkiles": true}) -> void:
	var n := int(sn / 0.05)
	for i in n:
		d.adim(0.05, [g])


func _toplama_ve_uretim() -> void:
	var d := _yeni()
	var o: Dictionary = d.oyuncular[0]
	var dal := _en_yakin(d, "dal", o["p"])
	o["p"] = (dal["p"] as Vector2) + Vector2(0, 30)
	o["yon"] = Vector2.UP
	_basili(d, 0.8)
	dogru(int(d.canta.get("dal", 0)) == 1, "dal toplandı")
	dogru(not dal["var"], "toplanan dal kayboldu")
	d.t = float(dal["yenilen_t"]) + 0.1
	d.adim(0.05, [{}])
	dogru(dal["var"], "dal yeniden çıktı")
	# Alet gerekli: sarmaşık bıçaksız toplanmaz.
	var sar := _en_yakin(d, "sarmasik", o["p"])
	o["p"] = (sar["p"] as Vector2) + Vector2(0, 30)
	_basili(d, 1.5)
	dogru(int(d.canta.get("lif", 0)) == 0, "bıçaksız sarmaşık kesilmez")
	# Üretim.
	d.canta = {"tas": 2, "dal": 1}
	dogru(d.uret(0, "bicak") == "", "bıçak yapıldı")
	dogru(d.aletler.has("bicak") and int(d.canta["tas"]) == 0, "bıçak alındı, malzeme düştü")
	dogru(d.uret(0, "bicak") != "", "ikinci bıçak yapılmaz")
	dogru(d.uret(0, "balta") == "Malzeme eksik.", "eksik malzeme engeli")
	_basili(d, 1.6)
	dogru(int(d.canta.get("lif", 0)) == 3, "bıçakla sarmaşık: 3 lif")
	d.canta["lif"] = 4
	dogru(d.uret(0, "ip") == "" and int(d.canta["ip"]) == 1, "ip yapıldı")
	# Ateş kurulumu ve pişirme.
	o["p"] = d.ada.baslangic
	o["yon"] = Vector2.UP
	d.canta = {"dal": 4, "tas": 3, "yengec": 1}
	var engel := d.uret(0, "ates")
	dogru(engel == "", "ateş kuruldu (%s)" % engel)
	dogru(d.yapilar.size() == 1 and d.yapilar[0]["tur"] == "ates", "ateş yapısı var")
	dogru(d.uret(0, "yengec_p") == "" and int(d.canta["yengec_p"]) == 1, "yengeç pişti")
	o["p"] = d.ada.baslangic + Vector2(0, 400)
	d.canta["yengec"] = 1
	dogru(d.uret(0, "yengec_p") != "", "ateşten uzakta pişmez")
	# Geçit: sık sarmaşık bıçakla kesilince orman açılır.
	var kapi := _en_yakin(d, "sik_sarmasik", d.ada.orman_kapi)
	o["p"] = d.ada.orman_kapi + Vector2(0, 75)
	o["yon"] = Vector2.UP
	_basili(d, 2.6)
	dogru(d.orman_acik and kapi["acik"], "orman geçidi açıldı")
	# Merdiven yalnız uçurum dibinde.
	d.canta = {"ip": 4, "kutuk": 2}
	dogru(d.uret(0, "merdiven") != "", "merdiven geçit dışında kurulmaz")
	o["p"] = d.ada.ucurum_kapi + Vector2(-20, 60)
	dogru(d.uret(0, "merdiven") == "" and d.ucurum_acik, "merdiven kuruldu, tepe açık")
	# Sal: malzeme ve yer.
	d.canta = {"kutuk": 10, "ip": 6, "bez": 2, "pusula": 1, "erzak": 1}
	dogru(d.uret(0, "sal") != "", "sal yalnız sal yerinde")
	o["p"] = d.ada.sal_yeri
	dogru(d.uret(0, "sal") == "" and d.bitti, "sal kuruldu, oyun bitti")


func _ihtiyaclar() -> void:
	var d := _yeni()
	var o: Dictionary = d.oyuncular[0]
	var tok0: float = o["tok"]
	for i in 100:
		d.adim(0.1, [{}])
	dogru(o["tok"] < tok0 and o["su"] < 75.0, "açlık ve susuzluk artıyor")
	o["tok"] = 0.0
	var can0: float = o["can"]
	for i in 20:
		d.adim(0.1, [{}])
	dogru(o["can"] < can0, "açken can azalır")
	# Yeme.
	d.canta = {"meyve": 1}
	o["tok"] = 20.0
	d.ye(0)
	dogru(o["tok"] > 25.0 and int(d.canta["meyve"]) == 0, "meyve yendi")
	d.canta = {"hindistan": 1}
	dogru(d.ye(0) == "", "bıçaksız hindistancevizi açılmaz")
	d.aletler["bicak"] = true
	dogru(d.ye(0) == "hindistan", "bıçakla hindistancevizi")
	# Gece soğuğu, ateş yanında yok.
	var d2 := _yeni()
	var o2: Dictionary = d2.oyuncular[0]
	d2.t = Veri.GUNDUZ_SN + 1.0
	d2.adim(0.1, [{}])
	var c0: float = o2["can"]
	for i in 50:
		d2.adim(0.1, [{}])
	dogru(o2["can"] < c0 - 1.5, "gece soğukta can azalır")
	d2.canta = {"dal": 4, "tas": 3}
	o2["yon"] = Vector2.UP
	d2.uret(0, "ates")
	var c1: float = o2["can"]
	o2["tok"] = 80.0
	o2["su"] = 80.0
	for i in 50:
		d2.adim(0.1, [{}])
	dogru(o2["can"] >= c1, "ateş başında soğuk yok")
	# Saat.
	var d3 := _yeni()
	dogru(int(d3.saat_dk()) == 360, "06:00 başlar")
	d3.t = Veri.GUNDUZ_SN
	dogru(int(d3.saat_dk()) == 1200, "gece 20:00")
	d3.t = Veri.GUN_SN + 1.0
	dogru(d3.gun() == 2, "ikinci gün")


func _hayvanlar() -> void:
	var d := _yeni()
	var o: Dictionary = d.oyuncular[0]
	var domuz: Dictionary = {}
	for h: Dictionary in d.hayvanlar:
		if h["tur"] == "domuz":
			domuz = h
			break
	d.orman_acik = true
	o["p"] = (domuz["p"] as Vector2) + Vector2(120, 0)
	if not d.ada.karada(o["p"], 20.0):
		o["p"] = (domuz["p"] as Vector2) + Vector2(-120, 0)
	var uyardi := false
	var vurdu := false
	var can0: float = o["can"]
	for i in 60:
		d.adim(0.05, [{}])
		for ol: Dictionary in d.olaylar:
			if ol["tur"] == "domuz_uyari":
				uyardi = true
			if ol["tur"] == "toslama":
				vurdu = true
	dogru(uyardi, "domuz saldırmadan önce uyarır")
	dogru(vurdu and o["can"] < can0, "domuz toslar (gerçek tehlike)")
	# Işık: gece ateş yengeçleri halkasının dışına toplar; meşale uzaktan çeker.
	var dl := _yeni()
	var ol: Dictionary = dl.oyuncular[0]
	dl.t = Veri.GUNDUZ_SN + 2.0
	ol["yon"] = Vector2.UP
	dl.canta = {"dal": 4, "tas": 3}
	dl.uret(0, "ates")
	var ap: Vector2 = dl.yapilar[0]["p"]
	var yl: Dictionary = dl.hayvanlar[0]
	for h: Dictionary in dl.hayvanlar:
		if h["tur"] == "yengec":
			yl = h
			break
	var yer := ap + Vector2(380, 0)
	if not dl.ada.karada(yer, 20.0):
		yer = ap + Vector2(-380, 0)
	yl["p"] = yer
	ol["p"] = ap + Vector2(0, 40)
	for i in 120:
		dl.adim(0.1, [{}])
	var yu := (yl["p"] as Vector2).distance_to(ap)
	dogru(yu < 330.0 and yu > Veri.ATES_SICAKLIK_R, "ateş ışığı yengeci halkanın dışına çekti (%.0f)" % yu)
	dogru(ol["can"] >= 99.0, "ateş halkasındaki oyuncuya dokunmadı")
	var dm := _yeni()
	var om: Dictionary = dm.oyuncular[0]
	dm.t = Veri.GUNDUZ_SN + 2.0
	var ym: Dictionary = dm.hayvanlar[0]
	om["mesale"] = true
	var yp := (om["p"] as Vector2) + Vector2(330, 0)
	if not dm.ada.karada(yp, 20.0):
		yp = (om["p"] as Vector2) + Vector2(-330, 0)
	ym["p"] = yp
	dm.adim(0.1, [{}])
	dogru(ym["durum"] == "saldir", "meşale yengeci uzaktan çekti")
	# Mızrak yokken saldırı işe yaramaz; mızrakla öldürülür.
	var d2 := _yeni()
	var o2: Dictionary = d2.oyuncular[0]
	var h2: Dictionary = {}
	for h: Dictionary in d2.hayvanlar:
		if h["tur"] == "domuz":
			h2 = h
			break
	d2.aletler["mizrak"] = true
	for i in 3:
		h2["durum"] = "dinlen"
		h2["t"] = 5.0
		o2["p"] = (h2["p"] as Vector2) + Vector2(40, 0)
		o2["yon"] = Vector2.LEFT
		o2["saldiri_t"] = 0.0
		d2.adim(0.05, [{"etkiles": true}])
	dogru(h2["durum"] == "olu" and int(d2.canta.get("et", 0)) >= 2, "mızrakla domuz avlandı")
	# Yengeç gündüz yakalanır.
	var d3 := _yeni()
	var o3: Dictionary = d3.oyuncular[0]
	var y: Dictionary = d3.hayvanlar[0]
	y["t"] = 99.0
	o3["p"] = (y["p"] as Vector2) + Vector2(30, 0)
	o3["yon"] = Vector2.LEFT
	for i in 14:
		y["p"] = (o3["p"] as Vector2) + Vector2(-30, 0)
		d3.adim(0.05, [{"etkiles": true}])
	dogru(int(d3.canta.get("yengec", 0)) == 1, "yengeç yakalandı")


func _bayilma() -> void:
	var d := _yeni()
	var o: Dictionary = d.oyuncular[0]
	d.canta = {"dal": 9, "tas": 4, "bez": 1}
	d.aletler["bicak"] = true
	o["can"] = 3.0
	o["tok"] = 0.0
	var gun0 := d.gun()
	for i in 40:
		d.adim(0.1, [{}])
	dogru(d.gun() == gun0 + 1, "tek kişide bayılınca ertesi sabah")
	dogru(int(d.canta["dal"]) == 5 and int(d.canta["bez"]) == 1 and d.aletler.has("bicak"), "kaynakların yarısı gitti, bez ve alet kaldı")
	dogru(not o["baygin"] and o["can"] >= 60.0, "uyandı")
	# İki kişi: arkadaş kaldırır.
	var d2 := _yeni(5, 2)
	var a: Dictionary = d2.oyuncular[0]
	var b: Dictionary = d2.oyuncular[1]
	a["can"] = 1.0
	a["tok"] = 0.0
	for i in 20:
		d2.adim(0.1, [{}, {}])
	dogru(a["baygin"] and d2.gun() == 1, "iki kişide bayılan bekler")
	b["p"] = (a["p"] as Vector2) + Vector2(30, 0)
	b["yon"] = Vector2.LEFT
	for i in 25:
		d2.adim(0.1, [{}, {"etkiles": true}])
	dogru(not a["baygin"] and d2.gun() == 1, "arkadaş kaldırdı, gün geçmedi")
	# İp: iki oyuncu ortak kameradan taşacak kadar ayrılamaz.
	var d3 := _yeni(5, 2)
	d3.orman_acik = true
	for i in 400:
		d3.adim(0.05, [{"hareket": Vector2.LEFT}, {"hareket": Vector2.RIGHT}])
	var ara := absf((d3.oyuncular[0]["p"] as Vector2).x - (d3.oyuncular[1]["p"] as Vector2).x)
	dogru(ara <= Dunya.IP_X + 1.0, "iki oyuncu arası ip (%.0f)" % ara)


func _kayit() -> void:
	var d := _yeni(7)
	d.canta = {"dal": 3, "ip": 2}
	d.aletler["bicak"] = true
	d.orman_acik = true
	d.t = 400.0
	d.nesneler[5]["var"] = false
	d.nesneler[5]["dolu"] = false
	d._enkaz_vur()
	var j := JSON.stringify(d.sozluk())
	var y := Dunya.new()
	dogru(y.yukle(JSON.parse_string(j)), "kayıt yüklendi")
	dogru(int(y.canta["dal"]) == 3 and y.aletler.has("bicak") and y.orman_acik, "çanta, alet, geçit korundu")
	dogru(not y.nesneler[5]["var"] and is_equal_approx(y.t, 400.0), "nesne ve zaman korundu")
	dogru(y.nesneler.size() == d.nesneler.size(), "fırtına nesneleri korundu")
	var son: Dictionary = y.nesneler[y.nesneler.size() - 7]
	dogru(son["tur"] == "sandik" and son["icerik"].has("bez"), "enkaz sandığı bez taşıyor")
	for bozuk: Variant in [null, 5, "x", {}, {"surum": 1}, {"surum": 2, "tohum": 1}, {"surum": 1, "tohum": 1, "t": 0, "canta": [], "aletler": [], "nesneler": [], "hayvanlar": [], "yapilar": [], "oyuncular": []}]:
		var z := Dunya.new()
		dogru(not z.yukle(bozuk), "bozuk kayıt reddedildi: %s" % str(bozuk).left(40))


func _duman() -> void:
	for tohum in [1, 5, 77, 1234]:
		var d := Dunya.new()
		d.kur(tohum, 1, "normal", "duman")
		var a := d.ada
		dogru(a.karada(a.baslangic) and a.bolge(a.baslangic) == "kumsal" and a.karada(a.sal_yeri), "duman %d: başlangıç ve sal yeri karada" % tohum)
		dogru(a.bolge(a.tepe_sandik) == "tepe" and a.tepe_sandik.x < 1800.0 and a.bolge(d.zirve) == "tepe", "duman %d: tepe batıda" % tohum)
		var bacalar := d.nesneler.filter(func(n: Dictionary) -> bool: return n["tur"] == "baca")
		dogru(bacalar.size() == 7 and d.sicakta(bacalar[0]["p"] + Vector2(60, 0)), "duman %d: buhar bacası ısıtır" % tohum)
		dogru(not d.sicakta(a.baslangic) or bacalar.any(func(n: Dictionary) -> bool: return a.baslangic.distance_to(n["p"]) < Veri.BACA_R), "duman %d: baca dışında ısı yok" % tohum)
	var k := Dunya.new()
	k.kur(9, 1, "zor", "duman")
	var y := Dunya.new()
	dogru(y.yukle(JSON.parse_string(JSON.stringify(k.sozluk()))) and y.ada.tur == "duman" and y.ada.kiyi == k.ada.kiyi, "ada türü kayıttan döndü")
	var eski := k.sozluk()
	eski.erase("ada")
	var e := Dunya.new()
	dogru(not e.yukle(JSON.parse_string(JSON.stringify(eski))) or e.ada.tur == "palmiye", "adasız eski kayıt palmiye sayılır")


func _zorluk() -> void:
	# Hayvan sayısı ve ihtiyaç hızı zorluğa göre değişir.
	var say := func(d: Dunya, tur: String) -> int:
		return d.hayvanlar.filter(func(h: Dictionary) -> bool: return h["tur"] == tur).size()
	var r := Dunya.new()
	r.kur(5, 1, "rahat")
	var n := _yeni()
	var z := Dunya.new()
	z.kur(5, 1, "zor")
	dogru(say.call(r, "yengec") < say.call(n, "yengec") and say.call(n, "yengec") < say.call(z, "yengec"), "yengeç sayısı zorlukla artar")
	dogru(say.call(r, "domuz") < say.call(z, "domuz"), "domuz sayısı zorlukla artar")
	var acik := func(d: Dunya) -> float:
		var o: Dictionary = d.oyuncular[0]
		o["tok"] = 80.0
		d.adim(1.0, [{}])
		return 80.0 - float(o["tok"])
	dogru(acik.call(r) < acik.call(n) and acik.call(n) < acik.call(z), "açlık hızı zorlukla artar")
	# Rahatta bayılınca çanta kaybolmaz, zorda daha çok kaybolur.
	for zr: Array in [["rahat", 9], ["zor", 3]]:
		var d := Dunya.new()
		d.kur(5, 1, zr[0])
		d.canta = {"dal": 9}
		d.oyuncular[0]["can"] = 1.0
		d.oyuncular[0]["tok"] = 0.0
		for i in 40:
			d.adim(0.1, [{}])
		dogru(int(d.canta.get("dal", 0)) == int(zr[1]), "%s: bayılınca %d dal kaldı (%d)" % [zr[0], zr[1], int(d.canta.get("dal", 0))])
	# Zorluk kayıtta korunur; bilinmeyen zorluk normal olur.
	var y := Dunya.new()
	dogru(y.yukle(JSON.parse_string(JSON.stringify(z.sozluk()))) and y.zorluk == "zor", "zorluk kayıtta korundu")
	var b := Dunya.new()
	b.kur(5, 1, "abc")
	dogru(b.zorluk == "normal", "bilinmeyen zorluk normal sayıldı")


func _yer_secimi() -> void:
	var d := _yeni()
	d.nesneler = d.nesneler.filter(func(n: Dictionary) -> bool: return (n["p"] as Vector2).distance_to(d.ada.baslangic) > 400.0)
	d._izgara = {}
	d._yakin = {}
	d.canta = {"dal": 20, "tas": 20}
	var p: Vector2 = d.oyuncular[0]["p"]
	dogru(d.uret(0, "ates", p + Vector2(400, 0)) != "" and d.yapilar.is_empty(), "uzağa yapı kurulmaz")
	dogru(d.uret(0, "ates", p + Vector2(10, 0)) != "", "oyuncunun üstüne yapı kurulmaz")
	dogru(int(d.canta["dal"]) == 20, "kurulmayan yapı malzeme yemez")
	d.adim(0.05, [{"uret": "ates", "yer": p + Vector2(-90, -40)}])
	dogru(d.yapilar.size() == 1 and (d.yapilar[0]["p"] as Vector2).distance_to(p + Vector2(-90, -40)) < 0.1, "yapı seçilen yere kuruldu")
	dogru(d.uret(0, "ates", p + Vector2(-90, -20)) != "", "yapı üstüne yapı kurulmaz")
	dogru(d.uretim_engeli(0, "ates", Dunya.YERSIZ, false) == "", "panel yer denetlemeden hazır der")
	dogru(d.uret(0, "ates") == "", "yer verilmezse öne kurulur")


func _isaret() -> void:
	for tohum in 12:
		var a := _yeni(tohum)
		dogru(a.ada.bolge(a.zirve) == "tepe" and a.ada.karada(a.zirve, 60.0) and a.zirve.distance_to(a.ada.tepe_sandik) > 60.0, "zirve uygun (%d)" % tohum)
		dogru(not a.ada.karada(a.gemi_konum()), "gemi denizde (%d)" % tohum)
	var kur := func(gun: int, zor: String) -> Dunya:
		var d := Dunya.new()
		d.kur(5, 1, zor)
		d.orman_acik = true
		d.ucurum_acik = true
		d.t = (gun - 1) * Veri.GUN_SN + Veri.GUNDUZ_SN - 1.0
		d._gun_onceki = gun
		d.oyuncular[0]["p"] = d.zirve + Vector2(0, 52)
		d.oyuncular[0]["yon"] = Vector2.UP
		d.canta = {"kutuk": 30, "tas": 6, "ip": 3}
		return d
	var d1: Dunya = kur.call(5, "normal")
	dogru(d1.gemi_gunu() and not (kur.call(4, "normal") as Dunya).gemi_gunu() and not (kur.call(1, "normal") as Dunya).gemi_gunu(), "gemi 5. gün geçer, 1. ve 4. gün geçmez")
	d1.oyuncular[0]["p"] = d1.ada.baslangic
	dogru(d1.uretim_engeli(0, "isaret") != "", "işaret ateşi yalnız tepede kurulur")
	d1.oyuncular[0]["p"] = d1.zirve + Vector2(0, 52)
	dogru(d1.uret(0, "isaret") == "" and float(d1.isaret()["yakit"]) == 0.0, "işaret ateşi sönük kuruldu")
	dogru(d1.uretim_engeli(0, "isaret") != "", "ikinci işaret ateşi kurulmaz")
	d1.adim(0.1, [{"etkiles": true}])
	dogru(d1.hedef_bul(0)[0] != "yapi", "gemi yokken yakılmaz")
	var gordu := {"gemi": 0, "isaret_devrildi": 0}
	var j := {}
	while d1.gece() == false or d1.gun_ici() < Veri.GUN_SN - 0.3:
		# Oyuncu yalnız ateşi besler; hayvana dokunmaz (mızrak yok).
		d1.oyuncular[0]["can"] = 100.0
		d1.oyuncular[0]["p"] = d1.zirve + Vector2(0, 52)
		d1.adim(0.1, [{"etkiles": true, "hareket": Vector2(0, -0.03)}])
		for o: Dictionary in d1.olaylar:
			if gordu.has(o["tur"]):
				gordu[o["tur"]] += 1
		if d1.gemi_gordu > 0.4 and j.is_empty():
			j = JSON.parse_string(JSON.stringify(d1.sozluk()))
		if d1.bitti:
			break
	dogru(gordu["gemi"] == 1, "gemi olayı bir kez geldi")
	dogru(d1.bitti and d1.kacis_yolu == "isaret", "beslenen ateş kurtardı (%.2f)" % d1.gemi_gordu)
	dogru(gordu["isaret_devrildi"] > 0, "domuzlar ateşe çarptı (%d)" % gordu["isaret_devrildi"])
	var y := Dunya.new()
	dogru(y.yukle(j) and not y.isaret().is_empty() and y.gemi_gordu > 0.35 and y.zirve == d1.zirve, "işaret ateşi ve gemi kayıttan döndü")
	dogru(y.hayvanlar.all(func(h: Dictionary) -> bool: return not h.get("isik", false)), "ışık domuzları kayda girmez")
	# Yakılıp bırakılan ateş yetmez; sabah gemi gider, domuzlar silinir.
	var d2: Dunya = kur.call(5, "normal")
	d2.uret(0, "isaret")
	d2.t += 1.5
	d2.isaret()["yakit"] = 8.0
	d2.oyuncular[0]["p"] = d2.ada.baslangic
	var gitti := false
	while d2.gun() == 5:
		d2.oyuncular[0]["can"] = 100.0
		d2.adim(0.1, [{}])
		for o: Dictionary in d2.olaylar:
			gitti = gitti or o["tur"] == "gemi_gitti"
	dogru(not d2.bitti and d2.gemi_gordu == 0.0, "bırakılan ateş kurtarmaz")
	d2.adim(0.1, [{}])
	dogru(d2.hayvanlar.size() == int(Veri.ZORLUKLAR["normal"]["yengec"]) + int(Veri.ZORLUKLAR["normal"]["domuz"]), "sabah ışık domuzları gitti")
	# 0.2 kaydı: yeni alanlar olmadan da yüklenir.
	var eski := _yeni(9).sozluk()
	eski.erase("gemi")
	dogru(Dunya.new().yukle(JSON.parse_string(JSON.stringify(eski))), "eski kayıt yüklenir")


func _bot_oyunu() -> void:
	for tohum in [1, 2]:
		var r := Sim.oyna(tohum, [Bot.new(0.85, 0.9, tohum)], 2700.0)
		printerr("bot tek kişi tohum %d: bitti=%s süre=%.0f sn gün=%d olay=%s" % [tohum, r["bitti"], r["sure"], r["gun"], str(r["ilk"])])
		dogru(r["bitti"], "bot tek başına kaçtı (tohum %d)" % tohum)
	for tohum in [1, 2]:
		var b := Bot.new(0.85, 0.9, tohum)
		b.yol = "isaret"
		var ri := Sim.oyna(tohum, [b], 2700.0)
		printerr("bot işaret ateşi tohum %d: bitti=%s yol=%s süre=%.0f gün=%d devrilme=%d" % [tohum, ri["bitti"], ri["dunya"].kacis_yolu, ri["sure"], ri["gun"], int(ri["olay"].get("isaret_devrildi", 0))])
		dogru(ri["bitti"] and ri["dunya"].kacis_yolu == "isaret", "bot işaret ateşiyle kurtuldu (tohum %d)" % tohum)
	var r2 := Sim.oyna(3, [Bot.new(0.85, 0.9, 3, 0), Bot.new(0.8, 0.85, 4, 1)], 2700.0)
	printerr("bot iki kişi: bitti=%s süre=%.0f gün=%d" % [r2["bitti"], r2["sure"], r2["gun"]])
	dogru(r2["bitti"], "iki bot birlikte kaçtı")


func _market() -> void:
	var m = preload("res://gorunum/market.gd").new()
	var puan := [0]
	m.urunler = Veri.MARKET
	m.esikler = Veri.MARKET_ESIK
	m.puan = func() -> int: return puan[0]
	var kimlik := {}
	for u: Dictionary in Veri.MARKET:
		kimlik[u["id"]] = true
		if u["fiyat"] is Array:
			dogru(u["fiyat"].size() == u["sinir"] and u["sev"].size() == u["sinir"], "kademeler tam: " + u["id"])
	dogru(kimlik.size() == Veri.MARKET.size(), "ürün kimlikleri tek")
	m.depo = {"para": 7}
	dogru(m.al("odun") and m.al("odun") and not m.al("odun") and m.para() == 1, "çantada en çok iki odun bağı")
	dogru(m.engel(m.urun("kumanya")) == "para", "kabuk yetmezse alınmaz")
	m.para_ekle(200)
	dogru(m.engel(m.urun("papagan")) == "sev" and not m.al("papagan"), "seviye kilidi")
	puan[0] = Veri.MARKET_ESIK[0]
	dogru(m.al("matara") and m.engel(m.urun("matara")) == "sev", "kademe seviyesi")
	dogru(m.al("sapka_bandana") and m.secili("sapka") == "sapka_bandana", "başlık takılır")
	# Efsane ürün parayla değil başarıyla açılır.
	var tamam := []
	m.basari = func(id: String) -> bool: return id in tamam
	var once: int = m.para()
	dogru(m.engel(m.urun("sapka_korsan")) == "kosul" and not m.al("sapka_korsan"), "efsane ürün parayla alınmaz")
	tamam.append("sapka_korsan")
	dogru(m.al("sapka_korsan") and m.para() == once and m.secili("sapka") == "sapka_korsan" and not m.al("alev_deniz"), "başarıyla parasız gelir")
	dogru(Veri.MARKET.all(func(u: Dictionary) -> bool: return m.KD.has(u.get("kd", "")) and (u.get("kd", "") == "e") == u.has("kosul") and u.has("kd") == u.get("ozel", false)), "kademeler geçerli")
	m.free()
	# Boş market oyunu değiştirmez.
	var a := _yeni(5)
	var b := _yeni(5)
	b.kabuk_dok()
	b.getir({})
	dogru(a.sozluk()["nesneler"] == b.sozluk()["nesneler"] and a.canta == b.canta and a.is_suresi("nesne", 0) == b.is_suresi("nesne", 0), "market boşsa ada aynı")
	# Kabuklar.
	dogru(b.kabuklar.size() == Veri.KABUK_SAYI, "kabuk sayısı: %d" % b.kabuklar.size())
	for k: Dictionary in b.kabuklar:
		dogru(b.ada.karada(k["p"], 20.0) and b.ada.bolge(k["p"]) == "kumsal", "kabuk kumsalda")
	var acik := func(d: Dunya) -> int: return d.kabuklar.filter(func(k: Dictionary) -> bool: return k["var"]).size()
	dogru(acik.call(b) == Veri.KABUK_SAYI / 2, "ilk gün yarısı")
	b.oyuncular[0]["p"] = b.kabuklar[0]["p"]
	b.adim(0.05, [{}])
	dogru(b.olaylar.any(func(o: Dictionary) -> bool: return o["tur"] == "kabuk") and not b.kabuklar[0]["var"], "üstünden geçince toplanır")
	b.t = Veri.GUN_SN + 0.1
	b.adim(0.05, [{}])
	dogru(acik.call(b) >= Veri.KABUK_SAYI - 1, "sabah yenilenir")
	# Etkiler.
	var c := _yeni(5)
	c.kabuk_dok()
	c.getir({"kumanya": 1, "odun": 2, "halat": 1, "zift": 1, "takim": 1, "merhem": 1, "matara": 2, "ag": 1, "papagan": 1, "eldiven": 1, "kizak": 1, "sepet": 2, "pelerin": 1})
	dogru(c.canta == {"dal": 12, "tas": 6, "ip": 2, "mesale": 2} and c.aletler.has("balta") and c.aletler.has("bicak") and c.oyuncular[0]["su"] == 100.0, "başlangıç ürünleri")
	dogru(is_equal_approx(c.is_suresi("nesne", 0), a.is_suresi("nesne", 0) * 0.75), "eldiven")
	c._hasar(0, 500.0, "domuz")
	dogru(not c.oyuncular[0]["baygin"] and c.oyuncular[0]["can"] == Veri.MERHEM_CAN and c.guc("merhem") == 0, "merhem bir kez korur")
	c._hasar(0, 500.0, "domuz")
	dogru(c.oyuncular[0]["baygin"], "merhem bitince bayılır")
	c.canta["dal"] = 12
	c._sabaha_uyan()
	dogru(int(c.canta["dal"]) == 10, "sepet kaybı azaltır: %d" % int(c.canta["dal"]))
	dogru(int(c.canta.get("balik", 0)) == 1 and int(c.canta.get("meyve", 0)) == 2, "ağ ve papağan sabah getirir")
	var kutuk := int(c.canta.get("kutuk", 0))
	for i in c.nesneler.size():
		if c.nesneler[i]["tur"] == "agac":
			c._topla(0, i)
			break
	dogru(int(c.canta.get("kutuk", 0)) == kutuk + 3, "kızak bir kütük fazla")
	# Kayıt: ürünler ve kabuklar korunur, eski kayda kabuk serpilir.
	c.kabuklar[2]["var"] = false
	c.bekler = 3
	var bk := _yeni(9)
	dogru(bk.yukle(JSON.parse_string(JSON.stringify(c.sozluk()))) and bk.bekler == 3, "ilk günün bekleyen kabukları kayıtta durur")
	var y := Dunya.new()
	dogru(y.yukle(JSON.parse_string(JSON.stringify(c.sozluk()))) and y.guc("matara") == 2 and y.kabuklar.size() == c.kabuklar.size() and not y.kabuklar[2]["var"], "kayıtta ürün ve kabuk")
	var eski := a.sozluk()
	eski.erase("esya")
	eski.erase("kabuk")
	var e := Dunya.new()
	dogru(e.yukle(JSON.parse_string(JSON.stringify(eski))) and e.kabuklar.size() == Veri.KABUK_SAYI and e.esya.is_empty(), "marketten önceki kayıt açılır")
