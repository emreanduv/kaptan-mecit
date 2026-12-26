# FM2010 maç ekranı paketi (G149, CBM 4.28'den otomatik çapraz derç, 19 Ara 2026): godot --headless --path km3 -s dene/fm_mac_dene.gd
# 1) Canlı puan durumu: başlama vuruşunda oynatılan öteki maçların sonucu maç bitince aynen işlenir; 90. dakikadaki canlı
#    tablo, hafta işlendikten sonraki gerçek tabloyla birebir aynıdır; 0. dakikada yalnız 0-0'lar sayılır.
# 2) Anlatım: maç boyunca cümle üretir, aynı cümleyi art arda söylemez, motorun sonucuna dokunmaz.
# 3) Zaman çizgisi için kartlar dakikalı yazılır.
extends SceneTree

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var hata := 0
	# ---- 1) canlı puan durumu ----
	var L := Lig.new(veri)
	L.sil(); L.yeni_sezon(0, 0)
	for i in 3: L.haftayi_simule()
	var once: Array = L.tablo().map(func(r): return [r.i, r.P])
	L.canli_hazirla()
	var T0: Array = L.canli_tablo(0, 0, 0)
	var oynanan0 := 0
	for r in T0: oynanan0 += int(r.O)
	var n: int = (L.d.takimlar as Array).size()
	if oynanan0 != 4 * n: hata += 1; print("HATA: 0. dakikada her takım 4 maç oynamış sayılmalı: ", oynanan0, " / ", 4 * n)
	var T90: Array = L.canli_tablo(90, 2, 1)
	var sim: Dictionary = L._canli_bu_hafta().duplicate(true)
	if sim.size() < 2: hata += 1; print("HATA: öteki maçlar oynatılmadı")
	L.kullanici_sonuc(2, 1)
	var sonra: Array = L.tablo()
	var ayni := T90.size() == sonra.size()
	for k in mini(T90.size(), sonra.size()):
		if int(T90[k].i) != int(sonra[k].i) or int(T90[k].P) != int(sonra[k].P) or int(T90[k].Av) != int(sonra[k].Av): ayni = false
	if not ayni: hata += 1; print("HATA: 90. dakikanın canlı tablosu haftanın gerçek sonucuyla aynı değil")
	var h: Array = L.d.fikstur[int(L.d.hafta) - 1]
	for j in h.size():
		if sim.has(str(j)) and (int(h[j][2]) != int(sim[str(j)][0]) or int(h[j][3]) != int(sim[str(j)][1])): hata += 1; print("HATA: maç ", j, " sonucu değişti")
	if L.d.has("canli"): hata += 1; print("HATA: hafta işlendikten sonra canlı sonuçlar silinmeli")
	print("canlı tablo: önce %d takım, 90. dk ile hafta sonu aynı: %s, öteki maç %d" % [once.size(), ayni, sim.size()])
	L.sil()
	# ---- 2) anlatım + 3) dakikalı kartlar ----
	seed(7)
	var M = Mac.new(Taktik.kadro_kur(veri.ligler[0].takimlar[0], "tr"), Taktik.kadro_kur(veri.ligler[0].takimlar[3], "tr"), 4, 1, false)
	M.T[0].human = false
	var A := Anlatim.new(M)
	var cumle := 0; var tekrar := 0; var son := ""
	for _i in 60 * 60 * 8:
		M.step(1.0 / 60.0)
		for o in M.olaylar:
			if str(o[0]) == "gol": A.olay("gol", int(o[1]))
		M.olaylar.clear()
		var y := A.tik(1.0 / 60.0)
		if y != "":
			cumle += 1
			if y == son: tekrar += 1
			son = y
		if M.state == "over": break
	print("anlatım: %d cümle, art arda tekrar %d, skor %d-%d" % [cumle, tekrar, M.T[0].score, M.T[1].score])
	if cumle < 15: hata += 1; print("HATA: anlatım çok az cümle üretti")
	if tekrar > 0: hata += 1; print("HATA: aynı cümle art arda")
	for k in M.kartlar:
		if (k as Array).size() < 4 or int(k[3]) < 1: hata += 1; print("HATA: kartta dakika yok: ", k)
	print("fm_mac " + ("TAMAM" if hata == 0 else "HATA"))
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
