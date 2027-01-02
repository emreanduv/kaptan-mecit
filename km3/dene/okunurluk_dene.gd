# REGRESYON: sinir=2400
# Okunurluk denetimi (G154), KM3: ekrandaki her yazı, gerçekte üstünde durduğu zemine göre ölçülür.
#   XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/okunurluk_dene.gd
# Bütün ekranlar (dil, ana menü, Ayarlar, Yardım, çıkış sorusu, Düzenleme modu, lig / kupa / yol / milli görev bölümleri) ve MAÇ
# (HUD, afiş, tekrar, mola, devre arası, maç sonu raporu); 390x844, 844x390 ve masaüstü 1280x720, Türkçe ve İngilizce. KM3'te tek
# görünüm var, açık/koyu tema seçimi yok.
# Her ekranın bir hedefi (ölçülen pencerenin kendisi) ve EN_AZ'da alt sınırı var: hedef görünmüyorsa, boş ya da yarım çizildiyse hata.
# Kısa tur: --boy=844x390  --dil=en. --boz: her ekranın içi boşaltılıp ölçülür, sınıra takılmayan ekran hata sayılır (denetimin denetimi).
# Kural: normal yazı en az 4,5:1, büyük yazı (24 px; kalın 18,66 px, ekrandaki gerçek boy) en az 3:1. Düğmelerin üstüne gelme, basılı
# ve odak durumları da ölçülür. Yarı saydam zeminin altında hem beyaz hem siyah sahne denenir, en kötüsü sayılır.
# Sorun varsa ya da bir ekran ölçülemezse çıkış 1. Ölçülmeyenler ayrıca yazılır: doğrudan sahne üstündeki yazılar ve _draw ile
# çizilenler (dokunmatik düğmeler, 2B saha, sezon grafiği): bunlara karede gözle bakılır (--kare=<klasör>, ekranlı çalıştırınca).
extends SceneTree

const BOYLAR := [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]
const DOLU := .985        # bu örtücülükten sonra altı görünmez
# ekran başına en az yazı: küçük ekranlarda (en çok 7 yazı) hepsi; sayısı hep aynı çıkanlarda %95'i, değişenlerde görülen en azın %80'i
# (--ayrinti yazar)
const EN_AZ := {
	"dil sorusu": 5, "ana menü": 43, "Ayarlar": 22, "Ayarlar değişik": 23, "Ayarlar sorusu": 3, "silme sorusu": 6, "silme sonucu": 2, "Nasıl oynanır": 5, "çıkış sorusu": 3,
	"Düzenleme modu": 55, "Düzenleme uyarısı": 1, "Düzenleme modu (web girdileri)": 39, "lig kurulum": 71, "kupa kurulum": 70, "yol kurulum": 36,
	"lig menü": 20, "lig genel/tablo": 198, "lig genel/rakip": 45, "lig kadro/kadro": 140, "lig kadro/gelisim": 58, "lig kadro/altyapi": 19,
	"lig kadro/sozlesme": 90, "lig kadro/soyunma": 19, "lig transfer/transfer": 10, "lig transfer/scout": 13, "lig fikstur/fikstur": 146,
	"lig fikstur/seyir": 22, "lig lig/tablo": 156, "lig lig/goller": 85, "lig lig/ist": 39, "lig lig/odul": 114, "lig kulup/kulup": 61,
	"lig kulup/kurul": 28, "lig kulup/tarih": 23, "lig kulup/arsiv": 9, "lig haber/haber": 34, "lig dunya/milli": 70, "lig dunya/ara": 7,
	"kariyerler": 40, "sezon sonu menü": 20, "sezon sonu genel/tablo": 180, "sezon sonu kadro/kadro": 140, "sezon sonu kadro/gelisim": 58,
	"sezon sonu kadro/altyapi": 19, "sezon sonu kadro/sozlesme": 91, "sezon sonu kadro/soyunma": 19, "sezon sonu transfer/transfer": 10,
	"sezon sonu transfer/scout": 13, "sezon sonu fikstur/fikstur": 167, "sezon sonu fikstur/seyir": 30, "sezon sonu lig/tablo": 156,
	"sezon sonu lig/goller": 85, "sezon sonu lig/ist": 39, "sezon sonu lig/odul": 114, "sezon sonu kulup/kulup": 71, "sezon sonu kulup/kurul": 28,
	"sezon sonu kulup/tarih": 24, "sezon sonu kulup/arsiv": 65, "sezon sonu haber/haber": 38, "sezon sonu dunya/milli": 70, "sezon sonu dunya/ara": 7,
	"görevden alındı": 21, "kupa": 446, "1923 Yolu": 35, "maç tabelası": 3, "maç puan durumu": 76, "maç skor şeridi": 1, "maç duyurusu": 2,
	"maç tekrar": 2, "maç klavye": 1, "maç 2B saha": 3, "mola": 86, "devre arası": 86, "maç sonu": 155, "maç sonrası lig": 19}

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
var boz := false          # --boz
var yakalanan := 0
var say_c := {}           # son ölçümde denetim başına ölçülen yazı
var en_dusuk := {}        # --ayrinti: ekran başına görülen en az yazı (EN_AZ buradan seçilir)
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
	for ad in ["menu", "ayar_panel", "mola_panel", "yardim_panel", "lig_ekran", "duzen_ekran", "_tp", "afis", "_canli", "_tekrar_kutu", "_dil_perde", "_cikis_kutu", "_sil_perde", "_canli_dugme", "canli_serit", "_imza", "bilgi"]:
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
	cizim.clear(); say_c.clear()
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
			if _olc_nokta(ekran, i, _etiket_noktalari(l), l.tr(l.text), l.get_theme_color("font_color") * t, kendi, l.get_theme_font_size("font_size") * b, false, ""): say += 1; _say(c)
		elif c is RichTextLabel:
			var r := c as RichTextLabel
			var kendi := [_sb_renk(r.get_theme_stylebox("normal")) * t]
			var P := [_rect(r).get_center(), _rect(r).position + Vector2(4, 4)]
			for x in _bb(r.text):
				var k := kendi.duplicate()
				if x[1] != null: k.push_front(x[1] * t)
				var fs := r.get_theme_font_size("bold_font_size" if x[2] else "normal_font_size")
				if _olc_nokta(ekran, i, P, x[3], (x[0] if x[0] != null else r.get_theme_color("default_color")) * t, k, fs * b, x[2], ""): say += 1; _say(c)
		elif c is LineEdit:
			var e := c as LineEdit
			var bos := e.text == ""
			for d in ["normal", "focus"]:
				var kendi := [_sb_renk(e.get_theme_stylebox("normal")) * t]
				if d == "focus": kendi.push_front(_sb_renk(e.get_theme_stylebox("focus")) * t)
				if _olc_nokta(ekran, i, [_rect(e).get_center()], e.placeholder_text if bos else e.text, e.get_theme_color("font_placeholder_color" if bos else "font_color") * t, kendi, e.get_theme_font_size("font_size") * b, false, d) and d == "normal": say += 1; _say(c)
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
				if _olc_nokta(ekran, i, P, d.tr(d.text), d.get_theme_color(x[2]) * t, kendi, d.get_theme_font_size("font_size") * b, false, x[0]) and ilk: say += 1; _say(c)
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
	_sigar(ekran)
	toplam += say
	if ayrinti: print("  . %s: %d" % [ekran, say])
	if kare != "":
		await process_frame
		await RenderingServer.frame_post_draw
		kare_no += 1
		root.get_texture().get_image().save_png("%s/%s-%03d-%s.png" % [kare, boy_ad.replace(" ", "-"), kare_no, ekran.validate_filename().replace(" ", "_")])
	return say

# ölçülen her yazı ekrana yandan sığar; kısaltılan yazıya (clip_text) en az birkaç harflik yer kalır; İngilizce'de Türkçe kalmaz
const TURKCE := "(?<!\\p{L})([Gg]rafik|[Hh]ak|[Dd]akika\\p{L}*|[Aa]ra kaldı|[Ss]ezon\\p{L}*|[Hh]afta\\p{L}*|[Pp]uan\\p{L}*|[Oo]yuncu\\p{L}*|[Kk]ulü[pb]\\p{L}*|[Mm]aç(ı|ın|a|ta|tan|lar\\p{L}*)?|[Gg]oller|[Kk]aydet\\p{L}*|[Tt]eklif\\p{L}*|[Ss]özleşme\\p{L}*|[Aa]çık|[Kk]apalı|[Ee]min misin|[Dd]üzenleme\\p{L}*|[Dd]eğişiklik\\p{L}*)(?!\\p{L})"
var _tr := RegEx.create_from_string(TURKCE)
func _sigar(ekran: String) -> void:
	if boz: return
	var gen := root.get_visible_rect().size.x
	for c: Control in say_c:
		var r := _rect(c); var k := Rect2(0, 0, gen, 1)
		var n := c.get_parent()
		while n:   # kaydırılan bölümün kendi sınırı
			if n is ScrollContainer: k = k.intersection(Rect2(_rect(n).position.x, 0, _rect(n).size.x, 1)); break
			n = n.get_parent()
		var ad := "%s \"%s\"" % [_yol(c), str(c.text).replace("\n", " ").left(30)]
		if r.position.x < k.position.x - 1.5 or r.end.x > k.end.x + 1.5: _bir(ekran, ad, "ekrandan taşıyor (%d..%d / %d)" % [r.position.x, r.end.x, k.end.x])
		if (c is Label or c is Button) and c.clip_text:
			var yer := c.size.x - c.get_theme_stylebox("normal").get_minimum_size().x
			var tam: float = c.get_theme_font("font").get_string_size(c.tr(c.text), HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
			if yer < minf(tam, 60.0) - 1.5: _bir(ekran, ad, "kutusu boş kalıyor (%d / %d)" % [yer, tam])
		if Dil.en and c.can_auto_translate() and not c is LineEdit:
			var m := _tr.search(Dil.cevir(str(c.text)))
			if m: _bir(ekran, "%s \"%s\"" % [_yol(c), Dil.cevir(str(c.text)).replace("\n", " ").left(90)], "Türkçe kaldı: " + m.get_string())
func _bir(ekran: String, ad: String, m: String) -> void:   # aynı bulgu bir kez yazılır
	hata += 1
	if not gorulen.has(boy_ad + ad + m.left(12)): gorulen[boy_ad + ad + m.left(12)] = true; print("  %s: %s %s" % [ekran, ad, m])
func _say(c: Control) -> void: say_c[c] = say_c.get(c, 0) + 1

# hedef: ekranın kendisi (denetim ya da pencere). Alt sınır yalnız hedefin içindeki yazılarla dolar: arkadaki menü sayılmaz.
func ekran(ad: String, hedef: Node, sinir := "") -> void:
	sinir = ad if sinir == "" else sinir
	if hedef == null or not is_instance_valid(hedef): _h(false, ad + ": hedef yok"); return
	_h(EN_AZ.has(sinir), ad + ": alt sınır tanımlı değil")
	var az: int = EN_AZ.get(sinir, 1)
	if boz:   # ekran boş çizilmiş gibi: hedefin kendisi durur, içi boşalır
		var gizlenen: Array = []
		for x in hedef.get_children(true):
			if (x is CanvasItem or x is Window) and x.visible: x.visible = false; gizlenen.append(x)
		if hedef is Label: gizlenen.append(hedef.text); hedef.text = ""
		var h0 := hata; await olc(ad)
		if _hedef_sayisi(hedef) < az: yakalanan += 1; hata = h0
		else: _h(false, ad + ": boş çizilince yakalanmadı")
		for x in gizlenen:
			if x is String: hedef.text = x
			else: x.visible = true
		await _bekle(1); return
	if hedef is Control and not _rect(hedef).intersects(Rect2(Vector2.ZERO, root.get_visible_rect().size)):   # kaydırılan ekranın altında kalmış
		var n: Node = hedef.get_parent()
		while n and not n is ScrollContainer: n = n.get_parent()
		if n: n.ensure_control_visible(hedef); await _bekle(2)
	var gorunur: bool = hedef.visible and hedef.size.x > 1 if hedef is Window else hedef.is_visible_in_tree() and _ton(hedef).a > 0.0 and _rect(hedef).intersects(Rect2(Vector2.ZERO, root.get_visible_rect().size))
	_h(gorunur, ad + ": ekranda görünmüyor")
	await olc(ad)
	var n := _hedef_sayisi(hedef)
	en_dusuk[sinir] = mini(en_dusuk.get(sinir, 99999), n)
	_h(n >= az, "%s ölçülemedi (%d yazı, en az %d)" % [ad, n, az])
	if hedef == a.lig_ekran._sc and is_instance_valid(a.lig_ekran.icerik): _h(_hedef_sayisi(a.lig_ekran.icerik) > 0, ad + " gövdesi boş")   # sekme bandı dururken bölüm boş
func _hedef_sayisi(hedef: Node) -> int:
	var n := 0
	for c in say_c:
		if is_instance_valid(c) and (c == hedef or hedef.is_ancestor_of(c)): n += say_c[c]
	return n

func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("  HATA ", m)
func _bekle(n := 3) -> void:
	for i in n: await process_frame

# ---------- gezinti ----------
func _lig_ic() -> Node: return a.lig_ekran._sc   # üst şerit her zaman yazılı: sınır yalnız içerikle dolar
func _lig_gez(ad: String) -> void:   # açık lig ekranının bütün bölümleri
	var L = a.lig; var E = a.lig_ekran
	E.sekme = "ana"; L.gorunum = "tablo"; E.yenile(); await _bekle()
	await ekran(ad + " menü", _lig_ic())
	for s in E.SEKMELER:
		for g in E.ALT[s[0]]:
			if not E._alt_var(g): continue
			E.sekme = s[0]; L.gorunum = g[0]; E.yenile(); await _bekle()
			await ekran("%s %s/%s" % [ad, s[0], g[0]], _lig_ic())

func _mac_oyna(kosul: Callable, en_cok := 60 * 60 * 12) -> bool:
	var n := 0
	while n < en_cok:
		if kosul.call(): return true
		a._adim(); n += 1
	return false

func _tur(dil: String) -> void:
	a = load("res://ana.tscn").instantiate(); a._arg = {"dilsorma": "1", "dokun": "1", "tohum": "7", "dil": dil}
	root.add_child(a); await _bekle(8)
	a.lig.sil(); a.vr = null
	var L = a.lig
	a._dil_sor(); await _bekle(); await ekran("dil sorusu", a._dil_perde)
	a._dil_perde.free(); a._dil_perde = null
	a.menu_goster(true); await _bekle(); await ekran("ana menü", a.menu)
	a.ayar_goster(true); await _bekle(); await ekran("Ayarlar", a.ayar_panel)
	a.mola.kay(14, 1); a._ayar_yaz(); await _bekle(); await ekran("Ayarlar değişik", a.ayar_panel)
	a.ayar_kapat_iste(); await _bekle(); await ekran("Ayarlar sorusu", a._ayar_soru)
	a.mola.sil_sor(); await _bekle(); await ekran("silme sorusu (beklerken)", a._sil_perde, "silme sorusu")
	await create_timer(.8).timeout; await _bekle(); await ekran("silme sorusu", a._sil_perde)
	a.mola.sil_sonuc = "Your data on this device was deleted" if Dil.en else "Cihazdaki verilerin silindi"
	a.sil_ekrani(); await _bekle(); await ekran("silme sonucu", a._sil_perde); a.mola.sil_kapat()
	a._ayar_geri_al(); a.ayar_goster(false)
	a.yardim_goster(true); await _bekle(); await ekran("Nasıl oynanır", a.yardim_panel)
	a.yardim_goster(false)
	a._cikis_sor(); await _bekle(); await ekran("çıkış sorusu", a._cikis_kutu); a._cikis_kutu.hide()
	a.duzen_ac(); await _bekle(); await ekran("Düzenleme modu", a.duzen_ekran)
	a.duzen_ekran._uyari.text = "Test 2"; await _bekle(); await ekran("Düzenleme uyarısı", a.duzen_ekran._uyari)
	a.duzen_ekran._web = true; a.duzen_ac(); await _bekle(); await ekran("Düzenleme modu (web girdileri)", a.duzen_ekran._govde)   # telefonda alanlar düğmedir
	a.duzen_ekran._web = false
	a.duzen_ekran.visible = false
	# lig: kariyer yok, kariyerler, seçimler
	a.lig_goster(true); await _bekle(); await ekran("lig kurulum", _lig_ic())
	for k in ["kupa", "yol"]:
		L.kip = k; a.lig_ekran.yenile(); await _bekle(); await ekran(k + " kurulum", _lig_ic())
	L.kip = "lig"
	# sezon ortası
	seed(7); L.yeni_sezon(0, 0)
	for i in 12:
		L._karne_yaz(L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return {"n": x[2], "not_": 5.2 + float(posmod(hash(x[2] + str(i)), 34)) / 10.0, "a": posmod(hash(str(i) + x[2]), 7) / 6}))
		L.haftayi_simule()
	var I: Array = L.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return str(x[2]))
	if not L.d.has("sak"): L.d.sak = {}
	L.d.sak[I[3]] = [2, 2]; L._teklif_uret(true); L.mesaj = "Test 1"
	L.son_rapor = "x"
	a.lig_goster(true); await _bekle(); await _lig_gez("lig")
	a.lig_goster(true, true); await _bekle(); await ekran("kariyerler", _lig_ic()); L.secim = false
	# sezon sonu
	var n := 0
	while not L.bitti() and n < 60: L.haftayi_simule(); n += 1
	a.lig_goster(true); await _bekle(); await _lig_gez("sezon sonu")
	# görevden alınma
	L.gorunum = "tablo"; L.sonraki_sezon(); L._is_kovul("hafta"); a.lig_goster(true); await _bekle(); await ekran("görevden alındı", _lig_ic())
	L.sil(); L.yeni_sezon(0, 0)
	# kupa ve 1923 Yolu
	L.kip = "kupa"; L.kupa_basla("mil", L.kupa_katilim("mil")[0])
	for i in 7:
		L.kupa_sim_mac(); a.lig_goster(true); await _bekle(); await ekran("kupa %d" % (i + 1), _lig_ic(), "kupa")
		if L.kupa_benim_mac() == null: break
	L.kip = "yol"; L.yol_basla(L.yol_adaylar()[0]); L.yol.i = 37
	for i in 2: L.yol_simule() if L.has_method("yol_simule") else null
	a.lig_goster(true); await _bekle(); await ekran("1923 Yolu", _lig_ic())
	L.kip = "lig"; L.mesaj = ""
	# her kulübün renkleri: rozet ve maç kartı
	await _kulupler()
	# maç
	for i in 3: L.haftayi_simule()
	a.lig_goster(true); a.lig_mac_basla(); await _bekle()
	a._seremoni_bitir(); a._anl.beklenen = 0.0 if a._anl else 0.0
	_mac_oyna(func(): return a.M.clock > 25.0)
	a._ctab_t = 0.0; a._canli_t = 0.0; a._yorum.text = "Test 3"; a._yorum.visible = true
	await _bekle(4); a.afis.visible = false; a._afis_t = 0.0; await _bekle(2)
	_h(a.M != null and not a.M.demo and not a.menu_acik, "maç başlamadı")
	await ekran("maç tabelası", a._tp); await ekran("maç puan durumu", a._canli); await ekran("maç skor şeridi", a.canli_serit)
	_h(a._tp.is_visible_in_tree() and a._canli.is_visible_in_tree() and a.canli_serit.is_visible_in_tree(), "maçta tabela / puan durumu / skor şeridi görünmüyor")
	# maç arkada sürer: ölçüm sırasında çıkan tek satırlık "KORNER / TAÇ / AUT" iki satırlı duyurunun yerine geçebilir (yüklü makinede 8 koşuda 1).
	# Ölçerken maç durur; duyurunun altında kalan skor şeridini çeken adım elle çağrılır
	a.set_process(false); a.afis_goster("GOL", "Test 4", 30.0); await _bekle(6); a._ctab_guncelle(0.0)
	_h(a.afis.visible and a.afis_ust.text == "GOL" and a.afis_alt.text == "Test 4", "ölçülen duyuru denemenin koyduğu değil: " + a.afis_ust.text)
	await ekran("maç duyurusu", a.afis); a.set_process(true)
	a._tekrar_kutu.visible = true; await ekran("maç tekrar", a._tekrar_kutu); a._tekrar_kutu.visible = false
	a.afis.visible = false; a.dok.visible = true; a.bilgi.visible = true; await _bekle(2); await ekran("maç klavye", a.bilgi); a.bilgi.visible = false
	a.kam_mod = 7; await _bekle(6); await ekran("maç 2B saha", a._tp); a.kam_mod = 0
	a.menu_goster(true); await _bekle(6); _h(a.mola_panel.is_visible_in_tree(), "mola açılmadı")
	await ekran("mola", a.mola_panel)
	a.mola_bilgi("Değişiklik şu an yapılamıyor"); a.menu_goster(false)
	_h(_mac_oyna(func(): return a.M.half == 2), "devre arası gelmedi")
	a._devre_bitir(); a.menu_goster(true); await _bekle(6); _h(a.devre_karnesi_acik(), "devre karnesi açılmadı"); await ekran("devre arası", a.mola_panel); a.menu_goster(false)
	a.M.T[0].human = false
	_h(_mac_oyna(func(): return a.M.state == "over", 60 * 60 * 15), "maç bitmedi")
	a._lig_bitir(); await _bekle(6); _h(a.yardim_panel.is_visible_in_tree() and a._son_tablo.visible, "maç sonu raporu açılmadı")
	await ekran("maç sonu", a.yardim_panel)
	a.yardim_goster(false); await _bekle(); await ekran("maç sonrası lig", _lig_ic())
	L.sil(); a.queue_free(); await _bekle(4)
	tur_bitti = true

func _kulupler() -> void:
	var L = a.lig; var E = a.lig_ekran; var n := 0
	for lg in L.veri.ligler:
		for t in lg.takimlar:
			var k: Control = E._takim_kutu(t); a.ui.add_child(k); k.position = Vector2(20, 20)
			if t == lg.takimlar[0]: await process_frame
			k.reset_size()
			var yz: Label = k.get_child(0)
			var o := _oran(yz.get_theme_color("font_color"), (k.get_theme_stylebox("panel") as StyleBoxFlat).bg_color)
			toplam += 1; n += 1
			if o < 4.495: _yaz("kulüp renkleri", str(t.ad), "", yz.get_theme_color("font_color"), (k.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, o, 4.5, "kulüp kutusu", 18 * olcek)
			k.free()
	_h(n > 500, "kulüp renkleri ölçülemedi (%d kulüp)" % n)

func _initialize() -> void:
	ayrinti = OS.get_cmdline_user_args().has("--ayrinti")
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--kare="): kare = x.trim_prefix("--kare=")
	if kare != "" and DisplayServer.get_name() == "headless": print("kare için ekranlı çalıştır (xvfb-run)"); kare = ""
	for s in 6: await process_frame   # ilk karelerde başsız pencere kendi boyunu yazar
	boz = OS.get_cmdline_user_args().has("--boz")
	var yb := ""; var yd := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--boy="): yb = x.trim_prefix("--boy=")
		if x.begins_with("--dil="): yd = x.trim_prefix("--dil=")
	var tur := 0
	for b: Vector2i in BOYLAR:
		for dil in ["tr", "en"]:
			if (yb != "" and yb != "%dx%d" % [b.x, b.y]) or (yd != "" and yd != dil): continue
			tur += 1
			boy_ad = "%dx%d %s" % [b.x, b.y, dil]; root.size = b; await _bekle(2)
			var once := toplam; var h0 := hata
			tur_bitti = false
			await _tur(dil)
			_h(tur_bitti, "tur yarıda kaldı (betik hatası)")
			_h(root.size == b, "ekran boyu tutmadı: %s" % root.size)
			_h(Dil.en == (dil == "en"), "dil tutmadı")
			print("== %s  (tek görünüm; açık/koyu tema seçimi yok)  %d yazı ölçüldü, %d bulgu, ölçek %.2f" % [boy_ad, toplam - once, hata - h0, olcek])
	_h(tur > 0, "hiçbir tur koşmadı")
	if boz: print("boş ekran denemesi: %d ekran yakalandı" % yakalanan)
	print("sahne / resim üstünde, gözle bakılacak: %d" % sahnede.size())
	for s in sahnede: print("  ~ ", s)
	if ayrinti:
		print("  en az: ", en_dusuk)
		for s in ortuk: print("  örtülü ", s, "  ", ortuk[s].replace("\n", " "))
	print("okunurluk_dene ölçülen=%d örtülü=%d tekil=%d hata=%d" % [toplam, ortulu, gorulen.size(), hata])
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
