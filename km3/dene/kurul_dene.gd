# Yönetim kurulu toplantısı denemesi (0.20.0): godot --headless --path km3 -s dene/kurul_dene.gd
# Toplantı yalnız sezon başı ve devre arasında açık, dönem başına tek istek; menü satırları TR/EN; beş üye (başkan
# camiadan, ötekiler kurmaca), oylama kuralı (başkan ×2); kabul: bütçe kasaya ve gelire, tesis/akademi seviyesi ve
# bedeli; tesis zindelik ve sakatlığa, akademi gençlere yansır; güvenoyu ve ret güvene; kasa yetmezse yatırım yok;
# raporlar, haberler TR/EN; Tam Sürüm kilidi devre arasında; kayıt, yeni sezona taşınma, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var kabul := 0; var ret := 0
	for lt in [[0, 15], [0, 3], [0, 9], [1, 10], [5, 7], [2, 4], [3, 2]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		_h(L.kurul_acik(), "sezon başında toplantı kapalı")
		var U := L.kurul_uyeleri()
		_h(U.size() == 5, "üye sayısı")
		if L.baskan()[0] != "": _h(str(U[0].n) == L.baskan()[0], "başkan camiadan değil")
		var adlar := {}
		for u in U: adlar[str(u.n)] = true
		_h(adlar.size() == 5, "aynı adlı üye")
		_h(L.satirlar().find("Kurula sun") < 0, "görünüm kapalıyken Kurula sun")
		var ki := L.satirlar().find("Kurul")
		_h(ki > L.satirlar().find("Transfer"), "Kurul satırı yok/yerinde değil")
		_h(L.satir_metni(ki) == "Yönetim kurulu", "TR satır: " + L.satir_metni(ki))
		L.bas(ki); _h(L.gorunum == "kurul", "görünüm")
		var S := L.satirlar()
		_h(S[ki + 1] == "İstek" and S[ki + 2] == "Kurula sun", "istek satırları: " + str(S))
		_h(L.satir_metni(ki + 1, true) == "‹  İstek:  Transfer bütçesi  ›", "TR istek: " + L.satir_metni(ki + 1, true))
		L.kay(ki + 1, 1); _h(L.kurul_istek() == 1, "istek kaydırma")
		Dil.en = true
		_h(L.satir_metni(ki + 1) == "Request:  Training facilities", "EN istek: " + L.satir_metni(ki + 1))
		_h(L.satir_metni(ki + 2) == "Put to the board" and L.satir_metni(ki) == "Puan durumu", "EN satırlar")
		_h(L.kurul_raporu().any(func(r): return r[0] == "n" and "One request per meeting" in str(r[1])), "EN not")
		Dil.en = false
		var R := L.kurul_raporu()
		_h(R.any(func(r): return r[1] == "KURULUN NABZI"), "nabız başlığı")
		_h(R.filter(func(r): return r[0] == "s" and " · " in str(r[1]) and str(r[2]).trim_suffix(" (×2)") in ["destek", "çekimser", "karşı"]).size() == 5, "beş üyenin tutumu")
		# oylama kuralı
		_h(Lig.oy_sonucu([2, 2, 0, 0, 1]), "başkan ×2 + 1 destek, 2 karşı → kabul")
		_h(not Lig.oy_sonucu([0, 2, 2, 1, 1]), "başkan karşı, 2 destek → ret")
		_h(not Lig.oy_sonucu([1, 2, 1, 1, 1]), "1 destek → ret")
		_h(Lig.oy_sonucu([1, 2, 2, 2, 0]), "3 destek 1 karşı → kabul")
		# bütçe isteği (kabul olsun diye güveni yükselt: kurul_puan güvene bakar)
		var i0 := L.kurul_istek()
		var oy := L.kurul_oylari(i0)
		var ks := L.kasa(); var g0 := L.guven()
		var ok := L.kurul_sun()
		_h(ok == Lig.oy_sonucu(oy), "sonuç önizlemeyle aynı değil")
		_h(not L.kurul_acik(), "istekten sonra toplantı hâlâ açık")
		_h(L.satirlar().find("Kurula sun") < 0, "istekten sonra Kurula sun satırı")
		if ok:
			kabul += 1
			_h(L.tesis() == 1, "tesis seviyesi")
			_h(absf(L.kasa() - (ks - L.maas_butcesi() * Lig.KURUL_TESIS)) < .01, "tesis bedeli kasadan")
			_h(absf(L.mal("ky") - L.maas_butcesi() * Lig.KURUL_TESIS) < .01, "yatırım gideri")
			# tesis etkisi: zindelik +1/hafta, sakatlık çarpanı
			var z := L.zindelik(); L.d.ant = 4; var sc := L.sakat_carpan(); L.d.tes = 0; var sc0 := L.sakat_carpan(); L.d.tes = 1; L.d.ant = 0
			_h(absf(sc / sc0 - .94) < .001, "tesis sakatlık çarpanı")
			L.d.zin = 60; L._antrenman_isle(); _h(L.zindelik() == 63, "tesis zindelik: %d" % L.zindelik()); L.d.zin = z
		else:
			ret += 1
			_h(L.tesis() == 0 and absf(L.kasa() - ks) < .001, "ret: kasa/tesis değişmemeli")
			_h(L.kurul_guven() < 0.0, "ret güveni düşürmeli")
		_h(L.kurul_kararlari().size() == 1, "karar kaydı")
		var w := maxi(0, int(L.kurul_kararlari()[0].h) - 1)
		var HB := L.kurul_haberleri(w)
		_h(HB.size() == 1 and "Yönetim kurulu" in str(HB[0]), "TR haber")
		Dil.en = true; _h("Board meeting" in str(L.kurul_haberleri(w)[0]), "EN haber"); Dil.en = false
		_h(L.kulup_raporu().any(func(r): return r[1] == "Yönetim kurulu"), "kulüp raporunda kurul")
		# kayıt
		var L2 := Lig.new(veri); L2.yukle()
		_h(L2.kurul_kararlari().size() == 1 and L2.tesis() == L.tesis(), "kayıt")
		# yaz dönemi bitsin, toplantı kapalı; devre arası açık
		while L.transfer_donemi() == 1: L.hafta_bitir()
		_h(not L.kurul_acik(), "dönem dışında açık")
		while int(L.d.hafta) < L.ara_bas_hafta(): L.hafta_bitir()
		_h(L.kurul_acik(), "devre arası toplantı kapalı")
		# haberler hafta listesinde
		_h(L.haber_haftalari().any(func(x): return (x[1] as Array).any(func(y): return "Yönetim kurulu" in str(y[0]))), "haber listesinde kurul yok")
		# Tam Sürüm kilidi: devre arasında sunulamaz
		TamSurum.magaza = "sahte"; TamSurum.alindi = false
		L.d.sinir38 = L.toplam_hafta()   # 38 kuralı: ücretsiz haftalar bitmiş kayıt
		if L.gorunum != "kurul": L.bas(L.satirlar().find("Kurul"))
		_h(L.tam_kilit(), "kilit")
		var si := L.satirlar().find("Kurula sun")
		if si >= 0: L.bas(si)
		_h(L.kurul_kararlari().size() == 1, "kilitliyken kurula sunuldu")
		TamSurum.alindi = true
		# akademi: kasa yetmezse yatırım yok
		L.kur_sec = L.kurul_istekleri().find(2)
		L.d.kasa = 0.0
		_h(not L.kurul_sun() and L.kurul_kararlari().size() == 1 and "Kasa yetmiyor" in L.mesaj, "kasa yetmiyor")
		# güvenoyu: güveni yükselt ki kabul edilsin
		L.d.kasa = 1000.0
		L.kur_sec = L.kurul_istekleri().find(3)
		var g1 := L.guven()
		var ok3 := L.kurul_sun()
		if ok3: _h(L.guven() >= mini(99, g1 + 3), "güvenoyu güveni artırmalı")
		else: _h(L.guven() < g1 or g1 <= 5, "ret güveni düşürmeli (güvenoyu)")
		TamSurum.magaza = ""; TamSurum.alindi = false
		# yeni sezon: tesis/akademi taşınır, kararlar arşivde ama bu sezonun değil
		var tes := L.tesis(); var aka := L.akademi()
		while not L.bitti(): L.hafta_bitir()
		L.sonraki_sezon()
		_h(L.tesis() == tes and L.akademi() == aka, "yatırımlar yeni sezona taşınmadı")
		_h(L.kurul_kararlari().is_empty() and (L.d.get("kur", []) as Array).size() >= 2, "kararlar arşivi")
		_h(L.kurul_acik() and L.kurul_guven() == 0.0, "yeni sezonda toplantı açık, güven etkisi sıfır")
		# akademi etkisi: seviye 1'de +1 genç
		L.d.aka = 1; var once: int = L.altyapi().size(); L._altyapi_gelir()
		var gelen := L.altyapi().size() - once
		_h(gelen == (5 if L.baskan()[1] == Lig.TARZ.altyapici else 4), "akademi genç sayısı: %d" % gelen)
		# en üst seviye: istek listesinde yok
		L.d.tes = 2; _h(not L.kurul_istekleri().has(1), "tesis en üstteyken istek listesinde")
		# Verilerimi sil
		L.sil(); _h(not L.var_mi() and L.kurul_kararlari().is_empty() and L.tesis() == 0, "silme")
		_h(not FileAccess.file_exists(Lig.KAYIT), "kayıt dosyası silinmedi")
	print("kabul=%d ret=%d" % [kabul, ret])
	_h(kabul >= 1, "hiç kabul yok")
	# eski kayıt (kurul alanları yok) açılır
	var L3 := Lig.new(veri); L3.sil(); L3.yeni_sezon(0, 5); L3.d.erase("tes"); L3.d.erase("kur"); L3.kaydet()
	var L4 := Lig.new(veri); L4.yukle(); _h(L4.var_mi() and L4.tesis() == 0 and L4.kurul_acik() and not L4.kurul_raporu().is_empty(), "eski kayıt")
	L4.hafta_bitir(); L4.sil()
	print("hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
