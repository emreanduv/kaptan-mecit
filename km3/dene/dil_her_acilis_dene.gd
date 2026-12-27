# Dil sorusu her açılışta (23 Ara 2026; CBM 4.29.5 karşılığı, Emre'nin TestFlight bildirimi: açılışta dil sorusu gelmiyordu).
# Çalıştır: godot --headless --path km3 -s dene/dil_her_acilis_dene.gd
# İlk açılışta sorulur, Türkçe öne seçili; dil seçildikten sonraki açılışta da sorulur ve kayıtlı dil öne seçili gelir;
# seçince perde kapanır; ?dil= ve denemelerin dilsorma işareti soruyu atlatır.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _bekle(n: int) -> void:
	for i in n: await process_frame

func _ac(arg: Dictionary) -> Node:
	var a: Node = load("res://ana.tscn").instantiate()
	a._arg = arg
	root.add_child(a)
	await _bekle(8)
	return a

func _kapat(a: Node) -> void:
	a.queue_free()
	await _bekle(3)

func _odak_yazi() -> String:
	var f := root.gui_get_focus_owner()
	return (f as Button).text if f is Button else ""

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dil.AYAR))
	Dil.ayarla(false, false)
	# 1) ilk açılış: sorulur, Türkçe öne seçili
	var a := await _ac({})
	_h(a._dil_perde != null, "ilk açılışta dil sorulmadı")
	_h(_odak_yazi() == "Türkçe", "ilk açılışta Türkçe öne seçili değil: " + _odak_yazi())
	a._dil_secildi(true)
	_h(a._dil_perde == null and Dil.en, "seçim perdeyi kapatmadı / dil değişmedi")
	await _kapat(a)
	# 2) yeniden açılış (güncellemeden sonra da): yine sorulur, kayıtlı dil (English) öne seçili
	Dil.ayarla(false, false)   # bellekteki dil sıfırlanır; açılışta kayıttan (English) okunmalı
	a = await _ac({})
	_h(a._dil_perde != null, "ikinci açılışta dil sorulmadı")
	_h(_odak_yazi() == "English", "ikinci açılışta kayıtlı dil öne seçili değil: " + _odak_yazi())
	a._dil_secildi(false)
	_h(a._dil_perde == null and not Dil.en, "Türkçe seçimi")
	await _kapat(a)
	# 3) denemeler ve adresteki dil soruyu atlatır
	a = await _ac({"dilsorma": "1"})
	_h(a._dil_perde == null, "dilsorma işaretiyle soruldu")
	await _kapat(a)
	a = await _ac({"dil": "tr"})
	_h(a._dil_perde == null, "dil argümanıyla soruldu")
	await _kapat(a)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Dil.AYAR))
	print("dil_her_acilis_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
