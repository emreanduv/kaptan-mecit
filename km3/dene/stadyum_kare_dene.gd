# Stadyum çizim denemesi (beta regresyonu): çim, seyirci ve pano shader'larını gerçek çizimle derler,
# dört kamera açısından kare kaydeder. Shader derlenmezse Godot "SHADER ERROR" yazar; beta-regresyon.sh bunu yakalar.
# xvfb-run godot --path km3 --rendering-method gl_compatibility --resolution 1280x720 -s dene/stadyum_kare_dene.gd -- --cikti=/tmp/stad
extends SceneTree
const KAMERALAR := [
	[Vector3(0, 9, 62), Vector3(0, 0, 44)],      # kale arkası
	[Vector3(0, 7, 34), Vector3(0, 0, 49)],      # kale önü (aşınma)
	[Vector3(-30, 14, 0), Vector3(10, 6, 0)],    # tribün
	[Vector3(0, 40, 0.1), Vector3(0, 0, 0)],     # tepeden
]
var cam: Camera3D
var t := 0
var cikti := "/tmp/stadyum_kare"
var kaydedilen_kare := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="): cikti = a.substr(8)
	DirAccess.make_dir_recursive_absolute(cikti)
	var w := Node3D.new(); root.add_child(w)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.5, 0.65, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	w.add_child(env)
	var g := DirectionalLight3D.new(); g.rotation_degrees = Vector3(-50, 30, 0); w.add_child(g)
	cam = Camera3D.new(); w.add_child(cam)
	var stad = load("res://sahne/stadyum.gd").new(); w.add_child(stad)
	var pan = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json")).get("panolar", [])
	stad.kur({"c1": "#c8102e", "c2": "#ffffff"}, {"c1": "#ffd200", "c2": "#002d72"}, pan)
	stad.heyecan(0.9, 0.4)
func _process(_d: float) -> bool:
	t += 1
	var i := int(t / 40)
	if i >= KAMERALAR.size():
		if kaydedilen_kare != KAMERALAR.size():
			push_error("Stadyum çizim denemesi: %d/%d kare kaydedildi" % [kaydedilen_kare, KAMERALAR.size()])
			quit(1); return false
		print("STADYUM_KARE TAMAM ", KAMERALAR.size(), " kare → ", cikti)
		quit(0); return false
	cam.position = KAMERALAR[i][0]; cam.look_at(KAMERALAR[i][1])
	if t % 40 == 39:
		var img: Image = root.get_viewport().get_texture().get_image()
		if img == null or img.is_empty():
			push_error("Stadyum çizim denemesi: kamera %d için görüntü alınamadı" % (i + 1))
			quit(1); return false
		var yol := cikti + "/k%d.png" % i
		var sonuc := img.save_png(yol)
		if sonuc != OK or not FileAccess.file_exists(yol):
			push_error("Stadyum çizim denemesi: kamera %d karesi kaydedilemedi (hata %d)" % [i + 1, sonuc])
			quit(1); return false
		kaydedilen_kare += 1
	return false
