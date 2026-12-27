extends SceneTree
# penaltı kuralı: topa vurulana dek kaleci ve kullanan dışında herkes ceza sahası dışında ve 9,15 m dışında kalmalı
func _init() -> void:
	var v = JSON.parse_string(FileAccess.open("res://veri/takimlar.json", FileAccess.READ).get_as_text())
	var t0 = Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"); var t1 = Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr")
	var hata := 0; var ornek := 0; var kutu := 0
	for deneme in 20:
		var M = Mac.new(t0, t1, 4, 1, false)
		M.T[0].human = true
		M.penalti_ver(deneme % 2, true)
		for i in 400:
			M.step(1.0 / 60.0)
			if not M.duran_top_bekliyor(): break
			ornek += 1
			var ti: int = M.set_piece.p.team
			var gy: float = M.goal_y_of(ti)
			for q in M.P:
				if q == M.set_piece.p or q.role == "G": continue
				var dx: float = q.x - M.ball.x; var dy: float = q.y - M.ball.y
				if Vector2(dx, dy).length() < 9.0: hata += 1
				if absf(q.y - gy) < M.BOXD and q.x > (M.PW - M.BOXW) / 2 and q.x < (M.PW + M.BOXW) / 2: kutu += 1
	print("PENALTI ornek=", ornek, " cember_ihlal=", hata, " kutu_ihlal=", kutu)
	hata += kutu
	if not (ornek > 0): hata += 1; print("  HATA hiç penaltı örneği yok")
	if not (hata == 0): hata += 1; print("  HATA penaltıda çember ya da ceza sahası ihlali")
	print("SON-SONUC hata=%d" % hata)
	quit()
