# REGRESYON: sinir=60   (kare aracı: başsız çalışınca frame_post_draw gelmez, hiç bitmez; ekranlı çalıştırılır)
# Deneme: kaleci topu tutar, atışa hazırlanır, üç atış türü; hazır bekleyiş; makas vuruşu. Beş an yan yana.
# xvfb-run godot --path km3 -s dene/kaleci_atis_dene.gd -- --ekran=x.png
extends SceneTree
class ST:
	var x := 0.0; var y := 0.0; var z := 0.0; var vx := 0.0; var vy := 0.0; var vz := 0.0; var owner = null; var kicker = null; var atis := false
class SM:
	var ball := ST.new()
	func fwd_of(_t) -> float: return 1.0
var cik := "/tmp/kaleci_atis.png"
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ekran="): cik = a.substr(8)
	var kok := Node3D.new(); root.add_child(kok)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("#2d4a33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#9fb0c8"); e.ambient_light_energy = .55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; kok.add_child(env)
	var gun := DirectionalLight3D.new(); gun.rotation_degrees = Vector3(-50, -35, 0); gun.light_energy = 1.3; gun.shadow_enabled = true; kok.add_child(gun)
	var zem := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); zem.mesh = pm
	var zm := StandardMaterial3D.new(); zm.albedo_color = Color("#3f7a3a"); zm.roughness = .95; zem.material_override = zm; kok.add_child(zem)
	var renk := {"forma": "#2b9a3e", "serit": "#111111", "sort": "#111111", "tozluk": "#2b9a3e", "ten": "#d9a47c", "sac": "#2a1b10", "stil": 1, "eldiven": "#f2f2f2"}
	var adlar := ["tutuş", "hazırlık", "yuvarlama", "uzun atış", "havadan vuruş", "hazır bekleyiş", "makas"]
	if "--makas" in OS.get_cmdline_user_args(): adlar = ["m1", "m2", "m3", "m4", "m5", "m6", "m7"]
	for i in adlar.size():
		var f := Futbolcu.new(); kok.add_child(f)
		var p := Mac.Oy.new(); p.role = "G" if i < 6 else "ST"; p.team = 0; p.no = 1
		f.kur(renk, 1, 1.0)
		var M := SM.new()
		f.position = Vector3(-7.2 + i * 2.4, 0, 0)
		if i <= 1:
			M.ball.owner = p; p.hold = .3 if i == 0 else .9
			if adlar[0] == "m1": M.ball.owner = null
			f.poz(p, M, 10.0, -1)
		elif i <= 4:
			if adlar[0] != "m1":
				M.ball.owner = p; p.hold = .95; f.poz(p, M, 9.0, -1)
			M.ball.owner = null; M.ball.kicker = p; p.cd = .2
			M.ball.vx = [8.0, 16.0, 26.0][i - 2]; M.ball.vz = [0.0, 3.0, 8.0][i - 2]
			f.poz(p, M, 10.0, -1)
		elif i == 5:
			M.ball.x = 3.0; M.ball.y = 15.0
			f.poz(p, M, 10.0, -1)
		else:
			p.kafa = .5; p.dx = 1.0; f.poz(p, M, 9.5, -1)
			p.kafa = .25; f.poz(p, M, 10.0, -1)
		if adlar[0] == "m1":
			p.role = "ST"; p.kafa = 0.0; f._kafa_onceki = 0.0; f._makas = true; f._elde = 0.0
			p.kafa = .5 - i * .07; p.dx = 1.0; f._kafa_onceki = .5; f.poz(p, M, 20.0 + i, -1)
		var l := Label3D.new(); l.text = adlar[i]; l.font_size = 40; l.pixel_size = .006; l.position = f.position + Vector3(0, 2.3, 0); kok.add_child(l)
	var kam := Camera3D.new(); kam.position = Vector3(0, 2.0, 14); kam.rotation_degrees = Vector3(-6, 0, 0); kam.fov = 52; kok.add_child(kam); kam.current = true
	for k in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(cik)
	quit()
