# Ulaşılamayan düğme taraması (B2): her ekrandaki her düğmeye gerçekten basılabiliyor mu?
#   XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/dugme_ulasim_dene.gd   (kısa tur: -- --boy=844x390 --dil=en)
# Ekran gezisi okunurluk_dene.gd'ninkidir (dil sorusu, menü, Ayarlar, lig / kupa / yol bölümleri, mola, devre arası, maç sonu).
# Düğme kaydırılabilen bir bölümdeyse önce görünür yere kaydırılır; sonra ortası ekranın içinde olmalı, en az %60'ı kırpılmadan
# görünmeli ve ortasına gelen işaretçi başka bir denetime değil o düğmeye denk gelmeli. Değilse hata, çıkış 1.
# --boz: taramanın denetimi; her ekranda bir düğme ekran dışına itilir ve bir düğmenin üstü örtülür, ikisi de yakalanmalı.
# REGRESYON: parca=4
extends "res://dene/okunurluk_dene.gd"

var dugme := 0
var ekran_say := 0
var kaydirilan := 0
var boz_ekran := 0
var boz_yakalanan := 0

func _gorunur(c: Control) -> Rect2:   # düğmenin kırpılmadan kalan yeri
	var r := _rect(c).intersection(c.get_viewport().get_visible_rect())   # ayrı pencerede (çıkış sorusu) pencerenin kendi alanı
	var n := c.get_parent()
	while n:
		if n is Control and (n.clip_contents or n is ScrollContainer): r = r.intersection(_rect(n))
		n = n.get_parent()
	return r

func _kaydir(c: Control) -> void:
	var n := c.get_parent(); var oldu := false
	while n:
		if n is ScrollContainer: n.ensure_control_visible(c); oldu = true
		n = n.get_parent()
	if oldu: kaydirilan += 1; await process_frame

func _altindaki(v: Viewport, p: Vector2) -> Control:
	var e := InputEventMouseMotion.new(); e.position = v.get_final_transform() * p; e.global_position = e.position
	v.push_input(e)
	return v.gui_get_hovered_control()

func _dugme_ad(b: Control) -> String:
	var t := str(b.get("text")) if b.get("text") != null else ""
	if t == "":
		for l in b.find_children("*", "Label", true, false):
			if l.text != "": t = l.text; break
	return "%s \"%s\"" % [_yol(b), t.replace("\n", " ").left(40)]

func _neden(b: Control) -> String:   # "" = basılabiliyor
	await _kaydir(b)
	if not is_instance_valid(b) or not b.is_visible_in_tree(): return ""
	var r := _rect(b); var g := _gorunur(b)
	if g.size.x <= 0 or g.size.y <= 0: return "ekranın dışında (%s)" % r
	if g.get_area() < r.get_area() * .6: return "büyük bölümü kesik (%d / %d)" % [g.get_area(), r.get_area()]
	if b.get_viewport() != root: return ""   # ayrı pencere (çıkış sorusu) her şeyin üstünde açılır; yeri ve boyu yukarıda ölçüldü
	var u := _altindaki(b.get_viewport(), g.get_center())
	if u == b or (u and b.is_ancestor_of(u)): return ""
	return "üstü örtülü: %s" % (_dugme_ad(u) + " " + u.get_class() if u else "işaretçi hiçbir şeye denk gelmiyor")

func _liste(kok: Node) -> Array:
	var D: Array = kok.find_children("*", "BaseButton", true, false)
	D.append_array(kok.find_children("*", "LineEdit", true, false)); D.append_array(kok.find_children("*", "Slider", true, false))
	if kok is BaseButton: D.append(kok)
	return D.filter(func(b): return b.is_visible_in_tree() and not (b is BaseButton and b.disabled) and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.size.x >= 1 and b.size.y >= 1)

func ekran(ad: String, hedef: Node, _sinir := "") -> void:
	if hedef == null or not is_instance_valid(hedef): _h(false, ad + ": hedef yok"); return
	var kok: Node = a.lig_ekran if a.lig_ekran and (hedef == a.lig_ekran or a.lig_ekran.is_ancestor_of(hedef)) else hedef   # ligde üst şerit de
	ekran_say += 1
	if hedef is Window: _h(Rect2i(Vector2i.ZERO, root.get_visible_rect().size).encloses(Rect2i(hedef.position, hedef.size)), ad + ": pencere ekrana sığmıyor")
	var D := _liste(kok)
	if boz:
		if D.is_empty() or hedef is Window: return
		var ilk: Control = null
		for b in D:
			if await _neden(b) == "": ilk = b; break
		if ilk == null: return
		boz_ekran += 1
		var ort := ColorRect.new(); ort.top_level = true; ort.mouse_filter = Control.MOUSE_FILTER_STOP; a.ui.add_child(ort)
		ort.z_index = 4000; var g := _gorunur(ilk); ort.size = g.size; ort.global_position = g.position
		await _bekle(2)
		if await _neden(ilk) != "": boz_yakalanan += 1
		else: _h(false, ad + ": örtülen düğme yakalanmadı")
		ort.free(); await _bekle(1)
		return
	for b in D:
		if not is_instance_valid(b): continue
		dugme += 1
		var n: String = await _neden(b)
		if n != "": _bir(ad, _dugme_ad(b), n)
	if ayrinti: print("  . %s: %d düğme" % [ad, D.size()])

# renk ölçümü bu taramanın işi değil; onun yerine öteki gezinin uğramadığı ekranlar: hazırlık kampı, yönetim, telefon uygulaması düzeni
func _kulupler() -> void:
	var L = a.lig
	L.sil(); L.yeni_sezon(0, 3); L.gorunum = "kamp"; a.lig_goster(true); await _bekle(); await ekran("kamp", _lig_ic())
	L.sil(); L.yeni_sezon(0, 0)
	a.lig_goster(false); await _bekle()
	a._arg["mobil"] = "1"; a._yerlesim(); await _bekle()
	a.menu_goster(true); await _bekle(); await ekran("ana menü (telefon)", a.menu)
	a.ayar_goster(true); await _bekle(); await ekran("Ayarlar (telefon)", a.ayar_panel); a.ayar_goster(false)
	a._arg.erase("mobil"); a._yerlesim(); a.menu_goster(false); await _bekle()

# telefon (küçük, dik, uzun), tablet ve masaüstü
const BOYLAR_D := [Vector2i(844, 390), Vector2i(390, 844), Vector2i(667, 375), Vector2i(320, 568), Vector2i(1024, 768), Vector2i(1280, 720)]
func _initialize() -> void:
	var A := OS.get_cmdline_user_args()
	ayrinti = A.has("--ayrinti"); boz = A.has("--boz")
	for s in 6: await process_frame   # ilk karelerde başsız pencere kendi boyunu yazar
	var yb := ""; var yd := ""
	for x in A:
		if x.begins_with("--boy="): yb = x.trim_prefix("--boy=")
		if x.begins_with("--dil="): yd = x.trim_prefix("--dil=")
	var parca := [1, 1]   # --parca=1/4: on iki turun dörtte biri
	for x in A:
		if x.begins_with("--parca="): parca = Array(x.trim_prefix("--parca=").split("/")).map(func(v): return int(v))
	var tur := 0; var sira := -1
	for b: Vector2i in BOYLAR_D:
		for dil in ["tr", "en"]:
			if (yb != "" and yb != "%dx%d" % [b.x, b.y]) or (yd != "" and yd != dil): continue
			sira += 1
			if sira % parca[1] != parca[0] - 1: continue
			tur += 1; boy_ad = "%dx%d %s" % [b.x, b.y, dil]; root.size = b; await _bekle(2)
			var d0 := dugme; var h0 := hata
			tur_bitti = false
			await _tur(dil)
			_h(tur_bitti, "tur yarıda kaldı (betik hatası)")
			_h(root.size == b, "ekran boyu tutmadı: %s" % root.size)
			if not boz: _h(dugme - d0 > 500, "yeterince düğme denenmedi (%d)" % (dugme - d0))
			print("== %s  %d düğme denendi, %d bulgu" % [boy_ad, dugme - d0, hata - h0])
	_h(tur > 0, "hiçbir tur koşmadı")
	if boz: _h(boz_ekran > 40, "boz denemesi az ekranda koştu (%d)" % boz_ekran)
	print("dugme_dene ekran=%d düğme=%d kaydırılan=%d tekil=%d hata=%d%s" % [ekran_say, dugme, kaydirilan, gorulen.size(), hata, " boz=%d/%d" % [boz_yakalanan, boz_ekran] if boz else ""])
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
