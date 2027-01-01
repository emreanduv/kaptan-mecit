# Yuva listesi denemesi (1 Ocak 2027): godot --headless --path km3 -s dene/yuva_listesi_dene.gd
# user://kariyer/yuvalar.json bozulur ya da kaybolursa kariyerler diskteki dosyalardan yeniden listelenir, hiçbir kariyerin
# üstüne yazılmaz. Boş bir user:// ister (regresyon betiği verir); kayıt varsa hiçbir şeye dokunmadan durur.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if ok: print("  tamam  ", m)
	else: hata += 1; print("HATA ", m)
func _yaz(p: String, m: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(m); f.close()
func _g(p: String) -> String: return ProjectSettings.globalize_path(p)
func _ac() -> Lig:
	Kariyer._b = {}
	var L := Lig.new(JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json")))
	L.yukle(); return L
func _boz(nasil: String) -> void:
	for e in ["", ".tmp", ".eski"]:
		if FileAccess.file_exists(Kariyer.BILGI + e): DirAccess.remove_absolute(_g(Kariyer.BILGI + e))
	if nasil != "": _yaz(Kariyer.BILGI, nasil)
func _kur(L: Lig, n: int, lig: int, tk: int, hafta: int) -> void:
	L.secim_ac(); L.yuva_ac(n); L.kur_lig = lig; L.kur_takim = tk; L.yeni_sezon(lig, tk)
	for i in hafta: L.haftayi_simule()
	L.kaydet()
func _kimlik(L: Lig) -> String: return "%s|%s|%s" % [L.takim(L.biz()).ad, L.d.lig, L.d.hafta] if L.var_mi() else "yok"
# her yuvayı tek tek aç: diskteki kariyerlerin hepsi hâlâ oynanabiliyor mu
func _hepsi(L: Lig) -> Array:
	var r: Array = []
	for n in range(1, Kariyer.SAYI + 1):
		L.secim_ac()
		if L.yuva_ozet(n).is_empty(): continue
		L.yuva_ac(n); r.append(_kimlik(L))
	return r
func _init() -> void:
	for a in Kariyer.DOSYALAR:
		if FileAccess.file_exists("user://" + a): print("HATA user:// boş değil, dokunulmadı"); quit(1); return
	var L := _ac(); var K := {}
	for x in [[1, 0, 0, 2], [2, 1, 1, 1], [3, 0, 5, 3]]: _kur(L, x[0], x[1], x[2], x[3]); K[x[0]] = _kimlik(L)
	_h(Kariyer.aktif() == 3 and K.values().size() == 3, "üç kariyer kuruldu, çalışan 3. yuvada " + str(K))
	for nasil in ["{\"aktif\": 3, \"oz", ""]:
		var ad := "bozuk liste" if nasil != "" else "kayıp liste"
		_boz(nasil); L = _ac()
		_h(_kimlik(L) == K[3], ad + ": çalışan kariyer açık")
		L.secim_ac()
		_h(str(L.yuva_ozet(1).get("kulup", "")) == K[1].get_slice("|", 0) and str(L.yuva_ozet(2).get("kulup", "")) == K[2].get_slice("|", 0), ad + ": kariyerler kendi yuvasında listede")
		var B := _hepsi(L)
		for n in K: _h(B.has(K[n]), ad + ": %d. kariyer duruyor %s %s" % [n, K[n], str(B)])
		L.secim_ac(); L.yuva_ac(3)
		if _kimlik(L) != K[3]:   # yeni kod 3'e geri koyar; koymadıysa sonraki tur anlamsız
			_h(false, ad + ": 3. kariyer 3. yuvada değil " + _kimlik(L)); break
	# çalışan kariyerin eski kopyası bir yuvada: aynı yuvaya döner, ikinci bir kart çıkmaz
	L.haftayi_simule(); L.haftayi_simule(); var yeni := _kimlik(L); _boz("{"); L = _ac(); L.secim_ac()
	_h(Kariyer.aktif() == 3 and _kimlik(L) == yeni, "ilerlemiş kariyer kendi yuvasını buldu " + yeni)
	_h(range(1, 11).filter(func(n): return not L.yuva_ozet(n).is_empty()).size() == 3, "fazladan kart yok")
	_h(Kariyer.uyari() != "", "söyleniyor: " + Kariyer.uyari()); L.yuva_ac(3); L.kaydet(); _h(Kariyer.uyari() == "", "kayıttan sonra uyarı kalktı")
	_h(FileAccess.file_exists(Kariyer.BILGI + ".bozuk"), "bozuk liste saklandı")
	# çalışan kariyer silinmiş, öbürleri duruyor: 1. yuva çalışan sanılmaz
	L.secim_ac(); L.yuva_sil(3); L.yuva_sil(3); _boz(""); L = _ac(); var B := _hepsi(L)
	_h(B == [K[1], K[2]], "çalışan kariyer yokken öbürleri duruyor " + str(B))
	# on yuva da dolu, çalışan kariyer aynı
	for n in range(3, 11): _kur(L, n, 0, n, 1)
	L.secim_ac(); L.yuva_ac(1); L.secim_ac(); L.yuva_ac(10); var on := _hepsi(L); L.secim_ac(); L.yuva_ac(10)
	_boz("x"); L = _ac(); _h(on.size() == 10 and _hepsi(L) == on, "on yuva doluyken hepsi aynı sırada duruyor")
	# bir yuvanın dosyası da bozuk: bozuk dosya silinmez, öbürleri etkilenmez
	L.secim_ac(); L.yuva_ac(1); var y4 := Kariyer.yuva_yolu(4, "km3-lig.json"); _yaz(y4, "{\"bo"); _boz(""); L = _ac(); L.secim_ac()
	_h(FileAccess.file_exists(y4 + ".bozuk") and str(L.yuva_ozet(5).get("kulup", "")) == str(on[4]).get_slice("|", 0), "bozuk yuva saklandı, öbürleri listede")
	_h(L.verileri_sil() and not DirAccess.get_files_at(Kariyer.DIZIN).has("yuvalar.json.bozuk") and not FileAccess.file_exists(y4 + ".bozuk") and not _ac().yuva_var(), "Verilerimi sil saklananları da sildi")
	print("SON-SONUC hata=%d" % hata); quit(1 if hata else 0)
