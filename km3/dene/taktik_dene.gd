extends SceneTree
func _init():
	var veri = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var lig = veri.ligler[0]
	var t0 := Time.get_ticks_msec()
	var a := Taktik.kadro_kur(lig.takimlar[0], lig.id, "")
	print("otomatik: ", a.dzAd, " (", Time.get_ticks_msec() - t0, " ms)  hazır veri: ", lig.takimlar[0].dzAd)
	for o in a.oy: print("  ", o.no, " ", o.n, " ", o.rol, " ", o.yer, " fx=", o.fx, " fy=", o.fy)
	t0 = Time.get_ticks_msec()
	var b := Taktik.kadro_kur(lig.takimlar[0], lig.id, "3-5-2")
	print("3-5-2 (", Time.get_ticks_msec() - t0, " ms): ", b.oy.map(func(o): return o.yer + ":" + o.n))
	print("yedek: ", b.yedek.map(func(o): return o.mevki + ":" + o.n))
	var hata := 0
	if not (a.oy.size() == 11 and a.dzAd == lig.takimlar[0].dzAd): hata += 1; print("  HATA otomatik diziliş 11 kişi ya da verideki diziliş değil")
	if not (b.oy.size() == 11 and b.dzAd == "3-5-2"): hata += 1; print("  HATA 3-5-2 kurulmadı")
	if not (b.oy.filter(func(o): return o.yer == "GK").size() == 1 and b.oy.filter(func(o): return str(o.yer).ends_with("CB")).size() == 3): hata += 1; print("  HATA 3-5-2 bir kaleci ve üç stoper değil")
	if not (b.yedek.size() > 0 and not b.yedek.any(func(y): return b.oy.any(func(o): return o.n == y.n))): hata += 1; print("  HATA yedek yok ya da ilk 11 ile çakışıyor")
	print("SON-SONUC hata=%d" % hata)
	quit()
