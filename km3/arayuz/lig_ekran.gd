# Kaptan Mecit 3 — lig ekranı (düz ekran): menajer oyunlarının klasik koyu "panel + tablo" düzeni.
# Üstte kulüp renginde başlık şeridi; solda puan durumu (O G B M A Y Av P, form), sağda sonraki maç, haftanın sonuçları ve eylemler.
# Satırlar / eylemler Lig'den gelir (VR paneli de aynılarını kullanır).
extends PanelContainer
class_name LigEkran

const ZEMIN := Color("#1c2026")
const PANEL := Color("#262b33")
const SERIT := Color("#343c48")
const SATIR_A := Color("#2b3139")
const SATIR_B := Color("#252a31")
const BIZ_RENK := Color("#2f5d8c")
const YAZI := Color("#e6ebf0")
const SOLUK := Color("#93a3b5")
const ALTIN := Color("#f3d35a")
const YESIL := Color("#3ec46d")
const KIRMIZI := Color("#d9534f")
const SUTUNLAR := ["O", "G", "B", "M", "A", "Y", "Av", "P"]

var lig: Lig
var satir := 0
var dugmeler: Array = []
var _govde: Control
var dikey := false   # dik telefon: tablo üstte, sağ panel altta, kaydırılır
var ust := 0.0
signal eylem(ad: String)

func _init(l: Lig) -> void:
	lig = l
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", _kutu(ZEMIN, 0, 0))
	visible = false

func yenile() -> void:
	if _govde: _govde.queue_free()
	dugmeler.clear()
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 0)
	_govde = mv; add_child(mv)
	if ust > 0:
		var bos := ColorRect.new(); bos.color = SERIT; bos.custom_minimum_size = Vector2(0, ust); mv.add_child(bos)
	mv.add_child(_baslik())
	var ic := MarginContainer.new(); ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]: ic.add_theme_constant_override("margin_" + k, 14)
	var hb := BoxContainer.new(); hb.vertical = dikey; hb.add_theme_constant_override("separation", 14)
	# küçük ekranda (telefon) tablo ekrana sığmaz: gövde her zaman parmakla kaydırılır
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(sc); sc.add_child(ic); ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_child(hb)
	var sol: Control = _kupa_panel() if lig.kip == "kupa" else _tablo_panel()
	if lig.kip == "kupa": pass
	elif lig.var_mi() and lig.gorunum == "fikstur": sol = _fikstur_panel()
	elif lig.var_mi() and lig.gorunum == "goller": sol = _goller_panel()
	elif lig.var_mi() and lig.gorunum == "kadro": sol = _kadro_panel()
	elif lig.var_mi() and lig.gorunum == "tarih": sol = _tarih_panel()
	elif lig.var_mi() and lig.gorunum == "odul": sol = _odul_panel()
	elif lig.var_mi() and lig.gorunum == "ist": sol = _ist_panel()
	elif lig.var_mi() and lig.gorunum == "rakip": sol = _ist_panel(true)
	elif lig.var_mi() and lig.gorunum == "kulup": sol = _ist_panel(false, false, true)
	elif lig.var_mi() and lig.gorunum == "seyir": sol = _ist_panel(false, true)
	elif lig.var_mi() and lig.gorunum == "haber": sol = _ist_panel(false, false, false, true)
	elif lig.var_mi() and lig.gorunum == "altyapi": sol = _ist_panel(false, false, false, false, true)
	elif lig.var_mi() and lig.gorunum == "transfer": sol = _ist_panel(false, false, false, false, false, true)
	elif lig.var_mi() and lig.gorunum == "kurul": sol = _ist_panel(false, false, false, false, false, false, true)
	elif lig.var_mi() and lig.gorunum == "arsiv": sol = _ist_panel(false, false, false, false, false, false, false, true)   # 0.21.0
	elif lig.var_mi() and lig.gorunum == "kamp": sol = _ist_panel(false, false, false, false, false, false, false, false, true)   # 0.24.0
	elif lig.var_mi() and lig.gorunum == "sozlesme": sol = _ist_panel(false, false, false, false, false, false, false, false, false, "sozlesme")   # 0.30.0
	elif lig.var_mi() and lig.gorunum == "gelisim": sol = _ist_panel(false, false, false, false, false, false, false, false, false, "gelisim")   # 0.31.0
	elif lig.var_mi() and lig.gorunum in ["ara", "milli"]: sol = _ist_panel(false, false, false, false, false, false, false, false, false, lig.gorunum)   # G65
	if dikey:
		hb.add_child(_sag_panel()); hb.add_child(sol)
	else:
		hb.add_child(sol); hb.add_child(_sag_panel())
	satir = mini(satir, lig.satirlar().size() - 1)
	ciz()

# seçili satırı ve mesajı tazele (her tuşta yeniden kurmadan)
func ciz() -> void:
	var S := lig.satirlar()
	for i in dugmeler.size():
		var b: Button = dugmeler[i]
		var sec := i == satir
		b.text = lig.satir_metni(i, sec)
		if S[i] in ["Lig", "Takımın", "Kupa"]: b.text = b.text.trim_prefix("‹  ").trim_suffix("  ›")   # okları yandaki düğmeler gösterir
		var ana_eylem: bool = S[i] in ["MAÇA ÇIK", "SEZONA BAŞLA", "YENİ SEZON", "TAM SÜRÜM", "KUPAYA BAŞLA"]
		if ((S[i] == "Kadro" and lig.gorunum == "kadro") or (S[i] == "Fikstür" and lig.gorunum == "fikstur") or (S[i] == "Gol krallığı" and lig.gorunum == "goller") or (S[i] == "Tarihçe" and lig.gorunum == "tarih") or (S[i] == "Ödüller" and lig.gorunum == "odul") or (S[i] == "İstatistik" and lig.gorunum == "ist") or (S[i] == "Rakip raporu" and lig.gorunum == "rakip") or (S[i] == "Kulüp raporu" and lig.gorunum == "kulup") or (S[i] == "Sezon seyri" and lig.gorunum == "seyir") or (S[i] == "Haberler" and lig.gorunum == "haber") or (S[i] == "Altyapı" and lig.gorunum == "altyapi") or (S[i] == "Transfer" and lig.gorunum == "transfer") or (S[i] == "Kurul" and lig.gorunum == "kurul") or (S[i] == "Arşiv" and lig.gorunum == "arsiv") or (S[i] == "Kamp" and lig.gorunum == "kamp") or (S[i] == "Sözleşmeler" and lig.gorunum == "sozlesme") or (S[i] == "Gelişim" and lig.gorunum == "gelisim")) and not sec:   # açık görünüm sekmesi
			b.add_theme_stylebox_override("normal", _kutu(Color("#3d4a5c"), 6, 7)); b.add_theme_color_override("font_color", ALTIN); continue
		var c := ALTIN if sec else (Color("#e5722f") if ana_eylem else SERIT)
		b.add_theme_stylebox_override("normal", _kutu(c, 6, 7))
		b.add_theme_color_override("font_color", Color("#1d2b2c") if sec else (Color.WHITE if ana_eylem else YAZI))
	if _mesaj: _mesaj.text = lig.mesaj if lig.mesaj != "" else lig.kilit_metni() if lig.tam_kilit() else ("Kulübüne listeden dokun ya da ‹ › ile seç" if not lig.var_mi() else "Oklar: satır ve değer  ·  Enter: seç  ·  Esc: ana menü")

var _mesaj: Label

func _baslik() -> Control:
	if lig.kip == "kupa": return _kupa_baslik()
	var var_mi := lig.var_mi()
	var t: Dictionary = lig.takim(lig.biz()) if var_mi else lig.veri.ligler[lig.kur_lig].takimlar[lig.kur_takim]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _kutu(Color(t.c1), 0, 12))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16); p.add_child(hb)
	var yazi_renk := Color(t.c2) if Mac.renk_farki(t.c1, t.c2) > 128 else Color.WHITE
	var ad := _etiket(t.ad, 26, yazi_renk); hb.add_child(ad)
	var lg := lig.lig_veri()
	var alt: String = "LİG  ·  " + lg.ad + " · " + lg.ulke
	if var_mi:
		alt += "  ·  " + lig.sezon_adi() + " sezonu  ·  " + ("Sezon bitti" if lig.bitti() else "Hafta %d / %d" % [int(lig.d.hafta) + 1, lig.hafta_sayisi()])
	else:
		alt += "  ·  Yeni sezon: kulübünü seç"
	var al := _etiket(alt, 17, yazi_renk); al.size_flags_horizontal = Control.SIZE_EXPAND_FILL; al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if dikey: al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; al.custom_minimum_size.x = 120
	hb.add_child(al)
	if var_mi:
		var sr := _etiket("%d." % lig.sira_biz(), 26, yazi_renk); hb.add_child(sr)
	return p

func _tablo_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	v.add_child(_serit("PUAN DURUMU" if lig.var_mi() else "KULÜPLER  ·  güç sırasıyla"))
	if lig.var_mi():
		v.add_child(_tablo_satir(["#", "Takım"] + SUTUNLAR.map(Dil.sutun) + ["Form"], -1, true, false, ""))
		var R := lig.tablo_satirlari()
		for r in R:
			var vals: Array = [str(r[0]), r[2]]
			for k in range(3, 11): vals.append(("+" if k == 9 and int(r[k]) > 0 else "") + str(r[k]))
			vals.append("")     # form sütunu
			v.add_child(_tablo_satir(vals, int(r[0]), false, r[11], r[12], R.size()))
	else:
		v.add_child(_tablo_satir(["#", "Takım", "", "", "", "", "", "", "", "Güç", ""], -1, true, false, ""))
		var L: Array = lig.veri.ligler[lig.kur_lig].takimlar.duplicate()
		var biz: Dictionary = L[lig.kur_takim]
		L.sort_custom(func(a, b): return int(a.str) > int(b.str))
		var tum: Array = lig.veri.ligler[lig.kur_lig].takimlar
		for k in L.size():
			var sat := _tablo_satir([str(k + 1), L[k].ad, "", "", "", "", "", "", "", str(int(L[k].str)), ""], 0, false, L[k] == biz, "")
			var ti: int = tum.find(L[k])
			sat.mouse_filter = Control.MOUSE_FILTER_PASS
			var bas := {"p": Vector2(-999, -999)}
			sat.gui_input.connect(func(e):
				# kaydırırken yanlışlıkla seçilmesin: basılan yerde bırakılırsa seç
				if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
					if e.pressed: bas.p = e.global_position
					elif e.global_position.distance_to(bas.p) < 14:
						lig.kur_takim = ti; lig.mesaj = ""; yenile())
			v.add_child(sat)
	return p

# kulübün sezon fikstürü: menajer oyunlarındaki gibi iki devre yan yana (dik ekranda alt alta).
# Satır: hafta · İ/D · rakip (sırası) · skor · sonuç; sıradaki maç vurgulu, oynanan maçlar G/B/M renginde.
func _fikstur_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var F := lig.fikstur_biz()
	var G := 0; var B := 0; var M := 0
	for x in F:
		match Lig.sonuc_harf(x):
			"G": G += 1
			"B": B += 1
			"M": M += 1
	v.add_child(_serit("FİKSTÜR  ·  %s  ·  %d%s %d%s %d%s" % [lig.takim(lig.biz()).ad, G, Dil.harf("G"), B, Dil.harf("B"), M, Dil.harf("M")]))
	var sira := {}
	for r in lig.tablo_satirlari(): sira[r[1]] = int(r[0])
	var iki := BoxContainer.new(); iki.vertical = dikey; iki.add_theme_constant_override("separation", 0 if dikey else 10)
	v.add_child(iki)
	var yari := (F.size() + 1) / 2
	var simdi := int(lig.d.hafta) + 1
	for dv in 2:
		var dvv := VBoxContainer.new(); dvv.add_theme_constant_override("separation", 0); dvv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iki.add_child(dvv)
		dvv.add_child(_fik_satir(["%d. DEVRE" % (dv + 1), "", "", "", ""], 0, true, false, ""))
		for k in range(dv * yari, mini((dv + 1) * yari, F.size())):
			var x: Array = F[k]
			var rk: Dictionary = lig.takim(int(x[2]))
			var rad: String = rk.ad + "  (%d.)" % int(sira.get(rk.kisa, 0))
			if lig.derbi_mi(lig.biz(), int(x[2])): rad += "  ⚔ DERBİ"
			var skor := "%d - %d" % [int(x[3]), int(x[4])] if int(x[3]) >= 0 else ("–" if int(x[0]) != simdi else "SIRADA")
			dvv.add_child(_fik_satir([str(x[0]), Dil.yer("İ" if x[1] else "D"), rad, skor, Dil.harf(Lig.sonuc_harf(x))], k, false, int(x[0]) == simdi and not lig.bitti(), Lig.sonuc_harf(x)))
	return p

# gol krallığı: ligin en golcü 20 oyuncusu (kendi oyuncuların vurgulu), menajer oyunlarının istatistik listesi gibi
func _goller_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var K := lig.gol_krallari(20)
	v.add_child(_serit("GOL KRALLIĞI  ·  %s  ·  %s sezonu" % [lig.lig_veri().ad, lig.sezon_adi()]))
	v.add_child(_gol_satir(["#", "Oyuncu", "Kulüp", "Gol"], 0, true, false))
	if K.is_empty():
		v.add_child(_ic(_etiket("Henüz gol yok. İlk hafta oynanınca liste dolar.", 15, SOLUK)))
	var k := 0
	for r in K:
		v.add_child(_gol_satir([str(r[0]), r[1], r[3], str(r[4])], k, false, r[5])); k += 1
	return p

# kadro: menajer oyunlarının kadro ekranı — no · mevki · oyuncu · yetenek (çubuk) · lig golü; ilk 11 üstte, yedekler altta
func _kadro_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var biz: Dictionary = lig.takim(lig.biz())
	v.add_child(_serit("KADRO  ·  %s  ·  %s" % [biz.ad, lig.kadro_ozet()]))
	var eni: Array = lig.karne_en_iyi()
	if not eni.is_empty():
		var es := _etiket(("In form: %s  ·  %.1f avg (%d apps)" if Dil.en else "Form oyuncusu: %s  ·  %.1f ort. (%d maç)") % [eni[0], eni[1], eni[2]], 13, SOLUK)
		es.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED     # oyuncu adı çevrilmez
		es.custom_minimum_size = Vector2(0, 22); v.add_child(_ic(es))
	var km := lig.kaptan_metni()
	if km != "":
		var ks := _etiket(km, 13, ALTIN)
		ks.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED     # oyuncu adı çevrilmez; metin dile göre Lig'de kurulur
		ks.custom_minimum_size = Vector2(0, 22); ks.clip_text = true; ks.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(_ic(ks))
	# disiplin (0.12.0): cezalılar kırmızı, kart sınırındakiler soluk
	var dm := lig.disiplin_metni()
	dm = [dm[0], lig.sakatlik_metni(), dm[1]]     # sakatlar (0.13.0) cezalıların altında, kırmızı
	for j in 3:
		if dm[j] == "": continue
		var ds := _etiket(dm[j], 13, KIRMIZI if j < 2 else SOLUK)
		ds.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED     # oyuncu adı çevrilmez; metin dile göre Lig'de kurulur
		ds.custom_minimum_size = Vector2(0, 22); ds.clip_text = true; ds.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(_ic(ds))
	v.add_child(_kadro_satir(["No", "Mevki", "Oyuncu", "Yetenek", "Apps" if Dil.en else "Maç", "Gol", "Ast" if Dil.en else "As", "Rtg" if Dil.en else "Not"], 0, true, 0))
	var k := 0; var yedek_yazildi := false
	for x in lig.kadro_satirlari():
		if not x[5] and not yedek_yazildi:
			yedek_yazildi = true
			var ys := _etiket("YEDEKLER", 13, SOLUK); ys.custom_minimum_size = Vector2(0, 22)
			v.add_child(_ic(ys))
		var ort: float = x[8]
		v.add_child(_kadro_satir([str(x[0]), Lig.mevki_adi(x[1]), x[2] + lig.kaptan_isareti(x[2]), str(x[3]), str(x[6]), str(x[4]), str(x[7]), ("%.1f" % ort) if x[6] > 0 else "–"], k, false, int(x[3]))); k += 1
	return p

func _kadro_satir(vals: Array, k: int, baslik: bool, yet: int) -> Control:
	var p := PanelContainer.new()
	var c := SERIT if baslik else (SATIR_A if k % 2 == 0 else SATIR_B)
	var st := _kutu(c, 0, 0); st.content_margin_top = 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); p.add_child(hb)
	for i in vals.size():
		var renk := ALTIN if baslik else (SOLUK if i <= 1 else YAZI)
		if not baslik and (i == 5 or i == 6) and int(vals[i]) > 0: renk = ALTIN
		if not baslik and i == 7 and vals[i] != "–":
			var nt := float(vals[i]); renk = YESIL if nt >= 7.0 else (KIRMIZI if nt < 6.0 else YAZI)
		if not baslik and i == 4 and vals[i] == "0": renk = SOLUK
		var l := _etiket(str(vals[i]), 14 if baslik else 15, renk)
		if i == 2:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if not baslik: l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # oyuncu adı çevrilmez ("D. Gol" → "D. Goals" olmasın)
			hb.add_child(l); continue
		if i == 3 and not baslik:
			# yetenek: menajer oyunlarındaki gibi çubuk + sayı (yeşil iyi, sarı orta, kırmızı zayıf)
			var kutu := HBoxContainer.new(); kutu.add_theme_constant_override("separation", 6); kutu.custom_minimum_size = Vector2(120, 0)
			var arka := Panel.new(); arka.custom_minimum_size = Vector2(80, 10); arka.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			arka.add_theme_stylebox_override("panel", _kutu(Color("#1c2026"), 3, 0))
			var dolu := Panel.new(); dolu.position = Vector2.ZERO; dolu.size = Vector2(80.0 * clampf(yet / 100.0, .03, 1.0), 10)
			dolu.add_theme_stylebox_override("panel", _kutu(YESIL if yet >= 70 else (ALTIN if yet >= 50 else KIRMIZI), 3, 0))
			arka.add_child(dolu); kutu.add_child(arka)
			l.custom_minimum_size = Vector2(30, 0); kutu.add_child(l); hb.add_child(kutu); continue
		l.custom_minimum_size = Vector2([34, 54, 0, 120, 36, 36, 32, 38][i], 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if (i == 3 and baslik) else HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(l)
	return p

# tarihçe: kulübün sezon sezon karnesi (menajer oyunlarındaki kulüp geçmişi): sezon · sıra · O G B M Av P · şampiyon · gol kralı
const TARIH_GEN := [70, 48, 30, 30, 30, 30, 40, 36]
func _tarih_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var biz: Dictionary = lig.takim(lig.biz())
	v.add_child(_serit("TARİHÇE  ·  %s  ·  %s" % [biz.ad, lig.tarih_ozet()]))
	v.add_child(_tarih_satir(["Sezon", "Sıra", Dil.sutun("O"), Dil.sutun("G"), Dil.sutun("B"), Dil.sutun("M"), Dil.sutun("Av"), Dil.sutun("P"), "Şampiyon", "Gol kralı", "Maçın adamı", "Yönetim"], 0, true, false, false))
	var k := 0
	for x in lig.tarih_satirlari():
		var sam: String = "sürüyor" if x[13] else x[10]
		var vals := [x[0], "%d." % int(x[1]), str(x[3]), str(x[4]), str(x[5]), str(x[6]), ("+" if int(x[7]) > 0 else "") + str(x[7]), str(x[8]), sam, x[11], _mo_kisa(str(x[15])), ("Hedef: " + x[14]) if x[13] else x[14]]
		v.add_child(_tarih_satir(vals, k, false, x[12], x[13])); k += 1
	if lig.tarih_satirlari().size() <= 1:
		v.add_child(_ic(_etiket("Sezon bitince karnesi buraya yazılır: sıra, puan, şampiyon, gol kralı ve maçın adamı.", 15, SOLUK)))
	return p

# "Veli Tan · 7 kez" → "Veli Tan (7)": dar sütunda ad kesilmesin
static func _mo_kisa(m: String) -> String:
	if m == "": return "–"
	if m.find(" · ") < 0: return m
	return "%s (%d)" % [m.get_slice(" · ", 0), m.get_slice(" · ", 1).to_int()]

func _tarih_satir(vals: Array, k: int, baslik: bool, sampiyon: bool, suruyor: bool) -> Control:
	var p := PanelContainer.new()
	var c := SERIT if baslik else (BIZ_RENK if suruyor else (SATIR_A if k % 2 == 0 else SATIR_B))
	var st := _kutu(c, 0, 0); st.content_margin_top = 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6); p.add_child(hb)
	for i in vals.size():
		var renk := ALTIN if baslik else YAZI
		if not baslik:
			if i == 1 and sampiyon: renk = ALTIN
			elif i == 7: renk = ALTIN
			elif i == 11: renk = KIRMIZI if str(vals[i]) == "Hedefin altında" else (YESIL if str(vals[i]) in ["Hedef tuttu", "Beklentinin üstü"] else SOLUK)
			elif i >= 8: renk = ALTIN if (i == 8 and sampiyon) else SOLUK
		var l := _etiket(str(vals[i]), 14 if baslik else 15, renk)
		if i >= 8:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if i == 9 or i == 10: l.size_flags_stretch_ratio = 1.3
			elif i == 11: l.size_flags_stretch_ratio = 1.1
		else:
			l.custom_minimum_size = Vector2(TARIH_GEN[i], 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(l)
	return p

# sezon ödülleri: yılın oyuncusu yarışı (ilk 10), sezonun 11'i (4-3-3) ve yılın teknik direktörü; sezon bitince kazananlar
func _odul_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var bitti := lig.bitti()
	v.add_child(_serit("%s  ·  %s  ·  %s sezonu" % ["SEZON ÖDÜLLERİ" if bitti else "ÖDÜL YARIŞI", lig.lig_veri().ad, lig.sezon_adi()]))
	var Y := lig.yilin_oyuncusu_adaylari(10)
	if Y.is_empty():
		v.add_child(_ic(_etiket("Ödül yarışı ilk hafta oynanınca başlar: yetenek, kulübün puanı, goller ve yenilen goller sayılır.", 15, SOLUK)))
		return p
	var td := lig.yilin_td_metni()
	var tdl := _etiket(("YILIN TEKNİK DİREKTÖRÜ:  " if bitti else "TEKNİK DİREKTÖR YARIŞINDA ÖNDE:  ") + td, 15, ALTIN)
	tdl.custom_minimum_size = Vector2(0, 30); tdl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_ic(tdl))
	var mo := lig.mo_lideri_metni()
	if mo != "":
		var mol := _etiket(("SEZONUN MAÇIN ADAMI:  " if bitti else "MAÇIN ADAMI SEÇİLMEDE ÖNDE:  ") + mo, 14, YAZI)
		mol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(_ic(mol))
	v.add_child(_odul_satir(["#", "YILIN OYUNCUSU" if bitti else "YILIN OYUNCUSU YARIŞI", "Mevki", "Kulüp", "Gol", "Puan"], 0, true, false))
	var k := 0
	for x in Y:
		v.add_child(_odul_satir([("★" if (bitti and k == 0) else str(x[0])), x[1], Lig.mevki_adi(x[2]), x[4], str(x[5]), str(x[6])], k, false, x[7])); k += 1
	v.add_child(_odul_satir(["", "SEZONUN 11'İ  ·  4-3-3", "Mevki", "Kulüp", "", "Puan"], 0, true, false))
	k = 0
	for x in lig.sezonun_11i():
		v.add_child(_odul_satir(["", x[2], Lig.mevki_adi(x[1]), x[6], "", str(x[4])], k, false, x[5])); k += 1
	return p

# lig istatistikleri: ligin rekorları (en golcü, en sağlam savunma, iç saha / deplasman, form, seriler, en farklı skor) + kulübün karnesi
# rakip=true: sıradaki rakibin raporu (aynı satır biçimi)
# seyir=true: sezon seyri (üstte hafta hafta sıra grafiği, altında özet satırları)
# haber=true: haberler (FM'deki gelen kutusu; hafta hafta, en yeni üstte)
func _ist_panel(rakip := false, seyir := false, kulup := false, haber := false, altyapi := false, transfer := false, kurul := false, arsiv := false, kamp := false, g65 := "") -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var bas := "HAZIRLIK KAMPI  ·  %s  ·  %s sezonu" if kamp else "ARŞİV  ·  %s  ·  %s" if arsiv else "YÖNETİM KURULU  ·  %s  ·  %s sezonu" if kurul else "TRANSFER  ·  %s  ·  %s sezonu" if transfer else "ALTYAPI  ·  %s  ·  %s sezonu" if altyapi else "HABERLER  ·  %s  ·  %s sezonu" if haber else "KULÜP RAPORU  ·  %s  ·  %s sezonu" if kulup else "SEZON SEYRİ  ·  %s  ·  %s sezonu" if seyir else ("RAKİP RAPORU  ·  %s  ·  %s sezonu" if rakip else "İSTATİSTİKLER  ·  %s  ·  %s sezonu")
	if g65 == "ara": v.add_child(_serit(Lig._hb("ARAMA  ·  “%s”", "SEARCH  ·  “%s”") % lig.ara_q))
	elif g65 == "sozlesme": v.add_child(_serit(Lig._hb("SÖZLEŞMELER  ·  %s  ·  %s sezonu", "CONTRACTS  ·  %s  ·  %s season") % [lig.lig_veri().ad, lig.sezon_adi()]))
	elif g65 == "gelisim": v.add_child(_serit(Lig._hb("OYUNCU GELİŞİMİ  ·  %s  ·  %s sezonu", "PLAYER DEVELOPMENT  ·  %s  ·  %s season") % [lig.lig_veri().ad, lig.sezon_adi()]))
	elif g65 == "milli": v.add_child(_serit(Lig._hb("MİLLİ TAKIM  ·  %s", "NATIONAL TEAM  ·  %s") % (Dil.cevir(lig.milli_adi()) if Dil.en else lig.milli_adi())))
	else: v.add_child(_serit(bas % [lig.lig_veri().ad, lig.sezon_adi()]))
	var R := lig.gelisim_raporu() if g65 == "gelisim" else lig.sozlesme_raporu() if g65 == "sozlesme" else lig.arama_raporu() if g65 == "ara" else lig.milli_raporu() if g65 == "milli" else lig.kamp_raporu() if kamp else lig.arsiv_raporu() if arsiv else lig.kurul_raporu() if kurul else lig.transfer_raporu() if transfer else lig.altyapi_raporu() if altyapi else lig.haberler() if haber else lig.kulup_raporu() if kulup else lig.sezon_seyri() if seyir else (lig.rakip_raporu() if rakip else lig.istatistik())
	if R.is_empty():
		v.add_child(_ic(_etiket("Haberler ilk hafta oynanınca gelir." if haber else "Sezon seyri ilk hafta oynanınca başlar." if seyir else ("Sezon bitti; rakip raporu yeni sezonda." if rakip else "İstatistikler ilk hafta oynanınca dolar."), 15, SOLUK)))
		return p
	if seyir:
		var gr := SeyirGrafik.new(); gr.g = lig.seyir_grafik(); gr.custom_minimum_size = Vector2(0, 170 if dikey else 210)
		v.add_child(gr)
	var k := 0
	for x in R:
		if x[0] == "n":   # not satırı (kulüp raporu): satıra sığmayan cümle, sarılır
			var nl := _etiket(x[1], 15 if haber else 14, ALTIN if (haber and x[3]) else YAZI); nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(_ic(nl)); continue
		var b: bool = x[0] == "b"
		var q := PanelContainer.new()
		var c := SERIT if b else (BIZ_RENK if x[3] else (SATIR_A if k % 2 == 0 else SATIR_B))
		var st := _kutu(c, 0, 0); st.content_margin_top = 5 if b else 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
		q.add_theme_stylebox_override("panel", st)
		var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10); q.add_child(hb)
		var l := _etiket(x[1], 14 if b else 15, ALTIN if b else SOLUK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hb.add_child(l)
		if not b:
			var dv := _etiket(x[2], 15, YAZI)
			dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dv.size_flags_stretch_ratio = 1.1
			dv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; dv.clip_text = true; dv.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			hb.add_child(dv)
		v.add_child(q)
		k = 0 if b else k + 1
	return p

func _odul_satir(vals: Array, k: int, baslik: bool, biz: bool) -> Control:
	var p := PanelContainer.new()
	var c := SERIT if baslik else (BIZ_RENK if biz else (SATIR_A if k % 2 == 0 else SATIR_B))
	var st := _kutu(c, 0, 0); st.content_margin_top = 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); p.add_child(hb)
	for i in vals.size():
		var renk := ALTIN if (baslik or i == 5) else (SOLUK if i == 2 or i == 3 else YAZI)
		if not baslik and i == 0 and str(vals[0]) == "★": renk = ALTIN
		if not baslik and i == 4 and str(vals[i]) not in ["", "0"]: renk = ALTIN
		var l := _etiket(str(vals[i]), 14 if baslik else 15, renk)
		if i == 1 or i == 3:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if i == 1: l.size_flags_stretch_ratio = 1.4
			if i == 1 and not baslik: l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # oyuncu adı çevrilmez
		else:
			l.custom_minimum_size = Vector2([34, 0, 54, 0, 40, 50][i], 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(l)
	return p

func _gol_satir(vals: Array, k: int, baslik: bool, biz: bool) -> Control:
	var p := PanelContainer.new()
	var c := SERIT if baslik else (BIZ_RENK if biz else (SATIR_A if k % 2 == 0 else SATIR_B))
	var st := _kutu(c, 0, 0); st.content_margin_top = 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); p.add_child(hb)
	for i in vals.size():
		var renk := ALTIN if (baslik or i == 3) else (SOLUK if i == 2 else YAZI)
		if not baslik and k == 0 and i == 1: renk = ALTIN
		var l := _etiket(str(vals[i]), 14 if baslik else 15, renk)
		if i == 1 or i == 2:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if i == 1: l.size_flags_stretch_ratio = 1.3
			if i == 1 and not baslik: l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # oyuncu adı çevrilmez
		else:
			l.custom_minimum_size = Vector2(34 if i == 0 else 48, 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(l)
	return p

func _fik_satir(vals: Array, k: int, baslik: bool, vurgu: bool, harf: String) -> Control:
	var p := PanelContainer.new()
	var c := SERIT if baslik else (BIZ_RENK if vurgu else (SATIR_A if k % 2 == 0 else SATIR_B))
	var st := _kutu(c, 0, 0); st.content_margin_top = 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6); p.add_child(hb)
	var boy := 14 if baslik else 15
	var genis := [30, 22, 0, 64, 26]
	for i in vals.size():
		var renk := ALTIN if baslik else (SOLUK if i == 1 else YAZI)
		if i == 3 and not baslik: renk = ALTIN if vurgu else (YAZI if harf != "" else SOLUK)
		if i == 4 and harf != "": renk = YESIL if harf == "G" else (Color("#d9b34f") if harf == "B" else KIRMIZI)
		var l := _etiket(str(vals[i]), boy, renk)
		if i == 2 or (baslik and i == 0):
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			l.custom_minimum_size = Vector2(genis[i], 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if baslik and i == 0: l.custom_minimum_size.x = 0
		hb.add_child(l)
	return p

func _tablo_satir(vals: Array, sira: int, baslik: bool, biz: bool, form: String, n := 0, gec := false) -> Control:
	var p := PanelContainer.new()
	var c := SERIT if baslik else (BIZ_RENK if biz else (SATIR_A if sira % 2 == 1 else SATIR_B))
	var st := _kutu(c, 0, 0); st.content_margin_top = 2; st.content_margin_bottom = 2; st.content_margin_left = 0; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 0); p.add_child(hb)
	# sıra şeridi: şampiyonluk altın, ilk dört yeşil (2. ligde ilk üç: çıkış), son üç kırmızı (2. ligde yok)
	var cizgi := ColorRect.new(); cizgi.custom_minimum_size = Vector2(5, 0)
	cizgi.color = Color(0, 0, 0, 0)
	if not baslik and n > 0:
		var alt := lig.kip == "lig" and lig.var_mi() and lig.alt_mi()   # G40: 2. ligde ilk üç çıkar, düşme yok
		if sira == 1: cizgi.color = ALTIN
		elif sira <= (Lig.KUME_N if alt else 4): cizgi.color = YESIL
		elif sira > n - 3 and not alt: cizgi.color = KIRMIZI
	if gec: cizgi.color = YESIL     # Milletler Kupası: gruptan çıkan
	hb.add_child(cizgi)
	var boy := 14 if baslik else 15
	var renk := SOLUK if baslik else YAZI
	for k in vals.size():
		if dikey and k == vals.size() - 1 and vals.size() > 10: continue   # dik ekranda form sütunu yok
		var l := _etiket(str(vals[k]), boy, renk)
		if k == 1:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			l.custom_minimum_size = Vector2((28 if dikey else 40) if k == 0 else (96 if k == vals.size() - 1 else (30 if dikey else 44)), 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if k == vals.size() - 1 and not baslik and form != "":
			var rt := RichTextLabel.new(); rt.bbcode_enabled = true; rt.fit_content = true; rt.scroll_active = false
			rt.custom_minimum_size = Vector2(96, 0); rt.add_theme_font_size_override("normal_font_size", 14)
			var s := "[center]"
			for h in form: s += "[color=%s]%s[/color] " % [("#3ec46d" if h == "G" else ("#d9b34f" if h == "B" else "#d9534f")), Dil.harf(h)]
			rt.text = s + "[/center]"
			hb.add_child(rt); continue
		if k == 9 and not baslik: l.add_theme_color_override("font_color", ALTIN if biz else Color.WHITE)
		hb.add_child(l)
	return p

func _sag_panel() -> Control:
	var v := VBoxContainer.new(); v.custom_minimum_size = Vector2(400, 0); v.add_theme_constant_override("separation", 8)
	# eylem düğmeleri en üstte: küçük ekranda kaydırmadan görünsün
	var S := lig.satirlar()
	for i in S.size():
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(0, 40); b.clip_text = true
		b.add_theme_stylebox_override("hover", _kutu(Color("#4a5566"), 6, 7)); b.add_theme_stylebox_override("pressed", _kutu(ALTIN, 6, 7))
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.pressed.connect(func(): satir = i; eylem.emit("bas"))
		if S[i] in ["Lig", "Takımın", "Kupa"]:
			# seçici satır: iki yanda ‹ › düğmesi, ortaya basınca ileri
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6)
			for yon in [-1, 1]:
				var k := Button.new(); k.text = "‹" if yon < 0 else "›"; k.add_theme_font_size_override("font_size", 24)
				k.custom_minimum_size = Vector2(52, 40); k.add_theme_stylebox_override("normal", _kutu(SERIT, 6, 7))
				k.add_theme_stylebox_override("hover", _kutu(Color("#4a5566"), 6, 7)); k.add_theme_stylebox_override("pressed", _kutu(ALTIN, 6, 7))
				k.pressed.connect(func(): satir = i; eylem.emit("geri" if yon < 0 else "ileri"))
				if yon < 0: hb.add_child(k); hb.add_child(b)
				else: hb.add_child(k)
			v.add_child(hb)
		else:
			v.add_child(b)
		dugmeler.append(b)
	_mesaj = _etiket("", 14, SOLUK); _mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_mesaj)
	if lig.kip == "kupa":
		var kp := PanelContainer.new(); kp.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
		var kv := VBoxContainer.new(); kp.add_child(kv)
		kv.add_child(_serit("KUPA"))
		var kl := _etiket(lig.kupa_ozet(), 16, ALTIN if lig.kupa_kazandi() else YAZI); kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; kv.add_child(_ic(kl))
		v.add_child(kp)
	elif lig.var_mi():
		var mp := PanelContainer.new(); mp.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
		var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 6); mp.add_child(mv)
		if lig.bitti():
			mv.add_child(_serit("SEZON SONU"))
			var s: Dictionary = lig.takim(int(lig.d.sampiyon))
			var l := _etiket("ŞAMPİYON:  " + s.ad, 20, ALTIN); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mv.add_child(_ic(l))
			mv.add_child(_ic(_etiket("Senin takımın %d. bitirdi." % lig.sira_biz(), 16, YAZI)))
			var hs := Lig.hedef_sonuc(lig.sira_biz(), lig.hedef_sira())
			var yl := _etiket("Yönetim: " + hs + "  (hedef: " + lig.hedef_adi() + ")", 16, KIRMIZI if hs == "Hedefin altında" else YESIL)
			yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mv.add_child(_ic(yl))
			if lig.gol_krali_metni() != "":
				var gk := _etiket("Gol kralı:  " + lig.gol_krali_metni(), 16, ALTIN); gk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mv.add_child(_ic(gk))
		else:
			mv.add_child(_serit("SONRAKİ MAÇ  ·  HAFTA %d" % (int(lig.d.hafta) + 1)))
			var mc := lig.sonraki_mac()
			var e: Dictionary = lig.takim(int(mc[0])); var dp: Dictionary = lig.takim(int(mc[1]))
			var l := _etiket(e.ad + "\n– " + dp.ad, 19, Color.WHITE); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mv.add_child(_ic(l))
			var ic_dis := "İç saha" if int(mc[0]) == lig.biz() else "Deplasman"
			var rk: int = int(mc[1]) if int(mc[0]) == lig.biz() else int(mc[0])
			var rs := 0
			for r in lig.tablo_satirlari():
				if r[1] == lig.takim(rk).kisa: rs = r[0]
			mv.add_child(_ic(_etiket("%s  ·  rakip %d. sırada, güç %d%s" % [ic_dis, rs, int(lig.takim(rk).str), "  ·  ⚔ DERBİ" if lig.derbi_mi(lig.biz(), rk) else ""], 15, ALTIN if lig.derbi_mi(lig.biz(), rk) else SOLUK)))
		v.add_child(mp)
		if not lig.bitti(): v.add_child(_yonetim_panel())
		if not lig.son_hafta.is_empty():
			var sp := PanelContainer.new(); sp.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
			var sv := VBoxContainer.new(); sv.add_theme_constant_override("separation", 0); sp.add_child(sv)
			sv.add_child(_serit("HAFTA %d SONUÇLARI" % int(lig.d.hafta)))
			var k := 0
			for mc in lig.son_hafta:
				var biz: bool = int(mc[0]) == lig.biz() or int(mc[1]) == lig.biz()
				var r := PanelContainer.new(); var st := _kutu(BIZ_RENK if biz else (SATIR_A if k % 2 == 0 else SATIR_B), 0, 0)
				st.content_margin_top = 1; st.content_margin_bottom = 1; st.content_margin_left = 10; st.content_margin_right = 10
				r.add_theme_stylebox_override("panel", st)
				var hb := HBoxContainer.new(); r.add_child(hb)
				var a := _etiket(lig.takim(int(mc[0])).kisa, 14, YAZI); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				var s := _etiket("%d - %d" % [int(mc[2]), int(mc[3])], 14, ALTIN); s.custom_minimum_size = Vector2(70, 0); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				var b := _etiket(lig.takim(int(mc[1])).kisa, 14, YAZI); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(a); hb.add_child(s); hb.add_child(b)
				sv.add_child(r); k += 1
			v.add_child(sp)
	else:
		var ip := PanelContainer.new(); ip.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
		var iv := VBoxContainer.new(); ip.add_child(iv)
		iv.add_child(_serit("YENİ SEZON"))
		var l := _etiket("Ligini ve kulübünü seç. Her hafta kendi maçını oynarsın; ligin diğer maçları aynı anda sonuçlanır. Sezon sonunda en çok puanı toplayan şampiyon olur.", 15, YAZI)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; iv.add_child(_ic(l))
		var l2 := _etiket("Maç sırası ligin bu sezonki gerçek fikstürüdür.", 15, ALTIN)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; iv.add_child(_ic(l2))
		v.add_child(ip)
	return v

# yönetim beklentisi: hedef, şu anki sıra ve güven çubuğu (FM'deki yönetim kurulu güveni)
func _yonetim_panel() -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); p.add_child(v)
	var g := lig.guven()
	v.add_child(_serit("CAMİA  ·  YÖNETİM " + Lig.guven_adi(g)))
	var sira := lig.sira_biz(); var hs := lig.hedef_sira()
	var h := _etiket("Hedef: %s  ·  şu an %d." % [lig.hedef_adi(), sira], 16, YAZI); h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_ic(h))
	var cubuk := HBoxContainer.new(); cubuk.add_theme_constant_override("separation", 8)
	var zemin := PanelContainer.new(); zemin.size_flags_horizontal = Control.SIZE_EXPAND_FILL; zemin.custom_minimum_size = Vector2(0, 12)
	zemin.add_theme_stylebox_override("panel", _kutu(SERIT, 4, 0))
	var dolu := ColorRect.new(); dolu.color = YESIL if g >= 60 else (ALTIN if g >= 40 else KIRMIZI)
	dolu.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dolu.size_flags_stretch_ratio = g
	var bos := Control.new(); bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bos.size_flags_stretch_ratio = 100 - g
	var ic := HBoxContainer.new(); ic.add_theme_constant_override("separation", 0); ic.add_child(dolu); ic.add_child(bos); zemin.add_child(ic)
	cubuk.add_child(zemin); cubuk.add_child(_etiket(Lig.yuzde(g), 15, SOLUK))
	v.add_child(_ic(cubuk))
	var not_ := "Yönetim senden " + lig.hedef_aciklama() + " bekliyor."
	if int(lig.d.hafta) * 2 >= lig.hafta_sayisi(): not_ += ("  Şu an hedefin gerisindesin." if sira > hs else "  Şu an hedefi tutturuyorsun.")
	var nl := _etiket(not_, 14, SOLUK); nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(nl))
	# camia: başkan (CBM ile aynı kişi), taraftar nabzı, başkanın sözü, haftanın manşeti
	var bk := lig.baskan()
	if bk[0] != "":
		var bl := _etiket("Başkan: %s  ·  %s" % [bk[0], bk[1]], 15, YAZI); bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(bl))
	var t := lig.taraftar()
	var tc := HBoxContainer.new(); tc.add_theme_constant_override("separation", 8)
	tc.add_child(_etiket("Taraftar", 14, SOLUK))
	var tz := PanelContainer.new(); tz.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tz.custom_minimum_size = Vector2(0, 10)
	tz.add_theme_stylebox_override("panel", _kutu(SERIT, 4, 0))
	var td := ColorRect.new(); td.color = YESIL if t >= 60 else (ALTIN if t >= 40 else KIRMIZI); td.size_flags_horizontal = Control.SIZE_EXPAND_FILL; td.size_flags_stretch_ratio = t
	var tb := Control.new(); tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tb.size_flags_stretch_ratio = 100 - t
	var ti := HBoxContainer.new(); ti.add_theme_constant_override("separation", 0); ti.add_child(td); ti.add_child(tb); tz.add_child(ti)
	tc.add_child(tz); tc.add_child(_etiket(Lig.yuzde(t), 14, SOLUK)); v.add_child(_ic(tc))
	for x in [lig.camia_sozu(), lig.manset()]:
		if x == "": continue
		var e := _etiket(x, 14, YAZI); e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(e))
	return p

func _serit(t: String) -> Control:
	var p := PanelContainer.new(); var st := _kutu(SERIT, 0, 0)
	st.content_margin_left = 12; st.content_margin_top = 6; st.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", st)
	p.add_child(_etiket(t, 14, ALTIN))
	return p

func _ic(c: Control) -> Control:
	var m := MarginContainer.new()
	for k in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 12)
	m.add_theme_constant_override("margin_bottom", 6)
	m.add_child(c); return m

func _etiket(t: String, boy: int, renk: Color) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", boy); l.add_theme_color_override("font_color", renk)
	return l

static func _kutu(c: Color, r: int, m: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_content_margin_all(m)
	return s


# ---------- kupa ----------
func _kupa_baslik() -> Control:
	var K: Dictionary = lig.kupa_tanim(lig.kupa.id) if lig.kupa_var() else (lig.kupa_tanim("mil") if lig.mk_var() else lig.KUPALAR[lig.kur_kupa])
	var t: Dictionary = lig.mk_takim() if lig.mk_var() else (lig.kupa_takim(lig.kupa.ben) if lig.kupa_var() else {})
	if t.is_empty():
		var KK: Array = lig.kupa_katilim(K.id)
		t = lig.kupa_takim(KK[posmod(lig.kur_kupa_takim, KK.size())])
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _kutu(Color(t.c1), 0, 12))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16); p.add_child(hb)
	var yazi_renk := Color(t.c2) if Mac.renk_farki(t.c1, t.c2) > 128 else Color.WHITE
	hb.add_child(_etiket(t.ad, 26, yazi_renk))
	var al := _etiket((Lig._hb("MİLLİ TAKIM  ·  %d dönemi  ·  ", "NATIONAL TEAM  ·  %d cycle  ·  ") % lig.mk_yil() if lig.mk_var() else "KUPA  ·  ") + K.ad + " · " + K.kita + ("  ·  " + lig.kupa_tur_adi(int(lig.kupa.tur)) if lig.kupa_var() and not lig.kupa.bitti and not lig.kupa.elendi else ""), 17, yazi_renk)
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL; al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(al)
	return p

func _kupa_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	if lig.mk_var():   # G47: milli takım kariyeri
		var faz := str(lig.mk.faz)
		if faz == "cagri":
			v.add_child(_serit(Lig._hb("KADRO ÇAĞRISI  ·  %s  ·  %d/%d", "CALL-UP  ·  %s  ·  %d/%d") % [str(lig.mk_takim().ad), lig.mk_kadro().size(), Lig.MK_KADRO]))
			var k := 1
			for x in lig.mk_aday_satirlari():
				v.add_child(_gol_satir(["✓" if x[1] else "", "%s  (%s)" % [x[2], x[3]], "%s · %d" % [x[4], int(x[6])], str(x[5])], k, false, x[0])); k += 1
			return p
		if not (lig.mk.get("hz", []) as Array).is_empty():
			v.add_child(_serit(Lig._hb("HAZIRLIK MAÇLARI", "FRIENDLIES")))
			var k := 1
			for h in lig.mk_hazirlik_satirlari():
				v.add_child(_gol_satir([str(k), Dil.cevir(str(lig.mk_takim().ad)) + "  –  " + Dil.cevir(str(h[0])), "", str(h[1])], k, false, false)); k += 1
		if not lig.mk_tarih_satirlari().is_empty():
			v.add_child(_serit(Lig._hb("DÖNEMLER", "CYCLES")))
			var k := 1
			for x in lig.mk_tarih_satirlari():
				v.add_child(_gol_satir([str(x[0]), Dil.cevir(str(x[1])) if Dil.en else str(x[1]), Lig._hb("güven", "trust"), Lig.yuzde(int(x[2]))], k, false, false)); k += 1
		if not lig.kupa_var(): return p
	if not lig.kupa_var():
		var K: Dictionary = lig.KUPALAR[lig.kur_kupa]
		v.add_child(_serit("KATILAN KULÜPLER  ·  " + K.ad + "  ·  %d kulüp" % int(K.n)))
		var k := 0
		var KK: Array = lig.kupa_katilim(K.id)
		for x in KK:
			var t: Dictionary = lig.kupa_takim(x)
			var biz := k == posmod(lig.kur_kupa_takim, KK.size())
			v.add_child(_gol_satir([str(k + 1), t.ad, lig.veri.ligler[lig._lig_i(str(x[0]))].ad, str(int(t.str))], k, false, biz)); k += 1
		return p
	for tur in lig.kupa_turlari():
		v.add_child(_serit(str(tur[0])))
		var k := 0
		for m in tur[1]:
			var r := PanelContainer.new(); var st := _kutu(BIZ_RENK if m[3] else (SATIR_A if k % 2 == 0 else SATIR_B), 0, 0)
			st.content_margin_top = 2; st.content_margin_bottom = 2; st.content_margin_left = 10; st.content_margin_right = 10
			r.add_theme_stylebox_override("panel", st)
			var hb := HBoxContainer.new(); r.add_child(hb)
			var a := _etiket(m[0], 15, ALTIN if m[4] == 0 else YAZI); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.clip_text = true
			var sk := _etiket(m[1], 15, Color.WHITE); sk.custom_minimum_size = Vector2(110, 0); sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var b := _etiket(m[2], 15, ALTIN if m[4] == 1 else YAZI); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_text = true; b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hb.add_child(a); hb.add_child(sk); hb.add_child(b)
			v.add_child(r); k += 1
	if not lig.grupta(): _kupa_gol_bolum(v)   # kupa gol krallığı (0.10.7): eleme turlarının altında; grup aşamasında en altta
	# Milletler Kupası: bizim grubun maçları, sonra bütün grupların puan durumu (bizim grup önce)
	if lig.kupa.has("gruplar"):
		if lig.grupta():
			v.add_child(_serit("GRUBUMUZUN MAÇLARI"))
			var k := 0
			for m in lig.grup_maclarim():
				v.add_child(_gol_satir([str(m[0]) + ".", m[1] + "   " + m[2] + "   " + m[3], "", ""], k + 1, false, m[4])); k += 1
		for G in lig.grup_satirlari():
			v.add_child(_serit(str(G[0])))
			v.add_child(_tablo_satir(["#", "Takım"] + SUTUNLAR.map(Dil.sutun), -1, true, false, ""))
			for r in G[1]:
				var vals: Array = [str(r[0]), r[1]]
				for j in range(2, 10): vals.append(("+" if j == 8 and int(r[j]) > 0 else "") + str(r[j]))
				v.add_child(_tablo_satir(vals, int(r[0]), false, r[10], "", 0, r[11]))
	if lig.grupta(): _kupa_gol_bolum(v)
	_kupa_karne_bolum(v)
	return p

# kupa karnesi (0.10.11): kupada oynadığımız maçlarda oyuncularımız — maç · gol · asist · not ortalaması
func _kupa_karne_bolum(v: VBoxContainer) -> void:
	var KK := lig.kupa_karne()
	if KK.is_empty(): return
	v.add_child(_serit("KUPA KARNEMİZ  ·  " + str(lig.kupa_takim(lig.kupa.ben).get("ad", ""))))
	v.add_child(_karne_satir(["#", "Oyuncu", "Apps" if Dil.en else "Maç", "Gol", "Ast" if Dil.en else "As", "Rtg" if Dil.en else "Not"], 0, true))
	var k := 0
	for r in KK:
		v.add_child(_karne_satir([str(k + 1), r[0], str(r[1]), str(r[2]), str(r[3]), "%.1f" % r[4]], k, false)); k += 1

func _karne_satir(vals: Array, k: int, baslik: bool) -> Control:
	var p := PanelContainer.new()
	var st := _kutu(SERIT if baslik else (SATIR_A if k % 2 == 0 else SATIR_B), 0, 0); st.content_margin_top = 3; st.content_margin_bottom = 3; st.content_margin_left = 8; st.content_margin_right = 8
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); p.add_child(hb)
	for i in vals.size():
		var renk := ALTIN if baslik else (SOLUK if i == 0 else YAZI)
		if not baslik and (i == 3 or i == 4) and int(vals[i]) > 0: renk = ALTIN
		if not baslik and i == 5:
			var nt := float(vals[i]); renk = YESIL if nt >= 7.0 else (KIRMIZI if nt < 6.0 else YAZI)
		if not baslik and k == 0 and i == 1: renk = ALTIN
		var l := _etiket(str(vals[i]), 14 if baslik else 15, renk)
		if i == 1:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if not baslik: l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # oyuncu adı çevrilmez
		else:
			l.custom_minimum_size = Vector2(34 if i == 0 else 44, 0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hb.add_child(l)
	return p

func _kupa_gol_bolum(v: VBoxContainer) -> void:
	var GK := lig.kupa_gol_krallari(10)
	if GK.is_empty(): return
	v.add_child(_serit("GOL KRALLIĞI  ·  " + str(lig.kupa_tanim(lig.kupa.id).ad)))
	v.add_child(_gol_satir(["#", "Oyuncu", "Kulüp", "Gol"], 0, true, false))
	var k := 0
	for r in GK:
		v.add_child(_gol_satir([str(r[0]), r[1], r[3], str(r[4])], k, false, r[5])); k += 1

# sezon seyri grafiği: yatayda haftalar, dikeyde sıra (1. en üstte). Mavi kalın çizgi biz, soluk çizgi lider, kesikli altın çizgi yönetimin hedefi.
class SeyirGrafik extends Control:
	var g: Dictionary = {}
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#20252c"))
		if g.is_empty(): return
		var yazi := ThemeDB.fallback_font
		var fs := 13
		var n: int = maxi(2, int(g.n)); var hw: int = maxi(2, int(g.hafta))
		var sol := 34.0; var sag := 14.0; var ust := 26.0; var alt := 22.0
		var w := size.x - sol - sag; var h := size.y - ust - alt
		var nokta := func(hafta: int, sira: int) -> Vector2:
			return Vector2(sol + w * float(hafta - 1) / float(hw - 1), ust + h * float(sira - 1) / float(n - 1))
		# yatay çizgiler ve sıra etiketleri
		var adim := maxi(1, int(ceil(n / 5.0)))
		var siralar: Array = [1]
		var k := 1 + adim
		while k <= n - maxi(2, adim / 2): siralar.append(k); k += adim   # son sıraya çok yakın etiket üst üste binmesin
		siralar.append(n)
		for s in siralar:
			var y: float = nokta.call(1, s).y
			draw_line(Vector2(sol, y), Vector2(sol + w, y), Color(1, 1, 1, .07), 1.0)
			draw_string(yazi, Vector2(4, y + 5), "%d." % s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LigEkran.SOLUK)
		# hafta etiketleri
		var ha := maxi(1, int(ceil(hw / 8.0)))
		var hk := 1
		while hk <= hw:
			var x: float = nokta.call(hk, 1).x
			draw_string(yazi, Vector2(x - 6, size.y - 6), str(hk), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LigEkran.SOLUK)
			hk += ha
		# hedef çizgisi (kesikli)
		var hs := clampi(int(g.get("hedef", 0)), 1, n)
		var hy: float = nokta.call(1, hs).y
		var xx := sol
		while xx < sol + w:
			draw_line(Vector2(xx, hy), Vector2(minf(xx + 8, sol + w), hy), Color(LigEkran.ALTIN, .55), 1.5); xx += 14
		# lider ve biz
		for kim in [["lider", Color(1, 1, 1, .35), 2.0], ["biz", Color("#5aa9f0"), 3.0]]:
			var L: Array = g.get(kim[0], [])
			if L.is_empty(): continue
			var pts := PackedVector2Array()
			for i in L.size(): pts.append(nokta.call(i + 1, int(L[i])))
			if pts.size() > 1: draw_polyline(pts, kim[1], kim[2], true)
			draw_circle(pts[pts.size() - 1], 4.5 if kim[0] == "biz" else 3.0, kim[1])
		# lejant: çizgi örneği + ad
		var lx := sol
		var ogeler: Array = [[Color("#5aa9f0"), Dil.cevir("Biz")]]
		if not (g.get("lider", []) as Array).is_empty(): ogeler.append([Color(1, 1, 1, .5), Dil.cevir("Lider") + ": " + str(g.lider_ad)])
		ogeler.append([Color(LigEkran.ALTIN, .8), Dil.cevir("Hedef")])
		for o in ogeler:
			draw_line(Vector2(lx, 11), Vector2(lx + 16, 11), o[0], 3.0)
			draw_string(yazi, Vector2(lx + 22, 16), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LigEkran.YAZI)
			lx += 22 + yazi.get_string_size(o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18
