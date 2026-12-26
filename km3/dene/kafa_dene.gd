# REGRESYON: sinir=60   (kare aracı: başsız çalışınca frame_post_draw gelmez, hiç bitmez; ekranlı çalıştırılır)
# Deneme: kafa vuruşu karesi karesine (üst sıra eski el yapımı, alt sıra CMU sıçrama kaydı). -- --ekran=x.png
extends SceneTree
func _init() -> void:
	var cik := "/tmp/kafa.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ekran="): cik = a.substr(8)
	var kok := Node3D.new(); root.add_child(kok)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("#2d4a33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#9fb0c8"); e.ambient_light_energy = .5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; kok.add_child(env)
	var gun := DirectionalLight3D.new(); gun.rotation_degrees = Vector3(-45, -30, 0); gun.shadow_enabled = true; kok.add_child(gun)
	var zem := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); zem.mesh = pm
	var zm := StandardMaterial3D.new(); zm.albedo_color = Color("#3f7a3a"); zem.material_override = zm; kok.add_child(zem)
	var renk := {"forma": "#c8102e", "serit": "#f4c430", "sort": "#f4f4f4", "tozluk": "#c8102e", "ten": "#c99272", "sac": "#2a1b10", "stil": 0}
	var M := {"ball": {"kicker": null, "owner": null, "x": 0.0, "y": 0.0}}
	var ks := [0.05, 0.25, 0.45, 0.6, 0.8, 0.97]
	var tek := 1 if "--eski" in OS.get_cmdline_user_args() else 0
	for sira in [tek]:
		for i in ks.size():
			var f := Futbolcu.new(); kok.add_child(f); f.kur(renk, 9)
			f.position = Vector3(-3.75 + i * 1.5, 0, 0)
			f.yaw = PI / 2
			var p := {"kafa": .5 * (1.0 - ks[i]), "dx": 0.0, "dy": 0.0, "vx": 0.0, "vy": 0.0, "anim": 0.0, "slide": 0.0, "stun": 0.0, "role": "M", "team": 0, "cd": 0.0, "dive": 0, "ucus": 0.0, "ayak": false}
			Futbolcu._hareket_yukle()
			if sira == 1: f._poz_yordamsal(p, M, 0.0, -1)
			else: f._kafa_mocap(p)
	var kam := Camera3D.new(); kam.position = Vector3(0, 1.3, 6.2); kam.rotation_degrees = Vector3(-6, 0, 0); kam.fov = 55; kok.add_child(kam); kam.current = true
	for k in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(cik)
	quit()
