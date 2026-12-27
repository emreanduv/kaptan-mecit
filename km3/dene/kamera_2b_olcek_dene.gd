# 2B saha kamerası ve Ekran ölçeği (24 Ara 2026; PR #131 ChatGPT incelemesi): XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/kamera_2b_olcek_dene.gd
# 2B tepeden kamerada ileri yön sıfır değil (W/S ve dikey çubuk çalışır), 3B'de eskisi gibi; numara rengi formaya göre okunur
# (#f36c21 turuncuda siyah); Verilerimi sil açık oturumdaki Ekran ölçeğini Otomatik'e döndürür.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _bekle(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	var a: Node = load("res://ana.tscn").instantiate()
	a._arg = {"dilsorma": "1"}
	root.add_child(a)
	await _bekle(8)
	var k: Camera3D = a.kam
	# 3B: yayın kamerası gibi yandan bakış
	k.projection = Camera3D.PROJECTION_PERSPECTIVE
	k.global_transform = Transform3D(Basis.looking_at(Vector3(-1, -.4, 0).normalized(), Vector3.UP), Vector3(49, 19, 0))
	var i3: Vector3 = a._ekran_ileri()
	_h(i3.length() > .99 and absf(i3.y) < .001, "3B ileri yön bozuk: %s" % i3)
	# 2B: tepeden, yatay ve dik ekran
	for yukari in [Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		k.projection = Camera3D.PROJECTION_ORTHOGONAL
		k.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, yukari), Vector3(0, 140, 0))
		var i2: Vector3 = a._ekran_ileri()
		_h(i2.length() > .99, "2B ileri yön sıfır (yukarı %s)" % yukari)
		_h(i2.distance_to(yukari) < .01, "2B ileri yön ekranın yukarısı değil: %s / %s" % [i2, yukari])
	k.projection = Camera3D.PROJECTION_PERSPECTIVE
	# numara rengi
	_h(a._kontrast(Color("#f36c21"), Color.BLACK) > a._kontrast(Color("#f36c21"), Color.WHITE), "turuncuda beyaz seçilir")
	_h(a._kontrast(Color("#0b2a5b"), Color.WHITE) >= 4.5, "lacivertte beyaz okunmuyor")
	# Verilerimi sil → ölçek Otomatik. Silme gerçek user:// kayıtlarını siler: yalnız ayrı veri klasöründe
	# (XDG_DATA_HOME, km3-regresyon.sh böyle çalıştırır) denenir, oyuncunun kendi kariyerine dokunulmaz.
	if OS.get_environment("XDG_DATA_HOME") != "":
		a.olcek_sec = "800x600"
		a.mola.sil_sor(); await create_timer(.9).timeout
		a.mola.sil_basildi(); a.mola.sil_onayla(); a.mola.sil_kapat()
		_h(a.olcek_sec == "oto", "Verilerimi sil ölçeği sıfırlamadı: " + str(a.olcek_sec))
	else:
		print("not: XDG_DATA_HOME yok, Verilerimi sil denemesi atlandı (gerçek kayıtlar korunur)")
	a.queue_free()
	await _bekle(3)
	print("kamera_2b_olcek_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
