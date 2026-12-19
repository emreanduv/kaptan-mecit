# Kariyer yuvaları denemesi (19 Ara 2026, Emre: "new game & load game geçişi olmalı"): godot --headless --path km3 -s dene/kariyer_yuva_dene.gd
# 1. yuvada bir kariyer kur ve iki hafta oyna; KARİYERLER ekranından boş 2. yuvaya geç: yeni kariyer kurulumu açılır,
# başka lig ve kulüple kariyer kur, bir hafta oyna. 1. yuvaya dön: ligi, kulübü, haftası, puanı aynen geri gelir;
# 2. yuvanın özeti kartta durur. Sil iki dokunuşla (ilki yalnız sorar). Kupa yuvası. Çalışan yuvayı silmek kurulumu açar.
# Verilerimi sil bütün yuvaları siler. Ekran: üç kart, dolu kartta Sil; satır metinleri TR/EN boş değil.
# ChatGPT incelemesi (PR #53) sonrası: kupa kariyerinden boş yuvaya geçince lig kurulumu; tek bekleyen silme onayı;
# yuva kaydedilemezse (disk dolu) hiçbir şey değişmez; yarıda kalan geçiş açılışta tamamlanır. Deneme oyuncunun gerçek
# kayıtlarına dokunmaz: başta kenara alır, sonda geri koyar (doğrudan çalıştırılsa da).
extends SceneTree
var hata := 0
func _h(ok: bool, m: String) -> void:
	if not ok: hata += 1; print("HATA ", m)

func _bas(L: Lig, ad: String) -> String:
	var i := L.satirlar().find(ad)
	_h(i >= 0, "satır yok: " + ad + " " + str(L.satirlar()))
	return L.bas(i) if i >= 0 else ""

const YEDEK := ".dene-yedek"
func _tasi(a: String, b: String) -> void:
	if FileAccess.file_exists(a) or DirAccess.dir_exists_absolute(a):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(b))
func _sil_agac(p: String) -> void:
	if DirAccess.dir_exists_absolute(p):
		for alt in DirAccess.get_directories_at(p): _sil_agac(p + "/" + alt)
		for f in DirAccess.get_files_at(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p + "/" + f))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	elif FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
func _yedekle() -> void:
	for a in Kariyer.DOSYALAR: _tasi("user://" + a, "user://" + a + YEDEK)
	_tasi(Kariyer.DIZIN, Kariyer.DIZIN + YEDEK)
func _geri_koy() -> void:
	for a in Kariyer.DOSYALAR: _sil_agac("user://" + a); _tasi("user://" + a + YEDEK, "user://" + a)
	_sil_agac(Kariyer.DIZIN); _tasi(Kariyer.DIZIN + YEDEK, Kariyer.DIZIN)

func _init() -> void:
	_yedekle()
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
	_h(L.satirlar() == ["Kariyer 1", "Kariyeri sil 1", "Kariyer 2", "Kariyer 3", "Ana menü"], "satırlar: " + str(L.satirlar()))
	for en in [false, true]:
		Dil.en = en
		for i in L.satirlar().size(): _h(L.satir_metni(i).strip_edges() != "", "boş satır metni %d" % i)
	Dil.en = false
	_h(L.yuva_eylem_adi(1) == "Devam et" and L.yuva_eylem_adi(2) == "Yeni kariyer", "eylem adları")
	# ekran: üç kart, Sil yalnız dolu kartta
	var E := LigEkran.new(L); root.add_child(E); E.visible = true
	for dk in [false, true]:
		E.dikey = dk; E.yenile()
		var ad: Array = E._odak.duplicate()
		_h(ad.has("Kariyer 1") and ad.has("Kariyer 2") and ad.has("Kariyer 3") and ad.has("Kariyeri sil 1") and not ad.has("Kariyeri sil 2"), "ekran düğmeleri: " + str(ad))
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
	var b := Kariyer._bilgi(); b.gecis = 1; Kariyer._yaz(b)
	var f := FileAccess.open("user://km3-lig.json", FileAccess.WRITE); f.store_string("{yarim"); f.close()
	var L4 := Lig.new(veri)
	_h(Kariyer.aktif() == 1 and not Kariyer._bilgi().has("gecis") and L4.var_mi() and int(L4.d.takim) == 3, "yarıda kalan geçiş tamamlanmadı")
	# Verilerimi sil: hepsi
	L.sil(); Kariyer.hepsini_sil()
	var L3 := Lig.new(veri)
	_h(not L3.yuva_var() and Kariyer.aktif() == 1, "Verilerimi sil yuvaları silmedi")
	E.queue_free()
	_geri_koy()
	print("kariyer_yuva_dene hata=%d" % hata)
	quit(1 if hata > 0 else 0)
