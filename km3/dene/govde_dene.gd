# REGRESYON: sinir=60   (kare aracı: başsız çalışınca frame_post_draw gelmez, hiç bitmez; ekranlı çalıştırılır)
# Deneme: futbolcu gövdesi yakın çekim (--eski: yordamsal gövde). xvfb-run godot --path km3 -s dene/govde_dene.gd -- [--eski] --ekran=x.png
extends SceneTree
var cik := "/tmp/govde.png"
func _init() -> void:
	var eski := false
	for a in OS.get_cmdline_user_args():
		if a == "--eski": eski = true
		if a.begins_with("--ekran="): cik = a.substr(8)
	if eski: Futbolcu._model = {"yok": true}
	var kok := Node3D.new(); root.add_child(kok)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("#2d4a33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#9fb0c8"); e.ambient_light_energy = .55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e; kok.add_child(env)
	var gun := DirectionalLight3D.new(); gun.rotation_degrees = Vector3(-50, -35, 0); gun.light_energy = 1.3; gun.shadow_enabled = true; kok.add_child(gun)
	var zem := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); zem.mesh = pm
	var zm := StandardMaterial3D.new(); zm.albedo_color = Color("#3f7a3a"); zm.roughness = .95; zem.material_override = zm; kok.add_child(zem)
	var renkler := [
		{"forma": "#c8102e", "serit": "#f4c430", "sort": "#f4f4f4", "tozluk": "#c8102e", "ten": "#e0b08a", "sac": "#2a1b10", "stil": 2},
		{"forma": "#1d3a8a", "serit": "#ffffff", "sort": "#1d3a8a", "tozluk": "#ffffff", "ten": "#8d5a3b", "sac": "#141010", "stil": 3},
		{"forma": "#f0d020", "serit": "#123d8c", "sort": "#123d8c", "tozluk": "#f0d020", "ten": "#f5d6b8", "sac": "#7a4a20", "stil": 2},
		{"forma": "#2b2b2b", "serit": "#7fe27f", "sort": "#2b2b2b", "tozluk": "#2b2b2b", "ten": "#d9a47c", "sac": "#3a2614", "stil": 1, "eldiven": "#7fe27f"}]
	for i in 4:
		var f := Futbolcu.new(); kok.add_child(f); f.kur(renkler[i], [10, 7, 9, 1][i])
		f.position = Vector3(-1.8 + i * 1.2, 0, 0)
		f._sifirla()
		f.yaw = [0.35, -0.5, 0.0, 2.6][i]
		if i == 1:   # koşu
			f._x("bacakL", -.75); f._x("dizL", 1.0); f._x("bacakR", .45); f._x("dizR", .35)
			f._x("omuzL", .6); f._x("omuzR", -.7); f._x("dirsekL", -1.1); f._x("dirsekR", -1.2); f._x("bel", .12)
		elif i == 2:  # şut
			f._x("bacakR", -1.1); f._x("dizR", .3); f._x("bacakL", .15); f._z("omuzL", -.9); f._z("omuzR", .6); f._x("bel", -.1)
		else:
			f._z("omuzL", -.12); f._z("omuzR", .12); f._x("dirsekL", -.15); f._x("dirsekR", -.15)
		f._uygula()
	var kam := Camera3D.new(); kam.position = Vector3(0, 1.35, 4.6); kam.rotation_degrees = Vector3(-8, 0, 0); kam.fov = 50; kok.add_child(kam); kam.current = true
	for k in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(cik)
	quit()
