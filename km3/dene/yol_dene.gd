extends SceneTree
# 1923 Yolu: 1923 maçın hepsinde rakip var ve kendi kulübümüz değil, yol güçlenerek ilerler, zorluk 38 ve 760'ta artar, 1923. maç en
# güçlü kulübe karşı final; galibiyet ilerletir, yenilgi aynı maçta bırakır, beraberlikte penaltılar; kayıt/yükleme; 38 kuralı (sahte mağaza).
func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri)
	var hata := 0
	var H := Yol.havuz(L.veri)
	if H.size() < 400: hata += 1; print("HATA havuz küçük ", H.size())
	for ben in [L.yol_adaylar()[0], L.yol_adaylar()[L.yol_adaylar().size() - 1], L.yol_adaylar()[200]]:
		var onceki := -1.0; var toplam_ilk := 0.0; var toplam_son := 0.0
		for i in Yol.TOPLAM:
			var r := Yol.rakip(L.veri, ben, i)
			if Yol.ayni(r, ben): hata += 1; print("HATA kendi kulübü ", i)
			var t := L.kupa_takim(r)
			if t.is_empty(): hata += 1; print("HATA rakip yok ", i, r)
			var g := 0.0
			for x in H:
				if Yol.ayni(x, r): g = float(x[2])
			if i < 100: toplam_ilk += g
			if i >= Yol.TOPLAM - 100: toplam_son += g
		if toplam_son <= toplam_ilk: hata += 1; print("HATA yol güçlenmiyor")
		var fin := Yol.rakip(L.veri, ben, Yol.TOPLAM - 1)
		var en_guclu: Array = H[H.size() - 1] if not Yol.ayni(H[H.size() - 1], ben) else H[H.size() - 2]
		if not Yol.ayni(fin, en_guclu): hata += 1; print("HATA final en güçlüye karşı değil")
	if Yol.zorluk(0) != 0 or Yol.zorluk(37) != 0 or Yol.zorluk(38) != 1 or Yol.zorluk(759) != 1 or Yol.zorluk(760) != 2 or Yol.zorluk(1922) != 2: hata += 1; print("HATA zorluk")
	# sonuçlar
	L.yol_basla(L.yol_adaylar()[10])
	var m1 := L.yol_sonuc(2, 0)
	if int(L.yol.i) != 1: hata += 1; print("HATA galibiyet ilerletmedi")
	L.yol_sonuc(0, 1)
	if int(L.yol.i) != 1: hata += 1; print("HATA yenilgi ilerletti")
	var once := int(L.yol.i); var m3 := L.yol_sonuc(1, 1)
	var pen: Array = L.yol.son[0]
	if (int(pen[4]) > int(pen[5])) != (int(L.yol.i) == once + 1): hata += 1; print("HATA penaltı sonucu")
	print("  mesajlar: ", m1, " | ", m3)
	# kayıt / yükleme
	L.yol_kaydet(); var i_kayit := int(L.yol.i)
	var L2 := Lig.new(veri); L2.yukle()
	if not L2.yol_var() or int(L2.yol.i) != i_kayit: hata += 1; print("HATA kayıt/yükleme")
	# sona kadar simülasyon kısa yol: 1921'den başla, finali geç
	L.yol.i = Yol.TOPLAM - 1
	var g := 0
	while not L.yol_bitti() and g < 400: L.yol_sonuc(3, 0); g += 1
	if not L.yol_bitti(): hata += 1; print("HATA final bitmedi")
	L.kip = "yol"
	print("  bitince satırlar: ", L.satirlar())
	if not L.satirlar().has("Yeni yol"): hata += 1; print("HATA yeni yol satırı yok")
	# 38 kuralı: sahte mağazada ilk 38 maç açık, 39. maçta kilit
	TamSurum.baslat("sahte"); TamSurum.alindi = false
	L.yol = {}; L.yol_basla(L.yol_adaylar()[0])
	for i in 38:
		if L.yol_kilit(): hata += 1; print("HATA ", i + 1, ". maç kilitli"); break
		L.yol_sonuc(5, 0)
	if not L.yol_kilit(): hata += 1; print("HATA 39. maç kilitli değil")
	print("  kilitte satırlar: ", L.satirlar(), " · ", L.kilit_metni())
	if not L.satirlar().has("TAM SÜRÜM") or L.satirlar().has("MAÇA ÇIK"): hata += 1; print("HATA kilit satırları")
	if L.bas(0) != "tam_al" and L.satirlar()[0] == "TAM SÜRÜM": pass
	TamSurum.alindi = true
	if L.yol_kilit(): hata += 1; print("HATA satın alınca kilit kalktı mı")
	L._birak_onay = Time.get_ticks_msec() / 1000.0
	L.bas(L.satirlar().find("Yolu bırak"))
	if not L.yol_var(): hata += 1; print("HATA başka modun onayı yolu sildi")
	else:
		L.bas(L.satirlar().find("Yolu bırak"))
		if L.yol_var() or FileAccess.file_exists(Yol.KAYIT): hata += 1; print("HATA ikinci basış yolu silmedi")
	TamSurum.alindi = false; TamSurum.magaza = ""
	# menü satırları ve metinler
	L.yol = {}; L.kip = "lig"
	if not L.satirlar().has("1923 Yolu"): hata += 1; print("HATA lig kurulumunda 1923 Yolu yok")
	L.kip = "yol"
	for k in L.satirlar().size(): print("  ", L.satir_metni(k, k == 0))
	L.yol_basla(L.yol_adaylar()[0])
	L.verileri_sil()
	if FileAccess.file_exists(Yol.KAYIT): hata += 1; print("HATA verilerimi sil yolu silmedi")
	print("YOL DENEMESİ: ", "TAMAM" if hata == 0 else "HATA %d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit()
