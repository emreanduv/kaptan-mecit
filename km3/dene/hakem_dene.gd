# REGRESYON: sinir=60   (kare aracı: başsız çalışınca frame_post_draw gelmez, hiç bitmez; ekranlı çalıştırılır)
# Deneme: hakem (kart), yan hakem (bayrak) ve iki forma (sırt soyadı, göğüs numarası, kumaş dokusu).
# xvfb-run godot --path km3 -s dene/hakem_dene.gd -- --ekran=x.png
extends SceneTree
var cik := "/tmp/hakem_arka.png"
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ekran="): cik = a.substr(8)
	var kok := Node3D.new(); root.add_child(kok)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("#2d4a33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#9fb0c8"); e.ambient_light_energy = .55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e; kok.add_child(env)
	var gun := DirectionalLight3D.new(); gun.rotation_degrees = Vector3(-50, -35, 0); gun.light_energy = 1.3; gun.shadow_enabled = true; kok.add_child(gun)
	var zem := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); zem.mesh = pm
	var zm := StandardMaterial3D.new(); zm.albedo_color = Color("#3f7a3a"); zm.roughness = .95; zem.material_override = zm; kok.add_child(zem)
	# forma örneği: iki oyuncu, sırtta soyad + numara, göğüste numara
	var renk := {"forma": "#c8102e", "serit": "#f4c430", "sort": "#f4f4f4", "tozluk": "#c8102e", "ten": "#e0b08a", "sac": "#2a1b10", "stil": 2}
	for i in 2:
		var f := Futbolcu.new(); kok.add_child(f)
		f.kur(renk, [10, 7][i], 1.0, ["Yılmaz Demir", "Kaya"][i])
		f.position = Vector3(-3.0 + i * 1.6, 0, -2.0)
		f._sifirla(); f.yaw = [0.0, 0.0][i]
		f._uygula()
	var h := Hakemler.new(); kok.add_child(h); h.kur()
	h.kart(true)
	h.bayrak(false)
	h._kol = [1.0, 0.0, 1.0]     # kart kolu (hakem) ve bayrak kolu (sağ yan hakem) tam kalkık
	var kam := Camera3D.new(); kam.position = Vector3(-1.2, 1.5, -6.8); kam.rotation_degrees = Vector3(-6, 180, 0); kam.fov = 50; kok.add_child(kam); kam.current = true
	# konumlar: hakem ortada, yan hakemler çizgide (görüntü için yalnız poz yerleşimi)
	var yerler := [Vector3(-0.8, 0, 0), Vector3(-3.4, 0, 1.2), Vector3(1.8, 0, 1.2)]
	for i in 3:
		h._h[i].f.position = yerler[i]
		h._h[i].f._sifirla(); h._h[i].f._uygula()
		h._jestler(i, h._h[i].f, 0.0)
	for k in 12: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(cik)
	quit()
