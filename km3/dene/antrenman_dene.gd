# Antrenman denemesi (0.14.0): godot --headless --path km3 -s dene/antrenman_dene.gd
# Haftalık antrenman programı (Dengeli/Hücum/Savunma/Yoğun/Dinlenme) ve zindelik: menü satırı, zindelik değişimi,
# güç/olasılık, simüle gol beklentisi, sakatlık riski, 3B kondisyon çarpanı, raporlar, haberler, kayıt, yeni sezon, silme, TR/EN.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _ortalama_gol(L: Lig, ant: int, z: int, n := 6000) -> Array:   # [attığımız, yediğimiz] ev sahibiyken
	L.d.ant = ant; L.d.zin = z
	var rng := RandomNumberGenerator.new(); rng.seed = 1923
	var rk := 1 if L.biz() != 1 else 2
	var a := 0; var y := 0
	for i in n:
		var s := L.sim_mac(L.biz(), rk, rng); a += s[0]; y += s[1]
	return [float(a) / n, float(y) / n]

func _sakatlik(L: Lig, ant: int, z: int, n := 4000) -> float:
	L.d.ant = ant; L.d.zin = z
	var rng := RandomNumberGenerator.new(); rng.seed = 1071
	var t := 0
	for i in n: t += L._sim_sakatlar(rng).size()
	return float(t) / n

func _init() -> void:
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L := Lig.new(veri); L.sil(); L.yeni_sezon(0, 3)
	_h(L.antrenman() == 0 and L.zindelik() == 85, "başlangıç: program %d zindelik %d" % [L.antrenman(), L.zindelik()])
	var ai := L.satirlar().find("Antrenman")
	_h(ai >= 0, "menüde Antrenman satırı yok")
	_h(L.satir_metni(ai, true) == "‹  Antrenman:  Dengeli  ›", "satır metni " + L.satir_metni(ai, true))
	L.kay(ai, 1); _h(L.antrenman() == 1, "kay → Hücum değil")
	L.bas(ai); _h(L.antrenman() == 2, "bas → Savunma değil")
	L.kay(ai, -1); L.kay(ai, -1); _h(L.antrenman() == 0, "geri → Dengeli değil")
	_h((L.d.get("antg", []) as Array).is_empty(), "aynı haftada Dengeli'ye dönünce haber kalmamalı: " + str(L.d.get("antg")))
	Dil.en = true
	L.kay(ai, 1)
	_h(Dil.cevir(L.satir_metni(ai, true)) == "‹  Training:  Attacking  ›", "EN satır " + Dil.cevir(L.satir_metni(ai, true)))
	var en_var := false
	for x in L.kulup_raporu(): if Dil.cevir(str(x[1])) == "Training · fitness": en_var = true; print("  EN kulüp raporu: ", x[2])
	_h(en_var, "EN kulüp raporunda Training · fitness yok")
	Dil.en = false
	L.kay(ai, -1)
	# Dengeli ≈88'de dengelenir
	for i in 6: L.haftayi_simule()
	_h(L.zindelik() == 88, "Dengeli 6 hafta sonra zindelik 88 değil: %d" % L.zindelik())
	var g0 := L._guc_m(L.biz())
	ai = L.satirlar().find("Antrenman")   # 0.24.0: ilk maçtan sonra Kamp satırı gider
	# Yoğun: güç artar, zindelik düşer
	L.kay(ai, 3)   # 0 → 3 Yoğun
	_h(L.antrenman() == 3, "Yoğun seçilmedi")
	var g1 := L._guc_m(L.biz())
	_h(g1 > g0 + 1.0, "Yoğun güç artırmadı %.2f → %.2f" % [g0, g1])
	var mc := L.sonraki_mac(); var ev := int(mc[0]) == L.biz()
	L.d.ant = 0; var p0: float = L.olasiliklar(int(mc[0]), int(mc[1]), true)[0 if ev else 2]
	L.d.ant = 3; var p1: float = L.olasiliklar(int(mc[0]), int(mc[1]), true)[0 if ev else 2]
	_h(p1 > p0, "Yoğun kazanma olasılığını artırmadı %.3f → %.3f" % [p0, p1])
	for i in 4: L.haftayi_simule()
	print("4 hafta Yoğun: zindelik ", L.zindelik(), " · ", Lig.zindelik_adi(L.zindelik()), " · sakatlık çarpanı %.2f" % L.sakat_carpan())
	_h(L.zindelik() == 52, "4 hafta Yoğun sonrası zindelik 52 değil: %d" % L.zindelik())
	_h(L.sakat_carpan() > 1.2, "yorgun takımda sakatlık çarpanı artmadı")
	var bek := false
	for x in L.kulup_raporu(): if "dinlenme haftası" in str(x[1]): bek = true
	_h(bek, "yorgun takımda SENDEN BEKLENENLER uyarısı yok")
	ai = L.satirlar().find("Antrenman")   # haftalar geçince menüye satır girip çıkabilir (G59 VAR şikâyeti / itiraz / genel kurul, İstek, Kamp…): sırayı yeniden bul
	L.kay(ai, 1)   # Yoğun → Dinlenme
	for i in 3: L.haftayi_simule()
	_h(L.zindelik() == 85, "3 hafta Dinlenme sonrası zindelik 85 değil: %d" % L.zindelik())
	# haberler
	var hb := 0
	for hw in L.haber_haftalari():
		for h in hw[1]:
			if "programı değişti" in str(h[0]): hb += 1; print("  hafta ", hw[0], ": ", h[0])
	_h(hb == 2, "haberlerde 2 program değişikliği olmalı, %d" % hb)
	# raporlar
	var rk_v := false; var kl_v := false
	for x in L.rakip_raporu(): if x[1] == "Antrenman · zindelik": rk_v = true
	for x in L.kulup_raporu(): if x[1] == "Antrenman · zindelik": kl_v = true; print("  kulüp raporu: ", x[2])
	_h(rk_v and kl_v, "raporda antrenman satırı yok")
	# simüle gol beklentisi
	var k := L.d.duplicate(true)
	var D := _ortalama_gol(L, 0, 85); var H := _ortalama_gol(L, 1, 85); var S := _ortalama_gol(L, 2, 85)
	print("gol (attık · yedik)  Dengeli %.2f·%.2f  Hücum %.2f·%.2f  Savunma %.2f·%.2f" % [D[0], D[1], H[0], H[1], S[0], S[1]])
	_h(H[0] > D[0] and H[1] > D[1], "Hücum daha çok atıp biraz daha çok yemeli")
	_h(S[1] < D[1] and S[0] < D[0], "Savunma daha az yiyip biraz daha az atmalı")
	var sk_iyi := _sakatlik(L, 4, 100); var sk_kotu := _sakatlik(L, 3, 30)
	print("maç başı sakatlık  dinlenmiş %.3f · bitkin+yoğun %.3f" % [sk_iyi, sk_kotu])
	_h(sk_kotu > sk_iyi * 1.6, "bitkin takımda sakatlık riski yeterince artmadı")
	L.d = k
	L.d.zin = 30; var z3 := L.zindelik_3b(); L.d.zin = 100; var z4 := L.zindelik_3b(); L.d.zin = 85
	_h(z3 >= .9 and z3 < z4 and z4 <= 1.0, "3B kondisyon çarpanı %.3f / %.3f" % [z3, z4])
	L.kaydet()
	# kayıt
	var L2 := Lig.new(veri)
	_h(L2.antrenman() == L.antrenman() and L2.zindelik() == L.zindelik(), "kayıttan farklı: %d/%d" % [L2.antrenman(), L2.zindelik()])
	# yeni sezon: program kalır, zindelik 85
	for i in 80: if not L2.bitti(): L2.haftayi_simule()
	_h(L2.bitti(), "sezon bitmedi")
	_h(not L2.satirlar().has("Antrenman"), "sezon bitince Antrenman satırı olmamalı")
	L2.d.zin = 40
	L2.sonraki_sezon()
	_h(L2.antrenman() == 4 and L2.zindelik() == 85, "yeni sezon: program %d zindelik %d" % [L2.antrenman(), L2.zindelik()])
	# Verilerimi sil / Ligi bırak
	L2.sil()
	_h(not FileAccess.file_exists("user://km3-lig.json"), "kayıt silinmedi")
	var L3 := Lig.new(veri)
	_h(L3.antrenman() == 0 and L3.zindelik() == 85, "silmeden sonra varsayılan değil")
	print("antrenman " + ("tamam" if hata == 0 else "HATA"))
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
