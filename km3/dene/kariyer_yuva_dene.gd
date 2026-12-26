# Kariyer yuvaları denemesi (19 Ara 2026, Emre: "new game & load game geçişi olmalı"): godot --headless --path km3 -s dene/kariyer_yuva_dene.gd
# 1. yuvada bir kariyer kur ve iki hafta oyna; KARİYERLER ekranından boş 2. yuvaya geç: yeni kariyer kurulumu açılır,
# başka lig ve kulüple kariyer kur, bir hafta oyna. 1. yuvaya dön: ligi, kulübü, haftası, puanı aynen geri gelir;
# 2. yuvanın özeti kartta durur. Sil iki dokunuşla (ilki yalnız sorar). Kupa yuvası. Çalışan yuvayı silmek kurulumu açar.
# Verilerimi sil bütün yuvaları siler. Ekran: on kart (26 Ara 2026: 3 → 10), dolu kartta Sil; satır metinleri TR/EN boş değil.
# ChatGPT incelemesi (PR #53) sonrası: kupa kariyerinden boş yuvaya geçince lig kurulumu; tek bekleyen silme onayı;
# yuva kaydedilemezse (disk dolu) hiçbir şey değişmez; yarıda kalan geçiş açılışta tamamlanır. Deneme oyuncunun gerçek
# kayıtlarına dokunmaz: başta kenara alır, sonda geri koyar (doğrudan çalıştırılsa da).
# İkinci tur (#72): kilitli açılışta kurtarılan kupa kariyeri, çalışan yuva silinemezse kartın kalması, yalnız .tmp'den
# kurtarma ve ikinci kesinti, kilitliyken Verilerimi sil.
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _bas(L: Lig, ad: String) -> String:
	var i := L.satirlar().find(ad)
	_h(i >= 0, "satır yok: " + ad + " " + str(L.satirlar()))
	return L.bas(i) if i >= 0 else ""

const YEDEK := ".dene-yedek"
func _yollar() -> Array:
	var y: Array = []
	for a in Kariyer.DOSYALAR:
		for e in ["", ".tmp", ".eski"]: y.append("user://" + a + e)   # yarım kalmış yazımların kopyaları da korunur
	y.append(Kariyer.DIZIN)
	return y
func _var(p: String) -> bool: return FileAccess.file_exists(p) or DirAccess.dir_exists_absolute(p)
func _tasi(a: String, b: String) -> bool:
	if not _var(a): return true
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(b)) == OK
func _sil_agac(p: String) -> void:
	if DirAccess.dir_exists_absolute(p):
		for alt in DirAccess.get_directories_at(p): _sil_agac(p + "/" + alt)
		for f in DirAccess.get_files_at(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p + "/" + f))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	elif FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
# gerçek kayıtları kenara al; önceki bir denemeden kalmış yedek varsa ya da taşıma olmazsa hiçbir şeye dokunmadan durur
func _yedekle() -> bool:
	for p in _yollar():
		if _var(p + YEDEK):
			print("HATA eski deneme yedeği duruyor, kayıtlara dokunulmadı: " + p + YEDEK); return false
	var tasinan: Array = []
	for p in _yollar():
		if not _tasi(p, p + YEDEK):
			for q in tasinan: _tasi(q + YEDEK, q)
			print("HATA kayıt kenara alınamadı, deneme durdu: " + p); return false
		tasinan.append(p)
	return true
func _geri_koy() -> void:
	for p in _yollar():
		if not _var(p + YEDEK): _sil_agac(p); continue   # deneme öncesi yoktu
		_sil_agac(p)
		if not _tasi(p + YEDEK, p): print("HATA kayıt geri konamadı: " + p + YEDEK); hata += 1
	Kariyer._b = {}

func _init() -> void:
	if not _yedekle():
		print("kariyer_yuva_dene hata=1"); quit(1); return
	var veri: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://veri/takimlar.json"))
	TamSurum.magaza = ""
	Kariyer.hepsini_sil()
	var L := Lig.new(veri); L.sil()
	_h(not L.yuva_var(), "boş başlangıçta yuva var sayıldı")
	# 1. yuva: ilk lig, 3. kulüp; iki hafta
	L.yeni_sezon(0, 3)
	L.hafta_bitir(); L.hafta_bitir()
	var oz1 := L.kariyer_ozet()
	_h(str(oz1.kulup) == str(veri.ligler[0].takimlar[3].ad), "özet kulübü yanlış")
	_h(int(oz1.hafta) == 3, "özet haftası 3 değil: %s" % oz1.hafta)
	var puan1 := int(oz1.puan); var sira1 := int(oz1.sira)
	# KARİYERLER ekranı
	L.secim_ac()
	var bek: Array = ["Kariyer 1", "Kariyeri sil 1"]
	for yn in range(2, Kariyer.SAYI + 1): bek.append("Kariyer %d" % yn)
	bek.append("Ana menü")
	_h(Kariyer.SAYI == 10, "yuva sayısı 10 değil (CBM ile eşit, Issue #112)")
	_h(L.satirlar() == bek, "satırlar: " + str(L.satirlar()))
	for en in [false, true]:
		Dil.en = en
		for i in L.satirlar().size(): _h(L.satir_metni(i).strip_edges() != "", "boş satır metni %d" % i)
	Dil.en = false
	_h(L.yuva_eylem_adi(1) == "Devam et" and L.yuva_eylem_adi(2) == "Yeni kariyer", "eylem adları")
	# ekran: on kart, Sil yalnız dolu kartta
	var E := LigEkran.new(L); root.add_child(E); E.visible = true
	for dk in [false, true]:
		E.dikey = dk; E.yenile()
		var ad: Array = E._odak.duplicate()
		_h(ad.has("Kariyer 1") and ad.has("Kariyer 2") and ad.has("Kariyer 3") and ad.has("Kariyer 10") and ad.has("Kariyeri sil 1") and not ad.has("Kariyeri sil 2") and not ad.has("Kariyeri sil 10"), "ekran düğmeleri: " + str(ad))
	# boş 2. yuvaya geç: kurulum
	L.kur_lig = 1; L.kur_takim = 2
	_bas(L, "Kariyer 2")
	_h(not L.secim and not L.var_mi(), "boş yuvada kurulum açılmadı")
	_h(Kariyer.aktif() == 2, "aktif yuva 2 değil")
	_h(L.satirlar().has("Kariyerler"), "kurulumda Kariyerler satırı yok")
	_bas(L, "SEZONA BAŞLA")
	_h(L.var_mi() and int(L.d.lig) == 1, "2. yuvada kariyer kurulmadı")
	var ad2 := str(L.takim(L.biz()).ad)
	L.hafta_bitir()
	# 1. yuvaya dön
	L.secim_ac()
	_h(str(L.yuva_ozet(1).kulup) == str(oz1.kulup), "1. yuvanın özeti kayboldu")
	_bas(L, "Kariyer 1")
	_h(L.var_mi() and int(L.d.lig) == 0 and int(L.d.takim) == 3 and int(L.d.hafta) == 2, "1. yuva geri gelmedi: %s" % [[L.d.get("lig"), L.d.get("takim"), L.d.get("hafta")]])
	var oz1b := L.kariyer_ozet()
	_h(int(oz1b.puan) == puan1 and int(oz1b.sira) == sira1, "puan/sıra değişti")
	_h(L.kip == "lig", "kip lig değil")
	# yeniden açılış: diskten okunur (oyun kapanıp açılmış gibi)
	Kariyer._b = {}   # bellekteki kopya değil disk okunsun
	var L2 := Lig.new(veri)
	_h(L2.var_mi() and int(L2.d.takim) == 3, "yeniden açılışta çalışan kariyer yok")
	_h(str(L2.yuva_ozet(2).kulup) == ad2 and int(L2.yuva_ozet(2).hafta) == 2, "2. yuvanın özeti diskte yok: " + str(L2.yuva_ozet(2)))
	# 2. yuvayı sil: ilk dokunuş sorar
	L.secim_ac()
	_bas(L, "Kariyeri sil 2")
	_h(not L.yuva_ozet(2).is_empty() and L.mesaj.begins_with("Emin misin"), "silme ilk dokunuşta oldu")
	_bas(L, "Kariyeri sil 2")
	_h(L.yuva_ozet(2).is_empty(), "2. yuva silinmedi")
	_h(L.var_mi(), "çalışan kariyer de silindi")
	# kupa yuvası: 3. yuvada kupa
	_bas(L, "Kariyer 3")
	L.kip = "kupa"; L.kur_kupa = 0; L.kur_kupa_takim = 0
	_bas(L, "KUPAYA BAŞLA")
	_h(L.kupa_var(), "kupa başlamadı")
	L.secim_ac()
	_h(str(L.yuva_ozet(3).get("tur", "")) == "kupa" and L.yuva_metni(3) != "", "kupa özeti yok")
	_bas(L, "Kariyer 1")
	_h(L.var_mi() and not L.kupa_var() and L.kip == "lig", "1. yuvaya kupa sızdı")
	L.secim_ac(); _bas(L, "Kariyer 3")
	_h(L.kupa_var() and L.kip == "kupa", "kupa yuvası geri gelmedi")
	# kupa kariyerinden boş yuvaya: lig kurulumu açılır (kip kupada kalmaz)
	L.secim_ac(); _bas(L, "Kariyer 2")
	_h(not L.secim and not L.var_mi() and L.kip == "lig", "boş yuvada kip lig değil: " + L.kip)
	L.secim_ac(); _bas(L, "Kariyer 3")
	_h(L.kupa_var() and L.kip == "kupa", "kupa yuvası ikinci kez geri gelmedi")
	# tek bekleyen silme onayı: Sil 1 → Sil 3 → Sil 1 hiçbir şeyi silmez
	L.secim_ac(); _bas(L, "Kariyeri sil 1"); _bas(L, "Kariyeri sil 3"); _bas(L, "Kariyeri sil 1")
	_h(not L.yuva_ozet(1).is_empty() and not L.yuva_ozet(3).is_empty(), "çapraz dokunuş kariyer sildi")
	# çalışan yuvayı sil
	L.secim_ac(); _bas(L, "Kariyeri sil 3"); _bas(L, "Kariyeri sil 3")
	_h(not L.kupa_var() and L.yuva_ozet(3).is_empty(), "çalışan yuva silinmedi")
	_bas(L, "Kariyer 3")
	_h(not L.secim and not L.var_mi(), "boş çalışan yuvada kurulum yok")
	# yuva kaydedilemezse (disk dolu gibi): yuva değişmez, çalışan kariyer yerinde
	L.secim_ac(); _bas(L, "Kariyer 1")
	_h(L.var_mi() and int(L.d.takim) == 3, "1. yuva açılmadı")
	var engel := Kariyer.DIZIN + "/1/km3-lig.json.tmp"
	DirAccess.make_dir_recursive_absolute(engel)   # .tmp yerine klasör: dosya yazılamaz
	L.secim_ac(); _bas(L, "Kariyer 3")
	_h(Kariyer.aktif() == 1 and L.var_mi() and int(L.d.takim) == 3 and L.secim and L.mesaj != "", "kayıt başarısızken yuva değişti")
	_h(FileAccess.file_exists("user://km3-lig.json"), "kayıt başarısızken çalışan kariyer silindi")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel))
	# yarıda kalan geçiş: açılışta tamamlanır, karışık kayıt kalmaz
	_bas(L, "Kariyer 3")
	_h(Kariyer.aktif() == 3 and not L.var_mi(), "3. yuvaya geçilmedi")
	var b := Kariyer._bilgi().duplicate(true); b.gecis = 1; Kariyer._yaz(b)
	var f := FileAccess.open("user://km3-lig.json", FileAccess.WRITE); f.store_string("{yarim"); f.close()
	Kariyer._b = {}   # uygulama kapanıp açılmış gibi: geçiş işareti diskten okunur
	var L4 := Lig.new(veri)
	_h(Kariyer.aktif() == 1 and not Kariyer._bilgi().has("gecis") and L4.var_mi() and int(L4.d.takim) == 3, "yarıda kalan geçiş tamamlanmadı")
	# kalıcı kopyalama hatası: geçiş tamamlanamazsa hiçbir şey yüklenmez ve yazılmaz, kilit; engel kalkınca tamamlanır
	L = L4
	var oz1c := L.kariyer_ozet()
	L.secim_ac(); _bas(L, "Kariyer 3")
	_h(Kariyer.aktif() == 3, "3. yuvaya ikinci kez geçilmedi")
	var b2 := Kariyer._bilgi().duplicate(true); b2.gecis = 1; Kariyer._yaz(b2)
	var engel2 := "user://km3-lig.json.tmp"
	DirAccess.make_dir_recursive_absolute(engel2)
	Kariyer._b = {}
	var L5 := Lig.new(veri)
	_h(L5.kariyer_kilit and not L5.var_mi() and L5.secim and L5.mesaj != "", "kalıcı hatada kilit yok")
	var lig_once := FileAccess.get_file_as_string("user://km3-lig.json")
	L5.kaydet(); L5.kupa_kaydet(); L5.mk_kaydet(); L5.sil()
	_h(FileAccess.get_file_as_string("user://km3-lig.json") == lig_once, "kilitliyken kayıt yazıldı")
	_bas(L5, "Kariyer 2")
	_h(L5.kariyer_kilit and Kariyer.gecis_var(), "kilit engel dururken kalktı")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel2))
	_bas(L5, "Kariyer 1")
	_h(not L5.kariyer_kilit and Kariyer.aktif() == 1 and not Kariyer.gecis_var() and L5.var_mi() and int(L5.d.takim) == 3, "engel kalkınca geçiş tamamlanmadı")
	_h(str(L5.kariyer_ozet().get("kulup", "")) == str(oz1c.get("kulup", "")), "kilit sonrası kariyer değişti")
	L = L5
	# yuvalar.json yazımı yarıda kaldı (yalnız .tmp ya da .eski var): bilgi kaybolmaz
	var bilgi := FileAccess.get_file_as_string(Kariyer.BILGI)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(Kariyer.BILGI), ProjectSettings.globalize_path(Kariyer.BILGI + ".eski"))
	Kariyer._b = {}
	_h(Kariyer.aktif() == 1, "yuvalar.json .eski'den okunmadı")
	_h(JSON.stringify(Kariyer._bilgi()) == JSON.stringify(JsonOku.metin(bilgi)), ".eski içeriği farklı")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(Kariyer.BILGI + ".eski"), ProjectSettings.globalize_path(Kariyer.BILGI))
	# yuvalar.json yazılamazsa bellekteki kopya değişmez (bellek ve disk ayrışmaz)
	var engel3 := Kariyer.BILGI + ".tmp"
	DirAccess.make_dir_recursive_absolute(engel3)
	var b3 := Kariyer._bilgi().duplicate(true); b3.aktif = 2
	_h(not Kariyer._yaz(b3) and Kariyer.aktif() == 1, "yazılamayan bilgi belleğe geçti")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel3))
	# ekran kapanıp açılınca eski silme onayı geçmez
	L.secim_ac(); _bas(L, "Kariyeri sil 1"); L.secim_ac(); _bas(L, "Kariyeri sil 1")
	_h(not L.yuva_ozet(1).is_empty(), "ekran yeniden açılınca eski onay sildi")
	# ChatGPT incelemesi #72 ikinci tur: kilitli açılışta kurtarılan kupa kariyeri boş sanılmaz (özet yenilenir)
	L.secim_ac(); _bas(L, "Kariyer 2")
	_h(Kariyer.aktif() == 2 and not L.var_mi(), "boş 2. yuvaya geçilmedi")
	L.kip = "kupa"; L.kur_kupa = 0; L.kur_kupa_takim = 0
	_bas(L, "KUPAYA BAŞLA")
	_h(L.kupa_var(), "2. yuvada kupa başlamadı")
	L.secim_ac(); _bas(L, "Kariyer 3")
	_h(Kariyer.aktif() == 3 and not L.kupa_var(), "3. yuvaya geçilmedi")
	var b4 := Kariyer._bilgi().duplicate(true); b4.gecis = 2; Kariyer._yaz(b4)
	var engel4 := "user://km3-kupa.json.tmp"
	DirAccess.make_dir_recursive_absolute(engel4)
	Kariyer._b = {}
	var L6 := Lig.new(veri)
	_h(L6.kariyer_kilit, "kupa geçişinde kilit yok")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel4))
	_bas(L6, "Kariyer 2")
	_h(not L6.kariyer_kilit and Kariyer.aktif() == 2 and L6.kupa_var() and L6.kip == "kupa" and not L6.secim, "kurtarılan kupa kariyeri boş sanıldı: kip=%s kupa=%s" % [L6.kip, L6.kupa_var()])
	# çalışan yuvanın silinmesi yarıda kalırsa kariyer ve Sil düğmesi durur
	L6.secim_ac()
	DirAccess.make_dir_recursive_absolute(engel3)   # yuvalar.json yazılamaz: Kariyer.sil başarısız
	_bas(L6, "Kariyeri sil 2"); _bas(L6, "Kariyeri sil 2")
	_h(L6.kupa_var() and L6.satirlar().has("Kariyeri sil 2"), "silme başarısızken çalışan kariyer ya da Sil düğmesi gitti")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel3))
	_bas(L6, "Kariyeri sil 2"); _bas(L6, "Kariyeri sil 2")
	_h(not L6.kupa_var() and L6.yuva_ozet(2).is_empty(), "engel kalkınca çalışan yuva silinmedi")
	L = L6
	L.secim_ac(); _bas(L, "Kariyer 1")
	_h(Kariyer.aktif() == 1 and L.var_mi() and int(L.d.takim) == 3, "1. yuvaya dönülmedi")
	# yuvalar.json yalnız .tmp'de (yeni, geçişli) ve .eski'de (eski): .tmp okunur ve ana dosyaya taşınır; ikinci kesintide
	# (yeni yazım .tmp'yi kesti) geçiş işareti kaybolmaz
	var eskiB := Kariyer._bilgi().duplicate(true)
	var yeniB := eskiB.duplicate(true); yeniB.gecis = 3
	DirAccess.rename_absolute(ProjectSettings.globalize_path(Kariyer.BILGI), ProjectSettings.globalize_path(Kariyer.BILGI + ".eski"))
	var ft := FileAccess.open(Kariyer.BILGI + ".tmp", FileAccess.WRITE); ft.store_string(JSON.stringify(yeniB)); ft.close()
	Kariyer._b = {}
	_h(Kariyer.gecis_var(), ".tmp'deki geçiş okunmadı")
	var ana_b = JSON.parse_string(FileAccess.get_file_as_string(Kariyer.BILGI)) if FileAccess.file_exists(Kariyer.BILGI) else null
	_h(ana_b is Dictionary and ana_b.has("gecis"), ".tmp ana dosyaya taşınmadı")
	ft = FileAccess.open(Kariyer.BILGI + ".tmp", FileAccess.WRITE); ft.store_string("{yarim"); ft.close()   # ikinci kesinti
	Kariyer._b = {}
	_h(Kariyer.gecis_var(), "ikinci kesintide geçiş işareti kayboldu")
	var L7 := Lig.new(veri)
	_h(not L7.kariyer_kilit and Kariyer.aktif() == 3 and not Kariyer.gecis_var() and not L7.var_mi(), "kurtarılan geçiş tamamlanmadı")
	L = L7
	L.secim_ac(); _bas(L, "Kariyer 1")
	_h(Kariyer.aktif() == 1 and L.var_mi() and int(L.d.takim) == 3, "1. yuva geri gelmedi (kurtarma sonrası)")
	# #79: kurtarılan .tmp ana dosyaya taşınamazsa (yuvalar.json yerinde boş olmayan klasör) yazılmaz ve kilitlenir;
	# .tmp'deki geçiş kaybolmaz; engel kalkınca tamamlanır
	var yeniC := Kariyer._bilgi().duplicate(true); yeniC.gecis = 3
	var tmpMetin := JSON.stringify(yeniC)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Kariyer.BILGI))
	ft = FileAccess.open(Kariyer.BILGI + ".tmp", FileAccess.WRITE); ft.store_string(tmpMetin); ft.close()
	DirAccess.make_dir_recursive_absolute(Kariyer.BILGI + "/engel")
	Kariyer._b = {}
	var L9 := Lig.new(veri)
	_h(L9.kariyer_kilit and FileAccess.get_file_as_string(Kariyer.BILGI + ".tmp") == tmpMetin, "taşınamayan kurtarma kopyası korunmadı ya da kilit yok")
	# #79 ikinci tur: yeniden denemeden önce .tmp okunamaz hâle gelirse (geçici okuma hatası / kesik kopya) bekleme
	# sürer; engel kalkınca ana dosyaya bellekteki doğrulanmış metin yazılır (tek dokunuşta)
	ft = FileAccess.open(Kariyer.BILGI + ".tmp", FileAccess.WRITE); ft.store_string("{yarim"); ft.close()
	_h(not Kariyer._yaz(Kariyer._bilgi().duplicate(true)) and Kariyer._kurtarma_bekliyor and Kariyer.gecis_var(), "okunamayan .tmp bekleme durumunu bozdu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Kariyer.BILGI + "/engel")); DirAccess.remove_absolute(ProjectSettings.globalize_path(Kariyer.BILGI))
	_bas(L9, "Kariyer 3")
	_h(not L9.kariyer_kilit and Kariyer.aktif() == 3 and not Kariyer.gecis_var(), "engel kalkınca kurtarılan geçiş tamamlanmadı")
	L = L9
	L.secim_ac(); _bas(L, "Kariyer 1")
	_h(Kariyer.aktif() == 1 and L.var_mi() and int(L.d.takim) == 3, "1. yuva geri gelmedi (taşıma engeli sonrası)")
	# #79 üçüncü tur: taşıma geçerli ana dosyayı silmez; ana dosya zaten kurtarılan metinse kaynak .tmp kaldırılır
	var anaM := FileAccess.get_file_as_string(Kariyer.BILGI)
	ft = FileAccess.open(Kariyer.BILGI + ".tmp", FileAccess.WRITE); ft.store_string("{\"aktif\": 2, \"ozet\": {}}"); ft.close()
	_h(not Kariyer._ana_yap(Kariyer.BILGI + ".tmp", "{\"aktif\": 2, \"ozet\": {}}") and FileAccess.get_file_as_string(Kariyer.BILGI) == anaM and FileAccess.file_exists(Kariyer.BILGI + ".tmp"), "taşıma geçerli ana dosyayı değiştirdi ya da kaynağı sildi")
	# yeniden deneme yolu (_tasi_yeniden) da geçerli ana dosyanın üstüne eski kopyayı yazmaz (#79 dördüncü tur)
	Kariyer._kurtarma = [Kariyer.BILGI + ".tmp", "{\"aktif\": 2, \"ozet\": {}}"]; Kariyer._kurtarma_bekliyor = true
	_h(not Kariyer._yaz(Kariyer._bilgi().duplicate(true)) and FileAccess.get_file_as_string(Kariyer.BILGI) == anaM and FileAccess.file_exists(Kariyer.BILGI + ".tmp"), "yeniden deneme geçerli ana dosyanın üstüne yazdı")
	Kariyer._kurtarma_bekliyor = false; Kariyer._kurtarma = ["", ""]
	ft = FileAccess.open(Kariyer.BILGI + ".tmp", FileAccess.WRITE); ft.store_string(anaM); ft.close()
	_h(Kariyer._ana_yap(Kariyer.BILGI + ".tmp", anaM) and not FileAccess.file_exists(Kariyer.BILGI + ".tmp") and FileAccess.get_file_as_string(Kariyer.BILGI) == anaM, "taşınmış ana dosya tanınmadı")
	# 10. yuva (Issue #112): boş son yuvada yeni kariyer kurulur, 1. yuvaya dönülür, 10'un özeti diskte kalır; eski 3 yuvalı kayıt aynen açılır
	L.secim_ac(); L.kur_lig = 1; L.kur_takim = 5
	_bas(L, "Kariyer 10")
	_h(Kariyer.aktif() == 10 and not L.secim and not L.var_mi(), "10. yuvada kurulum açılmadı")
	_bas(L, "SEZONA BAŞLA")
	_h(L.var_mi() and int(L.d.lig) == 1, "10. yuvada kariyer kurulmadı")
	var ad10 := str(L.takim(L.biz()).ad)
	L.secim_ac()
	_h(L.satirlar().has("Kariyeri sil 10") and L.satirlar().size() <= Kariyer.SAYI * 2 + 1, "10. yuva satırları: " + str(L.satirlar()))
	_bas(L, "Kariyer 1")
	_h(Kariyer.aktif() == 1 and int(L.d.takim) == 3, "10. yuvadan 1. yuvaya dönülmedi")
	Kariyer._b = {}
	_h(str(Lig.new(veri).yuva_ozet(10).get("kulup", "")) == ad10, "10. yuvanın özeti diskte yok")
	var b10 := Kariyer._bilgi().duplicate(true); b10.aktif = 3; Kariyer._yaz(b10); Kariyer._b = {}
	_h(Kariyer.aktif() == 3, "eski kayıttaki aktif 3 kırpıldı")
	b10.aktif = 1; Kariyer._yaz(b10); Kariyer._b = {}
	# Verilerimi sil kilitliyken de: çalışan dosyalar, yuvalar ve geçiş işareti gider, kilit kalkar
	var b5 := Kariyer._bilgi().duplicate(true); b5.gecis = 1; Kariyer._yaz(b5)
	DirAccess.make_dir_recursive_absolute(engel2)
	Kariyer._b = {}
	var L8 := Lig.new(veri)
	_h(L8.kariyer_kilit and FileAccess.file_exists("user://km3-lig.json"), "Verilerimi sil denemesi için kilit kurulamadı")
	DirAccess.make_dir_recursive_absolute(engel3)   # yuvalar.json yazılamasa da toplu silme yuvaları siler (#79 ikinci tur)
	_h(L8.verileri_sil(), "kilitliyken Verilerimi sil başarısız")
	for yn in range(1, Kariyer.SAYI + 1):
		for da in Kariyer.DOSYALAR:
			_h(not FileAccess.file_exists(Kariyer.DIZIN + "/%d/%s" % [yn, da]), "yuvalar.json yazılamazken %d. yuvanın %s dosyası silinmedi" % [yn, da])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel3))
	_h(not L8.kariyer_kilit and not FileAccess.file_exists("user://km3-lig.json") and not FileAccess.file_exists(Kariyer.BILGI), "kilitliyken Verilerimi sil çalışan kaydı ya da işareti bıraktı")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(engel2))
	var L3 := Lig.new(veri)
	_h(not L3.yuva_var() and Kariyer.aktif() == 1, "Verilerimi sil yuvaları silmedi")
	E.queue_free()
	_geri_koy()
	print("kariyer_yuva_dene hata=%d" % hata)
	print("SON-SONUC hata=%d" % hata)
	quit(1 if hata > 0 else 0)
