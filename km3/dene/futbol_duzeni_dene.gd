# Futbolun düzeni denemesi (G59): godot --headless --path km3 -s dene/futbol_duzeni_dene.gd
# Hakem kadrosu ve ataması (sertlik → kart), VAR tartışması ve şikâyet, kırmızı karta itiraz (tahkim), genel kurul (oy, kural, kalıcılık,
# yayın geliri / kırmızı kart / VAR / yabancı hakem etkileri), manşet ve köşe yazısı, medya baskısı, TR/EN.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _init() -> void:
	TamSurum.magaza = ""
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 5)
	var H := L.hakemler()
	_h(H.size() == 14, "hakem sayısı")
	var adlar := {}
	for h in H: adlar[str(h[0])] = true; _h(float(h[1]) >= .75 and float(h[1]) <= 1.35, "sertlik")
	_h(adlar.size() >= 12, "hakem adları tekrar ediyor")
	print("hakemler: ", H.slice(0, 4).map(func(h): return h[0]))
	_h(L.hakem(0) == L.hakem(0) and not L.hakem(0).is_empty(), "atama kararlı değil")
	_h(L.rakip_raporu().any(func(x): return str(x[1]) == "Hakem"), "rakip raporunda hakem yok")
	# sertlik kart sayısını değiştirir (aynı tohumla)
	var say := func(sert: float) -> int:
		var t := 0
		for k in 400:
			var rng := RandomNumberGenerator.new(); rng.seed = k
			L._hakem_on[str(L.lig_veri().id)] = H.map(func(h): return [h[0], sert, h[2]])
			t += L._sim_kartlar(rng).size()
		return t
	var az: int = say.call(.75); var cok: int = say.call(1.35)
	L._hakem_on.clear()
	print("kart: sakin hakem %d · sert hakem %d (400 maç)" % [az, cok])
	_h(cok > az * 1.4, "sertlik kartı etkilemiyor")
	# sezon: VAR tartışmaları, manşet, köşe yazısı
	var tart := 0; var sik_ok := false; var itiraz_ok := false; var kurul_ok := false
	while not L.bitti():
		if L.genel_kurul_acik():
			_h(L.satirlar().has("Genel kurul: evet") and L.gundem_metni() != "", "genel kurul satırı")
			print("gündem: ", L.gundem_metni())
			L.bas(L.satirlar().find("Genel kurul: evet")); kurul_ok = true
			_h(not L.genel_kurul_acik() and L.mesaj.begins_with("Genel kurul"), "oy kullanılamadı: " + L.mesaj)
			print(L.mesaj)
		if L.var_sikayet_acik() and not sik_ok:
			var i := L.satirlar().find("VAR'ı şikâyet et"); _h(i >= 0, "şikâyet satırı")
			L.bas(i); sik_ok = true; _h(not L.var_sikayet_acik(), "iki kez şikâyet"); print("şikâyet: ", L.mesaj)
		if not L.itiraz_adaylari().is_empty() and not itiraz_ok:
			var ad: String = L.itiraz_adaylari()[0]; var c0 := L.ceza_kalan(ad)
			L.bas(L.satirlar().find("Cezaya itiraz et")); itiraz_ok = true
			_h(L.ceza_kalan(ad) == c0 or L.ceza_kalan(ad) == c0 - 1, "itiraz cezayı bozdu")
			_h(L.itiraz_adaylari().is_empty(), "aynı cezaya iki itiraz"); print("itiraz: ", L.mesaj)
		L.haftayi_simule()
	for x in L.d.get("fd", []):
		if str(x[1]) == "var": tart += 1
	var man := (L.d.fd as Array).filter(func(x): return str(x[1]) == "man").size()
	var kose := (L.d.fd as Array).filter(func(x): return str(x[1]) == "kose").size()
	print("sezon: VAR tartışması %d · manşet %d · köşe yazısı %d · medya baskısı %d" % [tart, man, kose, L.medya_baskisi()])
	_h(tart >= 1 and tart <= 20, "VAR tartışması sayısı ölçüsüz")
	_h(kose >= 6, "köşe yazısı az")
	_h(kurul_ok, "genel kurul hiç açılmadı")
	_h(L.haber_haftalari().any(func(hw): return (hw[1] as Array).any(func(x): return str(x[0]).contains("yazdı"))), "köşe yazısı haberlerde yok")
	_h(L.kulup_raporu().any(func(x): return str(x[1]) == "Medya baskısı"), "kulüp raporunda medya")
	# itirazı zorla dene (bu sezon kırmızı gelmediyse)
	if not itiraz_ok:
		L.d.kartg = (L.d.kartg as Array).filter(func(g): return int(g[0]) != int(L.d.hafta))   # bu haftanın gerçek kırmızısı (rastgele) zorlanan denemeyi bozmasın
		L.d.ceza["X. Test"] = 2; L.d.kartg.append([int(L.d.hafta), "X. Test", "K", 2])
		_h(L.itiraz_adaylari() == ["X. Test"], "itiraz adayı"); L.itiraz_et()
		# itiraz gerçekten işlendi mi: kayıt düşüldü, sonuç federasyon akışında, ceza sonuca göre (kabul 1, ret 2)
		var son: Array = (L.d.fd as Array)[-1]
		_h((L.d.get("itiraz", []) as Array).has("X. Test|%d|%d" % [int(L.d.sezon), int(L.d.hafta)]), "itiraz kaydı yok")
		_h(str(son[1]) == "itiraz" and str(son[2][0]) == "X. Test", "itiraz federasyon akışında yok")
		if str(son[1]) == "itiraz": _h(L.ceza_kalan("X. Test") == (1 if bool(son[2][1]) else 2), "itiraz sonucu cezaya yansımadı")
		_h(not L.itiraz_adaylari().has("X. Test"), "itiraz edilen oyuncu yine aday")
	# kural kalıcılığı ve etkileri
	var gi: String = str((L.d.kural_oy as Dictionary).keys()[0])
	print("karar: ", L.d.kural_oy, " kurallar: ", L.kurallar_metni())
	L.d.kural = {"yayin": true, "kirmizi": true, "var": true}
	L.sonraki_sezon()
	_h(L.kural("yayin") and L.kural("kirmizi") and L.d.kural_oy.has(gi), "kurallar yeni sezona geçmedi")
	_h(L._gundem_i() >= 0 and str(Lig.GUNDEM[L._gundem_i()][0]) != gi, "aynı gündem tekrar")
	var n: int = (L.d.takimlar as Array).size()
	_h(L.yayin_ucret_k() == 1.0 and absf(L.yayin_sira_odemesi(1) - L.yayin_sira_odemesi(n)) < .001, "eşit dağıtım kuralı yayın ücreti/sıralamayı eşitlemedi")
	L.d.kural = {}
	_h(L.yayin_sira_odemesi(1) > L.yayin_sira_odemesi(n) * 5.0, "sıralama ödemesi kademeli değil")
	L.d.kural = {"yayin": true, "kirmizi": true, "var": true}
	# kırmızı → 3 maç
	var bas := (L.d.get("ceza", {}) as Dictionary).duplicate()
	L._mac_kartlari = [[0, "Y. Deneme", "K"]]; var rng := RandomNumberGenerator.new(); rng.seed = 1
	L._disiplin_isle(rng)
	_h(L.ceza_kalan("Y. Deneme") == 3, "kural: kırmızı 3 maç değil (%d)" % L.ceza_kalan("Y. Deneme"))
	Dil.en = true
	_h(L.kurallar_metni().contains("broadcast"), "EN kurallar: " + L.kurallar_metni())
	Dil.en = false
	L.sil()
	print("futbol_duzeni_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
