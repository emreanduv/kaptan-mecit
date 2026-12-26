extends SceneTree
# Champion izleme modu (motor/dis_mac.gd, --cbmdene): maçı CBM oynatır, KM3 çizer. Kamera her açıda ve iki ekran yönünde topu izler,
# betik hatası yazılmaz. (DisMac'ta saat_label yokken _ciz her karede yarıda kalıyor, kamera (0,0,0)'da duruyordu.)
#   XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/izleme_modu_dene.gd
class Sayac extends Logger:
	var n := 0
	var ilk := ""
	func _log_error(islev: String, dosya: String, satir: int, kod: String, neden: String, _uyari: bool, tur: int, _iz: Array[ScriptBacktrace]) -> void:
		if tur != ERROR_TYPE_SCRIPT: return
		n += 1
		if ilk == "": ilk = "%s:%d %s: %s %s" % [dosya, satir, islev, kod, neden]

const YOL := "user://izleme_dene"
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("  HATA ", m)
func _yaz(uzanti: String, x) -> void:
	var f := FileAccess.open(YOL + uzanti, FileAccess.WRITE); f.store_string(JSON.stringify(x)); f.close()
# CBM koordinatı: x boy (0..105), y en (0..68)
func _kare_yaz(x: float, y: float) -> void:
	var k: Array = []
	for i in 22: k.append_array([10.0 + 4.0 * i, 8.0 + 13.0 * (i % 5), 1.0, 0.0])
	_yaz(".kareler.json", [{"k": k, "b": [x, y, 0.2, 0.0, 0.0], "s": [2, 1], "dk": "45+1", "yon0": 1, "d": "oyun"}])

func _initialize() -> void:
	var sayac := Sayac.new(); OS.add_logger(sayac)
	for i in 6: await process_frame
	var oy: Array = []
	for i in 22: oy.append([i / 11, i % 11 + 1, 1 if i % 11 == 0 else 0, "#c98d62", "#2a1b12"])
	_yaz(".kurulum.json", {"ev": {"kisa": "AAA", "ad": "Deneme A", "c1": "#f2d027", "c2": "#123a8a"}, "dep": {"kisa": "BBB", "ad": "Deneme B", "c1": "#c8102e", "c2": "#ffffff"}, "oy": oy, "saat": 2})
	_kare_yaz(52.5, 34)
	var a = load("res://ana.tscn").instantiate(); a._arg = {"cbmdene": YOL, "dil": "tr"}
	root.size = Vector2i(1280, 720); root.add_child(a)
	for i in 8: await process_frame
	_h(a.dis != null and a.M == a.dis, "izleme modu başlamadı")
	var bakilan := 0
	for boy: Vector2i in [Vector2i(1280, 720), Vector2i(390, 844)]:
		root.size = boy; await process_frame; await process_frame
		for kip in a.KAMERALAR.size():
			a.kam_mod = kip
			var gorus: Array = []
			for p in [[20.0, 20.0], [52.5, 34.0], [85.0, 50.0]]:
				_kare_yaz(p[0], p[1])
				for i in 150: a._dis_kare(1.0 / 30.0)   # kamera süzülüp otursun
				var ad := "%s %s top %s" % [boy, a.KAMERALAR[kip], p]
				var top: Vector3 = a.W(p[1], p[0], 0.2)
				var ek: Vector2 = a.kam.unproject_position(top) / a.get_viewport().get_visible_rect().size
				_h(a.kam.position.length() > 5.0, ad + ": kamera sahaya kurulmadı %s" % a.kam.position)
				_h(not a.kam.is_position_behind(top) and Rect2(0, 0, 1, 1).has_point(ek), ad + ": top kadrajda değil %s" % ek)
				gorus.append(a.kam.global_transform); bakilan += 1
			_h(kip == 7 or not gorus[0].is_equal_approx(gorus[2]), "%s %s: kamera topu izlemiyor" % [boy, a.KAMERALAR[kip]])
	_h(a.dakika.text.begins_with("45+1"), "dakika CBM'den gelmiyor: " + a.dakika.text)
	OS.remove_logger(sayac)
	_h(sayac.n == 0, "%d betik hatası, ilki %s" % [sayac.n, sayac.ilk])
	_h(bakilan == 2 * 3 * a.KAMERALAR.size() and bakilan > 0, "bakılan konum eksik: %d" % bakilan)
	print("izleme_modu_dene bakılan=%d hata=%d" % [bakilan, hata])
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
