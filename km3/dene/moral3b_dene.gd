# Takım morali 3B maçta (0.10.20): godot --headless --path km3 -s dene/moral3b_dene.gd
# Yüksek moral kullanıcı takımının hızını ve becerisini biraz artırır, düşük moral düşürür; maç raporunda moral satırı var;
# moral verilmeyen (hızlı maç, gösterim) maç değişmez.
extends SceneTree
func _init() -> void:
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var hata := 0
	var t1 = Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr")
	var sonuc := {}
	for m in [-1, 90, 70, 55, 35, 10]:
		var t0 = Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr")
		if m >= 0: t0["moral"] = m
		var M = Mac.new(t0, t1, 4, 1, false)
		sonuc[m] = [M.T[0].spd, M.T[0].skill]
		var r: String = M.rapor_metni(0)
		var satir := r.find("Takım morali") >= 0
		print("moral %3d  hız %.3f  beceri %.3f  rapor satırı %s" % [m, M.T[0].spd, M.T[0].skill, satir])
		if satir != (m >= 0): hata += 1; print("HATA: rapor satırı yanlış")
		if m >= 0 and r.find(Lig.moral_adi(m)) < 0: hata += 1
	if not (sonuc[90][0] > sonuc[70][0] and sonuc[70][0] > sonuc[55][0] and sonuc[55][0] > sonuc[35][0] and sonuc[35][0] > sonuc[10][0]): hata += 1; print("HATA: hız sırası")
	if not (sonuc[90][1] > sonuc[55][1] and sonuc[55][1] > sonuc[10][1]): hata += 1; print("HATA: beceri sırası")
	if absf(sonuc[55][0] - sonuc[-1][0]) > .0001: hata += 1; print("HATA: normal moral hızı değiştirdi")
	var g = Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"); g["moral"] = 95
	var G = Mac.new(g, t1, 4, 1, true)
	if G.moral != -1: hata += 1; print("HATA: gösterimde moral uygulandı")
	print("moral3b " + ("TAMAM" if hata == 0 else "HATA"))
	print("SON-SONUC hata=%d" % hata)
	quit(hata)
