# Maçın akışı ve xG yarışı (0.22.0, Gelişim Defteri G129): godot --headless --path km3 -s dene/macakisi_dene.gd
# 3B maçta 15 dakikalık altı dönemin baskı/xG/şut/gol kaydı; dönemlerin toplamı maçın toplamına eşit; raporda MAÇIN AKIŞI
# (TR/EN); gösterim maçında kayıt yok; lig: 3B maç xG'si kaydedilir, kulüp raporu ve arşivde görünür, Verilerimi sil siler.
extends SceneTree
func _init() -> void:
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var hata := 0
	var oran_top := []
	for m in 4:
		seed(11 + m)
		var L: Array = v.ligler[m].takimlar
		var M = Mac.new(Taktik.kadro_kur(L[0], "tr"), Taktik.kadro_kur(L[2 + m], "tr"), 4, 1, false)
		M.T[0].human = false
		for i in 60 * 60 * 8:
			M.step(1.0 / 60.0)
			if M.state == "over": break
		var xg := [0.0, 0.0]; var sut := [0, 0]; var gol := [0, 0]; var dolu := 0
		for a in M.akis:
			for t in 2: xg[t] += a.xg[t]; sut[t] += a.sut[t]; gol[t] += a.gol[t]
			if a.bs[0] + a.bs[1] > 0.5: dolu += 1
		print("maç %d  %d-%d  xG %.2f-%.2f  şut %d-%d  dolu dönem %d" % [m, M.T[0].score, M.T[1].score, M.ist.xg[0], M.ist.xg[1], M.ist.sut[0], M.ist.sut[1], dolu])
		if absf(xg[0] - M.ist.xg[0]) > .001 or absf(xg[1] - M.ist.xg[1]) > .001: hata += 1; print("HATA: dönem xG toplamı")
		if sut[0] != M.ist.sut[0] or sut[1] != M.ist.sut[1]: hata += 1; print("HATA: dönem şut toplamı")
		if gol[0] != M.T[0].score or gol[1] != M.T[1].score: hata += 1; print("HATA: dönem gol toplamı ", gol)
		if dolu != 6: hata += 1; print("HATA: altı dönemin hepsi dolmalı")
		var A: Dictionary = M.akis_ozet(0); var B: Dictionary = M.akis_ozet(1)
		if absf(float(A.o) + float(B.o) - 1.0) > .001: hata += 1; print("HATA: baskı payları")
		oran_top.append(float(A.o))
		Dil.en = false
		var r: String = M.rapor_metni(0)
		print(r.substr(r.find("MAÇIN AKIŞI"), 900)) if m == 0 else null
		for k in ["MAÇIN AKIŞI", "0–15'", "75–90'", "xG yarışı:", "En baskılı dönem", "█"]:
			if r.find(k) < 0: hata += 1; print("HATA: raporda yok: ", k)
		if r.find("MAÇIN AKIŞI") > r.find("NOTLAR"): hata += 1; print("HATA: akış notlardan sonra")
		var g := 0
		for x in r.split("\n"):
			if x.begins_with("  ") and x.find("'") > 0 and x.find("xG ") > 0: g += x.count("⚽")
		if g != M.T[0].score + M.T[1].score: hata += 1; print("HATA: akışta gol işareti ", g)
		Dil.en = true
		var e: String = M.rapor_metni(1)
		for k in ["xG race:", "Most dominant spell", "shots"]:
			if e.find(k) < 0: hata += 1; print("HATA: EN raporda yok: ", k)
		if e.find("·  şut ") >= 0 or e.find("yarışı") >= 0 or e.find("baskılı") >= 0: hata += 1; print("HATA: EN raporda Türkçe")
		Dil.en = false
	# çubuk
	if Mac.baski_cubugu(0.6) != "██████░░░░": hata += 1; print("HATA: çubuk ", Mac.baski_cubugu(0.6))
	if Mac.baski_cubugu(0.0).count("█") != 0 or Mac.baski_cubugu(1.0).count("░") != 0: hata += 1
	# rakip kale önünde top tutmak daha çok baskı
	var M0 = Mac.new(Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"), Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr"), 4, 1, false)
	var gy: float = M0.goal_y_of(0)
	if not (M0.baski_agirlik(0, gy) > M0.baski_agirlik(0, Mac.PL / 2) and M0.baski_agirlik(0, Mac.PL / 2) > M0.baski_agirlik(0, Mac.PL - gy)): hata += 1; print("HATA: baskı ağırlığı")
	# gösterim maçında kayıt yok
	var G = Mac.new(Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"), Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr"), 4, 1, true)
	for i in 60 * 60: G.step(1.0 / 60.0)
	var gs := 0.0
	for a in G.akis: gs += a.bs[0] + a.bs[1] + a.xg[0] + a.xg[1]
	if gs > 0.0: hata += 1; print("HATA: gösterimde akış yazıldı")
	# lig
	var Lg := Lig.new(v); Lg.sil(); Lg.yeni_sezon(0, 2)
	if Lg.xg_sezon()[4] != 0: hata += 1
	if Lg.kulup_raporu().any(func(x): return str(x[1]).begins_with("xG")): hata += 1; print("HATA: maçsız xG satırı")
	Lg.kullanici_sonuc(2, 0, [], [], null, [], [1.4, 0.6])
	Lg.kullanici_sonuc(0, 1, [], [], null, [], [1.9, 0.5])
	Lg.kullanici_sonuc(1, 1)   # xG'siz (simüle) maç sayılmaz
	var X := Lg.xg_sezon()
	print("lig xG ", X, "  ", Lg.xg_yorum())
	if X[4] != 2 or absf(X[0] - 3.3) > .01 or absf(X[1] - 1.1) > .01 or X[2] != 2 or X[3] != 1: hata += 1; print("HATA: sezon xG")
	if int(Lg.xg_maclari()[0][0]) != 1 or int(Lg.xg_maclari()[1][0]) != 2: hata += 1; print("HATA: hafta")
	var kr := Lg.kulup_raporu().filter(func(x): return str(x[1]).begins_with("xG"))
	if kr.size() != 1 or str(kr[0][2]).find("3.3 - 1.1") < 0: hata += 1; print("HATA: kulüp raporu ", kr)
	if Lg.xg_yorum().find("harcanıyor") < 0: hata += 1; print("HATA: yorum ", Lg.xg_yorum())
	Dil.en = true
	if Lg.xg_yorum().find("going begging") < 0 or Lg.kulup_raporu().filter(func(x): return str(x[1]).begins_with("xG · for")).size() != 1: hata += 1; print("HATA: EN")
	Dil.en = false
	# kayıt + yeni sezon + arşiv
	var L2 := Lig.new(v)
	if L2.xg_sezon()[4] != 2: hata += 1; print("HATA: kayıttan okunmadı")
	while not L2.bitti(): L2.kullanici_sonuc(1, 0)
	L2.sonraki_sezon()
	if L2.xg_sezon()[4] != 0: hata += 1; print("HATA: yeni sezonda sıfırlanmadı")
	var ar := L2.arsiv_raporu().filter(func(x): return str(x[1]).begins_with("xG"))
	if ar.size() != 1: hata += 1; print("HATA: arşivde xG yok")
	# eski kayıt (xgm yok) çökmez
	L2.d.erase("xgm"); L2.d.tarih[0].erase("xg")
	if L2.xg_sezon()[4] != 0 or L2.arsiv_raporu().is_empty(): hata += 1
	# Verilerimi sil
	L2.kullanici_sonuc(1, 0, [], [], null, [], [1.0, 1.0]); L2.sil()
	if FileAccess.file_exists(Lig.KAYIT) or Lig.new(v).xg_sezon()[4] != 0: hata += 1; print("HATA: silinmedi")
	print("oranlar ", oran_top)
	print("macakisi " + ("TAMAM" if hata == 0 else "HATA") + " hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
