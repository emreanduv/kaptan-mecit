# REGRESYON: parca=4
# Geri dönüşsüz düğmelerin onayı birbirine geçmez (KM3): XDG_DATA_HOME=$(mktemp -d) godot --headless --path km3 -s dene/kol_onay_dene.gd [-- --parca=1/4]
# Her sıralı çift (on düğme) × kol, klavye, fare, dokunuş × (sonuna kadar / yarıda): birinciden sonra ikinciye TEK basış onu
# çalıştırmaz; kol ve klavyede soru açılır. Dokunuşta aynı satıra ikinci basış eskisi gibi çalışır. Onay süre, başka iş ve ekran
# değişimiyle düşer. Süre hiç dolmasın diye bekleyen onay ikinci basıştan önce tazelenir.
extends "res://dene/kol_gezinti_dene.gd"
const HEDEF := {"Ligi bırak": "kulup", "İstifa et": "kulup", "Kupayı bırak": "kupa", "Görevi bırak": "kupa", "Yolu bırak": "yol",
	"Kariyeri sil 1": "kariyer", "Kariyeri sil 2": "kariyer", "Bütün düzenlemeleri sil": "duzen", "Bu kulübü özgün haline döndür": "duzen", "MAÇI BIRAK": "mac"}
const ARAC := ["kol", "klavye", "fare", "dokunuş"]
const TEK := ["Bu kulübü özgün haline döndür", "MAÇI BIRAK"]   # fare / dokunuşta öteden beri tek basış
var L; var E
var taban := {}
var denenen := 0; var olmayan := 0
var ekr := ""

func _dene() -> void:
	a = load("res://ana.tscn").instantiate(); a._arg = {"dilsorma": "1", "tohum": "38"}
	root.add_child(a); await _kare(8)
	root.size = Vector2i(1280, 720); a._yerlesim(); await _kare(3)
	Dil.ayarla(false, false); a._dil_yaz(); a.menu_goster(true); L = a.lig; E = a.lig_ekran
	Engine.max_fps = 0; Engine.time_scale = .01   # arkadaki gösteri maçı işlemciyi yemesin
	L.sil(); L.kip = "kupa"; L.kupa_basla(Lig.KUPALAR[0].id, L.kupa_katilim(Lig.KUPALAR[0].id)[0])
	var kupa: Dictionary = L.kupa.duplicate(true); L.kupa = {}
	L.mk_basla(str(L.kupa_katilim("mil")[0][1])); var mk: Dictionary = L.mk.duplicate(true); L._mk_geri(); L.mk = {}
	L.kip = "yol"; L.yol_basla(L.yol_adaylar()[0]); L.kip = "lig"
	L.yeni_sezon(0, 3); L.haftayi_simule(); L.gorunum = "tablo"; L.mesaj = ""; L.secim = false
	taban[false] = _al(); taban[false].kupa = kupa; taban[true] = _al(); taban[true].mk = mk; taban[true].kupa = {}
	var parca := [1, 1]
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--parca="): parca = Array(x.trim_prefix("--parca=").split("/")).map(func(v): return int(v))
	var no := 0; var ilk := ""   # --ilk="İstifa et": yalnız o ilk düğme (kısa koşu)
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--ilk="): ilk = x.trim_prefix("--ilk=")
	for A in HEDEF:
		if ilk != "" and A != ilk: continue
		for da in ARAC:
			for tam in [true, false]:
				no += 1
				if no % int(parca[1]) != int(parca[0]) % int(parca[1]): continue
				for B in HEDEF:
					if A == B and tam: continue
					for db in ARAC: await _cift(A, da, tam, B, db)
	if parca[0] == 1 and ilk == "": await _dusme()
	print("denenen çift: ", denenen, "  ikinci düğme artık yok: ", olmayan)
	_h(ilk != "" or denenen > 2000 / int(parca[1]), "çok az çift denendi")
	bitti = true

var dosya := {}
func _yollar() -> Array:
	var r := [Yol.KAYIT, Kariyer.BILGI]
	for x in Kariyer.DOSYALAR: r.append_array(["user://" + x, "user://kariyer/1/" + x, "user://kariyer/2/" + x])
	return r
func _sifirla(milli: bool) -> void:
	if a.mola.sil_acik: a.mola.sil_kapat()
	a.duzen_ekran.visible = false
	if not a.M.demo: a.maci_birak()
	a.lig_goster(false); a.menu_goster(true); ekr = ""
	_koy(taban[milli])
	if not dosya.has(milli):   # kayıtlar bir kez gerçekten yazılır, sonra yalnız değişen dosya geri konur
		L.kaydet(); L.kupa_kaydet(); L.yol_kaydet()
		Kariyer.park(1, L.kariyer_ozet()); Kariyer.park(2, L.kariyer_ozet())
		dosya[milli] = {"_b": Kariyer._b.duplicate(true)}
		for p in _yollar(): dosya[milli][p] = FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else null
	else:
		for p in _yollar():
			var m = dosya[milli][p]
			if m == null:
				if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
			elif not FileAccess.file_exists(p) or FileAccess.get_file_as_string(p) != m: _yaz(p, m)
		Kariyer._b = dosya[milli]._b.duplicate(true)
	var t: Dictionary = L.veri.ligler[0].takimlar[0]
	if Duzen.bos_mu(): Duzen.takim_yaz(t, "Deneme Kulübü", "DNM", str(t.c1), str(t.c2), t.oy.map(func(o): return {"n": str(o.n), "no": int(o.no)}))
	await _kare(1)
func _git_ekran(ad: String) -> void:   # aynı ekrandaysa yerinde kalır; değilse oyuncunun yoluyla
	var e: String = HEDEF[ad]
	if e == ekr and (a.duzen_ekran.visible if e == "duzen" else (not a.M.demo if e == "mac" else E.visible)): return
	if a.duzen_ekran.visible: a.duzen_ekran.kapat()
	if not a.M.demo: a.maci_birak()
	a.lig_goster(false); a.menu_goster(true); ekr = e
	match e:
		"duzen": a.duzen_ac()
		"mac": a.basla(); a._seremoni_t = -1.0; a.menu_goster(true)
		"kariyer": a.lig_goster(true, true)
		_:
			L.kip = "lig" if e == "kulup" else e; a.lig_goster(true)
			if e == "kulup" and L.var_mi(): E.sekme_ac("kulup")
	await _kare(2)
func _bul(ad: String) -> Button:
	match HEDEF[ad]:
		"duzen": return _dugme([ad], a.duzen_ekran)
		"mac": return a.mola_dugmeler[8] if a.mola_panel.is_visible_in_tree() else null
	var j: int = E._odak.find(ad); return E.dugmeler[j] if j >= 0 and E.visible else null
func _var(ad: String) -> bool:   # silinecek şey yerinde mi
	match ad:
		"Ligi bırak": return L.var_mi()
		"İstifa et": return L.var_mi() and not L.issiz()
		"Kupayı bırak": return L.kupa_var()
		"Görevi bırak": return L.mk_var()
		"Yolu bırak": return L.yol_var()
		"Kariyeri sil 1", "Kariyeri sil 2": return FileAccess.file_exists("user://kariyer/%s/km3-lig.json" % ad.right(1))
		"MAÇI BIRAK": return not a.M.demo
	return not Duzen.bos_mu()
func _tikla(b: Button, arac: String) -> void:
	var sc: Node = b
	while sc and not sc is ScrollContainer: sc = sc.get_parent()
	if sc: sc.ensure_control_visible(b); await _kare(1)
	var p := _orta(b)
	if arac == "fare": _dokun(p)
	else:   # gerçek dokunuş: fare olayını motor kendisi üretir
		for v in [true, false]:
			var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = v; e.position = root.get_final_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
	await _kare(2)
func _basis(arac: String) -> void:
	if arac == "kol": await _kol_bas(JOY_BUTTON_A)
	else: await _tus_bas(KEY_ENTER)
func _bas_ad(ad: String, arac: String) -> void:   # tek basış
	var b := _bul(ad)
	if arac in ["fare", "dokunuş"]: await _tikla(b, arac); return
	if HEDEF[ad] in ["duzen", "mac"]: b.grab_focus()
	else: E.klavye_kullan(arac == "kol"); E._odak_sec(E._odak.find(ad))
	a._kol_kaydir(true); await _basis(arac)
func _tazele() -> void:   # bekleyen onay varsa süresi dolmasın
	if "_onay_son" in L: L._onay_son = Time.get_ticks_msec() + 4000
	if "_sil_son" in a.duzen_ekran and a.duzen_ekran._sil_son >= 0: a.duzen_ekran._sil_son = Time.get_ticks_msec() + 4000

func _cift(A: String, da: String, tam: bool, B: String, db: String) -> void:
	var ne := "%s (%s, %s) → %s (%s)" % [A, da, "tam" if tam else "yarım", B, db]
	var tus := da in ["kol", "klavye"]; var tus2 := db in ["kol", "klavye"]
	if (A == "Kupayı bırak" and B == "Görevi bırak") or (A == "Görevi bırak" and B == "Kupayı bırak"): return   # ikisi aynı anda olmaz
	if not tus2 and B in TEK: return
	await _sifirla("Görevi bırak" in [A, B]); await _git_ekran(A)
	if _bul(A) == null: _h(false, ne + ": ilk düğme yok"); return
	await _bas_ad(A, da)
	if tus:
		if not _soru_var() or not _var(A): _h(false, ne + ": ilk düğme sormadı"); return
		if tam:
			a.mola._sil_t -= 1.0; a._sil_perde.onay.grab_focus(); await _basis(da)
		elif da == "kol": await _kol_bas(JOY_BUTTON_B)
		else: await _tus_bas(KEY_ESCAPE)
	elif tam and not A in TEK: _h(_var(A), ne + ": ilk basış çalıştırdı"); _tazele(); await _bas_ad(A, da)
	if tam or (not tus and A in TEK): _h(not _var(A), ne + ": onaylanan iş yapılmadı")
	else: _h(_var(A), ne + ": yarıda bırakılan iş yapıldı")
	_h(not _soru_var(), ne + ": soru kapanmadı")
	await _git_ekran(B)
	if _bul(B) == null or not _var(B): olmayan += 1; return   # ilk iş ikinciyi de götürdü (ör. kariyer silindi)
	_tazele(); await _bas_ad(B, db); denenen += 1
	if A == B and not tus and not tus2: _h(not _var(B), ne + ": dokunuşun ikinci basışı çalışmadı"); return
	_h(_var(B), ne + ": SORMADAN ÇALIŞTI")
	if tus2: _h(_soru_var(), ne + ": soru açılmadı")

# bekleyen onay (fare) süre, başka iş, ekran değişimiyle düşer
func _dusme() -> void:
	for ad in ["Ligi bırak", "İstifa et", "Kupayı bırak", "Görevi bırak", "Yolu bırak", "Kariyeri sil 1", "Kariyeri sil 2"]:
		for yol in ["süre", "çık gir", "geri", "sekme", "değer", "kol gezinti", "başka satır"]:
			await _sifirla(ad == "Görevi bırak"); await _git_ekran(ad); await _bas_ad(ad, "fare")
			_h(L._onay_ad == ad and _var(ad), ad + ": ilk basış onay beklemedi")
			var g: String = HEDEF[ad]
			match yol:
				"süre": L._onay_son = Time.get_ticks_msec() - 1
				"çık gir": a.lig_goster(false); ekr = ""; await _git_ekran(ad)
				"geri": a.geri_tusu(); ekr = ""; await _git_ekran(ad)
				"sekme":
					if g != "kulup": continue
					E.sekme_ac("lig"); E.sekme_ac("kulup"); await _kare(2)
				"değer":
					if g != "kulup": continue
					L.kay(L.satirlar().find("Antrenman"), 1)
				"kol gezinti": await _kol_bas(JOY_BUTTON_DPAD_UP)
				"başka satır":
					if g != "kulup": continue
					L.bas(L.satirlar().find("SD'ye bırak")) if L.satirlar().has("SD'ye bırak") else L.bas(L.satirlar().find("Prim"))
			if yol != "süre": _h(L._onay_ad == "", "%s: %s onayı düşürmedi" % [ad, yol]); _tazele()
			await _bas_ad(ad, "fare"); _h(_var(ad), "%s: %s sonrası tek basış çalıştırdı" % [ad, yol]); denenen += 1
	var ad := "Bütün düzenlemeleri sil"; var D = a.duzen_ekran
	for yol in ["süre", "çık gir", "başka düğme", "tuş"]:
		await _sifirla(false); await _git_ekran(ad); await _bas_ad(ad, "fare"); _h(D._sil_son >= 0 and _var(ad), "düzenleme ilk basış")
		match yol:
			"süre": D._sil_son = Time.get_ticks_msec() - 1
			"çık gir": D.kapat(); a.duzen_ac(); await _kare(2)
			"başka düğme": await _tikla(D.sec_t._sag, "fare")
			"tuş": await _kol_bas(JOY_BUTTON_DPAD_UP); a._kol_kaydir(false)
		_tazele() if yol != "süre" else null
		await _bas_ad(ad, "fare"); _h(_var(ad), "düzenleme: %s sonrası tek basış sildi" % yol); denenen += 1
