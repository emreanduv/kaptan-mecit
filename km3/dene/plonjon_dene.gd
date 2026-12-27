# REGRESYON: sinir=60   (kare aracı: başsız çalışınca frame_post_draw gelmez, hiç bitmez; ekranlı çalıştırılır)
# Deneme: kaleci plonjonu (Mixamo kaydı) beş anda yan yana; --kayma ile kayarak müdahale, --tutma ile göğse alma.
# xvfb-run godot --path km3 -s dene/plonjon_dene.gd -- --ekran=x.png [--kayma|--tutma|--sag]
extends SceneTree
class SahteTop:
	var x := 0.0; var y := 0.0; var owner = null; var kicker = null
class SahteMac:
	var ball := SahteTop.new()
	func fwd_of(_t) -> float: return 1.0
var cik := "/tmp/plonjon.png"
func _init() -> void:
	var tur := "plonjon"; var yan := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ekran="): cik = a.substr(8)
		elif a == "--kayma": tur = "kayma"
		elif a == "--tutma": tur = "tutma"
		elif a == "--sevinc": tur = "sevinc"
		elif a == "--dusme": tur = "dusme"
		elif a == "--sag": yan = -1.0
	var kok := Node3D.new(); root.add_child(kok)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("#2d4a33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#9fb0c8"); e.ambient_light_energy = .55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; kok.add_child(env)
	var gun := DirectionalLight3D.new(); gun.rotation_degrees = Vector3(-50, -35, 0); gun.light_energy = 1.3; gun.shadow_enabled = true; kok.add_child(gun)
	var zem := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); zem.mesh = pm
	var zm := StandardMaterial3D.new(); zm.albedo_color = Color("#3f7a3a"); zm.roughness = .95; zem.material_override = zm; kok.add_child(zem)
	var M := SahteMac.new()
	var renk := {"forma": "#2b9a3e", "serit": "#111111", "sort": "#111111", "tozluk": "#2b9a3e", "ten": "#d9a47c", "sac": "#2a1b10", "stil": 1, "eldiven": "#f2f2f2"}
	var anlar := [.08, .3, .5, .8, 1.3] if tur == "plonjon" else ([.05, .2, .35, .5, .65] if tur == "tutma" else ([.0, .12, .24, .36, .48] if tur == "dusme" else [.0, .1, .2, .3, .4]))
	for i in anlar.size():
		var f := Futbolcu.new(); kok.add_child(f)
		f.kur(renk, 1, 1.0, "Demir")
		var p := Mac.Oy.new(); p.role = "G" if tur == "plonjon" or tur == "tutma" else "M"; p.team = 0
		if tur == "plonjon": p.ucus_tur = 1; p.ucus = 1.5 - anlar[i]; p.ucus_yan = yan
		elif tur == "tutma": p.ucus_tur = 0; p.ucus = .7 - anlar[i]
		elif tur == "kayma": p.slide = .42 - anlar[i]; p.dx = 1; p.dy = 0
		elif tur == "dusme": p.stun = .8 - anlar[i]; p.dx = 1; p.dy = 0
		else: p.no = i
		f.position = Vector3(-6.0 + i * 3.0, 0, 0)
		if tur == "dusme":
			var s0: float = p.stun; p.stun = .8; f.poz(p, M, 9.0, -1); p.stun = s0
		f.poz(p, M, 10.0 + anlar[i] * 3.0, 0 if tur == "sevinc" else -1)
	var kam := Camera3D.new(); kam.position = Vector3(0, 2.2, 13); kam.rotation_degrees = Vector3(-8, 0, 0)
	kam.fov = 50; kok.add_child(kam); kam.current = true
	for k in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(cik)
	quit()
