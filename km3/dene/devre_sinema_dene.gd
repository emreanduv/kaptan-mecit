# Devre arası sineması denemesi (Emre, 18 Ara 2026: devre arasında takım konuşması için kulübeyi açıp kapatınca
# ikinci yarı oyuncular görünmeden başladı; sahada yalnız gölgeleri vardı, bir kısmı tünelde kaldı).
# Çalıştır: godot --headless --path km3 -s dene/devre_sinema_dene.gd
# Üç yol denenir: kulübe hiç açılmaz; tünel yürüyüşü sırasında açılıp kapanır; havadan stat sırasında açılıp kapanır.
# Her yolda: sinema biter, ikinci yarıya geçilir, sahadaki her oyuncu görünür ve dizilişindedir, tünelde kimse kalmaz.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _ilk_yari_bitir(a: Node) -> void:
	a._mac_kur(Taktik.kadro_kur(a._takim(0, 0), a.veri.ligler[0].id, "", [], [], false), Taktik.kadro_kur(a._takim(0, 1), a.veri.ligler[0].id, "", [], [], false), 4, 1, false)
	a._seremoni_bitir()
	a.menu_acik = false
	var n := 0
	while a._devre_t < 0.0 and n < 60 * 60 * 20: a._adim(); a.M.olaylar.clear(); n += 1

func _dene(a: Node, ad: String, kulube_t: float) -> void:
	_ilk_yari_bitir(a)
	_h(a._devre_t >= 0.0, ad + ": devre arası sineması başlamadı")
	var acildi := false
	var n := 0
	while a._devre_t >= 0.0 and n < 60 * 60:
		if kulube_t >= 0.0 and not acildi and a._devre_t >= kulube_t:
			acildi = true
			a.menu_acik = true
			for i in 30: a._devre_kare(1.0 / 60.0)   # kulübe açıkken sinema bekler
			a.menu_acik = false
		a._devre_kare(1.0 / 60.0); n += 1
	_h(a._devre_t < 0.0, ad + ": sinema bitmedi")
	_h(int(a.M.half) == 2, ad + ": ikinci yarıya geçilmedi (yarı %d)" % int(a.M.half))
	var gorunmez := 0; var tunelde := 0
	var tn: Vector2 = a._tunel()
	for f in a.oyuncular:
		var p = f.get_meta("oy")
		if not a.M.P.has(p): continue
		if not f.visible: gorunmez += 1
		if Vector2(p.x, p.y).distance_to(tn) < 3.0: tunelde += 1
	_h(gorunmez == 0, ad + ": %d oyuncu görünmez" % gorunmez)
	_h(tunelde == 0, ad + ": %d oyuncu tünelde kaldı" % tunelde)
	_h(a._devre_hedef.is_empty() and a._devre_gizli.is_empty(), ad + ": sinema durumu temizlenmedi")
	print("  %s: yarı %d, görünmez %d, tünelde %d" % [ad, int(a.M.half), gorunmez, tunelde])

func _initialize() -> void:
	var a: Node = load("res://ana.tscn").instantiate()
	a._arg = {"dilsorma": "1"}
	root.add_child(a)
	for i in 10: await process_frame
	await _dene(a, "kulübesiz", -1.0)
	await _dene(a, "tünel yürüyüşünde kulübe", 3.0)
	await _dene(a, "havadan statta kulübe", 9.0)
	print("devre arası sineması: hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
