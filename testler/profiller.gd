extends SceneTree
## YOL=isaret: botlar sal yerine işaret ateşiyle kaçmayı dener.
## 8 oyuncu profili + iki kişilik (2b): botlarla tam oyun, her biri 3 tohum.
## godot --headless --path . -s res://testler/profiller.gd

const PROFILLER := [
	["sıradan", [[0.6, 0.6]]],
	["acemi", [[0.35, 0.3]]],
	["hırslı", [[0.95, 0.95]]],
	["hikâye", [[0.5, 0.7]]],
	["keşifçi", [[0.6, 0.45]]],
	["harcayan", [[0.7, 0.4]]],
	["idareli", [[0.6, 0.85]]],
	["yayıncı", [[0.8, 0.7]]],
	["2b iki kişi", [[0.6, 0.6], [0.5, 0.5]]],
]
const YENI := ["uretti", "yeni_bolge", "kapi_acildi", "sandik", "enkaz", "kiyi_sandik", "sabah", "gece"]


func _init() -> void:
	# ZORLUK=rahat|zor ile başka zorlukta; PROFIL=acemi,hırslı ile süzgeç.
	var zorluk := OS.get_environment("ZORLUK")
	if zorluk == "":
		zorluk = "normal"
	var suzgec := OS.get_environment("PROFIL").split(",", false)
	print("Zorluk: ", zorluk)
	for pr: Array in PROFILLER:
		if not suzgec.is_empty() and not (pr[0] in suzgec):
			continue
		var satir: Array = []
		for tohum in [11, 12, 13]:
			var botlar: Array = []
			for k in (pr[1] as Array).size():
				var ba: Array = pr[1][k]
				var bot := Bot.new(ba[0], ba[1], tohum * 7 + k, k)
				if OS.get_environment("YOL") == "isaret":
					bot.yol = "isaret"
				botlar.append(bot)
			var d := Dunya.new()
			d.kur(tohum, botlar.size(), zorluk, OS.get_environment("ADA"))
			var son_yeni := 0.0
			var en_bosluk := 0.0
			var hasar := 0.0
			var ilk_uretim := -1.0
			var tehlike := 0
			while not d.bitti and d.t < 2700.0:
				var g: Array = []
				for b: Bot in botlar:
					g.append(b.girdi(d, 0.1))
				d.adim(0.1, g)
				for o: Dictionary in d.olaylar:
					if o["tur"] in YENI:
						en_bosluk = maxf(en_bosluk, d.t - son_yeni)
						son_yeni = d.t
					if o["tur"] == "uretti" and ilk_uretim < 0.0:
						ilk_uretim = d.t
					if o["tur"] == "hasar":
						hasar += float(o["miktar"])
					if o["tur"] in ["toslama", "kiskac", "domuz_uyari"]:
						tehlike += 1
			satir.append("%s %4.1fdk gün%d bayılma%d hasar%d tehlike%d ilk_üretim%.0fsn en_uzun_boşluk%.0fsn" % [
				("KAÇTI(%s)" % d.kacis_yolu) if d.bitti else "kalmadı", d.t / 60.0, d.gun(), int(d.ist["bayilma"]), int(hasar), tehlike, ilk_uretim, en_bosluk])
		print("%s:" % pr[0])
		for s: String in satir:
			print("   ", s)
	quit()
