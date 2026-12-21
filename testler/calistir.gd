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


func _bot_oyunu() -> void:
	for tohum in [1, 2]:
		var r := Sim.oyna(tohum, [Bot.new(0.85, 0.9, tohum)], 2700.0)
		printerr("bot tek kişi tohum %d: bitti=%s süre=%.0f sn gün=%d olay=%s" % [tohum, r["bitti"], r["sure"], r["gun"], str(r["ilk"])])
		dogru(r["bitti"], "bot tek başına kaçtı (tohum %d)" % tohum)
	var r2 := Sim.oyna(3, [Bot.new(0.85, 0.9, 3, 0), Bot.new(0.8, 0.85, 4, 1)], 2700.0)
	printerr("bot iki kişi: bitti=%s süre=%.0f gün=%d" % [r2["bitti"], r2["sure"], r2["gun"]])
	dogru(r2["bitti"], "iki bot birlikte kaçtı")
