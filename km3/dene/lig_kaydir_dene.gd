# Lig ekranında parmakla kaydırma denemesi (16 Ara 2026: yeni lig menüsünde liste parmakla kaymıyordu).
# Çalıştır: godot --headless --path km3 -s dene/lig_kaydir_dene.gd (yatay ve dik telefon ölçüsünde)
# Kadro listesi açıkken ekrana dokunup yukarı sürüklenir: liste aşağı kaymalı; bir düğme yenilense de yer korunmalı.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

# görüntü koordinatı → pencere koordinatı (push_input pencere ölçeğini geri çevirir)
func _ek(v: Vector2) -> Vector2: return root.get_final_transform() * v

func _bekle(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	var a: Node = load("res://ana.tscn").instantiate()
	a._arg = {"dilsorma": "1", "mobil": "1"}
	root.add_child(a)
	await _bekle(10)
	for boy in [Vector2i(1350, 624), Vector2i(600, 1298)]:
		root.size = boy
		await _bekle(10)
		a.lig.sil(); a.lig.yeni_sezon(0, 0); a.lig.haftayi_simule(); a.lig.gorunum = "kadro"
		a.lig_goster(true)
		await _bekle(10)
		await _dene(a, "%dx%d" % [boy.x, boy.y])
	_bitir()

func _dene(a: Node, ad: String) -> void:
	var E: LigEkran = a.lig_ekran
	_h(E != null and E.is_visible_in_tree(), ad + ": lig ekranı açık değil")
	if E == null: return
	_h(E.sekme == "kadro", ad + ": kadro sekmesi açılmadı (" + E.sekme + ")")
	var son := E.sekme
	var sc: ScrollContainer = E._sc
	var maks := sc.get_v_scroll_bar().max_value - sc.size.y
	# denemede dik ekran görüntüsü büyür; kadro sığarsa ekrandan uzun bir bölüm seçilir
	for s in ["transfer", "lig", "kulup", "fikstur"]:
		if maks > 50: break
		E.sekme_ac(s); await _bekle(4); sc = E._sc; maks = sc.get_v_scroll_bar().max_value - sc.size.y
	if maks <= 50 and ad != "1350x624":
		print(ad, ": bu ölçüde bölümler ekrana sığıyor, kaydırma denemesi atlandı"); a.lig_goster(false); await _bekle(2); return
	_h(maks > 50, ad + ": liste ekrandan uzun değil (kaydırılacak yer %d)" % maks)
	var p := sc.get_global_rect().get_center()
	var t := InputEventScreenTouch.new(); t.index = 0; t.position = _ek(p); t.pressed = true; root.push_input(t)
	await _bekle(2)
	for i in 12:
		var d := InputEventScreenDrag.new(); d.index = 0; p.y -= 20; d.position = _ek(p); d.relative = root.get_final_transform().basis_xform(Vector2(0, -20)); root.push_input(d)
		await _bekle(1)
	t = InputEventScreenTouch.new(); t.index = 0; t.position = _ek(p); t.pressed = false; root.push_input(t)
	await _bekle(2)
	var y := sc.scroll_vertical
	print(ad, " kaydırma: ", y, " / ", maks)
	_h(y > 100, ad + ": parmakla sürükleyince liste kaymadı (%d)" % y)
	# yenileme (ör. ‹ › düğmesi) kaydırma yerini korur
	E.yenile(); await _bekle(4)
	_h(absi(E._sc.scroll_vertical - y) <= 2, ad + ": yenilemede kaydırma başa döndü (%d → %d)" % [y, E._sc.scroll_vertical])
	# başka sekmeye geçince baştan başlar
	E.sekme_ac("haber" if E.sekme != "haber" else "dunya"); await _bekle(4)
	_h(E._sc.scroll_vertical == 0, ad + ": yeni sekme baştan açılmadı (%d)" % E._sc.scroll_vertical)
	a.lig_goster(false); await _bekle(2)

func _bitir() -> void:
	print("lig kaydırma: hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
