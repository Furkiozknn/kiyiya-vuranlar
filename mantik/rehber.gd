class_name Rehber
## Oyuncuya "sıradaki adım" önerisi: kısa hedef metni ve ilgili tarif. Arayüz bunu hedef kartında gösterir.


static func siradaki(d: Dunya) -> Dictionary:
	if d.bitti:
		return {"metin": "Kurtuldun!", "tarif": ""}
	if not d.aletler.has("bicak"):
		return {"metin": "Kıyıdan dal ve taş topla, taş bıçak yap", "tarif": "bicak"}
	if not _yapi(d, "ates"):
		return {"metin": "Geceden önce kamp ateşi kur", "tarif": "ates"}
	if not d.orman_acik:
		return {"metin": "Ormana giden sık sarmaşığı bıçakla kes", "tarif": ""}
	if not d.aletler.has("balta"):
		return {"metin": "Ormanda lif topla, balta yap", "tarif": "balta"}
	if not _yapi(d, "su_kabi"):
		return {"metin": "Yağmur toplayıcı kur (ya da dereden iç)", "tarif": "su_kabi"}
	if not _yapi(d, "barinak"):
		return {"metin": "Ağaç kes, barınak kur: gece güvende uyu", "tarif": "barinak"}
	if not d.ucurum_acik:
		return {"metin": "Uçurumun dibine ip merdiven kur", "tarif": "merdiven"}
	var isaret := d.isaret()
	if d.gemi_var() and not isaret.is_empty():
		if float(isaret["yakit"]) <= 0.0:
			return {"metin": "Gemi geçiyor! İşaret ateşini kütükle yak", "tarif": ""}
		return {"metin": "Ateşi söndürme: kütük at, domuzları uzak tut", "tarif": ""}
	if d.gemi_gunu() and not isaret.is_empty():
		return {"metin": "Bu gece gemi geçiyor: en az 6 kütük topla, tepeye çık (%d/6)" % mini(6, int(d.canta.get("kutuk", 0))), "tarif": ""}
	for n: Dictionary in d.nesneler:
		if n["tur"] == "sandik" and not n.get("enkaz", false) and not n.get("gunluk", false) and not n["acik"]:
			return {"metin": "Tepedeki eski sandığı aç", "tarif": ""}
	if int(d.canta.get("bez", 0)) < 2:
		for n: Dictionary in d.nesneler:
			if n["tur"] == "sandik" and n.get("enkaz", false) and not n["acik"]:
				return {"metin": "Fırtına kıyıya bir sandık attı: bul ve aç", "tarif": ""}
		if isaret.is_empty():
			return {"metin": "Sala bir bez daha lazım: fırtına getirir. Ya da tepede işaret ateşi kur, gemiyi çağır", "tarif": "isaret"}
		return {"metin": "Bir yelken bezi daha lazım: fırtına gecesi kıyıya enkaz vurur", "tarif": ""}
	if int(d.canta.get("erzak", 0)) < 1:
		if not d.aletler.has("mizrak"):
			return {"metin": "Yol erzağı için av lazım: mızrak yap", "tarif": "mizrak"}
		if not d.aletler.has("olta"):
			return {"metin": "Yol erzağı için balık lazım: olta yap", "tarif": "olta"}
		return {"metin": "Domuz avla, balık tut, ateşte pişir: yol erzağı", "tarif": "erzak"}
	return {"metin": "Sal yerinde salı kur ve kaç", "tarif": "sal"}


static func _yapi(d: Dunya, tur: String) -> bool:
	for y: Dictionary in d.yapilar:
		if y["tur"] == tur:
			return true
	return false
