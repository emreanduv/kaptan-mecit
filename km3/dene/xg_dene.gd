extends SceneTree
# xG ayarı: yapay zekâ maçlarında toplam xG ile gol karşılaştırılır (XG_K buna göre seçilir)
func _init() -> void:
	seed(38)   # motor genel üreteci kullanır: her koşu aynı maç
	var v = JSON.parse_string(FileAccess.open("res://veri/takimlar.json", FileAccess.READ).get_as_text())
	var xg := 0.0; var gol := 0; var sut := 0
	for m in 10:
		var L: Array = v.ligler[m % v.ligler.size()].takimlar
		var t0 = Taktik.kadro_kur(L[m % L.size()], "tr"); var t1 = Taktik.kadro_kur(L[(m + 3) % L.size()], "tr")
		var M = Mac.new(t0, t1, 4, 1, false)
		M.T[0].human = false
		for i in 60 * 60 * 8:
			M.step(1.0 / 60.0)
			if M.state == "over": break
		xg += M.ist.xg[0] + M.ist.xg[1]; gol += int(M.T[0].score) + int(M.T[1].score); sut += M.ist.sut[0] + M.ist.sut[1]
	print("XG10 xg=", snappedf(xg, .01), " gol=", gol, " sut=", sut)
	var hata := 0
	if not (sut > 0 and gol > 0): hata += 1; print("  HATA şut ya da gol yok")
	if not (xg > gol * .4 and xg < gol * 2.5): hata += 1; print("  HATA toplam xG gol sayısından çok uzak")
	print("SON-SONUC hata=%d" % hata)
	quit()
