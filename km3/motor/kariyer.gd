# Kaptan Mecit 3 — kariyer yuvaları (19 Ara 2026, Emre: "new game & load game geçişi olmalı, yoksa ömür billah hep aynı
# takımla hep aynı ligi oynamak zorunda kalacağım"). Ana menüden Lig · Kupalar açılınca önce KARİYERLER ekranı gelir:
# kaldığın kariyere devam et, boş yuvada yeni kariyer başlat, öbür yuvadaki kariyeri yükle ya da sil (iki dokunuş).
# Çalışan kariyer her zaman user://km3-lig.json, km3-kupa.json, km3-milli.json'dadır (oyunun bütün kodu bunları okur);
# öbür yuvalar user://kariyer/<n>/ altında bu üç dosyanın kopyasıdır. Yuva değişince çalışan dosyalar kendi yuvasına
# park edilir, seçilen yuva çalışan dosyalara açılır. user://kariyer/yuvalar.json: {"aktif": n, "ozet": {"n": {...}}}
# (kartlardaki kulüp, lig, sezon, hafta, sıra, puan). Eski kayıt 1. yuvada durur. "Verilerimi sil" hepsini siler.
extends RefCounted
class_name Kariyer

const SAYI := 3
const DIZIN := "user://kariyer"
const BILGI := "user://kariyer/yuvalar.json"
const DOSYALAR := ["km3-lig.json", "km3-kupa.json", "km3-milli.json"]

static var _b := {}   # yuvalar.json'un bellekteki kopyası (ekran satırları sık sorar)
static func _bilgi() -> Dictionary:
	if not _b.is_empty(): return _b
	_b = _oku()
	return _b
static func _oku() -> Dictionary:
	if FileAccess.file_exists(BILGI):
		var j = JSON.parse_string(FileAccess.get_file_as_string(BILGI))
		if j is Dictionary:
			if not (j.get("ozet") is Dictionary): j.ozet = {}
			return j
	return {"aktif": 1, "ozet": {}}

static func _yaz(b: Dictionary) -> bool:
	_b = b
	DirAccess.make_dir_recursive_absolute(DIZIN)
	var f := FileAccess.open(BILGI, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(b)); var hata := f.get_error(); f.close()
	return hata == OK

static func _yuva(n: int) -> String: return DIZIN + "/" + str(n)

# dosyayı metin olarak kopyala (web'de de çalışır); kaynak yoksa hedef silinir. Önce hedef.tmp'ye yazılır, geri okunup
# doğrulanır, sonra yerine konur: disk dolu ya da yazma yarıda kalırsa hedef bozulmaz, işlem false döner.
static func _kopya(kaynak: String, hedef: String) -> bool:
	if not FileAccess.file_exists(kaynak):
		if FileAccess.file_exists(hedef):
			return DirAccess.remove_absolute(ProjectSettings.globalize_path(hedef)) == OK
		return true
	var metin := FileAccess.get_file_as_string(kaynak)
	if metin.is_empty() and FileAccess.get_open_error() != OK: return false
	var gecici := hedef + ".tmp"
	var f := FileAccess.open(gecici, FileAccess.WRITE)
	if f == null: return false
	f.store_string(metin); var hata := f.get_error(); f.close()
	if hata != OK or FileAccess.get_file_as_string(gecici) != metin:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gecici)); return false
	var gh := ProjectSettings.globalize_path(hedef)
	if FileAccess.file_exists(hedef): DirAccess.remove_absolute(gh)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(gecici), gh) != OK: return false
	return FileAccess.get_file_as_string(hedef) == metin

static func aktif() -> int: return clampi(int(_bilgi().get("aktif", 1)), 1, SAYI)
static func ozet(n: int) -> Dictionary: return _bilgi().ozet.get(str(n), {})

# çalışan kariyeri n. yuvaya kaydet (oz: kartın özeti; boşsa yuva boş sayılır). Bir dosya bile yazılamazsa false döner;
# çağıran yuvayı değiştirmez, çalışan dosyalar ve bellekteki kariyer olduğu gibi kalır.
static func park(n: int, oz: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(_yuva(n))
	if not DirAccess.dir_exists_absolute(_yuva(n)): return false
	for a in DOSYALAR:
		if not _kopya("user://" + a, _yuva(n) + "/" + a): return false
	var b := _bilgi()
	if oz.is_empty(): b.ozet.erase(str(n))
	else: b.ozet[str(n)] = oz
	return _yaz(b)

# n. yuvayı çalışan dosyalara aç (boş yuvaysa çalışan dosyalar silinir: yeni kariyer). Geçiş önce yuvalar.json'a
# "gecis" olarak yazılır, bitince silinir: uygulama yarıda kapanırsa onar() açılışta geçişi tamamlar (karışık kayıt kalmaz).
static func ac(n: int) -> bool:
	var b := _bilgi(); b.gecis = n
	if not _yaz(b): b.erase("gecis"); return false
	for a in DOSYALAR:
		if not _kopya(_yuva(n) + "/" + a, "user://" + a): return false
	b.aktif = n; b.erase("gecis")
	return _yaz(b)

# yarıda kalmış yuva geçişini tamamla (Lig.yukle başında çağrılır)
static func onar() -> void:
	var b := _bilgi()
	if b.has("gecis"): ac(clampi(int(b.gecis), 1, SAYI))

static func sil(n: int) -> bool:
	var tamam := true
	for a in DOSYALAR:
		for p in [_yuva(n) + "/" + a, _yuva(n) + "/" + a + ".tmp"]:
			if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
			if FileAccess.file_exists(p): tamam = false
	var b := _bilgi(); b.ozet.erase(str(n)); _yaz(b)
	return tamam

static func hepsini_sil() -> void:
	for n in range(1, SAYI + 1): sil(n)
	if FileAccess.file_exists(BILGI): DirAccess.remove_absolute(ProjectSettings.globalize_path(BILGI))
	_b = {}
