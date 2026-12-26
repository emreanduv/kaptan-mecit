# Okunurluk denetimi (G154), KM3: ekrandaki her yazı, gerçekte üstünde durduğu zemine göre ölçülür.
#   XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/okunurluk_dene.gd
# Bütün ekranlar (dil, ana menü, Ayarlar, Yardım, çıkış sorusu, Düzenleme modu, lig / kupa / yol / milli görev bölümleri) ve MAÇ
# (HUD, afiş, tekrar, mola, devre arası, maç sonu raporu), 390x844 ve 844x390. KM3'te tek görünüm var, açık/koyu tema seçimi yok.
# Kural: normal yazı en az 4,5:1, büyük yazı (24 px; kalın 18,66 px, ekrandaki gerçek boy) en az 3:1. Düğmelerin üstüne gelme, basılı
# ve odak durumları da ölçülür. Yarı saydam zeminin altında hem beyaz hem siyah sahne denenir, en kötüsü sayılır.
# Sorun varsa ya da maç ekranı ölçülemezse çıkış 1. Ölçülmeyenler ayrıca yazılır: doğrudan sahne üstündeki yazılar ve _draw ile
# çizilenler (dokunmatik düğmeler, 2B saha, sezon grafiği): bunlara karede gözle bakılır (--kare=<klasör>, ekranlı çalıştırınca).
extends SceneTree

const BOYLAR := [Vector2i(390, 844), Vector2i(844, 390)]
const DOLU := .985        # bu örtücülükten sonra altı görünmez
const EN_AZ_MAC := 8      # maç ekranında ölçülmesi gereken en az yazı

var a: Node               # ana.tscn
var tur_bitti := false    # betik hatası _tur'u yarıda keserse ölçüm geçmiş sayılmaz
var olcek := 1.0          # mantıksal birim → ekran pikseli
var boy_ad := ""
var hata := 0
var toplam := 0
var gorulen := {}         # aynı bulgu bir kez yazılır
var sahnede := {}         # zemini sahne olan yazılar (gözle)
var ortulu := 0
var ortuk := {}
var ayrinti := false      # --ayrinti: her ekranda kaç yazı ölçüldü, hangileri başka pencerenin altında kaldı
# --yatay: yalnız 844x390 (kare alırken kısa tur)
var kare := ""
var kare_no := 0

# ---------- renk ----------
func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= .03928 else pow((v + .055) / 1.055, 2.4)
	return .2126 * f.call(clampf(c.r, 0, 1)) + .7152 * f.call(clampf(c.g, 0, 1)) + .0722 * f.call(clampf(c.b, 0, 1))
func _ust(u: Color, z: Color) -> Color:   # u'yu z'nin üstüne koy
	return Color(u.r * u.a + z.r * (1 - u.a), u.g * u.a + z.g * (1 - u.a), u.b * u.a + z.b * (1 - u.a), 1)
func _oran(x: Color, y: Color) -> float:
	var p := _lum(x); var q := _lum(y)
	return (maxf(p, q) + .05) / (minf(p, q) + .05)

# ---------- çizim listesi: ağaç sırasıyla (alttan üste) her denetimin dolgusu ----------
# {c, rect, kirp, renk}; renk null = resim / bilinmeyen dolgu
var cizim: Array = []
func _sb_renk(s: StyleBox):   # dolgu rengi; boşsa saydam, ölçülemezse null
	if s is StyleBoxFlat: return s.bg_color if s.draw_center else Color(0, 0, 0, 0)
	if s is StyleBoxEmpty or s is StyleBoxLine or s == null: return Color(0, 0, 0, 0)
	return null
func _rect(c: Control) -> Rect2: return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
func _ton(c: CanvasItem) -> Color:   # kalıtılan modulate
	var m := c.self_modulate
	var n: Node = c
	while n is CanvasItem: m *= n.modulate; n = n.get_parent()
	return m
func _dugme_sb(b: BaseButton, durum: String) -> StyleBox: return b.get_theme_stylebox(durum)

func _topla(n: Node, kirp: Rect2, kirpan: Node) -> void:
	if n is CanvasLayer and not n.visible: return
	if n is Window and not n.visible: return
	var kr := kirp; var kn := kirpan
	if n is CanvasItem:
		if not n.visible: return
		if n is Control:
			var c := n as Control
			var renkler: Array = []
			if c is ColorRect: renkler.append(c.color)
			elif c is TextureRect:
				if c.texture: renkler.append(null)
			elif c is PanelContainer or c is Panel or c is ScrollContainer: renkler.append(_sb_renk(c.get_theme_stylebox("panel")))
			elif c is Button:
				if not c.flat: renkler.append(_sb_renk(c.get_theme_stylebox("disabled" if c.disabled else ("pressed" if c.button_pressed else "normal"))))
			elif c is Label or c is RichTextLabel or c is LineEdit or c is TextEdit: renkler.append(_sb_renk(c.get_theme_stylebox("normal")))
			elif c is ProgressBar: renkler.append(_sb_renk(c.get_theme_stylebox("background")))
			var t := _ton(c)
			for r in renkler:
				if r != null: r = r * t
				if r == null or r.a > 0.0: cizim.append({"c": c, "rect": _rect(c), "kirp": kr, "kirpan": kn, "renk": r})
			cizim.append({"c": c, "rect": Rect2(), "kirp": kr, "kirpan": kn, "renk": Color(0, 0, 0, 0), "yazi": true})
			if c.clip_contents or c is ScrollContainer: kr = kr.intersection(_rect(c)); kn = c
	for x in n.get_children(true): _topla(x, kr, kn)

# noktanın arkasındaki olası zeminler. Dönen: Array[Color], ya da "sahne" / "ortulu" / "resim"
func _zemin(ben: int, p: Vector2, kendi: Array):
	var B: Dictionary = cizim[ben]; var c: Control = B.c
	var ort := 0.0
	var kat: Array = []
	for r in kendi: kat.append(r)
	for r in kat: ort = 1 - (1 - ort) * (1 - r.a)
	var i := ben - 1
	while i >= 0 and ort < DOLU:
		var x: Dictionary = cizim[i]; i -= 1
		if x.get("yazi", false) or x.c == c: continue
		if not (x.c as Node).is_ancestor_of(c):
			if not x.rect.has_point(p) or not x.kirp.has_point(p): continue
			if x.kirpan != B.kirpan and not B.kirp.has_point(p): continue
		if x.renk == null: return "resim"
		kat.append(x.renk); ort = 1 - (1 - ort) * (1 - x.renk.a)
	# sonra çizilip bu noktayı örten (pencere arkasında kalan) yazı okunmak için değildir
	if B.kirp.has_point(p):
		for j in range(ben + 1, cizim.size()):
			var x: Dictionary = cizim[j]
			if x.get("yazi", false) or x.c == c or c.is_ancestor_of(x.c): continue
			if x.rect.has_point(p) and x.kirp.has_point(p) and (x.renk == null or x.renk.a >= .5): return "ortulu"
	if ort < .5: return "sahne"
	var Z: Array = [Color.WHITE, Color.BLACK]
	kat.reverse()
	for k in kat: Z = Z.map(func(z): return _ust(k, z))
	return Z

# ---------- yazılar ----------
func _yol(c: Node) -> String:
	var y := str(a.get_path_to(c)) if a.is_ancestor_of(c) else str(c.get_path())
	var ek := ""
	for ad in ["menu", "ayar_panel", "mola_panel", "yardim_panel", "lig_ekran", "duzen_ekran", "_tp", "afis", "_canli", "_tekrar_kutu", "_dil_perde", "_cikis_kutu", "_canli_dugme", "canli_serit", "_imza", "bilgi"]:
		var k = a.get(ad)
		if k is Node and is_instance_valid(k) and (k == c or k.is_ancestor_of(c)): ek = ad
	return ek if ek != "" else y.right(40)

func _yaz(ekran: String, metin: String, durum: String, renk: Color, zemin: Color, oran: float, esik: float, yer: String, px: float) -> void:
	hata += 1
	var an := "%s|%s|%s|%s|%s" % [boy_ad, yer, durum, renk.to_html(), zemin.to_html()]
	if gorulen.has(an): return
	gorulen[an] = true
	print("  %s: %.2f < %.1f  %s%s  \"%s\"  #%s / #%s  %.0f px" % [ekran, oran, esik, yer, " [" + durum + "]" if durum != "" else "", metin.replace("\n", " ").left(40), renk.to_html(false), zemin.to_html(false), px])

func _olc_nokta(ekran: String, i: int, P: Array, metin: String, renk: Color, kendi: Array, px: float, kalin: bool, durum: String) -> bool:
	if metin.strip_edges() == "" or renk.a == 0.0: return false
	var esik := 3.0 if px >= 24.0 or (kalin and px >= 18.66) else 4.5
	var kotu := INF; var kz := Color.BLACK; var n := 0
	for p in P:
		var z = _zemin(i, p, kendi)
		if z is String:
			if z == "ortulu": continue
			sahnede["%s · %s · \"%s\" (%s)" % [_yol(cizim[i].c), ekran, metin.replace("\n", " ").left(40), z]] = true
			continue
		for b in z:
			n += 1
			var o := _oran(_ust(renk, b), b)
			if o < kotu: kotu = o; kz = b
	if n == 0:
		ortulu += 1; ortuk["%s · %s" % [_yol(cizim[i].c), ekran]] = metin.left(30); return false
	if kotu < esik - .005: _yaz(ekran, metin, durum, renk, kz, kotu, esik, _yol(cizim[i].c), px)
	return true

func _etiket_noktalari(l: Label) -> Array:
	var n := l.get_total_character_count(); var P: Array = []
	var gt := l.get_global_transform_with_canvas()
	for k in [0, n / 2, n - 1]:
		var r := l.get_character_bounds(k)
		if r.size.x > 0 and r.position.x < l.size.x: P.append(gt * r.get_center())
	return P if not P.is_empty() else [_rect(l).get_center()]

# BBCode: [renk, zemin, kalın, metin] parçaları; renk / zemin yoksa null
func _bb(t: String) -> Array:
	var R: Array = []; var renk: Array = []; var zem: Array = []; var kal := 0; var i := 0; var bas := 0
	while i <= t.length():
		if i == t.length() or t[i] == "[":
			if i > bas: R.append([renk.back() if renk else null, zem.back() if zem else null, kal > 0, t.substr(bas, i - bas)])
			if i == t.length(): break
			var son := t.find("]", i)
			if son < 0: break
			var e := t.substr(i + 1, son - i - 1)
			if e.begins_with("color="): renk.append(Color(e.substr(6)))
			elif e == "/color": renk.pop_back()
			elif e.begins_with("bgcolor="): zem.append(Color(e.substr(8)))
			elif e == "/bgcolor": zem.pop_back()
			elif e == "b": kal += 1
			elif e == "/b": kal -= 1
			i = son + 1; bas = i
		else: i += 1
	return R

func olc(ekran: String) -> int:
	cizim.clear()
	var ek := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	_topla(root, ek, null)
	olcek = root.get_final_transform().get_scale().y
	var say := 0
	for i in cizim.size():
		if not cizim[i].get("yazi", false): continue
		var c: Control = cizim[i].c
		if c.size.x < 1 or c.size.y < 1: continue
		var t := _ton(c)
		if t.a == 0.0: continue
		var b := olcek * c.get_global_transform_with_canvas().get_scale().y
		if c is Label:
			var l := c as Label
			var kendi := [_sb_renk(l.get_theme_stylebox("normal")) * t]
			if _olc_nokta(ekran, i, _etiket_noktalari(l), l.tr(l.text), l.get_theme_color("font_color") * t, kendi, l.get_theme_font_size("font_size") * b, false, ""): say += 1
		elif c is RichTextLabel:
			var r := c as RichTextLabel
			var kendi := [_sb_renk(r.get_theme_stylebox("normal")) * t]
			var P := [_rect(r).get_center(), _rect(r).position + Vector2(4, 4)]
			for x in _bb(r.text):
				var k := kendi.duplicate()
				if x[1] != null: k.push_front(x[1] * t)
				var fs := r.get_theme_font_size("bold_font_size" if x[2] else "normal_font_size")
				if _olc_nokta(ekran, i, P, x[3], (x[0] if x[0] != null else r.get_theme_color("default_color")) * t, k, fs * b, x[2], ""): say += 1
		elif c is LineEdit:
			var e := c as LineEdit
			var bos := e.text == ""
			for d in ["normal", "focus"]:
				var kendi := [_sb_renk(e.get_theme_stylebox("normal")) * t]
				if d == "focus": kendi.push_front(_sb_renk(e.get_theme_stylebox("focus")) * t)
				if _olc_nokta(ekran, i, [_rect(e).get_center()], e.placeholder_text if bos else e.text, e.get_theme_color("font_placeholder_color" if bos else "font_color") * t, kendi, e.get_theme_font_size("font_size") * b, false, d) and d == "normal": say += 1
		elif c is Button:
			var d := c as Button
			if d.disabled: continue    # pasif düğme kural dışı (WCAG); etkinken ölçülür
			# altındaki çocuk yazılar (menü satırı gibi) kendi başına ölçülür; düğmenin kendi yazısı her durumda
			var odaklanir := d.focus_mode != Control.FOCUS_NONE
			var D: Array = [["", "normal", "font_color", false], ["üstüne gelince", "hover", "font_hover_color", false], ["basılı", "pressed", "font_pressed_color", false]]
			if d.toggle_mode: D.append(["seçili+üstünde", "hover_pressed", "font_hover_pressed_color", false])
			if odaklanir:
				D.append(["odak", "normal", "font_focus_color", true]); D.append(["odak+üstünde", "hover", "font_hover_color", true]); D.append(["odak+basılı", "pressed", "font_pressed_color", true])
			var P := [_rect(d).get_center()]
			var m := d.get_theme_stylebox("normal").get_margin(SIDE_LEFT) + 4
			if d.alignment == HORIZONTAL_ALIGNMENT_LEFT: P = [_rect(d).position + Vector2(m, d.size.y / 2)]
			var ilk := true
			for x in D:
				var kendi: Array = []
				var olmadi := false
				if x[3]:
					var o = _sb_renk(d.get_theme_stylebox("focus"))
					if o == null: olmadi = true
					else: kendi.append(o * t)
				if not d.flat:
					var s = _sb_renk(d.get_theme_stylebox(x[1]))
					if s == null: olmadi = true
					else: kendi.append(s * t)
				if olmadi: continue
				if _olc_nokta(ekran, i, P, d.tr(d.text), d.get_theme_color(x[2]) * t, kendi, d.get_theme_font_size("font_size") * b, false, x[0]) and ilk: say += 1
				ilk = false
				# düğmenin üstündeki çocuk etiketler: üstüne gelince / basılınca zemin değişir
				if x[1] != "normal" or x[3]:
					for l in d.find_children("*", "Label", true, false):
						if not l.is_visible_in_tree(): continue
						var j := -1
						for q in range(i + 1, cizim.size()):
							if cizim[q].c == l and cizim[q].get("yazi", false): j = q; break
						if j < 0: continue
						var ks: Array = [_sb_renk(l.get_theme_stylebox("normal"))]
						ks.append_array(kendi)
						_olc_nokta(ekran, j, _etiket_noktalari(l), l.tr(l.text), l.get_theme_color("font_color") * _ton(l), ks, l.get_theme_font_size("font_size") * b, false, x[0])
	toplam += say
	if ayrinti: print("  . %s: %d" % [ekran, say])
	if kare != "":
		await process_frame
		await RenderingServer.frame_post_draw
		kare_no += 1
		root.get_texture().get_image().save_png("%s/%s-%03d-%s.png" % [kare, boy_ad, kare_no, ekran.validate_filename().replace(" ", "_")])
	return say

func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("  HATA ", m)
func _bekle(n := 3) -> void:
	for i in n: await process_frame

# ---------- gezinti ----------
func _lig_gez(ad: String) -> void:   # açık lig ekranının bütün bölümleri
	var L = a.lig; var E = a.lig_ekran
	E.sekme = "ana"; L.gorunum = "tablo"; E.yenile(); await _bekle()
	_h(await olc(ad + " menü") > 10, ad + " menüsü ölçülemedi")
	for s in E.SEKMELER:
		for g in E.ALT[s[0]]:
			if not E._alt_var(g): continue
			E.sekme = s[0]; L.gorunum = g[0]; E.yenile(); await _bekle()
			await olc("%s %s/%s" % [ad, s[0], g[0]])

func _mac_oyna(kosul: Callable, en_cok := 60 * 60 * 12) -> bool:
	var n := 0
	while n < en_cok:
		if kosul.call(): return true
		a._adim(); n += 1
	return false

func _tur() -> void:
	a = load("res://ana.tscn").instantiate(); a._arg = {"dilsorma": "1", "dokun": "1", "tohum": "7", "dil": "tr"}
	root.add_child(a); await _bekle(8)
	a.lig.sil(); a.vr = null
	var L = a.lig
	a._dil_sor(); await _bekle(); await olc("dil sorusu")
	a._dil_perde.free(); a._dil_perde = null
	a.menu_goster(true); await _bekle(); _h(await olc("ana menü") > 15, "ana menü ölçülemedi")
	a.ayar_goster(true); await _bekle(); _h(await olc("Ayarlar") > 10, "Ayarlar ölçülemedi")
	a.mola.kay(14, 1); a._ayar_yaz(); await _bekle(); await olc("Ayarlar değişik")
	a.ayar_kapat_iste(); await _bekle(); await olc("Ayarlar sorusu")
	a._ayar_geri_al(); a.ayar_goster(false)
	a.yardim_goster(true); await _bekle(); _h(await olc("Nasıl oynanır") > 3, "Nasıl oynanır ölçülemedi")
	a.yardim_goster(false)
	a._cikis_sor(); await _bekle(); await olc("çıkış sorusu"); a._cikis_kutu.hide()
	a.duzen_ac(); await _bekle(); _h(await olc("Düzenleme modu") > 10, "Düzenleme modu ölçülemedi")
	a.duzen_ekran._uyari.text = "Deneme uyarısı"; await _bekle(); await olc("Düzenleme uyarısı")
	a.duzen_ekran._web = true; a.duzen_ac(); await _bekle(); await olc("Düzenleme modu (web girdileri)")   # telefonda alanlar düğmedir
	a.duzen_ekran._web = false
	a.duzen_ekran.visible = false
	# lig: kariyer yok, kariyerler, seçimler
	a.lig_goster(true); await _bekle(); await olc("lig kurulum")
	for k in ["kupa", "yol"]:
		L.kip = k; a.lig_ekran.yenile(); await _bekle(); await olc(k + " kurulum")
	L.kip = "lig"
	# sezon ortası
	seed(7); L.yeni_sezon(0, 0)
	for i in 12:
		L._karne_yaz(L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return {"n": x[2], "not_": 5.2 + float(posmod(hash(x[2] + str(i)), 34)) / 10.0, "a": posmod(hash(str(i) + x[2]), 7) / 6}))
		L.haftayi_simule()
	var I: Array = L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return str(x[2]))
	if not L.d.has("sak"): L.d.sak = {}
	L.d.sak[I[3]] = [2, 2]; L._teklif_uret(true); L.mesaj = "Deneme mesajı"
	L.son_rapor = "x"
	a.lig_goster(true); await _bekle(); await _lig_gez("lig")
	a.lig_goster(true, true); await _bekle(); await olc("kariyerler"); L.secim = false
	# sezon sonu
	var n := 0
	while not L.bitti() and n < 60: L.haftayi_simule(); n += 1
	a.lig_goster(true); await _bekle(); await _lig_gez("sezon sonu")
	# görevden alınma
	L.gorunum = "tablo"; L.sonraki_sezon(); L._is_kovul("hafta"); a.lig_goster(true); await _bekle(); await olc("görevden alındı")
	L.sil(); L.yeni_sezon(0, 0)
	# kupa ve 1923 Yolu
	L.kip = "kupa"; L.kupa_basla("mil", L.kupa_katilim("mil")[0])
	for i in 7:
		L.kupa_sim_mac(); a.lig_goster(true); await _bekle(); await olc("kupa %d" % (i + 1))
		if L.kupa_benim_mac() == null: break
	L.kip = "yol"; L.yol_basla(L.yol_adaylar()[0]); L.yol.i = 37
	for i in 2: L.yol_simule() if L.has_method("yol_simule") else null
	a.lig_goster(true); await _bekle(); await olc("1923 Yolu")
	L.kip = "lig"; L.mesaj = ""
	# her kulübün renkleri: rozet ve maç kartı
	await _kulupler()
	# maç
	for i in 3: L.haftayi_simule()
	a.lig_goster(true); a.lig_mac_basla(); await _bekle()
	a._seremoni_bitir(); a._anl.beklenen = 0.0 if a._anl else 0.0
	_mac_oyna(func(): return a.M.clock > 25.0)
	a._ctab_t = 0.0; a._canli_t = 0.0; a._yorum.text = "Deneme anlatımı"; a._yorum.visible = true
	await _bekle(4); a.afis.visible = false; a._afis_t = 0.0; await _bekle(2)
	_h(a.M != null and not a.M.demo and not a.menu_acik, "maç başlamadı")
	var hud := await olc("maç HUD")
	_h(hud >= EN_AZ_MAC, "maç ekranı ölçülemedi (%d yazı)" % hud)
	_h(a._tp.is_visible_in_tree() and a._canli.is_visible_in_tree() and a.canli_serit.is_visible_in_tree(), "maçta tabela / puan durumu / skor şeridi görünmüyor")
	a.afis_goster("GOL", "Deneme afişi", 30.0); await _bekle(6); await olc("maç duyurusu")
	_h(a.afis.is_visible_in_tree(), "duyuru görünmüyor")
	a._tekrar_kutu.visible = true; cizim.clear(); await olc("maç tekrar"); a._tekrar_kutu.visible = false
	a.afis.visible = false; a.dok.visible = true; a.bilgi.visible = true; await _bekle(2); await olc("maç klavye"); a.bilgi.visible = false
	a.kam_mod = 7; await _bekle(6); await olc("maç 2B saha"); a.kam_mod = 0
	a.menu_goster(true); await _bekle(6); _h(a.mola_panel.is_visible_in_tree(), "mola açılmadı")
	var ml := await olc("mola"); _h(ml > 12, "mola ölçülemedi")
	a.mola_bilgi("Değişiklik şu an yapılamıyor"); a.menu_goster(false)
	_h(_mac_oyna(func(): return a.M.half == 2), "devre arası gelmedi")
	a._devre_bitir(); a.menu_goster(true); await _bekle(6); _h(a.devre_karnesi_acik(), "devre karnesi açılmadı"); await olc("devre arası"); a.menu_goster(false)
	a.M.T[0].human = false
	_h(_mac_oyna(func(): return a.M.state == "over", 60 * 60 * 15), "maç bitmedi")
	a._lig_bitir(); await _bekle(6); _h(a.yardim_panel.is_visible_in_tree() and a._son_tablo.visible, "maç sonu raporu açılmadı")
	_h(await olc("maç sonu") > 40, "maç sonu ölçülemedi")
	a.yardim_goster(false); await _bekle(); await olc("maç sonrası lig")
	L.sil(); a.queue_free(); await _bekle(4)
	tur_bitti = true

func _kulupler() -> void:
	var L = a.lig; var E = a.lig_ekran
	for lg in L.veri.ligler:
		for t in lg.takimlar:
			var k: Control = E._takim_kutu(t); a.ui.add_child(k); k.position = Vector2(20, 20)
			if t == lg.takimlar[0]: await process_frame
			k.reset_size()
			var yz: Label = k.get_child(0)
			var o := _oran(yz.get_theme_color("font_color"), (k.get_theme_stylebox("panel") as StyleBoxFlat).bg_color)
			toplam += 1
			if o < 4.495: _yaz("kulüp renkleri", str(t.ad), "", yz.get_theme_color("font_color"), (k.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, o, 4.5, "kulüp kutusu", 18 * olcek)
			k.free()

func _initialize() -> void:
	ayrinti = OS.get_cmdline_user_args().has("--ayrinti")
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--kare="): kare = x.trim_prefix("--kare=")
	if kare != "" and DisplayServer.get_name() == "headless": print("kare için ekranlı çalıştır (xvfb-run)"); kare = ""
	for s in 6: await process_frame   # ilk karelerde başsız pencere kendi boyunu yazar
	for b: Vector2i in BOYLAR:
		if OS.get_cmdline_user_args().has("--yatay") and b.x < b.y: continue
		boy_ad = "%dx%d" % [b.x, b.y]; root.size = b; await _bekle(2)
		var once := toplam; var h0 := hata
		print("== ", boy_ad, "  (tek görünüm; açık/koyu tema seçimi yok)")
		tur_bitti = false
		await _tur()
		_h(tur_bitti, "tur yarıda kaldı (betik hatası)")
		_h(root.size == b, "ekran boyu tutmadı: %s" % root.size)
		print("   %d yazı ölçüldü, %d bulgu, ölçek %.2f" % [toplam - once, hata - h0, olcek])
	print("sahne / resim üstünde, gözle bakılacak: %d" % sahnede.size())
	for s in sahnede: print("  ~ ", s)
	if ayrinti:
		for s in ortuk: print("  örtülü ", s, "  ", ortuk[s].replace("\n", " "))
	print("okunurluk_dene ölçülen=%d örtülü=%d tekil=%d hata=%d" % [toplam, ortulu, gorulen.size(), hata])
	quit(1 if hata > 0 else 0)
