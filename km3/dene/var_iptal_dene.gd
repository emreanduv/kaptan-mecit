# VAR gol iptali denemesi (15 Ara 2026): iptal edilen gol skordan, maç akışından (dönem golü), golcünün/asistçinin notundan ve
# isabetli şuttan geri alınır; akıştaki gol işaretleri skorla aynı kalır. CI'da macakisi_dene "dönem gol toplamı [6, 1]" ile yakaladı.
extends SceneTree
func _init() -> void:
	var v = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L: Array = v.ligler[0].takimlar
	var hata := 0; var iptal_say := 0
	for s in 400:
		seed(s)
		var M = Mac.new(Taktik.kadro_kur(L[0], "tr"), Taktik.kadro_kur(L[3], "tr"), 4, 1, false)
		M.T[0].human = false
		for i in 60 * 60 * 2: M.step(1.0 / 60.0)   # dakikalar ilerlesin
		var golcu = M.P.filter(func(p): return p.team == 0 and p.role == "F")[0]
		var asist = M.P.filter(func(p): return p.team == 0 and p.role == "O")[0]
		var g0: int = M.T[0].score; var ak0 := 0
		for a in M.akis: ak0 += int(a.gol[0])
		var kg0: int = int(M.oy_k(golcu).g); var ka0: int = int(M.oy_k(asist).a); var is0: int = int(M.ist.isabet[0])
		M.asist_aday = [asist, golcu, M.clock]
		M.score_goal(0, golcu, null)
		M.yakin_ofs = {"team": 0, "t": M.clock}   # çizgide ofsayt şüphesi: VAR %90 inceler, %50 iptal
		M.var_gol(0)
		if M.state != "var": continue
		M.after.call()
		if M.T[0].score != g0: continue   # gol geçerli sayıldı; başka tohum
		iptal_say += 1
		var ak := 0
		for a in M.akis: ak += int(a.gol[0])
		if ak != ak0: hata += 1; print("HATA akış golü geri alınmadı ", ak, " ", ak0)
		if int(M.oy_k(golcu).g) != kg0: hata += 1; print("HATA golcünün golü geri alınmadı")
		if int(M.oy_k(asist).a) != ka0: hata += 1; print("HATA asist geri alınmadı")
		if int(M.ist.isabet[0]) != is0: hata += 1; print("HATA isabetli şut geri alınmadı")
		if iptal_say >= 3: break
	if iptal_say == 0: hata += 1; print("HATA hiç iptal olmadı (deneme anlamsız)")
	print("var_iptal_dene: iptal %d  " % iptal_say, "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
