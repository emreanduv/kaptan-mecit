extends SceneTree
# kayarak müdahale ve çelme sonrası: oyuncu yerde metrelerce süzülmez (Emre, 15 Ara 2026)
func _init() -> void:
	var v = JSON.parse_string(FileAccess.open("res://veri/takimlar.json", FileAccess.READ).get_as_text())
	var t0 = Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr"); var t1 = Taktik.kadro_kur(v.ligler[0].takimlar[1], "tr")
	var hata := 0
	var M = Mac.new(t0, t1, 4, 1, false)
	M.state = "play"
	var p = M.P[5]
	# 1) boşa kayma: toptan uzakta, yerde kalınan süre dahil toplam yol
	M.ball.x = 5; M.ball.y = 5; M.ball.owner = null
	p.x = 34; p.y = 52; M.do_slide(p, 0, 1)
	var x0: float = p.y; var t := 0.0
	while (p.slide > 0 or p.stun > 0) and t < 3.0:
		M.move_player(p, 1.0 / 60.0); p.stun = maxf(0, p.stun - 1.0 / 60.0); t += 1.0 / 60.0
	var yol: float = absf(p.y - x0)
	print("KAYMA yol=", snappedf(yol, .01), " m  süre=", snappedf(t, .01), " sn  son hız=", snappedf(Vector2(p.vx, p.vy).length(), .01))
	if yol > 3.5: hata += 1; print("HATA kayma ", yol)
	# 2) koşarken çelme yiyen (stun .8): yerde süzülme
	var q = M.P[7]
	q.slide = 0; q.x = 34; q.y = 40; q.vx = 0; q.vy = 7.5; q.stun = .8
	var y0: float = q.y; t = 0.0
	while q.stun > 0 and t < 3.0:
		M.move_player(q, 1.0 / 60.0); q.stun = maxf(0, q.stun - 1.0 / 60.0); t += 1.0 / 60.0
	var yol2: float = absf(q.y - y0)
	print("CELME yol=", snappedf(yol2, .01), " m")
	if yol2 > 2.0: hata += 1; print("HATA celme ", yol2)
	# 3) golü kayarak atan: gol sevincinde kayma duruşunda köşe bayrağına kaymaz
	var g = M.P[9]
	g.x = 30; g.y = 8; g.slide = .3; g.stun = 0; g.vx = 0; g.vy = -6
	M.gol_atan = g; M.kutlama_yer = Vector2(1.5, 2.0); M.state = "goal"
	var kaygin := 0.0
	for i in 240:
		M.gol_kutlama(1.0 / 60.0)
		if g.slide > 0: kaygin += Vector2(g.vx, g.vy).length() / 60.0
	print("SEVINC kayma duruşunda yol=", snappedf(kaygin, .01), " m  köşeye uzaklık=", snappedf(Vector2(g.x - 1.5, g.y - 2.0).length(), .1))
	if kaygin > .5: hata += 1; print("HATA sevinçte kayma ", kaygin)
	print("kayma_dene: hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit()
