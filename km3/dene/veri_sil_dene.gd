# Verilerimi sil sorusu (KM3): XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/veri_sil_dene.gd
# Gerçek dokunuş, tuş ve kol olaylarıyla: art arda hızlı dokunuş silmez; soru ne gider / ne kalır yazar (TR/EN); odak Vazgeç'te;
# onay yalnız bekleme bittikten sonra BAŞLAYAN basışla; Esc / B / geri tuşu / Vazgeç hiçbir dosyaya dokunmaz; süren maç silinen
# kaydı geri yazamaz; Tam Sürüm ve düzenlenen adlar kalır; düğmeler telefonda en az 44 nokta; kolla uçtan uca ulaşılır; VR aynı kurallarla.
extends SceneTree
var hata := 0
var a: Node
var bitti := false
const DOSYALAR := ["user://km3-lig.json", "user://km3-kupa.json", "user://km3-ayar.cfg", "user://kariyer/2/km3-lig.json"]
const KALAN := ["user://km3-tam.cfg", "user://duzen.json"]

func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)
func _kare(n := 3) -> void:
	for i in n: await process_frame
func _sn(s: float) -> void:
	var t := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < t: await process_frame

func _initialize() -> void:
	if OS.get_environment("XDG_DATA_HOME") == "":   # gerçek kayıtlar silinmesin
		print("XDG_DATA_HOME gerekli"); print("SON-SONUC hata=1"); quit(1); return
	await _dene()
	if bitti: bitti = false; await _gezinti()
	_h(bitti, "deneme yarıda kesildi")
	print("veri_sil_dene hata=", hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata else 0)

# ---------- girdi ----------
func _dugme(metinler: Array, kok: Node = null) -> Button:   # görünen düğme
	for b: Button in (kok if kok else a).find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text in metinler: return b
	return null
func _orta(b: Control) -> Vector2: return b.get_global_transform_with_canvas() * (b.size / 2)
func _fare(p: Vector2, bas: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = bas; e.position = p; e.global_position = p
	if bas: e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)
func _dokun(p: Vector2) -> void:
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true)
	_fare(p, true); _fare(p, false)
func _tus(k: Key, bas: bool) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = bas; root.push_input(e, true)
func _kol(k: JoyButton, bas: bool) -> void:
	var e := InputEventJoypadButton.new(); e.button_index = k; e.pressed = bas; e.pressure = 1.0 if bas else 0.0; root.push_input(e, true)
func _kol_bas(k: JoyButton) -> void:
	_kol(k, true); await _kare(); _kol(k, false); await _kare()

# ---------- kayıtlar ----------
func _yaz(p: String, t: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p.get_base_dir()))
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(t); f.close()
func _kur() -> void:   # dolu bir oyuncu cihazı
	var L = a.lig
	L.yeni_sezon(0, 1); L.haftayi_simule(); L.kaydet()
	L.kupa = {"id": "deneme"}; L.kupa_kaydet(); L.kupa = {}
	var c := ConfigFile.new(); c.set_value("ayar", "dil", "en" if Dil.en else "tr"); c.set_value("ses", "muzik", false); c.save("user://km3-ayar.cfg")
	_yaz(DOSYALAR[3], "{}")
	_yaz(KALAN[1], "{\"deneme\":1}")
	TamSurum.alindi = true; c = ConfigFile.new(); c.set_value("tam", "deneme", 1); c.save(KALAN[0])
func _ozet(D: Array) -> Dictionary:
	var o := {}
	for p in D: o[p] = FileAccess.get_md5(p) if FileAccess.file_exists(p) else ""
	return o
func _dolu(ne: String, o: Dictionary) -> void:
	for p in o: _h(o[p] != "" and FileAccess.file_exists(p) and FileAccess.get_md5(p) == o[p], "%s: %s değişti ya da silindi" % [ne, p])
func _silinmis(ne: String) -> void:
	for p in DOSYALAR: _h(not FileAccess.file_exists(p), "%s: %s duruyor" % [ne, p])
	_h(a.lig.d.is_empty() and a.lig.kupa.is_empty(), ne + ": kariyer bellekte duruyor")

const SIL := ["Verilerimi sil", "Delete my data"]
func _soru_ac(ekran: String) -> Vector2:   # dokunulan yer
	if ekran == "yardim": a.yardim_goster(true)
	else: a.ayar_goster(true)
	await _kare()
	var b := _dugme(SIL)
	_h(b != null, ekran + ": Verilerimi sil düğmesi yok")
	if b:
		var sc: Node = b.get_parent()
		while sc and not (sc is ScrollContainer): sc = sc.get_parent()
		if sc: sc.ensure_control_visible(b); await _kare()
		var yer := _orta(b)
		_dokun(yer); await _kare()
		return yer
	return Vector2.ZERO

func _dene() -> void:
	a = load("res://ana.tscn").instantiate(); a._arg = {"dilsorma": "1", "tohum": "38"}
	root.add_child(a); await _kare(8)
	Dil.ayarla(false, false); a.menu_goster(true); await _kare()
	varsayilan = _ayarlar()
	_kur(); _ayar_boz()
	var hepsi := _ozet(DOSYALAR + KALAN); var kalan := _ozet(KALAN)

	# 1) art arda hızlı dokunuş: aynı yere, sonra çıkan her düğmeye
	for ekran in ["ayar", "yardim"]:
		var yer := await _soru_ac(ekran)
		for i in 12:
			_dokun(yer); await _sn(.1)
			var on := _dugme(["Evet, sil"])
			if on: _dokun(_orta(on))
			await _sn(.05)
		_dolu(ekran + " hızlı dokunuş", hepsi)
		if not _soru_var(): _h(false, ekran + ": hızlı dokunuştan sonra soru ekranda değil"); return
		_dokun(_orta(_dugme(["Vazgeç"], a._sil_perde))); await _kare()
		_h(not _soru_var(), "Vazgeç soruyu kapatmadı")
		_dolu(ekran + " Vazgeç", hepsi)
		a.yardim_goster(false); a.ayar_goster(false); await _kare()

	# 2) metin, odak, düğme boyu; TR/EN ve telefon ölçüleri
	a.olcek_sec = "oto"; a.olcek_uygula(false)   # telefonda Ekran ölçeği satırı yok
	a.mola.sil_web = true   # en uzun metin sığmalı
	for en in [false, true]:
		Dil.ayarla(en, false)
		for boy in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
			a._arg["css"] = "%dx%d" % [boy.x, boy.y]; root.size = boy; a._yerlesim(); await _kare(4)
			await _soru_ac("ayar")
			var ad := "%s %s" % ["EN" if en else "TR", boy]
			if not _soru_var(): _h(false, ad + ": soru yok"); continue
			var t := ""
			for l: Label in a._sil_perde.find_children("*", "Label", true, false): t += l.text + "\n"
			for k in (["Will be deleted", "careers", "settings", "Will stay", "Full Version", "Classic"] if en else ["Silinecek", "kariyerlerin", "ayarların", "Kalacak", "Tam Sürüm", "Klasik"]): _h(t.contains(k), ad + ": metinde yok: " + k)
			if en: _h(Dil.cevir(t) == t and not t.contains("Tam "), ad + ": yarım çeviri")
			var v := _dugme(["Cancel" if en else "Vazgeç"], a._sil_perde); var o := _dugme(["Yes, delete" if en else "Evet, sil"], a._sil_perde)
			_h(v != null and o != null, ad + ": düğmeler yok")
			if v == null or o == null: continue
			_h(root.gui_get_focus_owner() == v, ad + ": odak Vazgeç'te değil")
			var kat := root.get_final_transform().get_scale()
			var ek := Rect2(Vector2.ZERO, root.get_visible_rect().size)
			for b: Button in [v, o]:
				_h(b.size.x * kat.x >= 44 and b.size.y * kat.y >= 44, ad + ": düğme küçük %s" % (b.size * kat))
				_h(ek.encloses(b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)), ad + ": düğme ekran dışında")
			_h(ek.encloses(a._sil_perde.find_children("*", "PanelContainer", true, false)[0].get_global_rect()), ad + ": soru ekrana sığmıyor")
			_h(a.geri_tusu() == "sil" and not _soru_var(), ad + ": geri tuşu soruyu kapatmadı")
			var g := _dugme(SIL)
			_h(g != null and g.size.y * kat.y >= 44, ad + ": Ayarlar'daki düğme 44 noktadan kısa")
			a.ayar_goster(false); a.yardim_goster(true); await _kare(4); g = _dugme(SIL)
			_h(g != null and g.size.y * kat.y >= 44, ad + ": Yardım'daki düğme 44 noktadan kısa")
			a.yardim_goster(false)
	Dil.ayarla(false, false); a._arg.erase("css"); root.size = Vector2i(1280, 720); a._yerlesim(); await _kare(4)
	_dolu("sorular", hepsi)
	a.mola.sil_web = false; _h(not " ".join(a.mola.sil_metni()).contains("Klasik"), "web dışında Klasik notu var")

	# 3) basış beklerken başladı, bekleme bitince bırakıldı: silmez; Esc ve Enter vazgeçer
	await _soru_ac("ayar")
	var on := _dugme(["Evet, sil"], a._sil_perde)
	_fare(_orta(on), true); await _sn(1.0); _fare(_orta(on), false); await _kare()
	_dolu("eski basış", hepsi); _h(_soru_var(), "eski basış soruyu kapattı")
	_tus(KEY_ESCAPE, true); _tus(KEY_ESCAPE, false); await _kare()
	_h(not _soru_var() and a.ayar_acik, "Esc soruyu kapatmadı ya da Ayarlar'ı da kapattı")
	await _soru_ac("ayar"); await _sn(.8)
	_tus(KEY_ENTER, true); await _kare(); _tus(KEY_ENTER, false); await _kare()
	_h(not _soru_var(), "Enter öne seçili Vazgeç'i çalıştırmadı")
	_dolu("Esc / Enter", hepsi)
	a.ayar_goster(false); await _kare()

	a._dil_yaz()
	# 3b) kolla ana menüden Ayarlar'a, oradan soruya; B, B ile geri
	_h(await _kolla_odakla(["Ayarlar"]), "kolla ana menüde Ayarlar'a gidilemedi")
	await _kol_bas(JOY_BUTTON_A); _h(a.ayar_acik, "kolla Ayarlar açılmadı")
	_h(await _kolla_odakla(SIL), "kolla Ayarlar'da Verilerimi sil düğmesine gidilemedi")
	await _kol_bas(JOY_BUTTON_A); _h(_soru_var(), "kolla Ayarlar'da soru açılmadı")
	await _kol_bas(JOY_BUTTON_B); _h(not _soru_var() and a.ayar_acik, "B soruyu kapatmadı ya da Ayarlar'ı da kapattı")
	await _kol_bas(JOY_BUTTON_B); _h(not a.ayar_acik, "B Ayarlar'ı kapatmadı")
	_dolu("kolla Ayarlar", hepsi)

	# 4) hızlı maçta moladan: vazgeç → maç durur, devam eder; kolla baştan sona sil → maç biter, hiçbir şey geri yazılmaz
	a.basla(); await _kare(4)
	var mac = a.M
	_ayar_boz()
	a.menu_goster(true); a.yardim_goster(true); await _kare()
	for tur in 2:
		_h(await _kolla_odakla(SIL), "kolla Verilerimi sil düğmesine gidilemedi")
		var gor := root.gui_get_focus_owner()
		if gor: _h(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(gor.get_global_rect()), "kolla gidilen düğme ekran dışında")
		await _kol_bas(JOY_BUTTON_A)
		if not _soru_var(): _h(false, "kolla soru açılmadı"); return
		if tur == 0:
			await _kol_bas(JOY_BUTTON_B)
			_h(not _soru_var() and a.yardim_acik and a.M == mac, "B soruyu kapatmadı ya da arkadakini de kapattı")
			_h(root.gui_get_focus_owner() == _dugme(SIL), "vazgeçince odak düğmeye dönmedi")
			_dolu("kol B", hepsi)
	await _kol_bas(JOY_BUTTON_DPAD_UP); await _kol_bas(JOY_BUTTON_DPAD_DOWN)
	_h(a._sil_perde.is_ancestor_of(root.gui_get_focus_owner()), "odak sorunun dışına çıktı")
	await _kol_bas(JOY_BUTTON_DPAD_RIGHT)
	_h(root.gui_get_focus_owner() == _dugme(["Evet, sil"], a._sil_perde), "kolla onaya gidilemedi")
	await _sn(.8); await _kol_bas(JOY_BUTTON_A)
	_silinmis("kolla onay"); _dolu("kolla onay", kalan)
	_h(TamSurum.alindi, "Tam Sürüm bellekte gitti")
	_varsayilan_mi("süren maçta")
	_h(_dugme(["Tamam"], a._sil_perde) != null, "sonuç yazılmadı")
	await _kol_bas(JOY_BUTTON_A)
	_h(not _soru_var(), "sonuç kapanmadı")
	_h(a.M != mac and a.M.demo and a.menu_acik and a.menu.visible, "süren maç bitmedi / ana menüye dönülmedi")
	a.menu_goster(false)
	for i in 40: a._adim(); a.mola.rehber(2.0, 0)
	_silinmis("maçtan sonra")
	a.menu_goster(true); await _kare()

	# 5) lig ve 1923 Yolu maçı bitmişken (sonucu işlenmeyi bekliyor) sil: sonuç kaydı geri getirmez
	for tur in ["lig", "yol"]:
		_kur(); a.muzik_acik = false
		if tur == "lig": a.lig_mac_basla()
		else:
			a.lig.yol = {"ben": ["tr", 0], "i": 0}; a.lig_maci = true; a.kupa_maci = true; a.yol_maci = true; a.basla()
		await _kare(3)
		_h(a.lig_maci and not a.M.demo, tur + " maçı başlamadı")
		a.menu_goster(true); a._son_t = -1.0; a._seremoni_t = -1.0; a._devre_t = -1.0
		await _soru_ac("yardim")
		a.M.state = "over"; a._lig_bitis = 4.4; await _sn(.9)
		_h(_soru_var() and a.lig_maci, tur + ": soru açıkken maç sonucu işlendi")
		_dokun(_orta(_dugme(["Evet, sil"], a._sil_perde))); await _kare()
		_silinmis(tur + " maçı")
		_h(not a.lig_maci and not a.kupa_maci and not a.yol_maci and a.M.demo, tur + ": maç bitmedi")
		a.mola.sil_kapat(); a._lig_bitir(); await _sn(.3)
		_silinmis(tur + " sonucu"); _h(not FileAccess.file_exists(Yol.KAYIT), tur + ": yol kaydı geri yazıldı")
		_dolu(tur, kalan)

	# 6) Ayarlar'da değişiklik varken sil → "Kaydetmeden çık" eski ayarları geri yazmaz
	_kur(); _ayar_boz()
	a.ayar_goster(true); a.mola.kay(13, 1); a._ayar_yaz(); await _soru_sil()
	a.ayar_kapat_iste(); a._ayar_geri_al(); a.ayar_goster(false)
	_silinmis("Ayarlar"); _varsayilan_mi("Ayarlar'da")

	# 7) VR: aynı kurallar (sol X açar; çubukla sil seçilir; A / tetik; B vazgeçer)
	_kur(); hepsi = _ozet(DOSYALAR + KALAN)
	var V = load("res://vr/vr.gd").new(); V.ana = a
	a.yardim_goster(true)
	for i in 5: V._sol_bas("ax_button")
	_h(a.mola.sil_acik, "VR: soru açılmadı")
	a.mola.sil_sec = 1; V._sag_bas("ax_button"); V._sag_bas("trigger_click"); _dolu("VR hızlı", hepsi)
	_h(V._sil_yazi().contains("Tam Sürüm") and V._sil_yazi().contains("»  Evet, sil"), "VR metni")
	V._sag_bas("by_button"); _h(not a.mola.sil_acik, "VR: B kapatmadı")
	V._sol_bas("ax_button"); await _sn(.8); V._sag_bas("ax_button")
	_h(not a.mola.sil_acik, "VR: öne seçili Vazgeç kapatmadı"); _dolu("VR Vazgeç", hepsi)
	V._sol_bas("ax_button"); a.mola.sil_sec = 1; await _sn(.8); V._sag_bas("ax_button")
	_silinmis("VR onay"); _dolu("VR onay", kalan)
	V._sag_bas("ax_button"); _h(not a.mola.sil_acik, "VR: sonuç kapanmadı")
	V.free()
	bitti = true

# ---------- ayarlar: hepsi tek tek varsayılana döner ----------
var varsayilan := {}
func _ayarlar() -> Dictionary:
	return {"müzik": a.muzik_acik, "efekt": a.ses.acik, "spiker": a.spiker.acik, "canlı tablo": a.canli_acik, "grafik": a.grafik_sec,
		"3B çözünürlük": a.get_viewport().scaling_3d_scale, "gölge": a.gunes.shadow_enabled, "ölçek": a.olcek_sec, "ölçek (pencere)": root.content_scale_size, "izleme": a.izle_kip}
func _ayar_boz() -> void:
	a.muzik_acik = false; a.ses.acik = false; a.spiker.acik = false; a.canli_acik = false; a.izle_ayarla(1)
	a.grafik_sec = "dusuk"; a.grafik_uygula(false); a.olcek_sec = "800x600"; a.olcek_uygula(false)
	var s := _ayarlar()
	for k in s: _h(s[k] != varsayilan[k], "deneme kurulumu: %s bozulmadı" % k)
func _varsayilan_mi(ne: String) -> void:
	var s := _ayarlar()
	for k in s: _h(s[k] == varsayilan[k], "%s silince %s varsayılana dönmedi: %s" % [ne, k, s[k]])

# ---------- kol: A ile açılan her ekrandan B ile çıkılır ----------
func _ekran() -> String:
	if _soru_var(): return "silme sorusu"
	if a._cikis_kutu and a._cikis_kutu.visible: return "çıkış sorusu"
	if a.yardim_panel.is_visible_in_tree(): return "yardım"
	if a.ayar_panel.is_visible_in_tree(): return "Ayarlar sorusu" if a._ayar_soru.visible else "Ayarlar"
	if a.duzen_ekran.is_visible_in_tree(): return "Düzenleme"
	if a.lig_ekran.is_visible_in_tree(): return "kariyerler" if a.lig.secim else "lig " + a.lig.kip + "/" + a.lig_ekran.sekme + "/" + a.lig.gorunum
	if a.mola_panel.is_visible_in_tree(): return "mola"
	if a.menu.is_visible_in_tree(): return "ana menü"
	return "maç" if not a.menu_acik else "BOŞ"
func _kok(mola: bool) -> void:
	if a.mola.sil_acik: a.mola.sil_kapat()
	a.yardim_goster(false); a.duzen_ekran.visible = false
	if a.ayar_acik: a._ayar_geri_al(); a.ayar_goster(false)
	Dil.ayarla(false, false); a._dil_yaz()
	if mola:
		if a.M.demo: a.basla()
	elif not a.M.demo: a.maci_birak()
	a.lig_goster(false); a.menu_goster(true); await _kare(2)
func _dugmeler() -> Array:   # ekrandaki, kolla basılabilir düğmeler
	var R: Array = []
	var kap: Node = a._sil_perde if _soru_var() else a
	for b: BaseButton in kap.find_children("*", "BaseButton", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL: R.append(b)
	return R
func _bas(i: int) -> void:
	var D := _dugmeler()
	if i >= D.size(): return
	D[i].grab_focus(); await _kol_bas(JOY_BUTTON_A)
func _b_ile_cik(ne: String) -> void:   # her B bir ekran kapatır; kökte (ana menü / maç) biter
	var gecen: Array = [_ekran()]
	while not gecen[-1] in ["ana menü", "maç"]:
		if gecen[-1] == "Ayarlar sorusu": (a._ayar_soru.get_child(2) as Button).grab_focus(); await _kol_bas(JOY_BUTTON_A)   # Kaydetmeden çık (B yalnız soruyu kapatır)
		else: await _kol_bas(JOY_BUTTON_B)
		if _ekran() in gecen or gecen.size() > 5: _h(false, "%s: B çıkarmadı %s → %s" % [ne, gecen, _ekran()]); return
		gecen.append(_ekran())
func _gezinti() -> void:
	a._sil_perde = null; a.lig.sil(); a.mola.sil_web = false
	if a.lig.yuva_var(): _h(false, "gezinti boş cihazda başlamadı")
	var bulunan := {}
	for mola in [false, true]:
		var sira: Array = [[]]
		while not sira.is_empty():
			var yol: Array = sira.pop_front()
			await _kok(mola)
			for i in yol: await _bas(i)
			var ben := _ekran(); var n := _dugmeler().size()
			for i in n:
				await _kok(mola)
				for j in yol: await _bas(j)
				if _ekran() != ben or i >= _dugmeler().size(): continue
				var t: String = str(_dugmeler()[i].get("text"))
				if t in ["Bize yaz"]: continue   # posta uygulamasını açar, oyun ekranı değil
				await _bas(i)
				var yeni := _ekran()
				_h(yeni != "BOŞ", "%s › %s: boş ekran" % [ben, t])
				if yeni == "maç":   # maçta B şuttur; çıkış Start (mola)
					bulunan["maç"] = true
					if ben != "mola": a._seremoni_t = -1.0; await _kol_bas(JOY_BUTTON_START); _h(_ekran() == "mola", "maçta Start mola açmadı: " + _ekran())
					continue
				if not bulunan.has(yeni) and yeni != "ana menü": sira.append(yol + [i])
				bulunan[yeni] = true
				await _b_ile_cik("%s › %s" % [ben, t])
	for e in ["Ayarlar", "yardım", "Düzenleme", "silme sorusu", "mola", "maç"]: _h(bulunan.has(e), "gezintide açılmayan ekran: " + e)
	_h(bulunan.keys().any(func(e): return e.begins_with("lig ")), "gezintide lig ekranı açılmadı")
	# Ayarlar'da değişiklik: B sorar (Kaydet öne seçili), ikinci B yalnız soruyu kapatır: çift basış değişikliği kaybettirmez; Esc de öyle
	await _kok(false); a.ayar_goster(true); a._kol_kaydir(true); var once: bool = a.ses.acik; a.mola.kay(13, 1); a._ayar_yaz()
	await _kol_bas(JOY_BUTTON_B); _h(_ekran() == "Ayarlar sorusu" and root.gui_get_focus_owner() == a._ayar_soru.get_child(1), "B değişiklikte sormadı")
	await _kol_bas(JOY_BUTTON_B); var od := root.gui_get_focus_owner()
	_h(_ekran() == "Ayarlar" and a.ses.acik != once and a._ayar_degisti() and a._ayar_kaydet.is_visible_in_tree(), "ikinci B değişikliği kaybettirdi ya da Ayarlar'a dönmedi: " + _ekran())
	_h(od != null and od.is_visible_in_tree(), "soru kapanınca odak kayboldu")
	for beklenen in ["Ayarlar sorusu", "Ayarlar"]:
		_tus(KEY_ESCAPE, true); await _kare(); _tus(KEY_ESCAPE, false); await _kare(); _h(_ekran() == beklenen and a.ses.acik != once, "Esc: %s beklenirdi, %s" % [beklenen, _ekran()])
	await _kol_bas(JOY_BUTTON_B)
	await _b_ile_cik("Ayarlar sorusu"); _h(a.ses.acik == once, "kaydetmeden çıkınca değişiklik kaldı")
	# lig ekranının bütün bölümleri, kupa ve yol kurulumu, KARİYERLER, maç raporu
	a.lig.yeni_sezon(0, 1); a.lig.haftayi_simule()
	for s in a.lig_ekran.SEKMELER:
		for g in a.lig_ekran.ALT[s[0]]:
			await _kok(false); a.lig_goster(true)
			if not a.lig_ekran._alt_var(g): continue
			a.lig_ekran.sekme = s[0]; a.lig.gorunum = g[0]; a.lig_ekran.yenile(); await _kare()
			_h(_ekran() == "lig lig/%s/%s" % [s[0], g[0]], "bölüm açılmadı: %s %s" % [s[0], _ekran()])
			await _kol_bas(JOY_BUTTON_B); _h(_ekran() == "lig lig/ana/tablo", "B bölümden lig menüsüne dönmedi: " + _ekran())
			await _b_ile_cik("lig " + g[0])
	await _kok(false); await _ac_metin("Lig · Kupalar"); _h(_ekran() == "kariyerler", "KARİYERLER açılmadı: " + _ekran()); await _b_ile_cik("kariyerler")
	for k in ["kupa", "yol"]:
		await _kok(false); a.lig.kip = k; a.lig_goster(true); await _kare(); _h(_ekran().begins_with("lig " + k), k + " açılmadı"); await _b_ile_cik(k); a.lig.kip = "lig"
	await _kok(false); a.lig_goster(true); a.son_rapor = "RAPOR"; a.rapor_goster(); await _kare()
	_h(_ekran() == "yardım", "rapor açılmadı"); await _b_ile_cik("maç raporu")
	print("A ile açılan ekranlar: ", bulunan.keys())
	bitti = true
func _ac_metin(t: String) -> void:
	var b := _dugme([t]); b.grab_focus(); await _kol_bas(JOY_BUTTON_A)

func _soru_var() -> bool: return a.get("_sil_perde") != null and a._sil_perde.is_visible_in_tree()
func _soru_sil() -> void:
	_dokun(_orta(_dugme(SIL, a.ayar_panel))); await _sn(.8)
	_dokun(_orta(_dugme(["Evet, sil"], a._sil_perde))); await _kare(); a.mola.sil_kapat()
const YON := {JOY_BUTTON_DPAD_DOWN: SIDE_BOTTOM, JOY_BUTTON_DPAD_UP: SIDE_TOP, JOY_BUTTON_DPAD_LEFT: SIDE_LEFT, JOY_BUTTON_DPAD_RIGHT: SIDE_RIGHT}
func _kolla_odakla(metinler: Array) -> bool:   # yalnız yön tuşlarıyla: her adımda en kısa yolun ilk tuşu gerçekten basılır
	for adim in 40:
		var o := root.gui_get_focus_owner()
		if o is Button and o.text in metinler: return true
		if o == null: await _kol_bas(JOY_BUTTON_DPAD_DOWN); continue
		var gor := {o: true}; var sira := [[o, -1]]; var tus := -1
		while not sira.is_empty() and tus < 0:
			var x: Array = sira.pop_front()
			for k in YON:
				var n: Control = x[0].find_valid_focus_neighbor(YON[k])
				if n == null or gor.has(n): continue
				gor[n] = true; var ilk: int = k if x[1] < 0 else x[1]
				if n is Button and n.text in metinler: tus = ilk; break
				sira.append([n, ilk])
		if tus < 0: return false
		await _kol_bas(tus)
	return false
