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
func _oku(p: String) -> String: return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""
func _damgasiz() -> void:   # çalışan kayıt 1.9 öncesinden: yuva numarası yok
	for a in Kariyer.DOSYALAR:
		for e in ["", ".eski"]:
			var v = JSON.parse_string(_oku("user://" + a + e)) if FileAccess.file_exists("user://" + a + e) else null
			if v is Dictionary and v.has("yuva"): v.erase("yuva"); _yaz("user://" + a + e, JSON.stringify(v))
func _yuvalar() -> Array: return range(1, 11).map(func(n): return _oku(Kariyer.yuva_yolu(n, "km3-lig.json")))
func _erisim(p: String, ac: bool) -> void: FileAccess.set_unix_permissions(p, 420 if ac else 0)   # 0644 / 0000
func _temiz(L: Lig) -> void:
	_h(L.verileri_sil(), "temizlendi"); Kariyer._okunamayan.clear(); Kariyer._kurtarilan.clear(); Kariyer._yazilamayan.clear()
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
	# ---- denetçinin bulguları (#239) ----
	# 1) yeni kurulum: ilk dokunulan 5. yuva açılır; şu an açılamayan sağlam liste bozuk sayılmaz
	_temiz(L); L = _ac(); L.secim_ac(); L.yuva_ac(5); _h(Kariyer.aktif() == 5 and L.mesaj == "" and Kariyer.uyari() == "", "yeni kurulumda 5. yuva açılıyor: %d %s %s" % [Kariyer.aktif(), L.mesaj, Kariyer.uyari()])
	L.yeni_sezon(0, 0); L.haftayi_simule(); L.haftayi_simule(); L.kaydet(); _kur(L, 6, 1, 0, 1); var bes := _oku(Kariyer.BILGI)
	_erisim(Kariyer.BILGI, false); L = _ac()
	_h(L.kariyer_kilit and not FileAccess.file_exists(Kariyer.BILGI + ".bozuk"), "liste şu an açılamıyor: kilitli, dosya yerinde")
	L.secim = false; var sb := L.satirlar().find("SEZONA BAŞLA"); L.bas(sb); _h(sb >= 0 and not L.var_mi() and L.yeni_soruldu(), "kilitliyken yeni sezon önce soruyor")
	_erisim(Kariyer.BILGI, true); L = _ac(); _h(_oku(Kariyer.BILGI) == bes and not L.kariyer_kilit and Kariyer.aktif() == 6, "liste yeniden okununca aynı"); _temiz(L)
	# 2) on yuva dolu, çalışan dosya şu an açılamıyor: hiçbir şey yazılmaz
	L = _ac()
	for n in range(1, 11): _kur(L, n, 0, n, 2)
	L.secim_ac(); L.yuva_ac(4); L.haftayi_simule(); L.kaydet(); var dort := _kimlik(L); var ys := _yuvalar()
	_boz(""); _erisim(Lig.KAYIT, false); L = _ac(); _h(L.kariyer_kilit and _yuvalar() == ys and L.yuva_ozet(1).has("kulup"), "çalışan kayıt açılamıyorken kilitli, kartlar görünüyor")
	_erisim(Lig.KAYIT, true); Kariyer._okunamayan.clear(); L = _ac(); _h(_kimlik(L) == dort and Kariyer.aktif() == 4 and _yuvalar() == ys, "açılınca kendi yuvasında: " + _kimlik(L))
	# 3) on yuva dolu, damgasız kariyer hiçbirine benzemiyor: sorulur, iki basış, önceki kopya saklanır
	L.yeni_sezon(1, 3); L.haftayi_simule(); L.kaydet(); var yb := _kimlik(L); _damgasiz(); _boz(""); L = _ac(); L.secim_ac()
	_h(L.kariyer_kilit and L._yuva_sor and "on yuva" in L.mesaj or "all ten" in L.mesaj, "hangi yuva olduğu soruluyor: " + L.mesaj)
	L.yuva_ac(7); _h(L.kariyer_kilit and _yuvalar() == ys, "ilk basışta bir şey değişmiyor: " + L.mesaj)
	L.yuva_ac(7); _h(not L.kariyer_kilit and Kariyer.aktif() == 7 and _kimlik(L) == yb and _yuvalar() == ys, "ikinci basışta kariyer 7. yuvada " + _kimlik(L))
	L.kaydet(); L.secim_ac(); L.yuva_ac(1); var ys2 := _yuvalar(); ys2[6] = ys[6]
	_h(_oku(Kariyer.yuva_yolu(7, "km3-lig.json.bozuk")) == ys[6] and ys2 == ys, "7. yuvanın önceki kopyası saklı, öbürleri aynı")
	L.secim_ac(); L.yuva_ac(7); _h(_kimlik(L) == yb, "7. yuva yeniden açılıyor")
	# on yuva dolu, çalışan kariyer yok
	L.secim_ac(); L.yuva_ac(1); for a in Kariyer.DOSYALAR: Kariyer.kayit_sil("user://" + a)
	ys = _yuvalar(); _boz(""); L = _ac(); _h(Kariyer.aktif() == 1 and L.var_mi() and _yuvalar() == ys, "çalışan kariyer yokken 1. yuva açık, yuvalar aynı"); _temiz(L)
	# 4) aynı challenge iki yuvada: damgalıysa kendi yuvasına, damgasızsa boş yuvaya döner
	for dm in [true, false]:
		L = _ac(); L.secim_ac(); L.yuva_ac(1); L.challenge_basla(0); L.kaydet(); L.secim_ac(); L.yuva_ac(2); L.challenge_basla(0); L.haftayi_simule(); L.kaydet(); var iki := _kimlik(L)
		var bir := _oku(Kariyer.yuva_yolu(1, "km3-lig.json")); if not dm: _damgasiz()
		_boz(""); L = _ac(); _h(_kimlik(L) == iki and Kariyer.aktif() == 2 and _oku(Kariyer.yuva_yolu(1, "km3-lig.json")) == bir, "aynı challenge, damga %s: 2. yuvada, 1. yuva aynı" % dm); _temiz(L)
	# 5) yuva geçişi yarıda kesilmiş ve liste de kaybolmuş: iki kariyer de karışmadan duruyor
	L = _ac(); _kur(L, 1, 0, 0, 2); _kur(L, 2, 1, 1, 3); L.kupa_basla(str(Lig.KUPALAR[0].id), L.kupa_katilim(str(Lig.KUPALAR[0].id))[0]); L.kupa_kaydet()
	L.secim_ac(); L.yuva_ac(1); var k1 := _kimlik(L); L.secim_ac(); L.yuva_ac(2); var k2 := _kimlik(L); L.secim_ac(); L.yuva_ac(1); L.secim_ac(); L.yuva_ac(2); ys = _yuvalar()
	_yaz(Lig.KAYIT, ys[0]); _boz(""); L = _ac(); _h(Kariyer.aktif() == 1 and _kimlik(L) == k1 and L.kupa.is_empty() and _yuvalar() == ys, "yarım geçiş: 1. kariyer kendi dosyalarıyla " + _kimlik(L))
	L.secim_ac(); L.yuva_ac(2); _h(_kimlik(L) == k2 and not L.kupa.is_empty(), "yarım geçiş: 2. kariyer ve kupası duruyor"); _temiz(L)
	# 6) geçiş ligi silip kupaya gelmeden kesilmiş (hedef yuvada yalnız kupa var) ve liste kaybolmuş: lig yuvadan döner
	L = _ac(); _kur(L, 1, 0, 0, 2); L.kupa_basla(str(Lig.KUPALAR[0].id), L.kupa_katilim(str(Lig.KUPALAR[0].id))[0]); L.kupa_kaydet(); k1 = _kimlik(L)
	L.secim_ac(); L.yuva_ac(4); L.kupa_basla(str(Lig.KUPALAR[1].id), L.kupa_katilim(str(Lig.KUPALAR[1].id))[0]); L.kupa_kaydet(); L.secim_ac(); L.yuva_ac(1)
	L.secim_ac(); L.yuva_ac(4); L.secim_ac(); L.yuva_ac(1); Kariyer.kayit_sil(Lig.KAYIT); _boz(""); L = _ac()
	_h(Kariyer.aktif() == 1 and _kimlik(L) == k1 and not L.kupa.is_empty(), "lig dosyası silinmişken kesilen geçiş: 1. kariyer ligiyle döndü " + _kimlik(L))
	# ligi bırakıp kupaya devam eden: eski lig geri gelmez, kupa ilerlemesi durur
	L.secim_ac(); L.yuva_ac(4); L.secim_ac(); L.yuva_ac(1); L.d = {}; Kariyer.kayit_sil(Lig.KAYIT); L.kupa.deneme = 7; L.kupa_kaydet(); _boz(""); L = _ac()
	_h(Kariyer.aktif() == 1 and not L.var_mi() and int(L.kupa.get("deneme", 0)) == 7, "ligi bırakıp kupada ilerleyen kariyerde kupa aynı"); _temiz(L)
	print("SON-SONUC hata=%d" % hata); quit(1 if hata else 0)
