# Kaptan Mecit 3 — lig ekranı (düz ekran). 16 Ara 2026, Emre: "menü böyle basit ve kullanışlı olmalı" (PES'in sergi
# menüsü): açılışta ortada tek sütun, büyük satırlar; her satır bir bölümü açar, ◀ / Esc bir üst seviyeye döner.
# Aydınlık krem zemin, koyu yeşil başlık (CBM renkleri):
#   üst şerit: ◀ (bölümde: menüye, menüde: ana menü) · kulüp rozeti · lig/hafta/sıra · ana eylemler (MAÇA ÇIK, simüle et…)
#   menü: Maç hazırlığı · Kadro · Transfer · Fikstür · Lig · Kulüp · Haberler · Dünya (oklarla gez, Enter aç; Q / E bölüm)
#   alt sekmeler (hap düğmeler) ve görünüme bağlı eylemler (‹ değer › seçiciler) içeriğin hemen üstünde.
# Satırlar / eylemler yine Lig'den gelir (VR paneli de aynılarını kullanır); bu dosya yalnız yerleşimi kurar.
# Kupa, milli takım ve kulüp seçimi kısa listeler: üst şerit + içerik + sağda eylem sütunu.
extends PanelContainer
class_name LigEkran

const ZEMIN := Color("#efe6d2")    # krem gövde (CBM)
const PANEL := Color("#fffaf0")
const SERIT := Color("#e9dcbf")    # bölüm başlığı bandı
const SATIR_A := Color("#fffaf0")
const SATIR_B := Color("#f5ecd9")
const BIZ_RENK := Color("#d3e9cc")
const YAZI := Color("#22302c")
const SOLUK := Color("#5f5a4d")
const ALTIN := Color("#7a4f00")    # vurgu yazısı: bütün krem zeminlerde (bölüm bandı, zebra satır, bizim satır) en az 4,5:1 (G154)
const YESIL := Color("#1d6a2c")
const KIRMIZI := Color("#a52f24")
# dolgu, çerçeve ve çizgi tonları (yazı değil): yazı rengi olarak kullanılmaz
const ALTIN_DOLGU := Color("#9a6400")
const YESIL_DOLGU := Color("#2e8b3e")
const KIRMIZI_DOLGU := Color("#c0392b")
const KOYU := Color("#1f3b38")     # başlık ve sekme şeridi (CBM koyu yeşil)
const KOYU2 := Color("#2c4f4b")
const TURUNCU := Color("#e8762c")  # ana eylem
const CERCEVE := Color("#d8c9a6")
const SUTUNLAR := ["O", "G", "B", "M", "A", "Y", "Av", "P"]

# sekmeler: [kimlik, TR, EN]
const SEKMELER := [["genel", "Maç hazırlığı", "Match prep"], ["kadro", "Kadro", "Squad"], ["transfer", "Transfer", "Transfers"], ["fikstur", "Fikstür", "Fixtures"], ["lig", "Lig", "League"], ["kulup", "Kulüp", "Club"], ["haber", "Haberler", "News"], ["dunya", "Dünya", "World"]]
# menüde satırın altındaki kısa açıklama
const ACIKLAMA := {"genel": ["Sıradaki maç, rakip raporu, antrenman, basın, prim", "Next match, scouting, training, press, bonus"], "kadro": ["Kadro, gelişim, altyapı, sözleşmeler", "Squad, development, academy, contracts"], "transfer": ["Oyuncu al, gelen teklifler", "Sign players, incoming offers"], "fikstur": ["Maçlar, sonuçlar, sezon seyri", "Matches, results, season graph"], "lig": ["Puan durumu, gol krallığı, istatistik, ödüller", "Table, top scorers, statistics, awards"], "kulup": ["Kulüp raporu, yönetim kurulu, tarihçe, arşiv", "Club report, board, history, archive"], "haber": ["Ligden ve kulübünden haberler", "League and club news"], "dunya": ["Milli takımlar, oyuncu ara, kupalar, 1923 Yolu", "National teams, player search, cups, 1923 Road"]}
# alt sekmeler: [görünüm, Lig satırı ("" = puan durumu), TR, EN]
const ALT := {
	"genel": [["tablo", "", "Genel bakış", "Overview"], ["rakip", "Rakip raporu", "Rakip raporu", "Opponent"], ["kamp", "Kamp", "Hazırlık kampı", "Pre-season camp"]],
	"kadro": [["kadro", "Kadro", "Kadro", "Squad"], ["gelisim", "Gelişim", "Gelişim", "Development"], ["altyapi", "Altyapı", "Altyapı", "Academy"], ["sozlesme", "Sözleşmeler", "Sözleşmeler", "Contracts"], ["soyunma", "Soyunma odası", "Soyunma odası", "Dressing room"]],
	"transfer": [["transfer", "Transfer", "Transfer", "Transfers"], ["scout", "Scout merkezi", "Scout merkezi", "Scouting"]],
	"fikstur": [["fikstur", "Fikstür", "Fikstür", "Fixtures"], ["seyir", "Sezon seyri", "Sezon seyri", "Season graph"]],
	"lig": [["tablo", "", "Puan durumu", "Table"], ["goller", "Gol krallığı", "Gol krallığı", "Top scorers"], ["ist", "İstatistik", "İstatistik", "Statistics"], ["odul", "Ödüller", "Ödüller", "Awards"]],
	"kulup": [["kulup", "Kulüp raporu", "Kulüp raporu", "Club report"], ["kurul", "Kurul", "Yönetim kurulu", "Board"], ["tarih", "Tarihçe", "Tarihçe", "History"], ["arsiv", "Arşiv", "Arşiv", "Archive"]],
	"haber": [["haber", "Haberler", "Haberler", "News"]],
	"dunya": [["milli", "Milli takımlar", "Milli takımlar", "National teams"], ["ara", "Ara", "Ara", "Search"]],
}
# görünüm açıkken Lig'in eklediği satırlar: içeriğin üstünde eylem çubuğunda
const BAGLAM := {"kadro": ["Kaptan"], "altyapi": ["A takıma al"], "transfer": ["Transfer yap", "Teklifi kabul et", "Pazarlık yap", "Teklifi reddet"], "sozlesme": ["Sözleşme", "Teklif", "Sözleşme öner"], "kurul": ["İstek", "Kurula sun"], "arsiv": ["Arşiv sezonu"], "milli": ["Ülke"], "kamp": ["Kamp yeri", "Kampa git"], "gelisim": ["Özel çalışma"], "scout": ["Scout odağı", "SD'ye bırak"]}
const HAFTALIK := ["Antrenman", "Basın", "Prim"]
const KARAR := ["İşi kabul et", "Talep: ikna et", "Talep: kabul et", "Söylentiyi yalanla", "VAR'ı şikâyet et", "Cezaya itiraz et", "Genel kurul: evet", "Genel kurul: hayır"]
const ANA := ["TAM SÜRÜM", "Satın alımı geri yükle", "YENİ SEZON", "Maçı simüle et", "MAÇA ÇIK", "KUPAYA BAŞLA", "YOLA ÇIK", "MİLLİ GÖREVE BAŞLA", "SEZONA BAŞLA", "KADROYU AÇIKLA", "YENİ DÖNEM"]
const ANA_VURGU := ["TAM SÜRÜM", "YENİ SEZON", "MAÇA ÇIK", "KUPAYA BAŞLA", "YOLA ÇIK", "MİLLİ GÖREVE BAŞLA", "SEZONA BAŞLA", "KADROYU AÇIKLA", "YENİ DÖNEM"]
# ‹ değer › seçiciler (ortaya basınca ileri ya da kendi işi)
const KAYAN := ["Lig", "Takımın", "Kupa", "Aday", "Kaptan", "Antrenman", "Basın", "Prim", "A takıma al", "Transfer yap", "İstek", "Sözleşme", "Teklif", "Ülke", "Arşiv sezonu", "Kamp yeri", "Özel çalışma", "İş teklifi", "Scout odağı", "Challenge"]

var lig: Lig
var satir := 0
var dugmeler: Array = []      # odak sırası: ekranda görünen satır düğmeleri (klavye / kol ile gezilir)
var _odak: Array = []         # dugmeler ile aynı sırada Lig satır adları
var _govde: Control
var icerik: Control           # şu an gösterilen bölümün gövdesi (okunurluk denemesi boş çizilmesin diye en az yazıyı bunda sayar)
var dikey := false   # dik telefon: tek sütun, kaydırılır
var ust := 0.0
var sekme := "ana"            # "ana" = menü listesi; öbürleri SEKMELER'deki bölümler
var _ozel := ""               # klavye odağı Lig satırı olmayan bir düğmedeyse ("@kadro", "@geri")
var _kaydirma := 0          # yenilemede kaydırma yeri korunur (aynı sekme/görünümde kalınca başa sıçramaz)
var _kaydirma_yer := ""
var _sc: ScrollContainer
signal eylem(ad: String)

func _init(l: Lig) -> void:
	lig = l
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", _kutu(ZEMIN, 0, 0))
	visible = false

static func _t(tr: String, en: String) -> String: return en if Dil.en else tr

func _kariyer() -> bool: return not lig.secim and lig.kip == "lig" and lig.var_mi() and not lig.issiz()   # G144: işsizken kısa liste

func yenile() -> void:
	if _sc and is_instance_valid(_sc): _kaydirma = _sc.scroll_vertical
	if _govde: _govde.queue_free()
	dugmeler.clear(); _odak.clear()
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 0)
	_govde = mv; add_child(mv)
	if ust > 0:
		var bos := ColorRect.new(); bos.color = KOYU; bos.custom_minimum_size = Vector2(0, ust); mv.add_child(bos)
	mv.add_child(_ust_serit())
	if _kariyer():
		sekme = _sekme_bul()
		if sekme != "ana": mv.add_child(_bolum_bandi())
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(sc); _sc = sc
	if _klavye: mv.add_child(_tus_seridi())
	var ic := MarginContainer.new(); ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]: ic.add_theme_constant_override("margin_" + k, 12)
	sc.add_child(ic)
	var gv := VBoxContainer.new(); gv.add_theme_constant_override("separation", 10); ic.add_child(gv)
	var ms := _mesaj_kutu()
	if ms: gv.add_child(ms)
	if lig.secim:
		icerik = _yuva_paneli(); gv.add_child(icerik)
	elif _kariyer():
		if sekme == "ana":
			icerik = _menu_listesi(); gv.add_child(icerik)
		else:
			var hap := _hap_serit()
			if hap: gv.add_child(hap)
			var bc := _baglam_cubugu()
			if bc: gv.add_child(bc)
			icerik = _genel_panel() if (sekme == "genel" and lig.gorunum == "tablo") else _icerik()
			gv.add_child(icerik)
			if sekme == "kulup": gv.add_child(_birak_satiri())
	else:
		var hb := BoxContainer.new(); hb.vertical = dikey; hb.add_theme_constant_override("separation", 12)
		gv.add_child(hb)
		var sol := _icerik(); icerik = sol
		if dikey:
			hb.add_child(_liste_panel()); hb.add_child(sol)
		else:
			hb.add_child(sol); hb.add_child(_liste_panel())
	if _ozel != "" and not _odak.has(_ozel): _ozel = ""
	satir = clampi(satir, 0, maxi(0, lig.satirlar().size() - 1))
	var yer := "%s/%s/%s" % [lig.kip, sekme, lig.gorunum]
	if yer != _kaydirma_yer: _kaydirma = 0
	_kaydirma_yer = yer
	if _kaydirma > 0 or _klavye: _kaydirma_geri.call_deferred(sc, _kaydirma)
	if _klavye and not odak_gecerli(): _odak_ilk()
	ciz()

# içerik yerleşince (bir kare sonra) eski kaydırma yerine dön
func _kaydirma_geri(sc: ScrollContainer, y: int) -> void:
	if not is_instance_valid(sc): return
	await get_tree().process_frame
	if not is_instance_valid(sc): return
	sc.scroll_vertical = y
	for b in dugmeler:   # seçili düğme eski kaydırma yerinde kenarda / dışarıda kalmasın
		if _klavye and is_instance_valid(b) and _odak[dugmeler.find(b)] == odak_adi() and sc.is_ancestor_of(b): sc.ensure_control_visible(b)

# görünüme göre sol / ana içerik
func _icerik() -> Control:
	if lig.kip == "kupa": return _kupa_panel()
	if lig.kip == "yol": return _yol_panel()
	if not lig.var_mi(): return _tablo_panel()
	if lig.issiz() and lig.gorunum == "tablo": return _ist_panel(false, false, false, false, false, false, false, false, false, "is")   # G144
	match lig.gorunum:
		"fikstur": return _fikstur_panel()
		"goller": return _goller_panel()
		"kadro": return _kadro_panel()
		"tarih": return _tarih_panel()
		"odul": return _odul_panel()
		"ist": return _ist_panel()
		"rakip": return _ist_panel(true)
		"kulup": return _ist_panel(false, false, true)
		"seyir": return _ist_panel(false, true)
		"haber": return _ist_panel(false, false, false, true)
		"altyapi": return _ist_panel(false, false, false, false, true)
		"transfer": return _ist_panel(false, false, false, false, false, true)
		"kurul": return _ist_panel(false, false, false, false, false, false, true)
		"arsiv": return _ist_panel(false, false, false, false, false, false, false, true)   # 0.21.0
		"kamp": return _ist_panel(false, false, false, false, false, false, false, false, true)   # 0.24.0
		"gelisim": return _ist_panel(false, false, false, false, false, false, false, false, false, "gelisim")   # 0.31.0
		"soyunma", "scout": return _ist_panel(false, false, false, false, false, false, false, false, false, lig.gorunum)   # G36, G35/G66
		"sozlesme", "ara", "milli": return _ist_panel(false, false, false, false, false, false, false, false, false, lig.gorunum)   # 0.30.0, G65
	return _tablo_panel()

# ---------- sekmeler ----------
func _sekme_bul() -> String:
	var g := lig.gorunum
	if g == "tablo" and sekme == "ana": return "ana"
	if g == "tablo": return sekme if sekme in ["genel", "lig"] else ("lig" if sekme in ["lig"] else "genel")
	for s in ALT:
		for a in ALT[s]:
			if a[0] == g: return s
	return "genel"

func _alt_var(a: Array) -> bool:
	return a[1] == "" or lig.satirlar().has(a[1])

func sekme_ac(s: String) -> void:
	lig.onay_birak()
	sekme = s
	for a in ALT[s]:
		if _alt_var(a): gorunum_ac(a[0], a[1]); return
	yenile()

func sekme_kay(yon: int) -> void:
	if not _kariyer(): return
	var ids: Array = SEKMELER.map(func(x): return x[0])
	if sekme == "ana": sekme_ac(ids[0] if yon > 0 else ids[-1]); return
	sekme_ac(ids[posmod(ids.find(sekme) + yon, ids.size())])

# menüye dön (bölümden)
func menu_ac() -> void:
	lig.onay_birak()
	sekme = "ana"; _ozel = ""
	if lig.gorunum != "tablo": lig.gorunum = "tablo"
	yenile()

# ◀ / Esc: bölümdeysek menüye döner (true); menüdeysek false (ana.gd ana menüye çıkar)
func geri() -> bool:
	lig.onay_birak()
	if not lig.secim and lig.kip in ["kupa", "yol"] and lig.var_mi():   # kupa / yol ligin içinden açıldı: lige döner
		lig.kip = "lig"; lig.mesaj = ""; yenile(); return true
	if _kariyer() and sekme != "ana": menu_ac(); return true
	return false

# klavye odağı menü satırındaysa Enter onu açar (true); değilse false (ana.gd Lig satırına basar)
func ozel_bas() -> bool:
	if _ozel == "": return false
	var o := _ozel; _ozel = ""
	if o == "@geri":
		var s := "@" + sekme
		menu_ac()
		if _klavye and _odak.has(s): _odak_sec(_odak.find(s))   # menüde çıkılan bölümün satırı seçili kalır
	elif o.begins_with("@#"):   # alt sekme (hap)
		var g := o.trim_prefix("@#")
		for x in ALT.get(sekme, []):
			if x[0] == g: gorunum_ac(g, x[1]); break
		if _odak.has(o): _odak_sec(_odak.find(o))
	else:
		sekme_ac(o.trim_prefix("@"))
		if _klavye: _odak_ilk()
	return true

func _odak_sec(j: int) -> void:
	var ad: String = _odak[j]
	if ad.begins_with("@"): _ozel = ad
	else: _ozel = ""; satir = maxi(0, lig.satirlar().find(ad))
	ciz()

# ---------- menü: ortada tek sütun, büyük satırlar (PES sergi menüsü gibi) ----------
func _menu_listesi() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6)
	var S := lig.satirlar()
	for ad in KARAR.filter(func(x): return S.has(x)):
		var b := _dugme(lig.satir_metni(S.find(ad), false).strip_edges(), TURUNCU, Color.WHITE, 19); b.custom_minimum_size = Vector2(0, 54)
		var a: String = ad
		b.pressed.connect(func(): _bas_ad(a)); v.add_child(b); _odak_ekle(b, ad)
	for s in SEKMELER:
		var sid: String = s[0]
		var b := _menu_satiri(_t(s[1], s[2]), _t(ACIKLAMA[sid][0], ACIKLAMA[sid][1]))
		b.pressed.connect(func(): sekme_ac(sid))
		v.add_child(b); _odak_ekle(b, "@" + sid)
	if dikey:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bos := Control.new(); bos.custom_minimum_size = Vector2(0, 8); v.add_child(bos)
		v.add_child(_mac_karti())   # dik ekranda altta kalan yer: sıradaki maç
		return v
	var cc := CenterContainer.new(); cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.custom_minimum_size.x = 760; cc.add_child(v)
	return cc

# ---------- KARİYERLER: on kayıt yuvası (19 Ara 2026, 26 Ara 2026: 10; motor/kariyer.gd). Liste ScrollContainer içinde, telefonda kayar ----------
# her yuva bir kart: kulüp rengi şeridi, kulüp adı, lig · sezon · hafta · sıra · puan; sağda Devam et / Yükle / Yeni kariyer ve Sil
func _yuva_paneli() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	v.add_child(_serit(_t("KARİYERLER  ·  KAYIT YUVALARI", "CAREERS  ·  SAVE SLOTS")))
	for n in range(1, Kariyer.SAYI + 1): v.add_child(_yuva_karti(n))
	var not_l := _etiket(_t("Her yuva ayrı bir kariyerdir: kendi ligi, kulübü, kupası ve milli görevi. Yuva değiştirince kariyerin olduğu gibi saklanır.",
		"Each slot is a separate career with its own league, club, cup and national team job. Switching slots keeps your career as it is."), 15, SOLUK)
	not_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(not_l)
	if dikey:
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return v
	var cc := CenterContainer.new(); cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.custom_minimum_size.x = 820; cc.add_child(v)
	return cc

func _yuva_karti(n: int) -> Control:
	var o := lig.yuva_ozet(n)
	var aktif := n == Kariyer.aktif() and not o.is_empty()
	var p := PanelContainer.new(); var st := _kutu(PANEL, 10, 0)
	st.border_color = Color("#f0b400") if aktif else CERCEVE; st.set_border_width_all(3 if aktif else 1)
	st.content_margin_left = 0; st.content_margin_right = 14; st.content_margin_top = 10; st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 14); p.add_child(hb)
	# kulüp renkleri şeridi (boşta soluk)
	var serit := ColorRect.new(); serit.custom_minimum_size = Vector2(12, 0)
	serit.color = Color(str(o.get("c1", "#d8c9a6"))) if not o.is_empty() else CERCEVE
	hb.add_child(serit)
	var govde := BoxContainer.new(); govde.vertical = true; govde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	govde.add_theme_constant_override("separation", 8); hb.add_child(govde)
	var bilgi := VBoxContainer.new(); bilgi.add_theme_constant_override("separation", 2); bilgi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ust := _etiket(_t("KARİYER %d", "CAREER %d") % n + ("   ·   " + _t("son oynanan", "last played") if aktif else ""), 14, ALTIN if aktif else SOLUK)
	var ad := _etiket(str(o.kulup) if not o.is_empty() else _t("Boş yuva", "Empty slot"), 24 if not dikey else 22, YAZI if not o.is_empty() else SOLUK)
	ad.clip_text = true; ad.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var alt := _etiket(lig.yuva_metni(n) if not o.is_empty() else _t("Lig ve kulüp seçip yeni bir kariyere başla", "Pick a league and club to start a new career"), 16, SOLUK)
	alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bilgi.add_child(ust); bilgi.add_child(ad); bilgi.add_child(alt)
	var dg := HBoxContainer.new(); dg.add_theme_constant_override("separation", 8); dg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var eb := _dugme(lig.yuva_eylem_adi(n), TURUNCU if (aktif or o.is_empty()) else KOYU, Color.WHITE, 19)
	eb.custom_minimum_size = Vector2(170 if not dikey else 0, 54)
	if dikey: eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ea := "Kariyer %d" % n
	eb.pressed.connect(func(): _bas_ad(ea)); dg.add_child(eb); _odak_ekle(eb, ea)
	if not o.is_empty():
		var sb := _dugme(_t("Sil", "Delete"), PANEL, KIRMIZI, 16); sb.custom_minimum_size = Vector2(84, 54)
		var sa := "Kariyeri sil %d" % n
		sb.pressed.connect(func(): _bas_ad(sa)); dg.add_child(sb); _odak_ekle(sb, sa)
	if dikey:
		govde.add_child(bilgi); govde.add_child(dg)
	else:
		var yan := HBoxContainer.new(); yan.add_theme_constant_override("separation", 14); govde.add_child(yan)
		yan.add_child(bilgi); yan.add_child(dg)
	return p

func _menu_satiri(baslik: String, aciklama: String) -> Button:
	var b := _dugme("", PANEL, YAZI, 20)
	b.custom_minimum_size = Vector2(0, 80 if dikey else 56)
	var hb := HBoxContainer.new(); hb.set_anchors_preset(Control.PRESET_FULL_RECT); hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.offset_left = 18; hb.offset_right = -14; hb.add_theme_constant_override("separation", 12); b.add_child(hb)
	var yazi := BoxContainer.new(); yazi.vertical = dikey; yazi.size_flags_horizontal = Control.SIZE_EXPAND_FILL; yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yazi.alignment = BoxContainer.ALIGNMENT_CENTER; yazi.add_theme_constant_override("separation", 0 if dikey else 16); hb.add_child(yazi)
	var l1 := _etiket(baslik, 25 if dikey else 22, YAZI); l1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not dikey: l1.custom_minimum_size.x = 200
	var l2 := _etiket(aciklama, 17 if dikey else 16, SOLUK); l2.size_flags_vertical = Control.SIZE_SHRINK_CENTER; l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l2.clip_text = true; l2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	yazi.add_child(l1); yazi.add_child(l2)
	var ok := _etiket("›", 28, ALTIN); ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hb.add_child(ok)
	for c in [l1, l2, ok]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

# bölüm açıkken üstte: ‹ Menü · bölümün adı (dokununca menüye döner)
func _bolum_bandi() -> Control:
	var p := PanelContainer.new(); var st := _kutu(KOYU2, 0, 0); st.content_margin_left = 10; st.content_margin_right = 10; st.content_margin_top = 4; st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	var ad := ""
	for s in SEKMELER:
		if s[0] == sekme: ad = _t(s[1], s[2])
	var b := _dugme("‹  " + _t("Menü", "Menu") + "   ·   " + ad, KOYU2, Color.WHITE, 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(menu_ac); p.add_child(b); _odak_ekle(b, "@geri")
	return p

# alt sekmeye geç: Lig.bas açık görünümü kapatıp istenene geçer (seçicileri sıfırlar); "tablo" doğrudan
func gorunum_ac(g: String, satir_adi: String) -> void:
	lig.onay_birak()
	if lig.gorunum == g: yenile(); return
	if g == "tablo" or satir_adi == "":
		lig.gorunum = "tablo"; yenile(); return
	var i := lig.satirlar().find(satir_adi)
	if i < 0: yenile(); return
	satir = i; eylem.emit("bas")

# hap düğmeler (CBM'deki alt sekmeler)
func _hap_serit() -> Control:
	var A: Array = ALT[sekme].filter(func(a): return _alt_var(a))
	var dunya := sekme == "dunya"
	if A.size() < 2 and not dunya: return null
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 6)
	for a in A:
		var acik: bool = lig.gorunum == a[0]
		var b := _hap(_t(a[2], a[3]), acik)
		var g: String = a[0]; var sa: String = a[1]
		b.pressed.connect(func(): gorunum_ac(g, sa))
		fl.add_child(b); _odak_ekle(b, "@#" + g)
	if dunya and lig.satirlar().has("Kupalar"):
		var kb := _hap(_t("Kupalar  ›", "Cups  ›"), false)
		kb.pressed.connect(func(): _bas_ad("Kupalar"))
		fl.add_child(kb); _odak_ekle(kb, "Kupalar")
	if dunya and lig.satirlar().has("1923 Yolu"):   # 1923 Yolu (motor/yol.gd): Kupalar'ın yanında
		var yb := _hap(_t("1923 Yolu  ›", "1923 Road  ›"), false)
		yb.pressed.connect(func(): _bas_ad("1923 Yolu"))
		fl.add_child(yb); _odak_ekle(yb, "1923 Yolu")
	return fl

func _hap(t: String, acik: bool) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(0, 44)
	var st := _kutu(Color("#e3f1df") if acik else PANEL, 22, 0); st.content_margin_left = 18; st.content_margin_right = 18
	st.border_color = YESIL_DOLGU if acik else CERCEVE; st.set_border_width_all(2)
	Renk.dugme(b, st, YESIL if acik else YAZI, Color("#f3ead6"), Color("#f3ead6"))
	b.set_meta("st", st)
	return b

# ---------- üst şerit: ◀ · kulüp · bilgi · ana eylemler ----------
func _ust_serit() -> Control:
	var p := PanelContainer.new(); var st := _kutu(KOYU, 0, 0)
	st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 8; st.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	# üç bölme: sol ve sağ eşit genişlikte, ortadaki boşluk tam ortada kalır — Mr. Anduv! FM düğmesi (sayfa üstünde, ortada) üstüne binmesin
	var r1 := HBoxContainer.new(); r1.add_theme_constant_override("separation", 10); v.add_child(r1)
	var sol := HBoxContainer.new(); sol.add_theme_constant_override("separation", 10); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var orta := Control.new(); orta.custom_minimum_size = Vector2(240 if dikey else 270, 0)
	if kucuk and not OS.has_feature("web"): orta.custom_minimum_size.x = 12   # küçük masaüstü penceresinde FM düğmesi yok: boşluk ana eylemlere kalır, taşmaz
	var sag := HBoxContainer.new(); sag.add_theme_constant_override("separation", 8); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.alignment = BoxContainer.ALIGNMENT_END
	r1.add_child(sol); r1.add_child(orta); r1.add_child(sag)
	var geri_ad := "Lige dön" if (lig.kip in ["kupa", "yol"] and lig.satirlar().has("Lige dön")) else "Ana menü"
	var gb := _dugme("◀\uFE0E", PANEL, YAZI, 20)
	gb.custom_minimum_size = Vector2(56, 52); gb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gb.tooltip_text = _t("Lige dön", "Back to league") if geri_ad == "Lige dön" else _t("Ana menü", "Main menu")
	if _kariyer() and _sekme_bul() != "ana":
		gb.tooltip_text = _t("Menü", "Menu")
		gb.pressed.connect(menu_ac); gb.set_meta("deger", "@geri")   # klavye / kolda banttaki "‹ Menü" ile aynı
	else:
		gb.pressed.connect(func(): _bas_ad(geri_ad))
		_odak_ekle(gb, geri_ad)
	sol.add_child(gb)
	sol.add_child(_rozet())
	var bilgi := VBoxContainer.new(); bilgi.add_theme_constant_override("separation", 0); bilgi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bilgi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b1 := _etiket(_bilgi_ust(), 15, Color("#bfd3cc")); b1.clip_text = true; b1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var b2 := _etiket(_bilgi_alt(), 17, Color.WHITE); b2.clip_text = true; b2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bilgi.add_child(b1); bilgi.add_child(b2)
	var ana := _ana_eylemler()
	if dikey:
		# dik: üst satırda ◀ + rozet | (FM) | sıra; altında lig/hafta bilgisi, en altta tam genişlikte ana eylemler
		var sr := _etiket(_sira_kisa(), 18, Color.WHITE); sr.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sag.add_child(sr)
		v.add_child(bilgi)
		if ana: v.add_child(ana)
	else:
		sol.add_child(bilgi)
		if ana: sag.add_child(ana)
	return p

func _sira_kisa() -> String:
	if not _kariyer(): return ""
	return "%d." % lig.sira_biz()

func _rozet() -> Control:
	var t := _biz_takim()
	if t.is_empty(): return Control.new()
	var kr := Renk.kulup(t.c1, t.c2)
	var p := PanelContainer.new(); var st := _kutu(kr[0], 8, 0)
	st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 6; st.content_margin_bottom = 6
	st.border_color = Renk.veri(t.c2); st.border_width_bottom = 4
	p.add_theme_stylebox_override("panel", st); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var yazi_renk: Color = kr[1]
	var ad := str(t.get("kisa", "")) if dikey else str(t.ad)
	var l := _etiket(ad, 20, yazi_renk)
	p.add_child(l)
	return p

func _biz_takim() -> Dictionary:
	if lig.secim: return {}
	if lig.kip == "yol":
		if lig.yol_var(): return lig.kupa_takim(lig.yol.ben)
		var YA: Array = lig.yol_adaylar()
		return lig.kupa_takim(YA[posmod(lig.kur_yol_takim, YA.size())]) if not YA.is_empty() else {}
	if lig.kip == "kupa":
		if lig.mk_var(): return lig.mk_takim()
		if lig.kupa_var(): return lig.kupa_takim(lig.kupa.ben)
		var KK: Array = lig.kupa_katilim(lig.KUPALAR[lig.kur_kupa].id)
		return lig.kupa_takim(KK[posmod(lig.kur_kupa_takim, KK.size())]) if not KK.is_empty() else {}
	return lig.takim(lig.biz()) if lig.var_mi() else lig.veri.ligler[lig.kur_lig].takimlar[lig.kur_takim]

func _bilgi_ust() -> String:
	if lig.secim: return _t("KARİYERLER", "CAREERS")
	if lig.kip == "yol": return _t("1923 YOLU", "1923 ROAD") + "  ·  " + _t("dört kıtanın kulüpleri", "clubs of four continents")
	if lig.kip == "kupa":
		var K: Dictionary = lig.kupa_tanim(lig.kupa.id) if lig.kupa_var() else (lig.kupa_tanim("mil") if lig.mk_var() else lig.KUPALAR[lig.kur_kupa])
		return (_t("MİLLİ TAKIM", "NATIONAL TEAM") if lig.mk_var() else _t("KUPA", "CUP")) + "  ·  " + str(K.ad) + " · " + str(K.get("kita", ""))
	var lg: Dictionary = lig.lig_veri() if lig.var_mi() else lig.veri.ligler[lig.kur_lig]
	return str(lg.ad) + ("  ·  " + lig.sezon_adi() if lig.var_mi() else " · " + str(lg.ulke))

func _bilgi_alt() -> String:
	if lig.secim: return _t("Devam et, yeni kariyer başlat ya da kayıtlı kariyeri yükle", "Continue, start a new career or load a saved one")
	if lig.kip == "yol":
		if not lig.yol_var(): return _t("Kulübünü seç ve yola çık", "Pick your club and set off")
		return _t("Yol tamam  ·  1923/1923", "Road complete  ·  1923/1923") if lig.yol_bitti() else Yol.mac_adi(int(lig.yol.i))
	if lig.kip == "kupa":
		if lig.mk_var(): return _t("%d dönemi", "%d cycle") % lig.mk_yil()
		if lig.kupa_var(): return lig.kupa_tur_adi(int(lig.kupa.tur)) if not lig.kupa.bitti and not lig.kupa.elendi else lig.kupa_ozet().get_slice("\n", 0)
		return _t("Kupanı ve takımını seç", "Pick your cup and team")
	if not lig.var_mi(): return _t("Yeni sezon: ligini ve kulübünü seç", "New season: pick your league and club")
	if lig.issiz(): return _t("İşsizsin  ·  iş teklifleri seni bekliyor", "Out of work  ·  job offers await")   # G144
	var pu := 0
	for r in lig.tablo_satirlari():
		if r[11]: pu = int(r[10])
	var h := _t("Sezon bitti", "Season over") if lig.bitti() else _t("Hafta %d/%d", "Week %d/%d") % [int(lig.d.hafta) + 1, lig.hafta_sayisi()]
	return h + "  ·  " + _t("%d.  ·  %d puan", "%d%s  ·  %d pts") % ([lig.sira_biz(), pu] if not Dil.en else [lig.sira_biz(), _sira_ek(lig.sira_biz()), pu])

static func _sira_ek(n: int) -> String:
	if n % 100 in [11, 12, 13]: return "th"
	return ["th", "st", "nd", "rd"][n % 10] if n % 10 <= 3 else "th"

# ana eylemler: sağda (dik ekranda alt satırda, tam genişlik)
func _ana_eylemler() -> Control:
	var S := lig.satirlar()
	var A: Array = ANA.filter(func(x): return S.has(x))
	if A.is_empty(): return null
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for ad in A:
		var vurgu: bool = ad in ANA_VURGU
		var t := lig.satir_metni(S.find(ad), false).strip_edges()
		if lig.kip == "yol" and dikey and ad == "MAÇA ÇIK": t = _t("MAÇA ÇIK", "PLAY")
		if ad == "Maçı simüle et": t = _t("Simüle et", "Simulate")
		var b := _dugme(("▶︎  " if vurgu else "") + t, TURUNCU if vurgu else PANEL, YAZI, 19 if vurgu else 17)
		b.custom_minimum_size = Vector2(0, 54)
		if dikey: b.clip_text = true
		if dikey: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.size_flags_stretch_ratio = 2.0 if vurgu else 1.0
		var a: String = ad
		b.pressed.connect(func(): _bas_ad(a))
		hb.add_child(b); _odak_ekle(b, ad)
	return hb

# ---------- genel bakış: sonraki maç, bu hafta (antrenman, basın, prim), kararlar, yönetim, son hafta, puan durumu ----------
func _genel_panel() -> Control:
	# küçük pencerede puan durumu alta iner: yan yana takım adları iki harfe düşüyordu
	var bx := BoxContainer.new(); bx.vertical = dikey or kucuk; bx.add_theme_constant_override("separation", 12)
	var sol := VBoxContainer.new(); sol.add_theme_constant_override("separation", 10)
	sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not dikey: sol.custom_minimum_size.x = 470; sol.size_flags_stretch_ratio = 0.75
	bx.add_child(sol)
	sol.add_child(_mac_karti())
	var S := lig.satirlar()
	var K: Array = KARAR.filter(func(x): return S.has(x))
	if not K.is_empty():
		var kp := _kart(_t("KARAR BEKLİYOR", "DECISION NEEDED"))
		var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8)
		for ad in K:
			var b := _dugme(lig.satir_metni(S.find(ad), false).strip_edges(), TURUNCU, Color.WHITE, 17); b.custom_minimum_size = Vector2(0, 48)
			var a: String = ad
			b.pressed.connect(func(): _bas_ad(a)); fl.add_child(b); _odak_ekle(b, ad)
		kp.get_child(0).add_child(_ic(fl)); sol.add_child(kp)
	var H: Array = HAFTALIK.filter(func(x): return S.has(x))
	if not H.is_empty():
		var hp := _kart(_t("BU HAFTA", "THIS WEEK"))
		for ad in H: hp.get_child(0).add_child(_ic(_kayan(ad)))
		sol.add_child(hp)
	if not lig.bitti(): sol.add_child(_saglik_panel())   # CBM 4.29.7 karşılığı: sağlık ekibi tek bakışta
	if lig.bitti(): pass
	else: sol.add_child(_yonetim_panel())
	if not lig.son_hafta.is_empty(): sol.add_child(_son_hafta_panel())
	var tp := _tablo_panel(); tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bx.add_child(tp)
	return bx

func _saglik_panel() -> Control:
	var kp := _kart(_t("SAĞLIK EKİBİ  ·  ", "MEDICAL TEAM  ·  ") + lig.saglik_ozet().to_upper())
	var v: VBoxContainer = kp.get_child(0)
	var R := lig.saglik_satirlari()
	if R.is_empty():
		v.add_child(_ic(_etiket(_t("Sakat oyuncu yok.", "No injured players."), 15, SOLUK)))
	for x in R:
		var l := _etiket("%s  ·  %s  ·  %s" % [x[0], x[1], x[2]], 15, KIRMIZI)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED     # oyuncu adı çevrilmez; metin dile göre Lig'de kurulur
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(l))
	return kp

func _mac_karti() -> Control:
	var S := lig.satirlar()
	if lig.bitti():
		var kp := _kart(_t("SEZON SONU", "SEASON OVER"))
		var v: VBoxContainer = kp.get_child(0)
		var s: Dictionary = lig.takim(int(lig.d.sampiyon))
		var l := _etiket(_t("ŞAMPİYON:  ", "CHAMPIONS:  ") + s.ad, 21, ALTIN); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(l))
		v.add_child(_ic(_etiket(_t("Senin takımın %d. bitirdi.", "Your club finished %d.") % lig.sira_biz(), 17, YAZI)))
		var hs := Lig.hedef_sonuc(lig.sira_biz(), lig.hedef_sira())
		var yl := _etiket(_t("Yönetim: ", "Board: ") + hs + "  (" + _t("hedef: ", "target: ") + lig.hedef_adi() + ")", 16, KIRMIZI if hs == "Hedefin altında" else YESIL)
		yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(yl))
		if lig.gol_krali_metni() != "":
			var gk := _etiket(_t("Gol kralı:  ", "Top scorer:  ") + lig.gol_krali_metni(), 16, ALTIN); gk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(gk))
		if S.has("Maç raporu"): v.add_child(_ic(_kucuk_dugme("Maç raporu", _t("Son maçın raporu", "Last match report"))))
		return kp
	var kp := _kart(_t("SIRADAKİ MAÇ  ·  HAFTA %d", "NEXT MATCH  ·  WEEK %d") % (int(lig.d.hafta) + 1))
	var v: VBoxContainer = kp.get_child(0)
	var mc := lig.sonraki_mac()
	var e: Dictionary = lig.takim(int(mc[0])); var dp: Dictionary = lig.takim(int(mc[1]))
	var sat := HBoxContainer.new(); sat.add_theme_constant_override("separation", 10)
	sat.add_child(_takim_kutu(e)); var vs := _etiket("–", 26, SOLUK); vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sat.add_child(vs); sat.add_child(_takim_kutu(dp))
	v.add_child(_ic(sat))
	var ic_dis := _t("İç saha", "Home") if int(mc[0]) == lig.biz() else _t("Deplasman", "Away")
	var rk: int = int(mc[1]) if int(mc[0]) == lig.biz() else int(mc[0])
	var rs := 0
	for r in lig.tablo_satirlari():
		if r[1] == lig.takim(rk).kisa: rs = r[0]
	var derbi := lig.derbi_mi(lig.biz(), rk)
	var al := _etiket(_t("%s  ·  rakip %d. sırada, güç %d%s", "%s  ·  opponent %d., strength %d%s") % [ic_dis, rs, int(lig.takim(rk).str), "  ·  ⚔ " + _t("DERBİ", "DERBY") if derbi else ""], 15, ALTIN if derbi else SOLUK)
	al.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(al))
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8)
	if S.has("Maç raporu"): fl.add_child(_kucuk_dugme("Maç raporu", _t("Son maçın raporu", "Last match report")))
	if S.has("Kamp"): fl.add_child(_kucuk_dugme("Kamp", _t("Hazırlık kampı", "Pre-season camp"), "kamp"))
	if fl.get_child_count() > 0: v.add_child(_ic(fl))
	return kp

func _takim_kutu(t: Dictionary) -> Control:
	var kr := Renk.kulup(t.c1, t.c2)
	var p := PanelContainer.new(); var st := _kutu(kr[0], 8, 0)
	st.content_margin_left = 10; st.content_margin_right = 10; st.content_margin_top = 8; st.content_margin_bottom = 8
	st.border_color = Renk.veri(t.c2); st.border_width_bottom = 4
	p.add_theme_stylebox_override("panel", st); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var yazi_renk: Color = kr[1]
	var l := _etiket(str(t.ad), 18, yazi_renk); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l); return p

func _kucuk_dugme(ad: String, t: String, gor := "") -> Button:
	var b := _dugme(t + "  ›", PANEL, YAZI, 16); b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(func(): (gorunum_ac(gor, ad) if gor != "" else _bas_ad(ad)))
	_odak_ekle(b, ad)
	return b

func _son_hafta_panel() -> Control:
	var sp := PanelContainer.new(); sp.add_theme_stylebox_override("panel", _kart_kutu())
	var sv := VBoxContainer.new(); sv.add_theme_constant_override("separation", 0); sp.add_child(sv)
	sv.add_child(_serit(_t("HAFTA %d SONUÇLARI", "WEEK %d RESULTS") % int(lig.d.hafta)))
	var k := 0
	for mc in lig.son_hafta:
		var biz: bool = int(mc[0]) == lig.biz() or int(mc[1]) == lig.biz()
		var r := PanelContainer.new(); var st := _kutu(BIZ_RENK if biz else (SATIR_A if k % 2 == 0 else SATIR_B), 0, 0)
		st.content_margin_top = 2; st.content_margin_bottom = 2; st.content_margin_left = 10; st.content_margin_right = 10
		r.add_theme_stylebox_override("panel", st)
		var hb := HBoxContainer.new(); r.add_child(hb)
		var a := _etiket(lig.takim(int(mc[0])).kisa, 15, YAZI); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var s := _etiket("%d - %d" % [int(mc[2]), int(mc[3])], 15, ALTIN); s.custom_minimum_size = Vector2(70, 0); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := _etiket(lig.takim(int(mc[1])).kisa, 15, YAZI); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(a); hb.add_child(s); hb.add_child(b)
		sv.add_child(r); k += 1
	return sp

# görünüme bağlı eylemler (kaptan seç, A takıma al, transfer yap, teklife cevap, kurula sun…)
func _baglam_cubugu() -> Control:
	var S := lig.satirlar()
	var B: Array = (BAGLAM.get(lig.gorunum, []) as Array).filter(func(x): return S.has(x))
	if B.is_empty(): return null
	var p := PanelContainer.new(); var st := _kart_kutu(); st.set_content_margin_all(10); p.add_theme_stylebox_override("panel", st)
	var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 10); fl.add_theme_constant_override("v_separation", 8); p.add_child(fl)
	for ad in B:
		if ad in KAYAN:
			var k := _kayan(ad); k.custom_minimum_size.x = 420   # dik ekranda da: yan yana iki seçicide değer kutusu boş kalıyordu
			if dikey: k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.add_child(k)
		else:
			var vurgu: bool = ad in ["Transfer yap", "Teklifi kabul et", "Kurula sun", "Sözleşme öner", "Kampa git"]
			var b := _dugme(lig.satir_metni(S.find(ad), false).strip_edges(), TURUNCU if vurgu else PANEL, Color.WHITE if vurgu else YAZI, 17)
			b.custom_minimum_size = Vector2(0, 48)
			var a: String = ad
			b.pressed.connect(func(): _bas_ad(a)); fl.add_child(b); _odak_ekle(b, ad)
	return p

# ‹ değer › seçici
func _kayan(ad: String) -> Control:
	var S := lig.satirlar()
	var i := S.find(ad)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 6)
	var orta := _dugme(lig.satir_metni(i, false).strip_edges().trim_prefix("‹").trim_suffix("›").strip_edges(), PANEL, YAZI, 17)
	orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL; orta.custom_minimum_size = Vector2(0, 48); orta.clip_text = true
	orta.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var a: String = ad
	orta.pressed.connect(func(): _bas_ad(a))
	for yon in [-1, 1]:
		var k := _dugme("‹" if yon < 0 else "›", SERIT, YAZI, 24); k.custom_minimum_size = Vector2(54, 48)
		var y: int = yon
		k.pressed.connect(func(): _kay_ad(a, y)); k.set_meta("deger", ad)   # klavye / kolda sol / sağ aynı işi yapar
		if yon < 0: hb.add_child(k); hb.add_child(orta)
		else: hb.add_child(k)
	_odak_ekle(orta, ad)
	return hb

func _birak_satiri() -> Control:
	var hb := HBoxContainer.new()
	if not lig.satirlar().has("Ligi bırak"): return hb
	var bos := Control.new(); bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(bos)
	if lig.satirlar().has("İstifa et"):   # G144
		var ib := _dugme(lig.satir_metni(lig.satirlar().find("İstifa et"), false).strip_edges(), PANEL, YAZI, 15); ib.custom_minimum_size = Vector2(0, 44)
		ib.pressed.connect(func(): _bas_ad("İstifa et")); hb.add_child(ib); _odak_ekle(ib, "İstifa et")
	var b := _dugme(_t("Ligi bırak (kariyer silinir)", "Quit league (career is deleted)"), PANEL, KIRMIZI, 15); b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(func(): _bas_ad("Ligi bırak")); hb.add_child(b); _odak_ekle(b, "Ligi bırak")
	return hb

func _mesaj_kutu() -> Control:
	var m := lig.mesaj if lig.mesaj != "" else (lig.kilit_metni() if lig.tam_kilit() else "")
	if m == "": return null
	var p := PanelContainer.new(); var st := _kutu(Color("#fff3d6"), 8, 10); st.border_color = Color("#e0b85a"); st.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", st)
	var l := _etiket(m, 16, YAZI); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(l)
	return p

# kupa / milli takım / kulüp seçimi: kısa eylem listesi (ana eylemler üst şeritte)
func _liste_panel() -> Control:
	var v := VBoxContainer.new(); v.custom_minimum_size = Vector2(0 if dikey else (360 if kucuk else 420), 0); v.add_theme_constant_override("separation", 8)
	var S := lig.satirlar()
	var geri_ad := "Lige dön" if (lig.kip in ["kupa", "yol"] and S.has("Lige dön")) else "Ana menü"
	for ad in S:
		if ad in ANA or ad == geri_ad: continue
		if ad in KAYAN: v.add_child(_kayan(ad)); continue
		var kr: bool = ad in KARAR   # G144: işi kabul et öne çıkar
		var b := _dugme(lig.satir_metni(S.find(ad), false).strip_edges(), TURUNCU if kr else PANEL, Color.WHITE if kr else YAZI, 17); b.custom_minimum_size = Vector2(0, 54 if kr else 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true
		var a: String = ad
		b.pressed.connect(func(): _bas_ad(a)); v.add_child(b); _odak_ekle(b, ad)
	if lig.kip == "yol":
		var yp := _kart(_t("1923 YOLU", "1923 ROAD"))
		var yl := _etiket(lig.yol_ozet(), 16, ALTIN if lig.yol_bitti() else YAZI); yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		yp.get_child(0).add_child(_ic(yl)); v.add_child(yp)
	elif lig.kip == "kupa":
		var kp := _kart(_t("KUPA", "CUP"))
		var kl := _etiket(lig.kupa_ozet(), 16, ALTIN if lig.kupa_kazandi() else YAZI); kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		kp.get_child(0).add_child(_ic(kl)); v.add_child(kp)
	elif not lig.var_mi():
		var ip := _kart(_t("YENİ SEZON", "NEW SEASON"))
		var l := _etiket(_t("Ligini ve kulübünü seç. Her hafta kendi maçını oynarsın; ligin diğer maçları aynı anda sonuçlanır. Sezon sonunda en çok puanı toplayan şampiyon olur.", "Pick your league and club. You play your own match each week; the rest of the league plays at the same time. Most points wins the title."), 15, YAZI)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ip.get_child(0).add_child(_ic(l))
		var l2 := _etiket(_t("Maç sırası ligin bu sezonki gerçek fikstürüdür.", "Fixtures follow the league's real calendar this season."), 15, ALTIN)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ip.get_child(0).add_child(_ic(l2))
		v.add_child(ip)
		var C := lig.challenge_listesi()   # G145
		if not C.is_empty():
			var cp := _kart("CHALLENGE")
			var c: Dictionary = C[posmod(lig.ch_sec, C.size())]
			var cl := _etiket(str(c.metin) + "  " + _t("Gerçek sonuçlarla %d. haftadan devralırsın.", "You take over after week %d with the real results.") % int(c.hafta), 15, YAZI)
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; cp.get_child(0).add_child(_ic(cl))
			v.add_child(cp)
	return v

# ---------- düğme yardımcıları ----------
func _bas_ad(ad: String) -> void:
	var i := lig.satirlar().find(ad)
	if i < 0: return
	satir = i; eylem.emit("bas")

func _kay_ad(ad: String, yon: int) -> void:
	var i := lig.satirlar().find(ad)
	if i < 0: return
	satir = i; eylem.emit("geri" if yon < 0 else "ileri")

func _odak_ekle(b: Button, ad: String) -> void:
	if _odak.has(ad): return
	dugmeler.append(b); _odak.append(ad)

# klavye / oyun kolu: görünen düğmeler arasında gez
func adim(yon: int) -> void:
	if _odak.is_empty(): return
	var S := lig.satirlar()
	var j := _odak.find(_ozel) if _ozel != "" else (_odak.find(S[satir]) if satir < S.size() else -1)
	# son düğmenin altında okunacak yazı (tablo, fikstür) kaldıysa önce o kayar, sonra başa sarar
	if yon > 0 and j == _odak.size() - 1 and _sc and is_instance_valid(_sc) and _klavye:
		var once := _sc.scroll_vertical
		_sc.scroll_vertical += int(_sc.size.y * .7)
		if _sc.scroll_vertical > once: return
	j = 0 if j < 0 else posmod(j + yon, _odak.size())
	_odak_sec(j)

func odak_adi() -> String:   # seçili düğmenin adı
	if _ozel != "": return _ozel
	var S := lig.satirlar()
	return str(S[satir]) if satir < S.size() else ""
func odak_gecerli() -> bool: return _odak.has(odak_adi())
# ekran açılınca seçili düğme: kayıt yuvasında çalışan kariyer, seçimde ilk değer, bölümde açık alt sekme / ‹ Menü, yoksa ilk eylem
func _odak_ilk() -> void:
	if _odak.is_empty(): return
	var A: Array = ["Kariyer %d" % Kariyer.aktif()] if lig.secim else ["Lig", "Kupa", "Takımın"]
	if _kariyer() and sekme != "ana": A = ["@#" + lig.gorunum, "@geri"]
	for ad in A:
		if _odak.has(ad): _odak_sec(_odak.find(ad)); return
	for j in _odak.size():
		if not _odak[j] in ["Ana menü", "Lige dön"]: _odak_sec(j); return
	_odak_sec(0)
func deger_mi() -> bool: return odak_adi() in KAYAN   # sol / sağ değeri değiştirir; öbür düğmelerde komşuya geçer

# klavye / kol kullanılırken altta kısa tuş açıklaması
var kol := false
func _tus_seridi() -> Control:
	var p := PanelContainer.new(); var st := _kutu(KOYU, 0, 0); st.content_margin_left = 14; st.content_margin_right = 14; st.content_margin_top = 5; st.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", st)
	var t := _t("Yön / sol çubuk: gez, değer  ·  A: seç  ·  B: geri  ·  LB / RB: bölüm  ·  Sağ çubuk: kaydır", "D-pad / left stick: move, value  ·  A: select  ·  B: back  ·  LB / RB: section  ·  Right stick: scroll") if kol \
		else _t("Oklar: gez, değer  ·  Enter: seç  ·  Esc: geri  ·  Q / E: bölüm  ·  Page Up / Down: kaydır", "Arrows: move, value  ·  Enter: select  ·  Esc: back  ·  Q / E: section  ·  Page Up / Down: scroll")
	var l := _etiket(t, 15, Color.WHITE); l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l); return p

func _dugme(t: String, zemin: Color, yazi: Color, boy: int) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", boy)
	var st := _kutu(zemin, 8, 0); st.content_margin_left = 14; st.content_margin_right = 14
	if zemin == PANEL: st.border_color = CERCEVE; st.set_border_width_all(1)
	Renk.dugme(b, st, yazi, Color("#f3ead6") if zemin == PANEL else null)
	b.set_meta("st", st)
	return b

func _kart(baslik: String) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kart_kutu())
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); p.add_child(v)
	v.add_child(_serit(baslik))
	return p

func _kart_kutu() -> StyleBoxFlat:
	var st := _kutu(PANEL, 8, 0); st.border_color = CERCEVE; st.set_border_width_all(1)
	st.content_margin_bottom = 6
	return st

# seçili düğmeyi işaretle (klavye odağı): altın çerçeve
func ciz() -> void:
	var S := lig.satirlar()
	var sec: String = S[satir] if satir < S.size() else ""
	for i in dugmeler.size():
		var b: Button = dugmeler[i]
		if not is_instance_valid(b): continue
		var st: StyleBoxFlat = b.get_meta("st")
		var odak: bool = _odak[i] == (_ozel if _ozel != "" else sec) and _klavye
		var s2 := st.duplicate() as StyleBoxFlat
		if odak:   # altın çerçeve + koyu hale: açık, koyu ve turuncu düğmede de seçilir
			s2.border_color = Color("#f0b400"); s2.set_border_width_all(4); s2.shadow_color = Color("#10201f"); s2.shadow_size = 3
		b.add_theme_stylebox_override("normal", s2)
		if odak and _sc and is_instance_valid(_sc) and _sc.is_ancestor_of(b): _sc.ensure_control_visible.call_deferred(b)   # klavyeyle aşağıdaki düğmeye gelince kaydır

var kucuk := false   # küçük masaüstü penceresi (ana.gd _yerlesim); telefon ve tablette hep false: dokunmatik düzen değişmez
var _klavye := false   # odak çerçevesi yalnız klavye / kol kullanılınca görünür (dokunuşta gereksiz)
func klavye_kullan(k := false) -> bool:   # true: odak şimdi göründü (ilk tuş yalnız yeri gösterir, görünmeyen düğmeye basmaz)
	var ilk := not _klavye
	if ilk or kol != k: _klavye = true; kol = k; yenile()
	return ilk
func dokunuldu() -> void:   # dokunuş / fare: çerçeve kalkar
	if _klavye: _klavye = false; ciz()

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
			arka.add_theme_stylebox_override("panel", _kutu(SERIT, 3, 0))
			var dolu := Panel.new(); dolu.position = Vector2.ZERO; dolu.size = Vector2(80.0 * clampf(yet / 100.0, .03, 1.0), 10)
			dolu.add_theme_stylebox_override("panel", _kutu(YESIL_DOLGU if yet >= 70 else (ALTIN_DOLGU if yet >= 50 else KIRMIZI_DOLGU), 3, 0))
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
		var bl := _etiket("Sezon bitince karnesi buraya yazılır: sıra, puan, şampiyon, gol kralı ve maçın adamı.", 15, SOLUK)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_ic(bl))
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
	var alt: Control = null
	if dikey:   # dik telefon: sayılar ve yönetimin kararı üst satırda, adlar altında sarılır (12 sütun yan yana sığmıyor)
		p.remove_child(hb); var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 0); p.add_child(dv); dv.add_child(hb)
		alt = HFlowContainer.new(); alt.add_theme_constant_override("h_separation", 14); alt.add_theme_constant_override("v_separation", 0)
		if not baslik: dv.add_child(alt)
	for i in vals.size():
		if dikey and i in [8, 9, 10] and (baslik or str(vals[i]) == ""): continue
		var renk := ALTIN if baslik else YAZI
		if not baslik:
			if i == 1 and sampiyon: renk = ALTIN
			elif i == 7: renk = ALTIN
			elif i == 11: renk = KIRMIZI if str(vals[i]) == "Hedefin altında" else (YESIL if str(vals[i]) in ["Hedef tuttu", "Beklentinin üstü"] else SOLUK)
			elif i >= 8: renk = ALTIN if (i == 8 and sampiyon) else SOLUK
		var l := _etiket(str(vals[i]), 14 if baslik else 15, renk)
		if dikey and i in [8, 9, 10]:
			l.text = Dil.cevir(["Şampiyon", "Gol kralı", "Maçın adamı"][i - 8]) + ": " + Dil.cevir(str(vals[i])); l.add_theme_font_size_override("font_size", 14)
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; alt.add_child(l); continue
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
	elif g65 == "soyunma": v.add_child(_serit(Lig._hb("SOYUNMA ODASI  ·  %s  ·  %s sezonu", "DRESSING ROOM  ·  %s  ·  %s season") % [lig.lig_veri().ad, lig.sezon_adi()]))
	elif g65 == "scout": v.add_child(_serit(Lig._hb("SCOUT MERKEZİ  ·  %s  ·  %s sezonu", "SCOUTING  ·  %s  ·  %s season") % [lig.lig_veri().ad, lig.sezon_adi()]))
	elif g65 == "is": v.add_child(_serit(Lig._hb("İŞ HAYATI  ·  %s", "CAREER  ·  %s") % lig.sezon_adi()))
	elif g65 == "milli": v.add_child(_serit(Lig._hb("MİLLİ TAKIM  ·  %s", "NATIONAL TEAM  ·  %s") % (Dil.cevir(lig.milli_adi()) if Dil.en else lig.milli_adi())))
	else: v.add_child(_serit(bas % [lig.lig_veri().ad, lig.sezon_adi()]))
	var R := lig.soyunma_raporu() if g65 == "soyunma" else lig.scout_raporu() if g65 == "scout" else lig.is_raporu() if g65 == "is" else lig.gelisim_raporu() if g65 == "gelisim" else lig.sozlesme_raporu() if g65 == "sozlesme" else lig.arama_raporu() if g65 == "ara" else lig.milli_raporu() if g65 == "milli" else lig.kamp_raporu() if kamp else lig.arsiv_raporu() if arsiv else lig.kurul_raporu() if kurul else lig.transfer_raporu() if transfer else lig.altyapi_raporu() if altyapi else lig.haberler() if haber else lig.kulup_raporu() if kulup else lig.sezon_seyri() if seyir else (lig.rakip_raporu() if rakip else lig.istatistik())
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
		if i == 4 and harf != "": renk = YESIL if harf == "G" else (ALTIN if harf == "B" else KIRMIZI)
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
		if sira == 1: cizgi.color = ALTIN_DOLGU
		elif sira <= (Lig.KUME_N if alt else 4): cizgi.color = YESIL_DOLGU
		elif sira > n - 3 and not alt: cizgi.color = KIRMIZI_DOLGU
	if gec: cizgi.color = YESIL_DOLGU     # Milletler Kupası: gruptan çıkan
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
			for h in form: s += "[color=%s]%s[/color] " % [(YESIL if h == "G" else (ALTIN if h == "B" else KIRMIZI)).to_html(false).insert(0, "#"), Dil.harf(h)]
			rt.text = s + "[/center]"
			hb.add_child(rt); continue
		if k == 9 and not baslik: l.add_theme_color_override("font_color", ALTIN if biz else YAZI)
		hb.add_child(l)
	return p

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
	var dolu := ColorRect.new(); dolu.color = YESIL_DOLGU if g >= 60 else (ALTIN_DOLGU if g >= 40 else KIRMIZI_DOLGU)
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
	var td := ColorRect.new(); td.color = YESIL_DOLGU if t >= 60 else (ALTIN_DOLGU if t >= 40 else KIRMIZI_DOLGU); td.size_flags_horizontal = Control.SIZE_EXPAND_FILL; td.size_flags_stretch_ratio = t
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
	var l := _etiket(t, 14, ALTIN); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(l)   # uzun başlık dik ekranı taşırmasın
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
	var kr := Renk.kulup(t.c1, t.c2)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _kutu(kr[0], 0, 12))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16); p.add_child(hb)
	var yazi_renk: Color = kr[1]
	hb.add_child(_etiket(t.ad, 26, yazi_renk))
	var al := _etiket((Lig._hb("MİLLİ TAKIM  ·  %d dönemi  ·  ", "NATIONAL TEAM  ·  %d cycle  ·  ") % lig.mk_yil() if lig.mk_var() else "KUPA  ·  ") + K.ad + " · " + K.kita + ("  ·  " + lig.kupa_tur_adi(int(lig.kupa.tur)) if lig.kupa_var() and not lig.kupa.bitti and not lig.kupa.elendi else ""), 17, yazi_renk)
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL; al.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(al)
	return p

# 1923 Yolu: yolun adımları (geçilen ✓, sıradaki vurgulu, sonraki 9 rakip) ve son maçlar
func _yol_panel() -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _kutu(PANEL, 6, 0))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var ben: Array = lig.yol.ben if lig.yol_var() else (lig.yol_adaylar()[posmod(lig.kur_yol_takim, lig.yol_adaylar().size())])
	var i0 := int(lig.yol.get("i", 0)) if lig.yol_var() else 0
	v.add_child(_serit(_t("1923 YOLU  ·  %d/%d", "1923 ROAD  ·  %d/%d") % [mini(i0, Yol.TOPLAM), Yol.TOPLAM]))
	var k := 0
	for i in range(maxi(0, i0 - 2), mini(Yol.TOPLAM, i0 + 10)):
		var rk: Dictionary = lig.kupa_takim(Yol.rakip(lig.veri, ben, i))
		var zor: String = [_t("Kolay", "Easy"), _t("Orta", "Medium"), _t("Zor", "Hard")][Yol.zorluk(i)]
		v.add_child(_gol_satir(["✓" if i < i0 else ("»" if i == i0 else ""), Yol.mac_adi(i), Dil.cevir(str(rk.get("ad", "?"))), zor], k, false, i == i0)); k += 1
	var S: Array = lig.yol_son_satirlari() if lig.yol_var() else []
	if not S.is_empty():
		v.add_child(_serit(_t("SON MAÇLAR", "RECENT MATCHES")))
		k = 0
		for x in S:
			v.add_child(_gol_satir([str(x[0]), Dil.cevir(str(x[1])), str(x[2]), "✓" if x[3] else "✗"], k, false, false)); k += 1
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
			var sk := _etiket(m[1], 15, YAZI); sk.custom_minimum_size = Vector2(110, 0); sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
		draw_rect(Rect2(Vector2.ZERO, size), LigEkran.SATIR_B)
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
			draw_line(Vector2(sol, y), Vector2(sol + w, y), Color(0, 0, 0, .08), 1.0)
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
			draw_line(Vector2(xx, hy), Vector2(minf(xx + 8, sol + w), hy), Color(LigEkran.ALTIN_DOLGU, .55), 1.5); xx += 14
		# lider ve biz
		for kim in [["lider", Color(0, 0, 0, .35), 2.0], ["biz", Color("#1f6fb5"), 3.0]]:
			var L: Array = g.get(kim[0], [])
			if L.is_empty(): continue
			var pts := PackedVector2Array()
			for i in L.size(): pts.append(nokta.call(i + 1, int(L[i])))
			if pts.size() > 1: draw_polyline(pts, kim[1], kim[2], true)
			draw_circle(pts[pts.size() - 1], 4.5 if kim[0] == "biz" else 3.0, kim[1])
		# lejant: çizgi örneği + ad
		var lx := sol
		var ogeler: Array = [[Color("#1f6fb5"), Dil.cevir("Biz")]]
		if not (g.get("lider", []) as Array).is_empty(): ogeler.append([Color(0, 0, 0, .45), Dil.cevir("Lider") + ": " + str(g.lider_ad)])
		ogeler.append([Color(LigEkran.ALTIN_DOLGU, .8), Dil.cevir("Hedef")])
		for o in ogeler:
			draw_line(Vector2(lx, 11), Vector2(lx + 16, 11), o[0], 3.0)
			draw_string(yazi, Vector2(lx + 22, 16), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LigEkran.YAZI)
			lx += 22 + yazi.get_string_size(o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18
