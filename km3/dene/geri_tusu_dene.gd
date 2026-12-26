# G158 Android geri tuşu (25 Ara 2026, CBM 4.29.11 karşılığı): XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/geri_tusu_dene.gd
# Geri tuşu oyunu sorusuz kapatmaz: Nasıl oynanır kapanır, lig ekranından menüye, maçta mola / moladan maça,
# ana menüde "Oyundan çıkılsın mı?" (Hayır öne seçili; ikinci geri = Hayır). Yerel derlemede quit_on_go_back kapalı.
# G160: moladaki ayar satırlarında "Arkadaşına öner" var ve paylaşımı açar.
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
	_h(not quit_on_go_back, "quit_on_go_back açık: geri tuşu oyunu sorusuz kapatır")
	# ana menü: çıkış sorusu, ikinci geri Hayır
	var r: String = a.geri_tusu()
	_h(r == "sor", "ana menüde geri sormadı: " + r)
	_h(a._cikis_kutu != null and a._cikis_kutu.visible, "çıkış kutusu görünmüyor")
	if a._cikis_kutu: _h(a._cikis_kutu.dialog_text in ["Oyundan çıkılsın mı?", "Exit the game?"], "çıkış sorusu metni: " + a._cikis_kutu.dialog_text)
	r = a.geri_tusu()
	_h(r == "hayir" and not a._cikis_kutu.visible, "ikinci geri kutuyu kapatmadı: " + r)
	# Nasıl oynanır açıkken
	a.yardim_goster(true)
	r = a.geri_tusu()
	_h(r == "yardim" and not a.yardim_acik, "Nasıl oynanır kapanmadı: " + r)
	# lig ekranı
	a.lig_goster(true)
	await _bekle(2)
	if a.lig_ekran.visible:
		r = a.geri_tusu()
		_h(r == "lig" and not a.lig_ekran.visible, "lig ekranından menüye dönmedi: " + r)
	else:
		print("not: lig ekranı açılmadı, lig adımı atlandı")
	# maç: mola, sonra maça dönüş; bildirim yolu da aynı işi yapar
	a.basla()
	await _bekle(4)
	_h(a.M != null and not a.M.demo and not a.menu_acik, "maç başlamadı")
	a.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_h(a.menu_acik and a.mola_mi(), "maçta geri molaya almadı")
	var sr: Array = a._mola_sira()
	_h(sr.has(16) and a.mola_dugmeler[16].get_parent() != null, "molada Arkadaşına öner satırı yok")
	_h(a.mola.satir_metni(16, false).find("Arkadaşına öner") >= 0, "satır metni: " + a.mola.satir_metni(16, false))
	a.mola.bas(16)
	_h(a.afis_gorunur(), "Arkadaşına öner paylaşımı açmadı")
	r = a.geri_tusu()
	_h(r == "devam" and not a.menu_acik, "moladan geri maça dönmedi: " + r)
	_h(a._cikis_kutu == null or not a._cikis_kutu.visible, "maçta çıkış sorusu açıldı")
	a.queue_free()
	await _bekle(3)
	print("geri_tusu_dene: ", "TAMAM" if hata == 0 else "%d HATA" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)
