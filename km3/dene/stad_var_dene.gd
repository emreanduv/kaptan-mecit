# Stat müziği ve VAR denemesi (Emre, 18 Ara 2026: gol VAR'da iptal oldu, stattan çalan gol müziği devam etti):
# godot --headless --path km3 -s dene/stad_var_dene.gd
# Gol müziği VAR incelemesinde kısılır; gol iptal edilince müzik ve numara anonsu susar; gol geçerliyse müzik eski sesine döner;
# müzik daha başlamadan VAR gelirse başlamaz, gol geçerliyse o zaman çalar. Motor, iptal olunca "gol_iptal" olayını yayar.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _bekle(sn: float) -> void:   # gerçek zaman (başsız koşuda kareler hızlı akar, tween gerçek süreyle işler)
	await create_timer(sn).timeout

func _initialize() -> void:
	seed(38)   # hangi parça ve anons çalacağı sabit
	var S := StadMuzik.new(); root.add_child(S)
	await process_frame
	# 1) çalarken VAR → kısılır → iptal → susar, anons kuyruğu boşalır
	S.cal("gol"); await process_frame
	_h(S._oy.playing, "gol müziği başlamadı")
	S.anons(9, false, 5.0)
	S.var_inceleme(); await _bekle(1.2)
	_h(S._oy.volume_db < StadMuzik.SES.gol - 10.0, "VAR'da müzik kısılmadı (%.1f dB)" % S._oy.volume_db)
	_h(S._kuyruk.is_empty() and S._anons_bekle <= 0.0, "VAR'da numara anonsu kuyrukta kaldı")
	S.gol_iptal(); await _bekle(1.6)
	_h(not S._oy.playing, "gol iptal edildi, müzik çalmaya devam ediyor")
	_h(not S._gol_acik and S._bekleyen == null, "iptalden sonra gol müziği açık sayılıyor")
	# 2) çalarken VAR → gol geçerli → eski sesine döner
	S.cal("gol"); await process_frame
	S.var_inceleme(); await _bekle(1.0)
	S.var_gecerli(); await _bekle(1.2)
	_h(S._oy.playing and absf(S._oy.volume_db - StadMuzik.SES.gol) < 1.0, "gol geçerli, müzik eski sesine dönmedi (%.1f dB)" % S._oy.volume_db)
	S.sustur()
	# 3) müzik gecikmeyle bekliyorken VAR → başlamaz; geçerli sayılınca çalar
	S.cal("gol", 2.0); S.var_inceleme(); await _bekle(2.5)
	_h(not S._oy.playing, "VAR sürerken bekleyen gol müziği başladı")
	S.var_gecerli(); await process_frame
	_h(S._oy.playing, "gol geçerli sayıldı, müzik başlamadı")
	S.sustur()
	# 4) motor: iptal edilen gol "gol_iptal" olayını yayar
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L: Array = v.ligler[0].takimlar
	var goruldu := false
	for s in 200:
		seed(s)
		var M = Mac.new(Taktik.kadro_kur(L[0], "tr"), Taktik.kadro_kur(L[3], "tr"), 4, 1, false)
		M.T[0].human = false
		for i in 600: M.step(1.0 / 60.0)
		var golcu = M.P.filter(func(p): return p.team == 0 and p.role == "F")[0]
		M.score_goal(0, golcu, null)
		M.yakin_ofs = {"team": 0, "t": M.clock}
		M.olaylar.clear()
		M.var_gol(0)
		if M.state != "var": continue
		var inceleme: bool = M.olaylar.any(func(o): return o[0] == "banner" and o[1] == "VAR" and str(o[2]).ends_with("…"))
		M.after.call()
		if M.olaylar.any(func(o): return o[0] == "gol_iptal"):
			_h(inceleme, "VAR inceleme afişi '…' ile bitmiyor (ana.gd müziği kısamaz)")
			goruldu = true; break
	_h(goruldu, "motor gol_iptal olayını yaymadı")
	print("stat müziği + VAR: hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
