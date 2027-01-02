# Kaleci atlarken atlama kaydı oynar, hazır bekleyiş değil (KM 1.9): godot --headless --path km3 -s dene/kaleci_atlayis_dene.gd
# Motor atlayan kalecinin hızını sıfırlar ve top yakındır; görüntü bunu "duran kaleci" sanıp ayakta bekletiyordu (1.7.17'den beri).
# Gerçek maçta kalecinin uçtuğu kareler toplanır, her birinde gövdenin eğimi ölçülür.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _init() -> void:
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	var L: Array = v.ligler[0].takimlar; var lid := str(v.ligler[0].id)
	var renk := {"forma": "#2b9a3e", "serit": "#111111", "sort": "#111111", "tozluk": "#2b9a3e", "ten": "#d9a47c", "sac": "#2a1b10", "stil": 1, "eldiven": "#f2f2f2"}
	var kok := Node3D.new(); root.add_child(kok)
	var dalis := 0; var yatan := 0; var tutus := 0; var tutan := 0
	for s in 3:
		seed(s + 1)
		var M = Mac.new(Taktik.kadro_kur(L[s], lid), Taktik.kadro_kur(L[17 - s], lid), 4.0, 1, true)
		var f := {}; var once := {}; var n := 0
		for p in M.P:
			if p.role == "G":
				var x := Futbolcu.new(); kok.add_child(x); x.kur(renk, 1, 1.0, "Demir"); f[p] = x; once[p] = [0.0, 0.0, 0.0]
		while M.state != "over" and n < 60 * 600:
			M.step(1.0 / 60.0); n += 1
			for p in f:
				if p.ucus <= 0:
					var o: Array = once[p]
					if o[0] > 0:
						if o[2] > 0: dalis += 1; yatan += int(o[1] > 50.0)
						else: tutus += 1
					once[p] = [0.0, 0.0, 0.0]; continue
				f[p].position = Vector3.ZERO; f[p].poz(p, M, n / 60.0, -1)
				once[p] = [1.0, maxf(once[p][1], _egim(f[p])), float(p.ucus_tur)]
		for p in f: f[p].free()
	print("atlayış=%d, gövdesi yatan=%d, göğüste tutuş=%d" % [dalis, yatan, tutus])
	_h(dalis >= 5, "yeterli atlayış olmadı")
	_h(yatan == dalis, "kaleci atlarken ayakta kaldı: %d / %d" % [dalis - yatan, dalis])
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)

func _egim(f: Futbolcu) -> float:   # gövdenin dikeyle açısı; kemik dönüşlerinden (ekransız çalışınca iskeletin dünya konumu yenilenmez)
	var q := Quaternion.IDENTITY
	for k in ["kok", "kalca", "bel", "gogus"]: q = q * f.iskelet.get_bone_pose_rotation(Futbolcu.KEMIK.find(k))
	return rad_to_deg((q * Vector3.UP).angle_to(Vector3.UP))
