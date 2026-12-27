extends SceneTree
# basılı tutma: kısa/uzun şut gücü, kısa pas / ara pas, savunmada anında tepki, geri pasta kaleci ayakla
func _init() -> void:
	seed(38)   # motor genel üreteci kullanır: her koşu aynı maç
	var v = JSON.parse_string(FileAccess.open("res://veri/takimlar.json", FileAccess.READ).get_as_text())
	var t0 = Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"); var t1 = Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr")
	var sonuc := []; var olcu := {}
	for d in [["sutKisa", "sut", 3], ["sutUzun", "sut", 50], ["pasKisa", "pas", 3], ["araPas", "pas", 30]]:
		var M = Mac.new(t0, t1, 4, 1, false)
		M.T[0].human = true
		for i in 30: M.step(1.0 / 60.0)
		M.state = "play"; M.set_piece = null
		var c = null
		for q in M.P:
			if q.team == 0 and q.role == "O": c = q; break
		M.ctrl = c; c.x = M.PW / 2 if d[1] == "sut" else 14.0; c.y = (22.0 if M.goal_y_of(0) == 0 else M.PL - 22.0) if d[1] == "sut" else M.PL / 2; c.dx = 0; c.dy = M.fwd_of(0); M.ball.owner = c
		for q in M.P:
			if q.team == 1 and q.role != "G": q.x = 1.0; q.stun = 5.0
		M.tus_bas(d[1])
		for i in d[2]:
			M.step(1.0 / 60.0)
		M.tus_birak(d[1]); M.step(1.0 / 60.0)
		if d[1] == "sut":
			for i in 8: M.step(1.0 / 60.0)    # şut kurulması (~0,1 sn) sonra top çıkar
		var b = M.ball; var f: float = M.fwd_of(0)
		olcu[d[0]] = {"hiz": Vector2(b.vx, b.vy).length(), "ileri": b.vy * f, "hedef": b.intended != null, "cikti": b.owner != c}
		sonuc.append("%s hiz=%.1f ileri=%.1f hedef=%s sahip=%s ctrl_sahip=%s dolum=%.2f" % [d[0], Vector2(b.vx, b.vy).length(), b.vy * f, b.intended.n if b.intended != null else "-", b.owner.n if b.owner != null else "-", b.owner == c, M.dolum[d[1]]])
	var M2 = Mac.new(t0, t1, 4, 1, false)
	M2.T[0].human = true
	for i in 30: M2.step(1.0 / 60.0)
	M2.state = "play"
	for q in M2.P:
		if q.team == 1 and q.role == "O": M2.ball.owner = q; break
	M2.tus_bas("sut")
	sonuc.append("savunmaAnlik=%s" % M2.giris.sutE)
	print("KONTROL ", " | ".join(sonuc))
	var hata := 0
	if not (olcu.values().all(func(x): return x.cikti)): hata += 1; print("  HATA top ayaktan çıkmadı")
	if not (olcu.sutKisa.ileri > 0.0 and olcu.sutUzun.hiz > olcu.sutKisa.hiz + 1.0): hata += 1; print("  HATA uzun basılan şut daha sert değil")
	if not (olcu.pasKisa.hedef and olcu.araPas.hedef): hata += 1; print("  HATA pasın hedefi yok")
	if not (olcu.araPas.ileri > olcu.pasKisa.ileri): hata += 1; print("  HATA ara pas kısa pastan ileri gitmiyor")
	if not (M2.giris.sutE): hata += 1; print("  HATA savunmada şut tuşu anında işlemiyor")
	print("SON-SONUC hata=%d" % hata)
	quit()
