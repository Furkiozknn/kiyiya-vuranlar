class_name Sim
## Botlarla bir oyunu baştan sona oynatır ve ölçer.

static func oyna(tohum: int, botlar: Array, sinir_sn: float = 2400.0, dt: float = 0.1) -> Dictionary:
	var d := Dunya.new()
	d.kur(tohum, botlar.size())
	var olay_say := {}
	var ilk := {}
	while not d.bitti and d.t < sinir_sn:
		var girdiler: Array = []
		for b: Bot in botlar:
			girdiler.append(b.girdi(d, dt))
		d.adim(dt, girdiler)
		for o: Dictionary in d.olaylar:
			var k: String = o["tur"]
			olay_say[k] = int(olay_say.get(k, 0)) + 1
			if k == "uretti":
				var a := "uret_" + str(o["tarif"])
				if not ilk.has(a):
					ilk[a] = d.t
			elif not ilk.has(k):
				ilk[k] = d.t
	return {"dunya": d, "bitti": d.bitti, "sure": d.t, "gun": d.gun(), "olay": olay_say, "ilk": ilk, "ist": d.ist}
