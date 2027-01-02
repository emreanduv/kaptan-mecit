# Başarı kredisi denemesi (KM 1.9; CBM 4.37 kariyer.js basariKredisi): godot --headless --path km3 -s dene/basari_kredisi_dene.gd
# Son üç sezonda iki şampiyonluk alan menajer ilk kötü sezonda kovulmaz ve sezon ortasında uyarılmaz; sezon sonunda son uyarı alır.
# Ertesi sezon kredi sayılmaz. Tek şampiyonluk, eski kulübün kupaları, dört sezon öncesi ve küme düşme korumaz. Eski kayıt (uy, kr yok) okunur.
extends SceneTree
var hata := 0
var veri: Dictionary
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _sonuc(L: Lig, a: int, y: int) -> void:
	for mc in L.d.fikstur[int(L.d.hafta)]:
		if int(mc[0]) == L.biz(): mc[2] = a; mc[3] = y
		elif int(mc[1]) == L.biz(): mc[2] = y; mc[3] = a
	L.hafta_bitir()

func _kur(sezon: int, gecmis: Array, kbas := 1) -> Lig:   # geçmiş: [sezon, sıra, hedef, lig adı ya da ""]
	var L := Lig.new(veri); L.sil(); L.is_hayati_acik = true
	var T: Array = veri.ligler[0].takimlar; var ti := 0
	for i in T.size():
		if int(T[i].str) > int(T[ti].str): ti = i
	L.yeni_sezon(0, ti, sezon)
	L.d.kbas = kbas
	L.d.tarih = gecmis.map(func(g): return {"s": g[0], "sira": g[1], "hs": g[2], "lg": str(veri.ligler[0].ad) if str(g[3]) == "" else str(g[3]), "kume": ""})
	return L

func _ust(L: Lig) -> void:   # düşme hattının üstünde ama hedefin gerisinde bitsin: kredinin düşmeyle karışmaması için
	L.d.hedef = L.d.hedef.duplicate(); L.d.hedef.s = 1

func _init() -> void:
	veri = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	var alt := ""; Lig.new(veri)   # alt ligler ("ust") yükleyicide işaretlenir
	for l in veri.ligler:
		if l.has("ust"): alt = str(l.ad); break
	_h(alt != "", "alt lig bulunamadı")
	# puanlar
	for x in [[[[1, 1, 1, ""], [2, 1, 1, ""]], 4], [[[3, 1, 1, ""]], 2], [[[1, 2, 6, ""], [2, 1, 1, ""]], 3], [[[2, 1, 5, ""]], 3], [[[1, 1, 1, alt], [2, 1, 1, alt]], 2], [[[1, 3, 6, ""]], 0]]:
		var P := _kur(4, x[0]); _h(P.basari_kredisi() == x[1], "puan %d, beklenen %d: %s" % [P.basari_kredisi(), x[1], str(x[0])])
	_h(_kur(5, [[1, 1, 1, ""], [2, 1, 1, ""]]).basari_kredisi() == 2, "dört sezon öncesi sayıldı")
	_h(_kur(4, [[1, 1, 1, ""], [2, 1, 1, ""]], 3).basari_kredisi() == 0, "eski kulübün şampiyonlukları sayıldı")
	for en in [false, true]:
		Dil.en = en
		# kredili menajer: sezon ortasında uyarı yok, sezon sonunda uyarı var, kovulma yok
		var L := _kur(3, [[1, 1, 1, ""], [2, 1, 1, ""]]); _ust(L)
		_h(L.kredi_var(), "iki şampiyonluk kredi vermedi")
		var n := L.hafta_sayisi()
		while not L.bitti():
			_sonuc(L, 0, 4)
			if not L.bitti(): _h(L.son_uyari().is_empty() and not L.issiz(), "kredili menajer sezon ortasında uyarıldı ya da kovuldu")
		_h(not L.issiz() and str(L.son_uyari().get("t", "")) == "sezon", "kredili menajer sezon sonunda uyarılmadı ya da kovuldu")
		_h(n > 6, "sezon kısa")
		# ertesi sezon: geçen sezon uyarıldı, kredi bitti
		L.uyari_an = -Lig.UYARI_BEKLE * 2; L.bas(0); L.sonraki_sezon()
		_h(L.basari_kredisi() >= 3 and not L.kredi_var(), "uyarıdan sonraki sezonda kredi sürüyor")
		while not L.issiz() and not L.bitti(): _sonuc(L, 0, 4)
		_h(L.issiz(), "uyarılı ikinci kötü sezonda kovulmadı")
		# süresi dolmuş ara uyarısıyla (eski kayıttan) gelen kredili menajer: düşmüyorsa kovulmaz, mektup nedeni yazar; düşüyorsa korumaz
		for dus in [true, false, false, false, false, false, false]:   # kura uymazsa yeniden; bir kez görülünce yeter
			if not dus and kredi_gorulen > (1 if en else 0): break
			var K := _kur(3, [[1, 1, 1, ""], [2, 1, 1, ""]]); _ust(K); K.is_hayati_acik = false
			while int(K.d.hafta) < n - 1:
				if dus: _sonuc(K, 0, 4)
				else: _sonuc(K, 1 if int(K.d.hafta) % 2 == 0 else 0, 0 if int(K.d.hafta) % 2 == 0 else 4)
			K.d.isu = 8; K.is_hayati_acik = true; K.d.sik_etki = 0
			var g0 := K.guven()
			_sonuc(K, 0, 4)
			if not dus and (K._dusuyor() or g0 >= Lig.IS_SEZON_KOV or K.sira_biz() == 1): continue   # bu kurada koşul oluşmadı
			if dus: _h(K._dusuyor() and K.issiz(), "küme düşen menajeri kredi korudu")
			else:
				_h(not K.issiz() and bool(K.son_uyari().get("kr", false)), "kredi sezon sonunda korumadı")
				_h(K.uyari_raporu().any(func(x): return str(x[1]).contains("one more season" if en else "bir sezon daha")), "mektupta kredi yazmıyor")
				kredi_gorulen += 1
		# kredisiz: aynı eski kayıt, tek şampiyonluk
		var T1 := _kur(3, [[2, 1, 1, ""]]); _ust(T1); T1.is_hayati_acik = false
		while int(T1.d.hafta) < n - 1: _sonuc(T1, 0, 4)
		T1.d.isu = 8; T1.is_hayati_acik = true; _sonuc(T1, 0, 4)
		_h(T1.issiz(), "tek şampiyonluk koruma sağladı")
		L.sil()
	_h(kredi_gorulen >= 2, "kredinin koruduğu sezon sonu hiç sınanmadı (%d)" % kredi_gorulen)
	print("kredi sezon sonunda görülen=%d" % kredi_gorulen)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
var kredi_gorulen := 0
