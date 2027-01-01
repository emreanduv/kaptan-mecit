# Kayıt güvenliği denemesi (1 Ocak 2027; CBM 4.35.1'in karşılığı): godot --headless --path km3 -s dene/kayit_guvenli_dene.gd
# Oynanan kariyer, kupa, milli görev ve 1923 Yolu yarıda kesilen yazmadan, bozuk dosyadan ve yazılamayan diskten sonra kaybolmaz;
# silinen kariyer yedekten geri gelmez. Boş bir user:// ister (regresyon betiği verir); kayıt varsa hiçbir şeye dokunmadan durur.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if ok: print("  tamam  ", m)
	else: hata += 1; print("HATA ", m)
func _yaz(p: String, m: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(m); f.close()
func _g(p: String) -> String: return ProjectSettings.globalize_path(p)
func _tasi(a: String, b: String) -> void: DirAccess.rename_absolute(_g(a), _g(b))
func _ac() -> Lig:
	Kariyer._b = {}
	var L := Lig.new(JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json")))
	L.yukle(); return L
func _init() -> void:
	for a in Kariyer.DOSYALAR + ["km3-yol.json"]:
		if FileAccess.file_exists("user://" + a): print("HATA user:// boş değil, dokunulmadı"); quit(1); return
	var L := _ac(); L.kur_lig = 0; L.kur_takim = 0; L.yeni_sezon(0, 0)
	for i in 3: L.haftayi_simule()
	var h := int(L.d.hafta); var tam := FileAccess.get_file_as_string(Lig.KAYIT)
	_h(h == 3 and tam.length() > 1000, "üç hafta oynandı, kayıt %d bayt" % tam.length())
	var eski := FileAccess.get_file_as_string(Lig.KAYIT + ".eski")
	_h(JSON.parse_string(eski) is Dictionary, "önceki tam kayıt yanında duruyor"); _h(Kariyer.uyari() == "", "sorun yokken uyarı yok")
	# 1) ana dosya yarım: önceki tam kayıt açılır, söylenir, sonraki kayıtla uyarı kalkar
	_yaz(Lig.KAYIT, tam.left(tam.length() / 2)); L = _ac()
	_h(L.var_mi() and int(L.d.get("hafta", -1)) >= h - 1, "yarım kayıttan sonra kariyer duruyor (hafta %s)" % str(L.d.get("hafta", "yok")))
	_h("önceki tam kayıt" in Kariyer.uyari() or "previous full save" in Kariyer.uyari(), "önceki kayda dönüldüğü söyleniyor: " + Kariyer.uyari() + str(Kariyer._kurtarilan))
	_h(FileAccess.file_exists(Lig.KAYIT + ".bozuk"), "yarım dosya .bozuk adıyla duruyor")
	while int(L.d.hafta) < h: L.haftayi_simule()
	L.kaydet(); _h(Kariyer.uyari() == "", "başarılı kayıttan sonra uyarı kalktı")
	# 2) ad değiştirme arasında kesildi: ana dosya yok, .tmp tam ve yeni
	L.haftayi_simule(); var yeni := FileAccess.get_file_as_string(Lig.KAYIT)
	_tasi(Lig.KAYIT, Lig.KAYIT + ".tmp"); L = _ac()
	_h(int(L.d.get("hafta", -1)) == h + 1 and FileAccess.get_file_as_string(Lig.KAYIT) == yeni, "yarım kalan ad değiştirme tamamlandı, hafta kaybı yok")
	# 3) .tmp yarım, ana dosya sağlam
	_yaz(Lig.KAYIT + ".tmp", yeni.left(500)); L = _ac()
	_h(int(L.d.get("hafta", -1)) == h + 1, "yarım .tmp sağlam kaydı bozmuyor")
	# 4) yazılamıyor (dolu disk gibi: .tmp yerinde klasör): dosya sağlam, uyarı var; yer açılınca kendiliğinden yazılır
	DirAccess.remove_absolute(_g(Lig.KAYIT + ".tmp")); DirAccess.make_dir_absolute(Lig.KAYIT + ".tmp")
	L.haftayi_simule(); _h(FileAccess.get_file_as_string(Lig.KAYIT) == yeni, "yazılamayınca eldeki kayıt bozulmadı")
	_h("yazılamadı" in Kariyer.uyari() or "Could not save" in Kariyer.uyari(), "yazılamadığı söyleniyor")
	DirAccess.remove_absolute(_g(Lig.KAYIT + ".tmp")); L.kaydet(); _h(Kariyer.uyari() == "" and int(_ac().d.hafta) == h + 2, "yer açılınca kaydedildi, uyarı kalktı")
	# 3b) web: dosya bellekte yazıldı ama tarayıcı deposuna geçmedi
	Kariyer.web_durum = 2; _h("kapatıp aç" in Kariyer.uyari() or "reopen" in Kariyer.uyari(), "web'de kopan depo söyleniyor"); Kariyer.web_durum = 1; _h("yazılamadı" in Kariyer.uyari() or "Could not save" in Kariyer.uyari(), "web'de dolu depo söyleniyor")
	Kariyer.web_durum = 0; _h(Kariyer.uyari() == "", "depoya yazılınca uyarı kalkıyor")
	# 4b) yazılamazken oynandı, yer açıldı, oyuncu hemen yuva değiştirdi: son haftalar gitmez (denetçi, #238)
	DirAccess.make_dir_absolute(Lig.KAYIT + ".tmp"); L = _ac(); L.haftayi_simule(); L.haftayi_simule()
	L.secim_ac(); L.yuva_ac(2); _h(Kariyer.aktif() == 1 and L.secim and L.mesaj != "", "yazılamıyorken yuva değişmiyor, söyleniyor: " + L.mesaj)
	DirAccess.remove_absolute(_g(Lig.KAYIT + ".tmp")); L.yuva_ac(2); _h(Kariyer.aktif() == 2, "yer açılınca yuva değişti")
	L = _ac(); L.secim_ac(); L.yuva_ac(1); _h(int(L.d.get("hafta", -1)) == h + 4, "kaydedilemeden oynanan haftalar duruyor (hafta %s)" % str(L.d.get("hafta", "yok")))
	# 4c) kupa da aynı: kupa yazılamıyorsa geçilmez
	L.kupa_basla(str(Lig.KUPALAR[0].id), L.kupa_katilim(str(Lig.KUPALAR[0].id))[0]); L.kupa_kaydet(); DirAccess.make_dir_absolute(Lig.KUPA_KAYIT + ".tmp")
	L.secim_ac(); L.yuva_ac(2); _h(Kariyer.aktif() == 1, "kupa yazılamıyorken yuva değişmiyor")
	DirAccess.remove_absolute(_g(Lig.KUPA_KAYIT + ".tmp")); L.kupa = {}; L.kupa_kaydet()
	# 4d) kayıt açılamıyor (geçici): yeni kariyer önce sorar
	L = _ac(); L.d = {}; L.kip = "lig"; Kariyer._okunamayan[Lig.KAYIT] = true; var sb := L.satirlar().find("SEZONA BAŞLA")
	L.bas(sb); _h(not L.var_mi() and L.mesaj != "", "açılamayan kayıtta yeni kariyer önce soruyor: " + L.mesaj)
	L.bas(sb); _h(L.var_mi(), "ikinci basışta başlıyor"); L = _ac(); _h(int(L.d.get("hafta", -1)) == h + 4, "diskteki kariyere dokunulmadı")
	# 4e) kupa dosyası o an okunamıyor: reddedilen yuva değişimi sağlam milli görevi değiştirmez (denetçi, #238 ikinci tur)
	L = _ac(); L.mk_basla(str(L.veri.ligler[L._lig_i("mt")].takimlar[0].id)); L.mk.faz = "turnuva"; L.mk_kaydet(); var mt := FileAccess.get_file_as_string(Lig.MILLI_KAYIT)
	L = _ac(); _h(str(L.mk.faz) == "cagri", "kupa yokken milli görev kadro çağrısına döner (bellekte)"); Kariyer._okunamayan[Lig.KUPA_KAYIT] = true
	L.secim_ac(); L.yuva_ac(2); _h(Kariyer.aktif() == 1 and FileAccess.get_file_as_string(Lig.MILLI_KAYIT) == mt, "kupa okunamıyorken yuva değişmiyor, milli görev dosyası aynı")
	Kariyer._okunamayan.clear(); L = _ac(); L.mk = {}; L.mk_kaydet()
	# 4f) soru ekrandan çıkınca unutulur: dönünce yeniden sorar
	L = _ac(); L.d = {}; L.kip = "lig"; Kariyer._okunamayan[Lig.KAYIT] = true; L.bas(sb); L.mesaj = ""   # ana.gd ekran kapanınca mesajı siler
	L.bas(sb); _h(not L.var_mi() and L.mesaj != "", "ekrandan çıkıp dönünce yeniden soruyor"); Kariyer._okunamayan.clear(); L = _ac()
	# 5) kupa, milli görev, 1923 Yolu, düzenlemeler aynı korumada
	var ben := ["%s" % L.veri.ligler[0].id, "%s" % L.veri.ligler[0].takimlar[0].id]
	L = _ac(); L.yol_basla(ben); L.yol_kaydet(); L.yol_kaydet(); L.kupa_basla(str(Lig.KUPALAR[0].id), L.kupa_katilim(str(Lig.KUPALAR[0].id))[0]); L.kupa_kaydet(); L.kupa_kaydet(); var kp := FileAccess.get_file_as_string(Lig.KUPA_KAYIT)
	_yaz(Lig.KUPA_KAYIT, kp.left(kp.length() / 2)); _h(kp.length() > 200 and _ac().kupa_var(), "kupa yarım kayıttan döndü")
	L = _ac(); L.mk_basla(str(L.veri.ligler[L._lig_i("mt")].takimlar[0].id)); L.mk_kaydet(); L.mk_kaydet()
	Duzen.d.l["x"] = "Deneme"; Duzen.kaydet(); Duzen.kaydet()
	for p in [Yol.KAYIT, Lig.MILLI_KAYIT, Duzen.KAYIT]:
		_h(FileAccess.file_exists(p), p + " yazıldı"); _yaz(p, FileAccess.get_file_as_string(p).left(20))
	L = _ac(); Duzen.yukle()
	_h(L.yol_var(), "1923 Yolu yarım kayıttan döndü"); _h(L.mk_var(), "milli görev yarım kayıttan döndü"); _h(str(Duzen.d.l.get("x", "")) == "Deneme", "düzenlemeler yarım kayıttan döndü")
	# 6) boş yuvaya geçince ve silince önceki kariyer yedekten geri gelmez
	L.kaydet(); L.kaydet(); L.secim_ac(); L.yuva_ac(2); _h(Kariyer.aktif() == 2 and not _ac().var_mi(), "boş yuvada önceki kariyer belirmiyor")
	L = _ac(); L.yuva_ac(1); L = _ac(); _h(int(L.d.get("hafta", -1)) == h + 4, "1. yuva olduğu gibi döndü")
	L.kaydet(); L.kaydet(); L.sil(); _h(not _ac().var_mi(), "bırakılan lig geri gelmiyor")
	L = _ac(); L.yeni_sezon(0, 1); L.kaydet(); L.kaydet(); _h(L.verileri_sil(), "Verilerimi sil tamam")
	var kalan: Array = Array(DirAccess.get_files_at("user://")).filter(func(a): return a.begins_with("km3-") and not a.ends_with(".cfg"))
	_h(kalan.is_empty() and not _ac().var_mi(), "Verilerimi sil yan kopyaları da sildi " + str(kalan))
	# 7) iki kopya da bozuk: kariyer açılmaz ama dosya silinmez ve söylenir
	_yaz(Lig.KAYIT, "{\"yarım"); _yaz(Lig.KAYIT + ".eski", ""); L = _ac()
	_h(not L.var_mi() and Kariyer.uyari() != "" and FileAccess.file_exists(Lig.KAYIT + ".bozuk"), "açılamayan dosya saklandı ve söylendi")
	print("SON-SONUC hata=%d" % hata); quit(1 if hata else 0)
