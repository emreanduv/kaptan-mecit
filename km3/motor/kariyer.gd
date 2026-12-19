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

static func _yaz(b: Dictionary) -> void:
	_b = b
	DirAccess.make_dir_recursive_absolute(DIZIN)
	var f := FileAccess.open(BILGI, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(b)); f.close()

static func _yuva(n: int) -> String: return DIZIN + "/" + str(n)

# dosyayı metin olarak kopyala (web'de de çalışır); kaynak yoksa hedef silinir
static func _kopya(kaynak: String, hedef: String) -> void:
	if FileAccess.file_exists(kaynak):
		var f := FileAccess.open(hedef, FileAccess.WRITE)
		if f: f.store_string(FileAccess.get_file_as_string(kaynak)); f.close()
	elif FileAccess.file_exists(hedef):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(hedef))

static func aktif() -> int: return clampi(int(_bilgi().get("aktif", 1)), 1, SAYI)
static func ozet(n: int) -> Dictionary: return _bilgi().ozet.get(str(n), {})

# çalışan kariyeri n. yuvaya kaydet (oz: kartın özeti; boşsa yuva boş sayılır)
static func park(n: int, oz: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(_yuva(n))
	for a in DOSYALAR: _kopya("user://" + a, _yuva(n) + "/" + a)
	var b := _bilgi()
	if oz.is_empty(): b.ozet.erase(str(n))
	else: b.ozet[str(n)] = oz
	_yaz(b)

# n. yuvayı çalışan dosyalara aç (boş yuvaysa çalışan dosyalar silinir: yeni kariyer)
static func ac(n: int) -> void:
	for a in DOSYALAR: _kopya(_yuva(n) + "/" + a, "user://" + a)
	var b := _bilgi(); b.aktif = n; _yaz(b)

static func sil(n: int) -> void:
	for a in DOSYALAR:
		var p: String = _yuva(n) + "/" + a
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var b := _bilgi(); b.ozet.erase(str(n)); _yaz(b)

static func hepsini_sil() -> void:
	for n in range(1, SAYI + 1): sil(n)
	if FileAccess.file_exists(BILGI): DirAccess.remove_absolute(ProjectSettings.globalize_path(BILGI))
	_b = {}
