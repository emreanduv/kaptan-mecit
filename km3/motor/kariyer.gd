# Kaptan Mecit 3 — kariyer yuvaları (19 Ara 2026, Emre: "new game & load game geçişi olmalı, yoksa ömür billah hep aynı
# takımla hep aynı ligi oynamak zorunda kalacağım"). Ana menüden Lig · Kupalar açılınca önce KARİYERLER ekranı gelir:
# kaldığın kariyere devam et, boş yuvada yeni kariyer başlat, öbür yuvadaki kariyeri yükle ya da sil (iki dokunuş).
# Çalışan kariyer her zaman user://km3-lig.json, km3-kupa.json, km3-milli.json'dadır (oyunun bütün kodu bunları okur);
# öbür yuvalar user://kariyer/<n>/ altında bu üç dosyanın kopyasıdır. Yuva değişince çalışan dosyalar kendi yuvasına
# park edilir, seçilen yuva çalışan dosyalara açılır. user://kariyer/yuvalar.json: {"aktif": n, "ozet": {"n": {...}}}
# (kartlardaki kulüp, lig, sezon, hafta, sıra, puan). Eski kayıt 1. yuvada durur. "Verilerimi sil" hepsini siler.
extends RefCounted
class_name Kariyer

const SAYI := 10   # CBM gibi 10 yuva (Emre, 23 Ara 2026: "10 slot olsun"; Issue #112)
const DIZIN := "user://kariyer"
const BILGI := "user://kariyer/yuvalar.json"
const DOSYALAR := ["km3-lig.json", "km3-kupa.json", "km3-milli.json"]

static var _b := {}   # yuvalar.json'un bellekteki kopyası (ekran satırları sık sorar)
# kurtarılan kopya (.tmp/.eski) ana dosyaya taşınamadıysa true: yuvalar.json'a yazılmaz (yazım .tmp'yi keser), önce taşıma
# yeniden denenir (ChatGPT incelemesi #79)
static var _kurtarma_bekliyor := false
static var _kurtarma := ["", ""]   # [kaynak yol, metin]: taşıma yeniden denenirken diske yeniden okunmaz (geçici okuma
# hatasında bellekteki kurtarılmış bilgi ve bekleme durumu kaybolmasın; ChatGPT incelemesi #79 ikinci tur)
static func _bilgi() -> Dictionary:
	if not _b.is_empty(): return _b
	_b = _oku()
	return _b
static func _oku() -> Dictionary:
	# yuvalar.json yarıda kalmış bir yazımda kaybolduysa doğrulanmış .tmp (yeni) ya da .eski (önceki) kullanılır ve hemen
	# ana dosyaya taşınır: sonraki yazım .tmp'yi yeniden açıp keseceği için kurtarılan tek kopya orada bırakılmaz
	# (ChatGPT incelemesi #72, ikinci tur: ikinci kesintide geçiş işareti kayboluyordu).
	_kurtarma_bekliyor = false; _liste_kilitli = false; _liste_yok = false
	for p in [BILGI, BILGI + ".tmp", BILGI + ".eski"]:
		if FileAccess.file_exists(p):
			var metin := FileAccess.get_file_as_string(p)
			if metin.is_empty() and FileAccess.get_open_error() != OK:
				if p == BILGI: _liste_kilitli = true   # dosya var ama açılamadı (geçici): boş sanılıp üstüne yazılmaz
				continue
			var j = _sozluk(metin)
			if j is Dictionary:
				if not (j.get("ozet") is Dictionary): j.ozet = {}
				if p != BILGI:
					_kurtarma = [p, metin]
					_kurtarma_bekliyor = not _ana_yap(p, metin)
				return j
	_liste_yok = true
	return {"aktif": 1, "ozet": {}}

# ---------- liste kaybolursa (1 Ocak 2027): yuvalar.json'un hiçbir kopyası okunamıyorsa kariyerler diskteki dosyalardan yeniden
# listelenir (Lig._yuva_listesi_kur). Eskiden bütün yuvalar boş görünüyor, 1. yuva çalışan sanılıp üstüne yazılabiliyordu. ----------
static var _liste_yok := false        # _oku hiçbir kopya bulamadı
static var _liste_kilitli := false    # dosya var ama şu an açılamıyor: onar() false döner, hiçbir kayıt yazılmaz
static func liste_kayip() -> bool:
	_bilgi()
	return _liste_yok and not _liste_kilitli and range(1, SAYI + 1).any(func(n): return yuva_dolu(n))
static func yuva_yolu(n: int, dosya: String) -> String: return _yuva(n) + "/" + dosya
static func yuva_dolu(n: int) -> bool:   # diskte kariyer dosyası var mı (listeye bakmaz)
	return DOSYALAR.any(func(a): return ["", ".tmp", ".eski"].any(func(e): return FileAccess.file_exists(yuva_yolu(n, a) + e)))
static func liste_yaz(a: int, ozetler: Dictionary) -> void:   # yazılamazsa bellekte kalır, sonraki açılışta yeniden kurulur
	if FileAccess.file_exists(BILGI): _bozugu_sakla(BILGI)
	var b := {"aktif": a, "ozet": ozetler}
	_yaz(b); _b = b; _liste_yok = false; _kurtarilan["liste"] = "liste"
static func liste_goster(ozetler: Dictionary) -> void: _b = {"aktif": 1, "ozet": ozetler}   # kilitliyken kartlar görünsün; diske yazılmaz
static func damga(yol: String) -> int:   # kayıt hangi yuvanın kariyeri (kayit_yaz yazar); 1.9 öncesi kayıtta 0
	var j = kayit_oku(yol)
	return clampi(int(j.get("yuva", 0)), 0, SAYI) if j is Dictionary else 0
static func yuvayi_sakla(n: int) -> bool:   # üstüne yazılacak yuvanın kopyası .bozuk adıyla durur (Sil ve Verilerimi sil onu da siler)
	for a in DOSYALAR:
		if FileAccess.file_exists(yuva_yolu(n, a)): DirAccess.copy_absolute(ProjectSettings.globalize_path(yuva_yolu(n, a)), ProjectSettings.globalize_path(yuva_yolu(n, a) + ".bozuk"))
	return DOSYALAR.all(func(a): return not FileAccess.file_exists(yuva_yolu(n, a)) or FileAccess.get_file_as_string(yuva_yolu(n, a)) == FileAccess.get_file_as_string(yuva_yolu(n, a) + ".bozuk"))

# kurtarılan kopyayı ana dosya yap: bozuk ana dosya kalktıysa yeniden adlandır (üstüne yazmaz; web ve mobilde de doğru),
# olmazsa ana dosyaya doğrudan yaz. Kaynak yalnız ana dosya doğrulanınca .tmp ise silinir. Ana dosya doğrulandıysa true.
static func _ana_yap(kaynak: String, metin: String) -> bool:
	var gb := ProjectSettings.globalize_path(BILGI)
	if FileAccess.file_exists(BILGI):
		# ana dosya yalnız gerçekten bozuksa silinir: okunamadıysa (geçici hata) ya da geçerliyse dokunulmaz (#79 üçüncü tur)
		var mevcut := FileAccess.get_file_as_string(BILGI)
		if FileAccess.get_open_error() != OK: return false
		if mevcut == metin:   # taşıma önceden olmuş (doğrulama okuması aksamıştı)
			if not kaynak.ends_with(".eski") and FileAccess.file_exists(kaynak): DirAccess.remove_absolute(ProjectSettings.globalize_path(kaynak))
			return true
		if JsonOku.metin(mevcut) is Dictionary: return false
		DirAccess.remove_absolute(gb)
		if FileAccess.file_exists(BILGI): return false
	if not kaynak.ends_with(".eski") and DirAccess.rename_absolute(ProjectSettings.globalize_path(kaynak), gb) == OK:
		return FileAccess.get_file_as_string(BILGI) == metin
	var g := FileAccess.open(BILGI, FileAccess.WRITE)
	if g == null: return false
	g.store_string(metin); g.close()
	if FileAccess.get_file_as_string(BILGI) != metin: return false
	if not kaynak.ends_with(".eski"): DirAccess.remove_absolute(ProjectSettings.globalize_path(kaynak))
	return true

# metni hedefe güvenle yaz: önce hedef.tmp, geri oku ve doğrula; eski hedef .eski olur, .tmp yerine konur, .eski silinir.
# Hangi adımda kesilirse kesilsin elde ya eski ya yeni tam bir kopya kalır. Başarısızsa hedef olduğu gibi kalır.
# yedek_kalsin: önceki tam kopya .eski olarak durur (oynanan kayıtlar; ana dosya sonradan bozulursa ona dönülür).
static func _guvenli_yaz(hedef: String, metin: String, yedek_kalsin := false) -> bool:
	var gecici := hedef + ".tmp"; var eski := hedef + ".eski"
	var f := FileAccess.open(gecici, FileAccess.WRITE)
	if f == null: return false
	f.store_string(metin); var hata := f.get_error(); f.close()
	var gg := ProjectSettings.globalize_path(gecici); var gh := ProjectSettings.globalize_path(hedef); var ge := ProjectSettings.globalize_path(eski)
	if hata != OK or FileAccess.get_file_as_string(gecici) != metin:
		DirAccess.remove_absolute(gg); return false
	var vardi := FileAccess.file_exists(hedef)
	if vardi:
		if FileAccess.file_exists(eski): DirAccess.remove_absolute(ge)
		if DirAccess.rename_absolute(gh, ge) != OK: DirAccess.remove_absolute(gg); return false
	if DirAccess.rename_absolute(gg, gh) != OK:
		if vardi: DirAccess.rename_absolute(ge, gh)
		return false
	if vardi and not yedek_kalsin: DirAccess.remove_absolute(ge)
	return FileAccess.get_file_as_string(hedef) == metin

# ---------- oynanan kayıtlar (lig, kupa, milli görev, 1923 Yolu, düzenlemeler; CBM 4.35.1'in karşılığı, 1 Ocak 2027) ----------
# Eskiden dosya doğrudan açılıp üstüne yazılıyordu: yazma o an kesilirse ya da disk doluysa kariyer sessizce kayboluyordu.
# Şimdi her yazma _guvenli_yaz ile; okurken ana dosya bozuksa ya da yoksa yarım kalan yazmanın tam kopyası (.tmp), o da
# yoksa önceki tam kayıt (.eski) açılır. Hiçbiri okunamazsa bozuk dosya .bozuk adıyla saklanır. Oyuncuya uyari() ile söylenir.
const EKLER := [".bozuk", ".tmp", ".eski", ""]   # silme sırası: ana dosya en son, yarıda kalan silme eski kariyeri geri getirmesin
static var web_durum := 0   # web (ana.gd _web_kayit_kur): 0 depoya yazıldı, 1 yazılamadı, 2 depo bağlantısı yok
static var _yazilamayan := {}   # yazılamayan dosyalar (yazılınca silinir)
static var _okunamayan := {}    # dosya var ama açılamadı (geçici hata): bu oturumda üstüne yazılmaz
static var _kurtarilan := {}    # dosya → "onceki" / "bozuk"; ilk başarılı yazmaya kadar söylenir

static func kayit_yaz(hedef: String, v: Dictionary) -> bool:
	if not v.is_empty() and hedef.trim_prefix("user://") in DOSYALAR: v = v.duplicate(); v.yuva = aktif()   # liste kaybolursa kariyer yuvasını bundan bulur
	var ok := not _okunamayan.has(hedef) and _guvenli_yaz(hedef, JSON.stringify(v), true)
	if ok: _yazilamayan.erase(hedef); _kurtarilan.erase(hedef); _kurtarilan.erase("liste")
	else: _yazilamayan[hedef] = true
	return ok

static func _sozluk(m: String) -> Variant:   # bozuk metinde hata satırı yazmadan null
	var j := JSON.new()
	return JsonOku.tam(j.data) if j.parse(m) == OK and j.data is Dictionary else null

static func kayit_oku(yol: String) -> Variant:   # sözlük ya da null
	_okunamayan.erase(yol)   # _kurtarilan durur: yeniden okununca (yukle ikinci kez) uyarı kaybolmasın
	var bozuk := false
	for ek in ["", ".tmp", ".eski"]:
		var p: String = yol + ek
		if not FileAccess.file_exists(p): continue
		var metin := FileAccess.get_file_as_string(p)
		if metin.is_empty() and FileAccess.get_open_error() != OK:
			if ek == "": _okunamayan[yol] = true; return null
			continue
		var v = _sozluk(metin)
		if v == null:
			if ek == "": bozuk = true
			continue
		if ek != "":
			if bozuk: _bozugu_sakla(yol)
			# .tmp yeniden adlandırılır (üstüne yazılırsa tek kopya kesilebilir); .eski yerinde kalır, ana dosya ondan yazılır
			if ek == ".tmp": DirAccess.rename_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(yol))
			else: _guvenli_yaz(yol, metin, true)
			if ek == ".eski": _kurtarilan[yol] = "onceki"
		return v
	if bozuk: _bozugu_sakla(yol); _kurtarilan[yol] = "bozuk"
	return null

static func _bozugu_sakla(yol: String) -> void:
	if FileAccess.file_exists(yol + ".bozuk"): DirAccess.remove_absolute(ProjectSettings.globalize_path(yol + ".bozuk"))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(yol), ProjectSettings.globalize_path(yol + ".bozuk"))

static func kayit_sil(yol: String, bozuk_kalsin := false) -> bool:   # yan kopyalarıyla; biri bile kalırsa false
	var tamam := true
	for ek in EKLER:
		if bozuk_kalsin and ek == ".bozuk": continue
		if FileAccess.file_exists(yol + ek): DirAccess.remove_absolute(ProjectSettings.globalize_path(yol + ek))
		if FileAccess.file_exists(yol + ek): tamam = false; break
	if tamam: _yazilamayan.erase(yol); _okunamayan.erase(yol); _kurtarilan.erase(yol)
	return tamam

static func kariyer_okunamayan() -> bool: return DOSYALAR.any(func(a): return _okunamayan.has("user://" + a))   # 1923 Yolu sayılmaz
static func okunamayan_var() -> bool: return not _okunamayan.is_empty()
static func uyari() -> String:   # lig ekranında ve VR'da mesajın önünde; sorun yoksa boş
	if not _okunamayan.is_empty(): return Lig._hb("Kayıt dosyası şu an açılamıyor. Oyunu kapatıp yeniden aç; o zamana kadar yapılanlar kaydedilmez.", "The save file cannot be opened right now. Close and reopen the game; until then nothing you do is saved.")
	if web_durum == 2: return Lig._hb("Kayıt deposunun bağlantısı koptu. Oyunu kapatıp aç; son yaptıkların kaydedilmedi.", "The connection to the save storage was lost. Close and reopen the game; your latest changes are not saved.")
	if web_durum == 1 or not _yazilamayan.is_empty(): return Lig._hb("Kayıt yazılamadı. Cihazda yer aç; son yaptıkların henüz kaydedilmedi.", "Could not save. Free up some space; your latest changes are not saved yet.")
	if _kurtarilan.values().has("bozuk"): return Lig._hb("Kayıt dosyası bozuk, açılamadı. Dosya silinmedi.", "The save file is damaged and could not be opened. It has not been deleted.")
	if _kurtarilan.values().has("onceki"): return Lig._hb("Son kayıt yarım kalmış; bir önceki tam kayıt açıldı.", "The last save was incomplete; the previous full save was opened.")
	if _kurtarilan.has("liste"): return Lig._hb("Kariyer listesi açılamadı; kayıtlı kariyerlerinden yeniden kuruldu.", "The career list could not be read; it was rebuilt from your saved careers.")
	return ""

# bellekteki kopya yalnız diske yazım başarılı olunca değişir (bellek ve disk ayrışmaz)
static func _yaz(b: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(DIZIN)
	if _kurtarma_bekliyor:
		# yalnız taşımayı yeniden dene (bellekteki _b ve kaynak metin korunur); olmazsa kurtarılan tek kopya yerinde kalır
		if not _tasi_yeniden(): return false
		_kurtarma_bekliyor = false
	if not _guvenli_yaz(BILGI, JSON.stringify(b)): return false
	_b = b; _liste_yok = false
	return true

# bekleyen kurtarmayı bellekteki doğrulanmış metinle tamamla: kaynak dosya yeniden okunmaz ve yeniden adlandırılmaz
# (bu arada kesilmiş ya da okunamayan .tmp ana dosyaya taşınıp geri okuma tutmayınca ikinci bir deneme gerekiyordu).
# Ana dosyaya bu metin yazılır, geri okunup doğrulanır; ancak o zaman kaynak .tmp silinir. Yazılamazsa false.
static func _tasi_yeniden() -> bool:
	var kaynak := str(_kurtarma[0]); var metin := str(_kurtarma[1])
	if metin.is_empty(): return false
	var ayni := false
	if FileAccess.file_exists(BILGI):
		# ana dosya okunamıyorsa ya da başka bir geçerli bilgiyse üstüne yazılmaz (eski yedek yenisini ezmesin; #79 üçüncü tur)
		var mevcut := FileAccess.get_file_as_string(BILGI)
		if FileAccess.get_open_error() != OK: return false
		ayni = mevcut == metin
		if not ayni and JsonOku.metin(mevcut) is Dictionary: return false
	if not ayni:
		var g := FileAccess.open(BILGI, FileAccess.WRITE)
		if g == null: return false
		g.store_string(metin); g.close()
		if FileAccess.get_file_as_string(BILGI) != metin: return false
	if not kaynak.ends_with(".eski") and FileAccess.file_exists(kaynak): DirAccess.remove_absolute(ProjectSettings.globalize_path(kaynak))
	return true

static func _yuva(n: int) -> String: return DIZIN + "/" + str(n)

# dosyayı metin olarak kopyala (web'de de çalışır); kaynak yoksa hedef silinir. _guvenli_yaz ile: disk dolu ya da
# yazma yarıda kalırsa hedef bozulmaz, işlem false döner.
static func _kopya(kaynak: String, hedef: String, n: int) -> bool:   # n: damgasız eski kayda yuva numarası eklenir
	if not FileAccess.file_exists(kaynak):
		return kayit_sil(hedef, true)   # saklanan .bozuk kalır; yan kopyalar da gider: önceki kariyerin .eski'si boş yuvada geri gelmesin
	var metin := FileAccess.get_file_as_string(kaynak)
	if metin.is_empty() and FileAccess.get_open_error() != OK: return false
	var v = _sozluk(metin)
	if v is Dictionary and not v.is_empty() and not v.has("yuva"): v.yuva = n; metin = JSON.stringify(v)
	if not _guvenli_yaz(hedef, metin): return false
	_yazilamayan.erase(hedef); _kurtarilan.erase(hedef)
	return true

static func aktif() -> int: return clampi(int(_bilgi().get("aktif", 1)), 1, SAYI)
static func ozet(n: int) -> Dictionary: return _bilgi().ozet.get(str(n), {})

# çalışan kariyeri n. yuvaya kaydet (oz: kartın özeti; boşsa yuva boş sayılır). Bir dosya bile yazılamazsa false döner;
# çağıran yuvayı değiştirmez, çalışan dosyalar ve bellekteki kariyer olduğu gibi kalır.
static func park(n: int, oz: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(_yuva(n))
	if not DirAccess.dir_exists_absolute(_yuva(n)): return false
	for a in DOSYALAR:
		if not _kopya("user://" + a, _yuva(n) + "/" + a, n): return false
	var b := _bilgi().duplicate(true)
	if oz.is_empty(): b.ozet.erase(str(n))
	else: b.ozet[str(n)] = oz
	return _yaz(b)

# n. yuvayı çalışan dosyalara aç (boş yuvaysa çalışan dosyalar silinir: yeni kariyer). Geçiş önce yuvalar.json'a
# "gecis" olarak yazılır, bitince silinir: uygulama yarıda kapanırsa onar() açılışta geçişi tamamlar (karışık kayıt kalmaz).
static func ac(n: int) -> bool:
	var b := _bilgi().duplicate(true); b.gecis = n
	if not _yaz(b): return false
	for a in DOSYALAR:
		if not _kopya(_yuva(n) + "/" + a, "user://" + a, n): return false   # "gecis" diskte kalır: onar() yeniden dener
	b = b.duplicate(true); b.aktif = n; b.erase("gecis")
	return _yaz(b)

static func gecis_var() -> bool: return _bilgi().has("gecis")

# yarıda kalmış yuva geçişini tamamla (Lig.yukle başında çağrılır). Geçiş yoksa ya da tamamlandıysa true; tamamlanamadıysa
# false: çalışan dosyalar karışık olabilir, çağıran onları yüklemez ve kaydetmez.
static func onar() -> bool:
	if _liste_kilitli: _b = {}
	var b := _bilgi()
	if _liste_kilitli: return false
	if not b.has("gecis"): return true
	return ac(clampi(int(b.gecis), 1, SAYI))

# yuvayı sil; bir dosya bile silinemezse özet kalır (kart ve Sil düğmesi görünür, yeniden denenebilir)
static func sil(n: int) -> bool:
	if not _yuva_dosyalarini_sil(n): return false
	var b := _bilgi().duplicate(true); b.ozet.erase(str(n))
	return _yaz(b)

# çalışan dosyaları ve yarım kalmış .tmp/.eski kopyalarını sil; biri bile kalırsa false
# yalnız yuvanın dosyalarını sil (yuvalar.json'a yazmaz); biri bile kalırsa false
static func _yuva_dosyalarini_sil(n: int) -> bool:
	var tamam := true
	for a in DOSYALAR:
		for e in EKLER:
			var p: String = _yuva(n) + "/" + a + e
			if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
			if FileAccess.file_exists(p): tamam = false
	return tamam

static func calisani_sil() -> bool:
	var tamam := true
	for a in DOSYALAR:
		if not kayit_sil("user://" + a): tamam = false
	return tamam

# Verilerimi sil: önce çalışan dosyalar (ve yarım kalmış .tmp/.eski kopyaları), sonra yuvalar, en son yuvalar.json.
# Çalışan bir dosya silinemezse yuvalar.json (ve içindeki geçiş işareti) kalır: karışık kayıt "1. kariyer" diye açılmaz.
static func hepsini_sil() -> bool:
	if not calisani_sil(): return false
	# toplu silmede yuvalar.json yeniden yazılmaz (yazılamasa da dosyalar silinir); her yuva denenir, biri kalırsa
	# yuvalar.json ve geçiş işareti de kalır (yeniden denenebilir)
	var tamam := true
	for n in range(1, SAYI + 1):
		if not _yuva_dosyalarini_sil(n): tamam = false
	if not tamam: return false
	for p in [BILGI, BILGI + ".tmp", BILGI + ".eski", BILGI + ".bozuk"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		if FileAccess.file_exists(p): tamam = false
	_b = {}; _kurtarma_bekliyor = false; _kurtarma = ["", ""]; _liste_yok = false; _liste_kilitli = false; _kurtarilan.erase("liste")
	return tamam
