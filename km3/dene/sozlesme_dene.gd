# Sözleşmeler denemesi (0.30.0): godot --headless --path km3 -s dene/sozlesme_dene.gd
# Bitişler gerçek kariyer verisinden (kiralıklar dahil), maaşların toplamı maaş bütçesi; menü satırları TR/EN; masada yalnız bu
# ve gelecek sezon bitenler; teklif koşulları (zam, imza parası, kalıcı alımda bonservis); kabul → bitiş + zam + kasa + gider;
# ret → o sezon masaya dönmez; kasa yetmezse imza yok; ön sözleşme ara dönemde bir kez; sezon sonunda kiralık döner, reddeden ve
# ön sözleşmeli ayrılır, ilk 11'i yardımcı dener, kadro 16'nın altına düşmez; ayrılanlar kadroda ve 3B maçta yok, ön sözleşmeli
# yeni kulübünde; zamlar maaş giderine; haberler TR/EN; Tam Sürüm kilidi; kayıt, yeni sezona taşınma, eski kayıt, silme.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var kabul := 0; var ret := 0; var kir_top := 0; var on_top := 0; var ayr_top := 0; var oto_top := 0
	for lt in [[0, 0], [0, 7], [1, 3], [1, 12], [2, 5], [3, 1], [4, 9], [5, 2]]:
		Dil.en = false
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		var Z := L.sozlesmeler()
		_h(Z.size() >= 18, "kadro küçük: %d" % Z.size())
		var top := 0.0
		for x in Z:
			top += float(x.maas)
			_h(int(x.bit) >= 1 and int(x.bit) <= 5, "bitiş aralık dışı: %s %d" % [x.n, int(x.bit)])
			if bool(x.kir): _h(int(x.bit) == 1, "kiralık bitişi 1 değil")
		kir_top += Z.filter(func(x): return bool(x.kir)).size()
		_h(absf(top - L.maas_butcesi()) < .01, "maaş toplamı bütçe değil: %.2f / %.2f" % [top, L.maas_butcesi()])
		_h(Z.any(func(x): return int(x.bit) == 1), "bu sezon biten yok (%s)" % L.takim(L.biz()).ad)
		# menü
		var si := L.satirlar().find("Sözleşmeler")
		_h(si > L.satirlar().find("Transfer") and si < L.satirlar().find("Kurul"), "Sözleşmeler satırı yerinde değil")
		_h(L.satir_metni(si) == "Sözleşmeler", "TR satır")
		_h(L.satirlar().find("Sözleşme öner") < 0, "görünüm kapalıyken Sözleşme öner")
		L.bas(si); _h(L.gorunum == "sozlesme", "görünüm")
		var S := L.satirlar()
		_h(S[si + 1] == "Sözleşme" and S[si + 2] == "Teklif" and S[si + 3] == "Sözleşme öner", "masa satırları: " + str(S.slice(si, si + 4)))
		var M := L.sz_masada()
		_h(M.all(func(x): return int(x.bit) <= 2), "masada uzun sözleşmeli")
		_h(L.satir_metni(si + 2, true).begins_with("‹  Teklif:  Standart +%15"), "TR teklif: " + L.satir_metni(si + 2, true))
		L.kay(si + 2, 1); _h(L.sz_tek == 1, "teklif kaydırma")
		Dil.en = true
		_h(L.satir_metni(si + 2) == "Offer:  Generous +35%", "EN teklif: " + L.satir_metni(si + 2))
		_h(L.satir_metni(si + 3).begins_with("Offer contract") or L.satir_metni(si + 3).begins_with("Make it permanent"), "EN öner: " + L.satir_metni(si + 3))
		_h(L.sozlesme_raporu().any(func(r): return r[0] == "b" and "CONTRACT TABLE" in str(r[1])), "EN rapor")
		Dil.en = false
		_h(L.sozlesme_raporu().any(func(r): return r[0] == "b" and "SÖZLEŞME MASASI" in str(r[1])), "TR rapor")
		_h(L.kulup_raporu().any(func(r): return str(r[1]) == "Sözleşmeler"), "kulüp raporunda yok")
		# cömert teklif daha olası
		var x0: Dictionary = M[0]
		_h(L.sz_sans(x0, 1) >= L.sz_sans(x0, 0), "cömert şans düşük")
		var k0 := L.sz_kosul(x0, 1)
		_h(float(k0.maas) > float(x0.maas) and absf(float(k0.imza) - float(k0.maas) * .5) < .001 and int(k0.bit) == 1 + Lig.SZ_SURE, "koşullar")
		if bool(x0.kir): _h(float(k0.bedel) > 0.0, "kalıcı alımda bonservis yok")
		# kasa yetmiyor
		L.d.kasa = 0.0; L.sz_sec = 0
		_h(not L.sozlesme_oner() and "Kasa yetmiyor" in L.mesaj, "kasa yetmiyor")
		# hepsine teklif
		L.d.kasa = 1000.0
		var n0 := M.size()
		for _i in n0:
			var x := L.sz_secili()
			if x.is_empty(): break
			var ad := str(x.n); var k := L.sz_kosul(x)
			var kasa0 := L.kasa(); var si0 := L.mal("si")
			_h(L.sozlesme_oner(), "teklif yapılamadı")
			if L.d.get("sz", {}).has(ad):
				kabul += 1
				_h(int(L.d.sz[ad]) == int(k.bit) and absf(kasa0 - L.kasa() - float(k.imza) - float(k.bedel)) < .01 and L.mal("si") > si0, "kabul kaydı")
				_h(not L.sozlesmeler().filter(func(y): return str(y.n) == ad)[0].kir, "kalıcı alındı ama kiralık")
			else:
				ret += 1
				_h(int(L.d.szr[ad]) == 1 and absf(kasa0 - L.kasa()) < .001, "ret kaydı")
			_h(not L.sz_masada().any(func(y): return str(y.n) == ad), "teklif yapılan masada kaldı")
		_h(L.sz_masada().is_empty(), "masa boşalmadı")
		if L.sz_zam_toplam() > 0.0:
			var w := int(L.d.hafta); var m0 := L.mal("m")
			L.hafta_bitir()
			_h(absf(L.mal("m") - m0 - (L.maas_butcesi() + L.sz_zam_toplam()) / L.hafta_sayisi()) < .05, "zam maaş giderine yansımadı")
		_h(not L.haberler(40).is_empty() and L.haber_haftalari()[0][1].any(func(h): return "Sözleşme" in str(h[0]) or "reddetti" in str(h[0]) or "kalıcı" in str(h[0]) or "bonservis" in str(h[0])), "sözleşme haberi yok")
		# ara dönem: ön sözleşme bir kez
		var u := L.ara_bas_hafta(); var hedef := u if u >= 0 else L.hafta_sayisi() / 2
		while int(L.d.hafta) < hedef: L.hafta_bitir()
		_h(int(L.d.get("szow", 0)) == 1, "ön sözleşme turu yapılmadı")
		var O: Dictionary = L.d.get("szo", {}).duplicate()
		on_top += O.size()
		L._sz_on_sozlesme(); _h((L.d.get("szo", {}) as Dictionary).size() == O.size(), "ön sözleşme iki kez")
		for ad in O: _h(not L.sz_masada().any(func(y): return str(y.n) == ad), "ön sözleşmeli masada")
		# Tam Sürüm kilidi
		TamSurum.magaza = "test"; TamSurum.alindi = false
		if L.tam_kilit():
			var b0: int = (L.d.get("szu", []) as Array).size()
			L.gorunum = "sozlesme"
			var j := L.satirlar().find("Sözleşme öner")
			if j >= 0: L.bas(j); _h((L.d.get("szu", []) as Array).size() == b0, "kilitliyken imza")
		TamSurum.magaza = ""
		# sezon sonu
		while not L.bitti(): L.hafta_bitir()
		var once := L._sz_kadro().size()
		var bit: Array = L.sozlesmeler().filter(func(y): return int(y.bit) <= 1)
		var kirlar: Array = bit.filter(func(y): return bool(y.kir)).map(func(y): return str(y.n))
		var ilk := L._ilk11_adlar()
		L.sonraki_sezon()
		_h(int(L.d.sezon) == 2, "yeni sezon")
		var Y: Array = L.d.get("szy", [])
		_h(Y.size() == bit.size(), "sezon sonu özeti eksik %d/%d" % [Y.size(), bit.size()])
		var giden: Array = L.serbestler().map(func(y): return str(y.n))
		for kn in kirlar: _h(giden.has(kn), "kiralık dönmedi: " + kn)
		for ad in O: _h(giden.has(ad), "ön sözleşmeli kaldı: " + ad)
		for y in Y:
			if str(y[1]) == "oto": oto_top += 1; _h(int(L.d.sz[str(y[0])]) == 1 + Lig.SZ_SURE, "oto bitiş")
			if str(y[1]) == "ser": _h(not ilk.has(str(y[0])), "ilk 11'den serbest bırakıldı")
		ayr_top += giden.size()
		_h(L._sz_kadro().size() == once - giden.size(), "kadro sayısı")
		_h(L._sz_kadro().size() >= Lig.SZ_KADRO, "kadro 16 altı")
		var K := L._kadro(true)
		for o in K.get("oy", []) + K.get("yedek", []): _h(not giden.has(str(o.n)), "ayrılan kadroda: " + str(o.n))
		for kn in giden: _h(not L.sozlesmeler().any(func(y): return str(y.n) == kn), "ayrılan sözleşme listesinde")
		_h(L.sozlesmeler().all(func(y): return int(y.bit) >= 2), "yeni sezonda süresi geçmiş sözleşme")
		# ön sözleşmeli yeni kulübünde
		for g in L.serbestler():
			var kid := str(g.get("kid", ""))
			if kid == "": continue
			var ki := -1
			for i in (L.d.takimlar as Array).size():
				if str(L.takim(i).id) == kid: ki = i
			if ki >= 0: _h(L.alinanlar_ek(ki).any(func(a): return str(a[1]) == str(g.n)), "ön sözleşmeli yeni kulübünde yok")
		Dil.en = true
		var hb := L.sozlesme_haberleri(0)
		_h(hb.size() == Y.size() and hb.all(func(t): return str(t).begins_with("Summer:")), "EN yaz haberleri")
		Dil.en = false
		# kayıt ve yeniden yükleme
		L.kaydet()
		var L2 := Lig.new(veri); L2.yukle()
		var es := true
		for ad in L.d.get("sz", {}): es = es and int(L2.d.sz.get(ad, -1)) == int(L.d.sz[ad])
		_h(es and L2.serbestler().size() == L.serbestler().size(), "kayıt")
		_h(L2.sozlesmeler().size() == L.sozlesmeler().size(), "kayıttan sözleşme listesi")
		# Verilerimi sil
		L.sil(); _h(not L.var_mi() and L.sozlesmeler().is_empty() and not FileAccess.file_exists(Lig.KAYIT), "silme")
	print("kabul=%d ret=%d kiralık=%d ön=%d ayrılan=%d oto=%d" % [kabul, ret, kir_top, on_top, ayr_top, oto_top])
	_h(kabul >= 3 and ret >= 1, "kabul/ret dağılımı")
	_h(kir_top >= 1 and on_top >= 1, "kiralık ya da ön sözleşme hiç yok")
	# hiç dokunmayan oyuncu: ön sözleşmeler gelir, yardımcı ilk 11'i dener, kadro 16'nın altına düşmez
	var on2 := 0; var oto2 := 0; var ser2 := 0
	for lt in [[0, 2], [0, 11], [1, 6], [2, 9], [3, 4], [4, 1]]:
		var L := Lig.new(veri); L.sil(); L.yeni_sezon(lt[0], lt[1])
		while not L.bitti(): L.hafta_bitir()
		on2 += (L.d.get("szo", {}) as Dictionary).size()
		var ilk := L._ilk11_adlar()
		L.sonraki_sezon()
		for y in L.d.get("szy", []):
			if str(y[1]) == "oto": oto2 += 1; _h(float(y[3]) > 0.0, "oto imza parası")
			if str(y[1]) == "ser": ser2 += 1; _h(not ilk.has(str(y[0])), "ilk 11'den serbest")
		_h(L._sz_kadro().size() >= Lig.SZ_KADRO, "kadro 16 altı (dokunmayan)")
		var imz := 0.0
		for y in L.d.get("szy", []): imz += float(y[3]) if str(y[1]) == "oto" else 0.0
		_h(absf(L.mal("si") - imz) < .01, "yaz imza paraları yeni sezonun giderinde değil")
		# ikinci sezon da döner
		while not L.bitti(): L.hafta_bitir()
		L.sonraki_sezon(); _h(int(L.d.sezon) == 3 and L.sozlesmeler().all(func(y): return int(y.bit) >= 3), "üçüncü sezon")
		L.sil()
	print("dokunmayan: ön=%d oto=%d serbest=%d" % [on2, oto2, ser2])
	_h(on2 >= 1 and oto2 >= 1 and ser2 >= 1, "dokunmayan dağılımı")
	# eski kayıt (sözleşme alanları yok) açılır
	var L3 := Lig.new(veri); L3.sil(); L3.yeni_sezon(0, 5); L3.kaydet()
	var L4 := Lig.new(veri); L4.yukle(); _h(L4.var_mi() and not L4.sozlesmeler().is_empty() and not L4.sozlesme_raporu().is_empty(), "eski kayıt")
	L4.hafta_bitir(); L4.sil()
	print("hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
