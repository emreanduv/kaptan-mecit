extends SceneTree
# kale vuruşu: rakip, vuruş yapılana dek kendi kalesinin ceza sahası dışında ve 9,15 m dışında kalmalı
# penaltı: savunan kaleci çizgide kalmalı
func _init() -> void:
	var v = JSON.parse_string(FileAccess.open("res://veri/takimlar.json", FileAccess.READ).get_as_text())
	var t0 = Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"); var t1 = Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr")
	var hata_aut := 0; var kutu_aut := 0; var ornek_aut := 0; var hata_gk := 0; var ornek_gk := 0
	for deneme in 20:
		var M = Mac.new(t0, t1, 4, 1, false)
		M.goal_kick(deneme % 2)
		for i in 300:
			M.step(1.0 / 60.0)
			if not M.duran_top_bekliyor(): break
			ornek_aut += 1
			var ti: int = M.set_piece.p.team
			var og: float = M.own_goal_y(ti)
			for q in M.P:
				if q.team == ti or q == M.set_piece.p: continue
				if Vector2(q.x - M.ball.x, q.y - M.ball.y).length() < 9.0: hata_aut += 1
				if absf(q.y - og) < M.BOXD and q.x > (M.PW - M.BOXW) / 2 and q.x < (M.PW + M.BOXW) / 2: kutu_aut += 1
	for deneme in 20:
		var M = Mac.new(t0, t1, 4, 1, false)
		M.penalti_ver(deneme % 2, true)
		for i in 300:
			M.step(1.0 / 60.0)
			if not M.duran_top_bekliyor(): break
			ornek_gk += 1
			var ti: int = M.set_piece.p.team
			for q in M.P:
				if q.role == "G" and q.team != ti and absf(q.y - (0.4 if M.goal_y_of(ti) == 0.0 else M.PL - 0.4)) > 0.01:
					hata_gk += 1
					if hata_gk < 4: print("GK ", q.team, " y=", q.y, " ti=", ti, " tur=", deneme, " i=", i, " st=", M.state)
	print("AUT ornek=", ornek_aut, " cember=", hata_aut, " kutu=", kutu_aut, " | PENALTI_KALECI ornek=", ornek_gk, " cizgi_ihlal=", hata_gk)
	var hata := hata_aut + kutu_aut + hata_gk
	if not (ornek_aut > 0 and ornek_gk > 0): hata += 1; print("  HATA aut ya da penaltı örneği yok")
	if not (hata == 0): hata += 1; print("  HATA kale vuruşu / penaltı kalecisi ihlali")
	print("SON-SONUC hata=%d" % hata)
	quit()
