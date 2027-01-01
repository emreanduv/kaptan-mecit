# Kaptan Mecit 3 — lig modu: tam sezon fikstürü (çift devreli, her takım her takımla bir içeride bir dışarıda),
# puan tablosu (O G B M A Y Av P), kullanıcının haftalık maçı; diğer maçlar Taktik kadroları ve güç değerleriyle hızlı simüle.
# Kayıt: user://km3-lig.json ("Verilerimi sil" bunu da siler). Ekran (arayuz/lig_ekran.gd) ve VR (vr/vr.gd) aynı satırları kullanır.
extends RefCounted
class_name Lig

const KAYIT := "user://km3-lig.json"
const SURUM := 1

var veri: Dictionary            # takimlar.json
var d: Dictionary = {}          # sezon durumu (boşsa sezon yok)
var son_rapor := ""             # son lig maçının raporu (ana doldurur)
var kip := "lig"                # lig ekranı ne gösteriyor: "lig", "kupa" ya da "yol" (1923 Yolu, motor/yol.gd)
var kupa := {}                  # kupa durumu (boşsa kupa yok); kayıt: user://km3-kupa.json
var kur_kupa := 0
var kur_kupa_takim := 0
const KUPA_KAYIT := "user://km3-kupa.json"
var _krng := RandomNumberGenerator.new()   # kupa simülasyonu: tek üreteç (web'de aynı milisaniyede yeni üreteçler aynı tohumu alıyordu)
var kur_lig := 0                # kurulum ekranında seçilen lig / takım
var kur_takim := 0
var mesaj := ""
var _birak_onay := 0.0
var son_hafta: Array = []       # en son oynanan haftanın maçları (ekranda "Haftanın sonuçları")
var diz := ""                   # kullanıcının ana menüde seçtiği diziliş ("" = Otomatik); kadro görünümü maçtaki ilk 11'i gösterir
var gorunum := "tablo"          # sol panel: "kadro" (kulübün kadrosu), "tablo" (puan durumu), "fikstur" (kulübün sezon fikstürü), "goller" (gol krallığı), "odul" (sezon ödülleri), "ist" (lig istatistikleri), "seyir" (sezon seyri: hafta hafta sıra), "haber" (haberler) ya da "tarih" (kulübün sezon sezon tarihçesi)
const GOL_AGIRLIK := {"F": 5.0, "O": 1.8, "D": .55, "G": 0.0}   # simüle maçta golü kimin attığı: mevkiye göre pay

func _init(v: Dictionary) -> void:
	veri = v
	alt_lig_ekle(veri)
	yukle()

# ---------- 2. ligler (G40; Champion Battle Manager 4.10.0'ın karşılığı) ----------
# veri/altlig.json (araclar/alt-lig/alt_lig_yap.py): her ülkenin 2. ligi, kurmaca kadrolarıyla. Ligler takimlar.json'un sonuna eklenir,
# kadrolar Taktik havuzuna. Her kulüp "hl" (kadrosunun durduğu lig) taşır: küme düşen/çıkan kulüp kadrosunu yanında götürür.
# Lig üyeliği (kim hangi ligde) kariyer kaydında d.uye'de durur; açılışta uygulanır, kariyer silinince ilk hâline döner.
static var _orj := {}   # lig id → ilk üye listesi (kulüp sözlükleri)
static func alt_lig_ekle(v: Dictionary) -> void:
	if v.get("_alt", false): return
	v["_alt"] = true
	Taktik.yukle()
	var f := FileAccess.get_file_as_string("res://veri/altlig.json")
	var j = JsonOku.metin(f) if f != "" else null
	if j is Dictionary:
		var var_olan := {}
		for l in v.ligler: var_olan[str(l.id)] = true
		for l in j.get("ligler", []):
			if var_olan.has(str(l.ust)) and not var_olan.has(str(l.id)): v.ligler.append(l)
		for k in j.get("havuz", {}): Taktik.V.havuz[k] = j.havuz[k]
	if not Duzen.bos_mu(): Duzen.uygula(v)   # 2. lig kulüplerinin düzenlemesi (ana.gd'deki ilk uygulama 2. ligler eklenmeden önce)
	_orj.clear()
	for l in v.ligler:
		for t in l.takimlar:
			if not t.has("hl"): t["hl"] = str(l.id)
		_orj[str(l.id)] = (l.takimlar as Array).duplicate()

func _orj_geri() -> void:   # bütün ligler ilk üyeliğine döner (yeni kariyer)
	for l in veri.ligler:
		if _orj.has(str(l.id)): l.takimlar = (_orj[str(l.id)] as Array).duplicate()

func _uye_uygula(U: Dictionary) -> void:   # kayıttaki üyelik: {lig id: [kulüp id, ...]} — yalnız aynı ülkenin iki ligi arasında
	_orj_geri()
	var tum := {}
	for lid in U:
		var li := _lig_i(str(lid))
		if li < 0: return
		for t in veri.ligler[li].takimlar: tum[str(t.id)] = t
	for lid in U:
		var A: Array = []
		for id in U[lid]:
			if not tum.has(str(id)): _orj_geri(); return
			A.append(tum[str(id)])
		veri.ligler[_lig_i(str(lid))].takimlar = A

func es_lig(li: int) -> int:   # aynı ülkenin öteki kümesi (2. lig ↔ üst lig); yoksa -1
	var L: Dictionary = veri.ligler[li]
	if L.has("ust"): return _lig_i(str(L.ust))
	for i in veri.ligler.size():
		if str(veri.ligler[i].get("ust", "")) == str(L.id): return i
	return -1
func alt_mi() -> bool: return lig_veri().has("ust")
static func _hk(t: Dictionary, lid: String) -> String: return str(t.get("hl", lid)) + ":" + str(t.id)   # kulübün Taktik havuzu anahtarı
static func lig_olcek(L: Dictionary) -> float:   # para ölçeği; 2. lig üst ligin ≈%30'u (CBM: 2. lig itibarı üst ligin %78'i, gelirler çok daha küçük)
	if L.has("ust"): return float(LIG_OLCEK.get(str(L.ust), .4)) * .3
	return float(LIG_OLCEK.get(str(L.get("id", "")), .4))

# ---------- kayıt ----------
func var_mi() -> bool: return not d.is_empty()

# Kariyer yuvası geçişi tamamlanamadıysa (disk dolu, dosya yazılamıyor) çalışan dosyalar iki kariyerin karışımı olabilir:
# hiçbiri yüklenmez ve hiçbir kayıt yazılmaz (kaydet/kupa_kaydet/mk_kaydet/sil durur), KARİYERLER ekranı açık kalır,
# bir yuvaya dokunmak geçişi yeniden dener. Kilit, geçiş tamamlanınca kendiliğinden kalkar.
var kariyer_kilit := false
const KILIT_MESAJ := ["Kariyer yuvası değiştirilemedi (yer kalmamış olabilir). Yer açıp bir kariyere yeniden dokun; kayıtların korunuyor.", "Could not switch career slot (storage may be full). Free some space and tap a career again; your saves are safe."]
func yukle() -> void:
	kariyer_kilit = not Kariyer.onar()   # yarıda kalmış kariyer yuvası geçişi varsa önce tamamla
	_krng.randomize()
	if not kariyer_kilit and Kariyer.liste_kayip(): _yuva_listesi_kur()
	if kariyer_kilit:
		kupa = {}; mk = {}; d = {}; son_hafta = []; yol = {}
		secim = true; mesaj = _kilit_mesaj()
		return
	_yuva_sor = false; _sor_bekleyen = -1; _yuva_sec = 0
	yol_yukle()
	_kariyer_yukle(KAYIT, KUPA_KAYIT, MILLI_KAYIT)

func _kariyer_yukle(lig_yol: String, kupa_yol: String, mk_yol: String) -> void:   # çalışan dosyalar ya da bir yuva
	kupa_yukle(kupa_yol)
	mk_yukle(mk_yol)
	d = {}
	var j = Kariyer.kayit_oku(lig_yol)
	if typeof(j) != TYPE_DICTIONARY or int(j.get("surum", 0)) != SURUM: return
	# bozuk / eski kayıt: lig ya da takım artık yoksa yok say
	var li := int(j.get("lig", -1))
	if li < 0 or li >= veri.ligler.size(): return
	if j.has("uye"): _uye_uygula(j.uye)
	if (j.get("takimlar", []) as Array).size() != veri.ligler[li].takimlar.size(): return
	d = j
	if not d.has("golcu") or (d.golcu as Array).size() != (d.takimlar as Array).size():   # gol krallığından önceki kayıt
		d.golcu = _golcu_kur(li); d.goller = {}
	if not d.has("goller"): d.goller = {}
	if not d.has("oyn"): d.oyn = {}          # oyuncu karnesinden önceki kayıt
	if not d.has("tarih"): d.tarih = []      # tarihçeden önceki kayıt
	if not d.has("hedef"): d.hedef = _hedef_kur()   # yönetim beklentisinden önceki kayıt
	if not d.has("alt"): d.alt = []; d.altg = []; _altyapi_gelir()   # altyapıdan önceki kayıt: bu sezonun gençleri şimdi gelir
	if int(d.hafta) > 0: son_hafta = d.fikstur[int(d.hafta) - 1]
	_gel_bagla()   # 0.31.0

# yuvalar.json kayıp: on yuvanın kartı kendi dosyalarından kurulur. Çalışan kariyerin yuvası kaydındaki damgadan bulunur.
# Damgasız eski kayıtta: önceki kopyası kesin belliyse o yuva, değilse boş yuva; boş yuva da yoksa oyuncuya sorulur.
# Hiçbir durumda sorulmadan bir kariyerin yerine yazılmaz.
var _yuva_sor := false      # hangi yuvanın yerine geçeceği oyuncuya soruluyor (kariyer_kilit açık)
var _sor_bekleyen := -1
var _yuva_sec := 0          # oyuncunun seçtiği yuva
func _yuva_listesi_kur() -> void:
	_kariyer_yukle(KAYIT, KUPA_KAYIT, MILLI_KAYIT)
	var cd: Dictionary = d; var co := kariyer_ozet(); _bellek_bosalt()
	var dm := [KAYIT, KUPA_KAYIT, MILLI_KAYIT].map(Kariyer.damga).filter(func(x): return x > 0)
	var oz := {}; var ayni: Array = []; var bos := 0
	for n in range(1, Kariyer.SAYI + 1):
		var Y: Array = Kariyer.DOSYALAR.map(func(a): return Kariyer.yuva_yolu(n, a))
		var dolu := Kariyer.yuva_dolu(n); var o := {}; var sd := {}; var zaman := 0
		if dolu:
			_kariyer_yukle(Y[0], Y[1], Y[2]); o = kariyer_ozet(); sd = d; _bellek_bosalt()
			for p in Y:
				if FileAccess.file_exists(p): zaman = maxi(zaman, FileAccess.get_modified_time(p))
			# dosyaların hepsi boş kayıtsa ({}: bırakılmış kupa) yuva boştur; açılamayan kayıt boş görünüp üstüne yazılmasın
			if o.is_empty() and Y.all(func(p): return not Kariyer._kurtarilan.has(p) and not Kariyer._okunamayan.has(p) and (not FileAccess.file_exists(p) or Kariyer.kayit_oku(p) == {})): dolu = false
			elif o.is_empty(): o = {"tur": "kupa", "kulup": _hb("Açılamayan kayıt", "Unreadable save"), "lig": "", "sezon": ""}
		if not dolu:
			if bos == 0: bos = n
			continue
		o.t = zaman; oz[str(n)] = o
		if int(sd.get("yuva", 0)) == 0 and _eski_hali(sd, cd): ayni.append(n)
	var a := bos
	if Kariyer.kariyer_okunamayan(): a = -1   # çalışan dosya var ama şu an açılamıyor: yok sayılıp üstüne yazılmaz
	elif not dm.is_empty(): a = dm[0]
	elif _yuva_sec > 0: a = _yuva_sec
	elif co.is_empty(): a = bos if bos > 0 else 1
	elif ayni.size() == 1 and (bos == 0 or not cd.has("ch")): a = ayni[0]   # aynı challenge iki yuvada aynı başlar: kopya sayılmaz
	_yuva_sor = a == 0
	if a < 1:
		Kariyer.liste_goster(oz); kariyer_kilit = true; return
	# on yuva dolu ve çalışan kariyer yok, ya da geçiş yarıda kalmış (dosyalar iki kariyerin karışımı; ikisi de park edilmişti)
	var ac := oz.has(str(a)) and (co.is_empty() and bos == 0 or dm.any(func(x): return x != a))
	# geçiş ilk dosyada (lig) kesilmiş: kalanlar yuvadakiyle aynı ama yuvanın ligi çalışanda yok; yuvadan tamamlanır
	if not ac and FileAccess.file_exists(Kariyer.yuva_yolu(a, Kariyer.DOSYALAR[0])) and not FileAccess.file_exists(KAYIT):
		ac = Kariyer.DOSYALAR.all(func(x): return not FileAccess.file_exists("user://" + x) or FileAccess.get_file_as_string("user://" + x) == FileAccess.get_file_as_string(Kariyer.yuva_yolu(a, x)))
	if co.is_empty() and not ac: oz.erase(str(a))
	Kariyer.liste_yaz(a, oz)
	if ac: kariyer_kilit = not Kariyer.ac(a)
func _kilit_mesaj() -> String:
	if _yuva_sor: return _hb("Kariyer listesi kayboldu ve on yuva da dolu. Son oynadığın kariyer hangi yuvadaydı? O yuvaya dokun.", "The career list was lost and all ten slots are full. Which slot was your latest career in? Tap that slot.")
	return _hb(KILIT_MESAJ[0], KILIT_MESAJ[1])
func _eski_hali(e: Dictionary, y: Dictionary) -> bool:   # e, y kariyerinin önceki bir kaydı mı (oynanmış sonuçları aynı mı)
	if e.is_empty() or y.is_empty() or int(e.lig) != int(y.lig) and int(e.sezon) == int(y.sezon): return false
	if int(e.sezon) == int(y.sezon):
		var h := int(e.hafta)
		return h > 0 and h <= int(y.hafta) and int(e.takim) == int(y.takim) and (e.fikstur as Array).slice(0, h) == (y.fikstur as Array).slice(0, h)
	var n: int = (e.get("tarih", []) as Array).size()
	return int(e.sezon) < int(y.sezon) and n > 0 and (y.get("tarih", []) as Array).slice(0, n) == e.tarih

func kaydet() -> void:
	if d.is_empty() or kariyer_kilit: return
	Kariyer.kayit_yaz(KAYIT, d)

func sil() -> void:
	if kariyer_kilit: return
	_bellek_bosalt()
	Kariyer.kayit_sil(KUPA_KAYIT)
	mk_kaydet()
	Kariyer.kayit_sil(KAYIT)

# Verilerimi sil (mola.gd): kilitliyken de çalışır (kullanıcının açık isteği). Bellek boşalır, bütün kariyer dosyaları silinir;
# her şey silindiyse kilit kalkar. Bir dosya silinemezse false: geçiş işareti ve kilit kalır.
func verileri_sil() -> bool:
	if kariyer_kilit: _bellek_bosalt()
	else: sil()
	yol = {}; var ok := Kariyer.kayit_sil(Yol.KAYIT)
	ok = Kariyer.hepsini_sil() and ok
	if ok: kariyer_kilit = false
	return ok

# bellekteki kariyeri boşalt (dosyalara dokunmaz): sil() ve kariyer yuvası değişimi
func _bellek_bosalt() -> void:
	son_rapor = ""
	kupa = {}
	if mk_var(): _mk_geri()
	mk = {}
	d = {}; son_hafta = []; mesaj = ""; gorunum = "tablo"
	Taktik.GEL = {}; _yas_on.clear()   # 0.31.0
	_orj_geri()

# ---------- kariyer yuvaları (motor/kariyer.gd; 19 Ara 2026, Emre: "new game & load game geçişi olmalı") ----------
# Ana menüden Lig · Kupalar açılınca secim = true: KARİYERLER ekranı (on yuva). Satırlar: "Kariyer n" (aktifse devam,
# doluysa yükle, boşsa yeni kariyer) ve "Kariyeri sil n" (iki dokunuş). Ekran ve VR aynı satırları kullanır.
var secim := false
var _sil_bekleyen := -1; var _sil_zaman := -10.0   # tek bekleyen silme onayı (Sil 1 → Sil 2 → Sil 1 silmez)
var _aktif_oz := {}   # KARİYERLER ekranı açıkken çalışan kariyerin özeti (açılışta bir kez)
func secim_ac() -> void:
	secim = true; _sor_bekleyen = -1; mesaj = _kilit_mesaj() if kariyer_kilit else ""; _aktif_oz = kariyer_ozet()
	_sil_bekleyen = -1   # ekran yeniden açılınca eski silme onayı geçmez
func kariyer_ozet() -> Dictionary:   # yuva kartının özeti; kariyer yoksa boş
	var o := {}
	if var_mi():
		var t := takim(biz())
		var pu := 0
		for x in tablo():
			if int(x.i) == biz(): pu = int(x.P)
		o = {"tur": "issiz" if issiz() else "lig", "kulup": str(t.ad), "c1": str(t.get("c1", "#1f3b38")), "c2": str(t.get("c2", "#ffffff")),
			"lig": str(lig_veri().ad), "sezon": sezon_adi(), "hafta": mini(int(d.hafta) + 1, hafta_sayisi()), "hs": hafta_sayisi(),
			"bitti": bitti(), "sira": sira_biz(), "puan": pu}
	elif mk_var():
		var mt := mk_takim()
		o = {"tur": "milli", "kulup": str(mt.get("ad", "")), "c1": str(mt.get("c1", "#1f3b38")), "c2": str(mt.get("c2", "#ffffff")), "lig": str(kupa_tanim("mil").ad), "sezon": str(mk_yil())}
	elif kupa_var():
		var kt := kupa_takim(kupa.ben)
		o = {"tur": "kupa", "kulup": str(kt.get("ad", "")), "c1": str(kt.get("c1", "#1f3b38")), "c2": str(kt.get("c2", "#ffffff")), "lig": str(kupa_tanim(str(kupa.id)).ad), "sezon": ""}
	if not o.is_empty(): o.t = int(Time.get_unix_time_from_system())
	return o
func yuva_ozet(n: int) -> Dictionary:
	if kariyer_kilit or n != Kariyer.aktif(): return Kariyer.ozet(n)
	return _aktif_oz if secim else kariyer_ozet()
func yuva_var() -> bool:   # en az bir kayıtlı kariyer var mı (yoksa doğrudan yeni kariyer kurulumu)
	for n in range(1, Kariyer.SAYI + 1):
		if not yuva_ozet(n).is_empty(): return true
	return false
func yuva_satirlari() -> Array:
	var r: Array = []
	for n in range(1, Kariyer.SAYI + 1):
		r.append("Kariyer %d" % n)
		if not yuva_ozet(n).is_empty(): r.append("Kariyeri sil %d" % n)
	r.append("Ana menü")
	return r
func yuva_metni(n: int) -> String:   # kartın ikinci satırı ve VR metni
	var o := yuva_ozet(n)
	if o.is_empty(): return _hb("Boş yuva", "Empty slot")
	match str(o.get("tur", "lig")):
		"milli": return _hb("Milli takım", "National team") + "  ·  " + str(o.lig) + "  ·  " + str(o.sezon)
		"kupa": return _hb("Kupa", "Cup") + "  ·  " + str(o.lig)
		"issiz": return str(o.lig) + "  ·  " + str(o.sezon) + "  ·  " + _hb("İşsiz, teklif bekliyor", "Out of work")
	var h := _hb("Sezon bitti", "Season over") if bool(o.get("bitti", false)) else _hb("Hafta %d/%d", "Week %d/%d") % [int(o.hafta), int(o.hs)]
	return str(o.lig) + "  ·  " + str(o.sezon) + "  ·  " + h + "  ·  " + _hb("%d.  ·  %d puan", "#%d  ·  %d pts") % [int(o.sira), int(o.puan)]
func yuva_eylem_adi(n: int) -> String:
	if yuva_ozet(n).is_empty(): return _hb("Yeni kariyer", "New career")
	return _hb("Devam et", "Continue") if n == Kariyer.aktif() else _hb("Yükle", "Load")
func yuva_ac(n: int) -> void:
	_sil_bekleyen = -1
	if kariyer_kilit or Kariyer.gecis_var():
		if _yuva_sor:   # iki basışlı: o yuvadaki önceki kopya .bozuk adıyla saklanır
			if _sor_bekleyen != n:
				_sor_bekleyen = n; mesaj = _hb("Son oynadığın kariyer %d. yuvadaki kariyerin (%s) yerine geçer. Onaylamak için bir kez daha bas.", "Your latest career will replace the one in slot %d (%s). Press again to confirm.") % [n, str(yuva_ozet(n).get("kulup", ""))]
				return
			_sor_bekleyen = -1
			if not Kariyer.yuvayi_sakla(n): mesaj = _hb(KILIT_MESAJ[0], KILIT_MESAJ[1]); return
			_yuva_sec = n; yukle(); _yuva_sec = 0; _aktif_oz = kariyer_ozet(); return
		# yarıda kalmış geçiş: önce onu tamamla (çalışan dosyalar karışık olabilir, park edilmez)
		yukle()
		if kariyer_kilit: return
		_aktif_oz = kariyer_ozet()   # kurtarılan kariyerin özeti (kilitli açılışta boştu; boş sanılıp kurulum açılmasın)
	var a := Kariyer.aktif()
	var bos := yuva_ozet(n).is_empty()
	if n != a:
		# çalışan kariyer kendi yuvasına; yazılamazsa (disk dolu) hiçbir şey değişmez, kariyer kaybolmaz
		# park diskteki dosyaları kopyalar: daha önce yazılamamış ilerleme varsa önce bellekten yazılır
		if not _bellegi_yaz() or not Kariyer.park(a, kariyer_ozet()):
			mesaj = _hb("Kariyer kaydedilemedi (yer kalmamış olabilir); yuva değiştirilmedi.", "Could not save the career (storage may be full); slot not changed.")
			return
		_bellek_bosalt()
		if not Kariyer.ac(n):
			Kariyer.ac(a)   # geri al: park edilen kariyer az önce yazıldı; bu da olmazsa geçiş işareti kalır, yukle() kilitler
		yukle()
		if kariyer_kilit: return
		if Kariyer.aktif() != n:
			mesaj = _hb("Kariyer açılamadı (yer kalmamış olabilir); önceki kariyerin yerinde.", "Could not open the career (storage may be full); your previous career is still here.")
			return
	secim = false; mesaj = ""; gorunum = "tablo"
	if bos: kip = "lig"   # boş yuva: yeni lig kariyeri kurulumu (önceki kariyer kupa kipindeyse de)
	else: kip = "lig" if (var_mi() or not (kupa_var() or mk_var())) else "kupa"
func _bellegi_yaz() -> bool:   # boş olanlar yazılmaz ve silinmez
	# biri şu an okunamıyorsa bellektekiler eksik olabilir (kupa yoksa milli görev geri alınır): hiçbirine yazılmaz
	if Kariyer.kariyer_okunamayan(): return false
	var ok := true
	for x in [[KAYIT, d], [KUPA_KAYIT, kupa], [MILLI_KAYIT, mk]]:
		if not (x[1] as Dictionary).is_empty() and not Kariyer.kayit_yaz(x[0], x[1]): ok = false
	return ok
func yuva_sil(n: int) -> void:
	var simdi := Time.get_ticks_msec() / 1000.0
	if _sil_bekleyen != n or simdi - _sil_zaman > 4.0:
		_sil_bekleyen = n; _sil_zaman = simdi
		mesaj = _hb("Emin misin? %d. kariyer silinir (%s); silmek için bir kez daha bas.", "Are you sure? Career %d (%s) will be deleted; press again to delete.") % [n, str(yuva_ozet(n).get("kulup", ""))]
		return
	_sil_bekleyen = -1
	if kariyer_kilit:
		mesaj = _kilit_mesaj(); return
	# önce yuvanın kopyaları ve özeti (başarısız olabilir); ancak o tamamsa çalışan kariyer silinir: aksi halde kart ve Sil
	# düğmesi kalır, yeniden denenebilir (ChatGPT incelemesi #72, ikinci tur)
	if not Kariyer.sil(n):
		mesaj = _hb("%d. kariyer tam silinemedi; yeniden dene.", "Career %d could not be fully deleted; try again.") % n; return
	if n == Kariyer.aktif():
		# çalışan kariyer: önce dosyalar (yan kopyalarıyla) silinir ve doğrulanır; biri kalırsa bellekteki kariyer, kart ve
		# Sil kalır (yeniden denenebilir); ancak hepsi silinince bellek boşalır
		if not Kariyer.calisani_sil():
			_calisani_geri_yaz()   # yarısı silinen dosyalar bellekten geri yazılır: kapanırsa karışık kayıt kalmaz
			mesaj = _hb("%d. kariyer tam silinemedi; yeniden dene.", "Career %d could not be fully deleted; try again.") % n; return
		_bellek_bosalt(); _aktif_oz = {}
	mesaj = _hb("%d. kariyer silindi.", "Career %d deleted.") % n
# bellekteki kariyeri çalışan dosyalara yeniden yaz (yarıda kalan çalışan yuva silmesinden sonra)
func _calisani_geri_yaz() -> void:
	kaydet()
	if not kupa.is_empty(): kupa_kaydet()
	mk_kaydet()
func _yuva_no(s: String) -> int: return int(s.get_slice(" ", s.get_slice_count(" ") - 1))

# ---------- sezon ----------
func lig_veri() -> Dictionary: return veri.ligler[int(d.lig)] if var_mi() else veri.ligler[kur_lig]
func takim(i: int) -> Dictionary: return lig_veri().takimlar[i]
func biz() -> int: return int(d.takim)
func hafta_sayisi() -> int: return (d.fikstur as Array).size()
func bitti() -> bool: return int(d.hafta) >= hafta_sayisi()

func yeni_sezon(lig: int, tk: int, sezon := 1, tarih: Array = []) -> void:
	var L: Array = veri.ligler[lig].takimlar
	var n := L.size()
	Taktik.GEL = {}   # 0.31.0: yeni kariyer (sonraki_sezon gelişimi geri bağlar)
	# güç: asistanın kurduğu ilk 11'in mevkiye uyumlu ortalama yeteneği (Taktik), yoksa kulübün güç puanından
	var guc: Array = []
	var golcu: Array = []
	for t in L:
		var k := Taktik.kadro_kur(t, veri.ligler[lig].id)
		guc.append(snappedf(float(k.get("guc", 40.0 + 9.0 * float(t.str))), .01))
		golcu.append(_golcu_listesi(k))
	d = {"surum": SURUM, "lig": lig, "takim": tk, "sezon": sezon, "hafta": 0, "takimlar": range(n),
		"guc": guc, "fikstur": gercek_fikstur(lig), "sampiyon": -1, "golcu": golcu, "goller": {}, "oyn": {}, "tarih": tarih}
	if d.fikstur.is_empty(): d.fikstur = fikstur_uret(n, randi())
	d.hedef = _hedef_kur()
	d.alt = []; d.altg = []
	if sezon == 1: _altyapi_gelir(); _teklif_uret()
	son_hafta = []
	mesaj = ""
	kaydet()

# gol krallığı: her kulübün ilk 11'i ve gol atma payı (forvet > orta saha > defans, kaleci atmaz) — [[ad, pay], ...]
static func _golcu_listesi(k: Dictionary) -> Array:
	var r: Array = []
	for o in k.get("oy", []):
		var w: float = GOL_AGIRLIK.get(str(o.get("rol", "O")), 1.0)
		if w > 0.0: r.append([str(o.n), w])
	return r

func _golcu_kur(lig: int) -> Array:
	var r: Array = []
	for t in veri.ligler[lig].takimlar: r.append(_golcu_listesi(Taktik.kadro_kur(t, veri.ligler[lig].id)))
	return r

func _gol_yaz(ti: int, ad: String, n := 1) -> void:
	var k := str(ti) + "|" + ad
	d.goller[k] = int(d.goller.get(k, 0)) + n

# simüle edilen maçta n golü kulübün oyuncularına paylarına göre dağıt
func _gol_dagit(ti: int, n: int, rng: RandomNumberGenerator) -> void:
	var G: Array = d.golcu[ti]
	if ti == biz():   # cezalı ya da sakat oyuncumuz bu maçta oynamadı, gol atamaz
		var Y := yoklar()
		var G2: Array = G.filter(func(g): return not Y.has(str(g[0])))
		if not G2.is_empty(): G = G2
	if G.is_empty(): return
	var top := 0.0
	for g in G: top += float(g[1])
	for _k in n:
		var x := rng.randf() * top
		for g in G:
			x -= float(g[1])
			if x <= 0.0: _gol_yaz(ti, str(g[0])); break

# gol krallığı (ekran ve VR): [sıra, oyuncu, kulüp kısa adı, kulüp, gol, biz mi] — eşit golde aynı sıra
func gol_krallari(n := 20) -> Array:
	var L: Array = []
	for k in d.get("goller", {}):
		var p := (k as String).split("|", true, 1)
		L.append([int(p[0]), p[1], int(d.goller[k])])
	# tam sıralama: gol, ad, takım (aynı kısa ad iki takımda olabilir; eşitlikte sıra sözlük düzenine kalınca kayıttan yüklenen lig farklı liste veriyordu)
	L.sort_custom(func(a, b): return a[2] > b[2] if a[2] != b[2] else (a[1] < b[1] if a[1] != b[1] else a[0] < b[0]))
	var r: Array = []
	var sira := 0
	for k in mini(n, L.size()):
		if k == 0 or L[k][2] != L[k - 1][2]: sira = k + 1
		r.append([sira, L[k][1], takim(L[k][0]).kisa, takim(L[k][0]).ad, L[k][2], L[k][0] == biz()])
	return r

func gol_krali_metni() -> String:
	var g := gol_krallari(1)
	if g.is_empty(): return ""
	return "%s (%s) · %d gol" % [g[0][1], g[0][2], g[0][4]]

# gerçek fikstür: ligin bu sezonki gerçek maç sırası (veri/fikstur.json; openfootball, yalnız eşleşme sırası —
# kulüpler ve sonuçlar oyunun kendisidir). Eşleşme eksik/hatalıysa boş döner, çember yöntemine düşülür.
func gercek_fikstur(lig: int) -> Array:
	var f := FileAccess.open("res://veri/fikstur.json", FileAccess.READ)
	if f == null: return []
	var j = JsonOku.metin(f.get_as_text())
	if not (j is Dictionary): return []
	var lg: Dictionary = veri.ligler[lig]
	var H: Array = j.get("ligler", {}).get(lg.id, [])
	var sira := {}
	for i in lg.takimlar.size(): sira[lg.takimlar[i].id] = i
	var n: int = lg.takimlar.size()
	if H.size() != 2 * (n - 1): return []
	var out: Array = []
	for h in H:
		var hafta: Array = []
		for mc in h:
			if not (sira.has(mc[0]) and sira.has(mc[1])): return []
			hafta.append([sira[mc[0]], sira[mc[1]], -1, -1])
		if hafta.size() != n / 2: return []
		out.append(hafta)
	return out

# çember yöntemi: n takım (tekse "bay" eklenir), n-1 hafta ilk devre, ikinci devre ev/deplasman ters.
# maç: [ev, deplasman, ev golü, deplasman golü] (oynanmadıysa gol -1)
static func fikstur_uret(n: int, tohum: int) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = tohum
	var sira: Array = range(n)
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i); var t = sira[i]; sira[i] = sira[j]; sira[j] = t
	if n % 2 == 1: sira.append(-1)
	var m := sira.size()
	var ilk: Array = []
	var son_ev := {}; var ev_say := {}     # ev/deplasman dengesi: art arda ikiden fazla iç saha / deplasman olmasın
	for r in m - 1:
		var hafta: Array = []
		for k in m / 2:
			var a: int = sira[k]; var b: int = sira[m - 1 - k]
			if a < 0 or b < 0: continue
			var ea: int = son_ev.get(a, 0); var eb: int = son_ev.get(b, 0)     # +: art arda iç saha sayısı, -: deplasman
			var a_ev: bool
			if ea != eb: a_ev = ea < eb
			elif ev_say.get(a, 0) != ev_say.get(b, 0): a_ev = ev_say.get(a, 0) < ev_say.get(b, 0)
			else: a_ev = rng.randi() % 2 == 0
			var e := a if a_ev else b; var dp := b if a_ev else a
			hafta.append([e, dp, -1, -1])
			ev_say[e] = ev_say.get(e, 0) + 1
			son_ev[e] = maxi(son_ev.get(e, 0), 0) + 1; son_ev[dp] = mini(son_ev.get(dp, 0), 0) - 1
		ilk.append(hafta)
		# döndür: ilk sabit, gerisi bir kayar
		var son = sira.pop_back(); sira.insert(1, son)
	var ikinci: Array = []
	for h in ilk:
		var y: Array = []
		for mc in h: y.append([mc[1], mc[0], -1, -1])
		ikinci.append(y)
	return ilk + ikinci

func sonraki_mac() -> Array:
	if not var_mi() or bitti(): return []
	for mc in d.fikstur[int(d.hafta)]:
		if int(mc[0]) == biz() or int(mc[1]) == biz(): return mc
	return []

# hızlı simülasyon: güç farkına göre beklenen gol (Poisson), ev sahibi avantajı
func sim_mac(e: int, dp: int, rng: RandomNumberGenerator) -> Array:
	var ge: float = _guc_m(e); var gd: float = _guc_m(dp)
	var le := 1.42 * exp(.016 * (ge - gd)); var ld := 1.12 * exp(.016 * (gd - ge))
	var A: Array = ANTRENMAN[antrenman()]   # 0.14.0: antrenman odağı (yalnız bizim maçımızda)
	if e == biz(): le *= float(A[4]); ld *= float(A[5])
	elif dp == biz(): ld *= float(A[4]); le *= float(A[5])
	return [_poisson(le, rng), _poisson(ld, rng)]

static func _poisson(l: float, rng: RandomNumberGenerator) -> int:
	var L := exp(-minf(l, 6.0)); var k := 0; var p := 1.0
	while true:
		p *= rng.randf()
		if p <= L or k >= 9: break
		k += 1
	return k

# kullanıcının maçı bitti: biz / rakip golleri (maç motorunda kullanıcı her zaman T[0]). Haftanın kalanını simüle et, haftayı ilerlet.
# golcuk: maç motorunun gol olayları [{"n": ad, "team": 0 biz / 1 rakip}] — gol krallığına yazılır (kendi kalesine gol sayılmaz);
# boşsa goller kadrolara simüle maçtaki gibi dağıtılır.
# oyuncular: maç raporundaki bizim oyuncular [{"n", "not_", "a"}, ...] — oyuncu karnesine (maç, asist, not ortalaması) yazılır.
# kartlar: maç motorunun bizim kartlarımız [[0, ad, "S"/"K"], ...] (boş olabilir); null ise (eski çağrı) simüle maçtaki gibi üretilir.
# sakatlar: maç motorunda sakatlanan oyuncularımızın adları (0.13.0); motor sakatlık üretmediyse boş.
func kullanici_sonuc(g_biz: int, g_rakip: int, golcuk: Array = [], oyuncular: Array = [], kartlar = null, sakatlar: Array = [], xg: Array = []) -> void:
	var mc := sonraki_mac()
	if mc.is_empty(): return
	if xg.size() == 2: xg_yaz(float(xg[0]), float(xg[1]), g_biz, g_rakip)   # 0.22.0
	_mac_kartlari = kartlar
	_mac_sakatlari = sakatlar
	_karne_yaz(oyuncular)
	_mo_yaz(oyuncular)
	_karne_son = oyuncular.map(func(o): return str(o.get("n", "")) if o is Dictionary else str(o))   # 0.17.0: forma giyen gençler
	if int(mc[0]) == biz(): mc[2] = g_biz; mc[3] = g_rakip
	else: mc[2] = g_rakip; mc[3] = g_biz
	var rk: int = int(mc[1]) if int(mc[0]) == biz() else int(mc[0])
	if golcuk.is_empty():
		var rng := RandomNumberGenerator.new(); rng.randomize()
		_gol_dagit(biz(), g_biz, rng); _gol_dagit(rk, g_rakip, rng)
	else:
		for e in golcuk:
			var ad := str(e.get("n", ""))
			if ad == "" or ad.begins_with("Kendi kalesine"): continue
			_gol_yaz(biz() if int(e.get("team", 0)) == 0 else rk, ad)
	hafta_bitir()

func hafta_bitir() -> void:
	var rng := RandomNumberGenerator.new(); rng.randomize()
	var h: Array = d.fikstur[int(d.hafta)]
	var CN := _canli_bu_hafta()
	for j in h.size():
		var mc: Array = h[j]
		if int(mc[2]) < 0:
			var s := sim_mac(int(mc[0]), int(mc[1]), rng)
			if CN.has(str(j)): s = [int(CN[str(j)][0]), int(CN[str(j)][1])]   # canlı izlenen sonuç neyse o
			mc[2] = s[0]; mc[3] = s[1]
			_gol_dagit(int(mc[0]), s[0], rng); _gol_dagit(int(mc[1]), s[1], rng)
	d.erase("canli")
	son_hafta = h
	_duzen_isle(rng)   # G59 (cezalar ve kartlar işlenmeden önce: sıradaki maç hâlâ bu hafta)
	_disiplin_isle(rng)
	_sakatlik_isle(rng)
	_antrenman_isle()
	_maliye_isle()
	_basin_isle()
	_altyapi_isle()
	_gk_yaz()
	d.hafta = int(d.hafta) + 1
	if gorunum == "kamp": gorunum = "tablo"   # 0.24.0: kamp yalnız ilk maçtan önce
	_teklif_uret()   # 0.19.0: transfer döneminde gelen teklifler
	_sz_on_sozlesme()   # 0.30.0: ara dönemde ön sözleşme teklifleri
	_soylenti_uret()   # G31
	_talep_isle()   # G27 / G36
	_surpriz_isle()   # G69
	_sd_isle()   # G66
	if not bitti() and not d.has("mdw") and md_durum() == 2: d.mdw = int(d.hafta) - 1   # 0.23.0: denetçilerin uyarısı (bir kez)
	_camia_ses()
	if bitti():
		if gorunum == "rakip": gorunum = "tablo"
		d.sampiyon = tablo()[0].i
		_odul_isle()
		mesaj = "Sezon bitti · Şampiyon: " + takim(int(d.sampiyon)).ad
		if gol_krali_metni() != "": mesaj += " · Gol kralı: " + gol_krali_metni()
		if yilin_oyuncusu_metni() != "": mesaj += " · Yılın oyuncusu: " + yilin_oyuncusu_metni()
		mesaj += " · Yönetim: " + hedef_sonuc(sira_biz(), hedef_sira())
		mesaj += challenge_sonuc()   # G145
		_tarihe_yaz()
		if es_lig(int(d.lig)) >= 0:   # G40: küme sonucu (yer değiştirme "YENİ SEZON"da)
			var n: int = (d.takimlar as Array).size()
			if alt_mi() and sira_biz() <= KUME_N: mesaj += _hb(" · Üst lige çıktık!", " · Promoted!")
			elif not alt_mi() and sira_biz() > n - KUME_N: mesaj += _hb(" · Küme düştük.", " · Relegated.")
	else:
		mesaj = ""
		if genel_kurul_acik(): mesaj = genel_kurul_duyuru()   # G59
	_is_isle()   # G144: son uyarı, görevden alınma, büyük kulübün teklifi
	kaydet()
func genel_kurul_duyuru() -> String: return _hb("Federasyon genel kurulu toplandı. Gündem: \"%s\". Kulüpler oy veriyor; oyunu kullan.", "The federation's general assembly meets. Motion: \"%s\". Clubs are voting; cast yours.") % gundem_metni()

# haftalık gol krallığı kaydı (haberler için): d.gk[hafta] = [[kulüp, ad, gol] lider, [ad, gol] bizim en golcümüz]
# eski kayıtlarda gk yoktur ya da kısadır: o haftalar için gol haberi çıkmaz
func _gk_yaz() -> void:
	if not d.has("gk"): d.gk = []
	var gk: Array = d.gk
	while gk.size() < int(d.hafta): gk.append([])
	var lid: Array = []; var bz: Array = []
	var g := gol_krallari(1)
	if not g.is_empty(): lid = [_kulup_i(str(g[0][3])), str(g[0][1]), int(g[0][4])]
	var en := 0
	for k in d.get("goller", {}):
		var p := (k as String).split("|", true, 1)
		if int(p[0]) != biz(): continue
		var n := int(d.goller[k])
		if n > en or (n == en and not bz.is_empty() and p[1] < str(bz[0])): en = n; bz = [p[1], n]
	gk.append([lid, bz])

func _kulup_i(ad: String) -> int:
	for i in (d.takimlar as Array).size():
		if str(takim(i).ad) == ad: return i
	return -1

const GOL_ESIK := [10, 15, 20, 25, 30, 40]

# kullanıcının maçını da simüle et (Maçı simüle et)
func haftayi_simule() -> void:
	if not var_mi() or bitti(): return
	hafta_bitir()

func tablo() -> Array:
	var n: int = (d.takimlar as Array).size()
	var T: Array = []
	for i in n: T.append({"i": i, "O": 0, "G": 0, "B": 0, "M": 0, "A": 0, "Y": 0, "Av": 0, "P": 0, "form": ""})
	for h in d.fikstur:
		for mc in h:
			var ge := int(mc[2]); var gd := int(mc[3])
			if ge < 0: continue
			for yan in 2:
				var r: Dictionary = T[int(mc[yan])]
				var a := ge if yan == 0 else gd; var y := gd if yan == 0 else ge
				r.O += 1; r.A += a; r.Y += y
				if a > y: r.G += 1; r.P += 3; r.form += "G"
				elif a == y: r.B += 1; r.P += 1; r.form += "B"
				else: r.M += 1; r.form += "M"
	for r in T: r.Av = r.A - r.Y; r.form = (r.form as String).right(5)
	T.sort_custom(func(x, y):
		if x.P != y.P: return x.P > y.P
		if x.Av != y.Av: return x.Av > y.Av
		if x.A != y.A: return x.A > y.A
		return takim(x.i).ad < takim(y.i).ad)
	return T

# ---------- canlı skorlar ve canlı puan durumu (CBM 4.28 karşılığı, 19 Ara 2026) ----------
# Kullanıcının lig maçı başlarken haftanın öbür maçları önceden sonuçlanır ve goller dakikalara dağıtılır (d.canli);
# maç sırasında o dakikaya kadarki skorlar ve canlı puan durumu gösterilir, hafta bitince aynı sonuçlar işlenir
# (maç yarıda kalırsa kayıt durur, yeniden oynanınca aynı sonuçlar gelir). Kayıt user://km3-lig.json.
func _canli_bu_hafta() -> Dictionary:
	var c: Dictionary = d.get("canli", {})
	return c.get("m", {}) if int(c.get("w", -1)) == int(d.hafta) else {}
func canli_hazirla() -> void:
	if not var_mi() or bitti() or not _canli_bu_hafta().is_empty(): return
	var rng := RandomNumberGenerator.new(); rng.randomize()
	var M := {}
	var h: Array = d.fikstur[int(d.hafta)]
	for j in h.size():
		var mc: Array = h[j]
		if int(mc[2]) >= 0 or int(mc[0]) == biz() or int(mc[1]) == biz(): continue
		var sk := sim_mac(int(mc[0]), int(mc[1]), rng)
		var dk := [[], []]
		for yan in 2:
			for g in int(sk[yan]): dk[yan].append(rng.randi_range(1, 90))
			dk[yan].sort()
		M[str(j)] = [sk[0], sk[1], dk[0], dk[1]]
	d.canli = {"w": int(d.hafta), "m": M}
	kaydet()
func canli_skorlar(dk: int) -> Array:   # [[ev kısa, a, b, dep kısa, son gol dakikası], ...] dk'ya kadar
	var r: Array = []
	var C := _canli_bu_hafta()
	var h: Array = d.fikstur[int(d.hafta)] if var_mi() and not bitti() else []
	for j in h.size():
		if not C.has(str(j)): continue
		var x: Array = C[str(j)]
		var a: int = (x[2] as Array).filter(func(m): return int(m) <= dk).size()
		var b: int = (x[3] as Array).filter(func(m): return int(m) <= dk).size()
		var son := 0
		for m in (x[2] as Array) + (x[3] as Array):
			if int(m) <= dk: son = maxi(son, int(m))
		r.append([str(takim(int(h[j][0])).kisa), a, b, str(takim(int(h[j][1])).kisa), son])
	return r
func canli_tablo(dk: int, biz_a: int, biz_y: int) -> Array:   # bu dakikadaki puan durumu (bizim maç dahil)
	if not var_mi() or bitti(): return []
	var C := _canli_bu_hafta()
	var h: Array = d.fikstur[int(d.hafta)]
	var eski: Array = []
	for j in h.size():
		var mc: Array = h[j]
		eski.append([mc[2], mc[3]])
		if int(mc[2]) >= 0: continue
		if int(mc[0]) == biz(): mc[2] = biz_a; mc[3] = biz_y
		elif int(mc[1]) == biz(): mc[2] = biz_y; mc[3] = biz_a
		elif C.has(str(j)):
			var x: Array = C[str(j)]
			mc[2] = (x[2] as Array).filter(func(m): return int(m) <= dk).size()
			mc[3] = (x[3] as Array).filter(func(m): return int(m) <= dk).size()
	var t := tablo()
	for j in h.size(): h[j][2] = eski[j][0]; h[j][3] = eski[j][1]
	return t
func canli_metni(dk: int, biz_a: int, biz_y: int) -> String:   # mola panelinde: öbür maçlar + canlı puan durumu (ilk 4, biz ve komşular)
	var S := canli_skorlar(dk)
	if S.is_empty(): return ""
	var t := _hb("ÖBÜR MAÇLAR", "OTHER MATCHES") + "\n"
	for x in S: t += "  %s %d - %d %s\n" % [x[0], x[1], x[2], x[3]]
	var T := canli_tablo(dk, biz_a, biz_y)
	var bs := 0
	for k in T.size():
		if int(T[k].i) == biz(): bs = k
	t += _hb("CANLI PUAN DURUMU", "LIVE TABLE") + "\n"
	var son := -1
	for k in T.size():
		if k >= 4 and absi(k - bs) > 1 and k != T.size() - 1: continue
		if son >= 0 and k > son + 1: t += "  …\n"
		son = k
		var x: Dictionary = T[k]
		t += "  %s%2d. %s   %d %s   %s%d\n" % ["» " if int(x.i) == biz() else "", k + 1, str(takim(int(x.i)).kisa), int(x.P), _hb("p", "pts"), "+" if int(x.Av) > 0 else "", int(x.Av)]
	return t
func canli_serit(dk: int) -> String:   # maç ekranında kayan tek satır: öbür maçların skoru
	var S := canli_skorlar(dk)
	if S.is_empty(): return ""
	return "   ·   ".join(S.map(func(x): return "%s %d-%d %s" % [x[0], x[1], x[2], x[3]]))

func sira_biz() -> int:
	var t := tablo()
	for k in t.size():
		if t[k].i == biz(): return k + 1
	return 0

func sezon_adi() -> String:
	var y := 2026 + int(d.get("sezon", 1)) - 1
	return "%d/%02d" % [y, (y + 1) % 100]

# ---------- menü satırları (ekran ve VR ortak) ----------
func satirlar() -> Array:
	if secim: return yuva_satirlari()
	if kip == "kupa": return kupa_satirlari()
	if kip == "yol": return yol_satirlari()
	if not var_mi():
		var kr: Array = ["Lig", "Takımın", "SEZONA BAŞLA", "Challenge", "CHALLENGE'A BAŞLA", "Kupalar", "1923 Yolu", "Kariyerler", "Ana menü"]
		if challenge_listesi().is_empty(): kr.erase("Challenge"); kr.erase("CHALLENGE'A BAŞLA")   # G145
		if not (yuva_var() or Kariyer.aktif() != 1): kr.erase("Kariyerler")
		return kr
	if issiz():   # G144
		var ri := is_satirlari()
		if tam_kilit():   # işsizken de Tam Sürüm kilidi: işi kabul etmek yerine satın alma satırları
			ri.erase("İşi kabul et"); ri.insert(0, "TAM SÜRÜM"); ri.insert(1, "Satın alımı geri yükle")
		return ri
	var r := _satirlar_lig()
	if tam_kilit():   # Tam Sürüm: hafta sonunda kilit ekranı; maça çıkma / simülasyon / yeni sezon yerine satın alma satırları
		for x in ["MAÇA ÇIK", "Maçı simüle et", "YENİ SEZON", "Rakip raporu", "Prim"]: r.erase(x)
		r.insert(0, "TAM SÜRÜM"); r.insert(1, "Satın alımı geri yükle")
	elif uyari_bekliyor():   # son uyarı mektubu okunmadan hafta da sezon da ilerlemez
		for x in ["MAÇA ÇIK", "Maçı simüle et", "YENİ SEZON"]: r.erase(x)
		r.insert(0, "Uyarıyı okudum")
	return r

# ---------- Tam Sürüm (motor/tam_surum.gd): 38 kuralı (G146, 19 Aralık 2026) ----------
# Kariyerde ilk 38 lig haftası ücretsiz (sezonlar arası sayılır). 38'i geçmiş eski oyuncu, ulaştığı haftanın üstündeki
# ilk 38 katında durur: sinir = 38 * max(1, ceil(h / 38)), h = ulaşılan hafta; bir kez hesaplanıp kayda yazılır.
const ADIM38 := 38
func toplam_hafta() -> int: return int(d.get("th0", (int(d.get("sezon", 1)) - 1) * hafta_sayisi())) + int(d.get("hafta", 0))
func sinir38() -> int:
	if not d.has("sinir38"):
		d.sinir38 = ADIM38 * maxi(1, ceili((toplam_hafta() + 1) / float(ADIM38)))
	return int(d.sinir38)
# bu sezonda ücretsiz oynanabilecek hafta sayısı (sezonun hepsi açıksa hafta_sayisi())
func ucretsiz_hafta() -> int: return clampi(sinir38() - (toplam_hafta() - int(d.get("hafta", 0))), 0, hafta_sayisi())
func tam_kilit() -> bool:
	if kip == "kupa": return TamSurum.kilit_var()
	if kip == "yol": return yol_kilit()
	return TamSurum.kilit_var() and var_mi() and toplam_hafta() >= sinir38()
func kilit_metni() -> String:
	if kip == "yol": return (_hb("İlk %d maç ücretsizdi, hepsini oynadın.", "The first %d matches were free, and you played them all.") % yol_sinir()) + " " + _hb("1923 Yolu'nun devamı Tam Sürüm'de. Tek seferlik ", "The rest of the 1923 Road is in the Full Version. One-time ") + TamSurum.fiyat + _hb("; yolun kayıtlı, kaldığın yerden sürer.", "; your road is saved and continues where you left off.")
	var ilk := "Kupalar ve Milletler Kupası Tam Sürüm'de." if kip == "kupa" else (_hb("İlk %d hafta ücretsizdi, hepsini oynadın.", "The first %d weeks were free, and you played them all.") % sinir38()) + " " + "Ligin devamı, yeni sezonlar ve kupalar Tam Sürüm'de."
	return ilk + " " + "Tek seferlik" + " " + TamSurum.fiyat + ("." if kip == "kupa" else "; " + "kariyerin kayıtlı, kaldığın yerden sürer.")

func _satirlar_lig() -> Array:
	var r: Array = ["YENİ SEZON", "Kulüp raporu", "Haberler", "Kadro", "Altyapı", "Transfer", "Sözleşmeler", "Gelişim", "Kurul", "Fikstür", "Gol krallığı", "İstatistik", "Sezon seyri", "Ödüller", "Tarihçe", "Arşiv", "Ana menü", "Ligi bırak"] if bitti() else ["MAÇA ÇIK", "Maçı simüle et", "Antrenman", "Basın", "Prim", "Rakip raporu", "Kulüp raporu", "Haberler", "Kadro", "Altyapı", "Transfer", "Sözleşmeler", "Gelişim", "Kurul", "Fikstür", "Gol krallığı", "İstatistik", "Sezon seyri", "Ödüller", "Tarihçe", "Arşiv", "Ana menü", "Ligi bırak"]
	if son_rapor != "": r.insert(r.find("Ana menü"), "Maç raporu")
	r.insert(r.find("Ana menü"), "Kupalar")
	r.insert(r.find("Ana menü"), "1923 Yolu")
	r.insert(r.find("Arşiv") + 1, "Milli takımlar"); r.insert(r.find("Arşiv") + 1, "Ara")   # G65
	r.insert(r.find("Ligi bırak"), "İstifa et")   # G144
	if bitti() and not (d.get("ist", []) as Array).is_empty(): r.insert(1, "İşi kabul et")   # G144: büyük kulübün teklifi
	var ust := 2 if r.has("Maçı simüle et") else 1   # G59: o haftaya özgü kararlar ana eylemlerin hemen altında
	if genel_kurul_acik(): r.insert(ust, "Genel kurul: hayır"); r.insert(ust, "Genel kurul: evet")
	if not itiraz_adaylari().is_empty(): r.insert(ust, "Cezaya itiraz et")
	if var_sikayet_acik(): r.insert(ust, "VAR'ı şikâyet et")
	if soylenti_yalanlanabilir(): r.insert(ust, "Söylentiyi yalanla")   # G31
	if acik_talep() != "": r.insert(ust, "Talep: kabul et"); r.insert(ust, "Talep: ikna et")   # G27
	r.insert(r.find("Gelişim") + 1, "Soyunma odası")   # G36
	r.insert(r.find("Transfer") + 1, "Scout merkezi")   # G35 / G66
	if gorunum == "scout": r.insert(r.find("Scout merkezi") + 1, "SD'ye bırak"); r.insert(r.find("Scout merkezi") + 1, "Scout odağı")
	if gorunum == "milli": r.insert(r.find("Milli takımlar") + 1, "Ülke")
	if gorunum == "kadro" and not kaptan().is_empty(): r.insert(r.find("Kadro") + 1, "Kaptan")   # 0.10.18: bandı kime verelim
	if gorunum == "altyapi" and not altyapi_adaylar().is_empty(): r.insert(r.find("Altyapı") + 1, "A takıma al")   # 0.17.0
	if gorunum == "transfer" and transfer_hak() > 0 and not transfer_adaylar().is_empty(): r.insert(r.find("Transfer") + 1, "Transfer yap")   # 0.18.0
	if gorunum == "transfer" and not teklif().is_empty():   # 0.19.0: gelen teklif
		var ti := r.find("Transfer yap") if r.has("Transfer yap") else r.find("Transfer")
		for j in 3: r.insert(ti + 1 + j, ["Teklifi kabul et", "Pazarlık yap", "Teklifi reddet"][j])
	if not bitti() and int(d.hafta) == 0:   # 0.24.0: hazırlık kampı (ilk maçtan önce)
		r.insert(r.find("Maçı simüle et") + 1, "Kamp")
		if gorunum == "kamp" and kamp_acik(): r.insert(r.find("Kamp") + 1, "Kamp yeri"); r.insert(r.find("Kamp") + 2, "Kampa git")
	if gorunum == "arsiv" and arsiv_sezonlari().size() > 1: r.insert(r.find("Arşiv") + 1, "Arşiv sezonu")   # 0.21.0
	if gorunum == "sozlesme" and not sz_masada().is_empty():   # 0.30.0
		var si := r.find("Sözleşmeler")
		r.insert(si + 1, "Sözleşme"); r.insert(si + 2, "Teklif"); r.insert(si + 3, "Sözleşme öner")
	if gorunum == "gelisim": r.insert(r.find("Gelişim") + 1, "Özel çalışma")   # 0.31.0
	if gorunum == "kurul" and kurul_acik():   # 0.20.0: yönetim kurulu toplantısı
		var ki := r.find("Kurul")
		r.insert(ki + 1, "İstek"); r.insert(ki + 2, "Kurula sun")
	return r

func satir_metni(i: int, sec := false) -> String:
	var s: String = satirlar()[i]
	var ok := ("»  " if sec else "")
	if secim:
		if s.begins_with("Kariyeri sil "): return ok + _hb("Sil", "Delete") + "  ·  " + _hb("%d. kariyer", "career %d") % _yuva_no(s)
		if s.begins_with("Kariyer "):
			var n := _yuva_no(s); var o := yuva_ozet(n)
			return ok + "%d  ·  %s  ·  %s" % [n, yuva_eylem_adi(n), (str(o.kulup) + "  ·  " + yuva_metni(n)) if not o.is_empty() else yuva_metni(n)]
		return ok + _hb("Ana menü", "Main menu")
	if kip == "kupa": return mk_satir_metni(s, sec) if mk_var() else kupa_satir_metni(s, sec)
	if kip == "yol": return yol_satir_metni(s, sec)
	match s:
		"Kariyerler": return ok + _hb("Kariyerler (kayıtlar)", "Careers (saves)")
		"Challenge":
			var C := challenge_listesi()
			return ("‹  " if sec else "") + "Challenge:  " + (str(C[posmod(ch_sec, C.size())].ad) if not C.is_empty() else "—") + ("  ›" if sec else "")
		"CHALLENGE'A BAŞLA": return ok + _hb("CHALLENGE'A BAŞLA", "START CHALLENGE")
		"Talep: ikna et": return ok + _hb("%s: kalması için ikna et", "%s: persuade him to stay") % acik_talep()
		"Talep: kabul et": return ok + _hb("%s: talebini kabul et", "%s: accept his request") % acik_talep()
		"Soyunma odası": return ok + ("Puan durumu" if gorunum == "soyunma" else _hb("Soyunma odası", "Dressing room"))
		"Scout merkezi": return ok + ("Puan durumu" if gorunum == "scout" else _hb("Scout merkezi", "Scouting"))
		"Scout odağı": return ("‹  " if sec else "") + _hb("Scout odağı:  ", "Scout focus:  ") + _hb(SCOUT_ODAK[posmod(int(d.get("sco", 0)), SCOUT_ODAK.size())][1], SCOUT_ODAK[posmod(int(d.get("sco", 0)), SCOUT_ODAK.size())][2]) + ("  ›" if sec else "")
		"SD'ye bırak": return ok + _hb("Transferi SD'ye bırak:  ", "Leave signings to SD:  ") + (_hb("Açık", "On") if bool(d.get("sd", false)) else _hb("Kapalı", "Off"))
		"Lig": return ("‹  " if sec else "") + "Lig:  " + veri.ligler[kur_lig].ad + " · " + veri.ligler[kur_lig].ulke + ("  ›" if sec else "")
		"Takımın":
			var t: Dictionary = veri.ligler[kur_lig].takimlar[kur_takim]
			return ("‹  " if sec else "") + "Takımın:  " + t.ad + "  (güç " + str(int(t.str)) + ")" + ("  ›" if sec else "")
		"MAÇA ÇIK":
			var mc := sonraki_mac()
			return ok + "MAÇA ÇIK  ·  " + takim(int(mc[0])).kisa + " - " + takim(int(mc[1])).kisa
		"YENİ SEZON": return ok + "YENİ SEZON  ·  " + str(int(d.sezon) + 1) + ". sezon"
		"Kadro": return ok + ("Puan durumu" if gorunum == "kadro" else "Kadro")
		"Fikstür": return ok + ("Puan durumu" if gorunum == "fikstur" else "Fikstür")
		"Gol krallığı": return ok + ("Puan durumu" if gorunum == "goller" else "Gol krallığı")
		"Tarihçe": return ok + ("Puan durumu" if gorunum == "tarih" else "Tarihçe")
		"Ödüller": return ok + ("Puan durumu" if gorunum == "odul" else "Ödüller")
		"İstatistik": return ok + ("Puan durumu" if gorunum == "ist" else "İstatistik")
		"Rakip raporu": return ok + ("Puan durumu" if gorunum == "rakip" else "Rakip raporu")
		"Sezon seyri": return ok + ("Puan durumu" if gorunum == "seyir" else "Sezon seyri")
		"Haberler": return ok + ("Puan durumu" if gorunum == "haber" else "Haberler")
		"Altyapı": return ok + ("Puan durumu" if gorunum == "altyapi" else "Altyapı")
		"Transfer": return ok + ("Puan durumu" if gorunum == "transfer" else _hb("Transfer", "Transfers"))
		"Transfer yap":
			var A := transfer_adaylar()
			var x: Dictionary = A[clampi(tr_sec, 0, A.size() - 1)]
			return ("‹  " if sec else "") + _hb("Transfer yap:  ", "Sign:  ") + "%s (%s, %s)" % [str(x.n), mevki_adi(str(x.m)), para(float(x.b))] + ("  ›" if sec else "")
		"A takıma al":
			var g: Dictionary = altyapi_adaylar()[clampi(alt_sec, 0, altyapi_adaylar().size() - 1)]
			return ("‹  " if sec else "") + _hb("A takıma al:  ", "Promote:  ") + "%s (%s, %d)" % [str(g.n), mevki_adi(str(g.m)), int(g.yas)] + ("  ›" if sec else "")
		"Kaptan": return ("‹  " if sec else "") + _hb("Kaptan:  ", "Captain:  ") + str(kaptan()[0]) + ("  ›" if sec else "")
		"Antrenman": return ("‹  " if sec else "") + _hb("Antrenman:  ", "Training:  ") + antrenman_adi(antrenman()) + ("  ›" if sec else "")
		"Basın": return ("‹  " if sec else "") + _hb("Basın:  ", "Press:  ") + basin_adi(basin()) + ("  ›" if sec else "")
		"Prim": return ("‹  " if sec else "") + _hb("Galibiyet primi:  ", "Win bonus:  ") + prim_adi(prim()) + ("  ›" if sec else "")
		"TAM SÜRÜM": return ok + "TAM SÜRÜM  ·  " + TamSurum.fiyat
		"Teklifi kabul et": return ok + _hb("Teklifi kabul et:  ", "Accept:  ") + "%s (%s)" % [str(teklif().get("n", "")), para(float(teklif().get("b", 0.0)))]
		"Pazarlık yap": return ok + _hb("Pazarlık yap:  ", "Haggle:  ") + para(float(teklif().get("b", 0.0)) * TT_ARTIS)
		"Teklifi reddet": return ok + _hb("Teklifi reddet", "Turn it down")
		"Kurul": return ok + ("Puan durumu" if gorunum == "kurul" else _hb("Yönetim kurulu", "Board"))
		"Sözleşmeler": return ok + ("Puan durumu" if gorunum == "sozlesme" else _hb("Sözleşmeler", "Contracts"))
		"Gelişim": return ok + ("Puan durumu" if gorunum == "gelisim" else _hb("Gelişim", "Development"))   # 0.31.0
		"Özel çalışma": return ("‹  " if sec else "") + _hb("Özel çalışma:  ", "Extra work:  ") + (gel_ozel() if gel_ozel() != "" else _hb("kimse", "nobody")) + ("  ›" if sec else "")
		"Sözleşme":
			var x := sz_secili()
			return ("‹  " if sec else "") + _hb("Oyuncu:  ", "Player:  ") + "%s (%s, %s)" % [str(x.get("n", "")), mevki_adi(str(x.get("m", ""))), sezon_adi_no(int(x.get("bit", 1)))] + ("  ›" if sec else "")
		"Teklif": return ("‹  " if sec else "") + _hb("Teklif:  ", "Offer:  ") + sz_teklif_adi(sz_tek) + " +" + yuzde(roundi(100.0 * float(SZ_TEKLIF[sz_tek][2]))) + ("  ›" if sec else "")
		"Sözleşme öner":
			var x := sz_secili(); var k := sz_kosul(x) if not x.is_empty() else {"imza": 0.0, "bedel": 0.0}
			return ok + (_hb("Kalıcı al", "Make it permanent") if bool(x.get("kir", false)) else _hb("Sözleşme öner", "Offer contract")) + "  ·  " + para(float(k.imza) + float(k.bedel))
		"İstek": return ("‹  " if sec else "") + _hb("İstek:  ", "Request:  ") + istek_adi(kurul_istek()) + ("  ›" if sec else "")
		"Kurula sun": return ok + _hb("Kurula sun", "Put to the board")
		"Arşiv": return ok + ("Puan durumu" if gorunum == "arsiv" else _hb("Arşiv", "Archive"))
		"Ara": return ok + (_hb("Ara:  “%s”  (yeni arama)", "Search:  “%s”  (new search)") % ara_q if gorunum == "ara" and ara_q != "" else _hb("Ara  (oyuncu, kulüp, lig, ülke)", "Search  (player, club, league, country)"))
		"Milli takımlar": return ok + ("Puan durumu" if gorunum == "milli" else _hb("Milli takımlar", "National teams"))
		"VAR'ı şikâyet et": return ok + _hb("VAR'ı şikâyet et  ·  Hakem Kurulu", "Complain about VAR  ·  referees' committee")
		"Cezaya itiraz et": return ok + _hb("Cezaya itiraz et  ·  %s", "Appeal the ban  ·  %s") % itiraz_adaylari()[0]
		"Genel kurul: evet", "Genel kurul: hayır": return ok + (_hb("Genel kurulda EVET oyu", "Vote YES at the assembly") if s.ends_with("evet") else _hb("Genel kurulda HAYIR oyu", "Vote NO at the assembly"))
		"Ülke": return ("‹  " if sec else "") + _hb("Ülke:  %s", "Country:  %s") % (Dil.cevir(milli_adi()) if Dil.en else milli_adi()) + ("  ›" if sec else "")
		"Kamp": return ok + ("Puan durumu" if gorunum == "kamp" else _hb("Hazırlık kampı", "Pre-season camp") + ("" if kamp_acik() else "  ·  " + kamp_karne()))
		"İş teklifi":   # G144
			var T := is_teklifler()
			return ("‹  " if sec else "") + _hb("Teklif %d/%d:  ", "Offer %d/%d:  ") % [clampi(is_sec, 0, maxi(0, T.size() - 1)) + 1, T.size()] + (_is_takim_adi(T[clampi(is_sec, 0, T.size() - 1)]) if not T.is_empty() else "—") + ("  ›" if sec else "")
		"İşi kabul et":
			var T := is_teklifler()
			return ok + (_hb("İşi kabul et  ·  %s", "Accept the job  ·  %s") % _is_takim_adi(T[clampi(is_sec, 0, T.size() - 1)]) if not T.is_empty() else "")
		"Uyarıyı okudum": return ok + (_hb("Okudum, anladım", "I have read this") if gorunum == "uyari" else _hb("Yönetimden son uyarı: oku", "Final warning from the board: read"))
		"İstifa et": return ok + _hb("İstifa et (iş teklifleri gelir)", "Resign (job offers follow)")
		"Söylentiyi yalanla": return ok + _hb("Söylentiyi yalanla  ·  %s satılık değil", "Deny the rumour  ·  %s not for sale") % str(soylenti_simdi().get("n", ""))
		"Kamp yeri": return ("‹  " if sec else "") + _hb("Kamp yeri:  ", "Camp:  ") + kamp_adi(kamp_secilen()) + ("  ›" if sec else "")
		"Kampa git": return ok + _hb("Kampa git", "Go to camp") + "  ·  " + para(kamp_bedel(kamp_secilen()) - kamp_gelir(kamp_secilen()))
		"Arşiv sezonu": return ("‹  " if sec else "") + _hb("Sezon:  ", "Season:  ") + sezon_adi_no(int(arsiv_kayit().get("s", 1))) + ("  ›" if sec else "")
	return ok + s

func kay(i: int, yon: int) -> void:
	if secim: return
	var s: String = satirlar()[i]
	if kip == "yol":
		if s == "Takımın": kur_yol_takim = posmod(kur_yol_takim + yon, yol_adaylar().size())
		return
	if kip == "kupa":
		if s == "Aday": mk_sec = posmod(mk_sec + yon, maxi(1, mk_adaylar().size()))
		elif s == "Kupa": kur_kupa = posmod(kur_kupa + yon, KUPALAR.size()); kur_kupa_takim = 0
		elif s == "Takımın": kur_kupa_takim = posmod(kur_kupa_takim + yon, kupa_katilim(KUPALAR[kur_kupa].id).size())
		return
	if s == "Lig":
		kur_lig = posmod(kur_lig + yon, veri.ligler.size()); kur_takim = 0
		if str(veri.ligler[kur_lig].id) == "mt": kur_lig = posmod(kur_lig + yon, veri.ligler.size())   # milli takımlar ligde değil, Milletler Kupası'nda
	elif s == "Takımın": kur_takim = posmod(kur_takim + yon, veri.ligler[kur_lig].takimlar.size())
	elif s == "Kaptan": kaptan_degistir(yon)
	elif s == "Antrenman": antrenman_degistir(yon)
	elif s == "Basın": basin_degistir(yon)
	elif s == "Prim": prim_degistir(yon)
	elif s == "A takıma al": alt_sec = posmod(alt_sec + yon, maxi(1, altyapi_adaylar().size()))
	elif s == "Transfer yap": tr_sec = posmod(tr_sec + yon, maxi(1, transfer_adaylar().size()))
	elif s == "İstek": kur_sec = posmod(kur_sec + yon, kurul_istekleri().size())
	elif s == "Sözleşme": sz_sec = posmod(clampi(sz_sec, 0, maxi(0, sz_masada().size() - 1)) + yon, maxi(1, sz_masada().size()))   # 0.30.0
	elif s == "Özel çalışma": gel_ozel_degistir(yon)   # 0.31.0
	elif s == "Teklif": sz_tek = posmod(sz_tek + yon, SZ_TEKLIF.size())
	elif s == "Ülke": milli_sec = posmod(milli_sec + yon, maxi(1, milli_takimlar().size()))
	elif s == "Arşiv sezonu": ar_sec = posmod(ar_sec + yon, maxi(1, arsiv_sezonlari().size()))
	elif s == "Kamp yeri": kamp_sec = posmod(kamp_secilen() + yon, KAMP.size())
	elif s == "İş teklifi": is_sec = posmod(is_sec + yon, maxi(1, is_teklifler().size()))   # G144
	elif s == "Scout odağı": scout_odak_degistir(yon)
	elif s == "Challenge": ch_sec = posmod(ch_sec + yon, maxi(1, challenge_listesi().size()))

# döndürür: "mac" (maça çık), "menu" (ana menüye dön) ya da ""
const YENI_BASLA := ["SEZONA BAŞLA", "CHALLENGE'A BAŞLA", "KUPAYA BAŞLA", "MİLLİ GÖREVE BAŞLA", "YOLA ÇIK"]
const YENI_SORU := ["Kayıtlı kariyerin şu an açılamıyor. Yeni başlarsan oynadıkların kaydedilmez; oyunu kapatıp yeniden açmayı dene. Yine de başlamak için bir kez daha bas.", "Your saved career cannot be opened right now. If you start a new one, nothing you play will be saved; try closing and reopening the game. Press again to start anyway."]
func yeni_soruldu() -> bool: return mesaj != "" and mesaj in YENI_SORU   # onay yalnız soru ekrandayken geçer; ekrandan çıkınca mesaj silinir
func bas(i: int) -> String:
	var s: String = satirlar()[i]
	if s != "Yolu bırak": _yol_onay_son_ms = -1
	if secim:
		if s == "Ana menü": secim = false; return "menu"
		if s.begins_with("Kariyeri sil "): yuva_sil(_yuva_no(s))
		elif s.begins_with("Kariyer "): yuva_ac(_yuva_no(s))
		return ""
	if s == "Kariyerler": secim_ac(); return ""
	if s in YENI_BASLA and (Kariyer.okunamayan_var() or kariyer_kilit) and not yeni_soruldu():   # oynanan hiçbir şey kaydedilmez: önce sorulur
		mesaj = _hb(YENI_SORU[0], YENI_SORU[1])
		return ""
	if kip == "kupa": return mk_bas(s, i) if mk_var() else kupa_bas(s, i)
	if kip == "yol": return yol_bas(s, i)
	if s in ["MAÇA ÇIK", "Maçı simüle et", "YENİ SEZON", "Transfer yap", "Teklifi kabul et", "Pazarlık yap", "Teklifi reddet", "Kurula sun", "Kampa git", "Sözleşme öner", "İşi kabul et"] and tam_kilit(): return ""
	if s in ["MAÇA ÇIK", "Maçı simüle et"] and kamp_acik(): kamp_yap(-1)   # 0.24.0: kamp seçilmediyse yardımcı kurar
	match s:
		"TAM SÜRÜM": return "tam_al"
		"Satın alımı geri yükle": return "tam_geri"
		"Lig", "Takımın", "Kaptan", "Antrenman", "Basın", "Prim", "İstek", "Arşiv sezonu", "Kamp yeri", "Sözleşme", "Teklif": kay(i, 1)
		"SEZONA BAŞLA":
			var sec: Dictionary = veri.ligler[kur_lig].takimlar[kur_takim]
			_orj_geri()
			for li in veri.ligler.size():
				var ix: int = (veri.ligler[li].takimlar as Array).find(sec)
				if ix >= 0: kur_lig = li; kur_takim = ix; break
			yeni_sezon(kur_lig, kur_takim); gorunum = "kamp"; kamp_sec = 1   # 0.24.0: kariyer hazırlık kampında başlar
		"İş teklifi": kay(i, 1)   # G144
		"İşi kabul et": is_kabul()
		"İstifa et": istifa_et()
		"Uyarıyı okudum": uyari_okudum()
		"Söylentiyi yalanla": soylenti_yalanla()   # G31
		"Talep: ikna et": talep_ikna()   # G27
		"Challenge": kay(i, 1)   # G145
		"CHALLENGE'A BAŞLA":
			if tam_kilit(): return ""
			if not challenge_basla(ch_sec): mesaj = _hb("Bu challenge şu an kurulamadı.", "This challenge could not be set up.")
		"Talep: kabul et": talep_kabul()
		"Soyunma odası": gorunum = "tablo" if gorunum == "soyunma" else "soyunma"   # G36
		"Scout merkezi": gorunum = "tablo" if gorunum == "scout" else "scout"   # G35 / G66
		"Scout odağı": scout_odak_degistir(1)
		"SD'ye bırak": d.sd = not bool(d.get("sd", false)); kaydet()
		"Kamp": gorunum = "tablo" if gorunum == "kamp" else "kamp"
		"Kampa git": kamp_yap(kamp_secilen())
		"MAÇA ÇIK": return "mac"
		"Maçı simüle et": haftayi_simule()
		"Kadro": gorunum = "tablo" if gorunum == "kadro" else "kadro"
		"Fikstür": gorunum = "tablo" if gorunum == "fikstur" else "fikstur"
		"Gol krallığı": gorunum = "tablo" if gorunum == "goller" else "goller"
		"Tarihçe": gorunum = "tablo" if gorunum == "tarih" else "tarih"
		"Ödüller": gorunum = "tablo" if gorunum == "odul" else "odul"
		"İstatistik": gorunum = "tablo" if gorunum == "ist" else "ist"
		"Rakip raporu": gorunum = "tablo" if gorunum == "rakip" else "rakip"
		"Kulüp raporu": gorunum = "tablo" if gorunum == "kulup" else "kulup"
		"Sezon seyri": gorunum = "tablo" if gorunum == "seyir" else "seyir"
		"Haberler": gorunum = "tablo" if gorunum == "haber" else "haber"
		"Altyapı": gorunum = "tablo" if gorunum == "altyapi" else "altyapi"; alt_sec = 0
		"A takıma al": altyapi_yukselt(alt_sec)
		"Transfer": gorunum = "tablo" if gorunum == "transfer" else "transfer"; tr_sec = 0
		"Transfer yap": transfer_yap(tr_sec)
		"Teklifi kabul et": teklif_kabul()
		"Pazarlık yap": teklif_pazarlik()
		"Teklifi reddet": teklif_ret()
		"Kurul": gorunum = "tablo" if gorunum == "kurul" else "kurul"; kur_sec = 0
		"Kurula sun": kurul_sun()
		"Sözleşmeler": gorunum = "tablo" if gorunum == "sozlesme" else "sozlesme"; sz_sec = 0; sz_tek = 0   # 0.30.0
		"Sözleşme öner": sozlesme_oner()
		"Gelişim": gorunum = "tablo" if gorunum == "gelisim" else "gelisim"   # 0.31.0
		"Özel çalışma": gel_ozel_degistir(1)
		"Arşiv": gorunum = "tablo" if gorunum == "arsiv" else "arsiv"; ar_sec = 0
		"Ara": return "ara"
		"VAR'ı şikâyet et": var_sikayet()
		"Cezaya itiraz et": itiraz_et()
		"Genel kurul: evet": genel_kurul_oy(true)
		"Genel kurul: hayır": genel_kurul_oy(false)
		"Milli takımlar":
			gorunum = "tablo" if gorunum == "milli" else "milli"
			if gorunum == "milli" and mk_var():
				for j in milli_takimlar().size():
					if str(milli_takimlar()[j].id) == str(mk.u): milli_sec = j
		"Ülke": kay(i, 1)
		"YENİ SEZON": sonraki_sezon(); gorunum = "kamp"; kamp_sec = 1
		"Ana menü": gorunum = "tablo"; return "menu"
		"Maç raporu": return "rapor"
		"Kupalar": kip = "kupa"; mesaj = ""
		"1923 Yolu": kip = "yol"; mesaj = ""
		"Ligi bırak":
			var simdi := Time.get_ticks_msec() / 1000.0
			if simdi - _birak_onay > 4.0:
				_birak_onay = simdi; mesaj = "Emin misin? Sezon silinir; bir kez daha bas"
			else:
				_birak_onay = 0.0; kur_lig = int(d.lig); kur_takim = int(d.takim); sil()
	return ""

# ---------- kadro: menajer oyunlarının kadro ekranı (no · mevki · oyuncu · yetenek · lig golü · ilk 11 / yedek) ----------
# Asistan kadroyu ana menüde seçilen dizilişe göre kurar (maçtaki kadroyla aynı); goller bu sezonun lig golleri.
const MEVKI_EN := {"KL": "GK", "SĞB": "RB", "STP": "CB", "SLB": "LB", "DOS": "DM", "MOS": "CM", "SĞO": "RM", "SLO": "LM", "OOS": "AM", "SĞK": "RW", "SLK": "LW", "SF": "ST"}
const MEVKI_SIRA := ["KL", "SĞB", "STP", "SLB", "DOS", "MOS", "SĞO", "SLO", "OOS", "SĞK", "SLK", "SF"]
static func mevki_adi(m: String) -> String: return MEVKI_EN.get(m, m) if Dil.en else m

# [[no, mevki kodu, oyuncu, yetenek (0-100), lig golü, ilk 11 mi], ...] — ilk 11 mevki sırasıyla, sonra yedekler
var _kadro_on := {}   # önbellek: asistanın 34 dizilişi denemesi her çizimde tekrarlanmasın
var _kadro_tam := {}  # cezalılar ve sakatlar dahil kadro (kaptanlık bandı cezayla el değiştirmesin; ceza etkisi)
# cezasiz: cezalıları da sayan "tam" kadro; varsayılan: sıradaki maçın kadrosu (cezalılar yok)
func _kadro(cezasiz := false) -> Dictionary:
	var C: Array = giden_adlar() if cezasiz else kadro_haric()   # 0.19.0: satılanlar kadroda yok
	var E := kadro_ek()   # 0.18.0: transferler + A takıma alınan gençler
	var anahtar := "%d|%d|%s|%s|%s" % [int(d.lig), biz(), diz, ",".join(C), str(E)]
	var on: Dictionary = _kadro_tam if cezasiz else _kadro_on
	if on.get("a", "") != anahtar:
		on.clear(); on.a = anahtar; on.k = Taktik.kadro_kur(takim(biz()), str(lig_veri().id), diz, C, E)
	return on.k

func kadro_satirlari() -> Array:
	if not var_mi(): return []
	var k := _kadro()
	var r: Array = []
	for grup in [[k.get("oy", []), true], [k.get("yedek", []), false]]:
		var G: Array = []
		for o in grup[0]:
			G.append([int(o.get("no", 0)), str(o.get("mk", "")), str(o.n), yetenek(float(o.get("ca", 0.0))), int(d.goller.get(str(biz()) + "|" + str(o.n), 0)), grup[1]] + karne(str(o.n)))
		G.sort_custom(func(a, b): return MEVKI_SIRA.find(a[1]) < MEVKI_SIRA.find(b[1]) if a[1] != b[1] else a[3] > b[3])
		r.append_array(G)
	return r

# ---------- disiplin (0.12.0): kart cezaları (Champion Battle Manager'daki cezalı oyuncu listesinin karşılığı) ----------
# Süper Lig kuralı: her 4. sarı kart 1 maç; ikinci sarıdan kırmızı 1 maç; doğrudan kırmızı 2 maç. Yalnız lig maçları, yalnız bizim kulüp.
# Kartlar kullanıcının oynadığı maçta motordan, simüle haftalarda (Poisson, mevkiye göre) üretilir.
# d.kart: ad → [sarı, kırmızı] (bu sezon), d.ceza: ad → kalan maç, d.kartg: [[hafta, ad, tür, sayı], ...] haberler için
# (tür "S" 4'ün katı sarı → ceza, "K2" ikinci sarıdan kırmızı, "K" doğrudan kırmızı, "C" cezalı olduğu için oynamadı).
# Cezalılar sıradaki maçın kadrosunda (3B maç, Kadro ekranı, simüle gücü) yoktur. Yeni sezonda kartlar sıfırlanır.
const SARI_SINIR := 4
const KART_AGIRLIK := {"KL": .3, "STP": 1.45, "SĞB": 1.3, "SLB": 1.3, "DOS": 1.6, "MOS": 1.2, "SF": .95}
var _mac_kartlari = null      # kullanıcının maçındaki bizim kartlarımız (kullanici_sonuc → hafta_bitir)

func cezalilar() -> Array:
	if not var_mi(): return []
	var r: Array = (d.get("ceza", {}) as Dictionary).keys()
	r.sort()
	return r

func ceza_kalan(ad: String) -> int: return int(d.get("ceza", {}).get(ad, 0)) if var_mi() else 0
func kart_sayisi(ad: String) -> Array: return d.get("kart", {}).get(ad, [0, 0]) if var_mi() else [0, 0]

# cezalılar yüzünden simüle maçta eksilen güç (≤ 0)
func ceza_etki() -> float:
	if cezalilar().is_empty(): return 0.0
	return minf(0.0, float(_kadro().get("guc", 0.0)) - float(_kadro(true).get("guc", 0.0)))

func _sim_kartlar(rng: RandomNumberGenerator) -> Array:
	var oy: Array = _kadro().get("oy", [])
	if oy.is_empty(): return []
	var top := 0.0
	for o in oy: top += float(KART_AGIRLIK.get(str(o.get("mk", "")), 1.0))
	var sec := func() -> String:
		var r := rng.randf() * top
		for o in oy:
			r -= float(KART_AGIRLIK.get(str(o.get("mk", "")), 1.0))
			if r <= 0.0: return str(o.n)
		return str(oy[oy.size() - 1].n)
	var K: Array = []
	var hk := hakem(int(d.hafta)); var sert := float(hk[1]) if not hk.is_empty() else 1.0   # G59: hakemin sertliği
	for i in _poisson(1.8 * sert, rng): K.append([0, sec.call(), "S"])
	if rng.randf() < .045 * sert: K.append([0, sec.call(), "K"])
	# aynı oyuncuya ikinci sarı: motordaki gibi "S" + "K"
	var say := {}
	var r: Array = []
	for k in K:
		if say.get(k[1], "").contains("K"): continue
		say[k[1]] = say.get(k[1], "") + str(k[2]); r.append(k)
		if str(k[2]) == "S" and say[k[1]] == "SS": r.append([0, k[1], "K"]); say[k[1]] += "K"
	return r

func _disiplin_isle(rng: RandomNumberGenerator) -> void:
	var w := int(d.hafta) + 1
	if not d.has("kart"): d.kart = {}
	if not d.has("ceza"): d.ceza = {}
	if not d.has("kartg"): d.kartg = []
	var G: Array = d.kartg
	# bu hafta cezalı olanlar oynamadı: cezadan bir maç düş
	for ad in cezalilar():
		G.append([w, ad, "C", int(d.ceza[ad])])
		var k := int(d.ceza[ad]) - 1
		if k <= 0: d.ceza.erase(ad)
		else: d.ceza[ad] = k
	var K: Array = _mac_kartlari if _mac_kartlari is Array else _sim_kartlar(rng)
	_mac_kartlari = null
	var oyuncu := {}
	for k in K:
		if int(k[0]) != 0 or str(k[1]) == "": continue
		oyuncu[str(k[1])] = oyuncu.get(str(k[1]), "") + str(k[2])
	for ad in oyuncu:
		var t: String = oyuncu[ad]
		var ks: Array = (d.kart.get(ad, [0, 0]) as Array).duplicate()
		if t.contains("K"):
			ks[1] = int(ks[1]) + 1
			var ikinci := t.count("S") >= 2
			var m := 1 if ikinci else (3 if kural("kirmizi") else 2)   # G59: genel kurul kararı
			if not ikinci and t.count("S") == 1:   # sarıdan sonra doğrudan kırmızı: sarı sayılır
				ks[0] = int(ks[0]) + 1
			d.ceza[ad] = int(d.ceza.get(ad, 0)) + m
			G.append([w, ad, "K2" if ikinci else "K", m])
		else:
			ks[0] = int(ks[0]) + 1
			if int(ks[0]) % SARI_SINIR == 0:
				d.ceza[ad] = int(d.ceza.get(ad, 0)) + 1
				G.append([w, ad, "S", int(ks[0])])
		d.kart[ad] = ks

# Kadro ekranı için: [cezalılar metni, kart sınırındakiler metni] (boş olabilir)
func disiplin_metni() -> Array:
	if not var_mi(): return ["", ""]
	var c: Array = []
	for ad in cezalilar(): c.append(_hb("%s (%d maç)", "%s (%d %s)") % ([ad, ceza_kalan(ad)] if not Dil.en else [ad, ceza_kalan(ad), "match" if ceza_kalan(ad) == 1 else "matches"]))
	var s: Array = []
	for ad in (d.get("kart", {}) as Dictionary).keys():
		var n := int(d.kart[ad][0])
		if n % SARI_SINIR == SARI_SINIR - 1 and ceza_kalan(ad) == 0: s.append([ad, n])
	s.sort_custom(func(a, b): return a[0] < b[0])
	var ct := (_hb("Cezalı: ", "Suspended: ") + ", ".join(c)) if not c.is_empty() else ""
	var st := (_hb("Kart sınırında: ", "One booking from a ban: ") + ", ".join(s.map(func(x): return _hb("%s (%d sarı)", "%s (%d yellows)") % x))) if not s.is_empty() else ""
	return [ct, st]

# haberler: w (1'den) haftasının disiplin satırları
func disiplin_haberleri(w: int) -> Array:
	var r: Array = []
	for g in d.get("kartg", []):
		if int(g[0]) != w: continue
		var ad := str(g[1]); var n := int(g[3])
		match str(g[2]):
			"C": r.append(_hb("%s cezası nedeniyle forma giyemedi.", "%s missed the match through suspension.") % ad)
			"S": r.append(_hb("%s sezonun %d. sarı kartını gördü; bir sonraki maçta cezalı.", "%s picked up yellow card no. %d of the season and will miss the next match.") % [ad, n])
			"K2": r.append(_hb("%s ikinci sarıdan kırmızı kart gördü; 1 maç ceza.", "%s was sent off for a second yellow; 1-match ban.") % ad)
			"K": r.append(_hb("%s doğrudan kırmızı kart gördü; %d maç ceza.", "%s was shown a straight red card; %d-match ban.") % [ad, n])
	return r

# ---------- sakatlıklar (0.13.0): Champion Battle Manager'daki sağlık ekibi listesinin karşılığı ----------
# Yalnız bizim kulüp, yalnız lig. Kullanıcının oynadığı maçta motorun sakatlıkları (Mac.sakatlar), simüle haftalarda
# maç başına ortalama 0,25 sakatlık (sezonda ≈8; Avrupa liglerindeki kulüp ortalamasına yakın), kaleci daha az.
# Tür ve süre gerçekçi aralıklardan: kas zorlanması 1–3 maç … çapraz bağ 24–32 maç (sezonun kalanı, yeni sezona taşar).
# d.sak: ad → [kalan maç, tür], d.sakg: [[hafta, ad, "Y" yeni / "D" döndü / "E" sezona eksik başlıyor, tür, maç], ...]
# Sakatlar sıradaki maçın kadrosunda (3B maç, Kadro, simüle gücü) yoktur; kaptanlık bandı el değiştirmez.
# Yaz arası (≈6 hafta) süreden düşülür. Kayıt user://km3-lig.json içinde: Verilerimi sil onu da siler.
const SAKATLIK := [["Darbe", "Knock", 1, 1, 20.0], ["Kas zorlanması", "Muscle strain", 1, 3, 30.0], ["Arka adale sakatlığı", "Hamstring injury", 2, 5, 22.0],
	["Ayak bileği burkulması", "Sprained ankle", 1, 4, 18.0], ["Kasık sakatlığı", "Groin strain", 2, 4, 12.0], ["Diz bağı zorlanması", "Knee ligament strain", 3, 7, 6.0],
	["Menisküs yırtığı", "Torn meniscus", 6, 10, 2.0], ["Çapraz bağ kopması", "Cruciate ligament rupture", 24, 32, .6]]
const SAKAT_ORAN := .25
const YAZ_ARASI := 6
var _mac_sakatlari = null     # kullanıcının maçında sakatlanan oyuncularımız (kullanici_sonuc → hafta_bitir); null: simüle

func sakatlar() -> Array:
	if not var_mi(): return []
	var r: Array = (d.get("sak", {}) as Dictionary).keys()
	r.sort()
	return r

# sıradaki maçta oynayamayanlar: cezalılar + sakatlar
func yoklar() -> Array:
	var r := cezalilar()
	for ad in sakatlar():
		if not r.has(ad): r.append(ad)
	r.sort()
	return r

func sakat_kalan(ad: String) -> int: return int(d.get("sak", {}).get(ad, [0, 0])[0]) if var_mi() else 0
func sakatlik_adi(t: int) -> String: return str(SAKATLIK[clampi(t, 0, SAKATLIK.size() - 1)][1 if Dil.en else 0])

func _sakatlik_tur(rng: RandomNumberGenerator) -> Array:   # [tür, maç]
	var top := 0.0
	for s in SAKATLIK: top += float(s[4])
	var x := rng.randf() * top
	for i in SAKATLIK.size():
		x -= float(SAKATLIK[i][4])
		if x <= 0.0: return [i, rng.randi_range(int(SAKATLIK[i][2]), int(SAKATLIK[i][3]))]
	return [0, 1]

func _sim_sakatlar(rng: RandomNumberGenerator) -> Array:
	var oy: Array = _kadro().get("oy", [])
	var r: Array = []
	if oy.is_empty(): return r
	for _i in _poisson(SAKAT_ORAN * sakat_carpan(), rng):
		var top := 0.0
		for o in oy: top += .25 if str(o.get("mk", "")) == "KL" else 1.0
		var x := rng.randf() * top
		for o in oy:
			x -= .25 if str(o.get("mk", "")) == "KL" else 1.0
			if x <= 0.0:
				if not r.has(str(o.n)): r.append(str(o.n))
				break
	return r

func _sakatlik_isle(rng: RandomNumberGenerator) -> void:
	var w := int(d.hafta) + 1
	if not d.has("sak"): d.sak = {}
	if not d.has("sakg"): d.sakg = []
	var G: Array = d.sakg
	# bu hafta sakat olanlar oynamadı: süreden bir maç düş
	for ad in sakatlar():
		var s: Array = d.sak[ad]
		var k := int(s[0]) - 1
		if k <= 0:
			d.sak.erase(ad); G.append([w, ad, "D", int(s[1]), 0])
		else: d.sak[ad] = [k, int(s[1])]
	var Y: Array = _mac_sakatlari if _mac_sakatlari is Array else _sim_sakatlar(rng)
	_mac_sakatlari = null
	for ad in Y:
		ad = str(ad)
		if ad == "" or d.sak.has(ad): continue
		var t := _sakatlik_tur(rng)
		d.sak[ad] = [int(t[1]), int(t[0])]
		G.append([w, ad, "Y", int(t[0]), int(t[1])])

# yeni sezon: uzun sakatlıklar yaz arasından sonra da sürer
func _sakatlik_devret(sak: Dictionary) -> void:
	var yeni := {}; var G: Array = []
	for ad in sak:
		var k := int(sak[ad][0]) - YAZ_ARASI
		if k > 0: yeni[ad] = [k, int(sak[ad][1])]; G.append([0, ad, "E", int(sak[ad][1]), k])
	if yeni.is_empty(): return
	d.sak = yeni; d.sakg = G
	kaydet()

func _mac_metni(n: int) -> String:
	return _hb("%d maç", "%d %s") % ([n] if not Dil.en else [n, "match" if n == 1 else "matches"])

# Kadro ekranı için: "Sakat: X (Kas zorlanması, 2 maç), ..." ya da ""
func sakatlik_metni() -> String:
	if not var_mi() or sakatlar().is_empty(): return ""
	var c: Array = []
	for ad in sakatlar(): c.append("%s (%s, %s)" % [ad, sakatlik_adi(int(d.sak[ad][1])).to_lower(), _mac_metni(sakat_kalan(ad))])
	return _hb("Sakat: ", "Injured: ") + ", ".join(c)

# Genel bakış "Sağlık ekibi" kartı (CBM 4.29.7 karşılığı): [[ad, sakatlık türü, "N maç"], ...] dönüşü en uzun olan üstte
func saglik_satirlari() -> Array:
	var r: Array = []
	if not var_mi(): return r
	for ad in sakatlar(): r.append([str(ad), sakatlik_adi(int(d.sak[ad][1])), _mac_metni(sakat_kalan(ad)), sakat_kalan(ad)])
	r.sort_custom(func(x, y): return int(x[3]) > int(y[3]) or (int(x[3]) == int(y[3]) and str(x[0]) < str(y[0])))
	return r.map(func(x): return [x[0], x[1], x[2]])
func saglik_ozet() -> String:
	var n := sakatlar().size() if var_mi() else 0
	return _hb("herkes sağlam", "all fit") if n == 0 else (_hb("%d sakat", "%d injured") % n)

# haberler: w (1'den) haftasının sakatlık satırları; w == 0 sezon başı
func sakatlik_haberleri(w: int) -> Array:
	var r: Array = []
	for g in d.get("sakg", []):
		if int(g[0]) != w: continue
		var ad := str(g[1]); var t := sakatlik_adi(int(g[3])).to_lower(); var n := int(g[4])
		match str(g[2]):
			"Y":
				if n >= 20: r.append(_hb("Kötü haber: %s %s. Sağlık ekibi sezonu kapattığını söylüyor.", "Bad news: %s has suffered a %s and is ruled out for the rest of the season.") % [ad, t if Dil.en else t + " yaşadı"])
				else: r.append(_hb("%s sakatlandı (%s); sağlık ekibine göre yaklaşık %s yok.", "%s is injured (%s) and will miss around %s.") % [ad, t, _mac_metni(n)])
			"D": r.append(_hb("%s sakatlığını atlattı; yeniden seçilebilir.", "%s has recovered from injury and is available again.") % ad)
			"E": r.append(_hb("%s sakatlığı nedeniyle sezona eksik başlıyor (%s, %s).", "%s starts the season injured (%s, %s).") % [ad, t, _mac_metni(n)])
	return r

# ---------- antrenman (0.14.0): menajer oyunlarının haftalık antrenman odağı ve takımın zindeliği ----------
# Champion Battle Manager'daki antrenman/kondisyon yönetiminin lig karşılığı. Her hafta bir program: Dengeli (varsayılan),
# Hücum, Savunma, Yoğun, Dinlenme. Program haftanın sonunda zindeliği (%30–100) değiştirir; zindelik simüle gücünü,
# sakatlık riskini ve 3B maçta oyuncularımızın başlangıç kondisyonunu belirler. Hücum: daha çok gol atar ama biraz daha çok yer;
# Savunma tersi. Dengeli zindeliği ≈%88'de tutar. Yoğun: güç +1,5 ama zindelik hızla düşer ve sakatlık riski artar; Dinlenme: güç −1 ama zindelik toparlanır.
# Yeni sezonda program kalır, zindelik hazırlık kampıyla %85'ten başlar. d.ant = program, d.zin = zindelik,
# d.antg = [[hafta, program], ...] program değişiklikleri (haberler). Kayıt user://km3-lig.json: Verilerimi sil onu da siler.
# [TR ad, EN ad, güç, zindelik değişimi/hafta, attığımız gol çarpanı, yediğimiz gol çarpanı, sakatlık çarpanı]
const ANTRENMAN := [["Dengeli", "Balanced", 0.0, 2, 1.0, 1.0, 1.0], ["Hücum", "Attacking", 0.0, -2, 1.08, 1.04, 1.0],
	["Savunma", "Defensive", 0.0, -1, .96, .92, 1.0], ["Yoğun", "Intensive", 1.5, -9, 1.0, 1.0, 1.15], ["Dinlenme", "Recovery", -1.0, 11, 1.0, 1.0, .8]]
const ZIN_BASLA := 85
func antrenman() -> int: return clampi(int(d.get("ant", 0)), 0, ANTRENMAN.size() - 1) if var_mi() else 0
static func antrenman_adi(a: int) -> String: return str(ANTRENMAN[clampi(a, 0, ANTRENMAN.size() - 1)][1 if Dil.en else 0])
func zindelik() -> int: return clampi(int(d.get("zin", ZIN_BASLA)), 30, 100) if var_mi() else ZIN_BASLA
static func zindelik_adi(z: int) -> String:
	if z >= 90: return _hb("Çok zinde", "Very sharp")
	if z >= 75: return _hb("Zinde", "Fit")
	if z >= 60: return _hb("Yorgun", "Tired")
	return _hb("Bitkin", "Exhausted")
func antrenman_etki() -> float: return float(ANTRENMAN[antrenman()][2]) + (zindelik() - ZIN_BASLA) * .06   # güce eklenen (biz); zindelik 100 → +0,9, 50 → −2,1
func sakat_carpan() -> float: return (1.6 - zindelik() * .009) * float(ANTRENMAN[antrenman()][6]) * (1.0 - .06 * tesis())   # 0.20.0 tesis; z 100 → .7, 75 → ≈.93, 30 → 1.33
func zindelik_3b() -> float: return minf(1.0, .9 + zindelik() * .001)   # 3B maçta oyuncularımızın başlangıç kondisyonu çarpanı

func antrenman_degistir(yon: int) -> void:
	if not var_mi() or bitti(): return
	var a := posmod(antrenman() + yon, ANTRENMAN.size())
	d.ant = a
	if not d.has("antg"): d.antg = []
	var G: Array = d.antg
	var w := int(d.hafta) + 1
	if not G.is_empty() and int(G[-1][0]) == w: G[-1][1] = a
	else: G.append([w, a])
	var once: int = int(G[-2][1]) if G.size() >= 2 else 0   # bu haftadan önce geçerli program
	if int(G[-1][1]) == once: G.pop_back()   # aynı haftada geri dönüldü: haber yok
	kaydet()

func _antrenman_isle() -> void:   # haftanın sonunda (hafta_bitir)
	var z := zindelik()
	if antrenman() == 0: z = mini(z + 2, 88) if z < 88 else z - 1   # Dengeli: ≈%88'de dengelenir; tam zindelik dinlenmeyle
	else: z += int(ANTRENMAN[antrenman()][3])
	z += tesis()   # 0.20.0: antrenman tesisi
	d.zin = clampi(z, 30, 100)

func antrenman_aciklama() -> String: return antrenman_aciklama_n(antrenman())
func antrenman_aciklama_n(a: int) -> String:
	return [_hb("Her şeyden biraz; zindelik yavaşça toparlanır.", "A bit of everything; fitness recovers slowly."),
		_hb("Hücum çalışılıyor: daha çok gol, arkada biraz açık.", "Attacking drills: more goals, a little more exposed at the back."),
		_hb("Savunma çalışılıyor: daha az gol yenir, hücum biraz söner.", "Defensive drills: fewer goals conceded, attack a little blunter."),
		_hb("Yoğun program: takım güçlenir ama yorulur, sakatlık riski artar.", "Intensive: the team sharpens but tires; injury risk rises."),
		_hb("Dinlenme: güç biraz düşer, zindelik hızla toparlanır.", "Recovery: a little less sharp, fitness recovers quickly.")][clampi(a, 0, ANTRENMAN.size() - 1)]

func antrenman_haberleri(w: int) -> Array:
	var r: Array = []
	for g in d.get("antg", []):
		if int(g[0]) == w: r.append(_hb("Antrenman programı değişti. ", "Training programme changed. ") + antrenman_aciklama_n(int(g[1])))
	return r

# ---------- basın toplantısı (0.15.0): Champion Battle Manager'daki maç öncesi basın toplantısının karşılığı ----------
# Varsayılan: basını yardımcın karşılar (diplomatik, etkisi yok; Champion'daki "Basın: yardımcım" gibi). Kullanıcı bir maç için
# kendisi konuşabilir: İddialı / Temkinli / Takıma sahip çık. Söylenen, maçın sonucuyla birlikte moral, yönetim güveni ve
# taraftar nabzına yansır (sözünün arkasında durursan kazanırsın, durmazsan geri teper). Her maçtan sonra söz yardımcına döner.
# d.bas = sıradaki maç için seçim, d.basg = [[hafta (0'dan), seçim], ...] oynanan maçlarda söylenenler.
# Kayıt user://km3-lig.json: Verilerimi sil / Ligi bırak siler; yeni sezonda boş başlar. Eski kayıtta yardımcı.
# [TR ad, EN ad, moral [G, B, M], güven [G, B, M], taraftar [G, B, M]]
const BASIN := [["Yardımcım", "My assistant", [0, 0, 0], [0, 0, 0], [0, 0, 0]],
	["İddialı", "Confident", [4, -2, -5], [3, -1, -4], [3, 0, -3]],
	["Temkinli", "Cautious", [0, 0, 0], [0, 1, 2], [-1, -2, -3]],
	["Takıma sahip çık", "Back the players", [2, 2, 4], [0, 0, -2], [0, 0, 0]]]
func basin() -> int: return clampi(int(d.get("bas", 0)), 0, BASIN.size() - 1) if var_mi() else 0
static func basin_adi(b: int) -> String: return str(BASIN[clampi(b, 0, BASIN.size() - 1)][1 if Dil.en else 0])
func basin_degistir(yon: int) -> void:
	if not var_mi() or bitti(): return
	d.bas = posmod(basin() + yon, BASIN.size())
	mesaj = basin_soru() + " " + basin_cevap(basin())
	kaydet()
func _basin_g(w: int) -> int:   # o hafta (0'dan) maçtan önce söylenen; yoksa 0
	for g in d.get("basg", []):
		if int(g[0]) == w: return clampi(int(g[1]), 0, BASIN.size() - 1)
	return 0
func basin_etki(w: int, a: int, y: int) -> Array:   # [moral, güven, taraftar] o haftanın maçı için
	var b := _basin_g(w)
	if b == 0: return [0, 0, 0]
	var k := 0 if a > y else (1 if a == y else 2)
	return [int(BASIN[b][2][k]), int(BASIN[b][3][k]), int(BASIN[b][4][k])]
func _basin_isle() -> void:   # haftanın sonunda (hafta_bitir): bu haftaki maçımız için söyleneni yaz, sözü yardımcıya ver
	var b := basin()
	d.bas = 0
	if b == 0: return
	var w := int(d.hafta)
	for mc in d.fikstur[w]:
		if int(mc[0]) == biz() or int(mc[1]) == biz():
			if not d.has("basg"): d.basg = []
			(d.basg as Array).append([w, b]); return
func basin_soru() -> String:   # sıradaki maçın bağlamına göre gazetecinin sorusu
	var mc := sonraki_mac()
	if mc.is_empty(): return ""
	var rk: int = int(mc[1]) if int(mc[0]) == biz() else int(mc[0])
	if derbi_mi(int(mc[0]), int(mc[1])): return _hb("Soru: \"Derbi haftası; camia galibiyet bekliyor. Ne söyleyeceksiniz?\"", "Question: \"It's derby week and the club expects a win. What do you say?\"")
	var S := _son_sonuclar(2)
	if S.size() == 2 and S.all(func(x): return int(x[0]) < int(x[1])): return _hb("Soru: \"Üst üste iki yenilgi aldınız. Takım bundan nasıl çıkacak?\"", "Question: \"Two defeats in a row. How does the team bounce back?\"")
	var T := tablo()
	for k in mini(3, T.size()):
		if int(T[k].i) == rk and int(d.hafta) >= 3: return _hb("Soru: \"Rakip ligin ilk üçünde. Bu maçtan beklentiniz ne?\"", "Question: \"Your opponent is in the top three. What do you expect?\"")
	if sira_biz() == 1 and int(d.hafta) >= 3: return _hb("Soru: \"Ligin lideri olarak bu maça nasıl hazırlandınız?\"", "Question: \"As league leaders, how have you prepared?\"")
	return _hb("Soru: \"%d. hafta maçından beklentiniz ne?\"", "Question: \"What do you expect from the week %d match?\"") % (int(d.hafta) + 1)
static func basin_cevap(b: int) -> String:
	return [_hb("Basına yardımcın çıkacak: diplomatik cevaplar, ne söz ne risk.", "Your assistant will face the press: diplomatic answers, no promises, no risk."),
		_hb("Sen: \"Bu maçı kazanmaya geldik; üç puan bizim.\" Kazanırsan moral ve güven artar, kaybedersen geri teper.", "You: \"We're here to win; the three points are ours.\" Win and morale and confidence rise; lose and it backfires."),
		_hb("Sen: \"Zor bir maç; rakibe saygımız büyük.\" Kötü sonucun yükü hafifler, taraftar daha iddialı bir hoca ister.", "You: \"A tough game; we have great respect for them.\" A bad result hurts less, but the fans want more ambition."),
		_hb("Sen: \"Oyuncularıma sonuna kadar güveniyorum.\" Moral korunur; yenilgide yönetim bunu bahane sayabilir.", "You: \"I trust my players completely.\" Morale is protected; after a defeat the board may see it as an excuse.")][clampi(b, 0, BASIN.size() - 1)]
static func basin_kisa(b: int) -> String:   # VR alt satırı: yalnız söz
	return [_hb("Basına yardımcın çıkacak.", "Your assistant will face the press."), _hb("Sen: \"Bu maçı kazanmaya geldik; üç puan bizim.\"", "You: \"We're here to win; the three points are ours.\""),
		_hb("Sen: \"Zor bir maç; rakibe saygımız büyük.\"", "You: \"A tough game; we have great respect for them.\""), _hb("Sen: \"Oyuncularıma sonuna kadar güveniyorum.\"", "You: \"I trust my players completely.\"")][clampi(b, 0, BASIN.size() - 1)]
func basin_haberi(w: int, a: int, y: int) -> String:   # haberler: o haftanın maçından önce söylenen ve karşılığı
	var b := _basin_g(w)
	if b == 0: return ""
	var k := 0 if a > y else (1 if a == y else 2)
	var soz: Array = [["", "", ""],
		[_hb("Basın toplantısında \"üç puan bizim\" demiştin: sözünü tuttun.", "You promised three points at the press conference and kept your word."),
			_hb("Basın toplantısında \"üç puan bizim\" demiştin: iddia havada kaldı.", "You promised three points at the press conference; the bold claim fell flat."),
			_hb("Basın toplantısında \"üç puan bizim\" demiştin: sözlerin geri tepti.", "You promised three points at the press conference; your words backfired.")],
		[_hb("Basın toplantısındaki temkinli sözlerin baskıyı azalttı; taraftar daha iddialı bir hoca istiyor.", "Your cautious words eased the pressure; the fans want a bolder manager.")],
		[_hb("Oyuncular hocalarının güvenine karşılık verdi.", "The players repaid their manager's faith."),
			_hb("Oyuncular, basın toplantısında arkalarında duran hocalarını takdir etti.", "The players appreciated their manager backing them in the press."),
			_hb("Oyuncular, basın toplantısında arkalarında duran hocalarını takdir etti.", "The players appreciated their manager backing them in the press.")]][b]
	return str(soz[mini(k, soz.size() - 1)])

# ---------- kulüp kasası ve galibiyet primi (0.16.0): Champion Battle Manager'daki kulüp maliyesinin karşılığı ----------
# Kasa (mn €): her hafta yayın geliri gelir, maaşlar gider; iç saha maçında bilet geliri taraftar nabzıyla; sezon sonunda sıra ödülü.
# Bütçe kulübün gücüne ve ligin büyüklüğüne göre (bir model; gerçek kulüp bütçesi değil). Maç öncesi **galibiyet primi**
# (Türk futbolunun bildik primi): Yok (varsayılan) / Normal / Yüksek / Rekor — yalnız kazanılırsa ödenir; oyuncuları
# kamçılar (simüle güç +0,8…+2,4, 3B maçta morale +3…+9), kasadan çıkar. Kasa eksideyse yönetim yüksek prime izin vermez
# ve güveni düşer (başkan mali disiplinciyse daha çok). Her maçtan sonra prim "Yok"a döner.
# d.kasa, d.prim (sıradaki maç), d.primg [[hafta (0'dan), seçim, ödenen]], d.mal {"g": gelir, "m": maaş, "p": prim, "o": ödül} bu sezon,
# d.kasaw: kasanın eksiye düştüğü hafta (haber). Kayıt user://km3-lig.json: Verilerimi sil / Ligi bırak siler; kasa yeni sezona taşınır.
# [TR ad, EN ad, maaş bütçesinin yüzdesi olarak galibiyet başına prim, simüle güce ek, 3B moral eki]
const PRIM := [["Yok", "None", 0.0, 0.0, 0], ["Normal", "Standard", .006, .8, 3], ["Yüksek", "High", .012, 1.6, 6], ["Rekor", "Record", .02, 2.4, 9]]
const LIG_OLCEK := {"en": 3.2, "es": 1.9, "de": 1.9, "it": 1.7, "fr": 1.3, "sa": 1.1, "tr": 1.0, "us": .9, "br": .8, "pt": .7, "nl": .7,
	"mx": .6, "be": .5, "jp": .5, "cn": .5, "ar": .35, "gr": .35, "sc": .35, "at": .35, "qa": .35, "kr": .25, "au": .25, "co": .25,
	"ma": .15, "eg": .15, "dz": .15, "tn": .15, "za": .15}
func maas_butcesi() -> float:   # sezonluk maaş gideri (mn €)
	if not var_mi(): return 0.0
	var ort := 0.0
	for g in d.guc: ort += float(g)
	ort /= maxf(1.0, (d.guc as Array).size())
	return lig_olcek(lig_veri()) * 40.0 * exp(.035 * (float(d.guc[biz()]) - ort))   # ligin ortalamasına göre: büyük kulüp ≈2,5 kat, küçük ≈0,4 kat
func kasa() -> float: return float(d.get("kasa", maas_butcesi() * .15)) if var_mi() else 0.0
static func para(x: float) -> String:   # TR "12,4 mn €" · EN "€12.4m"
	var s := ("%.1f" % absf(x)) if absf(x) < 100.0 else str(roundi(absf(x)))
	var e := "−" if x < -.05 else ""
	return (e + "€" + s + "m") if Dil.en else (e + s.replace(".", ",") + " mn €")
func prim() -> int: return clampi(int(d.get("prim", 0)), 0, PRIM.size() - 1) if var_mi() else 0
static func prim_adi(p: int) -> String: return str(PRIM[clampi(p, 0, PRIM.size() - 1)][1 if Dil.en else 0])
func prim_tutar(p := -1) -> float: return maas_butcesi() * float(PRIM[prim() if p < 0 else p][2])
func prim_etki() -> float: return float(PRIM[prim()][3])
func prim_moral() -> int: return int(PRIM[prim()][4])
func prim_degistir(yon: int) -> void:
	if not var_mi() or bitti(): return
	var en_cok := 1 if kasa() < 0.0 else PRIM.size() - 1   # kasa eksideyken yönetim yüksek prime izin vermez
	d.prim = posmod(prim() + yon, en_cok + 1)
	if prim() == 0: mesaj = _hb("Galibiyet primi yok.", "No win bonus.")
	else: mesaj = _hb("Galibiyet primi: kazanırsak oyunculara %s.", "Win bonus: %s to the players if we win.") % para(prim_tutar())
	if kasa() < 0.0 and yon != 0: mesaj += _hb(" Kasa ekside: yönetim yüksek prime izin vermiyor.", " The balance is negative: the board won't allow a bigger bonus.")
	kaydet()
func _mal_ekle(k: String, x: float) -> void:
	if not d.has("mal"): d.mal = {"g": 0.0, "m": 0.0, "p": 0.0, "o": 0.0}
	d.mal[k] = float(d.mal.get(k, 0.0)) + x
func mal(k: String) -> float: return float(d.get("mal", {}).get(k, 0.0)) if var_mi() else 0.0
# G63 yayın geliri dağılımı: Premier League modeli (premierleague.com "How much money do clubs receive from the distribution of
# broadcast rights?": yurt içi yayın gelirinin %50'si eşit, %25'i yayın ücreti — maçın canlı yayın sayısına göre, %25'i sıralama
# ödemesi — final sırasına göre). Öteki liglerde aynı model "tahmin". Yayın havuzu maaş bütçesinin %60'ı ölçüsünde (model):
# her hafta eşit pay + yayın ücreti (büyük kulüp daha çok yayınlanır: ×1,45 … ×0,55; PL'de en çok yayınlanan ≈2,6 kat), sezon
# sonunda sıralama ödemesi (1.'ye n pay, sonuncuya 1 pay). Genel kurulda "eşit dağıtım" kabul edildiyse yayın ücreti ve sıralama eşitlenir.
const YAYIN_PAY := [.5, .25, .25]   # eşit, yayın ücreti, sıralama
func haftalik_yayin() -> float: return maas_butcesi() * .6 / maxf(1.0, hafta_sayisi()) * (YAYIN_PAY[0] + YAYIN_PAY[1] * yayin_ucret_k())
func yayin_ucret_k() -> float:   # canlı yayın sıklığı çarpanı (güç sırasına göre)
	if kural("yayin"): return 1.0
	var n: int = (d.takimlar as Array).size()
	return 1.45 - .9 * float(_guc_sirasi() - 1) / maxf(1.0, n - 1)
func yayin_sira_odemesi(s: int) -> float:   # sezon sonu sıralama ödemesi (s. sıra)
	var n: int = (d.takimlar as Array).size()
	var pay := 1.0 if kural("yayin") else float(n - s + 1) / (float(n + 1) / 2.0)
	return maas_butcesi() * .6 * YAYIN_PAY[2] * pay
func yayin_kaynak() -> String: return _hb("resmî lig dağıtımı (50/25/25)", "official league split (50/25/25)") if _tk_lig() == "en" else _hb("tahmin (İngiltere ligi modeli)", "estimate (English league model)")
func bilet_geliri() -> float: return maas_butcesi() * .4 / maxf(1.0, hafta_sayisi() / 2.0) * (.55 + taraftar() / 133.0)   # nabız 60 → ≈1
func _maliye_isle() -> void:   # haftanın sonunda (hafta_bitir; skorlar yazıldıktan sonra, hafta ilerlemeden)
	var w := int(d.hafta); var k0 := kasa(); var k := k0
	var p := prim(); d.prim = 0
	var gel := haftalik_yayin(); var mas := (maas_butcesi() + sz_zam_toplam()) / maxf(1.0, hafta_sayisi())   # 0.30.0: sözleşme zamları
	for mc in d.fikstur[w]:
		var ev := int(mc[0]) == biz()
		if not ev and int(mc[1]) != biz(): continue
		if ev: gel += bilet_geliri()
		var a := int(mc[2]) if ev else int(mc[3]); var y := int(mc[3]) if ev else int(mc[2])
		if p > 0:
			var od := prim_tutar(p) if a > y else 0.0
			if not d.has("primg"): d.primg = []
			(d.primg as Array).append([w, p, snappedf(od, .01)])
			k -= od; _mal_ekle("p", od)
	k += gel - mas; _mal_ekle("g", gel); _mal_ekle("m", mas)
	d.kasa = snappedf(k, .001)
	if k < 0.0 and k0 >= 0.0: d.kasaw = w
func _odul_isle() -> void:   # sezon sonu: sıra ödülü (bitti() olduktan sonra, bir kez)
	if d.has("odul"): return
	var n: int = (d.takimlar as Array).size(); var s := sira_biz()
	var od := maas_butcesi() * (.25 * float(n - s + 1) / n + (.15 if s == 1 else 0.0))
	var ys := yayin_sira_odemesi(s)   # G63: yayın gelirinin sıralama payı
	d.yso = snappedf(ys, .01); _mal_ekle("g", ys); d.kasa = snappedf(kasa() + ys, .001)
	d.odul = snappedf(od, .01); d.kasa = snappedf(kasa() + od, .001); _mal_ekle("o", od)
func maliye_guven() -> float:   # yönetim güvenine: kasa eksideyse −, mali disiplinci başkan 1,5 kat
	var k := kasa(); if k >= 0.0: return 0.0
	return -minf(15.0, 30.0 * -k / maxf(.1, maas_butcesi())) * (1.5 if baskan()[1] == "Mali disiplinci" else 1.0)
func _prim_g(w: int) -> Array:
	for g in d.get("primg", []):
		if int(g[0]) == w: return g
	return []
func maliye_haberleri(w: int) -> Array:   # w: maçın haftası (0'dan)
	var r: Array = []
	var g := _prim_g(w)
	if not g.is_empty():
		if float(g[2]) > 0.0: r.append(_hb("Galibiyet primi (%s) dağıtıldı: oyunculara %s.", "Win bonus (%s) paid out: %s to the players.") % [prim_adi(int(g[1])), para(float(g[2]))])
		else: r.append(_hb("%s prim de yetmedi; prim kasada kaldı.", "Even a %s bonus wasn't enough; the money stays in the bank.") % prim_adi(int(g[1])).to_lower())
	if int(d.get("kasaw", -1)) == w: r.append(_hb("Kulübün kasası eksiye düştü (%s); yönetim harcamaları yakından izliyor.", "The club's balance has gone negative (%s); the board is watching spending closely.") % para(kasa()))
	return r
# ---------- mali denetim (0.23.0): Champion Battle Manager'daki finansal sürdürülebilirlik kuralının (Gelişim Defteri G76) ----------
# ve FM'deki mali kuralların lig karşılığı. Başabaş kuralı: son 3 sezonun (bu sezon dahil) mali sonucu (gelir − gider) toplamı
# maaş bütçesinin %10'undan fazla zarar gösteremez (model; gerçek bir federasyonun rakamı değil). Gelir: yayın, bilet, sıra ödülü,
# transfer geliri, kurulun bütçe desteği; gider: maaş, primler, transfer harcaması, tesis/akademi yatırımı, denetim cezası.
# Sezon boyunca tahmin (kalan haftaların yayın/bilet/maaşı + bugünkü sıranın ödülü) kulüp raporunda; sezon sonunda karar
# tarihçeye yazılır (mr, mdt, mds, mdi). Aşıldıysa yeni sezonun başında para cezası (maaş bütçesinin %4'ü), üst üste ikinci
# kez aşılırsa ceza 1,5 kat ve yaz transfer dönemi yasağı (satış serbest). Ceza yönetim güvenini düşürür (mali disiplinci
# başkanda 1,5 kat). Kayıt: d.mdc ({c, y, a}), d.mdw (uyarı haftası), d.mal.mc — user://km3-lig.json; Verilerimi sil siler.
const MD_SEZON := 3
const MD_TOLERANS := .10
const MD_CEZA := .04
func mali_sonuc() -> float:   # bu sezonun gelir − gideri
	return mal("g") + mal("o") + mal("ts") + mal("kd") + mal("kt") - mal("m") - mal("p") - mal("t") - mal("ky") - mal("mc") - mal("kp") - mal("si")   # 0.24.0 kamp; 0.30.0 imza paraları
func _md_onceki() -> Array:   # bu sezondan önceki son MD_SEZON − 1 sezonun tarihçe kaydı (0.23.0 öncesi sezonlarda mr yok: denetime girmez)
	var T: Array = _tarih_kulup().filter(func(x): return int(x.s) < int(d.sezon))
	return T.slice(maxi(0, T.size() - (MD_SEZON - 1)))
# UEFA'nın başabaş kuralındaki kabul edilebilir sapma (sahipten katkısız 5 mn €) küçük kulübün alt sınırıdır: maaş bütçesi
# küçük ligde (ör. 6–7 mn €) %10 sınır 0,6 mn €'ya iner, hiç harcama yapmayan kulüp alt sıralarda bitirince bile aşıyordu (18 Ara 2026)
const MD_MUTLAK := 5.0
func md_sinir() -> float: return -maxf(maas_butcesi() * MD_TOLERANS, MD_MUTLAK)
func md_tahmin() -> float:   # bu sezonun beklenen mali sonucu (bitince gerçek sonuç)
	var r := mali_sonuc()
	if not var_mi() or bitti(): return r
	var H := hafta_sayisi(); var B := maas_butcesi()
	r += (H - int(d.hafta)) * (haftalik_yayin() - (B + sz_zam_toplam()) / maxf(1.0, H))
	for w in range(int(d.hafta), H):
		for mc in d.fikstur[w]:
			if int(mc[0]) == biz(): r += bilet_geliri()
	if not d.has("odul"):
		var n: int = (d.takimlar as Array).size()
		# beklenen final sırası: sezonun ilk çeyreğinde tablo henüz bir şey söylemez → kadro gücü sırası; sonra ikisi harmanlanır, son çeyrekte tablo
		var f := clampf((float(d.hafta) / maxf(1.0, H) - .25) / .5, 0.0, 1.0)
		var s := clampi(roundi(lerpf(float(_guc_sirasi()), float(sira_biz()), f)), 1, n)
		r += B * (.25 * float(n - s + 1) / n + (.15 if s == 1 else 0.0)) + yayin_sira_odemesi(s)   # G63
	return r
func md_toplam(tahmin := false) -> float:
	var t := md_tahmin() if tahmin else mali_sonuc()
	for x in _md_onceki(): t += float(x.get("mr", 0.0))
	return t
func md_durum() -> int:   # 0 uygun, 1 sınırda, 2 aşıyor (tahmine göre)
	if not var_mi(): return 0
	var t := md_toplam(true); var s := md_sinir()
	return 0 if t >= s * .5 else (1 if t >= s else 2)
static func md_durum_adi(k: int) -> String: return Lig._hb(["uygun", "sınırda", "aşıyor"][clampi(k, 0, 2)], ["compliant", "borderline", "in breach"][clampi(k, 0, 2)])
func md_ozet() -> String:   # "−2,1 mn € / sınır −4,0 mn € · uygun"
	return "%s / %s %s  ·  %s" % [para(md_toplam(true)), _hb("sınır", "limit"), para(md_sinir()), md_durum_adi(md_durum())]
func _tarih_kulup() -> Array:   # G144: tarihçenin bu kulüpteki sezonları (mali denetim eski kulübün sonuçlarını taşımaz)
	var kb := int(d.get("kbas", 1))
	return (d.get("tarih", []) as Array).filter(func(x): return int(x.s) >= kb)
func md_ard() -> int:   # tarihçenin sonunda üst üste kaç sezon kural aşıldı (bu kulüpte)
	var n := 0
	var T: Array = _tarih_kulup()
	for i in range(T.size() - 1, -1, -1):
		if not bool(T[i].get("mdi", false)): break
		n += 1
	return n
func _md_ceza() -> void:   # yeni sezonun başında (sonraki_sezon)
	var T: Array = _tarih_kulup()
	if T.is_empty() or not bool(T[-1].get("mdi", false)) or d.has("mdc"): return
	var a := md_ard()
	var c := maas_butcesi() * MD_CEZA * (1.5 if a >= 2 else 1.0)
	d.mdc = {"c": snappedf(c, .01), "y": a >= 2, "a": a}
	d.kasa = snappedf(kasa() - c, .001); _mal_ekle("mc", c)
	kaydet()
func md_yasak() -> bool: return var_mi() and bool(d.get("mdc", {}).get("y", false))
func md_guven() -> float:
	if not var_mi() or not d.has("mdc"): return 0.0
	return -(4.0 + (2.0 if md_yasak() else 0.0)) * (1.5 if baskan()[1] == "Mali disiplinci" else 1.0)
func md_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan)
	var r: Array = []
	if w == 0 and d.has("mdc"):
		var t := _hb("Mali denetim: geçen sezon başabaş sınırı aşıldı; kulübe %s para cezası.", "Financial rules: the break-even limit was broken last season; the club is fined %s.") % para(float(d.mdc.c))
		if md_yasak(): t += " " + _hb("Üst üste ikinci ihlal: bu yaz transfer yasağı.", "Second breach in a row: no signings this summer.")
		if baskan()[1] == "Mali disiplinci": t += " " + _hb("Başkan %s öfkeli.", "Chairman %s is furious.") % str(baskan()[0])
		r.append(t)
	if int(d.get("mdw", -1)) == w: r.append(_hb("Mali denetçiler uyardı: bu gidişle üç sezonluk başabaş sınırı (%s) aşılacak.", "The financial auditors warn: on this course the three-season break-even limit (%s) will be broken.") % para(md_sinir()))
	if bitti() and w == hafta_sayisi() - 1:
		for x in d.get("tarih", []):
			if int(x.s) == int(d.sezon) and x.has("mdi"):
				if bool(x.mdi): r.append(_hb("Mali denetim kararı: üç sezonun sonucu %s, sınır %s; kural aşıldı. Ceza yeni sezonun başında kesilecek.", "Financial rules verdict: three-season result %s against a limit of %s; the rule was broken. The penalty comes at the start of next season.") % [para(float(x.mdt)), para(float(x.mds))])
				elif float(x.mdt) < float(x.mds) * .5: r.append(_hb("Mali denetim: üç sezonun sonucu %s; sınırın (%s) hemen içinde kaldık.", "Financial rules: three-season result %s; we stayed just inside the limit (%s).") % [para(float(x.mdt)), para(float(x.mds))])
	return r
func maliye_ozet() -> String:   # "Kasa 12,4 mn € · prim: Normal"
	return _hb("Kasa %s", "Balance %s") % para(kasa())

# ---------- kaptan (0.10.18): menajer oyunlarındaki kaptan ve yardımcı kaptan ----------
# d.kap = [kaptan, yardımcı], ikisi de ilk 11'den. İlk açılışta asistan seçer (yetenek + bu sezonki maç sayısı);
# kullanıcı Kadro görünümündeki "Kaptan" satırıyla ilk 11'de gezinerek bandı verir (yeni kaptan yardımcıysa eski kaptan yardımcı olur).
# Kaptan ilk 11'den çıkarsa (diziliş değişti) bant yardımcıya geçer. d.kapg = [[hafta, ad], ...] bant değişiklikleri (haberler).
func _ilk11_adlar() -> Array:   # cezalılar dahil: ceza bitince bant sahibine döner, haber yazılmaz
	return (_kadro(true).get("oy", []) as Array).map(func(o): return str(o.n))

func _kaptan_oner(haric := "") -> String:
	var en := ""; var p := -1.0
	for o in _kadro(true).get("oy", []):
		var x := [0, "", str(o.n), yetenek(float(o.get("ca", 0.0))), 0, true, int(karne(str(o.n))[0])]
		if str(x[2]) == haric: continue
		var s := float(x[3]) + 1.5 * float(x[6])
		if s > p or (is_equal_approx(s, p) and str(x[2]) < en): p = s; en = str(x[2])
	return en

func kaptan() -> Array:   # [kaptan, yardımcı] ya da []
	if not var_mi(): return []
	var I := _ilk11_adlar()
	if I.size() < 2: return []
	var k: Array = d.get("kap", [])
	var ka := str(k[0]) if k.size() > 0 else ""
	var ya := str(k[1]) if k.size() > 1 else ""
	if not I.has(ka):
		ka = ya if I.has(ya) else _kaptan_oner()
	if not I.has(ya) or ya == ka: ya = _kaptan_oner(ka)
	if k.size() != 2 or str(k[0]) != ka or str(k[1]) != ya: _kaptan_yaz(ka, ya)
	return [ka, ya]

func _kaptan_yaz(ka: String, ya: String) -> void:
	var k: Array = d.get("kap", [])
	var onceki := str(k[0]) if k.size() > 0 else ""
	d.kap = [ka, ya]
	if ka != onceki:
		if not d.has("kapg"): d.kapg = []
		var G: Array = d.kapg
		if onceki == "": G.clear(); G.append([0, ka])   # ilk seçim (yeni sezon ya da kaptandan önceki kayıt): sezonun kaptanı, "değişti" haberi değil
		elif not G.is_empty() and int(G[G.size() - 1][0]) == int(d.hafta): G[G.size() - 1] = [int(d.hafta), ka]   # aynı hafta içinde son seçim geçerli
		else: G.append([int(d.hafta), ka])
		if G.size() >= 2 and str(G[G.size() - 1][1]) == str(G[G.size() - 2][1]): G.pop_back()           # gezinip aynı kaptana dönüldü: haber yok
	kaydet()

func kaptan_degistir(yon: int) -> void:
	var I := _ilk11_adlar(); var k := kaptan()
	if k.is_empty(): return
	var yeni: String = I[posmod(I.find(k[0]) + yon, I.size())]
	_kaptan_yaz(yeni, str(k[0]) if yeni == str(k[1]) else str(k[1]))

func kaptan_metni() -> String:   # "Kaptan: X  ·  Yardımcı: Y" ya da ""
	var k := kaptan()
	if k.is_empty(): return ""
	return _hb("Kaptan: %s  ·  Yardımcı: %s", "Captain: %s  ·  Vice-captain: %s") % [k[0], k[1]]

func kaptan_isareti(ad: String) -> String:   # kadro satırında adın yanına: " (K)" / " (Y)" — EN " (C)" / " (VC)"
	var k := kaptan()
	if k.is_empty(): return ""
	if ad == str(k[0]): return _hb("  (K)", "  (C)")
	if ad == str(k[1]): return _hb("  (Y)", "  (VC)")
	return ""

# ---------- oyuncu karnesi (menajer oyunlarındaki kadro ekranı: maç · asist · ortalama not) ----------
# d.oyn: ad → [maç, asist, not toplamı ×10]; yalnız kullanıcının oynadığı lig maçlarından (simüle haftalar not üretmez).
func _karne_yaz(oyuncular: Array) -> void:
	if not d.has("oyn"): d.oyn = {}
	for o in oyuncular:
		var ad := str(o.get("n", ""))
		if ad == "": continue
		var k: Array = d.oyn.get(ad, [0, 0, 0])
		d.oyn[ad] = [int(k[0]) + 1, int(k[1]) + int(o.get("a", 0)), int(k[2]) + roundi(float(o.get("not_", 6.0)) * 10.0)]

# maçın adamı (haberler için): d.mo["hafta"] = [ad, not ×10, gol] — kullanıcının oynadığı haftalarda en yüksek notlu bizim oyuncu
# (eşit notta asisti/golü çok olan); simüle haftalarda ve eski kayıtlarda yoktur, haber çıkmaz.
func _mo_yaz(oyuncular: Array) -> void:
	var en: Dictionary = {}
	for o in oyuncular:
		if str(o.get("n", "")) == "": continue
		if en.is_empty() or float(o.get("not_", 0.0)) > float(en.get("not_", 0.0)) \
				or (is_equal_approx(float(o.get("not_", 0.0)), float(en.get("not_", 0.0))) and int(o.get("g", 0)) + int(o.get("a", 0)) > int(en.get("g", 0)) + int(en.get("a", 0))):
			en = o
	if en.is_empty(): return
	if not d.has("mo"): d.mo = {}
	d.mo[str(int(d.hafta))] = [str(en.n), roundi(float(en.get("not_", 6.0)) * 10.0), int(en.get("g", 0))]

func mac_adami(w: int) -> Array:   # [ad, not, gol] ya da []
	var m: Array = d.get("mo", {}).get(str(w), [])
	return [] if m.is_empty() else [str(m[0]), float(m[1]) / 10.0, int(m[2])]

# sezonun maçın adamı (0.10.15): d.mo'dan kim kaç kez maçın adamı oldu — [[ad, kez], ...] çoktan aza (eşitlikte ad)
func mo_sayilari() -> Array:
	var say := {}
	for w in d.get("mo", {}):
		var m: Array = d.mo[w]
		if m.is_empty(): continue
		say[str(m[0])] = int(say.get(str(m[0]), 0)) + 1
	var r: Array = []
	for ad in say: r.append([ad, int(say[ad])])
	r.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[0] < b[0])
	return r

func mo_lideri_metni() -> String:   # "Veli Tan · 7 kez" ya da ""
	var r := mo_sayilari()
	if r.is_empty(): return ""
	return _hb("%s · %d kez", "%s · %d times") % [r[0][0], r[0][1]]

func karne(ad: String) -> Array:    # [maç, asist, ortalama not (0 = oynamadı)]
	var k: Array = d.get("oyn", {}).get(ad, [0, 0, 0])
	return [int(k[0]), int(k[1]), (float(k[2]) / 10.0 / int(k[0])) if int(k[0]) > 0 else 0.0]

# en yüksek ortalama (en az 3 maç, yoksa en az 1): [ad, ortalama, maç] ya da []
func karne_en_iyi() -> Array:
	var en := []
	for alt in [3, 1]:
		for ad in d.get("oyn", {}):
			var k := karne(ad)
			if k[0] >= alt and (en.is_empty() or k[2] > en[1]): en = [ad, k[2], k[0]]
		if not en.is_empty(): break
	return en

# kadro başlığı: diziliş ve ilk 11'in ortalama yeteneği
func kadro_ozet() -> String:
	var K := kadro_satirlari()
	if K.is_empty(): return ""
	var t := 0; var n := 0
	for x in K:
		if x[5]: t += int(x[3]); n += 1
	var dz := str(_kadro().get("dzAd", diz))
	return "%s  ·  ilk 11 ort. %d" % [dz, roundi(float(t) / maxf(1, n))]

# Champion'ın yetenek puanı (24–167) → 0-100
static func yetenek(ca: float) -> int: return clampi(roundi(ca / 1.7), 1, 99)

# ---------- sezon ödülleri: yılın oyuncusu, yılın teknik direktörü, sezonun 11'i (menajer oyunlarındaki sezon sonu ödülleri) ----------
# Her kulübün ilk 11'i (kendi kulübümüzde ana menüdeki dizilişle kurulan kadro) bir sezon puanı alır:
# yetenek + kulübün puan ortalaması ve sırası + lig golü (mevkiye göre ağırlık) + kaleci/defansta yenilen gol ortalaması.
# Sezon sürerken "ödül yarışı" gösterilir; sezon bitince kazananlar mesaja ve tarihçeye yazılır.
const ODUL_GOL := {"F": 2.0, "O": 2.6, "D": 3.2, "G": 0.0}
var _ilk11_on := {}
func _ilk11ler() -> Array:      # her kulüp için [[ad, rol, mevki, yetenek], ...]
	var a := "%d|%d|%d|%s|%d" % [int(d.lig), int(d.sezon), biz(), diz, transferler().size()]
	if _ilk11_on.get("a", "") != a:
		var r: Array = []
		var T: Array = lig_veri().takimlar
		for i in T.size():
			var k: Dictionary = kulup_kadro(i)
			var L: Array = []
			for o in k.get("oy", []): L.append([str(o.n), str(o.get("rol", "O")), str(o.get("mk", "")), yetenek(float(o.get("ca", 0.0)))])
			r.append(L)
		_ilk11_on = {"a": a, "r": r}
	return _ilk11_on.r

# bütün ilk 11'lerin sezon puanı, yüksekten düşüğe: [puan, ad, rol, mevki, kulüp, gol, yetenek]
func odul_puanlari() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var T := tablo()
	var n := T.size()
	var bilgi := {}
	for k in n: bilgi[int(T[k].i)] = [T[k], k + 1]
	var I := _ilk11ler()
	for ti in I.size():
		var t: Dictionary = bilgi[ti][0]
		if int(t.O) == 0: continue
		var o := float(t.O)
		var takim_p := float(t.P) / o * 8.0 + float(n - int(bilgi[ti][1])) / maxf(1.0, n - 1.0) * 10.0
		var savunma := clampf((1.35 - float(t.Y) / o) * 9.0, -8.0, 9.0)
		for x in I[ti]:
			var g := int(d.goller.get(str(ti) + "|" + str(x[0]), 0))
			var rol := str(x[1])
			var p := float(x[3]) * .5 + takim_p + float(g) * float(ODUL_GOL.get(rol, 2.0)) * (34.0 / maxf(o, 1.0)) * .35
			if rol == "G": p += savunma * 1.1
			elif rol == "D": p += savunma * .75
			elif rol == "O": p += 4.0     # oyun kurucu: golü az ama oyunun yükünü taşır
			r.append([snappedf(p, .1), str(x[0]), rol, str(x[2]), ti, g, int(x[3])])
	r.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return r

# yılın oyuncusu yarışı (ekran ve VR): [sıra, oyuncu, mevki kodu, kulüp kısa, kulüp ad, gol, puan, biz mi]
func yilin_oyuncusu_adaylari(n := 10) -> Array:
	var r: Array = []
	var P := odul_puanlari()
	for k in mini(n, P.size()):
		var x: Array = P[k]
		r.append([k + 1, x[1], x[3], takim(x[4]).kisa, takim(x[4]).ad, x[5], roundi(x[0]), x[4] == biz()])
	return r

func yilin_oyuncusu_metni() -> String:
	var y := yilin_oyuncusu_adaylari(1)
	return "" if y.is_empty() else "%s (%s)" % [y[0][1], y[0][3]]

# sezonun 11'i (4-3-3): en yüksek puanlı 1 kaleci, 4 defans, 3 orta saha, 3 forvet — [rol, mevki kodu, oyuncu, kulüp kısa, puan, biz mi, kulüp ad]
func sezonun_11i() -> Array:
	var r: Array = []
	var kota := {"G": 1, "D": 4, "O": 3, "F": 3}
	for x in odul_puanlari():
		var rol := str(x[2])
		if int(kota.get(rol, 0)) <= 0: continue
		kota[rol] = int(kota[rol]) - 1
		r.append([rol, x[3], x[1], takim(x[4]).kisa, roundi(x[0]), x[4] == biz(), takim(x[4]).ad])
	var sira := ["G", "D", "O", "F"]
	r.sort_custom(func(a, b): return sira.find(a[0]) < sira.find(b[0]) if a[0] != b[0] else a[4] > b[4])
	return r

# yılın teknik direktörü: güç sırasına göre beklenenin en çok üstüne çıkan kulüp (eşitlikte puan) — [kulüp, güç sırası, lig sırası] ya da []
func yilin_td() -> Array:
	if not var_mi(): return []
	var T := tablo()
	if T.is_empty() or int(T[0].O) == 0: return []
	var gs: Array = range(T.size())
	gs.sort_custom(func(a, b): return float(d.guc[a]) > float(d.guc[b]))
	var en: Array = []; var en_f := -999; var en_p := -1
	for k in T.size():
		var ti := int(T[k].i)
		var f: int = gs.find(ti) + 1 - (k + 1)
		if f > en_f or (f == en_f and int(T[k].P) > en_p): en_f = f; en_p = int(T[k].P); en = [ti, gs.find(ti) + 1, k + 1]
	return en

func yilin_td_metni() -> String:
	var y := yilin_td()
	if y.is_empty(): return ""
	var kim: String = "Sen · " + takim(y[0]).ad if y[0] == biz() else (td_adi(y[0]) + " · " if td_adi(y[0]) != "" else "") + takim(y[0]).ad
	return "%s  ·  güç sırası %d → ligde %d." % [kim, y[1], y[2]]

# kulübün teknik direktörü (CBM ile aynı: gerçek veriden isim bozmayla türetilmiş; veri yoksa boş)
func td_adi(i: int) -> String:
	var x = camia_veri().get(_ck(i))
	return str(x[4]) if x is Array and x.size() > 4 else ""

# ---------- tarihçe: kulübün sezon sezon karnesi (menajer oyunlarındaki kulüp geçmişi) ----------
# Biten her sezon d.tarih'e yazılır; "YENİ SEZON" tarihçeyi yeni sezona taşır, "Ligi bırak" / "Verilerimi sil" siler.
func _tarihe_yaz() -> void:
	if not d.has("tarih"): d.tarih = []
	for x in d.tarih:
		if int(x.s) == int(d.sezon): return       # aynı sezon iki kez yazılmaz
	var b: Dictionary = {}
	for r in tablo():
		if r.i == biz(): b = r
	d.tarih.append({"s": int(d.sezon), "sira": sira_biz(), "n": (d.takimlar as Array).size(), "P": b.P, "G": b.G, "B": b.B, "M": b.M,
		"A": b.A, "Y": b.Y, "sam": int(d.sampiyon), "kral": gol_krali_metni(), "hd": hedef_adi(), "hs": hedef_sira(),
		"yo": yilin_oyuncusu_metni(), "mo": mo_lideri_metni(), "td": not yilin_td().is_empty() and int(yilin_td()[0]) == biz(),
		"xg": xg_sezon(),   # 0.22.0
		"kp": [int(d.kamp.k), kamp_karne()] if d.has("kamp") else [],   # 0.24.0
		"mr": snappedf(mali_sonuc(), .01), "mdt": snappedf(md_toplam(), .01), "mds": snappedf(md_sinir(), .01), "mdi": md_toplam() < md_sinir(),   # 0.23.0: mali denetim
		"tb": tablo().map(func(r): return [int(r.i), int(r.G), int(r.B), int(r.M), int(r.A), int(r.Y), int(r.P)]),
		"ta": range((d.takimlar as Array).size()).map(func(i): return [str(takim(i).ad), str(takim(i).kisa)]), "bz": biz(), "lg": str(lig_veri().ad)})   # G40: küme değişse de arşiv doğru adları gösterir
	d.tarih[-1]["kume"] = ""

# arşivdeki bir sezonun kulüp adı (o sezonun üyeliğiyle); eski kayıtlarda bugünkü lig
func _ta(x: Dictionary, i: int, kisa := false) -> String:
	var A: Array = x.get("ta", [])
	if i >= 0 and i < A.size(): return str(A[i][1 if kisa else 0])
	return str(takim(i).kisa if kisa else takim(i).ad) if i >= 0 and i < (d.takimlar as Array).size() else ""
func _tbz(x: Dictionary) -> int: return int(x.get("bz", biz()))   # 0.21.0: arşiv için son puan durumu

func sonraki_sezon() -> void:
	if not var_mi(): return
	if bitti(): _tarihe_yaz(); _sz_sezon_sonu(); _gel_sezon_sonu(); _kadro_tamamla()   # 0.30.0: biten sözleşmeler; 0.31.0: gelişim, yaşlanma, jübile, kadro tamamlama
	var sz := {"sz": d.get("sz", {}), "szm": d.get("szm", {}), "szg": d.get("szg", []), "szy": d.get("szy", [])}   # sözleşmeler yeni sezona taşınır
	for k in ["gel", "geo", "gely", "gelss"]:   # 0.31.0: gelişim yeni sezona taşınır
		if d.has(k): sz[k] = d[k]
	var kar: Array = d.get("kar", []); var kbas := int(d.get("kbas", 1))   # G144: kariyer geçmişi
	var su: Dictionary = d.get("su", {}) if bitti() and str(d.get("su", {}).get("t", "")) == "sezon" else {}   # son uyarı yeni sezonun tamamını kapsar
	var kap: Array = d.get("kap", [])
	var sak: Dictionary = d.get("sak", {})
	var ant := antrenman()
	var ks := kasa()
	var alt: Array = d.get("alt", [])
	var tr: Array = d.get("tr", [])
	var tg: Array = d.get("tg", [])
	var tes := tesis(); var aka := akademi(); var kur: Array = d.get("kur", [])
	var kural_: Dictionary = d.get("kural", {}); var kural_oy: Dictionary = d.get("kural_oy", {})   # G59: genel kurul kararları kalıcı
	var km := _kume_isle(tr + tg) if bitti() else {}   # G40: 3 kulüp düşer, 3 kulüp çıkar (biz de olabiliriz)
	var th := toplam_hafta(); var s38 = d.get("sinir38")   # 38 kuralı: hafta sayacı ve sınır yeni sezona taşınır
	yeni_sezon(int(d.lig), int(d.takim), int(d.sezon) + 1, d.get("tarih", []))
	d.th0 = th
	if s38 != null: d.sinir38 = s38
	if not km.is_empty():
		d.uye = km.uye; d.kume = km.haber
		if km.has("hedef"): d.hedef = km.hedef
		mesaj = str(km.mesaj) + (_hb("  Yönetimin hedefi: %s.", "  Board's target: %s.") % (Dil.cevir(hedef_adi()) if Dil.en else hedef_adi()) if mesaj_hedef(km) else "")
		kaydet()
	d.kasa = ks; d.tes = tes; d.aka = aka; d.kur = kur; d.kural = kural_; d.kural_oy = kural_oy; kaydet()   # 0.20.0: tesis ve akademi kalıcı, kararlar arşivde   # 0.16.0: kasa yeni sezona taşınır
	for k in sz: d[k] = sz[k]
	if not kar.is_empty(): d.kar = kar
	if not su.is_empty(): d.su = su
	if kbas > 1: d.kbas = kbas
	var imz := 0.0
	for y in d.szy: imz += float(y[3]) if str(y[1]) == "oto" and y.size() > 3 else 0.0
	if imz > 0.0: d.kasa = snappedf(kasa() - imz, .001); _mal_ekle("si", imz)   # 0.30.0: yazın yardımcının uzattıklarının imza paraları
	_gel_bagla()   # 0.31.0
	_transfer_devret(tr, tg)    # 0.18.0: transfer edilenler kadroda kalır, satan kulüpler onlarsız; 0.19.0: satılanlar alıcıda
	if not serbestler().is_empty() or d.has("gel"): _transfer_guc(); kaydet()   # 0.30.0; 0.31.0: gelişim gücümüze: bedelsiz ayrılanlar kadroda yok, ön sözleşmeyle gidenler yeni kulübünde
	_altyapi_devret(alt)    # 0.17.0: gençler bir yaş büyür, yazın gelişir; yaşı geçen altyapıdan ayrılır; yeni gençler gelir
	_sakatlik_devret(sak)
	if ant != 0: d.ant = ant; kaydet()   # program yeni sezonda da sürer; zindelik hazırlık kampıyla ZIN_BASLA
	if kap.size() == 2: d.kap = kap; d.kapg = [[0, str(kap[0])]]; kaydet()   # kaptan yeni sezonda da bantta (ilk 11'de değilse kaptan() yenisini seçer)
	_md_ceza()   # 0.23.0: geçen sezon başabaş kuralı aşıldıysa para cezası (üst üste ikincisinde yaz transfer yasağı)

# ---------- küme düşme / çıkma (G40) ----------
const KUME_N := 3   # CBM ile aynı: 3 düşer, 3 çıkar
# öteki kümenin sezonu: aynı hızlı simülasyonla (Poisson, güç farkı, ev avantajı) çift devre; [[indis, puan, averaj, atılan], ...] sıralı
func _kume_sim(li: int, rng: RandomNumberGenerator) -> Array:
	var L: Array = veri.ligler[li].takimlar
	var lid := str(veri.ligler[li].id)
	var g: Array = L.map(func(t): return float(Taktik.kadro_kur(t, lid).get("guc", 40.0 + 9.0 * float(t.str))))
	var T: Array = []
	for i in L.size(): T.append([i, 0, 0, 0])
	for e in L.size():
		for dp in L.size():
			if e == dp: continue
			var le := 1.42 * exp(.016 * (g[e] - g[dp])); var ld := 1.12 * exp(.016 * (g[dp] - g[e]))
			var a := _poisson(le, rng); var b := _poisson(ld, rng)
			T[e][2] += a - b; T[dp][2] += b - a; T[e][3] += a; T[dp][3] += b
			if a > b: T[e][1] += 3
			elif a == b: T[e][1] += 1; T[dp][1] += 1
			else: T[dp][1] += 3
	T.sort_custom(func(x, y): return x[1] > y[1] if x[1] != y[1] else (x[2] > y[2] if x[2] != y[2] else x[3] > y[3]))
	return T

# sezon sonu: ligimizle eş kümesi arasında yer değiştirme. Döndürür {} (eş küme yoksa) ya da {uye, haber, mesaj, hedef?}.
# Kulüpler yerlerine (aynı sıraya) geçer; ligimizdeki öteki kulüplerin sırası değişmez. Transfer kayıtları kulüp kimliğiyle eşlenir.
func _kume_isle(tx: Array) -> Dictionary:
	var li := int(d.lig)
	var ei := es_lig(li)
	if ei < 0: return {}
	var ust := li if not veri.ligler[li].has("ust") else ei
	var alt := ei if ust == li else li
	var rng := RandomNumberGenerator.new(); rng.seed = hash("%s|%d|%d" % [str(veri.ligler[li].id), int(d.sezon), int(d.get("hafta", 0))])
	var g := guven()   # yönetimin güveni: sezonun sonundaki (küme değişmeden önce)
	var bizim: Array = tablo().map(func(r): return int(r.i))      # final sıralama (indis)
	var oteki: Array = _kume_sim(ei, rng).map(func(r): return int(r[0]))
	var U: Array = veri.ligler[ust].takimlar; var A: Array = veri.ligler[alt].takimlar
	var n := mini(KUME_N, mini(U.size(), A.size()) / 4)
	var dus: Array = (bizim if ust == li else oteki).slice(-n)          # üst kümenin son n'i
	var cik: Array = (bizim if alt == li else oteki).slice(0, n)        # alt kümenin ilk n'i
	var biz_t: Dictionary = takim(biz())
	for x in tx:   # transferdeki kulüpler kimlikle tutulur, adları saklanır (küme değiştirip ligimizden çıkabilirler)
		var k := int(x.get("k", -1))
		if not x.has("kid") and k >= 0 and k < (d.takimlar as Array).size(): x.kid = str(takim(k).id)
		if k >= 0 and k < (d.takimlar as Array).size(): x.ka = str(takim(k).ad); x.kk = str(takim(k).kisa)
	var dad: Array = dus.map(func(i): return str(U[i].ad)); var cad: Array = cik.map(func(i): return str(A[i].ad))
	var sam_alt := str(A[(bizim if alt == li else oteki)[0]].ad)
	var U2 := U.duplicate(); var A2 := A.duplicate()
	for j in n:
		U2[dus[j]] = A[cik[j]]; A2[cik[j]] = U[dus[j]]
	veri.ligler[ust].takimlar = U2; veri.ligler[alt].takimlar = A2
	var yer := ""   # "c" çıktık, "d" düştük
	for l in [ust, alt]:
		var ix: int = (veri.ligler[l].takimlar as Array).find(biz_t)
		if ix >= 0:
			if l != li: yer = "c" if l == ust else "d"
			d.lig = l; d.takim = ix
	var YL: Array = veri.ligler[int(d.lig)].takimlar
	for x in tx:
		x.k = -1
		for i in YL.size():
			if str(YL[i].id) == str(x.get("kid", "")): x.k = i
	var un := str(veri.ligler[ust].ad); var an := str(veri.ligler[alt].ad)
	var haber := _hb("Küme düşenler (%s): %s · Çıkanlar (%s): %s · 2. küme şampiyonu: %s", "Relegated (%s): %s · Promoted (%s): %s · Second-tier champions: %s") % [an, ", ".join(dad), un, ", ".join(cad), sam_alt]
	var r := {"uye": {str(veri.ligler[ust].id): (veri.ligler[ust].takimlar as Array).map(func(t): return str(t.id)),
		str(veri.ligler[alt].id): (veri.ligler[alt].takimlar as Array).map(func(t): return str(t.id))}, "haber": haber, "mesaj": haber}
	if yer == "c":
		r.mesaj = _hb("Bayram var: %s üst lige çıktı! Yeni sezonda %s.", "Promoted! %s go up: next season in the %s.") % [str(biz_t.ad), un]
	elif yer == "d":
		r.mesaj = (_hb("%s küme düştü; yeni sezonda %s. Yönetim sana güveniyor (%s): hedef hemen geri çıkmak.", "%s are relegated to the %s. The board still backs you (%s): the target is an immediate return.") if g >= 40 else
			_hb("%s küme düştü; yeni sezonda %s. Yönetim huzursuz (%s) ama görevine devam etmeni istedi: bu sezon tek hedef geri çıkmak.", "%s are relegated to the %s. The board is uneasy (%s) but keeps you on: promotion this season is the only target.")) % [str(biz_t.ad), an, yuzde(g)]
		r.hedef = {"k": 1, "s": n}
	if yer != "" and not d.get("tarih", []).is_empty():
		d.tarih[-1]["kume"] = (_hb("Çıktık → %s", "Promoted → %s") % un) if yer == "c" else (_hb("Düştük → %s", "Relegated → %s") % an)
	return r

func mesaj_hedef(km: Dictionary) -> bool: return str(km.mesaj) != str(km.haber) and not km.has("hedef")


# ---------- futbolun düzeni (G59; Champion Battle Manager 4.14.0'ın karşılığı) ----------
# Hakem ataması (her maça bir hakem: sertlik → kart sayısı), VAR tartışması (yakın maçta tartışmalı pozisyon; şikâyet hakkı),
# kırmızı kart cezasına itiraz (tahkim), devre arasında federasyon genel kurulu (gündem, kulübün oyu, kabul edilen kural sonraki
# haftalardan itibaren işler ve sezonlar boyu sürer), manşetler ve köşe yazarı. Hakemler ve yazarlar kurmacadır: tartışma gerçek
# bir kişiye bağlanmasın (HUKUK). Kurum adı yok (Hakem Kurulu, Disiplin Kurulu, Tahkim genel adlarıyla).
const GUNDEM := [
	["yayin", "Yayın gelirinin kulüpler arasında daha eşit dağıtılması", "More equal sharing of broadcast income"],
	["var", "VAR'ın bütün tartışmalı pozisyonlara genişletilmesi", "Extending VAR to every contentious decision"],
	["kirmizi", "Doğrudan kırmızı kartta cezanın 2 maçtan 3 maça çıkması", "Raising the ban for a straight red from 2 to 3 games"],
	["yabanci_hakem", "Derbilerde yabancı hakem görevlendirilmesi", "Foreign referees for derbies"]]
const YAZARLAR := ["Kalem Usta", "Tribün Kâtibi", "Saha Kenarı", "Eski Kaptan"]   # köşe takma adları (kurmaca)
func kural(k: String) -> bool: return bool(d.get("kural", {}).get(k, false)) if var_mi() else false

var _hakem_on := {}
func hakemler() -> Array:   # ligin hakem kadrosu: [ad, sertlik (kart çarpanı), hata payı] — kurmaca, ligin isim havuzundan türetilir
	var lid := str(lig_veri().id)
	if _hakem_on.has(lid): return _hakem_on[lid]
	_hakem_on[lid] = _hakem_kur(lid)
	return _hakem_on[lid]
func _hakem_kur(lid: String) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = hash("hakem-" + lid)
	var S: Array = []
	for t in lig_veri().takimlar:
		for h in Taktik.V.havuz.get(_hk(t, lid), []):
			var p := str(h[1]).split(". ", true, 1)
			if p.size() == 2 and p[1].length() >= 4 and not " " in p[1]: S.append(p[1])
	if lid in ["tr", "tr2"] or S.is_empty():   # Türkiye: yaygın soyadları (karışık yabancı oyuncu adları hakeme yakışmıyor)
		S = ["Yalçın", "Kocabaş", "Eren", "Tuncer", "Akgün", "Özkan", "Ateş", "Bozkurt", "Güler", "Erdem", "Taşkın", "Uysal", "Kılıç", "Oral", "Çakır", "Sezer", "Polat", "Bulut", "Karaca", "Tekin"]
		var r0: Array = []
		for i in 14: r0.append(["%s. %s" % ["ABCDEFGHKLMNOSTUYZ"[rng.randi() % 18], S[(i * 7) % S.size()]], snappedf(rng.randf_range(.75, 1.35), .01), snappedf(rng.randf_range(.04, .16), .01)])
		return r0
	var r: Array = []
	var kul := {}
	while r.size() < 14:
		var a: String = S[rng.randi() % S.size()]; var b: String = S[rng.randi() % S.size()]
		var sn := (a.left(maxi(2, a.length() / 2)) + b.right(maxi(2, b.length() / 2))).to_lower().capitalize()
		if kul.has(sn) and r.size() < S.size(): continue
		kul[sn] = true
		r.append(["%s. %s" % ["ABCDEFGHKLMNOSTUYZ"[rng.randi() % 18], sn], snappedf(rng.randf_range(.75, 1.35), .01), snappedf(rng.randf_range(.04, .16), .01)])
	return r
func hakem(w: int) -> Array:   # w. haftanın (0'dan) bizim maçımızın hakemi; derbide (kural varsa) yabancı hakem
	if not var_mi() or w < 0 or w >= hafta_sayisi(): return []
	var H := hakemler()
	var mc: Array = []
	for m in d.fikstur[w]:
		if int(m[0]) == biz() or int(m[1]) == biz(): mc = m
	if not mc.is_empty() and kural("yabanci_hakem") and derbi_mi(int(mc[0]), int(mc[1])):
		return [_hb("Yabancı hakem", "Foreign referee"), 1.0, .03]
	var x: Array = H[posmod(hash("%d|%d|%d" % [int(d.sezon), w, biz()]), H.size())]
	return x
func hakem_metni(w: int) -> String:
	var h := hakem(w)
	if h.is_empty(): return ""
	var sert := float(h[1])
	return "%s · %s" % [str(h[0]), _hb("kartı bol", "card-happy") if sert >= 1.15 else (_hb("sakin", "lenient") if sert <= .9 else _hb("dengeli", "balanced"))]

# kullanıcının maçından sonra: tartışmalı pozisyon (VAR), manşet ve köşe yazısı — d.fd: [[hafta (1'den), metin, biz], ...]
func _duzen_isle(rng: RandomNumberGenerator) -> void:
	var w := int(d.hafta)
	if not d.has("fd"): d.fd = []
	var mc := sonraki_mac()
	if mc.is_empty() or int(mc[2]) < 0: return
	var ev := int(mc[0]) == biz()
	var a := int(mc[2]) if ev else int(mc[3]); var y := int(mc[3]) if ev else int(mc[2])
	var h := hakem(w)
	var p := float(h[2]) * 2.2 * (.45 if kural("var") else 1.0) * (1.4 if absi(a - y) <= 1 else .5)
	if rng.randf() < p:
		var aleyh := rng.randf() < .55 if a <= y else rng.randf() < .35
		var hata := rng.randf() < (.55 if aleyh else .45)
		var rk := takim(int(mc[1]) if ev else int(mc[0]))
		d.fd.append([w + 1, "var", [str(rk.ad), rng.randi() % 3, str(h[0]), aleyh]])
		d.var_son = {"w": w + 1, "aleyh": aleyh, "hata": hata, "sikayet": false, "fark": absi(a - y)}
	# medya: manşet ve köşe yazısı (haftada bir)
	var S := _son_sonuclar(3)
	var o: String = MEDYA[w % MEDYA.size()]
	var ad := str(takim(biz()).ad)
	var mk_ := -1
	if d.has("var_son") and int(d.var_son.w) == w + 1 and bool(d.var_son.aleyh): mk_ = 0
	elif S.size() == 3 and S.all(func(x): return int(x[0]) > int(x[1])): mk_ = 1
	elif S.size() == 3 and S.all(func(x): return int(x[0]) < int(x[1])): mk_ = 2
	if mk_ >= 0: d.fd.append([w + 1, "man", [o, ad, mk_]])
	if w % 4 == 3:   # dört haftada bir köşe yazısı: baskı ve gidişat
		var yz: String = YAZARLAR[(w / 4) % YAZARLAR.size()]
		var bs := medya_baskisi()
		d.fd.append([w + 1, "kose", [yz, ad, 0 if bs >= 65 else (1 if bs <= 35 else 2)]])

func medya_baskisi() -> int:   # 5–95: güven, taraftar, son sonuçlar ve aleyhte VAR tartışmalarından
	if not var_mi(): return 0
	var b := 100.0 - (guven() + taraftar()) / 2.0
	for x in _son_sonuclar(3):
		if int(x[0]) < int(x[1]): b += 4.0 * (2.0 if x[2] else 1.0)
	return clampi(roundi(b), 5, 95)

func var_sikayet_acik() -> bool:   # son maçtaki aleyhte VAR pozisyonu için şikâyet (bir kez, bir hafta içinde)
	return var_mi() and d.has("var_son") and bool(d.var_son.aleyh) and not bool(d.var_son.sikayet) and int(d.var_son.w) == int(d.hafta)
func var_sikayet() -> void:
	if not var_sikayet_acik(): return
	d.var_son.sikayet = true
	d.sik_etki = int(d.get("sik_etki", 0)) + (4 if bool(d.var_son.hata) else -3)
	d.fd.append([int(d.hafta), "sik", [bool(d.var_son.hata)]]); mesaj = _fd_metni(d.fd[-1])
	kaydet()

# kırmızı kart cezasına itiraz: doğrudan kırmızıdan gelen ve henüz itiraz edilmemiş ceza (bir kez); tutarsa 1 maç düşer
func itiraz_adaylari() -> Array:
	if not var_mi(): return []
	var r: Array = []
	for g in d.get("kartg", []):
		if int(g[0]) == int(d.hafta) and str(g[2]) == "K" and ceza_kalan(str(g[1])) > 0 and not (d.get("itiraz", []) as Array).has(str(g[1]) + "|" + str(d.sezon) + "|" + str(g[0])): r.append(str(g[1]))
	return r
func itiraz_et() -> void:
	var A := itiraz_adaylari()
	if A.is_empty(): return
	var ad: String = A[0]
	if not d.has("itiraz"): d.itiraz = []
	d.itiraz.append(ad + "|" + str(d.sezon) + "|" + str(d.hafta))
	var sans := .35 + (.2 if d.has("var_son") and int(d.var_son.w) == int(d.hafta) and bool(d.var_son.hata) else 0.0)
	var rng := RandomNumberGenerator.new(); rng.seed = hash(ad + str(d.sezon) + str(d.hafta))
	var kabul := rng.randf() < sans
	if kabul:
		d.ceza[ad] = int(d.ceza[ad]) - 1
		if int(d.ceza[ad]) <= 0: d.ceza.erase(ad)
	d.fd.append([int(d.hafta), "itiraz", [ad, kabul, ceza_kalan(ad)]]); mesaj = _fd_metni(d.fd[-1])
	kaydet()

# federasyon genel kurulu: devre arasında bir gündem; kulüpler çıkarına göre oy verir (güç sırası, büyük/küçük), bizim oyumuz da sayılır
func genel_kurul_acik() -> bool: return var_mi() and int(d.hafta) == hafta_sayisi() / 2 and not d.has("gk_karar_" + str(d.sezon)) and _gundem_i() >= 0
func _gundem_i() -> int:   # henüz karara bağlanmamış gündemlerden sırası gelen
	var K: Dictionary = d.get("kural_oy", {})
	for j in GUNDEM.size():
		var i := posmod(int(d.sezon) - 1 + j, GUNDEM.size())
		if not K.has(GUNDEM[i][0]): return i
	return -1
func gundem_metni() -> String:
	var i := _gundem_i()
	return "" if i < 0 else str(GUNDEM[i][2 if Dil.en else 1])
func _kulup_oyu(i: int, gi: int) -> bool:   # öteki kulübün oyu: çıkarına göre, biraz da rastgele
	var n: int = (d.takimlar as Array).size()
	var r := 1
	for j in n:
		if j != i and float(d.guc[j]) > float(d.guc[i]): r += 1
	var buyuk := r <= maxi(3, n / 4)
	var rng := RandomNumberGenerator.new(); rng.seed = hash("%d|%d|%d" % [int(d.sezon), gi, i])
	var p := .5
	match str(GUNDEM[gi][0]):
		"yayin": p = .2 if buyuk else (.8 if r > n / 2 else .55)
		"var": p = .75 if buyuk else .5
		"kirmizi": p = .45
		"yabanci_hakem": p = .8 if buyuk else .4
	return rng.randf() < p
func genel_kurul_oy(evet: bool) -> void:
	if not genel_kurul_acik(): return
	var gi := _gundem_i()
	var e := 1 if evet else 0; var h := 0 if evet else 1
	for i in (d.takimlar as Array).size():
		if i == biz(): continue
		if _kulup_oyu(i, gi): e += 1
		else: h += 1
	var kabul := e > h
	if not d.has("kural"): d.kural = {}
	if not d.has("kural_oy"): d.kural_oy = {}
	d.kural_oy[GUNDEM[gi][0]] = [int(d.sezon), e, h, evet]
	if kabul: d.kural[GUNDEM[gi][0]] = true
	d["gk_karar_" + str(d.sezon)] = true
	d.fd.append([int(d.hafta), "gk", [gi, e, h, kabul, evet]]); mesaj = _fd_metni(d.fd[-1])
	kaydet()
func gundem_metni_i(gi: int) -> String: return str(GUNDEM[gi][2 if Dil.en else 1])
func duzen_haberleri(w: int) -> Array: return (d.get("fd", []) as Array).filter(func(x): return int(x[0]) == w).map(func(x): return _fd_metni(x))
func _fd_metni(x: Array) -> String:   # düzen kaydı → o anki dilde metin
	var p: Array = x[2] if x.size() > 2 and x[2] is Array else []
	match str(x[1]):
		"var":
			var poz: String = [_hb("penaltı beklenen pozisyon", "a penalty shout"), _hb("ofsayt kararı", "an offside call"), _hb("kırmızı kart beklenen faul", "a foul that looked like a red")][int(p[1])]
			return (_hb("VAR tartışması: %s maçında %s aleyhimize sonuçlandı (hakem %s).", "VAR row: against %s, %s went against us (referee %s).") if bool(p[3]) else _hb("VAR tartışması: %s maçında %s lehimize sonuçlandı (hakem %s); rakip tepkili.", "VAR row: against %s, %s went our way (referee %s); they are furious.")) % [Dil.cevir(str(p[0])) if Dil.en else str(p[0]), poz, str(p[2])]
		"man":
			var m: String = [_hb("%s: \"%s VAR'a takıldı!\"", "%s: \"%s undone by VAR!\""), _hb("%s: \"%s durdurulamıyor\"", "%s: \"%s unstoppable\""), _hb("%s: \"Kötü gidiş: %s ne yapacak?\"", "%s: \"Crisis talk at %s\"")][int(p[2])]
			return _hb("Manşet · ", "Headline · ") + m % [str(p[0]), str(p[1])]
		"kose":
			var k: String = [_hb("%s yazdı: \"%s cephesinde sabır taşıyor; teknik direktör bu haftayı iyi geçirmeli.\"", "%s writes: \"Patience is running out at %s; the manager needs a good week.\""), _hb("%s yazdı: \"%s doğru yolda; şimdi sıra istikrarda.\"", "%s writes: \"%s are on the right track; now for consistency.\""), _hb("%s yazdı: \"%s ne iyi ne kötü; kararı önümüzdeki haftalar verecek.\"", "%s writes: \"%s are neither here nor there; the coming weeks will decide.\"")][int(p[2])]
			return k % [str(p[0]), str(p[1])]
		"sik":
			return _hb("Hakem Kurulu şikâyetimizi haklı buldu: pozisyonda hata yapıldı, hakem bir hafta dinlendirilecek. Taraftar memnun.", "The referees' committee upheld our complaint: the call was wrong and the referee is stood down for a week. The fans are pleased.") if bool(p[0]) else _hb("Hakem Kurulu şikâyetimizi reddetti: karar doğruydu. Yönetim bu çıkıştan rahatsız.", "The referees' committee rejected our complaint: the call was correct. The board is not impressed.")
		"itiraz":
			return (_hb("Tahkim itirazımızı kabul etti: %s için ceza 1 maç indirildi (kalan %d).", "The appeal board upheld our appeal: %s's ban cut by one game (%d left).") if bool(p[1]) else _hb("Tahkim itirazımızı reddetti: %s için ceza aynen sürüyor (%d maç).", "The appeal board rejected our appeal: %s's ban stands (%d games).")) % [str(p[0]), int(p[2])]
		"gk":
			var gi := int(p[0])
			return _hb("Genel kurul: \"%s\" %d-%d ile %s (oyumuz: %s).", "General assembly: \"%s\" %s %d-%d (our vote: %s).") % ([gundem_metni_i(gi), int(p[1]), int(p[2]), "kabul edildi" if bool(p[3]) else "reddedildi", "evet" if bool(p[4]) else "hayır"] if not Dil.en else [gundem_metni_i(gi), "passed" if bool(p[3]) else "rejected", int(p[1]), int(p[2]), "yes" if bool(p[4]) else "no"])
	return str(x[1])
func kurallar_metni() -> String:   # yürürlükteki kurallar
	var r: Array = []
	for g in GUNDEM:
		if kural(str(g[0])): r.append(str(g[2 if Dil.en else 1]))
	return "; ".join(r) if not r.is_empty() else _hb("değişiklik yok", "no changes")

# ---------- camia (Champion Battle Manager ile aynı başkan; derbi ülkeye göre) ----------
# veri/camia.json: "lig-kulüp" → [başkan, tarz, büyük kulüp mü (0/1), şehir]. Türkiye'de derbi yalnız dört büyük arasında;
# başka ülkelerde aynı şehrin kulüpleri ya da en büyükler arası. Taraftar nabzı son maçlardan, başkanın sözü maçtan sonra.
var _camia: Dictionary = {}
const TARZ := {"sabirsiz": "Sabırsız", "mali": "Mali disiplinci", "populist": "Popülist", "altyapici": "Altyapıcı", "vizyoner": "Vizyoner"}
const MEDYA := ["Manşet Spor", "Gol Gazetesi", "Saha Kenarı TV", "Tribün Sesi"]
func camia_veri() -> Dictionary:
	if _camia.is_empty():
		var f := FileAccess.get_file_as_string("res://veri/camia.json")
		var j = JsonOku.metin(f) if f != "" else null
		_camia = j if j is Dictionary else {"_": 1}
	return _camia
func _ck(i: int) -> String: return "%s-%s" % [str(takim(i).get("hl", lig_veri().get("id", ""))), str(takim(i).get("id", ""))]
func baskan() -> Array:   # [ad, tarz adı]; veri yoksa boş
	var x = camia_veri().get(_ck(biz()))
	if x == null: return ["", ""]
	return [str(x[0]), TARZ.get(str(x[1]), "")]
func derbi_mi(a: int, b: int) -> bool:
	if a == b: return false
	var C := camia_veri(); var x = C.get(_ck(a)); var y = C.get(_ck(b))
	if x == null or y == null: return false
	if str(lig_veri().get("id", "")) == "tr": return int(x[2]) == 1 and int(y[2]) == 1
	return (str(x[3]) != "" and str(x[3]) == str(y[3])) or (int(x[2]) == 1 and int(y[2]) == 1)
func _son_sonuclar(n: int) -> Array:   # [[atılan, yenilen, derbi, hafta], ...] eskiden yeniye
	var r: Array = []
	for w in mini(int(d.hafta), hafta_sayisi()):
		for mc in d.fikstur[w]:
			var ev := int(mc[0]) == biz()
			if (not ev and int(mc[1]) != biz()) or int(mc[2]) < 0: continue
			r.append([int(mc[2]) if ev else int(mc[3]), int(mc[3]) if ev else int(mc[2]), derbi_mi(int(mc[0]), int(mc[1])), w])
	return r.slice(maxi(0, r.size() - n))
func taraftar() -> int:   # taraftar nabzı (5–99)
	if not var_mi(): return 0
	var t := 55.0
	for x in _son_sonuclar(6):
		var f: int = clampi(int(x[0]) - int(x[1]), -3, 3)
		t += f * 4.0 * (2.0 if x[2] else 1.0)
		t += basin_etki(int(x[3]), int(x[0]), int(x[1]))[2]   # 0.15.0: basın toplantısı
	if int(d.hafta) * 2 >= hafta_sayisi(): t += (hedef_sira() - sira_biz()) * 1.5
	t += int(d.get("sik_etki", 0)) if int(d.get("sik_etki", 0)) > 0 else 0   # G59: haklı çıkan VAR şikâyeti
	t += soylenti_taraftar()   # G31
	return clampi(roundi(t), 5, 99)
func _camia_ses() -> void:   # kullanıcının maçından sonra başkanın sözü
	var S := _son_sonuclar(3); if S.is_empty(): return
	var son: Array = S[S.size() - 1]; var ad: String = baskan()[0]
	if ad == "": return
	var a := int(son[0]); var y := int(son[1]); var soz := ""
	if son[2] and a > y: soz = "%s soyunma odasına indi: \"Bu derbi bizim!\"" % ad
	elif son[2] and a < y: soz = "%s derbiden sonra sessiz kaldı; yönetimden sızan bilgiye göre çok öfkeli." % ad
	elif S.size() == 3 and S.all(func(x): return int(x[0]) < int(x[1])):
		soz = ("%s: \"Herkes görevini sorgulamalı. Bu sonuçlar kabul edilemez.\"" % ad) if guven() < 45 or baskan()[1] == "Sabırsız" else ("%s: \"Hocamıza güvenimiz tam, bu kötü gidişi birlikte aşacağız.\"" % ad)
	elif S.size() == 3 and S.all(func(x): return int(x[0]) > int(x[1])): soz = "%s: \"Takımımızla gurur duyuyoruz.\"" % ad
	if soz != "": d.camia_soz = soz; d.camia_hafta = int(d.hafta)
func camia_sozu() -> String:   # son 3 hafta içindeki söz
	if not var_mi() or not d.has("camia_soz") or int(d.hafta) - int(d.get("camia_hafta", 0)) > 3: return ""
	return str(d.camia_soz)
func manset() -> String:   # haftanın manşeti
	if not var_mi() or int(d.hafta) == 0: return ""
	var ad: String = takim(biz()).ad; var g := guven(); var o: String = MEDYA[int(d.hafta) % MEDYA.size()]
	if g >= 70: return "%s: \"%s uçuyor!\"" % [o, ad]
	if g >= 45: return "%s: \"%s istikrar arıyor\"" % [o, ad]
	return "%s: \"%s için zor günler\"" % [o, ad]

# ---------- takım morali (0.10.19; FM'deki soyunma odası havası) ----------
# Kayıt gerekmez: kullanıcının son 5 maçından (yeni maç daha ağır, derbi 1,5 kat) ve güce göre beklenen sonucun aşılmasından hesaplanır.
# Simüle maçlarda gücü −6…+5 oynatır (sim_mac); sıradaki maçın olasılıkları da moralle verilir. Yönetim güveni morale bakmaz.
const MORAL_ADI := ["Çok yüksek", "İyi", "Normal", "Düşük", "Çok düşük"]
func moral(kadar := -1) -> int:   # 5–99; kadar: o haftaya kadar oynanan maçlarla (haberler için)
	if not var_mi(): return 0
	var son := mini(int(d.hafta) if kadar < 0 else kadar, hafta_sayisi())
	var S: Array = []
	for w in son:
		for mc in d.fikstur[w]:
			var ev := int(mc[0]) == biz()
			if (not ev and int(mc[1]) != biz()) or int(mc[2]) < 0: continue
			var a := int(mc[2]) if ev else int(mc[3]); var y := int(mc[3]) if ev else int(mc[2])
			S.append([a, y, derbi_mi(int(mc[0]), int(mc[1])), beklenen_puan(int(mc[0]), int(mc[1]), ev), basin_etki(w, a, y)[0]])
	S = S.slice(maxi(0, S.size() - 5))
	var m := 60.0
	for k in S.size():
		var x: Array = S[k]
		var agr := (.6 + .1 * (5 - S.size() + k)) * (1.5 if x[2] else 1.0)
		var p := 3 if int(x[0]) > int(x[1]) else (1 if int(x[0]) == int(x[1]) else 0)
		m += agr * ((7.0 if p == 3 else (0.0 if p == 1 else -7.0)) + 3.0 * (p - float(x[3])) + clampi(int(x[0]) - int(x[1]), -3, 3)) + float(x[4])   # 0.15.0: basın toplantısı
	if kadar < 0 and acik_talep() != "": m -= 4.0   # G27: açık transfer talebi
	return clampi(roundi(m), 5, 99)
static func moral_seviye(m: int) -> int:
	if m >= 80: return 0
	if m >= 65: return 1
	if m >= 45: return 2
	if m >= 30: return 3
	return 4
static func moral_adi(m: int) -> String: return MORAL_ADI[moral_seviye(m)]
static func moral_etki(m: int) -> float: return (m - 60) * .12   # güce eklenen
func _guc_m(i: int) -> float: return float(d.guc[i]) + (moral_etki(moral()) + ceza_etki() + antrenman_etki() + prim_etki() + altyapi_etki() + kamp_etki() + uyum_etki() if i == biz() else 0.0)

# ---------- yönetim beklentisi (FM'deki yönetim kurulu hedefi ve güveni) ----------
# Sezon başında kulübün güç sırasına göre hedef konur; güven, oynanan maçlarda alınan puanın
# güce göre beklenen puandan farkıyla oynar. Sezon sonunda hedef tuttu mu yazılır (tarihçede de).
const HEDEFLER := [["Şampiyonluk", "ligi kazanmak"], ["İlk üç", "ilk üçte bitirmek"], ["İlk altı", "ilk altıda bitirmek"],
	["Orta sıra", "ilk yarının hemen altında ya da üstünde bitirmek"], ["Ligde kalmak", "son üçe düşmemek"]]

func _guc_sirasi() -> int:
	var g: float = d.guc[biz()]
	var r := 1
	for i in (d.guc as Array).size():
		if i != biz() and float(d.guc[i]) > g: r += 1
	return r

func _hedef_kur() -> Dictionary:
	var n: int = (d.takimlar as Array).size()
	var r := _guc_sirasi()
	var k := 0; var s := 1
	if r == 1: k = 0; s = 1
	elif r <= 3: k = 1; s = 3
	elif r <= 6: k = 2; s = 6
	elif r <= n - 5: k = 3; s = ceili(n * .6)
	else: k = 4; s = n - 3
	return {"k": k, "s": clampi(s, 1, n)}

func hedef_adi() -> String:
	if not var_mi(): return ""
	if int(d.hedef.k) == 1 and alt_mi() and es_lig(int(d.lig)) >= 0: return "Üst lige çıkmak"
	return HEDEFLER[int(d.hedef.k)][0]
func hedef_sira() -> int: return int(d.hedef.s) if var_mi() else 0
func hedef_aciklama() -> String: return HEDEFLER[int(d.hedef.k)][1] if var_mi() else ""

static func hedef_sonuc(sira: int, hs: int) -> String:
	if hs <= 0: return ""
	if sira > hs: return "Hedefin altında"
	if hs > 1 and sira <= maxi(1, hs - 3): return "Beklentinin üstü"
	return "Hedef tuttu"

# güce göre beklenen puan (sim_mac'in Poisson modeliyle: 3 × galibiyet + beraberlik olasılığı)
func beklenen_puan(e: int, dp: int, ev_biz: bool, moralli := false) -> float:
	var ol := olasiliklar(e, dp, moralli)
	return 3.0 * (ol[0] if ev_biz else ol[2]) + ol[1]

static func _fakt(k: int) -> float:
	var f := 1.0
	for i in range(2, k + 1): f *= i
	return f

# yönetim güveni (5–99): 60'tan başlar, beklenenden fazla alınan her puan +3, eksik her puan −3;
# sezonun ikinci yarısında hedefin gerisindeysen sıra farkı başına −2, önündeysen +1
func guven() -> int:
	if not var_mi(): return 0
	var fark := 0.0; var bas_g := 0.0
	for w in mini(int(d.hafta), hafta_sayisi()):
		for mc in d.fikstur[w]:
			var ev := int(mc[0]) == biz()
			if not ev and int(mc[1]) != biz(): continue
			if int(mc[2]) < 0: continue
			var a := int(mc[2]) if ev else int(mc[3]); var y := int(mc[3]) if ev else int(mc[2])
			var p := 3 if a > y else (1 if a == y else 0)
			fark += p - beklenen_puan(int(mc[0]), int(mc[1]), ev)
			bas_g += basin_etki(w, a, y)[1]
	var g := 60.0 + 3.0 * fark + bas_g + mini(0, int(d.get("sik_etki", 0))) + maliye_guven() + altyapi_guven() + satis_guven() + kurul_guven() + md_guven()   # 0.23.0: mali denetim cezası; 0.15.0: basın toplantısında söylenenler; 0.16.0: kasa
	if int(d.hafta) * 2 >= hafta_sayisi():
		var sf := hedef_sira() - sira_biz()
		g += sf * (1.0 if sf > 0 else 2.0)
	return clampi(roundi(g), 5, 99)

# ---------- G144: menajerin iş hayatı (CBM core/is.js'in KM karşılığı; 17 Ara 2026) ----------
# Yönetimin güveni dibe vurunca önce son uyarı gelir; düzelmezse görev biter. Sezon sonunda hedefin altında kalıp güveni
# de yitirmişsen yine; ama önceden son uyarı almamış menajer hiçbir yoldan kovulmaz (CBM 4.37 sonUyari.js), uyarı yeni sezona taşınır. Görevden alınan ya da istifa eden menajere itibarına göre iş teklifleri gelir; birini kabul edince
# yeni kulübünde bir sonraki sezonun hazırlık kampında başlarsın. Çok başarılı bir sezondan sonra daha büyük bir kulüp
# kapıyı çalar (YENİ SEZON derse teklif düşer). Kariyer geçmişi (d.kar) ve arşiv (d.tarih) kulüp değişince de sürer.
const IS_UYARI := 22      # güven bunun altına inince, hedefin de gerisindeysek yönetim son uyarıyı verir (6. haftadan sonra)
const IS_KOV := 14        # uyarının süresi dolduktan sonra güven hâlâ bunun altında ve hedefin gerisindeysek görev biter
const IS_SURE := 6        # sezon ortasındaki uyarının verdiği en az süre (hafta); CBM'de de 6 lig maçı
const IS_SEZON_KOV := 30  # sezon sonunda hedefin altında kalıp güven bunun da altındaysa görev biter
const IS_BUYUK := 82      # sezon sonunda hedef tuttu ve güven bunun üstündeyse daha büyük bir kulüp teklif yapar
var is_sec := 0
var _istifa_onay := 0.0
# rastgele sonuçlarla sezon simüle eden eski denemeler (godot -s) görevden alınmayla akış değiştirmesin; is_hayati_dene açar
var is_hayati_acik := not OS.get_cmdline_args().has("-s")

func issiz() -> bool: return var_mi() and d.has("issiz")
func is_teklifler() -> Array:
	if not var_mi(): return []
	return d.issiz.get("t", []) if issiz() else d.get("ist", [])
func _is_kulup(t: Array) -> Array:   # [lig indeksi, kulüp indeksi] (bugünkü üyelikle), yoksa []
	var li := _lig_i(str(t[0]))
	if li < 0: return []
	var L: Array = veri.ligler[li].takimlar
	for i in L.size():
		if str(L[i].get("id", "")) == str(t[1]): return [li, i]
	return []

func _is_basari() -> float:   # biten sezonlarda hedefi tutturma oranı (0–1); sezon yoksa 0,5
	var T: Array = d.get("tarih", [])
	var n := 0; var t := 0
	for x in T:
		if int(x.get("hs", 0)) <= 0: continue
		n += 1
		if int(x.sira) <= int(x.hs): t += 1
	return 0.5 if n == 0 else float(t) / n

# itibara göre teklif eden kulüpler: [[lig id, kulüp id], ...] — yon: -1 görevden alındı, 0 istifa, 1 büyük kulüp
func _is_teklif_uret(yon: int, adet: int) -> Array:
	var s0 := int(takim(biz()).str)
	var bas := _is_basari()
	var hedef := s0 + yon + (1 if bas >= .6 and (d.get("tarih", []) as Array).size() >= 2 else 0) - (1 if yon < 0 and guven() < 10 else 0)
	var ulke := str(lig_veri().get("ulke", ""))
	var aday: Array = []
	for li in veri.ligler.size():
		var lg: Dictionary = veri.ligler[li]
		if str(lg.id) == "mt": continue
		for t in lg.takimlar:
			if li == int(d.lig) and str(t.get("id", "")) == str(takim(biz()).get("id", "")): continue
			var st := int(t.str)
			if yon > 0 and st <= s0: continue
			if yon < 0 and st > s0: continue   # kovulana daha güçlü kulüp gelmez
			var puan := absf(st - hedef) * 2.0 + (0.0 if str(lg.get("ulke", "")) == ulke else 1.2)
			puan += float(posmod(hash(str(t.get("id", "")) + str(d.sezon) + str(d.hafta)), 100)) / 60.0   # her seferinde aynı üç kulüp gelmesin
			aday.append([puan, str(lg.id), str(t.get("id", ""))])
	aday.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var r: Array = []; var ligler := {}
	for a in aday:
		if r.size() >= adet: break
		if ligler.has(a[1]) and aday.size() > adet * 4: continue   # mümkünse her teklif ayrı ligden
		ligler[a[1]] = 1; r.append([a[1], a[2]])
	if r.is_empty() and yon < 0: return _is_teklif_uret(0, adet)   # en zayıf kulüpten kovulan işsiz kalmaz (ChatGPT incelemesi, KM #37)
	return r

func _kar_yaz(neden: String) -> void:   # kariyer geçmişi: [kulüp, lig, ilk sezon, son sezon, neden, hafta]
	if not d.has("kar"): d.kar = []
	(d.kar as Array).append([str(takim(biz()).ad), str(lig_veri().ad), int(d.get("kbas", 1)), int(d.sezon), neden, int(d.hafta)])

# Son uyarı: d.su = {t: "ara" | "sezon", h: geldiği hafta, sr: o günkü sıra, hs: o günkü hedef, g: güven, o: okundu}. "sezon" uyarısı
# kötü biten sezondan sonra gelir, yeni sezonun tamamını kapsar. 1.8 ve öncesinin kaydında yalnız d.isu (hafta) vardır: okunmuş ara uyarısı sayılır.
func son_uyari() -> Dictionary:
	if not var_mi() or issiz(): return {}
	if d.has("su"): return d.su
	return {"t": "ara", "h": int(d.isu), "o": true} if d.has("isu") else {}
func uyari_bekliyor() -> bool:   # okunmadan hafta ilerlemez
	var u := son_uyari()
	return not u.is_empty() and not bool(u.get("o", false))
const UYARI_BEKLE := 1000        # ms: mektup açılınca düğmesi "Maçı simüle et"in yerine gelir; hızlı basan okumadan geçmesin
var uyari_an := -UYARI_BEKLE     # mektubun ekrana geldiği an
func uyari_acildi() -> void: uyari_an = Time.get_ticks_msec()
func uyari_kalan() -> int:       # ara uyarısında kalan hafta; sezon uyarısında 0 (süreyi _is_isle 6. haftaya kadar tutar)
	var u := son_uyari()
	return 0 if u.is_empty() or str(u.t) != "ara" else maxi(0, IS_SURE - (int(d.hafta) - int(u.h)))
func _uyari_sil() -> void: d.erase("su"); d.erase("isu")
func _uyari_koy(t: String, g: int, kredi := false) -> void:
	_uyari_sil()
	d.su = {"t": t, "h": int(d.hafta), "sr": sira_biz(), "hs": hedef_sira(), "g": g, "o": false}
	if t == "sezon":
		if kredi: d.su.kr = true
		for x in d.get("tarih", []):
			if int(x.s) == int(d.sezon): x.uy = true   # gelecek sezon kredi sayılmaz
	gorunum = "uyari"; uyari_acildi()
	var ad: String = baskan()[0]
	var uy := _hb("Yönetimden son uyarı. Mektubu okumadan hafta ilerlemez.", "Final warning from the board. The week will not move on until you read the letter.")
	if ad != "": uy = "%s: " % ad + uy
	mesaj = (mesaj + "  " if mesaj != "" else "") + uy
func _uyari_kaldir() -> void:
	if son_uyari().is_empty(): return
	_uyari_sil()
	mesaj = (mesaj + "  " if mesaj != "" else "") + _hb("Yönetim son uyarıyı kaldırdı; görevine devam ediyorsun.", "The board has lifted the final warning; you carry on in the job.")
func uyari_okudum() -> void:   # mektup açık değilse önce açılır, ikinci dokunuş okundu sayar
	if gorunum != "uyari": gorunum = "uyari"; uyari_acildi(); return
	if Time.get_ticks_msec() - uyari_an < UYARI_BEKLE: return
	if d.has("su"): d.su.o = true
	gorunum = "tablo"; mesaj = ""
	kaydet()
func _sira_yazi(n: int) -> String:
	if not Dil.en: return "%d." % n
	return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]
func _sezon_suresi() -> String:   # sezon uyarısı: yeni sezonun ilk 6 haftasında görevden alınma yok
	if bitti(): return _hb("yeni sezonda en az %d hafta", "at least %d weeks next season") % IS_SURE
	var k := IS_SURE - int(d.hafta)
	return _hb("en az %d hafta", "at least %d more weeks") % k if k > 0 else _hb("doldu", "up")
func uyari_raporu() -> Array:   # içerik paneli: [tür, sol, sağ, vurgu]
	var u := son_uyari(); var r: Array = []
	if u.is_empty(): return r
	var ara := str(u.t) == "ara"
	r.append(["b", _hb("YÖNETİMDEN SON UYARI", "FINAL WARNING FROM THE BOARD"), "", false])
	if u.has("sr"):
		r.append(["n", (_hb("Ligde %s sıradayız; hedef %s sıraydı. Yönetimin güveni tükenmek üzere.", "We are %s in the league; the target was %s. The board has almost run out of faith.") if ara
			else _hb("Biten sezonu %s sırada bitirdik; hedef %s sıraydı. Yönetimin güveni tükendi.", "We finished the season %s; the target was %s. The board has lost faith.")) % [_sira_yazi(int(u.sr)), _sira_yazi(int(u.hs))], "", false])
		if bool(u.get("kr", false)): r.append(["n", _hb("Son yıllarda kazandıkların sana bir sezon daha kazandırdı.", "What you have won in recent years has earned you one more season."), "", false])
		r.append(["s", _hb("Uyarı geldiğinde güven", "Trust when the warning came"), yuzde(int(u.g)), false])
	r.append(["s", _hb("Koltuğun için en az", "Minimum to keep your job"), _hb("yeni sezonun hedefi", "the new season's target") if bitti() and not ara else _hb("%s sıra", "%s place") % _sira_yazi(hedef_sira()), true])
	r.append(["s", _hb("Süren", "Time you have"), _sezon_suresi() if not ara else (_hb("en az %d hafta", "at least %d more weeks") % uyari_kalan() if uyari_kalan() > 0 else _hb("doldu", "up")), false])
	r.append(["n", _hb("Bu süre içinde görevine son verilmez. Süre dolduğunda hedefin gerisindeysek ve güven toparlanmadıysa yollarımızı ayırabiliriz. Tablo düzelirse uyarı kalkar.", "You will not be dismissed during that time. Once it is up, we may part ways if we are still short of the target and trust has not recovered. If things improve, the warning is lifted.") if ara
		else _hb("Hedefin gerisinde kalır ve güveni toparlayamazsak, sezon bitmeden de yollarımızı ayırabiliriz (en erken 6. haftadan sonra). Sezon sonunda hedef tutarsa uyarı kalkar.", "If we fall short of the target and trust does not recover, we may part ways even before the season ends (after week 6 at the earliest). Meet the target at the end of the season and the warning is lifted."), "", false])
	return r

# Başarı kredisi (CBM 4.37 kariyer.js basariKredisi): bu kulüpteki son üç biten sezon. Üst lig şampiyonluğu 2, alt lig şampiyonluğu 1,
# hedefin en az 4 sıra üstü 1 puan. 3 puan ve geçen sezon uyarı yoksa yönetim kovmaz: sezon ortasında karışmaz, sezon sonunda bir sezon
# daha verir. Kupa puanı yok: KM'de kupalar kariyerden ayrı oynanır. Küme düşen menajeri korumaz.
const KREDI := 3
func basari_kredisi() -> int:
	var k := 0
	for x in d.get("tarih", []):
		var s := int(x.s)
		if s >= int(d.sezon) or s < int(d.sezon) - 3 or s < int(d.get("kbas", 1)): continue
		if int(x.sira) == 1: k += 1 if _alt_lig_mi(str(x.get("lg", ""))) else 2
		if int(x.get("hs", 0)) - int(x.sira) >= 4: k += 1
	return k
func _alt_lig_mi(ad: String) -> bool: return veri.ligler.any(func(l): return str(l.ad) == ad and l.has("ust"))
func _gecen_uyarili() -> bool:
	return (d.get("tarih", []) as Array).any(func(x): return int(x.s) == int(d.sezon) - 1 and int(x.s) >= int(d.get("kbas", 1)) and bool(x.get("uy", false)))
func kredi_var() -> bool: return basari_kredisi() >= KREDI and not _gecen_uyarili()
func _dusuyor() -> bool: return not lig_veri().has("ust") and es_lig(int(d.lig)) >= 0 and sira_biz() > (d.takimlar as Array).size() - KUME_N

func _is_isle() -> void:   # hafta_bitir'in sonunda
	if issiz() or not is_hayati_acik: return
	var g := guven(); var w := int(d.hafta); var u := son_uyari()
	var geride := sira_biz() > hedef_sira()   # mektup "en az hedef sıra" der: hedefteki menajer hiçbir yoldan kovulmaz
	if not bitti():
		if w < 6: return
		if kredi_var():   # son yılların başarısı: sezon ortasında karışmaz, kararı sezon sonuna bırakır
			if not u.is_empty() and str(u.t) == "ara": _uyari_kaldir()
			return
		if u.is_empty():
			if g < IS_UYARI and geride: _uyari_koy("ara", g)
		elif str(u.t) == "ara" and (g >= IS_SEZON_KOV or (g >= IS_UYARI and not geride)): _uyari_kaldir()
		elif uyari_kalan() == 0 and geride and g < IS_KOV: _is_kovul("hafta")
		return
	var hs := hedef_sonuc(sira_biz(), hedef_sira())
	if hs == "Hedefin altında" and g < IS_SEZON_KOV:
		var kr := kredi_var() and not _dusuyor()
		if not u.is_empty() and uyari_kalan() == 0 and not kr: _is_kovul("sezon")
		else: _uyari_koy("sezon", g, kr)
		return
	_uyari_kaldir()
	if hs != "Hedefin altında" and g >= IS_BUYUK and int(takim(biz()).str) < 9:
		var T := _is_teklif_uret(1, 1)
		if not T.is_empty():
			d.ist = T
			mesaj += _hb(" · İş teklifi: %s", " · Job offer: %s") % str(_is_takim_adi(T[0]))

func _is_takim_adi(t: Array) -> String:
	var k := _is_kulup(t)
	return str(veri.ligler[k[0]].takimlar[k[1]].ad) if not k.is_empty() else ""

func _is_kovul(neden: String) -> void:
	_kar_yaz("kovuldu")
	d.issiz = {"n": "kovuldu", "s": neden, "h": int(d.hafta), "t": _is_teklif_uret(-1, 3)}
	d.erase("ist"); _uyari_sil(); is_sec = 0; gorunum = "tablo"
	var km := _hb("Yönetim görevine son verdi (%s, %d. sıra). İş teklifleri masanda; birini seç, yeni kulübün seni hazırlık kampında bekler.", "The board has dismissed you (%s, %d%s). Job offers are on your desk; pick one and your new club expects you at pre-season camp.") % ([sezon_adi(), sira_biz()] if not Dil.en else [sezon_adi(), sira_biz(), ""])
	mesaj = (mesaj + " · " + km) if neden == "sezon" and mesaj != "" else km   # sezon sonunda sezonun özeti kalır
	kaydet()

func istifa_et() -> void:   # iki dokunuşla
	if not var_mi() or issiz(): return
	var simdi := Time.get_ticks_msec() / 1000.0
	if _istifa_onay <= 0.0 or simdi - _istifa_onay > 4.0:   # ilk dokunuş (oyun açılalı 4 sn olmasa da)
		_istifa_onay = simdi; mesaj = _hb("İstifa mı? Kulüpten ayrılırsın; bir kez daha bas.", "Resign? You leave the club; press once more."); return
	_istifa_onay = 0.0
	_kar_yaz("istifa")
	d.issiz = {"n": "istifa", "h": int(d.hafta), "t": _is_teklif_uret(0, 3)}
	d.erase("ist"); _uyari_sil(); is_sec = 0; gorunum = "tablo"
	mesaj = _hb("İstifanı verdin. Kulüpler haberi aldı; iş teklifleri masanda.", "You have resigned. Clubs have heard the news; job offers are on your desk.")
	kaydet()

func is_kabul() -> void:
	var T := is_teklifler()
	if T.is_empty(): return
	var t: Array = T[clampi(is_sec, 0, T.size() - 1)]
	var k := _is_kulup(t)   # kulüp bugünkü üyelikle bulunur (teklif küme değişmiş kulüpten gelmiş olabilir); üyelik sıfırlanmadan önce
	if k.is_empty(): return
	var sec: Dictionary = veri.ligler[k[0]].takimlar[k[1]]
	var hli := -1; var hix := -1   # seçilen kulübün ilk üyeliğindeki yeri, kayıt değişmeden önce (bulunamazsa hiçbir şey yazılmaz; ChatGPT incelemesi, KM #37)
	for li in veri.ligler.size():
		var A: Array = _orj.get(str(veri.ligler[li].id), veri.ligler[li].takimlar)
		var ix := A.find(sec)
		if ix >= 0: hli = li; hix = ix; break
	if hli < 0: return
	if not issiz(): _kar_yaz("ayrildi")   # sezon sonunda büyük kulübün teklifi
	var tarih: Array = d.get("tarih", []); var kar: Array = d.get("kar", [])
	if bitti() and not issiz(): _tarihe_yaz()
	var sz := int(d.sezon) + 1
	_orj_geri()   # kulüp değişince ligler ilk üyeliğine döner (küme geçmişi eski kulübündü)
	kur_lig = hli; kur_takim = hix   # seçilen kulüp ilk üyeliğindeki liginde ("SEZONA BAŞLA" ile aynı yol)
	yeni_sezon(kur_lig, kur_takim, sz, tarih)
	d.kar = kar; d.kbas = sz
	_altyapi_gelir(); _teklif_uret()
	is_sec = 0; gorunum = "kamp"; kamp_sec = 1
	mesaj = _hb("%s ile anlaştın. Yönetimin hedefi: %s. Hazırlık kampı seni bekliyor.", "You have signed with %s. Board's target: %s. Pre-season camp awaits.") % [str(takim(biz()).ad), Dil.cevir(hedef_adi()) if Dil.en else hedef_adi()]
	kaydet()

func is_satirlari() -> Array:
	return ["İş teklifi", "İşi kabul et", "Tarihçe", "Arşiv", "Haberler", "Ana menü", "Ligi bırak"]

# işsizken içerik paneli (ekran ve VR): [tür, sol, sağ, vurgu]
func is_raporu() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var X: Dictionary = d.get("issiz", {})
	if not X.is_empty():
		var kov := str(X.n) == "kovuldu"
		r.append(["b", _hb("GÖREVDEN ALINDIN", "DISMISSED") if kov else _hb("İSTİFA ETTİN", "YOU RESIGNED"), "", false])
		r.append(["n", (_hb("%s yönetimi %d. haftada görevine son verdi.", "The %s board dismissed you in week %d.") if kov else _hb("%d. haftada kulüpten ayrıldın (%s).", "You left in week %d.")) % ([str(takim(biz()).ad), int(X.h)] if kov else ([int(X.h), str(takim(biz()).ad)] if not Dil.en else [int(X.h)])), "", false])
		r.append(["n", _hb("Yeni kulübünde bir sonraki sezonun hazırlık kampında başlarsın. Kulüplerin teklifi itibarına göre: biten sezonlarda hedefi tutturma oranın ve son kulübündeki güven.", "You start at your new club in next season's pre-season camp. Offers follow your reputation: how often you met the board's target and the trust at your last club."), "", false])
	var T := is_teklifler()
	if not T.is_empty():
		r.append(["b", _hb("İŞ TEKLİFLERİ", "JOB OFFERS"), "", false])
		for j in T.size():
			var k := _is_kulup(T[j])
			if k.is_empty(): continue
			var lg: Dictionary = veri.ligler[k[0]]; var tk: Dictionary = lg.takimlar[k[1]]
			r.append(["s", ("» " if j == is_sec else "") + str(tk.ad), "%s · %s · %s %d" % [str(lg.ad), Dil.cevir(str(lg.ulke)) if Dil.en else str(lg.ulke), _hb("güç", "strength"), int(tk.str)], j == is_sec])
	var K: Array = d.get("kar", [])
	if not K.is_empty():
		r.append(["b", _hb("KARİYERİN", "YOUR CAREER"), "", false])
		for x in K:
			var nd: String = {"kovuldu": _hb("görevden alındı", "dismissed"), "istifa": _hb("istifa", "resigned"), "ayrildi": _hb("büyük kulübe geçti", "moved to a bigger club")}.get(str(x[4]), "")
			r.append(["s", "%s  (%s)" % [str(x[0]), str(x[1])], "%s – %s · %s" % [sezon_adi_no(int(x[2])), sezon_adi_no(int(x[3])), nd], false])
	return r

static func yuzde(g: int) -> String: return ("%d%%" % g) if Dil.en else ("%%%d" % g)   # TR: %72, EN: 72%

static func guven_adi(g: int) -> String:
	if g >= 80: return "Çok memnun"
	if g >= 60: return "Memnun"
	if g >= 40: return "Kararsız"
	if g >= 20: return "Huzursuz"
	return "Çok huzursuz"

# kısa durum: "Hedef: İlk üç · şu an 2. · Memnun (%72)"
func yonetim_metni() -> String:
	if not var_mi(): return ""
	var g := guven()
	return "Hedef: %s · şu an %d. · %s (%s)" % [hedef_adi(), sira_biz(), guven_adi(g), yuzde(g)]

static func sezon_adi_no(no: int) -> String:
	var y := 2026 + no - 1
	return "%d/%02d" % [y, (y + 1) % 100]

# tarihçe satırları (ekran ve VR), yeniden eskiye; süren sezon en üstte:
# [sezon adı, sıra, takım sayısı, O, G, B, M, Av, P, şampiyon kısa, şampiyon ad, gol kralı, biz şampiyon mu, sürüyor mu,
#  yönetim: süren sezonda hedefin adı, biten sezonda hedef sonucu (eski kayıtta ""),
#  sezonun maçın adamı (0.10.16; süren sezonda şu anki lider, eski kayıtta "")]
func tarih_satirlari() -> Array:
	var r: Array = []
	if not var_mi(): return r
	if not bitti():
		var b: Dictionary = {}
		for x in tablo():
			if x.i == biz(): b = x
		r.append([sezon_adi(), sira_biz(), (d.takimlar as Array).size(), b.O, b.G, b.B, b.M, b.Av, b.P, "", "", "", false, true, hedef_adi(), mo_lideri_metni()])
	var T: Array = d.get("tarih", []).duplicate()
	T.reverse()
	for x in T:
		var o := int(x.G) + int(x.B) + int(x.M)
		var sam := int(x.sam)
		r.append([sezon_adi_no(int(x.s)), int(x.sira), int(x.n), o, int(x.G), int(x.B), int(x.M), int(x.A) - int(x.Y), int(x.P),
			_ta(x, sam, true) if sam >= 0 else "", _ta(x, sam) if sam >= 0 else "", str(x.get("kral", "")), sam == _tbz(x), false,
			hedef_sonuc(int(x.sira), int(x.hs)) if x.has("hs") else "", str(x.get("mo", ""))])
	return r

# tarihçe özeti: "3 sezon · 1 şampiyonluk · en iyi 1."
func tarih_ozet() -> String:
	var T: Array = d.get("tarih", []) if var_mi() else []
	if T.is_empty(): return "İlk sezonun sürüyor"
	var sam := 0; var eniyi := 99
	for x in T:
		if int(x.sam) == _tbz(x): sam += 1
		eniyi = mini(eniyi, int(x.sira))
	var td := 0
	for x in T:
		if bool(x.get("td", false)): td += 1
	return "%d sezon · %d şampiyonluk · en iyi sıra %d." % [T.size(), sam, eniyi] + ((" · %d kez yılın teknik direktörü" % td) if td > 0 else "")

# tablo satırları (ekran ve VR): [sıra, kısa ad, ad, O, G, B, M, A, Y, Av, P, biz mi]
func tablo_satirlari() -> Array:
	var r: Array = []
	var t := tablo()
	for k in t.size():
		var x: Dictionary = t[k]
		r.append([k + 1, takim(x.i).kisa, takim(x.i).ad, x.O, x.G, x.B, x.M, x.A, x.Y, x.Av, x.P, x.i == biz(), x.form])
	return r

# ---------- lig istatistikleri (menajer oyunlarının "İstatistikler" sayfası gibi) ----------
# Fikstürdeki oynanmış maçlardan: ligin rekorları + kulübün iç saha / deplasman karnesi, en farklı galibiyet / yenilgi, seri.
# Döndürür: [[tür, etiket, değer, biz], ...] — tür "b" (bölüm başlığı) ya da "s" (satır). Ayrı kayıt yok.
static func _ondalik(x: float) -> String:
	var s := "%.2f" % x
	return s if Dil.en else s.replace(".", ",")

func _skor_metni(mc: Array, w: int) -> String:
	return "%s %d-%d %s  ·  %s" % [takim(int(mc[0])).kisa, int(mc[2]), int(mc[3]), takim(int(mc[1])).kisa, ("week %d" if Dil.en else "%d. hafta") % (w + 1)]

func istatistik() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var n: int = (d.takimlar as Array).size()
	var S: Array = []
	for i in n: S.append({"evp": 0, "dpp": 0, "ev": [0, 0, 0], "dp": [0, 0, 0], "sonuc": "", "gs": 0, "ys": 0})
	var mac := 0; var gol := 0; var evg := 0; var ber := 0
	var fark: Array = []; var golcu_mac: Array = []
	var biz_g: Array = []; var biz_m: Array = []
	var F: Array = d.fikstur
	for w in F.size():
		for mc in F[w]:
			var ge := int(mc[2]); var gd := int(mc[3])
			if ge < 0: continue
			mac += 1; gol += ge + gd
			var e: Dictionary = S[int(mc[0])]; var dp: Dictionary = S[int(mc[1])]
			if ge > gd: evg += 1; e.ev[0] += 1; e.evp += 3; dp.dp[2] += 1; e.sonuc += "G"; dp.sonuc += "M"
			elif ge == gd: ber += 1; e.ev[1] += 1; e.evp += 1; dp.dp[1] += 1; dp.dpp += 1; e.sonuc += "B"; dp.sonuc += "B"
			else: e.ev[2] += 1; dp.dp[0] += 1; dp.dpp += 3; e.sonuc += "M"; dp.sonuc += "G"
			var fk := absi(ge - gd)
			if fark.is_empty() or fk > int(fark[0]) or (fk == int(fark[0]) and ge + gd > int(fark[1])): fark = [fk, ge + gd, mc, w]
			if golcu_mac.is_empty() or ge + gd > int(golcu_mac[0]): golcu_mac = [ge + gd, mc, w]
			for yan in 2:
				if int(mc[yan]) != biz(): continue
				var a := ge if yan == 0 else gd; var y := gd if yan == 0 else ge
				if a > y and (biz_g.is_empty() or a - y > int(biz_g[0]) or (a - y == int(biz_g[0]) and a > int(biz_g[1]))): biz_g = [a - y, a, mc, w]
				if a < y and (biz_m.is_empty() or y - a > int(biz_m[0]) or (y - a == int(biz_m[0]) and y > int(biz_m[1]))): biz_m = [y - a, y, mc, w]
	if mac == 0: return r
	var T := tablo()
	var en_iyi := func(anahtar: Callable, buyuk := true) -> Array:   # [takım, değer]; eşitlikte tablodaki sıra
		var best := -1; var bv := 0
		for x in T:
			var v: int = anahtar.call(int(x.i))
			if best < 0 or (v > bv if buyuk else v < bv): best = int(x.i); bv = v
		return [best, bv]
	var seri := func(i: int, harfler: String, son := false) -> int:   # en uzun (ya da sondaki) seri
		var s: String = S[i].sonuc; var en := 0; var k := 0
		for c in s:
			k = k + 1 if harfler.contains(c) else 0; en = maxi(en, k)
		return k if son else en
	var ad := func(i: int) -> String: return takim(i).ad
	r.append(["b", "LİG REKORLARI", "", false])
	var x: Array = en_iyi.call(func(i): return int(T.filter(func(t): return int(t.i) == i)[0].A))
	r.append(["s", "En golcü takım (gol)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	x = en_iyi.call(func(i): return int(T.filter(func(t): return int(t.i) == i)[0].Y), false)
	r.append(["s", "En sağlam savunma (yenilen gol)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	x = en_iyi.call(func(i): return int(S[i].evp))
	r.append(["s", "İç sahanın en iyisi (puan)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	x = en_iyi.call(func(i): return int(S[i].dpp))
	r.append(["s", "Deplasmanın en iyisi (puan)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	x = en_iyi.call(func(i):
		var p := 0
		for c in (S[i].sonuc as String).right(5): p += 3 if c == "G" else (1 if c == "B" else 0)
		return p)
	r.append(["s", "Formda takım (son 5 maçta puan)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	x = en_iyi.call(func(i): return seri.call(i, "G"))
	r.append(["s", "En uzun galibiyet serisi (maç)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	x = en_iyi.call(func(i): return seri.call(i, "GB"))
	r.append(["s", "En uzun yenilmezlik serisi (maç)", "%s  ·  %d" % [ad.call(x[0]), x[1]], x[0] == biz()])
	r.append(["s", "En farklı skor", _skor_metni(fark[2], int(fark[3])), int(fark[2][0]) == biz() or int(fark[2][1]) == biz()])
	r.append(["s", "En gollü maç", _skor_metni(golcu_mac[1], int(golcu_mac[2])), int(golcu_mac[1][0]) == biz() or int(golcu_mac[1][1]) == biz()])
	r.append(["s", "Maç başına gol", _ondalik(float(gol) / mac), false])
	r.append(["s", "Ev sahibi · beraberlik · deplasman", "%s  ·  %s  ·  %s" % [yuzde(roundi(100.0 * evg / mac)), yuzde(roundi(100.0 * ber / mac)), yuzde(roundi(100.0 * (mac - evg - ber) / mac))], false])
	var b: Dictionary = S[biz()]
	r.append(["b", takim(biz()).ad, "", true])
	r.append(["s", "İç saha (G-B-M · puan)", "%d-%d-%d  ·  %d" % [b.ev[0], b.ev[1], b.ev[2], b.evp], true])
	r.append(["s", "Deplasman (G-B-M · puan)", "%d-%d-%d  ·  %d" % [b.dp[0], b.dp[1], b.dp[2], b.dpp], true])
	r.append(["s", "En farklı galibiyetimiz", _skor_metni(biz_g[2], int(biz_g[3])) if not biz_g.is_empty() else "—", true])
	r.append(["s", "En ağır yenilgimiz", _skor_metni(biz_m[2], int(biz_m[3])) if not biz_m.is_empty() else "—", true])
	var son: String = (b.sonuc as String).right(1)
	var adlar := {"G": "galibiyet", "B": "beraberlik", "M": "yenilgi"}
	if Dil.en: adlar = {"G": "win", "B": "draw", "M": "defeat"}
	var sn: int = seri.call(biz(), son, true) if son != "" else 0
	r.append(["s", "Süren seri", ("%d %s%s" % [sn, adlar[son], "s" if Dil.en and sn > 1 else ""]) if son != "" else "—", true])
	r.append(["s", "Yenilmezlik serisi (en uzun · şu an)", "%d  ·  %d" % [seri.call(biz(), "GB"), seri.call(biz(), "GB", true)], true])
	return r

# ---------- rakip raporu (menajer oyunlarının maç önü "scout" sayfası; Champion Battle Manager 4.9.6 maç analizi / 4.9.7 scout) ----------
# Sıradaki rakip: sırası, formu, iç saha / deplasman karnesi, gol ortalamaları, en golcüsü, dizilişi ve yıldızı;
# karşılaştırma: güç, sim_mac modeliyle galibiyet / beraberlik / yenilgi olasılığı, beklenen puan, ilk devredeki maç ve asistanın önerisi.
# Biçim istatistik() ile aynı: [[tür, etiket, değer, vurgu], ...]. Ayrı kayıt yok.
func olasiliklar(e: int, dp: int, moralli := false) -> Array:   # ev sahibinin [galibiyet, beraberlik, yenilgi] olasılığı (sim_mac'in Poisson modeli; moralli: takım moraliyle, sıradaki maç için)
	var ge: float = _guc_m(e) if moralli else float(d.guc[e]); var gd: float = _guc_m(dp) if moralli else float(d.guc[dp])
	var le := 1.42 * exp(.016 * (ge - gd)); var ld := 1.12 * exp(.016 * (gd - ge))
	var pe: Array = []; var pd: Array = []
	for k in 11:
		pe.append(exp(-le) * pow(le, k) / _fakt(k)); pd.append(exp(-ld) * pow(ld, k) / _fakt(k))
	var g := 0.0; var b := 0.0; var m := 0.0
	for x in 11:
		for y in 11:
			var p: float = pe[x] * pd[y]
			if x > y: g += p
			elif x == y: b += p
			else: m += p
	return [g, b, m]

static func form_metni(f: String) -> String:
	var r: PackedStringArray = []
	for c in f: r.append({"G": "W", "B": "D", "M": "L"}[c] if Dil.en else c)
	return " ".join(r) if r.size() > 0 else "—"

func rakip_raporu() -> Array:
	var r: Array = []
	var mc := sonraki_mac()
	if mc.is_empty(): return r
	var ev := int(mc[0]) == biz()
	var rk: int = int(mc[1]) if ev else int(mc[0])
	if hakem_metni(int(d.hafta)) != "": r.append(["s", _hb("Hakem", "Referee"), hakem_metni(int(d.hafta)), false])   # G59
	var T := tablo()
	var x: Dictionary = {}; var sira := 0
	for k in T.size():
		if int(T[k].i) == rk: x = T[k]; sira = k + 1
	# rakibin iç saha / deplasman karnesi ve ilk devredeki maçımız
	var ic := [0, 0, 0]; var dis := [0, 0, 0]; var onceki := ""
	var F: Array = d.fikstur
	for w in F.size():
		for m in F[w]:
			var ge := int(m[2]); var gd := int(m[3])
			if ge < 0: continue
			if int(m[0]) == rk: ic[0 if ge > gd else (1 if ge == gd else 2)] += 1
			elif int(m[1]) == rk: dis[0 if gd > ge else (1 if ge == gd else 2)] += 1
			if (int(m[0]) == rk and int(m[1]) == biz()) or (int(m[1]) == rk and int(m[0]) == biz()): onceki = _skor_metni(m, w)
	var kd := kulup_kadro(rk)   # 0.18.0: bize sattığı oyuncular yok
	var yildiz := ""; var yy := -1
	for o in kd.get("oy", []):
		var yt := yetenek(float(o.get("ca", 0.0)))
		if yt > yy: yy = yt; yildiz = "%s · %s · %d" % [mevki_adi(str(o.get("mk", ""))), str(o.n), yt]
	var golcu := ""
	for g in gol_krallari(999):
		if g[2] == takim(rk).kisa and g[3] == takim(rk).ad: golcu = "%s  ·  %d" % [g[1], g[4]]; break
	var om := maxi(1, int(x.O))
	r.append(["b", "SIRADAKİ RAKİP  ·  " + takim(rk).ad, "", false])
	r.append(["s", "Maç", ("%d. hafta" % (int(d.hafta) + 1) if not Dil.en else "week %d" % (int(d.hafta) + 1)) + "  ·  " + ("iç saha" if ev else "deplasman"), false])
	r.append(["s", "Sıra · puan", "%d.  ·  %d" % [sira, int(x.P)], false])
	r.append(["s", "O G B M · averaj", "%d %d %d %d  ·  %s%d" % [x.O, x.G, x.B, x.M, "+" if int(x.Av) > 0 else "", int(x.Av)], false])
	r.append(["s", "Son 5 maç", form_metni(x.form), false])
	if ev: r.append(["s", "Deplasmanda (G-B-M)", "%d-%d-%d" % dis, false])
	else: r.append(["s", "Evinde (G-B-M)", "%d-%d-%d" % ic, false])
	r.append(["s", "Maç başına attığı · yediği", ("%s  ·  %s" % [_ondalik(float(x.A) / om), _ondalik(float(x.Y) / om)]) if int(x.O) > 0 else "—", false])
	r.append(["s", "En golcüsü", golcu if golcu != "" else "—", false])
	r.append(["s", "Dizilişi", str(kd.get("dzAd", "—")), false])
	r.append(["s", "Yıldızı", yildiz if yildiz != "" else "—", false])
	r.append(["b", "MAÇ ANALİZİ", "", true])
	var gb: float = d.guc[biz()]; var gr: float = d.guc[rk]
	r.append(["s", "Güç (biz · rakip)", "%d  ·  %d" % [roundi(gb), roundi(gr)], true])
	var mo := moral()
	r.append(["s", "Takım morali", "%s  ·  %s" % [moral_adi(mo), yuzde(mo)], true])
	r.append(["s", "Antrenman · zindelik", "%s  ·  %s %s" % [antrenman_adi(antrenman()), zindelik_adi(zindelik()), yuzde(zindelik())], true])
	r.append(["s", "Basın toplantısı", basin_adi(basin()), true])
	r.append(["s", "Galibiyet primi", prim_adi(prim()) + ("  ·  " + para(prim_tutar()) if prim() > 0 else ""), true])
	var cz := cezalilar()
	r.append(["s", "Cezalı oyuncularımız", ", ".join(cz) if not cz.is_empty() else "—", true])
	var sk := sakatlar()
	r.append(["s", "Sakat oyuncularımız", ", ".join(sk) if not sk.is_empty() else "—", true])
	var ol := olasiliklar(int(mc[0]), int(mc[1]), true)
	var bg: float = ol[0] if ev else ol[2]; var bm: float = ol[2] if ev else ol[0]
	r.append(["s", "Galibiyet · beraberlik · yenilgi", "%s  ·  %s  ·  %s" % [yuzde(roundi(100 * bg)), yuzde(roundi(100 * ol[1])), yuzde(roundi(100 * bm))], true])
	r.append(["s", "Beklenen puan", _ondalik(beklenen_puan(int(mc[0]), int(mc[1]), ev, true)), true])
	r.append(["s", "İlk devredeki maç", onceki if onceki != "" else "—", true])
	var fark := gb - gr + (3.0 if ev else -3.0)
	r.append(["s", "Asistanın önerisi", "Oyun anlayışı: " + ("Hücum" if fark >= 6.0 else ("Savunma" if fark <= -6.0 else "Dengeli")), true])
	return r

# ---------- kulüp raporu (Champion Battle Manager'ın aylık kulüp raporunun karşılığı): her birim kendi bölümünü yazar ----------
# Yönetim, taraftar ve medya, teknik ekip (kadro), maç önü ve senden beklenenler. Satırlar istatistik ekranıyla aynı biçimde.
func kulup_raporu() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var g := guven(); var t := taraftar(); var sira := sira_biz(); var hs := hedef_sira()
	var bk := baskan()
	r.append(["b", "YÖNETİM", "", false])
	if bk[0] != "": r.append(["s", "Başkan", "%s  ·  %s" % [bk[0], bk[1]], false])
	r.append(["s", "Güven", "%s  ·  %s" % [guven_adi(g), yuzde(g)], false])
	if not son_uyari().is_empty():
		r.append(["s", _hb("Son uyarı · en az", "Final warning · minimum"), _hb("yeni sezonun hedefi", "the new season's target") if bitti() and str(son_uyari().t) == "sezon" else _hb("%s sıra", "%s place") % _sira_yazi(hedef_sira()), true])
		if str(son_uyari().t) == "ara" and not bitti(): r.append(["s", _hb("Son uyarı · süre", "Final warning · time"), _hb("%d hafta", "%d weeks") % uyari_kalan() if uyari_kalan() > 0 else _hb("doldu", "up"), false])
	r.append(["s", "Hedef · şu an", "%s  ·  %d." % [hedef_adi(), sira], false])
	r.append(["s", "Yönetim kurulu", kurul_ozet(), false])   # 0.20.0
	r.append(["b", "TARAFTAR VE MEDYA", "", false])
	r.append(["s", "Taraftar nabzı", yuzde(t), false])
	r.append(["s", _hb("Medya baskısı", "Media pressure"), yuzde(medya_baskisi()), medya_baskisi() >= 65])   # G59
	r.append(["s", _hb("Yürürlükteki kurallar", "Rules in force"), kurallar_metni(), false])
	r.append(["s", "Basın toplantısı", basin_adi(basin()), false])
	r.append(["n", basin_soru() + " " + basin_cevap(basin()), "", false])
	var S := _son_sonuclar(5); var f := ""
	for x in S: f += "G" if int(x[0]) > int(x[1]) else ("B" if int(x[0]) == int(x[1]) else "M")
	r.append(["s", "Son 5 maç", form_metni(f) if f != "" else "—", false])
	var dg := 0; var dk := 0
	for x in _son_sonuclar(99):
		if x[2]: dk += 1; dg += 1 if int(x[0]) > int(x[1]) else 0
	if dk > 0: r.append(["s", "Derbiler (kazanılan · oynanan)", "%d  ·  %d" % [dg, dk], false])
	var ms := manset(); if ms != "": r.append(["n", ms, "", false])
	r.append(["b", "TEKNİK EKİP", "", true])
	var K := kadro_satirlari(); var en_iyi := ""; var ey := -1
	for x in K:
		if int(x[3]) > ey: ey = int(x[3]); en_iyi = "%s · %s · %d" % [mevki_adi(str(x[1])), str(x[2]), int(x[3])]
	var mo := moral()
	r.append(["s", "Takım morali", "%s  ·  %s" % [moral_adi(mo), yuzde(mo)], true])
	r.append(["s", "Antrenman · zindelik", "%s  ·  %s %s" % [antrenman_adi(antrenman()), zindelik_adi(zindelik()), yuzde(zindelik())], true])
	r.append(["n", antrenman_aciklama(), "", true])
	if d.has("kamp"): r.append(["s", "Hazırlık kampı", kamp_ozet(), true])   # 0.24.0
	r.append(["s", "Diziliş · ilk 11", kadro_ozet() if kadro_ozet() != "" else "—", true])
	r.append(["s", "Takımın yıldızı", en_iyi if en_iyi != "" else "—", true])
	r.append(["s", "Altyapı", altyapi_ozet(), true])
	r.append(["s", "Transferler", transfer_ozet(), true])
	if not gidenler().is_empty(): r.append(["s", "Satışlar", satis_ozet(), true])   # 0.19.0
	r.append(["s", _hb("Sözleşmeler", "Contracts"), sozlesme_ozet(), true])   # 0.30.0
	r.append(["s", _hb("Gelişim", "Development"), gelisim_ozet(), true])   # 0.31.0
	var gk := gol_krallari(999); var golcu := "—"
	for x in gk:
		if x[2] == takim(biz()).kisa and x[3] == takim(biz()).ad: golcu = "%s  ·  %d" % [x[1], x[4]]; break
	r.append(["s", "En golcümüz", golcu, true])
	var X := xg_sezon()   # 0.22.0: 3B oynanan lig maçlarının gol beklentisi
	if int(X[4]) > 0:
		r.append(["s", _hb("xG · atılan - yenilen", "xG · for - against"), "%.1f - %.1f  ·  %s %d - %d  (%d %s)" % [X[0], X[1], _hb("gol", "goals"), X[2], X[3], X[4], _hb("maç", "matches")], true])
		r.append(["n", xg_yorum(), "", true])
	var mc := sonraki_mac()
	if not mc.is_empty():
		var ev := int(mc[0]) == biz(); var rk: int = int(mc[1]) if ev else int(mc[0])
		var ol := olasiliklar(int(mc[0]), int(mc[1]), true)
		r.append(["s", "Sıradaki maç", "%s  ·  %s%s" % [takim(rk).ad, "iç saha" if ev else "deplasman", "  ·  ⚔ DERBİ" if derbi_mi(int(mc[0]), int(mc[1])) else ""], true])
		r.append(["s", "Kazanma olasılığı", yuzde(roundi(100 * (ol[0] if ev else ol[2]))), true])
	r.append(["b", "MALİYE", "", false])
	r.append(["s", "Kasa", para(kasa()), false])
	r.append(["s", "Bu sezon gelir · gider", "%s  ·  %s" % [para(mal("g") + mal("o") + mal("ts") + mal("kd") + mal("kt")), para(mal("m") + mal("p") + mal("t") + mal("ky") + mal("mc") + mal("kp") + mal("si"))], false])
	r.append(["s", "Mali denetim (3 sezon)", md_ozet(), false])   # 0.23.0
	if d.has("mdc"): r.append(["s", "Denetim cezası", para(float(d.mdc.c)) + (_hb("  ·  yaz transfer yasağı", "  ·  summer transfer ban") if md_yasak() else ""), false])
	r.append(["s", "Maaş bütçesi (sezon)", para(maas_butcesi() + sz_zam_toplam()) + (_hb("  ·  zamlar %s", "  ·  rises %s") % para(sz_zam_toplam()) if sz_zam_toplam() > .005 else ""), false])
	if mal("si") > 0.0: r.append(["s", _hb("İmza paraları", "Signing-on fees"), para(mal("si")), false])   # 0.30.0
	r.append(["s", _hb("Yayın geliri (haftalık)", "Broadcast income (weekly)"), _hb("%s · yayın sıklığı ×%s", "%s · TV picks ×%s") % [para(haftalik_yayin()), ("%.2f" % yayin_ucret_k()) if Dil.en else ("%.2f" % yayin_ucret_k()).replace(".", ",")], false])   # G63
	r.append(["s", _hb("Sıralama ödemesi (şu anki sırayla)", "Merit payment (current position)"), para(yayin_sira_odemesi(sira)) + "  ·  " + yayin_kaynak(), false])
	if d.has("yso"): r.append(["s", _hb("Alınan sıralama ödemesi", "Merit payment received"), para(float(d.yso)), false])
	r.append(["s", _hb("Sezon takvimi", "Season calendar"), "%s – %s  ·  %s" % [hafta_tarihi(0), hafta_tarihi(hafta_sayisi() - 1), takvim_kaynak()], false])
	r.append(["s", "Ödenen primler", para(mal("p")), false])
	if mal("t") > 0.0: r.append(["s", "Transfer harcaması", para(mal("t")), false])
	if mal("ts") > 0.0: r.append(["s", "Transfer geliri", para(mal("ts")), false])   # 0.19.0
	if mal("kd") > 0.0: r.append(["s", "Kurulun bütçe desteği", para(mal("kd")), false])   # 0.20.0
	if mal("ky") > 0.0: r.append(["s", "Tesis ve akademi yatırımı", para(mal("ky")), false])
	if mal("kp") > 0.0: r.append(["s", "Hazırlık kampı", para(mal("kp")) + ("  ·  " + _hb("tur geliri ", "tour income ") + para(mal("kt")) if mal("kt") > 0.0 else ""), false])   # 0.24.0
	if not mc.is_empty(): r.append(["s", "Galibiyet primi", prim_adi(prim()) + ("  ·  " + para(prim_tutar()) if prim() > 0 else ""), false])
	if d.has("odul"): r.append(["s", "Sezon sonu ödülü", para(float(d.odul)), false])
	r.append(["b", "SENDEN BEKLENENLER", "", false])
	var bek: Array = []
	if int(d.hafta) >= 5 and sira > hs: bek.append(("We are %d places behind the target; the board expects a recovery." if Dil.en else "Hedefin %d sıra gerisindeyiz; yönetim toparlanma bekliyor.") % (sira - hs))
	if g < 40: bek.append("Board confidence is low; the next matches are critical." if Dil.en else "Yönetimin güveni düşük; önümüzdeki maçlar kritik.")
	if zindelik() < 60: bek.append("The squad is worn out; a recovery week would lower the injury risk." if Dil.en else "Takım yorgun düştü; bir dinlenme haftası sakatlık riskini düşürür.")
	if mo < 35: bek.append("Morale in the dressing room is low; a win would lift the squad." if Dil.en else "Soyunma odasında moral düşük; bir galibiyet takımı ayağa kaldırır.")
	if md_durum() == 2: bek.append(_hb("Bu gidişle mali denetimin başabaş sınırı aşılacak: primleri ve transfer harcamasını kıs ya da oyuncu sat.", "On this course we will break the financial rules' break-even limit: cut bonuses and transfer spending, or sell a player."))
	if kasa() < 0.0: bek.append("The club is in the red; the board expects spending to be kept in check." if Dil.en else "Kasa ekside; yönetim harcamaların kısılmasını bekliyor.")
	if t < 40: bek.append("The fans are restless; a home win is a must." if Dil.en else "Taraftar huzursuz; iç sahada galibiyet şart.")
	if not mc.is_empty() and derbi_mi(int(mc[0]), int(mc[1])): bek.append("The next match is a derby: the game of the season for the club." if Dil.en else "Sıradaki maç derbi: camia için sezonun maçı.")
	if bek.is_empty(): bek.append("Nothing pending; all in order." if Dil.en else "Şu an bekleyen bir şey yok; işler yolunda.")
	for x in bek: r.append(["n", "• " + x, "", false])
	return r

# ---------- sezon seyri (menajer oyunlarının "lig sırası" grafiği): her haftanın sonundaki sıra ve puan ----------
# Kayıt gerekmez: fikstürdeki skorlardan hafta hafta yeniden kurulur. Sıralama tablo() ile aynı (puan, averaj, atılan, ad).
func sira_gecmisi() -> Array:   # [{"w": hafta, "s": [kulüp → sıra], "p": [kulüp → puan]}, ...] yalnız oynanan haftalar
	var r: Array = []
	if not var_mi(): return r
	var n: int = (d.takimlar as Array).size()
	var P: Array = []; var A: Array = []; var Y: Array = []
	for i in n: P.append(0); A.append(0); Y.append(0)
	var F: Array = d.fikstur
	for w in mini(int(d.hafta), F.size()):
		for mc in F[w]:
			var ge := int(mc[2]); var gd := int(mc[3])
			if ge < 0: continue
			var e := int(mc[0]); var dp := int(mc[1])
			A[e] += ge; Y[e] += gd; A[dp] += gd; Y[dp] += ge
			if ge > gd: P[e] += 3
			elif ge == gd: P[e] += 1; P[dp] += 1
			else: P[dp] += 3
		var s: Array = range(n)
		s.sort_custom(func(x, y):
			if P[x] != P[y]: return P[x] > P[y]
			var ax: int = A[x] - Y[x]; var ay: int = A[y] - Y[y]
			if ax != ay: return ax > ay
			if A[x] != A[y]: return A[x] > A[y]
			return takim(x).ad < takim(y).ad)
		var sira: Array = []; sira.resize(n)
		for k in n: sira[s[k]] = k + 1
		r.append({"w": w + 1, "s": sira, "p": P.duplicate()})
	return r

# grafik için: {"n": kulüp sayısı, "biz": [sıra...], "lider": [sıra...], "lider_ad": kısa ad, "hedef": hedef sırası, "hafta": toplam hafta}
func seyir_grafik() -> Dictionary:
	var G := sira_gecmisi()
	if G.is_empty(): return {}
	var lid := int(tablo()[0].i)
	var b: Array = []; var l: Array = []
	for x in G: b.append(int(x.s[biz()])); l.append(int(x.s[lid]))
	return {"n": (d.takimlar as Array).size(), "biz": b, "lider": l if lid != biz() else [], "lider_ad": takim(lid).kisa, "hedef": hedef_sira(), "hafta": hafta_sayisi()}

# sezon seyri satırları (ekran ve VR; istatistik() biçimi): [[tür, etiket, değer, vurgu], ...]
func sezon_seyri() -> Array:
	var r: Array = []
	var G := sira_gecmisi()
	if G.is_empty(): return r
	var b := biz()
	var en_iyi := 99; var en_iyi_w := 0; var en_kotu := 0; var en_kotu_w := 0; var zirve := 0
	for x in G:
		var s := int(x.s[b])
		if s < en_iyi: en_iyi = s; en_iyi_w = int(x.w)
		if s > en_kotu: en_kotu = s; en_kotu_w = int(x.w)
		if s == 1: zirve += 1
	var T := tablo()
	var sira := sira_biz(); var biz_p := int(T[sira - 1].P); var oyn := maxi(1, int(T[sira - 1].O))
	var hf := func(w: int) -> String: return ("week %d" % w) if Dil.en else ("%d. hafta" % w)
	r.append(["b", "SEZON SEYRİ  ·  " + takim(b).ad, "", true])
	r.append(["s", "Şu anki sıra · puan", "%d.  ·  %d" % [sira, biz_p], true])
	r.append(["s", "En iyi sıra", "%d.  ·  %s" % [en_iyi, hf.call(en_iyi_w)], true])
	r.append(["s", "En kötü sıra", "%d.  ·  %s" % [en_kotu, hf.call(en_kotu_w)], true])
	r.append(["s", "Zirvede geçen hafta", str(zirve), true])
	if sira == 1:
		var fk: int = biz_p - int(T[1].P) if T.size() > 1 else 0
		r.append(["s", "Lidere fark (puan)", ("leader  ·  %+d over 2nd" if Dil.en else "lider  ·  ikinciyle %+d") % fk, true])
	else:
		r.append(["s", "Lidere fark (puan)", "%d  ·  %s" % [int(T[0].P) - biz_p, takim(int(T[0].i)).ad], true])
	var hs := clampi(hedef_sira(), 1, T.size())
	var hd := ""
	if sira <= hs:
		var alt: int = biz_p - int(T[hs].P) if hs < T.size() else biz_p
		hd = ("on track  ·  %+d over place %d" if Dil.en else "tutuyor  ·  %d.'ye %+d") % ([alt, hs + 1] if Dil.en else [hs + 1, alt])
	else:
		hd = ("%d points behind place %d" if Dil.en else "%d. sıranın %d puan gerisinde") % ([int(T[hs - 1].P) - biz_p, hs] if Dil.en else [hs, int(T[hs - 1].P) - biz_p])
	r.append(["s", "Hedef (" + hedef_adi() + ")", hd, true])
	var toplam := fikstur_biz().size()
	r.append(["s", "Puan ortalaması · sezon sonu tahmini", "%s  ·  %d" % [_ondalik(float(biz_p) / oyn), roundi(float(biz_p) / oyn * toplam)], true])
	r.append(["b", "HAFTA HAFTA SIRA", "", false])
	var k := 0
	while k < G.size():
		var son := mini(k + 6, G.size())
		var parca: PackedStringArray = []
		for j in range(k, son): parca.append(str(int(G[j].s[b])))
		var et := ("Weeks %d–%d" % [k + 1, son]) if Dil.en else ("%d.–%d. hafta" % [k + 1, son])
		if son == k + 1: et = hf.call(k + 1)
		r.append(["s", et, "  ".join(parca), false])
		k = son
	return r

# ---------- haberler (FM'deki gelen kutusu): hafta hafta kulüpten ve ligden haberler ----------
# Kayıt gerekmez: fikstürdeki skorlardan ve sira_gecmisi()'nden kurulur; en yeni hafta en üstte.
# Satırlar istatistik() biçiminde: ["b", "12. HAFTA", "", false], ["n", "• haber", "", bizi ilgilendiriyor mu]
static func _hb(tr: String, en: String) -> String: return en if Dil.en else tr
func haber_haftalari() -> Array:   # [[hafta, [[metin, biz], ...]], ...] eskiden yeniye
	var r: Array = []
	if not var_mi(): return r
	var G := sira_gecmisi()
	var F: Array = d.fikstur
	var b := biz(); var n: int = (d.takimlar as Array).size()
	var hs := clampi(hedef_sira(), 1, n)
	var dus := maxi(2, n - 2)          # son üç: düşme hattı
	var yari := hafta_sayisi() / 2
	var sg := 0; var sy := 0; var sk := 0   # üst üste galibiyet, yenilmezlik, galibiyetsizlik
	for w in G.size():
		var H: Array = []
		var S: Array = G[w].s
		var Sp: Array = G[w - 1].s if w > 0 else []
		# bizim maç
		for mc in F[w]:
			var e := int(mc[0]); var dp := int(mc[1])
			if (e != b and dp != b) or int(mc[2]) < 0: continue
			var ev := e == b; var rk := dp if ev else e
			var a := int(mc[2]) if ev else int(mc[3]); var y := int(mc[3]) if ev else int(mc[2])
			if a > y: sg += 1; sy += 1; sk = 0
			elif a == y: sg = 0; sy += 1; sk += 1
			else: sg = 0; sy = 0; sk += 1
			var sonuc := _hb("galibiyet", "win") if a > y else (_hb("beraberlik", "draw") if a == y else _hb("yenilgi", "defeat"))
			# ev sahibi önce (tabela ve fikstürdeki gibi)
			var t := "%s%s %d-%d %s (%s): %s." % [_hb("Derbi · ", "Derby · ") if derbi_mi(e, dp) else "", takim(e).ad, int(mc[2]), int(mc[3]), takim(dp).ad, _hb("iç saha", "home") if ev else _hb("deplasman", "away"), sonuc]
			if sg >= 3: t += _hb(" Üst üste %d galibiyet.", " %d wins in a row.") % sg
			elif sy >= 5: t += _hb(" %d maçtır yenilmiyoruz.", " Unbeaten in %d.") % sy
			elif sk >= 3: t += _hb(" %d maçtır kazanamıyoruz.", " %d without a win.") % sk
			H.append([t, true])
			var mv0 := moral_seviye(moral(w)); var mv1 := moral_seviye(moral(w + 1))
			if mv1 != mv0 and (mv1 == 0 or mv1 == 4 or (mv1 == 2 and mv0 == 3)):
				H.append([[_hb("Soyunma odasında moral tavan.", "Morale in the dressing room is superb."), _hb("Takımın morali iyi.", "Morale is good."), _hb("Moral yerine geldi.", "Morale has recovered."), _hb("Takımın morali bozuk.", "Morale is poor."), _hb("Soyunma odasında moral dibe vurdu.", "Morale in the dressing room has hit rock bottom.")][mv1], true])
			var ma := mac_adami(w)
			if not ma.is_empty():
				var gt := (_hb(", %d gol", ", %d goals") % int(ma[2])) if int(ma[2]) > 1 else (_hb(", 1 gol", ", 1 goal") if int(ma[2]) == 1 else "")
				H.append([_hb("Maçın adamı: %s (not %s%s).", "Player of the match: %s (rating %s%s).") % [str(ma[0]), ("%.1f" % float(ma[1])) if Dil.en else ("%.1f" % float(ma[1])).replace(".", ","), gt], true])
			for dh in disiplin_haberleri(w + 1): H.append([dh, true])
			for fh in duzen_haberleri(w + 1): H.append([fh, true])   # G59
			for sh in sakatlik_haberleri(w + 1): H.append([sh, true])
			for ah in antrenman_haberleri(w + 1): H.append([ah, true])
			var bh := basin_haberi(w, a, y); if bh != "": H.append([bh, true])
			for mh in maliye_haberleri(w): H.append([mh, true])
		for ah in altyapi_haberleri(w): H.append([ah, true])   # 0.17.0
		for th in transfer_haberleri(w): H.append([th, true])  # 0.18.0
		for th in teklif_haberleri(w): H.append([th, true])   # 0.19.0
		for th in soylenti_haberleri(w): H.append([th, true])   # G31
		for th in talep_haberleri(w): H.append([th, true])   # G27 / G69 / G66
		for th in kurul_haberleri(w): H.append([th, true])    # 0.20.0
		for th in sozlesme_haberleri(w): H.append([th, true])   # 0.30.0
		for th in gelisim_haberleri(w): H.append([th, true])   # 0.31.0
		for th in md_haberleri(w): H.append([th, true])       # 0.23.0
		# kaptanlık bandı (0.10.18): sezon başında kaptan, sonra her değişiklik
		for kg in d.get("kapg", []):
			var kh := int(kg[0])
			if kh == 0 and w == 0: H.append([_hb("Sezonun kaptanı: %s.", "Club captain this season: %s.") % str(kg[1]), true])
			elif kh > 0 and kh == w + 1: H.append([_hb("Kaptanlık bandı değişti. Yeni kaptan: %s.", "The armband changes hands. New captain: %s.") % str(kg[1]), true])
		if w == 0:
			for kh in kamp_haberleri(): H.append([kh, true])   # 0.24.0
			for sh in sakatlik_haberleri(0): H.append([sh, true])   # sezona sakat başlayanlar (0.13.0)
		# sıradaki yerimiz
		if not Sp.is_empty():
			var s := int(S[b]); var sp := int(Sp[b])
			if s == 1 and sp != 1: H.append([_hb("Zirveye yerleştik!", "We are top of the league!"), true])
			elif sp == 1 and s != 1: H.append([_hb("Zirveyi kaybettik; %d. sıraya geriledik.", "We lost top spot and dropped to %d.") % s, true])
			if hs > 1 and s <= hs and sp > hs: H.append([_hb("Yönetimin hedefine girdik (%s · %d.).", "We are now within the board's target (%s · %d).") % [hedef_adi(), s], true])
			elif hs > 1 and s > hs and sp <= hs: H.append([_hb("Yönetimin hedefinin dışına düştük (%s · %d.).", "We slipped outside the board's target (%s · %d).") % [hedef_adi(), s], true])
			if alt_mi():   # 2. ligde düşme yok; ilk üç üst lige çıkar (G40)
				if s <= KUME_N and sp > KUME_N: H.append([_hb("Çıkış hattına girdik (%d.).", "We moved into the promotion places (%d).") % s, true])
				elif s > KUME_N and sp <= KUME_N: H.append([_hb("Çıkış hattının dışına düştük (%d.).", "We dropped out of the promotion places (%d).") % s, true])
			elif s >= dus and sp < dus: H.append([_hb("Düşme hattına geriledik (%d.).", "We dropped into the relegation zone (%d).") % s, true])
			elif s < dus and sp >= dus: H.append([_hb("Düşme hattından çıktık (%d.).", "We climbed out of the relegation zone (%d).") % s, true])
		# lig: liderlik, en farklı skor, sürpriz
		var lid := S.find(1); var lidp := Sp.find(1) if not Sp.is_empty() else -1
		if lid != lidp and lid != b and lidp >= 0: H.append([_hb("Zirvede değişiklik: %s lider.", "New leaders: %s go top.") % takim(lid).ad, false])
		var fark_mc: Array = []; var fark := 2
		var sur_mc: Array = []; var sur := 7.0
		for mc in F[w]:
			if int(mc[2]) < 0: continue
			var e := int(mc[0]); var dp := int(mc[1]); var ge := int(mc[2]); var gd := int(mc[3])
			if absi(ge - gd) > fark: fark = absi(ge - gd); fark_mc = mc
			if ge == gd or e == b or dp == b: continue
			var kaz := e if ge > gd else dp; var kay := dp if ge > gd else e
			var gf := float(d.guc[kay]) - float(d.guc[kaz])
			if gf > sur: sur = gf; sur_mc = mc
		# bizim maçımız en farklı skorsa yukarıda zaten yazıldı: tekrar etme
		if not fark_mc.is_empty() and int(fark_mc[0]) != b and int(fark_mc[1]) != b:
			H.append([_hb("Haftanın en farklı skoru: %s %d-%d %s.", "Biggest win of the week: %s %d-%d %s.") % [takim(int(fark_mc[0])).ad, int(fark_mc[2]), int(fark_mc[3]), takim(int(fark_mc[1])).ad], int(fark_mc[0]) == b or int(fark_mc[1]) == b])
		if not sur_mc.is_empty() and sur_mc != fark_mc:
			var ek := int(sur_mc[2]) > int(sur_mc[3])
			var kaz := int(sur_mc[0]) if ek else int(sur_mc[1]); var kay := int(sur_mc[1]) if ek else int(sur_mc[0])
			H.append([_hb("Sürpriz: %s, %s karşısında %d-%d kazandı.", "Upset: %s beat %s %d-%d.") % [takim(kaz).ad, takim(kay).ad, maxi(int(sur_mc[2]), int(sur_mc[3])), mini(int(sur_mc[2]), int(sur_mc[3]))], false])
		# gol krallığı: liderde değişiklik, en golcümüzün eşikleri
		var GK: Array = d.get("gk", [])
		if w > 0 and w < GK.size() and not (GK[w] as Array).is_empty() and not (GK[w - 1] as Array).is_empty():
			var l: Array = GK[w][0]; var lp: Array = GK[w - 1][0]
			if not l.is_empty() and (lp.is_empty() or str(l[1]) != str(lp[1]) or int(l[0]) != int(lp[0])) and int(l[2]) >= 3:
				H.append([_hb("Gol krallığında yeni lider: %s (%s) · %d gol.", "New top scorer: %s (%s) · %d goals.") % [str(l[1]), takim(int(l[0])).kisa if int(l[0]) >= 0 else "", int(l[2])], int(l[0]) == b])
			var o: Array = GK[w][1]; var op: Array = GK[w - 1][1]
			if not o.is_empty():
				var onc := int(op[1]) if not op.is_empty() else 0
				for e in GOL_ESIK:
					if int(o[1]) >= e and onc < e:
						H.append([_hb("%s sezonun %d. golüne ulaştı.", "%s reached %d league goals.") % [str(o[0]), e], true])
		# devre arası ve sezon sonu
		if w + 1 == yari and w + 1 < hafta_sayisi():
			H.append([_hb("Devre arası: %s lider; biz %d. sıradayız (hedef: %s).", "Half-way: %s lead; we are %d (target: %s).") % [takim(lid).ad, int(S[b]), hedef_adi()], true])
		if w + 1 == hafta_sayisi():
			H.append([_hb("Sezon bitti: şampiyon %s.", "Season over: %s are champions.") % takim(lid).ad, lid == b])
			if gol_krali_metni() != "": H.append([_hb("Gol kralı: %s.", "Top scorer: %s.") % gol_krali_metni(), false])
		r.append([w + 1, H])
	return r

func haberler(en_cok := 8) -> Array:
	var r: Array = []
	var W := haber_haftalari()
	if W.is_empty(): return r
	# en yeni haftaya yönetimin ve basının sesi
	var son: Array = W[W.size() - 1][1]
	var cs := camia_sozu(); if cs != "" and int(d.get("camia_hafta", 0)) == int(d.hafta): son.append([cs, true])
	var ms := manset(); if ms != "": son.append([ms, true])
	for k in range(W.size() - 1, maxi(-1, W.size() - 1 - en_cok), -1):
		r.append(["b", _hb("%d. HAFTA", "WEEK %d") % int(W[k][0]), "", false])
		for x in W[k][1]: r.append(["n", "• " + str(x[0]), "", bool(x[1])])
	return r

# kulübün sezon fikstürü (ekran ve VR): her hafta için [hafta, iç saha mı, rakip, bizim gol, rakip gol] (oynanmadıysa gol -1)
func fikstur_biz() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var F: Array = d.fikstur
	for w in F.size():
		for mc in F[w]:
			var ev := int(mc[0]) == biz()
			if not ev and int(mc[1]) != biz(): continue
			r.append([w + 1, ev, int(mc[1]) if ev else int(mc[0]), int(mc[2]) if ev else int(mc[3]), int(mc[3]) if ev else int(mc[2])])
			break
	return r

# fikstür satırının sonucu: "G" / "B" / "M" ya da oynanmadıysa ""
static func sonuc_harf(x: Array) -> String:
	if int(x[3]) < 0: return ""
	return "G" if int(x[3]) > int(x[4]) else ("B" if int(x[3]) == int(x[4]) else "M")


# ---------- KUPALAR (Champion Battle Manager 4.6'daki gibi) ----------
# Kıta kupaları ve Kıtalar Arası Kupa: tek maçlık eleme; berabere biterse penaltılar. Katılanlar: kupanın liglerinden
# kulüp gücü × lig itibarına göre en iyiler (bir ligden en çok 4; az ligli kupada eşit pay). Kıtalar Arası: kıta kupalarının en güçlüleri.
const KUPALAR := [{"id": "avr", "ad": "Yıldızlar Kupası", "kita": "Avrupa", "n": 16}, {"id": "kon", "ad": "Kondor Kupası", "kita": "Güney Amerika", "lg": ["br", "ar", "co"], "n": 16},
	{"id": "kuz", "ad": "Kuzey Yıldızı Kupası", "kita": "Kuzey Amerika", "lg": ["mx", "us"], "n": 16}, {"id": "ipe", "ad": "İpek Yolu Kupası", "kita": "Asya", "lg": ["sa", "jp", "kr", "qa", "cn", "au"], "n": 16},
	{"id": "sav", "ad": "Savana Kupası", "kita": "Afrika", "lg": ["eg", "ma", "za", "dz", "tn"], "n": 16}, {"id": "kit", "ad": "Kıtalar Arası Kupa", "kita": "Dünya", "n": 8},
	{"id": "mil", "ad": "Milletler Kupası", "kita": "Milli takımlar", "lg": ["mt"], "n": 32, "grup": true}]
# Milletler Kupası (KM3 0.10.6): 32 milli takım, 8 grup × 4 (torbalar güce göre), tek devre; grubunda ilk iki olan
# Son 16'ya çıkar (1A-2B, 1C-2D, … 1B-2A), sonra tek maçlık eleme. Grup durumu kupa.gruplar / kupa.gm / kupa.gtur

func kupa_tanim(id: String) -> Dictionary:
	for k in KUPALAR:
		if k.id == id: return k
	return KUPALAR[0]

func _lig_i(lid: String) -> int:
	for i in veri.ligler.size():
		if veri.ligler[i].id == lid: return i
	return -1

func kupa_takim(x: Array) -> Dictionary:
	var li := _lig_i(str(x[0]))
	if li < 0: return {}
	for t in veri.ligler[li].takimlar:
		if str(t.id) == str(x[1]): return t
	var e := es_lig(li)
	if e >= 0:
		for t in veri.ligler[e].takimlar:
			if str(t.id) == str(x[1]): return t
	return {}

func _kupa_havuz(id: String, n := 0) -> Array:
	var K := kupa_tanim(id)
	if n == 0: n = int(K.n)
	var lgs: Array = K.get("lg", [])
	if id == "avr":
		for l in veri.ligler:
			if l.get("kita", "") == "Avrupa" and not l.has("ust"): lgs.append(l.id)
	var aday := []
	for lid in lgs:
		var li := _lig_i(lid)
		if li < 0: continue
		var it := float(veri.ligler[li].get("it", .6))
		for t in veri.ligler[li].takimlar: aday.append([lid, str(t.id), float(t.str) + 6.0 * it + float(posmod(hash(lid + str(t.id)), 97)) / 1000.0])
	aday.sort_custom(func(a, b): return a[2] > b[2])
	var say := {}; var sinir := maxi(4, ceili(float(n) / maxf(1.0, lgs.size())))
	var out := []
	for a in aday:
		say[a[0]] = int(say.get(a[0], 0)) + 1
		if say[a[0]] <= sinir and out.size() < n: out.append([a[0], a[1]])
	return out

func kupa_katilim(id: String) -> Array:
	if id != "kit": return _kupa_havuz(id)
	var out := []
	for p in [["avr", 3], ["kon", 2], ["kuz", 1], ["ipe", 1], ["sav", 1]]: out.append_array(_kupa_havuz(p[0], p[1]))
	return out

func kupa_var() -> bool: return not kupa.is_empty()

func grupta() -> bool: return kupa_var() and kupa.has("gruplar") and (kupa.esle as Array).is_empty()

func kupa_tur_adi(i: int) -> String:
	if _mk_hazirlik_mac() != null: return _hb("Hazırlık maçı", "Friendly")
	if grupta(): return "Grup %d/3" % (int(kupa.get("gtur", 0)) + 1)
	var n := (kupa.esle[0] as Array).size() * 2 >> i
	return "Final" if n == 2 else ("Yarı final" if n == 4 else ("Çeyrek final" if n == 8 else "Son " + str(n)))

func kupa_basla(id: String, ben: Array) -> void:
	var t := kupa_katilim(id)
	for i in range(t.size() - 1, 0, -1):
		var j := _krng.randi() % (i + 1); var x = t[i]; t[i] = t[j]; t[j] = x
	if bool(kupa_tanim(id).get("grup", false)): _grup_kur(id, ben, t); kupa_kaydet(); return
	var ilk := []
	for i in range(0, t.size(), 2): ilk.append({"a": t[i], "b": t[i + 1], "s": []})
	kupa = {"id": id, "ben": ben, "tur": 0, "esle": [ilk], "bitti": false, "elendi": false}
	kupa_kaydet()

const GRUP_HARF := "ABCDEFGH"
const GRUP_TUR := [[[0, 1], [2, 3]], [[0, 2], [3, 1]], [[3, 0], [1, 2]]]   # dört takımlı grupta üç maç günü
# kura: güce göre dört torba (her torbadan her gruba bir takım), torba içi karışık
func _grup_kur(id: String, ben: Array, t: Array) -> void:
	t = t.duplicate()
	t.sort_custom(func(a, b): return float(kupa_takim(a).get("str", 0)) > float(kupa_takim(b).get("str", 0)))
	var ng := t.size() / 4
	var gruplar := []
	for g in ng: gruplar.append([])
	for tor in 4:
		var torba: Array = t.slice(tor * ng, (tor + 1) * ng)
		for i in range(torba.size() - 1, 0, -1):
			var j := _krng.randi() % (i + 1); var x = torba[i]; torba[i] = torba[j]; torba[j] = x
		for g in ng: gruplar[g].append(torba[g])
	var gm := []
	for r in 3:
		var gun := []
		for g in ng:
			for e in GRUP_TUR[r]: gun.append({"g": g, "a": gruplar[g][e[0]], "b": gruplar[g][e[1]], "s": []})
		gm.append(gun)
	kupa = {"id": id, "ben": ben, "tur": 0, "esle": [], "bitti": false, "elendi": false, "gruplar": gruplar, "gm": gm, "gtur": 0}

# grubun puan durumu: [{"t": takım, O, G, B, M, A, Y, Av, P}, ...] sıralı (puan, averaj, atılan gol, güç)
func grup_tablosu(g: int) -> Array:
	var T := []
	for x in kupa.gruplar[g]: T.append({"t": x, "O": 0, "G": 0, "B": 0, "M": 0, "A": 0, "Y": 0, "Av": 0, "P": 0})
	for gun in kupa.gm:
		for m in gun:
			if int(m.g) != g or (m.s as Array).is_empty(): continue
			for r in T:
				var yan := 0 if _ayni(r.t, m.a) else (1 if _ayni(r.t, m.b) else -1)
				if yan < 0: continue
				var a := int(m.s[yan]); var y := int(m.s[1 - yan])
				r.O += 1; r.A += a; r.Y += y; r.Av = r.A - r.Y
				if a > y: r.G += 1; r.P += 3
				elif a == y: r.B += 1; r.P += 1
				else: r.M += 1
	T.sort_custom(func(x, y):
		if x.P != y.P: return x.P > y.P
		if x.Av != y.Av: return x.Av > y.Av
		if x.A != y.A: return x.A > y.A
		return float(kupa_takim(x.t).get("str", 0)) > float(kupa_takim(y.t).get("str", 0)))
	return T

func grubum() -> int:
	if not kupa_var() or not kupa.has("gruplar"): return -1
	for g in (kupa.gruplar as Array).size():
		for x in kupa.gruplar[g]:
			if _ayni(x, kupa.ben): return g
	return -1

# grup satırları (ekran ve VR): her grup için ["GRUP A", [[sıra, ad, O, G, B, M, A, Y, Av, P, biz, çıktı mı], ...]]; bizim grup önce
func grup_satirlari() -> Array:
	var out := []
	if not kupa_var() or not kupa.has("gruplar"): return out
	var sira := [grubum()]
	for g in (kupa.gruplar as Array).size():
		if g != sira[0]: sira.append(g)
	var bitti_mi := not grupta()
	for g in sira:
		if g < 0: continue
		var sat := []
		var T := grup_tablosu(g)
		for k in T.size():
			var r: Dictionary = T[k]
			sat.append([k + 1, str(kupa_takim(r.t).get("ad", "?")), r.O, r.G, r.B, r.M, r.A, r.Y, r.Av, r.P, _ayni(r.t, kupa.ben), bitti_mi and k < 2])
		out.append(["GRUP " + GRUP_HARF[g], sat])
	return out

# bizim grubun maçları: [[gün, ev, skor, dep], ...]
func grup_maclarim() -> Array:
	var out := []; var g := grubum()
	if g < 0: return out
	for r in (kupa.gm as Array).size():
		for m in kupa.gm[r]:
			if int(m.g) != g: continue
			var s: Array = m.s
			out.append([r + 1, Dil.kisa(str(kupa_takim(m.a).get("kisa", "?"))), "–" if s.is_empty() else "%d-%d" % [int(s[0]), int(s[1])], Dil.kisa(str(kupa_takim(m.b).get("kisa", "?"))), _ayni(m.a, kupa.ben) or _ayni(m.b, kupa.ben)])
	return out

# grup maç günü bitti: sonraki gün ya da Son 16 eşleşmeleri (1A-2B, 1C-2D, 1E-2F, 1G-2H, 1B-2A, 1D-2C, 1F-2E, 1H-2G)
func _grup_ilerle() -> void:
	var gun: Array = kupa.gm[int(kupa.gtur)]
	for m in gun:
		if (m.s as Array).is_empty() and (kupa.elendi or not (_ayni(m.a, kupa.ben) or _ayni(m.b, kupa.ben))): m.s = _kupa_sim(m.a, m.b).slice(0, 2); _kupa_gol_mac(m)
	for m in gun:
		if (m.s as Array).is_empty(): return
	if int(kupa.gtur) < 2: kupa.gtur = int(kupa.gtur) + 1; return
	var ilk2 := []
	for g in (kupa.gruplar as Array).size():
		var T := grup_tablosu(g); ilk2.append([T[0].t, T[1].t])
	var ilk := []
	for p in [[0, 1], [2, 3], [4, 5], [6, 7], [1, 0], [3, 2], [5, 4], [7, 6]]:
		if p[0] < ilk2.size() and p[1] < ilk2.size(): ilk.append({"a": ilk2[p[0]][0], "b": ilk2[p[1]][1], "s": []})
	var cikti := false
	for m in ilk:
		if _ayni(m.a, kupa.ben) or _ayni(m.b, kupa.ben): cikti = true
	kupa.esle = [ilk]; kupa.tur = 0
	if not cikti:
		kupa.elendi = true; kupa_ilerle()

static func _ayni(x, y) -> bool: return x is Array and y is Array and str(x[0]) == str(y[0]) and str(x[1]) == str(y[1])

func kupa_benim_mac():
	var hz = _mk_hazirlik_mac()
	if hz != null: return hz
	if not kupa_var() or kupa.bitti or kupa.elendi: return null
	var liste: Array = kupa.gm[int(kupa.gtur)] if grupta() else kupa.esle[int(kupa.tur)]
	for m in liste:
		if (m.s as Array).is_empty() and (_ayni(m.a, kupa.ben) or _ayni(m.b, kupa.ben)): return m
	return null

static func kupa_kazanan(m: Dictionary):
	var s: Array = m.s
	if s.is_empty(): return null
	return m.a if (int(s[0]) > int(s[1]) or (int(s[0]) == int(s[1]) and int(s[2]) > int(s[3]))) else m.b

func kupa_kazandi() -> bool:
	if not kupa_var() or not kupa.bitti: return false
	var f: Array = kupa.esle[(kupa.esle as Array).size() - 1]
	return f.size() == 1 and _ayni(kupa_kazanan(f[0]), kupa.ben)

# [ev gol, dep gol, ev penaltı, dep penaltı] (berabere değilse penaltılar 0)
func _kupa_sim(a: Array, b: Array) -> Array:
	var A := kupa_takim(a); var B := kupa_takim(b)
	var rng := _krng
	var fa: float = float(A.get("str", 6)); var fb: float = float(B.get("str", 6))
	var x := _poisson(clampf(1.4 + (fa - fb) * .16 + .15, .25, 4.0), rng); var y := _poisson(clampf(1.1 + (fb - fa) * .16, .2, 4.0), rng)
	return [x, y] + _penalti(x, y, fa, fb, rng)

static func _penalti(x: int, y: int, fa: float, fb: float, rng: RandomNumberGenerator) -> Array:
	if x != y: return [0, 0]
	var lo := 2 + rng.randi() % 3
	return [lo + 1, lo] if rng.randf() < clampf(.5 + (fa - fb) * .05, .2, .8) else [lo, lo + 1]

func kupa_ilerle() -> void:
	if grupta(): _grup_ilerle(); return
	var tur: Array = kupa.esle[int(kupa.tur)]
	for m in tur:
		if (m.s as Array).is_empty() and (kupa.elendi or not (_ayni(m.a, kupa.ben) or _ayni(m.b, kupa.ben))): m.s = _kupa_sim(m.a, m.b); _kupa_gol_mac(m)
	for m in tur:
		if (m.s as Array).is_empty(): return
	var biz_var := false
	for m in tur:
		if _ayni(kupa_kazanan(m), kupa.ben): biz_var = true
	if not biz_var: kupa.elendi = true
	if tur.size() == 1: kupa.bitti = true; return
	var w := []
	for m in tur: w.append(kupa_kazanan(m))
	var yeni := []
	for i in range(0, w.size(), 2): yeni.append({"a": w[i], "b": w[i + 1], "s": []})
	kupa.esle.append(yeni); kupa.tur = int(kupa.tur) + 1
	if kupa.elendi: kupa_ilerle()

# kullanıcının kupa maçı bitti (biz motor T[0]); beraberlikte penaltılar güçlere göre
func kupa_sonuc(g_biz: int, g_rakip: int, golcuk: Array = [], oyuncular: Array = []) -> String:
	var m = kupa_benim_mac()
	if m == null: return ""
	if m.get("hz", false): return _mk_hazirlik_sonuc(g_biz, g_rakip)
	var r := _kupa_sonuc(m, g_biz, g_rakip, golcuk, oyuncular)
	_mk_kontrol()
	return mesaj if mk_var() and str(mk.faz) == "son" else r

func _kupa_sonuc(m: Dictionary, g_biz: int, g_rakip: int, golcuk: Array, oyuncular: Array) -> String:
	var biz_a := _ayni(m.a, kupa.ben)
	_kupa_gol_biz(m, g_biz, g_rakip, golcuk)
	_kupa_karne_yaz(oyuncular)
	var rng := _krng
	var A := kupa_takim(kupa.ben); var R := kupa_takim(m.b if biz_a else m.a)
	if grupta():
		m.s = [g_biz, g_rakip] if biz_a else [g_rakip, g_biz]
		kupa_ilerle(); kupa_kaydet()
		return _grup_haberi()
	var p := _penalti(g_biz, g_rakip, float(A.get("str", 6)), float(R.get("str", 6)), rng)
	m.s = [g_biz, g_rakip, p[0], p[1]] if biz_a else [g_rakip, g_biz, p[1], p[0]]
	kupa_ilerle(); kupa_kaydet()
	return ("Penaltılarda %d-%d %s" % [p[0], p[1], "kazandın!" if p[0] > p[1] else "kaybettin."]) if g_biz == g_rakip else ""

func kupa_sim_mac() -> void:
	var m = kupa_benim_mac()
	if m == null: return
	if m.get("hz", false):
		var r := _kupa_sim(m.a, m.b)
		mesaj = _mk_hazirlik_sonuc(int(r[0]), int(r[1])); return
	var gr := grupta()
	m.s = _kupa_sim(m.a, m.b)
	if gr: m.s = (m.s as Array).slice(0, 2)
	_kupa_gol_mac(m)
	kupa_ilerle(); kupa_kaydet()
	mesaj = _grup_haberi() if gr else ""
	_mk_kontrol()

# grup bitince kullanıcıya: çıktı mı, elendi mi
func _grup_haberi() -> String:
	if grupta() or not kupa.has("gruplar"): return ""
	if kupa.elendi: return "Gruptan çıkamadın."
	return "Gruptan çıktın! Son 16'dasın."

func kupa_kaydet() -> void:
	if kariyer_kilit: return
	Kariyer.kayit_yaz(KUPA_KAYIT, kupa)

func kupa_yukle(yer := KUPA_KAYIT) -> void:
	kupa = {}
	var j = Kariyer.kayit_oku(yer)
	if typeof(j) != TYPE_DICTIONARY or not j.has("esle"): return
	kupa = j
	if kupa_takim(kupa.ben).is_empty(): kupa = {}

func kupa_satirlari() -> Array:
	if mk_var(): return mk_satirlari()
	if not kupa_var() and str(KUPALAR[kur_kupa].id) == "mil" and not TamSurum.kilit_var(): return ["Kupa", "Takımın", "KUPAYA BAŞLA", "MİLLİ GÖREVE BAŞLA", "Lige dön", "Ana menü"]
	if not kupa_var(): return ["Kupa", "Takımın", "TAM SÜRÜM", "Satın alımı geri yükle", "Lige dön", "Ana menü"] if TamSurum.kilit_var() else ["Kupa", "Takımın", "KUPAYA BAŞLA", "Lige dön", "Ana menü"]
	var r: Array = []
	if TamSurum.kilit_var(): r = ["TAM SÜRÜM", "Satın alımı geri yükle"]
	elif kupa_benim_mac() != null: r = ["MAÇA ÇIK", "Maçı simüle et"]
	if son_rapor != "": r.append("Maç raporu")
	r.append_array(["Yeni kupa" if (kupa.bitti or kupa.elendi) else "Kupayı bırak", "Lige dön", "Ana menü"])
	return r

func kupa_satir_metni(s: String, sec: bool) -> String:
	var ok := ("»  " if sec else "")
	match s:
		"Kupa": return ("‹  " if sec else "") + "Kupa:  " + KUPALAR[kur_kupa].ad + " · " + KUPALAR[kur_kupa].kita + ("  ›" if sec else "")
		"Takımın":
			var K: Array = kupa_katilim(KUPALAR[kur_kupa].id)
			var t := kupa_takim(K[posmod(kur_kupa_takim, K.size())])
			return ("‹  " if sec else "") + "Takımın:  " + str(t.get("ad", "?")) + "  (güç " + str(int(t.get("str", 0))) + ")" + ("  ›" if sec else "")
		"MAÇA ÇIK":
			var m = kupa_benim_mac()
			var rk: Dictionary = kupa_takim(m.b if _ayni(m.a, kupa.ben) else m.a)
			return ok + "MAÇA ÇIK  ·  " + kupa_tur_adi(int(kupa.tur)) + "  ·  " + Dil.kisa(str(kupa_takim(kupa.ben).kisa)) + " - " + Dil.kisa(str(rk.kisa))
		"TAM SÜRÜM": return ok + "TAM SÜRÜM  ·  " + TamSurum.fiyat
	return ok + s

func kupa_bas(s: String, i: int) -> String:
	if s in ["KUPAYA BAŞLA", "MAÇA ÇIK", "Maçı simüle et", "MİLLİ GÖREVE BAŞLA"] and TamSurum.kilit_var(): return ""
	match s:
		"MİLLİ GÖREVE BAŞLA":
			var K: Array = kupa_katilim("mil")
			mk_basla(str(K[posmod(kur_kupa_takim, K.size())][1]))
		"TAM SÜRÜM": return "tam_al"
		"Satın alımı geri yükle": return "tam_geri"
		"Kupa", "Takımın": kay(i, 1)
		"KUPAYA BAŞLA":
			var K: Array = kupa_katilim(KUPALAR[kur_kupa].id)
			kupa_basla(KUPALAR[kur_kupa].id, K[posmod(kur_kupa_takim, K.size())])
		"MAÇA ÇIK": return "kupa_mac"
		"Maçı simüle et": kupa_sim_mac()
		"Maç raporu": return "rapor"
		"Lige dön": kip = "lig"; mesaj = ""
		"Ana menü": return "menu"
		"Yeni kupa": kupa = {}; kupa_kaydet()
		"Kupayı bırak":
			var simdi := Time.get_ticks_msec() / 1000.0
			if simdi - _birak_onay > 4.0: _birak_onay = simdi; mesaj = "Emin misin? Kupa silinir; bir kez daha bas"
			else: _birak_onay = 0.0; kupa = {}; kupa_kaydet(); mesaj = ""
	return ""



# ---------- arama ve milli takım sayfaları (G65; Champion Battle Manager 4.17.0'ın karşılığı) ----------
# "Ara": oyuncu, kulüp, lig ve milli takım; Türkçe harf ve aksan duyarsız (ozil → Özil, ødegaard → odegaard), her kelime bir adın
# kelime başına uymalı ("ist sar" → İstanbul Sarı-…). Mevki kısaltması süzgeçtir ("sf ka" → adı Ka… olan santrforlar).
# "Milli takımlar": ülke ülke son çağrılan kadro (kulübü, A milli maç ve golü), çağrı adaylarından olası kadro.
var ara_q := ""
var milli_sec := 0
var _ara_dizin: Array = []
const _KATLA := {"ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u", "â": "a", "î": "i", "û": "u", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"á": "a", "à": "a", "ä": "a", "å": "a", "ã": "a", "ø": "o", "ó": "o", "ò": "o", "ô": "o", "õ": "o", "ñ": "n", "í": "i", "ì": "i", "ï": "i", "ú": "u",
	"ù": "u", "ß": "ss", "æ": "ae", "œ": "oe", "ć": "c", "č": "c", "ž": "z", "š": "s", "đ": "d", "ł": "l", "ń": "n", "ś": "s", "ź": "z", "ż": "z",
	"ý": "y", "ř": "r", "ě": "e", "ů": "u", "ă": "a", "ș": "s", "ț": "t", "ő": "o", "ű": "u", "ţ": "t", "ş̧": "s"}
static func katla(t: String) -> String:   # arama için: Türkçe küçük harf, aksansız, harf/rakam dışı boşluk
	t = t.replace("İ", "i").replace("I", "ı").to_lower()
	var o := ""
	for ch in t:
		var c: String = _KATLA.get(ch, ch)
		o += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else " "
	return " ".join(o.split(" ", false))

func _ara_kur() -> void:   # [tür (0 milli, 1 lig, 2 kulüp, 3 oyuncu), ad, ayrıntı, değer, katlanmış kelimeler, mevki, sıralama]
	_ara_dizin = []
	Taktik.yukle()
	var milli := {}   # oyuncu adı → ülke (son çağrılan kadro)
	var mli := _lig_i("mt")
	if mli >= 0:
		for t in veri.ligler[mli].takimlar:
			_ara_dizin.append([0, str(t.ad), _hb("Milli takım", "National team"), _hb("güç %d", "rating %d") % roundi(float(t.str)), katla(str(t.ad)).split(" "), "", 1000.0])
			for h in Taktik.V.havuz.get("mt:" + str(t.id), []): milli[str(h[1])] = str(t.ad)
	for li in veri.ligler.size():
		var L: Dictionary = veri.ligler[li]
		if str(L.id) == "mt": continue
		_ara_dizin.append([1, str(L.ad), "%s · %d %s" % [str(L.ulke), (L.takimlar as Array).size(), _hb("kulüp", "clubs")], "", katla(str(L.ad) + " " + str(L.ulke)).split(" "), "", 900.0])
		for t in L.takimlar:
			_ara_dizin.append([2, str(t.ad), str(L.ad), _hb("güç %d", "rating %d") % roundi(float(t.str)), katla(str(t.ad)).split(" "), "", 800.0])
			for h in Taktik.V.havuz.get(_hk(t, str(L.id)), []):
				var ad := str(h[1])
				var dt := "%s · %s" % [mevki_adi(str(h[2])), str(t.ad)]
				if milli.has(ad): dt += _hb(" · A milli (%s)", " · capped (%s)") % milli[ad]
				_ara_dizin.append([3, ad, dt, str(yetenek(float(h[4]))), katla(ad).split(" "), str(h[2]), float(h[4])])

func arama(q: String, en_cok := 40) -> Array:   # [[tür, ad, ayrıntı, değer], ...]
	if _ara_dizin.is_empty(): _ara_kur()
	var Q: Array = Array(katla(q).split(" ", false))
	if Q.is_empty(): return []
	var mev := ""
	for m in MEVKI_EN:
		for k in [katla(m), katla(str(MEVKI_EN[m]))]:
			if mev == "" and Q.has(k) and Q.size() > 1: mev = m; Q.erase(k)
	var r: Array = []
	for x in _ara_dizin:
		if mev != "" and str(x[5]) != mev: continue
		var W: Array = x[4]
		var tut := true
		for q1 in Q:
			if not W.any(func(w): return (w as String).begins_with(q1)): tut = false; break
		if tut: r.append(x)
	r.sort_custom(func(a, b): return float(a[6]) > float(b[6]))
	if var_mi():   # kariyerde transfer edilen oyuncu yeni kulübünde görünür
		var gel := {}; var git := {}
		for x in transferler(): gel[str(x.n)] = str(takim(biz()).ad)
		for x in gidenler(): git[str(x.n)] = _kul(x, "ad")
		r = r.map(func(x):
			if int(x[0]) != 3: return x
			var y: Array = x.duplicate()
			if gel.has(str(x[1])): y[2] = "%s · %s" % [mevki_adi(str(x[5])), gel[str(x[1])]]
			elif git.has(str(x[1])): y[2] = "%s · %s" % [mevki_adi(str(x[5])), git[str(x[1])]]
			return y)
	return r.slice(0, en_cok).map(func(x): return [int(x[0]), str(x[1]), str(x[2]), str(x[3])])

func ara(q: String) -> void:
	ara_q = q.strip_edges()
	gorunum = "ara" if ara_q != "" else ("tablo" if gorunum == "ara" else gorunum)

func arama_raporu() -> Array:   # sol panel satırları
	var r: Array = []
	var R := arama(ara_q)
	var TUR := [_hb("MİLLİ TAKIMLAR", "NATIONAL TEAMS"), _hb("LİGLER", "LEAGUES"), _hb("KULÜPLER", "CLUBS"), _hb("OYUNCULAR", "PLAYERS")]
	if R.is_empty():
		r.append(["n", _hb("“%s” için sonuç yok. Adın başını yaz (ör. “ist sar”), mevki ekleyebilirsin (ör. “sf ka”).", "No results for “%s”. Type the start of a name (e.g. “ist sar”); add a position to filter (e.g. “sf ka”).") % ara_q, "", false]); return r
	var son := -1
	for x in R:
		if int(x[0]) != son: son = int(x[0]); r.append(["b", TUR[son], "", false])
		r.append(["s", str(x[1]) + "  ·  " + str(x[2]), str(x[3]), int(x[0]) == 3 and var_mi() and transferler().any(func(t): return str(t.n) == str(x[1]))])
	if R.size() >= 40: r.append(["n", _hb("İlk 40 sonuç; aramayı daralt.", "First 40 results; narrow the search."), "", false])
	return r

func milli_takimlar() -> Array:
	var li := _lig_i("mt")
	return veri.ligler[li].takimlar if li >= 0 else []
func _milli_mi(u: String, no: int) -> Array:   # [A milli maç, gol] (kariyer verisi; yoksa boş)
	Mac.kariyer("mt", u, no)   # veriyi yükler
	var v = Mac.KAR.get("K", {}).get("mt:%s:%d" % [u, no])
	return v[1] if v != null and (v as Array).size() > 1 else []
func milli_raporu() -> Array:   # sol panel: seçili ülkenin sayfası
	var r: Array = []
	var M := milli_takimlar()
	if M.is_empty(): return r
	var t: Dictionary = M[posmod(milli_sec, M.size())]
	var u := str(t.id)
	if _mk_aday.is_empty(): var _x := mk_adaylar()
	var A: Array = _mk_aday.get(u, [])
	var kul := {}
	for x in A: kul[str(x[0])] = str(x[4])
	var H: Array = (Taktik.V.havuz.get("mt:" + u, []) as Array).duplicate()
	var orj: Array = _mt_orj.get("mt:" + u, [H])[0]   # verideki son çağrı (bizim çağrımız ayrıca)
	r.append(["s", _hb("Güç · kısaltma", "Rating · code"), "%d · %s" % [roundi(float(t.str)), Dil.kisa(str(t.kisa))], false])
	if mk_var() and str(mk.u) == u: r.append(["s", _hb("Teknik direktör", "Head coach"), _hb("Sen · güven %s", "You · trust %s") % yuzde(mk_guven()), true])
	r.append(["b", _hb("SON ÇAĞRILAN KADRO  ·  %d", "LATEST SQUAD  ·  %d") % orj.size(), "", false])
	var K := orj.duplicate(); K.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	for h in K:
		var mi := _milli_mi(u, int(h[0]))
		var sag := str(yetenek(float(h[4])))
		if mi.size() == 2: sag = _hb("%d maç · %d gol · %s", "%d caps · %d goals · %s") % [int(mi[0]), int(mi[1]), sag]
		r.append(["s", "%d  %s  ·  %s  ·  %s" % [int(h[0]), str(h[1]), mevki_adi(str(h[2])), kul.get(str(h[1]), "—")], sag, false])
	if mk_var() and str(mk.u) == u:
		r.append(["b", _hb("BİZİM ÇAĞRIMIZ  ·  %d", "OUR CALL-UP  ·  %d") % mk_kadro().size(), "", false])
		for x in A:
			if mk_kadro().has(str(x[0])): r.append(["s", "%s  ·  %s  ·  %s" % [str(x[0]), mevki_adi(str(x[1])), str(x[4])], str(yetenek(float(x[3]))), true])
	else:
		var esk := {}
		for h in orj: esk[str(h[1])] = true
		var yeni: Array = A.filter(func(x): return not esk.has(str(x[0]))).slice(0, 8)
		if not yeni.is_empty():
			r.append(["b", _hb("KAPIDAKİLER (ADAYLAR)", "KNOCKING ON THE DOOR"), "", false])
			for x in yeni: r.append(["s", "%s  ·  %s  ·  %s · %d" % [str(x[0]), mevki_adi(str(x[1])), str(x[4]), int(x[5])], str(yetenek(float(x[3]))), false])
	r.append(["n", _hb("Kadrolar ve A milli maç/gol sayıları haftalık güncellenen gerçek veriden (adlar türetilmiştir).", "Squads, caps and goals come from real data updated weekly (names are derived)."), "", false])
	return r
func milli_adi() -> String:
	var M := milli_takimlar()
	return str(M[posmod(milli_sec, M.size())].ad) if not M.is_empty() else ""

# ---------- milli takım kariyeri (G47 + G50; Champion Battle Manager 4.11–4.12'nin karşılığı) ----------
# Kupalar → Milletler Kupası → "MİLLİ GÖREVE BAŞLA": kulüpsüz, bir ülkenin teknik direktörü olursun. Her dönem: kadro çağrısı
# (ülkenin kulübü olan en iyi 46 oyuncusundan 23'ü; veri/milli.json, CBM'nin haftalık dünyasından uyruğa göre), kura, üç hazırlık
# maçı, Milletler Kupası (grup + eleme). Federasyonun güveni hazırlık maçlarıyla ve turnuvada güce göre beklenen tura göre değişir;
# dönem sonunda görev sürer ya da biter, başka federasyonun ya da bir kulübün teklifi gelir. Kayıt: user://km3-milli.json.
const MILLI_KAYIT := "user://km3-milli.json"
const MK_KADRO := 23
const MK_HAZIRLIK := 3
var mk := {}                 # boşsa milli kariyer yok
var mk_sec := 0              # çağrı listesinde seçili aday
var _mk_aday := {}
static var _mt_orj := {}     # milli takımın veri dosyasındaki kadrosu ve gücü (çağrı değiştirir, kariyer bitince geri)

func mk_var() -> bool: return not mk.is_empty()
func mk_adaylar() -> Array:   # [[ad, mevki, ikinci, ca, kulüp, yaş], ...] yeteneğe göre
	if _mk_aday.is_empty():
		var f := FileAccess.get_file_as_string("res://veri/milli.json")
		var j = JsonOku.metin(f) if f != "" else null
		_mk_aday = j.get("aday", {}) if j is Dictionary else {"_": []}
	return _mk_aday.get(str(mk.get("u", "")), []) if mk_var() else []
func mk_takim() -> Dictionary:
	var li := _lig_i("mt")
	for t in veri.ligler[li].takimlar:
		if str(t.id) == str(mk.get("u", "")): return t
	return {}
func mk_yil() -> int: return 2026 + 2 * (int(mk.get("d", 1)) - 1)
func mk_kadro() -> Array: return mk.get("kadro", [])
func mk_guven() -> int: return clampi(int(mk.get("gv", 60)), 0, 100)

func mk_kaydet() -> void:
	if kariyer_kilit: return
	if mk.is_empty():
		Kariyer.kayit_sil(MILLI_KAYIT)
		return
	Kariyer.kayit_yaz(MILLI_KAYIT, mk)
func mk_yukle(yer := MILLI_KAYIT) -> void:
	mk = {}
	var j = Kariyer.kayit_oku(yer)
	if j is Dictionary and j.has("u"): mk = j
	if mk_var() and mk_takim().is_empty(): mk = {}   # bu ülke artık ilk 32'de değil
	if mk_var(): _mk_uygula()
	if mk_var() and str(mk.faz) in ["hazirlik", "turnuva"] and (not kupa_var() or str(kupa.get("id", "")) != "mil"): mk.faz = "cagri"   # kupa kaydı kayıp: kadroya dön

func mk_basla(u: String) -> void:
	mk = {"u": u, "d": 1, "gv": 60, "faz": "cagri", "kadro": [], "hz": [], "tarih": [], "y": 0}
	kupa = {}; kupa_kaydet()
	mk.kadro = mk_yardimci(); _mk_uygula(); mk_sec = 0
	mesaj = _hb("%s Futbol Federasyonu ile anlaştın. Önce kadroyu açıkla: yardımcın %d kişilik bir liste hazırladı.", "You have agreed terms with the %s federation. First, name your squad: your assistant has drafted a list of %d.") % [str(mk_takim().ad), MK_KADRO]
	mk_kaydet()

func mk_yardimci() -> Array:   # yardımcının 23'ü: en iyi 3 kaleci + en iyi 20 saha oyuncusu (mevkiler dengeli: en az 7 savunmacı, 6 orta saha, 4 forvet)
	var A := mk_adaylar()
	var kl: Array = A.filter(func(x): return str(x[1]) == "KL").slice(0, 3)
	var grup := {"D": ["SĞB", "STP", "SLB"], "O": ["DOS", "MOS", "SĞO", "SLO", "OOS"], "F": ["SĞK", "SLK", "SF"]}
	var en_az := {"D": 7, "O": 6, "F": 4}
	var saha: Array = []
	for g in grup:
		saha.append_array(A.filter(func(x): return (grup[g] as Array).has(str(x[1])) and not saha.has(x)).slice(0, en_az[g]))
	for x in A:
		if saha.size() >= MK_KADRO - kl.size(): break
		if str(x[1]) != "KL" and not saha.has(x): saha.append(x)
	return (kl + saha).map(func(x): return str(x[0]))

func mk_cagir(i: int) -> void:   # çağır / çıkar
	var A := mk_adaylar()
	if i < 0 or i >= A.size(): return
	var ad := str(A[i][0]); var K: Array = mk.kadro
	if K.has(ad): K.erase(ad); mesaj = _hb("%s listeden çıkarıldı (%d/%d).", "%s left out (%d/%d).") % [ad, K.size(), MK_KADRO]
	elif K.size() >= MK_KADRO: mesaj = _hb("Liste dolu (%d). Önce birini çıkar.", "The squad is full (%d). Leave someone out first.") % MK_KADRO
	else: K.append(ad); mesaj = _hb("%s çağrıldı (%d/%d).", "%s called up (%d/%d).") % [ad, K.size(), MK_KADRO]
	mk_kaydet()

func mk_kadro_eksik() -> String:   # açıklanabilir mi: boşsa uygun
	var K := mk_kadro()
	var A := mk_adaylar()
	var kl := A.filter(func(x): return K.has(str(x[0])) and str(x[1]) == "KL").size()
	if K.size() != MK_KADRO: return _hb("Kadro %d kişi olmalı (şimdi %d).", "The squad must be %d (now %d).") % [MK_KADRO, K.size()]
	if kl < 3: return _hb("En az 3 kaleci gerekli (şimdi %d).", "At least 3 goalkeepers needed (now %d).") % kl
	return ""

# çağrılan kadro milli takımın Taktik havuzuna yazılır (3B maç ve kadro); simülasyon gücü kadronun ilk 11'inden
func _mk_uygula() -> void:
	var t := mk_takim()
	if t.is_empty(): return
	var k := "mt:" + str(t.id)
	Taktik.yukle()
	if not _mt_orj.has(k): _mt_orj[k] = [(Taktik.V.havuz.get(k, []) as Array).duplicate(true), float(t.str)]
	var orj: Array = _mt_orj[k][0]
	var no := {}
	for h in orj: no[str(h[1])] = int(h[0])
	var kul := {}
	var H: Array = []
	for x in mk_adaylar():
		if not mk_kadro().has(str(x[0])): continue
		var n := int(no.get(str(x[0]), 0))
		if n > 0 and not kul.has(n): kul[n] = true; H.append([n, str(x[0]), str(x[1]), str(x[2]), float(x[3])])
		else: H.append([0, str(x[0]), str(x[1]), str(x[2]), float(x[3])])
	for h in H:   # numarası olmayanlara boş numara (kaleci 1, 12, 23 önce)
		if int(h[0]) > 0: continue
		var adaylar: Array = ([1, 12, 23] if str(h[2]) == "KL" else []) + range(2, 27)
		for n in adaylar:
			if not kul.has(n): h[0] = n; kul[n] = true; break
	if H.size() >= 14: Taktik.V.havuz[k] = H
	var once := _ilk11_ort(orj); var simdi := _ilk11_ort(H)
	t.str = clampf(float(_mt_orj[k][1]) + (simdi - once) / 6.0, 3.0, 10.0)

static func _ilk11_ort(H: Array) -> float:
	var kl: Array = H.filter(func(h): return str(h[2]) == "KL").map(func(h): return float(h[4]))
	var sa: Array = H.filter(func(h): return str(h[2]) != "KL").map(func(h): return float(h[4]))
	kl.sort(); kl.reverse(); sa.sort(); sa.reverse()
	var L: Array = kl.slice(0, 1) + sa.slice(0, 10)
	var t := 0.0
	for c in L: t += c
	return t / maxf(1.0, L.size())

func _mk_geri() -> void:   # bütün milli takımlar veri dosyasındaki kadro ve güce döner
	var li := _lig_i("mt")
	for k in _mt_orj:
		Taktik.V.havuz[k] = (_mt_orj[k][0] as Array).duplicate(true)
		for t in veri.ligler[li].takimlar:
			if "mt:" + str(t.id) == k: t.str = _mt_orj[k][1]
	_mt_orj.clear()

func mk_acikla() -> void:   # kadro açıklandı → kura → hazırlık maçları
	var e := mk_kadro_eksik()
	if e != "": mesaj = e; return
	_mk_uygula()
	var ben := ["mt", str(mk.u)]
	kupa_basla("mil", ben)
	mk.faz = "hazirlik"; mk.hz = []
	var R := _mk_rakipler()
	for r in R: mk.hz.append({"rk": r, "s": []})
	mesaj = _hb("Kadro açıklandı. Kura çekildi; turnuvadan önce üç hazırlık maçı var.", "Squad announced. The draw is made; three warm-up games before the tournament.")
	mk_kaydet()

func _mk_rakipler() -> Array:   # hazırlık rakipleri: grubumuzda olmayan, güce yakın üç milli takım
	var li := _lig_i("mt")
	var ben := mk_takim(); var grup_ids := {}
	if kupa.has("gruplar"):
		for G in kupa.gruplar:
			if (G as Array).any(func(x): return _ayni(x, ["mt", str(mk.u)])):
				for x in G: grup_ids[str(x[1])] = true
	var L: Array = (veri.ligler[li].takimlar as Array).filter(func(t): return str(t.id) != str(mk.u) and not grup_ids.has(str(t.id)))
	L.sort_custom(func(a, b): return absf(float(a.str) - float(ben.str)) < absf(float(b.str) - float(ben.str)))
	var r: Array = L.slice(0, 6).map(func(t): return str(t.id))
	var rng := RandomNumberGenerator.new(); rng.seed = hash(str(mk.u) + str(mk.d))
	for i in range(r.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1); var x = r[i]; r[i] = r[j]; r[j] = x
	return r.slice(0, MK_HAZIRLIK)

func _mk_hazirlik_mac():   # sıradaki hazırlık maçı (kupa motorunun maç sözlüğü biçiminde)
	if not mk_var() or str(mk.faz) != "hazirlik": return null
	for h in mk.hz:
		if (h.s as Array).is_empty(): return {"a": ["mt", str(mk.u)], "b": ["mt", str(h.rk)], "s": [], "hz": true}
	return null

func _mk_hazirlik_sonuc(a: int, b: int) -> String:
	for h in mk.hz:
		if not (h.s as Array).is_empty(): continue
		h.s = [a, b]
		var R := kupa_takim(["mt", str(h.rk)])
		var bek := clampf(.5 + (float(mk_takim().str) - float(R.get("str", 6))) * .12, .1, .9)   # beklenen puan oranı
		var p := 1.0 if a > b else (.5 if a == b else 0.0)
		mk.gv = clampi(mk_guven() + roundi((p - bek) * 8.0), 0, 100)
		break
	var kalan := (mk.hz as Array).filter(func(h): return (h.s as Array).is_empty()).size()
	if kalan == 0:
		mk.faz = "turnuva"
	mk_kaydet()
	var t := _hb("Hazırlık maçı: %s %d-%d %s.", "Friendly: %s %d-%d %s.") % [str(mk_takim().ad), a, b, str(kupa_takim(["mt", str(mk.hz[MK_HAZIRLIK - 1 - kalan].rk)]).ad)]
	return t + (_hb("  Hazırlık bitti; sıra turnuvada.", "  Warm-ups over; on to the tournament.") if kalan == 0 else "")

func mk_seviye() -> int:   # turnuvada ulaşılan: 0 grupta elendi, 1 Son 16, 2 çeyrek, 3 yarı, 4 final, 5 şampiyon
	if kupa_kazandi(): return 5
	var ben := ["mt", str(mk.u)]
	var s := 0
	for i in (kupa.get("esle", []) as Array).size():
		for m in kupa.esle[i]:
			if _ayni(m.a, ben) or _ayni(m.b, ben): s = i + 1
	return s
func mk_beklenen() -> float:   # güç sırasına göre beklenen seviye (MK_SEVIYE sırası)
	var li := _lig_i("mt")
	var r := 1
	for t in veri.ligler[li].takimlar:
		if str(t.id) != str(mk.u) and float(t.str) > float(mk_takim().str): r += 1
	return 3.0 if r <= 4 else (2.0 if r <= 8 else (1.0 if r <= 16 else 0.0))   # ilk 4 yarı final, ilk 8 çeyrek, ilk 16 Son 16, gerisi grup
const MK_SEVIYE := ["Grupta elendi", "Son 16", "Çeyrek final", "Yarı final", "Final", "Şampiyon"]

func _mk_kontrol() -> void:   # turnuva bitti mi → dönem sonu
	if not mk_var() or str(mk.faz) != "turnuva" or not kupa_var() or not (kupa.bitti or kupa.elendi): return
	if not kupa.bitti: return
	var sv := mk_seviye(); var bk := mk_beklenen()
	var gv0 := mk_guven()
	mk.gv = clampi(gv0 + roundi((sv - bk) * 12.0) + (8 if sv == 5 else 0), 0, 100)
	(mk.tarih as Array).append({"d": int(mk.d), "y": mk_yil(), "sv": sv, "bk": bk, "gv": mk_guven(), "hz": (mk.hz as Array).map(func(h): return h.s)})
	mk.faz = "son"
	mk.teklif = _mk_teklifler()
	var yorum := _hb("Federasyon memnun; görev sürüyor.", "The federation is pleased; you stay on.") if mk_guven() >= 50 else (_hb("Federasyon kararsız; bir dönem daha şans verdi.", "The federation is unsure but gives you another cycle.") if mk_guven() >= 30 else _hb("Federasyon görevine son verdi.", "The federation has dismissed you."))
	mesaj = _hb("%d Milletler Kupası: %s (beklenen: %s). Federasyonun güveni %s. %s", "%d Nations Cup: %s (expected: %s). Federation trust %s. %s") % [mk_yil(), Dil.cevir(MK_SEVIYE[sv]) if Dil.en else MK_SEVIYE[sv], Dil.cevir(MK_SEVIYE[clampi(roundi(bk), 0, 5)]) if Dil.en else MK_SEVIYE[clampi(roundi(bk), 0, 5)], yuzde(mk_guven()), yorum]
	mk_kaydet()

func _mk_teklifler() -> Dictionary:   # dönem sonu: başka federasyon (kovulunca ya da çok başarılıysa daha güçlü ülke) ve kulüp (itibara göre)
	var li := _lig_i("mt")
	var ben := mk_takim()
	var itibar := mk_guven() / 100.0 * .6 + mk_seviye() / 5.0 * .4
	var r := {}
	var L: Array = (veri.ligler[li].takimlar as Array).filter(func(t): return str(t.id) != str(mk.u))
	L.sort_custom(func(a, b): return float(a.str) > float(b.str))
	var hedef := float(ben.str) + (1.5 if itibar >= .75 else (-1.5 if mk_guven() < 30 else 0.0))
	var en = null
	for t in L:
		if en == null or absf(float(t.str) - hedef) < absf(float(en.str) - hedef): en = t
	if en != null and (mk_guven() < 30 or itibar >= .75): r.fed = str(en.id)
	# kulüp: ülkenin kendi ligi (varsa), yoksa itibarı benzer bir Avrupa ligi; itibar yüksekse üst sıralardan
	var kl := _lig_i(str(mk.u))
	if kl < 0:
		var tum: Array = range(veri.ligler.size()).filter(func(i): return str(veri.ligler[i].get("kita", "")) == "Avrupa" and not veri.ligler[i].has("ust"))
		kl = tum[posmod(hash(str(mk.u) + str(mk.d)), tum.size())] if not tum.is_empty() else 0
	var T: Array = range((veri.ligler[kl].takimlar as Array).size())
	T.sort_custom(func(a, b): return float(veri.ligler[kl].takimlar[a].str) > float(veri.ligler[kl].takimlar[b].str))
	r.klup = [kl, T[clampi(roundi((1.0 - itibar) * (T.size() - 1)), 0, T.size() - 1)]]
	return r

func mk_yeni_donem() -> void:
	mk.d = int(mk.d) + 1; mk.faz = "cagri"; mk.hz = []; mk.erase("teklif")
	kupa = {}; kupa_kaydet()
	mesaj = _hb("%d dönemi başladı. Kadroyu gözden geçir ve açıkla.", "The %d cycle begins. Review and announce your squad.") % mk_yil()
	mk_kaydet()

func mk_fed_kabul() -> void:
	var u := str(mk.teklif.get("fed", ""))
	if u == "": return
	var tarih: Array = mk.get("tarih", [])
	_mk_geri()
	mk_basla(u)
	mk.tarih = tarih
	mk_kaydet()

func mk_klup_kabul() -> void:   # milli görev biter, kulüp kariyeri başlar (kulüp kariyeri yoksa)
	var k: Array = mk.get("teklif", {}).get("klup", [])
	if k.size() != 2 or var_mi(): return
	mk_birak()
	kur_lig = int(k[0]); kur_takim = int(k[1])
	yeni_sezon(kur_lig, kur_takim); gorunum = "kamp"; kamp_sec = 1
	kip = "lig"
	mesaj = _hb("%s ile anlaştın. Hazırlık kampı seni bekliyor.", "You have signed with %s. Pre-season camp awaits.") % str(takim(biz()).ad)

func mk_birak() -> void:
	_mk_geri()
	mk = {}; mk_kaydet()
	kupa = {}; kupa_kaydet()

func mk_satirlari() -> Array:
	var r: Array = []
	var kilit := TamSurum.kilit_var()
	if kilit: r = ["TAM SÜRÜM", "Satın alımı geri yükle"]
	match str(mk.faz):
		"cagri":
			if not kilit: r.append("KADROYU AÇIKLA")
			r.append_array(["Aday", "Çağır / Çıkar", "Yardımcı seçsin"])
		"hazirlik", "turnuva":
			if not kilit and kupa_benim_mac() != null: r.append_array(["MAÇA ÇIK", "Maçı simüle et"])
		"son":
			if mk_guven() >= 30: r.append("YENİ DÖNEM")
			if str(mk.get("teklif", {}).get("fed", "")) != "": r.append("Federasyon teklifi")
			if not var_mi() and (mk.get("teklif", {}).get("klup", []) as Array).size() == 2: r.append("Kulüp teklifi")
	if son_rapor != "" and str(mk.faz) != "cagri": r.append("Maç raporu")
	r.append_array(["Görevi bırak", "Lige dön", "Ana menü"])
	return r

func mk_satir_metni(s: String, sec: bool) -> String:
	var ok := ("»  " if sec else "")
	var A := mk_adaylar()
	match s:
		"KADROYU AÇIKLA": return ok + _hb("KADROYU AÇIKLA  ·  %d/%d", "ANNOUNCE SQUAD  ·  %d/%d") % [mk_kadro().size(), MK_KADRO]
		"Aday":
			if A.is_empty(): return s
			var x: Array = A[posmod(mk_sec, A.size())]
			return ("‹  " if sec else "") + "%s:  %s · %s · %d%s" % [_hb("Aday", "Player"), str(x[0]), mevki_adi(str(x[1])), yetenek(float(x[3])), "  ✓" if mk_kadro().has(str(x[0])) else ""] + ("  ›" if sec else "")
		"Çağır / Çıkar":
			if A.is_empty(): return ok + s
			return ok + (_hb("Listeden çıkar", "Leave out") if mk_kadro().has(str(A[posmod(mk_sec, A.size())][0])) else _hb("Kadroya çağır", "Call up"))
		"YENİ DÖNEM": return ok + _hb("YENİ DÖNEM  ·  %d", "NEXT CYCLE  ·  %d") % (mk_yil() + 2)
		"Federasyon teklifi": return ok + _hb("Federasyon teklifi:  %s", "Federation offer:  %s") % str(kupa_takim(["mt", str(mk.teklif.fed)]).get("ad", "?"))
		"Kulüp teklifi":
			var k: Array = mk.teklif.klup
			return ok + _hb("Kulüp teklifi:  %s (%s)", "Club offer:  %s (%s)") % [str(veri.ligler[int(k[0])].takimlar[int(k[1])].ad), str(veri.ligler[int(k[0])].ad)]
		"MAÇA ÇIK":
			var m = kupa_benim_mac()
			var rk: Dictionary = kupa_takim(m.b if _ayni(m.a, kupa.ben) else m.a)
			return ok + "MAÇA ÇIK  ·  " + kupa_tur_adi(int(kupa.tur)) + "  ·  " + Dil.kisa(str(mk_takim().kisa)) + " - " + Dil.kisa(str(rk.kisa))
	return kupa_satir_metni(s, sec)

func mk_bas(s: String, i: int) -> String:
	if s in ["KADROYU AÇIKLA", "MAÇA ÇIK", "Maçı simüle et", "YENİ DÖNEM"] and TamSurum.kilit_var(): return ""
	match s:
		"KADROYU AÇIKLA": mk_acikla()
		"Aday": kay(i, 1)
		"Çağır / Çıkar": mk_cagir(posmod(mk_sec, maxi(1, mk_adaylar().size())))
		"Yardımcı seçsin": mk.kadro = mk_yardimci(); mk_kaydet(); mesaj = _hb("Yardımcın listeyi kurdu (%d).", "Your assistant picked the squad (%d).") % MK_KADRO
		"MAÇA ÇIK": return "kupa_mac"
		"Maçı simüle et": kupa_sim_mac()
		"YENİ DÖNEM": mk_yeni_donem()
		"Federasyon teklifi": mk_fed_kabul()
		"Kulüp teklifi": mk_klup_kabul()
		"Görevi bırak":
			var simdi := Time.get_ticks_msec() / 1000.0
			if simdi - _birak_onay > 4.0: _birak_onay = simdi; mesaj = _hb("Emin misin? Milli görev biter; bir kez daha bas", "Are you sure? Your national-team job ends; press again")
			else: _birak_onay = 0.0; mk_birak(); mesaj = ""
		_: return kupa_bas(s, i)
	return ""

func mk_ozet() -> String:
	var t := mk_takim()
	var s := _hb("%s milli takımı · %d dönemi · federasyonun güveni %s", "%s national team · %d cycle · federation trust %s") % [str(t.ad), mk_yil(), yuzde(mk_guven())]
	match str(mk.faz):
		"cagri": s += _hb("\nKadro çağrısı: %d/%d. 3 kaleci, ülkenin kulübü olan en iyi 46 oyuncusundan seçilir.", "\nCall-up: %d/%d. Pick 3 goalkeepers; candidates are the country's best 46 players with clubs.") % [mk_kadro().size(), MK_KADRO]
		"hazirlik": s += _hb("\nHazırlık maçları: %d/%d oynandı.", "\nFriendlies: %d/%d played.") % [(mk.hz as Array).filter(func(h): return not (h.s as Array).is_empty()).size(), MK_HAZIRLIK]
		"son": s += "\n" + mesaj
	return s

# sol panel: çağrı listesi [seçili mi, çağrıldı mı, ad, mevki, kulüp, yetenek, yaş]
func mk_aday_satirlari() -> Array:
	var r: Array = []
	var A := mk_adaylar()
	for i in A.size():
		var x: Array = A[i]
		r.append([i == posmod(mk_sec, maxi(1, A.size())), mk_kadro().has(str(x[0])), str(x[0]), mevki_adi(str(x[1])), str(x[4]), yetenek(float(x[3])), int(x[5])])
	return r
# hazırlık maçları satırları: [rakip, skor ya da "–"]
func mk_hazirlik_satirlari() -> Array:
	return (mk.get("hz", []) as Array).map(func(h): return [str(kupa_takim(["mt", str(h.rk)]).get("ad", "?")), "–" if (h.s as Array).is_empty() else "%d-%d" % [int(h.s[0]), int(h.s[1])]])
# dönem dönem: [yıl, sonuç, güven]
func mk_tarih_satirlari() -> Array:
	return (mk.get("tarih", []) as Array).map(func(x): return [int(x.y), MK_SEVIYE[clampi(int(x.sv), 0, 5)], int(x.gv)])

# eşleşme satırları (ekran ve VR): her tur için [tur adı, [[ev, skor, dep, biz mi, kazanan 0/1/-1], ...]] (son tur önce)
func kupa_turlari() -> Array:
	var out := []
	for i in range((kupa.esle as Array).size() - 1, -1, -1):
		var sat := []
		for m in kupa.esle[i]:
			var s: Array = m.s
			var sk := "–" if s.is_empty() else ("%d-%d" % [int(s[0]), int(s[1])] + ((" (p %d-%d)" % [int(s[2]), int(s[3])]) if int(s[0]) == int(s[1]) else ""))
			var w = kupa_kazanan(m)
			sat.append([str(kupa_takim(m.a).get("ad", "?")), sk, str(kupa_takim(m.b).get("ad", "?")), _ayni(m.a, kupa.ben) or _ayni(m.b, kupa.ben), -1 if w == null else (0 if _ayni(w, m.a) else 1)])
		out.append([kupa_tur_adi(i), sat])
	return out

func kupa_ozet() -> String:
	if mk_var(): return mk_ozet()
	if not kupa_var():
		if bool(KUPALAR[kur_kupa].get("grup", false)): return "32 milli takım, 8 grup. Grubunda ilk iki olan Son 16'ya çıkar; sonrası tek maçlık eleme, berabere biterse penaltılar."
		return "Kupanı ve kulübünü seç. Tek maçlık eleme; berabere biterse penaltılar. Kazanan bir sonraki tura çıkar."
	var K := kupa_tanim(kupa.id); var ben: Dictionary = kupa_takim(kupa.ben)
	if kupa.bitti:
		var gk := kupa_gol_krali_metni()
		gk = ("\nGol kralı: " + gk) if gk != "" else ""
		var ko := kupa_karne_en_iyi()
		gk += ("\nKupanın oyuncusu: %s (%.1f)" % [ko[0], ko[1]]) if not ko.is_empty() else ""
		if kupa_kazandi(): return "ŞAMPİYONSUN!  " + str(ben.ad) + " · " + K.ad + gk
		var f: Array = kupa.esle[(kupa.esle as Array).size() - 1]
		return K.ad + " bitti · Şampiyon: " + str(kupa_takim(kupa_kazanan(f[0])).get("ad", "?")) + gk
	if kupa.elendi:
		var ko := kupa_karne_en_iyi()
		return str(ben.ad) + " elendi." + (("\nKupanın oyuncusu: %s (%.1f)" % [ko[0], ko[1]]) if not ko.is_empty() else "")
	if grupta():
		var T := grup_tablosu(grubum()); var s := 0
		for k in T.size():
			if _ayni(T[k].t, kupa.ben): s = k + 1
		return K.ad + " · Grup " + GRUP_HARF[grubum()] + " (%d/3) · " % (int(kupa.gtur) + 1) + str(ben.ad) + " %d. (%d puan)" % [s, int(T[s - 1].P)]
	return K.ad + " · " + kupa_tur_adi(int(kupa.tur)) + " · " + str(ben.ad)

# ---------- kupa gol krallığı (0.10.7) ----------
# kupa.goller: "lig|kulüp|oyuncu" → gol. Simüle maçlarda goller kadroya mevkiye göre paylaştırılır (lig gibi);
# kullanıcının maçında motorun gol olayları yazılır. Penaltı atışları sayılmaz.
var _kupa_golcu := {}
func _kupa_golculer(x: Array) -> Array:
	var k := str(x[0]) + "|" + str(x[1])
	if not _kupa_golcu.has(k):
		var t := kupa_takim(x)
		_kupa_golcu[k] = [] if t.is_empty() else _golcu_listesi(Taktik.kadro_kur(t, str(x[0]), "", [], [], false))
	return _kupa_golcu[k]

func _kupa_gol_yaz(x: Array, ad: String, n := 1) -> void:
	if not kupa.has("goller"): kupa.goller = {}
	var k := str(x[0]) + "|" + str(x[1]) + "|" + ad
	kupa.goller[k] = int(kupa.goller.get(k, 0)) + n

func _kupa_gol_dagit(x: Array, n: int) -> void:
	var G := _kupa_golculer(x)
	if G.is_empty(): return
	var top := 0.0
	for g in G: top += float(g[1])
	for _k in n:
		var r := _krng.randf() * top
		for g in G:
			r -= float(g[1])
			if r <= 0.0: _kupa_gol_yaz(x, str(g[0])); break

func _kupa_gol_mac(m: Dictionary) -> void:
	var s: Array = m.s
	if s.size() < 2: return
	_kupa_gol_dagit(m.a, int(s[0])); _kupa_gol_dagit(m.b, int(s[1]))

# kullanıcının maçı: motorun gol olayları (team 0 = biz); olay yoksa simüle maç gibi paylaştır
func _kupa_gol_biz(m: Dictionary, g_biz: int, g_rakip: int, golcuk: Array) -> void:
	var rk: Array = m.b if _ayni(m.a, kupa.ben) else m.a
	if golcuk.is_empty():
		_kupa_gol_dagit(kupa.ben, g_biz); _kupa_gol_dagit(rk, g_rakip); return
	for e in golcuk:
		var ad := str(e.get("n", ""))
		if ad == "" or ad.begins_with("Kendi kalesine"): continue
		_kupa_gol_yaz(kupa.ben if int(e.get("team", 0)) == 0 else rk, ad)

# [sıra, oyuncu, kulüp kısa adı, kulüp, gol, biz mi] — eşit golde aynı sıra
func kupa_gol_krallari(n := 10) -> Array:
	var L: Array = []
	if not kupa_var(): return L
	for k in kupa.get("goller", {}):
		var p := (k as String).split("|", true, 2)
		if p.size() < 3: continue
		L.append([[p[0], p[1]], p[2], int(kupa.goller[k])])
	L.sort_custom(func(a, b): return a[2] > b[2] if a[2] != b[2] else a[1] < b[1])
	var r: Array = []
	var sira := 0
	for k in mini(n, L.size()):
		if k == 0 or L[k][2] != L[k - 1][2]: sira = k + 1
		var t := kupa_takim(L[k][0])
		r.append([sira, L[k][1], Dil.kisa(str(t.get("kisa", "?"))), str(t.get("ad", "?")), L[k][2], _ayni(L[k][0], kupa.ben)])
	return r

func kupa_gol_krali_metni() -> String:
	var g := kupa_gol_krallari(1)
	if g.is_empty(): return ""
	return "%s (%s) %d" % [g[0][1], g[0][2], g[0][4]]

# ---------- kupa karnesi (0.10.11): kupada oynadığımız maçlarda oyuncularımızın maç · gol · asist · not ortalaması ----------
# kupa.oyn: ad → [maç, asist, not toplamı ×10]; yalnız kullanıcının oynadığı kupa maçlarından. Kupa silinince (Verilerimi sil dahil) gider.
func _kupa_karne_yaz(oyuncular: Array) -> void:
	if not kupa_var(): return
	if not kupa.has("oyn"): kupa.oyn = {}
	for o in oyuncular:
		var ad := str(o.get("n", ""))
		if ad == "": continue
		var k: Array = kupa.oyn.get(ad, [0, 0, 0])
		kupa.oyn[ad] = [int(k[0]) + 1, int(k[1]) + int(o.get("a", 0)), int(k[2]) + roundi(float(o.get("not_", 6.0)) * 10.0)]

# [[oyuncu, maç, gol, asist, ortalama not], ...] — nota göre (eşitse maça, sonra ada göre)
func kupa_karne() -> Array:
	var L: Array = []
	if not kupa_var(): return L
	for ad in kupa.get("oyn", {}):
		var k: Array = kupa.oyn[ad]
		if int(k[0]) <= 0: continue
		var gk := str(kupa.ben[0]) + "|" + str(kupa.ben[1]) + "|" + str(ad)
		L.append([str(ad), int(k[0]), int(kupa.get("goller", {}).get(gk, 0)), int(k[1]), float(k[2]) / 10.0 / int(k[0])])
	L.sort_custom(func(a, b): return a[4] > b[4] if absf(a[4] - b[4]) > .001 else (a[1] > b[1] if a[1] != b[1] else a[0] < b[0]))
	return L

# kupanın oyuncusu: en yüksek ortalama (en az 2 maç, yoksa en az 1) → [ad, ortalama, maç] ya da []
func kupa_karne_en_iyi() -> Array:
	var L := kupa_karne()
	for alt in [2, 1]:
		for r in L:
			if r[1] >= alt: return [r[0], r[4], r[1]]
	return []

# ---------- altyapı (0.17.0): FM'deki gençlik akademisi ve Champion Battle Manager'daki altyapıcı başkanın karşılığı ----------
# Her sezon başında altyapıdan 3 genç (altyapıcı başkanda 4) gelir: yaş 16–17, bugünkü yetenek düşük, potansiyeli kulübün
# gücüne göre (kimi zaman bir cevher). Gençler her hafta potansiyellerine doğru gelişir: A takımdakiler daha hızlı,
# Yoğun antrenmanda daha hızlı, Dinlenme haftasında yavaş; 3B maçta forma giyen genç ayrıca kazanır. Yazın da gelişirler.
# Kullanıcı Altyapı görünümünde "A takıma al" ile genci kadroya katar: asistan onu da havuzda görür (Taktik.kadro_kur ek),
# yeteneği yetince ilk 11'e girer; 3B maçta oynar, gücü simüle maça yansır. A takıma alınmayan genç 19 yaşında ayrılır.
# Altyapıcı başkan genç oyuncuya şans verilmesini sever: bu sezon A takıma alınan her genç yönetim güvenine +2 (en çok +6).
# Adlar kurmacadır (gerçek veri yok): ligin türetilmiş soyadlarından hece karışımı. Kayıt d.alt, d.altg (km3-lig.json; Verilerimi sil siler).
const ALT_MEVKI := [["KL", .6], ["STP", 1.3], ["SĞB", .8], ["SLB", .8], ["DOS", .9], ["MOS", 1.1], ["OOS", .9], ["SĞK", .8], ["SLK", .8], ["SF", 1.2]]
const ALT_YAS_SINIR := 19
var alt_sec := 0
var _alt_on := {}

func altyapi() -> Array: return d.get("alt", []) if var_mi() else []
func altyapi_adaylar() -> Array: return altyapi().filter(func(g): return not bool(g.a))
func altyapi_a_takim() -> Array: return altyapi().filter(func(g): return bool(g.a))
func altyapi_ek() -> Array:   # Taktik havuzuna eklenecekler: [no, ad, mevki, "", ca]
	var r: Array = []
	for g in altyapi_a_takim(): r.append([int(g.no), str(g.n), str(g.m), "", snappedf(float(g.ca), 1.0)])
	return r
func altyapi_etki() -> float:   # gençlerin A takıma katkısı: ilk 11'e girdilerse güç farkı (≥ 0)
	if altyapi_a_takim().is_empty(): return 0.0
	var anahtar := "%d|%d|%s|%s|%s" % [int(d.lig), biz(), diz, str(kadro_ek()), str(giden_adlar())]
	if _alt_on.get("a", "") != anahtar:
		var tam := float(Taktik.kadro_kur(takim(biz()), str(lig_veri().id), diz, giden_adlar(), kadro_ek()).get("guc", 0.0))
		var yok := float(Taktik.kadro_kur(takim(biz()), str(lig_veri().id), diz, giden_adlar(), transfer_ek()).get("guc", 0.0))   # 0.18.0: transferler taban güçte
		_alt_on = {"a": anahtar, "e": maxf(0.0, tam - yok)}
	return float(_alt_on.e)
func potansiyel_yildiz(pot: float) -> String:   # kulübün gücüne göre (FM'deki gibi): 5 yıldız = takımın yıldızı olabilir
	var g := float(d.guc[biz()]) if var_mi() and (d.get("guc", []) as Array).size() > biz() else 90.0
	var o := pot / maxf(1.0, g)
	var n := 5 if o >= 1.25 else (4 if o >= 1.1 else (3 if o >= .95 else (2 if o >= .82 else 1)))
	return "★".repeat(n) + "☆".repeat(5 - n)

func _genc_ad(rng: RandomNumberGenerator) -> String:
	Taktik.yukle()
	var lid := str(lig_veri().id) + ":"
	var S: Array = []
	for k in Taktik.V.havuz:
		if not (k as String).begins_with(lid): continue
		for h in Taktik.V.havuz[k]:
			var p := str(h[1]).split(". ", true, 1)
			if p.size() == 2 and p[1].length() >= 4 and not " " in p[1]: S.append(p[1])
	var var_olan := {}
	for g in altyapi(): var_olan[str(g.n)] = true
	for _i in 40:
		var a: String = S[rng.randi() % S.size()] if not S.is_empty() else "Yılmaz"
		var b: String = S[rng.randi() % S.size()] if not S.is_empty() else "Demir"
		var soy := a.left(maxi(2, a.length() / 2)) + b.substr(b.length() / 2)
		var ad := "%s. %s" % ["ABCDEFGHIKLMNOPRSTUVYZ"[rng.randi() % 22], soy.capitalize() if soy.to_lower() == soy else soy]
		if not var_olan.has(ad) and soy.length() >= 5 and _okunur(soy): return ad
	return "K. Genç%d" % (rng.randi() % 90 + 10)

static func _okunur(s: String) -> bool:   # üç ünsüz yan yana ya da aynı harf üç kez yok; en az iki ünlü
	var u := 0; var sesli := 0
	for ch in s.to_lower():
		if ch in "aeıioöuüáéíóúàèìòùâêîôûãõäëïy":
			u = 0; sesli += 1
		else:
			u += 1
			if u >= 3: return false
	return sesli >= 2

func _genc_no(kullanilan: Dictionary) -> int:
	for n in range(30, 99):
		if not kullanilan.has(n): return n
	return 99

func _altyapi_gelir() -> void:   # sezonun gençleri (d.alt'a eklenir, d.altg'ye haber)
	var rng := RandomNumberGenerator.new(); rng.seed = hash("%s|%d|%d|%d" % [str(lig_veri().id), biz(), int(d.get("sezon", 1)), Time.get_ticks_usec()])
	var g := float(d.guc[biz()]) if (d.get("guc", []) as Array).size() > biz() else 90.0
	var alti: bool = baskan()[1] == TARZ.altyapici
	var kul := {}
	Taktik.yukle()
	for h in Taktik.V.havuz.get(_hk(takim(biz()), str(lig_veri().id)), []): kul[int(h[0])] = true
	for x in altyapi(): kul[int(x.no)] = true
	var gelen: Array = []
	for _i in (4 if alti else 3) + mini(1, akademi()):   # 0.20.0: akademi +1 genç
		var top := 0.0
		for m in ALT_MEVKI: top += float(m[1])
		var r := rng.randf() * top; var mv := "MOS"
		for m in ALT_MEVKI:
			r -= float(m[1]); if r <= 0.0: mv = str(m[0]); break
		var pot := g * (rng.randf_range(1.15, 1.4) if rng.randf() < .1 else rng.randf_range(.75, 1.15)) * (1.06 if alti else 1.0) * (1.0 + .04 * akademi())
		var no := _genc_no(kul); kul[no] = true
		var x := {"n": _genc_ad(rng), "m": mv, "yas": rng.randi_range(16, 17), "ca": snappedf(g * rng.randf_range(.5, .68), .1),
			"pot": snappedf(minf(190.0, pot), .1), "a": false, "no": no, "s": int(d.get("sezon", 1))}
		d.alt.append(x); gelen.append(x)
	if not d.has("altg"): d.altg = []
	d.altg.append([int(d.get("hafta", 0)), "gel", gelen.map(func(x): return str(x.n))])

func _altyapi_isle() -> void:   # haftanın sonunda: gelişim
	if altyapi().is_empty(): return
	var c: float = [1.0, 1.0, 1.0, 1.3, .7][antrenman()]
	var oynayan := {}
	for o in _karne_son: oynayan[str(o)] = true
	for g in altyapi():
		var hiz: float = (.016 if bool(g.a) else .007) * c + (.01 if oynayan.has(str(g.n)) else 0.0)
		g.ca = snappedf(minf(float(g.pot), float(g.ca) + (float(g.pot) - float(g.ca)) * hiz + .05), .1)
	_karne_son = []
var _karne_son: Array = []   # kullanıcının 3B maçında forma giyenler (kullanici_sonuc → _altyapi_isle)

func altyapi_yukselt(i: int) -> void:
	var A := altyapi_adaylar()
	if A.is_empty(): return
	var g: Dictionary = A[clampi(i, 0, A.size() - 1)]
	g.a = true; g.sw = int(d.hafta); g.as = int(d.sezon)   # 0.30.0: ilk profesyonel sözleşme
	if not d.has("altg"): d.altg = []
	d.altg.append([int(d.hafta), "yuk", [str(g.n)]])
	_kadro_on.clear(); _kadro_tam.clear(); _alt_on.clear()
	if (d.get("golcu", []) as Array).size() > biz(): d.golcu[biz()] = _golcu_listesi(_kadro(true))   # simüle maçta gol payı ilk 11'e göre
	alt_sec = 0
	mesaj = _hb("%s A takıma yükseldi.", "%s promoted to the first team.") % str(g.n)
	kaydet()

func _altyapi_devret(eski: Array) -> void:   # yeni sezon (yeni_sezon'dan sonra): yaş, yaz gelişimi, ayrılanlar, yeni gelenler
	var ayr: Array = []
	for g in eski:
		g.yas = int(g.yas) + 1
		g.ca = snappedf(minf(float(g.pot), float(g.ca) + (float(g.pot) - float(g.ca)) * (.16 if bool(g.a) else .1)), .1)
		g.erase("sw")
		if not bool(g.a) and int(g.yas) >= ALT_YAS_SINIR: ayr.append(str(g.n)); continue
		d.alt.append(g)
	if not ayr.is_empty(): d.altg.append([0, "ayr", ayr])
	_altyapi_gelir()
	_kadro_on.clear(); _kadro_tam.clear(); _alt_on.clear()
	if not altyapi_a_takim().is_empty(): d.golcu[biz()] = _golcu_listesi(_kadro(true))
	kaydet()

func altyapi_guven() -> float:
	if not var_mi() or baskan()[1] != TARZ.altyapici: return 0.0
	var n := 0
	for x in d.get("altg", []):
		if str(x[1]) == "yuk": n += 1
	return minf(6.0, 2.0 * n)

func altyapi_durum(ad: String) -> String:   # İlk 11 / Yedek / Kadro dışı / Altyapı
	var k := _kadro(true)
	for o in k.get("oy", []):
		if str(o.n) == ad: return "İlk 11"
	for o in k.get("yedek", []):
		if str(o.n) == ad: return "Yedek"
	return "Kadro dışı"

func altyapi_ozet() -> String:   # kulüp raporu: "5 genç · 2 A takımda · en umutlu: X ★★★★☆"
	var A := altyapi()
	if A.is_empty(): return "—"
	var en: Dictionary = A[0]
	for g in A:
		if float(g.pot) > float(en.pot): en = g
	return _hb("%d genç · %d A takımda · en umutlu: %s %s", "%d youngsters · %d in the first team · best prospect: %s %s") % [A.size(), altyapi_a_takim().size(), str(en.n), potansiyel_yildiz(float(en.pot))]

func altyapi_raporu() -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]
	var r: Array = []
	if not var_mi(): return r
	var bk := baskan()
	r.append(["b", "A TAKIMDAKİ GENÇLER", "", false])
	var AT := altyapi_a_takim()
	if AT.is_empty(): r.append(["n", _hb("Henüz A takımda genç yok. Altyapı görünümünde \"A takıma al\" ile bir gence şans ver.", "No youngsters in the first team yet. Give one a chance with \"Promote\" in this view."), "", false])
	for g in AT:
		r.append(["s", "%s · %s · %d" % [mevki_adi(str(g.m)), str(g.n), int(g.yas)], "%d  ·  %s  ·  %s" % [yetenek(float(g.ca)), potansiyel_yildiz(float(g.pot)), Dil.cevir(altyapi_durum(str(g.n))) if Dil.en else altyapi_durum(str(g.n))], true])
	r.append(["b", "ALTYAPI", "", false])
	var AD := altyapi_adaylar()
	if AD.is_empty(): r.append(["n", _hb("Altyapıda bekleyen genç kalmadı; yeni sezonda yenileri gelir.", "No youngsters left in the academy; new ones arrive next season."), "", false])
	for i in AD.size():
		var g: Dictionary = AD[i]
		r.append(["s", "%s · %s · %d" % [mevki_adi(str(g.m)), str(g.n), int(g.yas)], "%d  ·  %s" % [yetenek(float(g.ca)), potansiyel_yildiz(float(g.pot))], gorunum == "altyapi" and i == alt_sec])
	r.append(["b", "ALTYAPI ŞEFİNİN NOTU", "", false])
	r.append(["n", _hb("Sayı bugünkü yetenek, yıldızlar potansiyel. Gençler her hafta gelişir; A takımda, Yoğun antrenmanda ve forma giydikçe daha hızlı. A takıma alınmayan genç %d yaşında ayrılır.", "The number is current ability, the stars potential. Youngsters improve every week; faster in the first team, on Intensive training and when they play. Anyone not promoted leaves at %d.") % ALT_YAS_SINIR, "", false])
	if bk[1] == TARZ.altyapici: r.append(["n", _hb("Başkan %s altyapıcı: gence verilen her şans yönetimin güvenini artırır.", "Chairman %s champions youth: every chance given to a youngster lifts the board's confidence.") % str(bk[0]), "", false])
	return r

func altyapi_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan); olay d.hafta = h'de olduysa w = max(0, h − 1)
	var r: Array = []
	for x in d.get("altg", []):
		if maxi(0, int(x[0]) - 1) != w: continue
		var A: Array = x[2]
		match str(x[1]):
			"gel": r.append(_hb("Altyapıdan yeni yetenekler: %s.", "New academy intake: %s.") % ", ".join(A.map(func(a): return _genc_metin(str(a)))))
			"yuk":
				var t := _hb("%s A takıma yükseldi.", "%s promoted to the first team.") % _genc_metin(str(A[0]))
				if baskan()[1] == TARZ.altyapici: t += " " + _hb("Başkan %s memnun.", "Chairman %s is pleased.") % str(baskan()[0])
				r.append(t)
			"ayr": r.append(_hb("Altyapıdan ayrılan gençler: %s. Yolları açık olsun.", "Leaving the academy: %s. We wish them well.") % ", ".join(A))
	return r
func _genc_metin(ad: String) -> String:
	for g in altyapi():
		if str(g.n) == ad: return "%s (%d, %s, %s)" % [ad, int(g.yas), mevki_adi(str(g.m)), potansiyel_yildiz(float(g.pot))]
	return ad

# ---------- transfer (0.18.0): FM'deki transfer dönemi ve Champion Battle Manager'daki transfer pazarının lig karşılığı ----------
# İki dönem: yaz ve ara transfer, ülkenin gerçek kayıt dönemleriyle (G63, aşağıda TAKVIM/PENCERE). Gözlemci,
# ligin öteki kulüplerinin gerçek kadrolarından (türetilmiş adlar) ilk 11'imizi güçlendirecek oyuncuları listeler; her
# kulübün en iyi TR_KORUNAN oyuncusu satılık değildir. Bonservis bedeli oyuncunun yeteneği ve ligin büyüklüğüyle (LIG_OLCEK)
# hesaplanan bir modeldir, gerçek piyasa değeri değildir; kasadan ödenir, kasa yetmezse transfer olmaz (yönetim borçla
# transfere izin vermez). Dönem başına en çok TR_HAK transfer. Alınan oyuncu kadromuzda kalır (sonraki sezonlarda da),
# satan kulübün kadrosundan çıkar: iki kulübün gücü, gol payları ve maaş bütçemiz yeniden hesaplanır.
# Kayıt d.tr ([{n, m, y, ca, no, k, b, h, s}]: ad, mevki, yakın mevkiler, yetenek, forma no, satan kulüp, bedel, hafta, sezon)
# — user://km3-lig.json; Verilerimi sil / Ligi bırak siler.
const TR_HAK := 2
const TR_KORUNAN := 3
const TR_LISTE := 8
var tr_sec := 0
var _tr_on := {}

func transferler() -> Array: return d.get("tr", []) if var_mi() else []
func transfer_ek() -> Array:   # Taktik havuzuna eklenecekler: [no, ad, mevki, yakın, ca]
	var r: Array = []
	for x in transferler(): r.append([int(x.no), str(x.n), str(x.m), str(x.y), float(x.ca)])
	return r
func kadro_ek() -> Array: return transfer_ek() + altyapi_ek()   # kadromuza katılanlar: transferler + A takıma alınan gençler
func satilanlar(k: int) -> Array:   # k kulübünün bize sattığı oyuncular (kadrosundan çıkar)
	var r: Array = []
	var id := str(takim(k).id)
	for x in transferler():
		if _kid(x) == id: r.append(str(x.n))
	return r
func kulup_kadro(i: int) -> Dictionary:   # öteki kulüplerin kadrosu (bize satılanlar yok)
	return _kadro(true) if var_mi() and i == biz() else Taktik.kadro_kur(takim(i), str(lig_veri().id), "", satilanlar(i), alinanlar_ek(i))   # 0.19.0: bizden aldıkları var


# ---------- gerçek takvim ve kayıt dönemleri (G63; Champion Battle Manager 4.15.1'in karşılığı) ----------
# Lig haftaları gerçek sezon takvimine yayılır (başlangıç, bitiş, devre arası); transfer dönemleri ülkenin gerçek kayıt dönemleridir.
# Kaynaklar: Türkiye — TFF Yönetim Kurulu 2026-27 sezon planlaması (12 Mayıs 2026: 14 Ağustos 2026 – 23 Mayıs 2027, ilk yarı sonu
# 21 Aralık, ikinci yarı 15 Ocak); İngiltere — premierleague.com "Dates for 2026/27 Premier League season confirmed" (22 Ağustos 2026 –
# 30 Mayıs 2027). Öteki ligler: "tahmin" (son sezonların olağan takvimi). Kayıt dönemleri: FIFA TMS kayıt dönemleri, Champion Battle
# Manager verisiyle aynı (tr, en, es, it, de, fr, nl, be, pt, br, sa); listede olmayan ligler: "tahmin" (1 Temmuz – 1 Eylül, 2 Ocak – 1 Şubat).
# Kariyer sezon öncesinde başladığı için ilk haftadan önce yaz dönemi her ligde açıktır.
const TAKVIM := {   # lig: [başlangıç, bitiş, devre arası başı, devre arası sonu, kaynak]
	"tr": ["08-14", "05-23", "12-21", "01-15", "resmî fikstür 2026-27"], "en": ["08-22", "05-30", "", "", "resmî fikstür 2026/27"],
	"es": ["08-16", "05-23", "", "", "tahmin"], "it": ["08-23", "05-30", "", "", "tahmin"], "de": ["08-28", "05-22", "12-21", "01-08", "tahmin"],
	"fr": ["08-21", "05-22", "12-21", "01-02", "tahmin"], "pt": ["08-09", "05-16", "", "", "tahmin"], "nl": ["08-08", "05-16", "12-21", "01-10", "tahmin"],
	"be": ["07-24", "05-16", "", "", "tahmin"], "at": ["07-31", "05-23", "12-14", "02-06", "tahmin"], "gr": ["08-22", "05-16", "", "", "tahmin"],
	"sc": ["08-01", "05-16", "", "", "tahmin"], "br": ["04-11", "12-05", "", "", "tahmin"], "ar": ["01-24", "12-12", "", "", "tahmin"],
	"mx": ["07-10", "05-23", "12-14", "01-08", "tahmin"], "us": ["02-20", "10-17", "", "", "tahmin"], "co": ["01-23", "12-12", "", "", "tahmin"],
	"sa": ["08-20", "05-27", "", "", "tahmin"], "jp": ["02-19", "12-04", "", "", "tahmin"], "kr": ["02-27", "11-28", "", "", "tahmin"],
	"au": ["10-16", "04-30", "", "", "tahmin"], "qa": ["08-14", "05-01", "", "", "tahmin"], "cn": ["03-05", "11-07", "", "", "tahmin"],
	"ma": ["09-04", "06-05", "", "", "tahmin"], "eg": ["08-14", "06-04", "", "", "tahmin"], "dz": ["08-21", "06-04", "", "", "tahmin"],
	"tn": ["08-07", "05-21", "", "", "tahmin"], "za": ["08-07", "05-23", "", "", "tahmin"]}
const PENCERE := {   # FIFA TMS kayıt dönemleri: yaz, kış
	"tr": [["06-22", "09-04"], ["01-01", "02-05"]], "en": [["06-15", "08-31"], ["01-01", "02-01"]], "es": [["07-01", "09-01"], ["01-02", "02-02"]],
	"it": [["06-29", "09-01"], ["01-02", "02-02"]], "de": [["07-01", "08-31"], ["01-01", "02-02"]], "fr": [["07-01", "08-31"], ["01-01", "02-02"]],
	"nl": [["06-22", "09-02"], ["01-02", "02-02"]], "be": [["06-16", "09-07"], ["01-02", "02-02"]], "pt": [["07-01", "09-15"], ["01-02", "02-02"]],
	"br": [["07-20", "09-11"], ["01-02", "02-02"]], "sa": [["07-22", "10-06"], ["01-02", "02-02"]]}
const PENCERE_TAHMIN := [["07-01", "09-01"], ["01-02", "02-01"]]

func _tk_lig() -> String:   # takvim/kayıt dönemi için lig kimliği (2. lig üst ligin takvimini izler)
	var L := lig_veri()
	return str(L.get("ust", L.id))
static func _gun(yil: int, ag: String) -> int:   # "MM-DD" → gün sayısı (1970'ten)
	return int(Time.get_unix_time_from_datetime_dict({"year": yil, "month": int(ag.left(2)), "day": int(ag.right(2)), "hour": 12}) / 86400)
func _sezon_bas_gun() -> int:
	var T: Array = TAKVIM.get(_tk_lig(), ["08-15", "05-23", "", "", "tahmin"])
	var y := 2025 + int(d.get("sezon", 1)) + (0 if int(str(T[0]).left(2)) >= 7 else 1)
	return _gun(y, T[0])
func _ileri(bas: int, ag: String) -> int:   # bas gününden sonra (en çok bir yıl) gelen ilk "MM-DD"
	var y := int(Time.get_datetime_dict_from_unix_time(bas * 86400).year)
	var g := _gun(y, ag)
	while g < bas: y += 1; g = _gun(y, ag)
	return g
func hafta_gunu(w: int) -> int:   # w. haftanın (0'dan) maç günü: sezona eşit aralıkla yayılır, devre arası atlanır
	var T: Array = TAKVIM.get(_tk_lig(), ["08-15", "05-23", "", "", "tahmin"])
	var S := _sezon_bas_gun(); var E := _ileri(S + 1, T[1])
	var a0 := -1; var a1 := -1
	if str(T[2]) != "": a0 = _ileri(S, T[2]); a1 = _ileri(a0, T[3])
	var ara := (a1 - a0) if a0 > 0 and a1 > a0 and a1 < E else 0
	var n := maxi(2, hafta_sayisi())
	var g := S + roundi(float(E - S - ara) * w / (n - 1))
	if ara > 0 and g >= a0: g += ara
	return g
func hafta_tarihi(w: int) -> String:   # "14 Ağustos 2026"
	return "%s %d" % [_gun_metni(hafta_gunu(w)), int(Time.get_datetime_dict_from_unix_time(hafta_gunu(w) * 86400).year)]
func _pencere_h(w: int) -> Array:   # w. haftanın maçından önce açık kayıt dönemi: [tip (1 yaz, 2 ara), açılış günü, kapanış günü] ya da []
	var P: Array = PENCERE.get(_tk_lig(), PENCERE_TAHMIN)
	var S := _sezon_bas_gun(); var g := hafta_gunu(w)
	for p in P:
		var ac := _ileri(S - 200, p[0])
		for _k in 2:   # bu yılki ve bir sonraki tekrarı
			var ka := _ileri(ac, p[1])
			if g >= ac and g <= ka: return [1 if ac <= S else 2, ac, ka]
			ac = _ileri(ac + 1, p[0])
	return []
func donem_h(w: int) -> int:   # w. haftanın maçından önce hangi kayıt dönemi açık: 0 kapalı, 1 yaz, 2 ara
	if w >= hafta_sayisi(): return 0
	var x := _pencere_h(w)
	if not x.is_empty(): return int(x[0])
	return 1 if w <= 0 else 0   # kariyer sezon öncesinde başlar: ilk maçtan önce yaz dönemi her ligde açık
func _gun_metni(g: int) -> String:
	var t := Time.get_datetime_dict_from_unix_time(g * 86400)
	var AY := ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"] if not Dil.en else ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return "%d %s" % [int(t.day), AY[int(t.month) - 1]]
func donem_kapanis(dn: int) -> String:   # açık dönemin (ya da sezondaki ilk dn döneminin) kapanış tarihi
	for w in range(maxi(0, int(d.get("hafta", 0))), hafta_sayisi()):
		if donem_h(w) != dn: continue
		var x := _pencere_h(w)
		if x.is_empty(): return _hb("ilk maçtan önce (%s)", "before the first match (%s)") % _gun_metni(hafta_gunu(0))
		return _gun_metni(int(x[2]))
	return ""
func yaz_son_hafta() -> int:   # yaz döneminin kapandığı ilk hafta
	for w in hafta_sayisi():
		if donem_h(w) != 1: return w
	return hafta_sayisi()
func ara_bas_hafta() -> int:   # ara dönemin açık olduğu ilk hafta (yoksa -1)
	for w in hafta_sayisi():
		if donem_h(w) == 2: return w
	return -1
func takvim_kaynak() -> String:
	var k := str(TAKVIM.get(_tk_lig(), ["", "", "", "", "tahmin"])[4])
	return _hb(k, k.replace("resmî fikstür", "official fixtures").replace("tahmin", "estimate"))

func transfer_donemi() -> int:   # 0 kapalı, 1 yaz, 2 ara transfer (G63: gerçek kayıt dönemleri)
	if not var_mi() or bitti(): return 0
	return donem_h(int(d.hafta))
func transfer_kalan_hafta() -> int:
	var dn := transfer_donemi()
	if dn == 0: return 0
	var n := 0
	for w in range(int(d.hafta), hafta_sayisi()):
		if donem_h(w) != dn: break
		n += 1
	return n
func transfer_hak() -> int:   # bu dönemde kalan transfer hakkı
	var dn := transfer_donemi(); if dn == 0: return 0
	if dn == 1 and md_yasak(): return 0   # 0.23.0: mali denetim cezası
	var n := 0
	for x in transferler():
		if int(x.s) == int(d.sezon) and not bool(x.get("bs", false)) and (1 if int(x.h) < yaz_son_hafta() else 2) == dn: n += 1   # 0.31.0: bedelsiz tamamlama hakkı yemez
	return maxi(0, TR_HAK - n)
var _ort_ca := {}
func _lig_ort_ca() -> float:   # ligdeki kulüplerin en iyi 11 oyuncusunun ortalama yeteneği (ham)
	var lid := str(lig_veri().id)
	if _ort_ca.has(lid): return _ort_ca[lid]
	Taktik.yukle()
	var t := 0.0; var n := 0
	for k in lig_veri().takimlar:
		var c: Array = (Taktik.V.havuz.get(_hk(k, lid), []) as Array).map(func(h): return float(h[4]))
		c.sort(); c.reverse()
		for j in mini(11, c.size()): t += c[j]; n += 1
	_ort_ca[lid] = t / maxf(1.0, n)
	return _ort_ca[lid]
func bonservis(ca: float) -> float:   # mn €: ligin ortalama ilk 11 oyuncusu ≈ LIG_OLCEK × 4,8 (Türkiye ≈4,8; İngiltere ≈15); her +10 ham yetenek ≈ 1,8 kat
	return maxf(.2, lig_olcek(lig_veri()) * 4.8 * exp(.06 * (ca - _lig_ort_ca())))

# gözlemcinin listesi: [{n, m, y, ca, no, k, b, kaz (ilk 11'e katkı, yetenek puanı), yer (yerine geçeceği)}], katkıya göre
func transfer_adaylar() -> Array:
	if transfer_donemi() == 0: return []
	var a := "%d|%d|%d|%d|%s|%s" % [int(d.lig), biz(), int(d.sezon), transfer_donemi(), diz, str(transfer_ek().map(func(x): return x[1])) + str(altyapi_ek().map(func(x): return x[1])) + str(giden_adlar())]
	if _tr_on.get("a", "") == a: return _tr_on.r
	Taktik.yukle()
	var xi: Array = _kadro(true).get("oy", [])
	var lid := str(lig_veri().id)
	var A: Array = []
	for i in (d.takimlar as Array).size():
		if i == biz(): continue
		var H: Array = (Taktik.V.havuz.get(_hk(takim(i), lid), []) as Array).duplicate()
		var sat := satilanlar(i)
		H = H.filter(func(h): return not sat.has(str(h[1])))
		H.sort_custom(func(p, q): return float(p[4]) > float(q[4]))
		for j in range(TR_KORUNAN, H.size()):
			var h: Array = H[j]
			var o := {"m": str(h[2]), "y": str(h[3]).split(",", false)}
			var en := 0.0; var yer := ""
			for x in xi:
				var u := Taktik.uyum(o, str(x.get("mk", "")))
				var kz := float(h[4]) * u * u * u - float(x.get("ca", 0.0))
				if kz > en: en = kz; yer = str(x.n)
			if en / 1.7 < 1.5: continue   # en az 2 yetenek puanı katkı
			A.append({"n": str(h[1]), "m": str(h[2]), "y": str(h[3]), "ca": float(h[4]), "no": int(h[0]), "k": i, "b": snappedf(bonservis(float(h[4])), .01), "kaz": roundi(en / 1.7), "yer": yer})
	A.sort_custom(func(p, q): return float(p.kaz) / sqrt(float(p.b)) > float(q.kaz) / sqrt(float(q.b)))   # katkı / bedel dengesi
	var r: Array = []; var mv := {}
	for x in A:
		if int(mv.get(x.m, 0)) >= 2: continue
		mv[x.m] = int(mv.get(x.m, 0)) + 1; r.append(x)
		if r.size() >= TR_LISTE: break
	_tr_on = {"a": a, "r": r, "h": A}   # h: bütün adaylar (başkanın yıldız hediyesi listeden değil bundan seçer)
	return r

func _forma_no(no: int) -> int:   # kadromuzda aynı numara varsa boş bir numara
	var kul := {}
	for h in Taktik.V.havuz.get(_hk(takim(biz()), str(lig_veri().id)), []): kul[int(h[0])] = true
	for x in kadro_ek(): kul[int(x[0])] = true
	if not kul.has(no): return no
	for n in range(2, 99):
		if not kul.has(n): return n
	return 99

func transfer_yap(i: int) -> bool:
	var A := transfer_adaylar()
	if A.is_empty() or transfer_hak() <= 0: return false
	var x: Dictionary = A[clampi(i, 0, A.size() - 1)]
	if kasa() < float(x.b):
		mesaj = _hb("Kasa yetmiyor: %s gerekli, kasada %s. Yönetim borçla transfere izin vermiyor.", "Not enough money: %s needed, %s in the bank. The board won't fund transfers on credit.") % [para(float(x.b)), para(kasa())]
		return false
	if not d.has("tr"): d.tr = []
	d.tr.append({"n": x.n, "m": x.m, "y": x.y, "ca": x.ca, "no": _forma_no(int(x.no)), "k": int(x.k), "kid": str(takim(int(x.k)).id), "b": x.b, "h": int(d.hafta), "s": int(d.sezon)})
	d.kasa = snappedf(kasa() - float(x.b), .001); _mal_ekle("t", float(x.b))
	_transfer_guc(int(x.k))
	tr_sec = 0
	mesaj = _hb("%s, %s kulübünden %s bedelle kadromuza katıldı.", "%s joins us from %s for %s.") % [str(x.n), _kul(x, "ad"), para(float(x.b))]
	kaydet()
	return true

# transferdeki öteki kulübün adı; küme değiştirip ligden ayrıldıysa (k = -1) kayıttaki adı (G40)
func _kul(x: Dictionary, alan: String) -> String:
	var k := _kidx(x)
	if k >= 0: return str(takim(k)[alan])
	return str(x.get("kk" if alan == "kisa" else "ka", "—"))
func _kid(x: Dictionary) -> String:   # transferdeki kulübün kimliği (eski kayıtta indisten)
	if x.has("kid"): return str(x.kid)
	var k := int(x.get("k", -1))
	return str(takim(k).id) if k >= 0 and k < (d.takimlar as Array).size() else ""
func _kidx(x: Dictionary) -> int:   # o kulübün bugünkü ligimizdeki sırası; ligimizde değilse -1
	var id := _kid(x)
	if id == "": return -1
	for i in (d.takimlar as Array).size():
		if str(takim(i).id) == id: return i
	return -1

func _transfer_guc(k := -1) -> void:   # transferden sonra: satan kulübün ve bizim gücümüz, gol payları
	_kadro_on.clear(); _kadro_tam.clear(); _alt_on.clear(); _tr_on.clear(); _ilk11_on.clear()
	var lid := str(lig_veri().id)
	var S: Array = [k] if k >= 0 else []
	if k < 0:
		for x in transferler() + gidenler() + serbestler().filter(func(y): return str(y.get("kid", "")) != ""):
			var kx := _kidx(x)
			if kx >= 0 and not S.has(kx): S.append(kx)
	for s in S:
		var al := alinanlar_ek(s)   # 0.19.0: bizden aldıkları
		var kd := Taktik.kadro_kur(takim(s), lid, "", satilanlar(s), al)
		var tam := float(Taktik.kadro_kur(takim(s), lid).get("guc", d.guc[s]))   # oyuncu satan kulüp güçlenmez (asistanın diziliş tercihi yüzünden ham puan artabiliyor)
		d.guc[s] = snappedf(float(kd.get("guc", tam)) if not al.is_empty() else minf(tam, float(kd.get("guc", tam))), .01); d.golcu[s] = _golcu_listesi(kd)
	var bk := Taktik.kadro_kur(takim(biz()), lid, "", giden_adlar(), transfer_ek())   # bizim taban gücümüz (gençlerin katkısı altyapi_etki'de)
	d.guc[biz()] = snappedf(float(bk.get("guc", d.guc[biz()])), .01)
	d.golcu[biz()] = _golcu_listesi(_kadro(true))

func _transfer_devret(tr: Array, tg: Array = []) -> void:   # yeni sezon: transfer edilenler kadroda kalır, satılanlar alıcıda
	if not tr.is_empty() or not tg.is_empty():
		d.tr = tr; d.tg = tg
		_transfer_guc()
	_teklif_uret()   # 0.19.0: yaz döneminin ilk haftası
	kaydet()

func transfer_ozet() -> String:   # kulüp raporu
	var T := transferler()
	if T.is_empty(): return "—"
	var b := 0.0
	for x in T:
		if int(x.s) == int(d.sezon) and not bool(x.get("hed", false)): b += float(x.b)
	return _hb("%d oyuncu · bu sezon %s", "%d players · %s this season") % [T.size(), para(b)]

func transfer_raporu() -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]
	var r: Array = []
	if not var_mi(): return r
	var dn := transfer_donemi()
	r.append(["b", "TRANSFER DÖNEMİ", "", false])
	if dn > 0:
		r.append(["s", _hb("Yaz transfer dönemi", "Summer window") if dn == 1 else _hb("Ara transfer dönemi", "Winter window"), _hb("açık · %d hafta kaldı", "open · %d weeks left") % transfer_kalan_hafta(), true])
		r.append(["s", _hb("Kayıt dönemi kapanışı", "Registration closes"), donem_kapanis(dn) + ("" if PENCERE.has(_tk_lig()) else _hb(" (tahmin)", " (estimate)")), false])   # G63
		r.append(["s", "Transfer hakkı · kasa", "%d  ·  %s" % [transfer_hak(), para(kasa())], false])
	else:
		var u := ara_bas_hafta()
		var acilis := _hb("Ara transfer dönemi %d. haftada (%s) açılır.", "The winter window opens in week %d (%s).") % [u + 1, hafta_tarihi(u)] if u >= 0 and int(d.hafta) < u else _hb("Yaz transfer dönemi yeni sezonla açılır.", "The summer window opens with the new season.")
		r.append(["n", _hb("Transfer dönemi kapalı. ", "The transfer window is closed. ") + acilis, "", false])
	if dn > 0:
		r.append(["b", "GÖZLEMCİNİN LİSTESİ", "", false])
		var A := transfer_adaylar()
		if dn == 1 and md_yasak(): r.append(["n", _hb("Mali denetim cezası: bu yaz transfer yasağımız var. Oyuncu satabiliriz; ara transfer döneminde yasak kalkar.", "Financial rules penalty: we are banned from signing players this summer. We can still sell; the ban is lifted in the winter window."), "", true])
		elif transfer_hak() <= 0: r.append(["n", _hb("Bu dönemin transfer hakları kullanıldı.", "No more signings this window."), "", false])
		elif A.is_empty(): r.append(["n", _hb("Gözlemci ilk 11'imizi güçlendirecek bir oyuncu bulamadı.", "The scout found no one who would improve our starting XI."), "", false])
		else:
			for i in A.size():
				var x: Dictionary = A[i]
				var yet := kasa() >= float(x.b)
				r.append(["s", "%s · %s · %s" % [mevki_adi(str(x.m)), str(x.n), _kul(x, "kisa")], "%d (+%d)  ·  %s%s" % [yetenek(float(x.ca)), int(x.kaz), para(float(x.b)), "" if yet else " ✕"], gorunum == "transfer" and i == tr_sec])
	r.append(["b", "TRANSFERLERİMİZ", "", false])
	var T := transferler()
	if T.is_empty(): r.append(["n", _hb("Henüz transfer yok.", "No signings yet."), "", false])
	for x in T:
		var dur := altyapi_durum(str(x.n))
		r.append(["s", "%s · %s · %s" % [mevki_adi(str(x.m)), str(x.n), _kul(x, "kisa")], "%d  ·  %s  ·  %s" % [yetenek(float(x.ca)), _hb("başkanın hediyesi", "president's gift") if bool(x.get("hed", false)) else para(float(x.b)), Dil.cevir(dur) if Dil.en else dur], int(x.s) == int(d.sezon)])
	r.append_array(teklif_raporu())   # 0.19.0: gelen teklifler ve satışlarımız
	r.append(["b", "SPORTİF DİREKTÖRÜN NOTU", "", false])
	r.append(["n", _hb("Sayı yetenek, parantezdeki ilk 11'e katkısı. Her kulübün en iyi %d oyuncusu satılık değil. Bonservis kasadan ödenir; daha güçlü kadro maaş bütçesini de büyütür. Dönem başına %d transfer.", "The number is ability, the one in brackets what he adds to the starting XI. Each club's best %d players are not for sale. Fees come out of the bank; a stronger squad also raises the wage bill. %d signings per window.") % [TR_KORUNAN, TR_HAK], "", false])
	return r

func transfer_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan)
	var r: Array = []
	for x in transferler():
		if int(x.s) != int(d.sezon) or maxi(0, int(x.h) - 1) != w: continue
		if bool(x.get("bs", false)): r.append(_hb("Yaz: kadro eksikti; sportif direktör %s'i (%s, yetenek %d) %s kulübünden bedelsiz getirdi.", "Summer: the squad was short, so the director of football brought in %s (%s, ability %d) on a free from %s.") % [str(x.n), mevki_adi(str(x.m)), yetenek(float(x.ca)), _kul(x, "ad")]); continue   # 0.31.0
		if bool(x.get("hed", false)): r.append(_hb("Transfer: %s (%s, yetenek %d) %s kulübünden geldi; bonservisi başkan ödedi.", "Transfer: %s (%s, ability %d) joins from %s; the president paid the fee.") % [str(x.n), mevki_adi(str(x.m)), yetenek(float(x.ca)), _kul(x, "ad")]); continue
		r.append(_hb("Transfer: %s (%s, yetenek %d) %s kulübünden %s bedelle geldi.", "Transfer: %s (%s, ability %d) joins from %s for %s.") % [str(x.n), mevki_adi(str(x.m)), yetenek(float(x.ca)), _kul(x, "ad"), para(float(x.b))])
	return r

# ---------- gelen teklifler (0.19.0): Champion Battle Manager'daki "gelen teklifler (kabul/pazarlık/ret)" (G55) ve FM'deki ----------
# teklif kutusunun lig karşılığı. Transfer dönemlerinde haftalar ilerledikçe ligin öteki kulüpleri (çoğunlukla bizden güçlü
# ya da denk olanlar) kadromuzdaki oyunculara teklif yapar: en çok bir bekleyen teklif, dönem başına en çok TT_TEKLIF teklif ve
# TT_SATIS satış. Teklif bedeli bonservis modelinin %80–119'u (gerçek piyasa değeri değil). Kabul: oyuncu alıcı kulübe gider
# (kadromuzda, 3B maçta yok; alıcının kadrosunda ve 3B maçında var), bedel kasaya girer, güçler ve maaş bütçesi yeniden
# hesaplanır. Pazarlık: %25 fazlası istenir; alıcı ne kadar güçlüyse kabul etmesi o kadar olası, yoksa teklifini geri çeker.
# Ret: teklif kapanır. Mali disiplinci başkan her satıştan memnun (+2 güven, en çok +4). Yalnız kulübün kendi oyuncuları
# (transferle gelen ve altyapıdan çıkanlar değil) ve sakat olmayanlar teklif alır; kadro 16'nın altına düşmez.
# Kayıt d.tt ([{n, m, y, ca, no, k, b, h, s, dur}]; dur: "b" bekliyor, "k" kabul, "p" pazarlıkla satıldı, "r" ret, "g" geri
# çekildi), d.tg ([{n, m, y, ca, no, k, b, h, s}] satılanlar, sonraki sezonlara taşınır) ve d.mal.ts — user://km3-lig.json;
# Verilerimi sil / Ligi bırak siler.
const TT_TEKLIF := 3
const TT_SATIS := 2
const TT_ARTIS := 1.25
const TT_KADRO := 16

func gidenler() -> Array: return d.get("tg", []) if var_mi() else []
func giden_adlar() -> Array: return (gidenler() + serbestler()).map(func(x): return str(x.n))   # 0.30.0: bedelsiz ayrılanlar da
func kadro_haric() -> Array:   # sıradaki maçta kadromuzda olmayanlar: cezalı, sakat, satılan (3B maç)
	var r := yoklar()
	for n in giden_adlar():
		if not r.has(n): r.append(n)
	return r
func alinanlar_ek(k: int) -> Array:   # k kulübünün bizden aldığı oyuncular: Taktik havuzuna [no, ad, mevki, yakın, ca]
	var r: Array = []
	var id := str(takim(k).id)
	for x in gidenler() + serbestler().filter(func(y): return str(y.get("kid", "")) != ""):   # 0.30.0: ön sözleşmeyle gidenler
		if _kid(x) == id: r.append([int(x.no), str(x.n), str(x.m), str(x.y), float(x.ca)])
	return r
func teklifler() -> Array: return d.get("tt", []) if var_mi() else []
func _donem_teklifleri(dn := -1) -> Array:   # bu sezonun, şu anki (ya da dn) transfer döneminin teklifleri
	var dd := transfer_donemi() if dn < 0 else dn
	if dd == 0: return []
	var ys := yaz_son_hafta()
	return teklifler().filter(func(x): return int(x.s) == int(d.sezon) and (1 if int(x.h) < ys else 2) == dd)
func teklif() -> Dictionary:   # bekleyen teklif (dönem kapanınca düşer)
	for x in _donem_teklifleri():
		if str(x.dur) == "b": return x
	return {}
func _satis_sayisi() -> int: return _donem_teklifleri().filter(func(x): return str(x.dur) in ["k", "p"]).size()

func _tt_hash(s: String) -> int: return absi(hash("%d|%d|%d|%d|%s" % [int(d.lig), biz(), int(d.sezon), int(d.hafta), s]))

func _teklif_uret(zorla := false) -> void:   # zorla: deneme/ekran görüntüsü; haftanın başında (hafta_bitir'den sonra ve sezon başında) çağrılır
	if not var_mi() or bitti() or transfer_donemi() == 0: return
	if not teklif().is_empty() or _donem_teklifleri().size() >= TT_TEKLIF or _satis_sayisi() >= TT_SATIS: return
	if not zorla and talep_satilik() == "" and _tt_hash("var") % 100 >= 60: return   # her hafta teklif gelmez (satış listesinde oyuncu varsa gelir)
	Taktik.yukle()
	var lid := str(lig_veri().id)
	var H: Array = (Taktik.V.havuz.get(_hk(takim(biz()), lid), []) as Array).duplicate()
	if H.size() + kadro_ek().size() - giden_adlar().size() <= TT_KADRO: return
	var yok := yoklar() + giden_adlar()
	var once: Array = teklifler().filter(func(x): return int(x.s) == int(d.sezon)).map(func(x): return str(x.n))
	H = H.filter(func(h): return not yok.has(str(h[1])) and not once.has(str(h[1])) and str(h[2]) != "KL")
	if H.is_empty(): return
	H.sort_custom(func(p, q): return float(p[4]) > float(q[4]))
	H = H.slice(0, mini(14, H.size()))   # alıcılar kadronun iyilerini ister
	var h: Array = H[_tt_hash("oyuncu") % H.size()]
	var ts := talep_satilik()   # G27: satış listesindeki oyuncuya teklif önce gelir
	for hh in H:
		if str(hh[1]) == ts: h = hh
	var gb := float(d.guc[biz()])
	var K: Array = []
	for i in (d.takimlar as Array).size():
		if i != biz() and float(d.guc[i]) >= gb - 3.0: K.append(i)
	if K.is_empty():
		for i in (d.takimlar as Array).size():
			if i != biz(): K.append(i)
	var k := -1   # alıcı: onu maç kadrosuna (ilk 11 + yedek) alacak bir kulüp
	var bas := _tt_hash("kulup") % K.size()
	for j in K.size():
		var kk: int = K[(bas + j) % K.size()]
		var kd := Taktik.kadro_kur(takim(kk), lid, "", satilanlar(kk), alinanlar_ek(kk) + [h])
		if (kd.get("oy", []) + kd.get("yedek", [])).any(func(o): return str(o.n) == str(h[1])): k = kk; break
	if k < 0: return
	var b := snappedf(bonservis(float(h[4])) * (.8 + float(_tt_hash("bedel") % 40) / 100.0), .01)
	if not d.has("tt"): d.tt = []
	d.tt.append({"n": str(h[1]), "m": str(h[2]), "y": str(h[3]), "ca": float(h[4]), "no": int(h[0]), "k": k, "b": b, "h": int(d.hafta), "s": int(d.sezon), "dur": "b"})

func _sat(x: Dictionary, bedel: float, dur: String) -> void:
	x.dur = dur; x.b = snappedf(bedel, .01)
	if not d.has("tg"): d.tg = []
	d.tg.append({"n": x.n, "m": x.m, "y": x.y, "ca": x.ca, "no": x.no, "k": int(x.k), "kid": str(takim(int(x.k)).id), "b": x.b, "h": int(d.hafta), "s": int(d.sezon)})
	d.kasa = snappedf(kasa() + float(x.b), .001); _mal_ekle("ts", float(x.b))
	var g0 := float(d.guc[biz()])
	_transfer_guc(int(x.k))
	d.guc[biz()] = minf(float(d.guc[biz()]), g0)   # oyuncu satmak bizi güçlendirmez (asistanın diziliş tercihi ham puanı artırabiliyordu; satan kulüplerdeki kuralın aynısı, 23 Ara 2026)

func teklif_kabul() -> bool:
	var x := teklif()
	if x.is_empty(): return false
	_sat(x, float(x.b), "k")
	mesaj = _hb("%s, %s kulübüne %s bedelle satıldı.", "%s sold to %s for %s.") % [str(x.n), _kul(x, "ad"), para(float(x.b))]
	kaydet()
	return true

func pazarlik_sans(x: Dictionary) -> int:   # alıcı bizden ne kadar güçlüyse karşı teklifi kabul etmesi o kadar olası (%25–75)
	return clampi(45 + roundi(3.0 * (float(d.guc[int(x.k)]) - float(d.guc[biz()]))), 25, 75)

func teklif_pazarlik() -> bool:   # döndürür: satış oldu mu
	var x := teklif()
	if x.is_empty(): return false
	var yeni := float(x.b) * TT_ARTIS
	if _tt_hash("pazarlik" + str(x.n)) % 100 < pazarlik_sans(x):
		_sat(x, yeni, "p")
		mesaj = _hb("Pazarlık tuttu: %s, %s kulübüne %s bedelle satıldı.", "The haggling worked: %s sold to %s for %s.") % [str(x.n), _kul(x, "ad"), para(yeni)]
		kaydet()
		return true
	x.dur = "g"
	mesaj = ("%s would not pay the %s we asked for %s and withdrew the offer." % [_kul(x, "ad"), para(yeni), str(x.n)]) if Dil.en else ("%s, %s için istediğimiz %s bedeli kabul etmedi; teklifini geri çekti." % [_kul(x, "ad"), str(x.n), para(yeni)])
	kaydet()
	return false

func teklif_ret() -> bool:
	var x := teklif()
	if x.is_empty(): return false
	x.dur = "r"
	mesaj = _hb("%s kulübünün %s için yaptığı teklif reddedildi; oyuncu kadroda kalıyor.", "%s's offer for %s was turned down; he stays.") % [_kul(x, "ad"), str(x.n)]
	kaydet()
	return true

func satis_guven() -> float:   # mali disiplinci başkan satışlardan memnun
	if not var_mi() or baskan()[1] != TARZ.mali: return 0.0
	return minf(4.0, 2.0 * gidenler().filter(func(x): return int(x.s) == int(d.sezon)).size())

func satis_ozet() -> String:   # kulüp raporu
	var G := gidenler()
	if G.is_empty(): return "—"
	var b := 0.0
	for x in G:
		if int(x.s) == int(d.sezon): b += float(x.b)
	return _hb("%d oyuncu · bu sezon %s", "%d players · %s this season") % [G.size(), para(b)]

func teklif_raporu() -> Array:   # transfer görünümünde "GELEN TEKLİFLER" ve "SATIŞLARIMIZ"
	var r: Array = []
	if not var_mi(): return r
	var T := teklifler().filter(func(x): return int(x.s) == int(d.sezon))
	if transfer_donemi() > 0 or not T.is_empty():
		r.append(["b", "GELEN TEKLİFLER", "", false])
		var x := teklif()
		if not x.is_empty():
			r.append(["s", "%s · %s → %s" % [mevki_adi(str(x.m)), str(x.n), _kul(x, "kisa")], "%d  ·  %s" % [yetenek(float(x.ca)), para(float(x.b))], true])
			r.append(["n", _hb("%s, %s için %s öneriyor. Kabul et, pazarlık yap (%s; tutma olasılığı %s) ya da reddet.", "%s offer %s for %s. Accept, haggle (%s; chance %s) or turn it down.") % ([_kul(x, "ad"), para(float(x.b)), str(x.n), para(float(x.b) * TT_ARTIS), yuzde(pazarlik_sans(x))] if Dil.en else [_kul(x, "ad"), str(x.n), para(float(x.b)), para(float(x.b) * TT_ARTIS), yuzde(pazarlik_sans(x))]), "", false])
		elif transfer_donemi() > 0:
			r.append(["n", _hb("Şu an bekleyen teklif yok. Transfer döneminde haftalar ilerledikçe kulüpler oyuncularımıza teklif yapabilir.", "No offers on the table. Clubs may bid for our players as the window goes on."), "", false])
		for y in T:
			if str(y.dur) == "b": continue
			var sonuc: String = {"k": _hb("satıldı", "sold"), "p": _hb("pazarlıkla satıldı", "sold after haggling"), "r": _hb("reddedildi", "turned down"), "g": _hb("geri çekildi", "withdrawn")}.get(str(y.dur), "")
			r.append(["s", "%s · %s → %s" % [mevki_adi(str(y.m)), str(y.n), _kul(y, "kisa")], "%s  ·  %s" % [para(float(y.b)), sonuc], false])
	var G := gidenler()
	if not G.is_empty():
		r.append(["b", "SATIŞLARIMIZ", "", false])
		for y in G: r.append(["s", "%s · %s → %s" % [mevki_adi(str(y.m)), str(y.n), _kul(y, "kisa")], "%d  ·  %s" % [yetenek(float(y.ca)), para(float(y.b))], int(y.s) == int(d.sezon)])
	return r

func teklif_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan); teklif d.hafta = h'de geldiyse w = max(0, h − 1)
	var r: Array = []
	for x in teklifler():
		if int(x.s) != int(d.sezon) or maxi(0, int(x.h) - 1) != w: continue
		r.append(_hb("Teklif: %s, %s (%s, yetenek %d) için %s önerdi.", "Offer: %s bid %s for %s (%s, ability %d).") % ([_kul(x, "ad"), para(float(x.b)), str(x.n), mevki_adi(str(x.m)), yetenek(float(x.ca))] if Dil.en else [_kul(x, "ad"), str(x.n), mevki_adi(str(x.m)), yetenek(float(x.ca)), para(float(x.b))]))
	for x in gidenler():
		if int(x.s) != int(d.sezon) or maxi(0, int(x.h) - 1) != w: continue
		var t := _hb("Satış: %s (%s) %s kulübüne %s bedelle gitti.", "Sale: %s (%s) leaves for %s for %s.") % [str(x.n), mevki_adi(str(x.m)), _kul(x, "ad"), para(float(x.b))]
		if baskan()[1] == TARZ.mali: t += " " + _hb("Başkan %s memnun.", "Chairman %s is pleased.") % str(baskan()[0])
		r.append(t)
	return r

# ---------- G31: transfer söylentileri ve basın açıklaması (CBM 4.9.2'nin KM karşılığı; 17 Ara 2026) ----------
# Kayıt dönemi açıkken basın bazı haftalar bir söylenti yazar: ya kadromuzun iyilerinden biri daha güçlü bir kulübün
# listesinde (giden) ya da başka bir kulübün oyuncusu bizimle anılıyor (gelen). Giden söylentisini basın açıklamasıyla
# yalanlayabilirsin: taraftar memnun olur; ama yalanladığın oyuncuyu aynı sezon satarsan tepki büyük olur.
# Söylenti haftanın başında üretilip kayda yazılır (d.sy), haberlerde bir önceki haftanın altında görünür.
const SY_OLASILIK := 45   # kayıt dönemi açıkken bir haftada söylenti çıkma olasılığı (%)
const SY_BUYUK := ["en", "es", "it", "de", "fr"]
func _sy_hash(w: int, k: String) -> int: return absi(hash("%d|%d|%d|%d|sy|%s" % [int(d.lig), biz(), int(d.sezon), w, k]))
func _soylenti_uret() -> void:   # hafta_bitir'den sonra: sıradaki haftanın söylentisi
	if not var_mi() or bitti() or transfer_donemi() == 0 or issiz(): return
	var w := int(d.hafta)
	if not d.has("sy"): d.sy = {}
	if d.sy.has(str(w)) or _sy_hash(w, "var") % 100 >= SY_OLASILIK: return
	var lid := str(lig_veri().id)
	Taktik.yukle()
	if _sy_hash(w, "tur") % 5 < 3:   # giden (daha sık)
		var K: Array = kadro_satirlari().filter(func(x): return x[5] and str(x[1]) != "KL")
		K.sort_custom(func(a, b): return int(a[3]) > int(b[3]))
		K = K.slice(0, mini(6, K.size()))
		if K.is_empty(): return
		var o: Array = K[_sy_hash(w, "oy") % K.size()]
		var kul := ""
		var G: Array = []
		for i in (d.takimlar as Array).size():
			if i != biz() and float(d.guc[i]) > float(d.guc[biz()]) + 1.0: G.append(i)
		if not G.is_empty() and _sy_hash(w, "yurt") % 3 != 0: kul = str(takim(G[_sy_hash(w, "k") % G.size()]).ad)
		else:
			var B: Array = SY_BUYUK.filter(func(x): return x != lid)
			var li := _lig_i(str(B[_sy_hash(w, "l") % B.size()]))
			if li < 0: return
			var T: Array = (veri.ligler[li].takimlar as Array).duplicate()
			T.sort_custom(func(a, b): return int(a.str) > int(b.str))
			kul = str(T[_sy_hash(w, "bk") % mini(4, T.size())].ad)
		var ca := 0.0
		for h in (Taktik.V.havuz.get(_hk(takim(biz()), lid), []) as Array):
			if str(h[1]) == str(o[2]): ca = float(h[4])
		d.sy[str(w)] = {"t": "g", "n": str(o[2]), "m": str(o[1]), "ye": int(o[3]), "k": kul, "b": snappedf(bonservis(ca) * 1.2, .01) if ca > 0.0 else 0.0}
	else:   # gelen: başka bir kulübün iyi oyuncularından biri bizimle anılıyor
		var I: Array = range((d.takimlar as Array).size()).filter(func(i): return i != biz())
		if I.is_empty(): return
		var i: int = I[_sy_hash(w, "gk") % I.size()]
		var H: Array = (Taktik.V.havuz.get(_hk(takim(i), lid), []) as Array).duplicate()
		var sat := satilanlar(i)
		H = H.filter(func(h): return not sat.has(str(h[1])) and str(h[2]) != "KL")
		if H.is_empty(): return
		H.sort_custom(func(a, b): return float(a[4]) > float(b[4]))
		var h: Array = H[_sy_hash(w, "go") % mini(5, H.size())]
		d.sy[str(w)] = {"t": "a", "n": str(h[1]), "m": str(h[2]), "ye": yetenek(float(h[4])), "k": str(takim(i).ad), "b": snappedf(bonservis(float(h[4])), .01)}

func soylenti_simdi() -> Dictionary:   # bu haftanın (maçından önceki) söylentisi
	if not var_mi(): return {}
	return d.get("sy", {}).get(str(int(d.hafta)), {})
func soylenti_yalanlanabilir() -> bool:
	var x := soylenti_simdi()
	if x.is_empty() or str(x.t) != "g" or d.get("syc", {}).has(str(int(d.hafta))) or bitti() or issiz(): return false
	return not giden_adlar().has(str(x.n))   # satılmış (ya da bedelsiz ayrılmış) oyuncu için "satılık değil" denmez
func soylenti_yalanla() -> void:
	if not soylenti_yalanlanabilir(): return
	if not d.has("syc"): d.syc = {}
	d.syc[str(int(d.hafta))] = str(soylenti_simdi().n)
	mesaj = _hb("Basın açıklaması: \"%s satılık değil, planlarımızın merkezinde.\" Taraftar açıklamadan memnun.", "Press statement: \"%s is not for sale; he is central to our plans.\" The fans welcome it.") % str(soylenti_simdi().n)
	kaydet()
func _sy_satilan_yalan() -> Array:   # yalanladığımız halde bu sezon sattığımız oyuncular
	var Y: Array = d.get("syc", {}).values()
	return gidenler().filter(func(x): return int(x.s) == int(d.sezon) and Y.has(str(x.n))).map(func(x): return str(x.n))
func soylenti_taraftar() -> int:   # taraftar nabzına etkisi
	if not var_mi(): return 0
	var t := 0
	for k in d.get("syc", {}):
		if int(d.hafta) - int(k) <= 6: t += 2
	return t - 6 * _sy_satilan_yalan().size()
func soylenti_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan); söylenti w+1. haftanın başında çıktı
	var r: Array = []
	if not var_mi(): return r
	var x: Dictionary = d.get("sy", {}).get(str(w + 1), {})
	if not x.is_empty():
		var bd := (_hb(" Konuşulan bedel %s.", " Talk of a %s fee.") % para(float(x.b))) if float(x.b) > 0.0 else ""
		if str(x.t) == "g": r.append(_hb("Söylenti: %s, %s (%s, yetenek %d) ile ilgileniyor.%s", "Rumour: %s are interested in %s (%s, ability %d).%s") % [str(x.k), str(x.n), mevki_adi(str(x.m)), int(x.ye), bd])
		else: r.append(_hb("Söylenti: %s oyuncusu %s (%s, yetenek %d) bizimle anılıyor.%s", "Rumour: %s player %s (%s, ability %d) is linked with us.%s") % [str(x.k), str(x.n), mevki_adi(str(x.m)), int(x.ye), bd])
	if d.get("syc", {}).has(str(w + 1)): r.append(_hb("Kulüp söylentiyi yalanladı: \"%s satılık değil.\"", "The club denied the rumour: \"%s is not for sale.\"") % str(d.syc[str(w + 1)]))
	for x2 in gidenler():
		if int(x2.s) == int(d.sezon) and maxi(0, int(x2.h) - 1) == w and _sy_satilan_yalan().has(str(x2.n)):
			r.append(_hb("Taraftar tepkili: satılık değil denen %s gitti.", "The fans are angry: %s, declared not for sale, has gone.") % str(x2.n))
	return r

# ---------- soyunma odası, transfer talebi, sürpriz transfer, scout merkezi (G36, G27, G69, G35/G66; CBM karşılığı, 19 Ara 2026) ----------
# Kadromuz: kulübün havuzu + transferler + A takıma alınan gençler, gidenler hariç ([no, ad, mevki, yakın, ca]).
# Transfer talebi (G27): ilk 13'ün kalitesindeyken oynadığımız lig maçlarının çeyreğinden azında oynayan ya da kötü gidişte
# takımın yıldızı huzursuzlanır; dört hafta sürerse talep eder (aynı anda en çok bir açık talep). Açık talep takım moralini düşürür.
# Menajer ikna eder (moral iyiyse şansı yüksek; her başarısız deneme şansı azaltır) ya da kabul eder: oyuncu satış listesine
# girer, transfer döneminde ona teklif gelir. Kayıt: d.hz (huzursuzluk), d.tl (talepler), d.tlg (haberler).
# Soyunma odası (G36): uyum 5–99 (sonuçlar, kaptanlık, açık talepler, alışamamış yeni transferler); uyum güce küçük etki eder.
# Sürpriz transfer (G69): transfer döneminde başkan ya da sportif direktör sormadan bir oyuncu alır (dönemde en çok bir;
# başkanın tarzına göre: popülist / sabırsız yıldız ister, mali disiplinci fırsat, altyapıcı genç). Kasa yetmezse olmaz.
# Scout merkezi (G35/G66): odak mevki seçilir, scout raporu kadromuza katkı yapacak adayları bedel ve tavsiyeyle verir;
# veri analisti xG'ye göre hücum ve savunmayı yorumlar. "Transferi sportif direktöre bırak" açıksa SD dönemde bir kez en iyi
# tavsiyeyi alır. Kayıt: d.sco (odak), d.sd (SD'ye bırak), d.sp (sürpriz/SD alımları: dönem anahtarı).
const TL_HAFTA := 4
const SCOUT_ODAK := [["", "Bütün mevkiler", "All positions"], ["G", "Kaleci", "Goalkeeper"], ["D", "Defans", "Defence"], ["O", "Orta saha", "Midfield"], ["F", "Forvet", "Attack"]]
const ROL_MEVKI := {"KL": "G", "STP": "D", "SĞB": "D", "SLB": "D", "DOS": "O", "MOS": "O", "OOS": "O", "SĞO": "O", "SLO": "O", "SĞK": "F", "SLK": "F", "SF": "F"}
var sco_sec := 0
var dinamik_acik := not OS.get_cmdline_args().has("-s")   # eski denemelerde (godot -s) talep ve sürpriz transfer kapalı; kendi denemesi açar
func kadromuz() -> Array:
	if not var_mi(): return []
	Taktik.yukle()
	var H: Array = (Taktik.V.havuz.get(_hk(takim(biz()), str(lig_veri().id)), []) as Array).duplicate() + kadro_ek()
	var yok := giden_adlar()
	H = H.filter(func(h): return not yok.has(str(h[1])))
	H.sort_custom(func(p, q): return float(p[4]) > float(q[4]))
	return H
func _oynanan_hafta() -> int: return (d.get("mo", {}) as Dictionary).size()
func talepler() -> Dictionary: return d.get("tl", {}) if var_mi() else {}
func acik_talep() -> String:   # ikna ya da kabul bekleyen talep (oyuncu adı)
	for ad in talepler():
		if not bool(talepler()[ad].get("k", false)): return str(ad)
	return ""
func _talep_isle() -> void:
	if not var_mi() or not dinamik_acik: return
	if not d.has("hz"): d.hz = {}
	if not d.has("tl"): d.tl = {}
	var H := kadromuz()
	var adlar: Array = H.map(func(h): return str(h[1]))
	for ad in (d.tl as Dictionary).keys():
		if not adlar.has(str(ad)): d.tl.erase(ad)   # satıldı / ayrıldı
	for ad in (d.hz as Dictionary).keys():
		if not adlar.has(str(ad)): d.hz.erase(ad)
	var ilk: Array = adlar.slice(0, 13)
	var oh := _oynanan_hafta(); var mor := moral()
	var kotu_gidis := mor < 30
	for i in adlar.size():
		var ad: String = adlar[i]
		if d.tl.has(ad): continue
		var oyn := int((d.get("oyn", {}).get(ad, [0]) as Array)[0])
		var kotu := (ilk.has(ad) and oh >= 6 and float(oyn) / float(oh) < .25) or (kotu_gidis and i < 4)
		if kotu: d.hz[ad] = int(d.hz.get(ad, 0)) + 1
		elif d.hz.has(ad): d.hz[ad] = maxi(0, int(d.hz[ad]) - 1)
		if int(d.hz.get(ad, 0)) >= TL_HAFTA and acik_talep() == "":
			d.tl[ad] = {"w": int(d.hafta), "s": int(d.sezon), "i": 0}
			d.hz.erase(ad)
			if not d.has("tlg"): d.tlg = []
			d.tlg.append([int(d.hafta), ad, "t", int(d.sezon)])
			mesaj = _hb("%s transfer talebinde bulundu. Kalması için ikna edebilir ya da talebini kabul edebilirsin.", "%s has handed in a transfer request. You can try to persuade him to stay or accept it.") % ad
func talep_ikna() -> bool:
	var ad := acik_talep()
	if ad == "": return false
	var t: Dictionary = d.tl[ad]
	var p := clampf(.35 + (moral() - 50) * .006 + (uyum() - 60) * .004 - int(t.get("i", 0)) * .12, .08, .8)
	if float(absi(hash("ikna|%s|%d|%d|%d" % [ad, int(d.sezon), int(d.hafta), int(t.get("i", 0))])) % 1000) / 1000.0 < p:
		d.tl.erase(ad)
		if not d.has("tlg"): d.tlg = []
		d.tlg.append([int(d.hafta), ad, "i", int(d.sezon)])
		mesaj = _hb("%s talebini geri çekti: \"Peki hocam, size güveniyorum. Formayı hak etmek için çalışacağım.\"", "%s withdrew his request: \"OK boss, I trust you. I'll work to earn my place.\"") % ad
		kaydet(); return true
	t.i = int(t.get("i", 0)) + 1
	mesaj = _hb("%s kararlı: \"Hocam, saygım sonsuz ama burada istediğim kadar oynayamıyorum. Gitmek istiyorum.\"", "%s is determined: \"Boss, I have all the respect for you, but I'm not playing enough here. I want to leave.\"") % ad
	kaydet(); return false
func talep_kabul() -> void:
	var ad := acik_talep()
	if ad == "": return
	d.tl[ad].k = true
	if not d.has("tlg"): d.tlg = []
	d.tlg.append([int(d.hafta), ad, "k", int(d.sezon)])
	mesaj = _hb("%s satış listesine kondu; transfer döneminde ona gelen teklifler sana sorulacak.", "%s has been transfer-listed; offers for him will come to you in the transfer window.") % ad
	if transfer_donemi() > 0 and teklif().is_empty(): _teklif_uret(true)
	kaydet()
func talep_satilik() -> String:   # kabul edilmiş, henüz satılmamış talep (teklif önce ona gelir)
	for ad in talepler():
		if bool(talepler()[ad].get("k", false)): return str(ad)
	return ""
func talep_haberleri(w: int) -> Array:
	var r: Array = []
	for x in d.get("tlg", []):
		if int(x[0]) != w + 1 or int(x[3]) != int(d.sezon): continue
		match str(x[2]):
			"t": r.append(_hb("%s menajeri aracılığıyla transfer talebinde bulundu; forma şansı bulamadığını düşünüyor.", "%s has handed in a transfer request through his agent; he feels he isn't getting a chance.") % str(x[1]))
			"i": r.append(_hb("%s, teknik direktörle konuştuktan sonra transfer talebini geri çekti.", "%s withdrew his transfer request after talking to the manager.") % str(x[1]))
			"k": r.append(_hb("Kulüp, %s'in transfer talebini kabul etti; oyuncu satış listesinde.", "The club accepted %s's transfer request; he is on the transfer list.") % str(x[1]))
			"s": r.append(str(x[4]) if x.size() > 4 else "")
	return r.filter(func(s): return s != "")

# soyunma odası uyumu (G36)
func uyum() -> int:
	if not var_mi(): return 60
	var u := 60.0 + (moral() - 60) * .35
	if not kaptan().is_empty(): u += 4.0
	if acik_talep() != "": u -= 9.0
	u -= 3.0 * talepler().size()
	var yeni := 0
	for x in transferler():
		if int(x.s) == int(d.sezon) and int(d.hafta) - int(x.h) < 6: yeni += 1
	u -= 2.5 * maxi(0, yeni - 2)   # çok sayıda yeni yüz alışana kadar uyumu bozar
	u -= 2.0 * (d.get("hz", {}) as Dictionary).values().filter(func(v): return int(v) >= 2).size()
	return clampi(roundi(u), 5, 99)
static func uyum_adi(u: int) -> String:
	if u >= 75: return _hb("Birlik ve beraberlik", "Tight-knit")
	if u >= 60: return _hb("Huzurlu", "Settled")
	if u >= 45: return _hb("Dalgalı", "Unsettled")
	return _hb("Huzursuz", "Fractured")
func uyum_etki() -> float: return (uyum() - 60) * .04 if var_mi() else 0.0
func soyunma_raporu() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var u := uyum()
	r.append(["b", _hb("SOYUNMA ODASI", "DRESSING ROOM"), "", false])
	r.append(["s", _hb("Uyum", "Harmony"), "%s  ·  %s" % [uyum_adi(u), yuzde(u)], false])
	r.append(["s", _hb("Takım morali", "Team morale"), moral_adi(moral()), false])
	var k := kaptan()
	var H := kadromuz()
	r.append(["b", _hb("LİDERLER", "LEADERS"), "", false])
	if not k.is_empty(): r.append(["s", _hb("Kaptan · yardımcı", "Captain · vice"), "%s  ·  %s" % [str(k[0]), str(k[1])], false])
	if not H.is_empty(): r.append(["s", _hb("En etkili oyuncu", "Most influential"), str(H[0][1]), false])
	r.append(["b", _hb("HUZURSUZLAR VE TALEPLER", "UNHAPPY PLAYERS AND REQUESTS"), "", false])
	var var_ := false
	for ad in talepler():
		var_ = true
		r.append(["s", str(ad), _hb("Satış listesinde", "Transfer-listed") if bool(talepler()[ad].get("k", false)) else _hb("Transfer talebi bekliyor", "Transfer request pending"), false])
	for ad in d.get("hz", {}):
		if int(d.hz[ad]) <= 0: continue
		var_ = true
		var oyn := int((d.get("oyn", {}).get(ad, [0]) as Array)[0])
		r.append(["s", str(ad), _hb("Huzursuz (%d hafta) · %d maç oynadı", "Unhappy (%d weeks) · %d games") % [int(d.hz[ad]), oyn], false])
	if not var_: r.append(["s", _hb("Durum", "Status"), _hb("Herkes yerinde mutlu", "Everyone is happy"), false])
	var yeni: Array = transferler().filter(func(x): return int(x.s) == int(d.sezon) and int(d.hafta) - int(x.h) < 6).map(func(x): return str(x.n))
	if not yeni.is_empty():
		r.append(["b", _hb("YENİ GELENLER", "NEW ARRIVALS"), "", false])
		for ad in yeni: r.append(["s", ad, _hb("Takıma alışıyor", "Settling in"), false])
	r.append(["n", _hb("Az oynayan iyi oyuncular huzursuzlanır; dört hafta sürerse transfer talep eder. Açık talep ve çok sayıda yeni yüz uyumu bozar; uyum sahadaki gücü etkiler.", "Good players who rarely play get unhappy and, after four weeks, ask to leave. Open requests and too many new faces hurt harmony, and harmony affects strength on the pitch."), "", false])
	return r

# sürpriz transfer (G69) ve SD'ye bırakılan transfer (G66)
func _donem_anahtar() -> String: return "%d-%d" % [int(d.sezon), transfer_donemi()]
func _sp_yapildi(tur: String) -> bool: return (d.get("sp", {}) as Dictionary).get(_donem_anahtar() + tur, false)
func _sp_alim(x: Dictionary, kim: String, tur: String) -> void:
	if not d.has("tr"): d.tr = []
	d.tr.append({"n": x.n, "m": x.m, "y": x.y, "ca": x.ca, "no": _forma_no(int(x.no)), "k": int(x.k), "kid": str(takim(int(x.k)).id), "b": x.b, "h": int(d.hafta), "s": int(d.sezon), "sp": kim})
	d.kasa = snappedf(kasa() - float(x.b), .001); _mal_ekle("t", float(x.b))
	_transfer_guc(int(x.k))
	if not d.has("sp"): d.sp = {}
	d.sp[_donem_anahtar() + tur] = true
	var m := _hb("%s sana sormadan %s'i %s kulübünden %s bedelle kadroya kattı.", "%s signed %s from %s for %s without consulting you.") % [kim, str(x.n), _kul(x, "ad"), para(float(x.b))] if tur == "s" \
		else _hb("Sportif direktör, scout raporundaki ilk adayı %s'i %s kulübünden %s bedelle aldı.", "The sporting director signed the scouts' top target %s from %s for %s.") % [str(x.n), _kul(x, "ad"), para(float(x.b))]
	mesaj = m
	if not d.has("tlg"): d.tlg = []
	d.tlg.append([int(d.hafta), str(x.n), "s", int(d.sezon), m])
# Başkanın yıldız hediyesi (CBM 4.37 surpriz.js): bonservisi başkan cebinden öder; kasadan para çıkmaz, sezon giderine ve mali denetime yazılmaz.
# Yıldız: ilk 11 ortalamasından en az 6 yüksek ve ilk 11'e girecek oyuncu. Sezonda en çok bir kez; popülist ve sabırsız başkan daha istekli,
# mali disiplinci asla. Paylar CBM'in ağırlıklarından; kese KM'nin para ölçeğine göre (tahmin): kulübün maaş bütçesiyle büyür.
const HEDIYE := {"populist": [.36, .5], "sabirsiz": [.33, .4], "vizyoner": [.13, .4], "altyapici": [.07, .4]}   # [sürprizin yıldız olma payı, kese / maaş bütçesi]
func _hediye_adayi(tz: String) -> Dictionary:
	if not HEDIYE.has(tz) or (d.get("sp", {}) as Dictionary).has("%d-yildiz" % int(d.sezon)): return {}
	transfer_adaylar()
	var kese := maas_butcesi() * float(HEDIYE[tz][1]); var en := float(d.guc[biz()]) + 6.0; var x: Dictionary = {}
	for y in _tr_on.get("h", []):
		if float(y.ca) >= en and int(y.kaz) >= 4 and float(y.b) <= kese and (x.is_empty() or float(y.ca) > float(x.ca)): x = y
	return x
func _hediye_ver(x: Dictionary) -> void:
	d.kasa = kasa()   # kasa henüz yazılmadıysa güçlenen kadronun maaş bütçesiyle büyümesin
	if not d.has("tr"): d.tr = []
	var ad: String = baskan()[0]
	var kim := _hb("Başkan", "The president") + (" " + ad if ad != "" else "")
	d.tr.append({"n": x.n, "m": x.m, "y": x.y, "ca": x.ca, "no": _forma_no(int(x.no)), "k": int(x.k), "kid": str(takim(int(x.k)).id), "b": x.b, "h": int(d.hafta), "s": int(d.sezon), "sp": kim, "hed": true})
	_transfer_guc(int(x.k))
	if not d.has("sp"): d.sp = {}
	d.sp[_donem_anahtar() + "s"] = true; d.sp["%d-yildiz" % int(d.sezon)] = true
	var m := _hb("%s sana bir yıldız hediye etti: %s (%s). %s bonservis başkanın cebinden çıktı, kulübün kasasına dokunulmadı.", "%s has given you a star: %s (%s). The %s fee came out of the president's own pocket; the club's bank was not touched.") % [kim, str(x.n), _kul(x, "ad"), para(float(x.b))]
	mesaj = m
	if not d.has("tlg"): d.tlg = []
	d.tlg.append([int(d.hafta), str(x.n), "s", int(d.sezon), m])
func _surpriz_isle() -> void:
	if not var_mi() or not dinamik_acik or transfer_donemi() == 0 or _sp_yapildi("s") or transfer_hak() <= 0: return
	if absi(hash("sp|%d|%d|%d" % [int(d.sezon), int(d.hafta), biz()])) % 100 >= 14: return   # dönemde aşağı yukarı bir kez
	var A := transfer_adaylar()
	if A.is_empty(): return
	var tz := str(camia_veri().get(_ck(biz()), ["", "vizyoner"])[1])
	var x: Dictionary = {}
	if absi(hash("yl|%d|%d|%d" % [int(d.sezon), int(d.hafta), biz()])) % 1000 < roundi(1000.0 * float(HEDIYE.get(tz, [0.0])[0])):
		x = _hediye_adayi(tz)
		if not x.is_empty(): _hediye_ver(x); return
	if tz in ["populist", "sabirsiz"]:
		var S := A.duplicate(); S.sort_custom(func(p, q): return float(p.ca) > float(q.ca)); x = S[0]
	elif tz == "mali":
		var S := A.duplicate(); S.sort_custom(func(p, q): return float(p.b) < float(q.b)); x = S[0]
	else: x = A[0]
	if kasa() < float(x.b) * 1.1: return
	var kim := _hb("Başkan", "The president") if tz in ["populist", "sabirsiz"] else _hb("Sportif direktör", "The sporting director")
	_sp_alim(x, kim, "s")
func scout_raporu() -> Array:
	var r: Array = []
	if not var_mi(): return r
	var od: String = SCOUT_ODAK[posmod(int(d.get("sco", 0)), SCOUT_ODAK.size())][0]
	r.append(["b", _hb("SCOUT RAPORU  ·  %s", "SCOUT REPORT  ·  %s") % _hb(SCOUT_ODAK[posmod(int(d.get("sco", 0)), SCOUT_ODAK.size())][1], SCOUT_ODAK[posmod(int(d.get("sco", 0)), SCOUT_ODAK.size())][2]), "", false])
	var A: Array = transfer_adaylar() if transfer_donemi() > 0 else []
	if transfer_donemi() == 0: r.append(["s", _hb("Transfer dönemi", "Transfer window"), _hb("kapalı; scoutlar listeyi dönem açılınca verir", "closed; the scouts report when it opens"), false])
	var n := 0
	for x in A:
		if od != "" and ROL_MEVKI.get(str(x.m), "O") != od: continue
		var tv := _hb("Al", "Sign") if float(x.b) <= kasa() * .6 and int(x.kaz) >= 3 else (_hb("İzle", "Monitor") if float(x.b) <= kasa() else _hb("Pahalı", "Too expensive"))
		r.append(["s", "%s  ·  %s  ·  %s" % [str(x.n), mevki_adi(str(x.m)), _kul(x, "kisa")], _hb("yetenek %d · +%d · %s · %s", "ability %d · +%d · %s · %s") % [yetenek(float(x.ca)), int(x.kaz), para(float(x.b)), tv], tv == _hb("Al", "Sign")])
		n += 1
		if n >= 6: break
	if transfer_donemi() > 0 and n == 0: r.append(["s", _hb("Aday", "Targets"), _hb("bu mevkide kadromuzu güçlendirecek uygun oyuncu yok", "no one here would improve our squad"), false])
	r.append(["b", _hb("VERİ ANALİSTİ", "DATA ANALYST"), "", false])
	var X: Array = d.get("xgm", [])
	if X.is_empty(): r.append(["s", _hb("Rapor", "Report"), _hb("ilk oynadığın maçtan sonra", "after your first match"), false])
	else:
		var xa := 0.0; var xy := 0.0; var ga := 0; var gy := 0
		for x in X.slice(maxi(0, X.size() - 6)): xa += float(x[1]); xy += float(x[2]); ga += int(x[3]); gy += int(x[4])
		r.append(["s", _hb("Son %d maç · hücum", "Last %d games · attack") % mini(6, X.size()), "xG %.1f · %s %d" % [xa, _hb("gol", "goals"), ga], false])
		r.append(["s", _hb("Son %d maç · savunma", "Last %d games · defence") % mini(6, X.size()), "xGA %.1f · %s %d" % [xy, _hb("yenilen", "conceded"), gy], false])
		var yor := ""
		if ga + 1.5 < xa: yor = _hb("Pozisyon buluyoruz ama bitiremiyoruz: forvete takviye ya da bitiricilik antrenmanı.", "We create chances but don't finish them: a striker or finishing drills.")
		elif ga > xa + 1.5: yor = _hb("Golleri pozisyonun üstünde atıyoruz; bu şans sürmeyebilir.", "We score above our chances; that luck may not last.")
		elif gy > xy + 1.5: yor = _hb("Yediğimiz goller pozisyondan fazla: kaleci ya da savunma zayıf.", "We concede more than the chances we allow: goalkeeper or defence is weak.")
		elif xy > xa + 1.0: yor = _hb("Rakipler bizden çok pozisyon buluyor; orta sahayı güçlendir.", "Opponents create more than us; strengthen midfield.")
		else: yor = _hb("Sonuçlar oyunla uyumlu.", "Results match the performances.")
		r.append(["n", yor, "", false])
	return r
func scout_odak_degistir(yon: int) -> void: d.sco = posmod(int(d.get("sco", 0)) + yon, SCOUT_ODAK.size())
func _sd_isle() -> void:   # G66: transferi SD'ye bırakmışsan dönemde bir kez en iyi "Al" tavsiyesi
	if not var_mi() or not bool(d.get("sd", false)) or transfer_donemi() == 0 or _sp_yapildi("d") or transfer_hak() <= 0: return
	for x in transfer_adaylar():
		if float(x.b) <= kasa() * .6 and int(x.kaz) >= 3: _sp_alim(x, _hb("Sportif direktör", "The sporting director"), "d"); return

# ---------- Challenge modu (G145; CBM'nin "gerçek sonuçlarla devral" karşılığı, 19 Ara 2026) ----------
# veri/fikstur.json'da biten gerçek maçların skoru da durur (araclar/cbm-veri/km-gercek-skor.py, openfootball). Challenge,
# sezonun gerçekte oynanmış haftalarını gerçek skorlarla doldurur ve bir kulübü bugünkü yerinden devralırsın: lideri zirvede
# tut, kümedeki kulübü kurtar, ortadakini ilk dörde taşı. Hedef yönetim hedefi olur; sezon sonunda başarı yazılır.
# 38 kuralı devraldığın haftadan sayılır (d.th0). Kayıt d.ch.
var ch_sec := 0
var _ch_on: Array = []
func _gercek_skorlar(li: int) -> Array:   # haftalar: [[ev, dep, a, b], ...]; skoru olmayan maçta a = -1
	var f := FileAccess.get_file_as_string("res://veri/fikstur.json")
	var j = JsonOku.metin(f) if f != "" else null
	if not (j is Dictionary): return []
	var lg: Dictionary = veri.ligler[li]
	var H: Array = j.get("ligler", {}).get(str(lg.get("id", "")), [])
	var sira := {}
	for i in lg.takimlar.size(): sira[lg.takimlar[i].id] = i
	var r: Array = []
	for h in H:
		var w: Array = []
		for mc in h:
			if not (sira.has(mc[0]) and sira.has(mc[1])): return []
			w.append([sira[mc[0]], sira[mc[1]], int(mc[2]) if mc.size() >= 4 else -1, int(mc[3]) if mc.size() >= 4 else -1])
		r.append(w)
	return r
static func _biten_hafta(S: Array) -> int:   # baştan kesintisiz bütün maçları biten hafta sayısı
	var n := 0
	for w in S:
		if (w as Array).any(func(mc): return int(mc[2]) < 0): break
		n += 1
	return n
func challenge_listesi() -> Array:
	if not _ch_on.is_empty(): return _ch_on
	var r: Array = []
	for li in veri.ligler.size():
		var L: Dictionary = veri.ligler[li]
		if L.has("ust") or str(L.get("id", "")) == "mt": continue
		var S := _gercek_skorlar(li)
		var n: int = L.takimlar.size()
		if S.size() != 2 * (n - 1): continue
		var N := _biten_hafta(S)
		if N < 3 or N >= S.size() - 3: continue
		var P := {}; var AV := {}; var AA := {}
		for i in n: P[i] = 0; AV[i] = 0; AA[i] = 0
		for w in N:
			for mc in S[w]:
				var a := int(mc[2]); var b := int(mc[3])
				P[int(mc[0])] += 3 if a > b else (1 if a == b else 0); P[int(mc[1])] += 3 if b > a else (1 if a == b else 0)
				AV[int(mc[0])] += a - b; AV[int(mc[1])] += b - a; AA[int(mc[0])] += a; AA[int(mc[1])] += b
		var T: Array = range(n)
		T.sort_custom(func(x, y):   # puan durumuyla aynı sıralama (tablo())
			if P[x] != P[y]: return P[x] > P[y]
			if AV[x] != AV[y]: return AV[x] > AV[y]
			if AA[x] != AA[y]: return AA[x] > AA[y]
			return str(L.takimlar[x].ad) < str(L.takimlar[y].ad))
		var lad := str(L.ad)
		var tur := [["lider", 0, 1, _hb("Zirveyi koru", "Hold on to first place"), _hb("%s %d. haftada %d puanla lider; şampiyonluğu getir.", "%s lead after %d weeks with %d points; bring home the title.")],
			["avrupa", mini(7, n - 5), 4, _hb("İlk dörde taşı", "Reach the top four"), _hb("%s %d. hafta sonunda orta sıralarda (%d puan); takımı ilk dörde taşı.", "%s sit mid-table after %d weeks (%d points); take them into the top four.")],
			["kurtar", n - 2, n - 3, _hb("Kümede kal", "Beat the drop"), _hb("%s %d. hafta sonunda düşme hattında (%d puan); takımı ligde tut.", "%s are in the drop zone after %d weeks (%d points); keep them up.")]]
		for t in tur:
			var ti: int = T[clampi(int(t[1]), 0, n - 1)]
			r.append({"lig": li, "takim": ti, "tur": t[0], "hedef": int(t[2]), "hafta": N, "ad": "%s · %s · %s" % [t[3], str(L.takimlar[ti].ad), lad],
				"metin": (t[4] as String) % [str(L.takimlar[ti].ad), N, int(P[ti])], "sira": T.find(ti) + 1})
	_ch_on = r
	return r
func challenge_basla(i: int) -> bool:
	var C := challenge_listesi()
	if C.is_empty(): return false
	var c: Dictionary = C[posmod(i, C.size())]
	_orj_geri()
	yeni_sezon(int(c.lig), int(c.takim))
	var S := _gercek_skorlar(int(c.lig))
	var N: int = int(c.hafta)
	if S.size() != hafta_sayisi(): sil(); return false
	var rng := RandomNumberGenerator.new(); rng.seed = hash("ch|%d|%d" % [int(c.lig), int(c.takim)])
	for w in N:
		for j in (d.fikstur[w] as Array).size():
			var mc: Array = d.fikstur[w][j]; var g: Array = S[w][j]
			if int(mc[0]) != int(g[0]) or int(mc[1]) != int(g[1]): sil(); return false   # fikstür sırası tutmuyor
			mc[2] = int(g[2]); mc[3] = int(g[3])
			_gol_dagit(int(mc[0]), int(g[2]), rng); _gol_dagit(int(mc[1]), int(g[3]), rng)
	d.hafta = N; d.th0 = -N
	son_hafta = d.fikstur[N - 1]
	d.ch = {"tur": str(c.tur), "hedef": int(c.hedef), "hafta": N, "ad": str(c.ad)}
	d.hedef = {"k": 0 if int(c.hedef) == 1 else (2 if int(c.hedef) <= 4 else 4), "s": int(c.hedef)}
	gorunum = "tablo"; kip = "lig"
	mesaj = "CHALLENGE  ·  " + str(c.metin)
	kaydet()
	return true
func challenge_sonuc() -> String:
	if not d.has("ch"): return ""
	var ok := sira_biz() <= int(d.ch.hedef)
	return _hb(" · Challenge başarılı!", " · Challenge complete!") if ok else _hb(" · Challenge başarısız.", " · Challenge failed.")

# ---------- yönetim kurulu toplantısı (0.20.0): Champion Battle Manager'daki "kurul toplantısı ve kulübün işleri" (G58) ----------
# ve FM'deki yönetim kurulu isteklerinin lig karşılığı. Kurul yılda iki kez toplanır: sezon başında (yaz transfer dönemiyle) ve
# devre arasında (ara transfer dönemiyle). Her toplantıda menajer tek bir istek sunar: transfer bütçesi, antrenman tesisi,
# altyapı akademisi ya da güvenoyu. Beş üye oy verir (başkanın oyu iki sayılır); her üyenin tutumu güvene, kendi eğilimine
# ve işine göredir (mali işler kasaya, sportif işler sıraya, taraftar temsilcisi taraftar nabzına bakar; başkanın tarzı da
# işler). Tutumlar istek seçilirken görünür (kurulun nabzı). Kabul: bütçe kasaya girer ya da yatırım yapılır (kalıcı,
# en çok 2 seviye); güvenoyu güveni artırır. Ret: güven düşer. Üye adları kurmacadır (gerçek veri yok); başkan camia
# verisinden (CBM ile aynı). Kayıt d.kur ([{s, h, dn, i, ok, oy}]), d.tes, d.aka, d.mal.kd / d.mal.ky — user://km3-lig.json;
# Verilerimi sil / Ligi bırak siler. Tesis ve akademi yeni sezona taşınır.
const KURUL_ISTEK := [["Transfer bütçesi", "Transfer budget"], ["Antrenman tesisi", "Training facilities"], ["Altyapı akademisi", "Youth academy"], ["Güvenoyu", "Vote of confidence"]]
const KURUL_ROL := [["baskan", "Başkan", "Chairman"], ["mali", "Mali işler", "Finance"], ["sportif", "Sportif işler", "Football"], ["altyapi", "Altyapı", "Academy"], ["taraftar", "Taraftar temsilcisi", "Supporters' rep"]]
const KURUL_MAX := 2
const KURUL_BUTCE := .10   # maaş bütçesinin oranı: transfer bütçesi
const KURUL_TESIS := .06   # tesis yatırımının bedeli
const KURUL_AKA := .05     # akademi yatırımının bedeli
var kur_sec := 0
var _kurul_on := {}

func tesis() -> int: return clampi(int(d.get("tes", 0)), 0, KURUL_MAX) if var_mi() else 0
func akademi() -> int: return clampi(int(d.get("aka", 0)), 0, KURUL_MAX) if var_mi() else 0
static func istek_adi(i: int) -> String: return str(KURUL_ISTEK[clampi(i, 0, KURUL_ISTEK.size() - 1)][1 if Dil.en else 0])
func kurul_kararlari() -> Array: return (d.get("kur", []) as Array).filter(func(x): return int(x.s) == int(d.sezon)) if var_mi() else []
func _kurul_karar(dn: int) -> Dictionary:   # bu sezonun o toplantısındaki karar
	for x in kurul_kararlari():
		if int(x.dn) == dn: return x
	return {}
func kurul_acik() -> bool: return transfer_donemi() > 0 and _kurul_karar(transfer_donemi()).is_empty()
func kurul_istekleri() -> Array:   # sunulabilecek istekler (en üst seviyedeki yatırım yok)
	var r: Array = [0]
	if tesis() < KURUL_MAX: r.append(1)
	if akademi() < KURUL_MAX: r.append(2)
	r.append(3)
	return r
func kurul_istek() -> int:
	var I := kurul_istekleri()
	return int(I[clampi(kur_sec, 0, I.size() - 1)])
func istek_bedel(i: int) -> float:   # kasadan çıkan (yatırım); bütçe isteğinde kasaya giren eksi
	match i:
		0: return -maas_butcesi() * KURUL_BUTCE
		1: return maas_butcesi() * KURUL_TESIS
		2: return maas_butcesi() * KURUL_AKA
	return 0.0
func istek_aciklama(i: int) -> String:
	match i:
		0: return _hb("Kulübe ek kaynak: kurul kabul ederse kasaya %s girer (transfer için).", "Extra funds: if the board agrees, %s goes into the bank (for transfers).") % para(-istek_bedel(0))
		1: return _hb("Antrenman tesisine %s yatırım (seviye %d → %d): haftalık zindelik +1, sakatlık riski −%%6; kalıcı.", "Invest %s in the training ground (level %d → %d): fitness +1 a week, injury risk −6%%; permanent.") % [para(istek_bedel(1)), tesis(), tesis() + 1]
		2: return _hb("Altyapı akademisine %s yatırım (seviye %d → %d): her sezon +1 genç, potansiyel +%%4; kalıcı.", "Invest %s in the youth academy (level %d → %d): one more youngster a season, potential +4%%; permanent.") % [para(istek_bedel(2)), akademi(), akademi() + 1]
	return _hb("Para istemezsin; kurulun sana güvendiğini açıkça söylemesini istersin. Kabul: güven +4. Ret herkesin önünde olur.", "You ask for no money, only a public show of support. Accepted: confidence +4. A refusal is public.")

func kurul_uyeleri() -> Array:   # [{r: rol, n: ad, e: eğilim}] — başkan camia verisinden, ötekiler kurmaca
	if not var_mi(): return []
	var a := "%d|%d" % [int(d.lig), biz()]
	if _kurul_on.get("a", "") == a: return _kurul_on.r
	var rng := RandomNumberGenerator.new(); rng.seed = hash(_ck(biz()) + "|kurul")
	var r: Array = []
	var bk: String = baskan()[0]
	for j in KURUL_ROL.size():
		var ad := bk if j == 0 and bk != "" else _genc_ad(rng)
		r.append({"r": str(KURUL_ROL[j][0]), "n": ad, "e": rng.randi_range(-8, 8)})
	_kurul_on = {"a": a, "r": r}
	return r
static func rol_adi(r: String) -> String:
	for x in KURUL_ROL:
		if x[0] == r: return str(x[2] if Dil.en else x[1])
	return r

func kurul_puan(u: Dictionary, i: int) -> int:   # üyenin isteğe tutumu (≥60 destek, 45–59 çekimser, <45 karşı)
	var p := float(guven()) + float(u.e)
	var tarz: String = baskan()[1]
	match str(u.r):
		"mali":
			if kasa() < 0.0: p -= 14.0
			if i == 0: p -= 8.0
			elif i in [1, 2]: p -= 10.0 if kasa() < istek_bedel(i) * 2.0 else 3.0
			else: p += 6.0
		"sportif":
			if i in [0, 1]: p += 6.0
			if int(d.hafta) >= yaz_son_hafta(): p += clampf(2.0 * (hedef_sira() - sira_biz()), -10.0, 10.0)
		"altyapi":
			if i == 2: p += 12.0
			elif i == 0: p -= 3.0
		"taraftar":
			p += (taraftar() - 55) * .5
			if i == 0: p += 5.0
		"baskan":
			if tarz == TARZ.mali: p += -10.0 if i == 0 else (4.0 if i == 3 else 0.0)
			elif tarz == TARZ.altyapici: p += 12.0 if i == 2 else 0.0
			elif tarz == TARZ.sabirsiz: p += (guven() - 60) * .6
			elif tarz == TARZ.populist: p += 8.0 if i == 0 else (3.0 if i == 1 else 0.0)
			elif tarz == TARZ.vizyoner: p += 10.0 if i == 1 else (5.0 if i == 2 else 0.0)
	return clampi(roundi(p), 0, 99)
static func tutum(p: int) -> int: return 2 if p >= 60 else (1 if p >= 45 else 0)   # 2 destek, 1 çekimser, 0 karşı
static func tutum_adi(t: int) -> String: return Lig._hb(["karşı", "çekimser", "destek"][clampi(t, 0, 2)], ["against", "undecided", "for"][clampi(t, 0, 2)])
func kurul_oylari(i: int) -> Array:   # her üyenin tutumu
	return kurul_uyeleri().map(func(u): return tutum(kurul_puan(u, i)))
static func oy_sonucu(oy: Array) -> bool:   # başkanın oyu iki sayılır; destek ≥ 3 ve karşıdan fazla
	var de := 0; var ka := 0
	for j in oy.size():
		var w := 2 if j == 0 else 1
		if int(oy[j]) == 2: de += w
		elif int(oy[j]) == 0: ka += w
	return de >= 3 and de > ka
static func oy_ozet(oy: Array) -> String:
	var n := [0, 0, 0]
	for o in oy: n[int(o)] += 1
	return Lig._hb("%d destek · %d çekimser · %d karşı", "%d for · %d undecided · %d against") % [n[2], n[1], n[0]]

func kurul_sun() -> bool:   # döndürür: kabul edildi mi
	if not kurul_acik(): return false
	var i := kurul_istek()
	if i in [1, 2] and kasa() < istek_bedel(i):
		mesaj = _hb("Kasa yetmiyor: yatırım için %s gerekli, kasada %s.", "Not enough money: the investment needs %s, %s in the bank.") % [para(istek_bedel(i)), para(kasa())]
		return false
	var oy := kurul_oylari(i)
	var ok := oy_sonucu(oy)
	if not d.has("kur"): d.kur = []
	d.kur.append({"s": int(d.sezon), "h": int(d.hafta), "dn": transfer_donemi(), "i": i, "ok": ok, "oy": oy, "b": snappedf(absf(istek_bedel(i)), .01)})
	if ok:
		match i:
			0: d.kasa = snappedf(kasa() - istek_bedel(0), .001); _mal_ekle("kd", -istek_bedel(0))
			1: d.kasa = snappedf(kasa() - istek_bedel(1), .001); _mal_ekle("ky", istek_bedel(1)); d.tes = tesis() + 1
			2: d.kasa = snappedf(kasa() - istek_bedel(2), .001); _mal_ekle("ky", istek_bedel(2)); d.aka = akademi() + 1
	kur_sec = 0
	mesaj = _hb("Yönetim kurulu \"%s\" isteğini kabul etti (%s).", "The board approved \"%s\" (%s).") % [istek_adi(i), oy_ozet(oy)] if ok else _hb("Yönetim kurulu \"%s\" isteğini reddetti (%s).", "The board turned down \"%s\" (%s).") % [istek_adi(i), oy_ozet(oy)]
	kaydet()
	return ok

func kurul_guven() -> float:   # bu sezonun kararları: güvenoyu +4, ret −2 (sabırsız başkan −3)
	var g := 0.0
	for x in kurul_kararlari():
		if bool(x.ok) and int(x.i) == 3: g += 4.0
		elif not bool(x.ok): g -= 3.0 if baskan()[1] == TARZ.sabirsiz else 2.0
	return g

func kurul_ozet() -> String:   # kulüp raporu: "Tesis 1 · Akademi 0 · bu sezon 1 kabul, 0 ret"
	if not var_mi(): return ""
	var k := 0; var r := 0
	for x in kurul_kararlari():
		if bool(x.ok): k += 1
		else: r += 1
	return _hb("Tesis %d · Akademi %d · bu sezon %d kabul, %d ret", "Facilities %d · Academy %d · this season %d approved, %d refused") % [tesis(), akademi(), k, r]

func kurul_raporu() -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]
	var r: Array = []
	if not var_mi(): return r
	var dn := transfer_donemi()
	var U := kurul_uyeleri()
	r.append(["b", "YÖNETİM KURULU TOPLANTISI", "", false])
	if kurul_acik():
		var i := kurul_istek()
		r.append(["s", _hb("Sezon başı toplantısı", "Pre-season meeting") if dn == 1 else _hb("Devre arası toplantısı", "Mid-season meeting"), _hb("açık · %d hafta kaldı", "open · %d weeks left") % transfer_kalan_hafta(), true])
		r.append(["s", _hb("İsteğin", "Your request"), istek_adi(i), true])
		r.append(["n", istek_aciklama(i), "", false])
		r.append(["b", "KURULUN NABZI", "", false])
		var oy := kurul_oylari(i)
		for j in U.size(): r.append(["s", "%s · %s" % [rol_adi(str(U[j].r)), str(U[j].n)], tutum_adi(int(oy[j])) + (" (×2)" if j == 0 else ""), int(oy[j]) == 2])
		r.append(["s", _hb("Beklenen sonuç", "Likely outcome"), _hb("kabul", "approved") if oy_sonucu(oy) else _hb("ret", "refused"), false])
		r.append(["n", oy_ozet(oy) + _hb(" (başkanın oyu iki sayılır)", " (the chairman's vote counts twice)"), "", false])
	else:
		var u := ucretsiz_hafta()
		var son := _kurul_karar(dn) if dn > 0 else {}
		var sonraki := _hb("Sıradaki toplantı %d. haftada (devre arası).", "Next meeting in week %d (mid-season).") % (u + 1) if int(d.hafta) < u else _hb("Sıradaki toplantı yeni sezonun başında.", "Next meeting at the start of the new season.")
		r.append(["n", (_hb("Bu toplantıda isteğin oylandı. ", "Your request has been voted on. ") if not son.is_empty() else _hb("Kurul sezon başında ve devre arasında toplanır. ", "The board meets before the season and at mid-season. ")) + sonraki, "", false])
		r.append(["b", "KURUL ÜYELERİ", "", false])
		for j in U.size(): r.append(["s", rol_adi(str(U[j].r)), str(U[j].n), false])
	r.append(["b", "KARARLAR", "", false])
	var K := kurul_kararlari()
	if K.is_empty(): r.append(["n", _hb("Bu sezon kurula henüz istek sunulmadı.", "No requests put to the board yet this season."), "", false])
	for x in K:
		r.append(["s", "%s · %s" % [_hb("Sezon başı", "Pre-season") if int(x.dn) == 1 else _hb("Devre arası", "Mid-season"), istek_adi(int(x.i))], (_hb("kabul", "approved") if bool(x.ok) else _hb("ret", "refused")) + "  ·  " + _hb("%d destek", "%d for") % (x.oy as Array).filter(func(o): return int(o) == 2).size(), bool(x.ok)])
	r.append(["b", "YATIRIMLAR", "", false])
	r.append(["s", _hb("Antrenman tesisi", "Training facilities"), _hb("seviye %d", "level %d") % tesis() + (_hb("  ·  zindelik +%d/hafta, sakatlık −%%%d", "  ·  fitness +%d/week, injuries −%d%%") % [tesis(), 6 * tesis()] if tesis() > 0 else ""), tesis() > 0])
	r.append(["s", _hb("Altyapı akademisi", "Youth academy"), _hb("seviye %d", "level %d") % akademi() + (_hb("  ·  +%d genç, potansiyel +%%%d", "  ·  +%d youngster, potential +%d%%") % [mini(1, akademi()), 4 * akademi()] if akademi() > 0 else ""), akademi() > 0])
	r.append(["b", "KURUL SEKRETERİNİN NOTU", "", false])
	r.append(["n", _hb("Her toplantıda tek istek sunulur. Başkanın oyu iki sayılır; en az üç destek oyu ve karşıdan fazla destek gerekir. Üyeler güvene, kendi işlerine ve başkanın tarzına göre karar verir: kasa eksideyse mali işler, hedefin gerisindeyse sportif işler, taraftar huzursuzsa temsilcisi direnir. Reddedilen istek güveni düşürür.", "One request per meeting. The chairman's vote counts twice; at least three votes for and more for than against are needed. Members weigh your standing, their own brief and the chairman's style: finance resists when the bank is in the red, football when we trail the target, the supporters' rep when the fans are restless. A refusal costs confidence."), "", false])
	return r

func kurul_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan); karar d.hafta = h'de olduysa w = max(0, h − 1)
	var r: Array = []
	for x in kurul_kararlari():
		if maxi(0, int(x.h) - 1) != w: continue
		var i := int(x.i)
		if bool(x.ok):
			var ek := ""
			match i:
				0: ek = _hb(" Kasaya %s girdi.", " %s goes into the bank.") % para(float(x.get("b", 0.0)))
				1: ek = _hb(" Antrenman tesisi büyüyor.", " The training ground is being expanded.")
				2: ek = _hb(" Akademiye yatırım yapılıyor.", " The academy gets new investment.")
				3: ek = _hb(" Kurul menajerin arkasında.", " The board stands behind the manager.")
			r.append(_hb("Yönetim kurulu \"%s\" isteğini kabul etti (%s).", "Board meeting: \"%s\" approved (%s).") % [istek_adi(i), oy_ozet(x.oy)] + ek)
		else:
			r.append(_hb("Yönetim kurulu \"%s\" isteğini reddetti (%s). Güven sarsıldı.", "Board meeting: \"%s\" turned down (%s). Confidence shaken.") % [istek_adi(i), oy_ozet(x.oy)])
	return r

# ---------- arşiv (0.21.0): biten sezonların kalıcı kaydı — son puan durumu, transferler, kurul kararları, karşılaştırma ----------
# Champion Battle Manager'daki kalıcı arşivin (Gelişim Defteri G51) ve FM'deki kulüp/lig geçmişinin karşılığı. Kaynak d.tarih
# (sezon sonunda "tb": [[kulüp, G, B, M, A, Y, P], ...] sırayla), d.tr / d.tg (transferler, "s" sezonu), d.kur (kurul kararları).
# Ayrı kayıt yok: hepsi km3-lig.json'da; Ligi bırak / Verilerimi sil siler.
var ar_sec := 0      # 0 = en yeni biten sezon
func arsiv_sezonlari() -> Array:   # biten sezonlar, yeniden eskiye
	if not var_mi(): return []
	var T: Array = (d.get("tarih", []) as Array).duplicate()
	T.reverse()
	return T
func arsiv_kayit() -> Dictionary:
	var A := arsiv_sezonlari()
	return {} if A.is_empty() else A[clampi(ar_sec, 0, A.size() - 1)]
func _arsiv_onceki(s: int) -> Dictionary:
	var o: Dictionary = {}
	for x in d.get("tarih", []):
		if int(x.s) < s and (o.is_empty() or int(x.s) > int(o.s)): o = x
	return o
static func _fark(a: int, b: int, ters := false) -> String:   # "+3" / "−2" / "="; ters: küçük iyidir (sıra)
	var f := (b - a) if ters else (a - b)
	return "=" if f == 0 else ("+%d" % f if f > 0 else "−%d" % -f)

func arsiv_raporu(kisa := false) -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]; kisa: VR (tabloda ilk üç + biz)
	var r: Array = []
	if not var_mi(): return r
	var x := arsiv_kayit()
	if x.is_empty():
		r.append(["b", "ARŞİV", "", false])
		r.append(["n", _hb("İlk sezonun sürüyor. Sezon bitince son puan durumu, transferler, kurul kararları ve geçen sezonla karşılaştırma buraya yazılır.", "Your first season is under way. When it ends, the final table, transfers, board decisions and a comparison with the season before are kept here."), "", false])
		return r
	var s := int(x.s); var sam := int(x.sam)
	r.append(["b", _hb("%s SEZONU", "%s SEASON") % sezon_adi_no(s), "", false])
	r.append(["s", _hb("Şampiyon", "Champions"), _ta(x, sam) if sam >= 0 else "—", sam == _tbz(x)])
	if str(x.get("kume", "")) != "": r.append(["s", _hb("Küme", "Division"), str(x.kume), true])
	r.append(["s", _hb("Sıramız · puan", "Our position · points"), "%d. / %d  ·  %d" % [int(x.sira), int(x.n), int(x.P)], false])
	if str(x.get("kral", "")) != "": r.append(["s", _hb("Gol kralı", "Top scorer"), str(x.kral), false])
	if str(x.get("mo", "")) != "": r.append(["s", _hb("Sezonun maçın adamı", "Most player of the match awards"), str(x.mo), false])
	if x.has("hs"): r.append(["s", _hb("Yönetimin hedefi", "Board's target"), hedef_sonuc(int(x.sira), int(x.hs)), false])
	var ax: Array = x.get("xg", [])
	if ax.size() == 5 and int(ax[4]) > 0: r.append(["s", _hb("xG · atılan - yenilen", "xG · for - against"), "%.1f - %.1f  ·  %s %d - %d" % [float(ax[0]), float(ax[1]), _hb("gol", "goals"), int(ax[2]), int(ax[3])], false])   # 0.22.0
	var kp: Array = x.get("kp", [])
	if kp.size() == 2: r.append(["s", _hb("Hazırlık kampı", "Pre-season camp"), "%s  ·  %s" % [kamp_adi(int(kp[0])), str(kp[1])], false])   # 0.24.0
	if x.has("mr"): r.append(["s", _hb("Mali sonuç · denetim", "Financial result · rules"), "%s  ·  %s" % [para(float(x.mr)), _hb("kural aşıldı", "limit broken") if bool(x.get("mdi", false)) else _hb("uygun", "compliant")], bool(x.get("mdi", false))])   # 0.23.0
	r.append(["b", "SON PUAN DURUMU", "", false])
	var tb: Array = x.get("tb", [])
	if tb.is_empty():
		r.append(["n", _hb("Bu sezon arşiv tutulmadan önce bitti; yalnız karnesi var.", "This season ended before the archive was kept; only its record survives."), "", false])
	for k in tb.size():
		var t: Array = tb[k]
		var i := int(t[0])
		if kisa and k >= 3 and i != _tbz(x): continue
		var o := int(t[1]) + int(t[2]) + int(t[3]); var av := int(t[4]) - int(t[5])
		r.append(["s", "%d. %s" % [k + 1, _ta(x, i)], "%d  %d-%d-%d  %s%d  %d" % [o, int(t[1]), int(t[2]), int(t[3]), "+" if av > 0 else "", av, int(t[6])], i == _tbz(x)])
	if not kisa:
		r.append(["b", "TRANSFERLER", "", false])
		var gel := transferler().filter(func(y): return int(y.s) == s)
		var git := gidenler().filter(func(y): return int(y.s) == s)
		if gel.is_empty() and git.is_empty(): r.append(["n", _hb("Bu sezon transfer yapılmadı.", "No transfers this season."), "", false])
		var net := 0.0
		for y in gel:
			net += float(y.b)
			r.append(["s", _hb("Gelen · %s (%s) · %s", "In · %s (%s) · %s") % [str(y.n), mevki_adi(str(y.m)), _kul(y, "kisa")], para(float(y.b)), false])
		for y in git:
			net -= float(y.b)
			r.append(["s", _hb("Giden · %s (%s) · %s", "Out · %s (%s) · %s") % [str(y.n), mevki_adi(str(y.m)), _kul(y, "kisa")], para(float(y.b)), false])
		if not gel.is_empty() or not git.is_empty():
			r.append(["s", _hb("Net harcama", "Net spend"), ("−" if net < 0 else "") + para(absf(net)), false])
		var K := (d.get("kur", []) as Array).filter(func(y): return int(y.s) == s)
		if not K.is_empty():
			r.append(["b", "KURUL KARARLARI", "", false])
			for y in K:
				r.append(["s", "%s · %s" % [_hb("Sezon başı", "Pre-season") if int(y.dn) == 1 else _hb("Devre arası", "Mid-season"), istek_adi(int(y.i))], _hb("kabul", "approved") if bool(y.ok) else _hb("ret", "refused"), bool(y.ok)])
	var o := _arsiv_onceki(s)
	r.append(["b", "GEÇEN SEZONLA KARŞILAŞTIRMA", "", false])
	if o.is_empty():
		r.append(["n", _hb("Arşivdeki ilk sezon; karşılaştırılacak önceki sezon yok.", "The first season in the archive; there is no earlier one to compare."), "", false])
	else:
		var oav := int(o.A) - int(o.Y); var xav := int(x.A) - int(x.Y)
		r.append(["s", _hb("Sıra", "Position") + "  (%s)" % sezon_adi_no(int(o.s)), "%d. → %d.  (%s)" % [int(o.sira), int(x.sira), _fark(int(x.sira), int(o.sira), true)], int(x.sira) < int(o.sira)])
		r.append(["s", _hb("Puan", "Points"), "%d → %d  (%s)" % [int(o.P), int(x.P), _fark(int(x.P), int(o.P))], int(x.P) > int(o.P)])
		r.append(["s", _hb("Atılan gol", "Goals scored"), "%d → %d  (%s)" % [int(o.A), int(x.A), _fark(int(x.A), int(o.A))], int(x.A) > int(o.A)])
		r.append(["s", _hb("Yenilen gol", "Goals conceded"), "%d → %d  (%s)" % [int(o.Y), int(x.Y), _fark(int(x.Y), int(o.Y))], int(x.Y) < int(o.Y)])
		r.append(["s", _hb("Averaj", "Goal difference"), "%s%d → %s%d" % ["+" if oav > 0 else "", oav, "+" if xav > 0 else "", xav], xav > oav])
	if not kisa:
		r.append(["b", "KULÜP REKORLARI", "", false])
		var T: Array = d.get("tarih", [])
		var bs: Dictionary = T[0]; var bp: Dictionary = T[0]; var bg: Dictionary = T[0]
		for y in T:
			if int(y.sira) < int(bs.sira): bs = y
			if int(y.P) > int(bp.P): bp = y
			if int(y.A) > int(bg.A): bg = y
		r.append(["s", _hb("En iyi sıra", "Highest finish"), "%d.  ·  %s" % [int(bs.sira), sezon_adi_no(int(bs.s))], int(bs.s) == s])
		r.append(["s", _hb("En çok puan", "Most points"), "%d  ·  %s" % [int(bp.P), sezon_adi_no(int(bp.s))], int(bp.s) == s])
		r.append(["s", _hb("En çok gol", "Most goals"), "%d  ·  %s" % [int(bg.A), sezon_adi_no(int(bg.s))], int(bg.s) == s])
		r.append(["b", "ARŞİVCİNİN NOTU", "", false])
		r.append(["n", _hb("Arşiv biten her sezonu saklar: son puan durumu, gelen ve giden oyuncular, kurulun kararları. Sezon satırında ‹ › ile eski sezonlara bak.", "The archive keeps every finished season: the final table, players in and out, and the board's decisions. Use ‹ › on the season row to look back."), "", false])
	return r

# ---------- 0.22.0 gol beklentisi (G129: maçın akışı, xG yarışı; CBM'deki xG tablosunun lig karşılığı) ----------
# Yalnız 3B oynanan lig maçlarımız: [hafta, xG biz, xG rakip, gol biz, gol rakip]. Simüle maçlarda xG yok.
func xg_yaz(xa: float, xy: float, ga: int, gy: int) -> void:
	if not var_mi(): return
	if not d.has("xgm"): d.xgm = []
	d.xgm.append([int(d.hafta) + 1, snappedf(xa, .01), snappedf(xy, .01), ga, gy])
func xg_maclari() -> Array: return d.get("xgm", []) if var_mi() else []
func xg_sezon() -> Array:   # [xG atılan, xG yenilen, gol atılan, gol yenilen, maç]
	var r := [0.0, 0.0, 0, 0, 0]
	for m in xg_maclari():
		r[0] += float(m[1]); r[1] += float(m[2]); r[2] += int(m[3]); r[3] += int(m[4]); r[4] += 1
	r[0] = snappedf(r[0], .01); r[1] = snappedf(r[1], .01)
	return r
func xg_yorum() -> String:   # analistin notu: bitiricilik ve savunma beklentiye göre
	var X := xg_sezon()
	if int(X[4]) == 0: return ""
	var h: float = float(X[2]) - float(X[0]); var s: float = float(X[1]) - float(X[3])
	var a := ""
	if h >= 1.0: a = _hb("Forvetler beklentinin %.1f gol üstünde bitiriyor.", "The forwards are finishing %.1f goals above expectation.") % h
	elif h <= -1.0: a = _hb("Fırsatlar harcanıyor: beklentinin %.1f gol altındayız.", "Chances are going begging: %.1f goals below expectation.") % -h
	else: a = _hb("Attığımız gol, yarattığımız fırsatlara denk.", "Our goals match the chances we create.")
	if s >= 1.0: a += " " + _hb("Savunma ve kaleci beklenenden %.1f gol az yedirdi.", "The defence and keeper have conceded %.1f fewer than expected.") % s
	elif s <= -1.0: a += " " + _hb("Beklenenden %.1f gol fazla yedik.", "We have conceded %.1f more than expected.") % -s
	return a

# ---------- 0.24.0 hazırlık kampı (G62: kariyer yaz kampında başlar; FM'deki sezon öncesi kamp ve hazırlık maçları) ----------
# Sezonun ilk maçından önce (hafta 0) kamp yeri seçilir: zindelik sezona daha yüksek başlar, takım uyumu ilk haftalarda güce
# eklenir (KAMP_SURE haftada söner), hazırlık maçları başka liglerin kulüplerine karşı oynanır (sonuç uyuma eklenir). Bedel
# kasadan (MALİYE "Hazırlık kampı"); yurt dışı turunda maç ve forma geliri gelir. Seçilmezse ilk maçta yardımcı kurar (G10:
# devredilebilen iş varsayılan olarak yardımcıda). Kayıt d.kamp = {k, a (yardımcı mı), z, u, b, g, m: [[lig, kulüp, atılan, yenilen], ...]},
# sezon bitince tarihçeye "kp" — user://km3-lig.json; Verilerimi sil / Ligi bırak siler. Eski kayıtta kamp yok: etkisi 0.
# [TR ad, EN ad, bedel (maaş bütçesinin oranı), zindelik +, uyum (güç), hazırlık maçı, rakip düzeyi (str farkı), gelir oranı]
const KAMP := [["Kendi tesislerimizde", "At our training ground", 0.0, 2, .5, 1, -1, 0.0],
	["Dağ kampı", "Mountain camp", .015, 6, 1.0, 2, 0, 0.0],
	["Yüksek irtifa kampı", "Altitude camp", .025, 10, .8, 2, 0, 0.0],
	["Sıcak iklim kampı", "Warm-weather camp", .02, 5, 1.4, 3, 0, 0.0],
	["Yurt dışı turu", "Overseas tour", .05, 3, 1.2, 3, 2, .045]]
const KAMP_SURE := 8
var kamp_sec := 1

static func kamp_adi(k: int) -> String: return str(KAMP[clampi(k, 0, KAMP.size() - 1)][1 if Dil.en else 0])
func kamp() -> Dictionary: return d.get("kamp", {}) if var_mi() else {}
func kamp_acik() -> bool: return var_mi() and not bitti() and int(d.hafta) == 0 and not d.has("kamp")
func kamp_bedel(k: int) -> float: return maas_butcesi() * float(KAMP[k][2])
func kamp_gelir(k: int) -> float: return maas_butcesi() * float(KAMP[k][7])
func kamp_yetiyor(k: int) -> bool: return kamp_bedel(k) - kamp_gelir(k) <= 0.0 or kasa() >= kamp_bedel(k)
func kamp_secilen() -> int: return clampi(kamp_sec, 0, KAMP.size() - 1)

func kamp_etki(w := -1) -> float:   # güce eklenen (biz): uyum, ilk KAMP_SURE haftada söner
	if not var_mi() or not d.has("kamp"): return 0.0
	var h := int(d.hafta) if w < 0 else w
	return float(d.kamp.u) * clampf(float(KAMP_SURE - h) / KAMP_SURE, 0.0, 1.0)
func kamp_moral() -> int: return roundi(kamp_etki() * 3.0)   # 3B maçta oyuncularımızın moraline (ilk haftalar)

func yardimci_kamp() -> int:   # yardımcının seçimi: kasaya ve başkanın tarzına göre
	if kasa() <= 0.0: return 0
	if baskan()[1] == TARZ.mali: return 1 if kasa() >= kamp_bedel(1) * 3.0 else 0
	if kasa() >= kamp_bedel(3) * 3.0: return 3
	return 1 if kasa() >= kamp_bedel(1) * 2.0 else 0

func _kamp_rakipler(k: int) -> Array:   # hazırlık maçı rakipleri: başka liglerden, düzeyi bize yakın (turda daha güçlü)
	var rng := RandomNumberGenerator.new(); rng.seed = hash("%d|%d|%d|kamp|%d" % [int(d.lig), biz(), int(d.sezon), k])
	var bs := int(takim(biz()).get("str", 5)) + int(KAMP[k][6])
	var A: Array = []
	for fark in [0, 1, 2, 3]:
		A.clear()
		for li in veri.ligler.size():
			if li == int(d.lig) or str(veri.ligler[li].id) == "mt": continue
			var T: Array = veri.ligler[li].takimlar
			for ti in T.size():
				if absi(int(T[ti].get("str", 5)) - bs) <= fark: A.append([li, ti])
		if A.size() >= 8: break
	var r: Array = []
	while r.size() < int(KAMP[k][5]) and not A.is_empty():
		r.append(A.pop_at(rng.randi_range(0, A.size() - 1)))
	return r

func kamp_yap(k := -1) -> bool:   # k < 0: yardımcı seçer; döndürür: kamp kuruldu mu
	if not kamp_acik(): return false
	var a := k < 0
	if a: k = yardimci_kamp()
	k = clampi(k, 0, KAMP.size() - 1)
	if not kamp_yetiyor(k):
		mesaj = _hb("Kasa yetmiyor: %s için %s gerekli, kasada %s.", "Not enough money: %s needs %s, %s in the bank.") % [kamp_adi(k), para(kamp_bedel(k)), para(kasa())]
		return false
	var rng := RandomNumberGenerator.new(); rng.seed = hash("%d|%d|%d|hazirlik" % [int(d.lig), biz(), int(d.sezon)])
	var gb := float(d.guc[biz()])
	var u := float(KAMP[k][4])
	var M: Array = []
	for x in _kamp_rakipler(k):
		var t: Dictionary = veri.ligler[int(x[0])].takimlar[int(x[1])]
		var gr := float(Taktik.kadro_kur(t, veri.ligler[int(x[0])].id).get("guc", 40.0 + 9.0 * float(t.get("str", 5))))
		var ga := _poisson(1.3 * exp(.016 * (gb - gr)), rng); var gy := _poisson(1.3 * exp(.016 * (gr - gb)), rng)
		M.append([int(x[0]), int(x[1]), ga, gy])
		u += .3 if ga > gy else (.15 if ga == gy else 0.0)
	var z := int(KAMP[k][3]) + tesis()   # 0.20.0: antrenman tesisi kampta da işler
	var b := kamp_bedel(k); var g := kamp_gelir(k)
	d.kamp = {"k": k, "a": a, "z": z, "u": snappedf(u, .01), "b": snappedf(b, .01), "g": snappedf(g, .01), "m": M}
	d.zin = clampi(ZIN_BASLA + z, 30, 100)
	d.kasa = snappedf(kasa() - b + g, .001); _mal_ekle("kp", b); _mal_ekle("kt", g)
	mesaj = (_hb("Yardımcın kampı kurdu: ", "Your assistant organised the camp: ") if a else _hb("Hazırlık kampı: ", "Pre-season camp: ")) + kamp_adi(k) + "  ·  " + _hb("hazırlık maçları ", "friendlies ") + kamp_karne()
	kaydet()
	return true

func kamp_karne(x: Dictionary = {}) -> String:   # "2G 1B 0M" / "2W 1D 0L"
	var m: Array = (x if not x.is_empty() else kamp()).get("m", [])
	var n := [0, 0, 0]
	for r in m: n[0 if int(r[2]) > int(r[3]) else (1 if int(r[2]) == int(r[3]) else 2)] += 1
	return _hb("%dG %dB %dM", "%dW %dD %dL") % n
func kamp_mac_metni(r: Array) -> String:   # "Kulüp (Ülke) 2-1"
	var L: Dictionary = veri.ligler[int(r[0])]
	return "%s (%s)" % [str(L.takimlar[int(r[1])].ad), Dil.cevir(str(L.get("ulke", ""))) if Dil.en else str(L.get("ulke", ""))]

func kamp_ozet() -> String:   # kulüp raporu: "Dağ kampı · 1G 1B 0M · uyum +1,2"
	if not d.has("kamp"): return _hb("Kampa gidilmedi", "No camp")
	return "%s  ·  %s  ·  %s %s" % [kamp_adi(int(d.kamp.k)), kamp_karne(), _hb("uyum", "cohesion"), _ondalik(kamp_etki())]

func kamp_aciklama(k: int) -> String:
	var t := _hb("Zindelik +%d, uyum +%s güç, %d hazırlık maçı.", "Fitness +%d, cohesion +%s, %d friendlies.") % [int(KAMP[k][3]) + tesis(), _ondalik(float(KAMP[k][4])), int(KAMP[k][5])]
	match k:
		0: t += " " + _hb("Masrafsız; takım evinde, ama hazırlık ince kalır.", "No cost; the squad stays at home, but preparation is thin.")
		1: t += " " + _hb("Serin hava, dengeli yüklenme; çoğu kulübün tercihi.", "Cool air, balanced workload; most clubs' choice.")
		2: t += " " + _hb("Yüksek irtifa kondisyonu en çok artırır; takım içi bağ biraz geride kalır.", "Altitude builds fitness most; team bonding lags a little.")
		3: t += " " + _hb("Ilık havada üç maç: uyum en çok burada gelişir.", "Three games in mild weather: cohesion grows most here.")
		4: t += " " + _hb("Güçlü rakiplerle üç maç; maç ve forma geliri masrafın çoğunu karşılar, yolculuk yorar.", "Three games against strong sides; gate and shirt income covers most of the cost, travel tires the squad.")
	return t

func kamp_raporu() -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]
	var r: Array = []
	if not var_mi(): return r
	r.append(["b", "HAZIRLIK KAMPI", "", false])
	if kamp_acik():
		var k := kamp_secilen()
		r.append(["s", _hb("Kamp yeri", "Camp"), kamp_adi(k), true])
		r.append(["n", kamp_aciklama(k), "", false])
		r.append(["s", _hb("Bedel · gelir", "Cost · income") if kamp_gelir(k) > 0.0 else _hb("Bedel", "Cost"), ("%s  ·  %s" % [para(kamp_bedel(k)), para(kamp_gelir(k))]) if kamp_gelir(k) > 0.0 else (para(kamp_bedel(k)) if k > 0 else "—"), false])
		r.append(["s", _hb("Kasa", "Balance"), para(kasa()) + ("" if kamp_yetiyor(k) else _hb("  ·  yetmiyor", "  ·  not enough")), not kamp_yetiyor(k)])
		r.append(["b", "SEÇENEKLER", "", false])
		for j in KAMP.size():
			r.append(["s", kamp_adi(j), "%s  ·  %s +%d  ·  %s +%s" % [para(kamp_bedel(j) - kamp_gelir(j)) if j > 0 else "—", _hb("zindelik", "fitness"), int(KAMP[j][3]) + tesis(), _hb("uyum", "cohesion"), _ondalik(float(KAMP[j][4]))], j == k])
		r.append(["b", "KONDİSYONERİN NOTU", "", false])
		r.append(["n", _hb("Sezon hazırlık kampıyla açılıyor. Kamp yerini seçip Kampa git'e bas; seçmeden maça çıkarsan yardımcın bütçeye uygun bir kamp kurar (%s).", "The season opens with pre-season camp. Pick a camp and press Go to camp; if you play without choosing, your assistant books one that suits the budget (%s).") % kamp_adi(yardimci_kamp()), "", false])
		return r
	var x := kamp()
	if x.is_empty():
		r.append(["n", _hb("Bu sezon kampa gidilmedi; takım hazırlığını ligde yapıyor.", "No camp this season; the team is getting match-fit in the league."), "", false])
		return r
	r.append(["s", _hb("Kamp yeri", "Camp"), kamp_adi(int(x.k)) + (_hb("  ·  yardımcı seçti", "  ·  assistant's choice") if bool(x.get("a", false)) else ""), true])
	r.append(["s", _hb("Bedel · gelir", "Cost · income") if float(x.g) > 0.0 else _hb("Bedel", "Cost"), ("%s  ·  %s" % [para(float(x.b)), para(float(x.g))]) if float(x.g) > 0.0 else (para(float(x.b)) if float(x.b) > 0.0 else "—"), false])
	r.append(["s", _hb("Zindelik", "Fitness"), "+%d  ·  %s %s" % [int(x.z), zindelik_adi(zindelik()), yuzde(zindelik())], false])
	r.append(["s", _hb("Takım uyumu (güç)", "Team cohesion"), "+%s  ·  %s" % [_ondalik(kamp_etki()), _hb("%d. haftada söner", "fades by week %d") % KAMP_SURE], kamp_etki() > 0.0])
	r.append(["b", "HAZIRLIK MAÇLARI", "", false])
	for m in x.get("m", []):
		var ga := int(m[2]); var gy := int(m[3])
		r.append(["s", kamp_mac_metni(m), "%d-%d  ·  %s" % [ga, gy, _hb("galibiyet", "win") if ga > gy else (_hb("beraberlik", "draw") if ga == gy else _hb("yenilgi", "defeat"))], ga > gy])
	r.append(["s", _hb("Hazırlık maçları", "Friendlies"), kamp_karne(), false])
	r.append(["b", "KONDİSYONERİN NOTU", "", false])
	var n := _hb("Kamp bitti; takım sezona %s başlıyor.", "Camp is over; the team starts the season %s.") % (_hb("çok zinde", "very sharp") if zindelik() >= 90 else _hb("zinde", "fit"))
	if (x.get("m", []) as Array).size() > 0: n += " " + _hb("Hazırlık maçlarında oyuncular birbirini tanıdı; uyum ilk haftalarda fark yaratır.", "The friendlies helped the players gel; cohesion makes a difference in the opening weeks.")
	r.append(["n", n, "", false])
	return r

func kamp_haberleri() -> Array:   # ilk haftanın haberlerinde
	var x := kamp()
	if x.is_empty(): return []
	var t := (_hb("Hazırlık kampı (yardımcının seçimi): %s.", "Pre-season camp (assistant's choice): %s.") if bool(x.get("a", false)) else _hb("Hazırlık kampı: %s.", "Pre-season camp: %s.")) % kamp_adi(int(x.k))
	var M: Array = x.get("m", [])
	if not M.is_empty():
		t += " " + _hb("Hazırlık maçları: ", "Friendlies: ") + ", ".join(M.map(func(m): return "%s %d-%d" % [str(veri.ligler[int(m[0])].takimlar[int(m[1])].ad), int(m[2]), int(m[3])])) + "."
	return [t]

# ---------- sözleşmeler (0.30.0): FM'deki sözleşme ekranının ve Champion Battle Manager'daki sözleşme yönetiminin lig karşılığı ----------
# Kadromuzdaki her oyuncunun bir sözleşme bitişi (sezon sonu) ve maaşı var. Bitiş: oyuncunun bugünkü kulübüne katıldığı yıl
# veri/kariyer.json'dan (CBM'in haftalık gerçek dünyası; Wikidata/kulüp kayıtları), üstüne 3–5 yıllık olağan sözleşme süresi
# (tahmin; gerçek bitiş tarihleri açık kaynakta yok). Kariyerde "kiralık" görünen oyuncu sezon sonunda kulübüne döner.
# Transferle gelen 4, A takıma alınan genç 3 sezonluk sözleşme imzalar. Maaş: kulübün maaş bütçesinin yeteneğe göre payı (model).
# Masada: sözleşmesi bu sezon ya da gelecek sezon biten oyuncular. Teklif: Standart (+%15 maaş) ya da Cömert (+%35, kabul şansı
# yüksek); imza parası yeni yıllık maaşın yarısı, kasadan. Kiralık oyuncu için "kalıcı al": bonservisin %70'i + imza parası.
# Oyuncu yeteneği ilk 11'imizin üstündeyse büyük kulüp ister, yedekse forma ister, moral etkiler; reddeden o sezon masaya dönmez.
# Ara transfer döneminin ilk haftasında (yoksa devre arasında) sözleşmesi bu sezon biten oyuncuya başka kulüpler ön sözleşme
# önerebilir (Bosman): imzalarsa sezon sonunda bedelsiz ayrılır. Sezon sonunda: kiralıklar döner, reddeden ve ön sözleşmeli
# ayrılır; ilk 11'deki ya da kadroyu 16'nın altına düşürecek oyuncuya yardımcı standart teklif yapar; ötekiler serbest kalır.
# Kayıt: d.sz (ad → bitiş sezonu), d.szm (ad → maaş zammı), d.szr (ad → reddettiği sezon), d.szo (ad → ön sözleşme kulübü),
# d.szu (olaylar), d.szg (bedelsiz ayrılanlar), d.szy (son sezon sonunun özeti), d.mal.si (imza paraları) — user://km3-lig.json;
# "Verilerimi sil" ve "Ligi bırak" siler.
const SZ_SURE := 3        # uzatma: bu sezondan sonra 3 sezon daha
const SZ_TRANSFER := 4    # transferin sözleşmesi (imzaladığı sezon dahil)
const SZ_GENC := 3        # A takıma alınan gencin ilk profesyonel sözleşmesi
const SZ_KADRO := 16
const SZ_TEKLIF := [["Standart", "Standard", .15, 0], ["Cömert", "Generous", .35, 18]]   # [TR, EN, maaş zammı, kabul şansına ek]
var sz_sec := 0
var sz_tek := 0
var _sz_on := {}

func serbestler() -> Array: return d.get("szg", []) if var_mi() else []
static func sz_teklif_adi(t: int) -> String: return str(SZ_TEKLIF[clampi(t, 0, SZ_TEKLIF.size() - 1)][1 if Dil.en else 0])
func _sz_tahmin(no: int, ad: String) -> Array:   # [bitiş sezonu, kiralık mı] — gerçek kariyer verisinden
	var t := takim(biz()); var lid := str(t.get("hl", lig_veri().id))
	Mac.kariyer(lid, str(t.id), no)   # veriyi yükler
	var v = Mac.KAR.get("K", {}).get("%s:%s:%d" % [lid, str(t.id), no])
	var hs := absi(hash(ad + "|sz"))
	if v != null and not (v[0] as Array).is_empty():
		var x: Array = v[0][-1]
		if int(x[1]) == 0:
			if x.size() > 5 and int(x[5]) == 1: return [1, true]
			var b := int(x[0]) + 3 + hs % 3 - 2026   # katıldığı yıl + 3–5 yıl → hangi sezonun sonunda biter (1. sezon 2026/27)
			if b >= 1: return [mini(b, 5), false]
	return [1 + hs % 4, false]
func _sz_kadro() -> Array:   # bütün kadromuz: [no, ad, mevki, yakın, ca, kaynak ("k" kulübün, "t" transfer, "a" altyapı)]
	Taktik.yukle()
	var git := giden_adlar()
	var r: Array = []
	for h in Taktik.V.havuz.get(_hk(takim(biz()), str(lig_veri().id)), []):
		if not git.has(str(h[1])): r.append([int(h[0]), str(h[1]), str(h[2]), str(h[3]), float(h[4]) + gel_fark(str(h[1])), "k"])   # 0.31.0: gelişim
	for h in transfer_ek():
		if not git.has(str(h[1])): r.append([h[0], h[1], h[2], h[3], float(h[4]) + gel_fark(str(h[1])), "t"])
	for h in altyapi_ek():
		if not git.has(str(h[1])): r.append(h + ["a"])
	return r
func sz_bitis(ad: String, no := 0, kay := "k") -> int:
	var S: Dictionary = d.get("sz", {})
	if S.has(ad): return int(S[ad])
	if kay == "t":
		for x in transferler():
			if str(x.n) == ad: return int(x.s) + SZ_TRANSFER - 1
	if kay == "a":
		for g in altyapi_a_takim():
			if str(g.n) == ad:
				if not g.has("as"): g.as = int(d.sezon)
				return int(g.as) + SZ_GENC - 1
	return maxi(int(d.sezon), int(_sz_tahmin(no, ad)[0]))
func sz_kiralik(ad: String, no := 0, kay := "k") -> bool:
	return kay == "k" and not d.get("sz", {}).has(ad) and bool(_sz_tahmin(no, ad)[1])

func sozlesmeler() -> Array:   # [{n, m, no, ca, kay, bit, kir, taban, z, maas, ilk}] bitişe, sonra yeteneğe göre
	if not var_mi(): return []
	var a := "%d|%d|%d|%d|%s|%s|%s|%s|%s" % [int(d.lig), biz(), int(d.sezon), int(d.hafta), str(giden_adlar()), str(kadro_ek()), str(d.get("sz", {})), str(d.get("szm", {})), diz]
	if _sz_on.get("a", "") == a: return _sz_on.r
	var K := _sz_kadro()
	var top := 0.0
	for h in K: top += exp(.045 * float(h[4]))
	var B := maas_butcesi(); var ilk := _ilk11_adlar(); var Z: Dictionary = d.get("szm", {})
	var r: Array = []
	for h in K:
		var ad := str(h[1]); var tb := B * exp(.045 * float(h[4])) / maxf(1.0, top); var z := float(Z.get(ad, 0.0))
		r.append({"n": ad, "m": str(h[2]), "y": str(h[3]), "no": int(h[0]), "ca": float(h[4]), "kay": str(h[5]), "bit": sz_bitis(ad, int(h[0]), str(h[5])),
			"kir": sz_kiralik(ad, int(h[0]), str(h[5])), "taban": tb, "z": z, "maas": tb * (1.0 + z), "ilk": ilk.has(ad)})
	r.sort_custom(func(p, q): return int(p.bit) < int(q.bit) if int(p.bit) != int(q.bit) else float(p.ca) > float(q.ca))
	_sz_on = {"a": a, "r": r}
	return r
func sz_zam_toplam() -> float:   # sözleşme zamlarının sezonluk maaşa eki
	var t := 0.0
	for x in sozlesmeler(): t += float(x.taban) * float(x.z)
	return t
func sz_masada() -> Array:   # yeni sözleşme önerilebilecekler
	if not var_mi(): return []
	var s := int(d.sezon); var O: Dictionary = d.get("szo", {}); var R: Dictionary = d.get("szr", {})
	return sozlesmeler().filter(func(x): return int(x.bit) <= s + 1 and not O.has(str(x.n)) and int(R.get(str(x.n), 0)) != s and (not bool(x.kir) or int(x.bit) <= s))
func sz_secili() -> Dictionary:
	var M := sz_masada()
	return M[clampi(sz_sec, 0, M.size() - 1)] if not M.is_empty() else {}
func _ilk11_ort_ca() -> float:
	var o: Array = _kadro(true).get("oy", [])
	var t := 0.0
	for x in o: t += float(x.get("ca", 0.0))
	return t / maxf(1.0, o.size())
func sz_sans(x: Dictionary, tek := -1) -> int:   # kabul olasılığı (%)
	var t: int = sz_tek if tek < 0 else tek
	var s := 62.0 + float(SZ_TEKLIF[t][3])
	var fark := (float(x.ca) - _ilk11_ort_ca()) / 1.7   # yetenek puanı: kadromuzun üstündeyse büyük kulüp ister
	if fark > 0.0: s -= fark * 4.0
	s += 10.0 if bool(x.ilk) else -6.0
	s += (moral() - 60) * .4
	if int(x.bit) > int(d.sezon): s += 5.0   # daha bir yılı var; acelesi yok ama kapıyı da kapatmıyor
	return clampi(roundi(s), 8, 95)
static func sz_hava(p: int) -> String: return Lig._hb("olumlu", "positive") if p >= 65 else (Lig._hb("kararsız", "undecided") if p >= 40 else Lig._hb("olumsuz", "negative"))
func sz_kosul(x: Dictionary, tek := -1) -> Dictionary:   # {z (yeni zam), maas (yeni yıllık), imza, bedel, bit (yeni bitiş)}
	var t: int = sz_tek if tek < 0 else tek
	var z := (1.0 + float(x.z)) * (1.0 + float(SZ_TEKLIF[t][2])) - 1.0
	var m := float(x.taban) * (1.0 + z)
	return {"z": snappedf(z, .001), "maas": m, "imza": m * .5, "bedel": bonservis(float(x.ca)) * .7 if bool(x.kir) else 0.0, "bit": int(d.sezon) + SZ_SURE}
func _sz_zar(ad: String, tur: String) -> int: return absi(hash("%d|%d|%d|%s|%s" % [int(d.lig), biz(), int(d.sezon), ad, tur])) % 100
func _sz_log(ad: String, tur: String, ek := "") -> void:
	if not d.has("szu"): d.szu = []
	d.szu.append([int(d.hafta), ad, tur, int(d.sezon), ek])
func _sz_imzala(x: Dictionary, k: Dictionary, ode := true) -> void:   # ode=false: sezon sonu (imza parası yeni sezonun kasasından)
	if not d.has("sz"): d.sz = {}
	if not d.has("szm"): d.szm = {}
	d.sz[str(x.n)] = int(k.bit); d.szm[str(x.n)] = float(k.z)
	if ode:
		d.kasa = snappedf(kasa() - float(k.imza) - float(k.bedel), .001); _mal_ekle("si", float(k.imza))
		if float(k.bedel) > 0.0: _mal_ekle("t", float(k.bedel))
	_sz_on.clear()

func sozlesme_oner() -> bool:   # döndürür: imzalandı mı
	var x := sz_secili()
	if x.is_empty(): return false
	var k := sz_kosul(x)
	var ode := float(k.imza) + float(k.bedel)
	if kasa() < ode:
		mesaj = _hb("Kasa yetmiyor: %s gerekli, kasada %s.", "Not enough money: %s needed, %s in the bank.") % [para(ode), para(kasa())]
		return false
	var ad := str(x.n)
	if _sz_zar(ad, "uz") < sz_sans(x):
		_sz_imzala(x, k); _sz_log(ad, "k" if bool(x.kir) else "u", sz_teklif_adi(sz_tek))
		mesaj = (_hb("%s kalıcı olarak bizim: bonservis %s, %s sonuna kadar sözleşme.", "%s joins us permanently: fee %s, contract until the end of %s.") % [ad, para(float(k.bedel)), sezon_adi_no(int(k.bit))]) if bool(x.kir) \
			else _hb("%s sözleşmesini %s sonuna kadar uzattı (yıllık %s, imza parası %s).", "%s extends his contract until the end of %s (%s a year, signing-on fee %s).") % [ad, sezon_adi_no(int(k.bit)), para(float(k.maas)), para(float(k.imza))]
	else:
		if not d.has("szr"): d.szr = {}
		d.szr[ad] = int(d.sezon); _sz_log(ad, "kr" if bool(x.kir) else "r")
		mesaj = (_hb("%s'in kulübü bonservis vermedi; oyuncu sezon sonunda geri dönecek.", "%s's club won't sell; he goes back at the end of the season.") % ad) if bool(x.kir) \
			else (_hb("%s teklifimizi reddetti; sözleşmesi bitince ayrılacak.", "%s turns down our offer; he will leave when his contract runs out.") % ad if int(x.bit) <= int(d.sezon) else _hb("%s şimdilik imzalamıyor; bu sezon masaya dönmeyecek.", "%s won't sign for now; he won't talk again this season.") % ad)
	sz_sec = 0
	kaydet()
	return true

func _sz_on_sozlesme() -> void:   # ara dönemin ilk haftası (yoksa devre arası): sözleşmesi biten oyunculara ön sözleşme teklifleri (bir kez)
	if not var_mi() or bitti() or int(d.get("szow", 0)) == int(d.sezon): return
	var u := ara_bas_hafta()
	if int(d.hafta) < (u if u >= 0 else hafta_sayisi() / 2): return
	d.szow = int(d.sezon)
	var O: Dictionary = d.get("szo", {})
	var ort := _ilk11_ort_ca(); var gb := float(d.guc[biz()])
	for x in sozlesmeler():
		if int(x.bit) > int(d.sezon) or bool(x.kir) or O.has(str(x.n)): continue
		var p := 20.0 + maxf(0.0, (float(x.ca) - ort) / 1.7) * 6.0 + (15.0 if bool(x.ilk) else 0.0)
		if _sz_zar(str(x.n), "on") >= clampi(roundi(p), 0, 70): continue
		var K: Array = []
		for i in (d.takimlar as Array).size():
			if i != biz() and float(d.guc[i]) >= gb - 2.0: K.append(i)
		var kid := str(takim(K[_sz_zar(str(x.n), "kl") % K.size()]).id) if not K.is_empty() else ""
		O[str(x.n)] = kid
		_sz_log(str(x.n), "o", kid)
	d.szo = O
	_sz_on.clear()

func _sz_kulup_adi(kid: String) -> String:
	if kid == "": return _hb("yurt dışından bir kulüp", "a club abroad")
	for i in (d.takimlar as Array).size():
		if str(takim(i).id) == kid: return str(takim(i).ad)
	return _hb("başka bir kulüp", "another club")

func _sz_sezon_sonu() -> void:   # sonraki_sezon'un başında (biten sezon için): kim kalır, kim gider
	if not var_mi() or int(d.get("szss", 0)) == int(d.sezon): return
	d.szss = int(d.sezon)
	var s := int(d.sezon); var O: Dictionary = d.get("szo", {}); var R: Dictionary = d.get("szr", {})
	var L: Array = sozlesmeler().filter(func(x): return int(x.bit) <= s)
	L.sort_custom(func(p, q): return float(p.ca) > float(q.ca))
	var kalan := _sz_kadro().size()
	var Y: Array = []
	for x in L:
		var ad := str(x.n); var neden := ""
		if bool(x.kir): neden = "kir"
		elif O.has(ad): neden = "on"
		elif int(R.get(ad, 0)) == s: neden = "ret"
		elif bool(x.ilk) or kalan - 1 < SZ_KADRO:   # yardımcı standart teklifle uzatmayı dener
			if _sz_zar(ad, "oto") < sz_sans(x, 0):
				var k := sz_kosul(x, 0)
				_sz_imzala(x, k, false); Y.append([ad, "oto", int(k.bit), snappedf(float(k.imza), .001)]); continue
			neden = "ret"
		else: neden = "ser"
		if not d.has("szg"): d.szg = []
		d.szg.append({"n": ad, "m": str(x.m), "y": str(x.y), "ca": float(x.ca), "no": int(x.no), "s": s, "kid": str(O.get(ad, "")), "ne": neden})
		Y.append([ad, neden, str(O.get(ad, ""))]); kalan -= 1
	d.szy = Y
	_sz_on.clear()

func sozlesme_ozet() -> String:   # kulüp raporu: "3 sözleşme bu sezon bitiyor · 1 ön sözleşme"
	if not var_mi(): return "—"
	var n := sozlesmeler().filter(func(x): return int(x.bit) <= int(d.sezon)).size()
	var o := (d.get("szo", {}) as Dictionary).size()
	return _hb("%d sözleşme bu sezon bitiyor", "%d contracts expire this season") % n + (_hb(" · %d ön sözleşme", " · %d pre-contracts") % o if o > 0 else "")

func _sz_neden(ne: String, kid := "") -> String:
	match ne:
		"kir": return _hb("kiralık süresi bitti, kulübüne döndü", "loan over, back to his club")
		"on": return _hb("ön sözleşmeyle %s kulübüne gitti", "left for %s on a pre-contract") % _sz_kulup_adi(kid)
		"ret": return _hb("yeni sözleşmeyi reddetti, bedelsiz ayrıldı", "turned down a new deal, left on a free")
		"ser": return _hb("sözleşmesi bitti, serbest kaldı", "contract ran out, released")
		"emk": return _hb("futbolu bıraktı (jübile)", "retired from football")   # 0.31.0
	return ""

func sozlesme_raporu() -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]
	var r: Array = []
	if not var_mi(): return r
	var s := int(d.sezon)
	var M := sz_masada()
	r.append(["b", _hb("SÖZLEŞME MASASI", "CONTRACT TABLE"), "", false])
	if M.is_empty(): r.append(["n", _hb("Masada kimse yok: sözleşmesi bu ya da gelecek sezon biten oyuncularla konuşuldu.", "Nobody at the table: every player whose deal ends this season or next has been dealt with."), "", false])
	for i in M.size():
		var x: Dictionary = M[i]
		r.append(["s", "%s · %s%s" % [mevki_adi(str(x.m)), str(x.n), _hb(" (kiralık)", " (loan)") if bool(x.kir) else ""], "%d  ·  %s  ·  %s" % [yetenek(float(x.ca)), sezon_adi_no(int(x.bit)), para(float(x.maas))], gorunum == "sozlesme" and i == clampi(sz_sec, 0, M.size() - 1)])
	var x := sz_secili()
	if not x.is_empty():
		var k := sz_kosul(x); var p := sz_sans(x)
		r.append(["b", (_hb("KALICI TRANSFER  ·  %s", "PERMANENT DEAL  ·  %s") if bool(x.kir) else _hb("TEKLİF  ·  %s", "OFFER  ·  %s")) % str(x.n), "", false])
		r.append(["s", _hb("Teklif", "Offer"), "%s  ·  +%s" % [sz_teklif_adi(sz_tek), yuzde(roundi(100.0 * float(SZ_TEKLIF[sz_tek][2])))], true])
		r.append(["s", _hb("Yeni sözleşme", "New contract"), _hb("%s sonuna kadar", "until the end of %s") % sezon_adi_no(int(k.bit)), false])
		r.append(["s", _hb("Yıllık maaş (şimdi → yeni)", "Wage per year (now → new)"), "%s → %s" % [para(float(x.maas)), para(float(k.maas))], false])
		r.append(["s", _hb("İmza parası", "Signing-on fee"), para(float(k.imza)), false])
		if bool(x.kir): r.append(["s", _hb("Bonservis (kulübüne)", "Fee (to his club)"), para(float(k.bedel)), false])
		r.append(["s", _hb("Durumu", "Status"), (_hb("İlk 11", "Starting XI") if bool(x.ilk) else _hb("Yedek", "Squad player")) + "  ·  " + _hb("yetenek %d", "ability %d") % yetenek(float(x.ca)), bool(x.ilk)])
		r.append(["s", _hb("Temsilcisinin havası", "His agent's mood"), "%s  ·  %s" % [sz_hava(p), yuzde(p)], p < 40])
		r.append(["s", _hb("Kasa", "Balance"), para(kasa()) + ("" if kasa() >= float(k.imza) + float(k.bedel) else _hb("  ·  yetmiyor", "  ·  not enough")), kasa() < float(k.imza) + float(k.bedel)])
	var O: Dictionary = d.get("szo", {}); var R: Dictionary = d.get("szr", {})
	var ayr: Array = sozlesmeler().filter(func(y): return int(y.bit) <= s and (O.has(str(y.n)) or int(R.get(str(y.n), 0)) == s))
	if not ayr.is_empty():
		r.append(["b", _hb("SEZON SONUNDA GİDECEKLER", "LEAVING AT SEASON'S END"), "", false])
		for y in ayr: r.append(["s", "%s · %s" % [mevki_adi(str(y.m)), str(y.n)], _hb("ön sözleşme: %s", "pre-contract: %s") % _sz_kulup_adi(str(O[str(y.n)])) if O.has(str(y.n)) else (_hb("kulübüne dönecek", "returns to his club") if bool(y.kir) else _hb("teklifimizi reddetti", "rejected our offer")), true])
	var Y: Array = d.get("szy", [])
	if not Y.is_empty():
		r.append(["b", _hb("GEÇEN SEZON SONU", "LAST SUMMER"), "", false])
		for y in Y: r.append(["s", str(y[0]), (_hb("yardımcı uzattı · %s sonuna kadar", "renewed by the assistant · until %s") % sezon_adi_no(int(y[2]))) if str(y[1]) == "oto" else _sz_neden(str(y[1]), str(y[2]) if y.size() > 2 else ""), str(y[1]) == "oto"])
	r.append(["b", _hb("KADRONUN SÖZLEŞMELERİ  ·  maaşlar %s / sezon", "SQUAD CONTRACTS  ·  wages %s / season") % para(maas_butcesi() + sz_zam_toplam()), "", false])
	for y in sozlesmeler():
		r.append(["s", "%s · %s%s" % [mevki_adi(str(y.m)), str(y.n), _hb(" (kiralık)", " (loan)") if bool(y.kir) else ""], "%d  ·  %s  ·  %s" % [yetenek(float(y.ca)), sezon_adi_no(int(y.bit)), para(float(y.maas))], int(y.bit) <= s])
	r.append(["b", _hb("SPORTİF DİREKTÖRÜN NOTU", "DIRECTOR OF FOOTBALL'S NOTE"), "", false])
	r.append(["n", _hb("Sütunlar: yetenek · sözleşmenin bittiği sezon · yıllık maaş. Bitiş tarihleri oyuncunun kulübe katıldığı yıldan (gerçek kariyer verisi) tahmindir; maaşlar kulübün bütçesinden pay. Sözleşmesi bu sezon biten oyuncuya ara transfer döneminde başka kulüpler ön sözleşme önerebilir; uzatmayı erken konuş. Sezon sonunda ilk 11'den biri boşta kalırsa yardımcın standart teklifle uzatmayı dener.",
		"Columns: ability · season the deal ends · wage per year. End dates are estimated from the year the player joined (real career data); wages are a share of the club's budget. In the winter window other clubs may offer a pre-contract to players whose deal ends this season, so talk early. At season's end your assistant tries to renew any starter left without a deal on standard terms."), "", false])
	return r

func sozlesme_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan)
	var r: Array = []
	for x in d.get("szu", []):
		if int(x[3]) != int(d.sezon) or maxi(0, int(x[0]) - 1) != w: continue
		match str(x[2]):
			"u": r.append(_hb("Sözleşme: %s imzayı attı (%s teklif).", "Contract: %s signs a new deal (%s offer).") % [str(x[1]), str(x[4]).to_lower()])
			"k": r.append(_hb("%s artık kalıcı olarak bizim oyuncumuz.", "%s's move is now permanent.") % str(x[1]))
			"r": r.append(_hb("%s yeni sözleşme teklifimizi reddetti.", "%s rejects our contract offer.") % str(x[1]))
			"kr": r.append(_hb("%s'in kulübü bonservis vermedi.", "%s's club refuse to sell.") % str(x[1]))
			"o": r.append(_hb("Ön sözleşme: %s, %s ile anlaştı; sezon sonunda bedelsiz ayrılacak.", "Pre-contract: %s agrees terms with %s and will leave on a free at season's end.") % [str(x[1]), _sz_kulup_adi(str(x[4]))])
	if w == 0:
		for y in d.get("szy", []):
			if str(y[1]) == "oto": r.append(_hb("Yaz: %s sözleşmesini uzattı.", "Summer: %s signs a new contract.") % str(y[0]))
			else: r.append(_hb("Yaz: %s %s.", "Summer: %s %s.") % [str(y[0]), _sz_neden(str(y[1]), str(y[2]) if y.size() > 2 else "")])
	return r

# ---------- oyuncu gelişimi ve yaşlanma (0.31.0): FM'deki oyuncu gelişiminin ve Champion Battle Manager'daki sezon sonu
# gelişim/yaşlanma işleminin lig karşılığı ----------
# Kadromuzdaki her oyuncunun bir yaşı var: gerçek kariyer verisindeki (veri/kariyer.json) ilk kulübüne katıldığı yıl ≈ 18 yaş
# (tahmin; doğum tarihleri açık veride yok, yoksa adından türetilen 23–31). Her sezonun sonunda yetenek yaşa göre değişir:
# 21'ine kadar hızlı gelişir, 26–28 zirve, 30'dan sonra düşer, 33'ten sonra hızla. Gelişimi ilk 11'de oynamak, antrenman programı
# (Yoğun hızlandırır, Dinlenme yavaşlatır), antrenman tesisi ve menajerin seçtiği bir oyuncuya verilen "özel çalışma" artırır;
# yeteneği zaten yüksek olanın gelişmeye yeri azdır. Düşüşü tesis ve özel çalışma yavaşlatır. 35 yaşından sonra oyuncu
# jübile yapabilir (yedekte kalan daha olası); ayrılır, Sözleşmeler'de ve haberlerde "futbolu bıraktı" yazar.
# Rakip kadrolar her hafta gerçek dünyadan güncellendiği için (km-kadro.yml) yalnız kendi kariyerimizin oyuncuları değişir.
# Altyapı gençleri kendi gelişimlerini sürdürür (0.17.0). Yeni yetenek gücümüze, kadroya, 3B maça ve maaşlara (Sözleşmeler) girer.
# Kayıt: d.gel (ad → yetenek farkı, ham), d.geo (özel çalışma alan oyuncu), d.gely (son sezon sonunun özeti), d.gelss —
# user://km3-lig.json; "Verilerimi sil" ve "Ligi bırak" siler.
const GEL_YAS := [[19, 9.0], [21, 7.0], [23, 4.0], [25, 2.0], [28, .5], [30, -1.0], [32, -3.0], [34, -5.0], [99, -7.0]]   # [yaşa kadar, ham yetenek/sezon]
const GEL_JUBILE := 35
var gel_sec := 0
var _yas_on := {}

func _gel_bagla() -> void:   # Taktik havuzuna kendi oyuncularımızın gelişimi
	Taktik.GEL = {}
	if var_mi() and not (d.get("gel", {}) as Dictionary).is_empty(): Taktik.GEL[_hk(takim(biz()), str(lig_veri().id))] = d.gel
func gel_fark(ad: String) -> float: return float(d.get("gel", {}).get(ad, 0.0)) if var_mi() else 0.0
static func takvim_yili(sezon: int) -> int: return 2026 + sezon - 1   # 1. sezon 2026/27

func _dogum(ad: String, no: int, kay: String) -> int:   # tahmini doğum yılı
	var anahtar := "%d|%d|%s|%s" % [int(d.lig), biz(), ad, kay]
	if _yas_on.has(anahtar): return _yas_on[anahtar]
	var lid := str(lig_veri().id); var t := takim(biz()); var n := no
	if kay == "a":
		for g in altyapi_a_takim():
			if str(g.n) == ad: _yas_on[anahtar] = takvim_yili(int(d.sezon)) - int(g.yas); return _yas_on[anahtar]
	if kay == "t":
		for x in transferler():
			if str(x.n) != ad: continue
			var k := _kidx(x)
			if k >= 0:
				t = takim(k); n = -1
				for h in Taktik.V.havuz.get(_hk(t, lid), []):
					if str(h[1]) == ad: n = int(h[0]); break
	Mac.kariyer(str(t.get("hl", lid)), str(t.id), maxi(0, n))   # veriyi yükler
	var v = Mac.KAR.get("K", {}).get("%s:%s:%d" % [str(t.get("hl", lid)), str(t.id), n])
	var y := 2026 - 23 - absi(hash(ad + "|yas")) % 9
	if v != null and not (v[0] as Array).is_empty(): y = clampi(int(v[0][0][0]) - 18, 1984, 2010)
	_yas_on[anahtar] = y
	return y
func oyuncu_yas(ad: String, no := 0, kay := "k") -> int: return clampi(takvim_yili(int(d.sezon)) - _dogum(ad, no, kay), 16, 42)

func _gel_ant() -> float: return 1.15 if antrenman() == 3 else (.9 if antrenman() == 4 else 1.0)
func gel_beklenen(ca: float, yas: int, ilk: bool, ozel: bool) -> float:   # bu sezonun sonunda beklenen ham değişim (rastgelesiz)
	var b := 0.0
	for x in GEL_YAS:
		if yas <= int(x[0]): b = float(x[1]); break
	if b > 0.0: return b * clampf((178.0 - ca) / 70.0, .15, 1.2) * (1.15 if ilk else .7) * _gel_ant() * (1.0 + .05 * tesis()) * (1.35 if ozel else 1.0)
	return b * (1.0 - .04 * tesis()) * (.75 if ozel else 1.0) * (.9 if antrenman() == 4 else 1.0)
static func gel_egilim(e: float, yas: int) -> String:
	if yas >= GEL_JUBILE - 1: return _hb("Kariyerinin sonunda", "Nearing the end")
	if e >= 1.5: return _hb("Yükselişte", "Improving")
	if e > -1.5: return _hb("Zirvede", "At his peak")
	return _hb("Düşüşte", "Declining")

func gelisim() -> Array:   # [{n, m, no, kay, ca, yas, ilk, e (beklenen), son (geçen yaz yetenek farkı)}] — altyapı hariç; yaşa göre
	if not var_mi(): return []
	var ilk := _ilk11_adlar(); var oz := gel_ozel(); var r: Array = []
	var son := {}
	for y in d.get("gely", []): son[str(y[0])] = int(y[4]) - int(y[3])
	for h in _sz_kadro():
		if str(h[5]) == "a": continue
		var ad := str(h[1]); var a := oyuncu_yas(ad, int(h[0]), str(h[5]))
		r.append({"n": ad, "m": str(h[2]), "no": int(h[0]), "kay": str(h[5]), "ca": float(h[4]), "yas": a, "ilk": ilk.has(ad),
			"e": gel_beklenen(float(h[4]), a, ilk.has(ad), oz == ad), "son": son.get(ad, null)})
	r.sort_custom(func(p, q): return int(p.yas) < int(q.yas) if int(p.yas) != int(q.yas) else float(p.ca) > float(q.ca))
	return r
func gel_ozel() -> String: return str(d.get("geo", "")) if var_mi() else ""
func gel_adaylar() -> Array: return [""] + gelisim().map(func(x): return str(x.n))   # "": kimse
func gel_ozel_degistir(yon: int) -> void:
	if not var_mi(): return
	var A := gel_adaylar()
	var i := posmod(maxi(0, A.find(gel_ozel())) + yon, A.size())
	d.geo = A[i]
	if str(d.geo) == "": d.erase("geo")
	kaydet()
func yas_ortalamasi() -> float:
	var G := gelisim()
	if G.is_empty(): return 0.0
	var t := 0.0
	for x in G: t += float(x.yas)
	return t / G.size()
static func ondalik(f: float) -> String: return ("%.1f" % f) if Dil.en else ("%.1f" % f).replace(".", ",")

func _gel_zar(ad: String, tur: String) -> int: return absi(hash("%d|%d|%d|%s|gel|%s" % [int(d.lig), biz(), int(d.sezon), ad, tur])) % 100
func _gel_sezon_sonu() -> void:   # sonraki_sezon'un başında (biten sezon için; sözleşmelerden sonra): gelişim, yaşlanma, jübile
	if not var_mi() or int(d.get("gelss", 0)) == int(d.sezon): return
	d.gelss = int(d.sezon)
	_sz_on.clear()
	var G := gelisim(); var oz := gel_ozel()
	if not d.has("gel"): d.gel = {}
	var Y: Array = []
	var kalan := _sz_kadro().size()
	G.sort_custom(func(p, q): return int(p.yas) > int(q.yas))   # jübile önce en yaşlıya
	for x in G:
		var ad := str(x.n); var ca := float(x.ca)
		var yeni := clampf(ca + float(x.e) + float(_gel_zar(ad, "z") - 50) * .03, 30.0, 180.0)   # ±1,5 rastgele
		d.gel[ad] = snappedf(float(d.gel.get(ad, 0.0)) + yeni - ca, .1)
		Y.append([ad, str(x.m), int(x.yas), yetenek(ca), yetenek(yeni)])
		if int(x.yas) >= GEL_JUBILE and kalan - 1 >= SZ_KADRO:   # jübile (kadro 16'nın altına düşmez; o zaman bir sezon daha oynar)
			var p := clampi((int(x.yas) - GEL_JUBILE + 1) * 22 + (0 if bool(x.ilk) else 15), 0, 95)
			if _gel_zar(ad, "j") < p:
				if not d.has("szg"): d.szg = []
				d.szg.append({"n": ad, "m": str(x.m), "y": "", "ca": yeni, "no": int(x.no), "s": int(d.sezon), "kid": "", "ne": "emk"})
				Y[-1].append("emk"); kalan -= 1
				if oz == ad: d.erase("geo")
	d.gely = Y
	_sz_on.clear(); _kadro_on.clear(); _kadro_tam.clear()

func gelisim_ozet() -> String:   # kulüp raporu
	if not var_mi(): return "—"
	var oz := gel_ozel()
	return _hb("yaş ortalaması %s", "average age %s") % ondalik(yas_ortalamasi()) + ("  ·  " + _hb("özel çalışma: %s", "extra work: %s") % oz if oz != "" else "")

func gelisim_raporu() -> Array:   # sol panel: ["b"/"s"/"n", sol, sağ, vurgulu]
	var r: Array = []
	if not var_mi(): return r
	var G := gelisim(); var oz := gel_ozel()
	r.append(["b", _hb("GELİŞİM  ·  yaş ortalaması %s", "DEVELOPMENT  ·  average age %s") % ondalik(yas_ortalamasi()), "", false])
	r.append(["s", _hb("Özel çalışma", "Extra individual work"), oz if oz != "" else _hb("kimse", "nobody"), oz != ""])
	if oz != "":
		for x in G:
			if str(x.n) == oz: r.append(["s", _hb("Beklenen (sezon sonu)", "Expected (season's end)"), "%d → %d  ·  %s" % [yetenek(float(x.ca)), yetenek(float(x.ca) + float(x.e)), gel_egilim(float(x.e), int(x.yas))], true])
	var gen := G.filter(func(x): return float(x.e) >= 1.5); var dus := G.filter(func(x): return float(x.e) <= -1.5)
	r.append(["s", _hb("Gelişen · düşüşte", "Improving · declining"), "%d  ·  %d" % [gen.size(), dus.size()], false])
	r.append(["b", _hb("KADRO  ·  yaş · yetenek · eğilim", "SQUAD  ·  age · ability · trend"), "", false])
	for x in G:
		var s = x.son
		var fark := "" if s == null else ("  (%s%d)" % ["+" if int(s) >= 0 else "", int(s)])
		r.append(["s", "%s · %s · %d" % [mevki_adi(str(x.m)), str(x.n), int(x.yas)], "%d%s  ·  %s" % [yetenek(float(x.ca)), fark, gel_egilim(float(x.e), int(x.yas))], str(x.n) == oz or float(x.e) >= 1.5])
	var Y: Array = d.get("gely", [])
	if not Y.is_empty():
		r.append(["b", _hb("GEÇEN YAZ", "LAST SUMMER"), "", false])
		var S := Y.duplicate(); S.sort_custom(func(p, q): return absi(int(p[4]) - int(p[3])) > absi(int(q[4]) - int(q[3])))
		for y in S.slice(0, 8):
			var df := int(y[4]) - int(y[3])
			r.append(["s", "%s · %s · %d" % [mevki_adi(str(y[1])), str(y[0]), int(y[2])], "%d → %d%s" % [int(y[3]), int(y[4]), _hb("  ·  futbolu bıraktı", "  ·  retired") if y.size() > 5 else ""], df > 0])
	r.append(["b", _hb("GELİŞİM SORUMLUSUNUN NOTU", "HEAD OF DEVELOPMENT'S NOTE"), "", false])
	r.append(["n", _hb("Yetenek her sezonun sonunda yaşa göre değişir: 21'ine kadar hızlı gelişir, 26–28 zirve, 30'dan sonra düşer. İlk 11'de oynamak, Yoğun antrenman, tesis ve özel çalışma gelişimi hızlandırır; özel çalışma ve tesis düşüşü yavaşlatır. %d yaşından sonra oyuncu jübile yapabilir. Yaşlar gerçek kariyer verisinden tahmindir (ilk kulübüne katıldığı yıl ≈ 18 yaş)." % GEL_JUBILE,
		"Ability changes at the end of every season with age: fast growth up to 21, a peak at 26–28, decline after 30. Starting, Intensive training, the training ground and extra individual work speed growth; extra work and facilities slow the decline. Players may retire after %d. Ages are estimated from real career data (first club ≈ age 18)." % GEL_JUBILE), "", false])
	return r

func gelisim_haberleri(w: int) -> Array:   # w: oynanan haftanın sırası (0'dan); yazın gelişim raporu ilk haftada
	var r: Array = []
	if w != 0: return r
	for y in d.get("gely", []):
		if y.size() > 5: r.append(_hb("Yaz: %s %d yaşında futbolu bıraktı.", "Summer: %s retires at %d.") % [str(y[0]), int(y[2])])
	var Y: Array = (d.get("gely", []) as Array).filter(func(y): return y.size() < 6)
	if Y.is_empty(): return r
	var S := Y.duplicate(); S.sort_custom(func(p, q): return int(p[4]) - int(p[3]) > int(q[4]) - int(q[3]))
	if int(S[0][4]) > int(S[0][3]): r.append(_hb("Yaz: en çok gelişen %s (%d → %d).", "Summer: most improved, %s (%d → %d).") % [str(S[0][0]), int(S[0][3]), int(S[0][4])])
	if int(S[-1][4]) < int(S[-1][3]): r.append(_hb("Yaz: %s yaşın etkisini hissediyor (%d → %d).", "Summer: age is catching up with %s (%d → %d).") % [str(S[-1][0]), int(S[-1][3]), int(S[-1][4])])
	return r

# ---------- kadro tamamlama (0.31.0) ----------
# Sözleşmesi biten, kiralıktan dönen, ön sözleşmeyle giden ve jübile yapan oyuncular kadroyu eritiyordu (menajer hiç transfer
# yapmazsa birkaç sezonda 10'un altına iniyordu). Sezon sonunda kadro KT_ALT'ın altındaysa sportif direktör, FM'deki gibi,
# ligin öteki kulüplerinde forma bulamayan (kulübünün en iyi üçü dışındaki) oyunculardan bedelsiz serbest oyuncu getirir:
# önce eksik mevki grubu (kaleci 2, defans 6, orta saha 6, forvet 3), yeteneği kadromuzun ortancasını geçmeyen en iyisi;
# KT_UST'e kadar. Transfer hakkı yemez, bonservis ödenmez; sözleşmesi 4 sezon, maaşı bütçeden pay. Haber yeni sezonun ilk haftasında.
const KT_ALT := 18
const KT_UST := 20
const KT_GRUP := {"G": 2, "D": 6, "O": 6, "F": 3}
func _kadro_tamamla() -> void:
	if not var_mi(): return
	_sz_on.clear(); _tr_on.clear()
	var K := _sz_kadro()
	if K.size() >= KT_ALT: return
	Taktik.yukle()
	var lid := str(lig_veri().id)
	var say := {"G": 0, "D": 0, "O": 0, "F": 0}; var cs: Array = []
	for h in K: say[str(Taktik.DZ_HARF.get(str(h[2]), "O"))] += 1; cs.append(float(h[4]))
	cs.sort()
	var tavan: float = cs[cs.size() / 2] if not cs.is_empty() else 100.0
	var var_ad := {}
	for h in K: var_ad[str(h[1])] = true
	var A: Array = []
	for i in (d.takimlar as Array).size():
		if i == biz(): continue
		var sat := satilanlar(i) + alinanlar_ek(i).map(func(x): return str(x[1]))
		var H: Array = (Taktik.V.havuz.get(_hk(takim(i), lid), []) as Array).filter(func(h): return not sat.has(str(h[1])))
		H.sort_custom(func(p, q): return float(p[4]) > float(q[4]))
		for j in range(TR_KORUNAN, H.size()):
			var h: Array = H[j]
			if float(h[4]) <= tavan and not var_ad.has(str(h[1])): A.append({"h": h, "k": i})
	A.sort_custom(func(p, q): return float(p.h[4]) > float(q.h[4]))
	var n := K.size()
	while n < KT_UST and not A.is_empty():
		var en := -1; var eksik := -999
		for j in A.size():
			var gr := str(Taktik.DZ_HARF.get(str(A[j].h[2]), "O"))
			var e: int = int(KT_GRUP[gr]) - int(say[gr])
			if e > eksik: eksik = e; en = j
		var x: Dictionary = A[en]; A.remove_at(en)
		var h: Array = x.h
		if not d.has("tr"): d.tr = []
		d.tr.append({"n": str(h[1]), "m": str(h[2]), "y": str(h[3]), "ca": float(h[4]), "no": _forma_no(int(h[0])), "k": int(x.k), "kid": str(takim(int(x.k)).id), "b": 0.0, "h": 0, "s": int(d.sezon) + 1, "bs": true})
		say[str(Taktik.DZ_HARF.get(str(h[2]), "O"))] += 1; n += 1
	_sz_on.clear(); _tr_on.clear(); _kadro_on.clear(); _kadro_tam.clear()

# ---------- 1923 Yolu (motor/yol.gd; Emre, 19 Aralık 2026) ----------
# kip "yol": kulübünü seç, 1923 maçlık yolda sırayla rakipleri yen. Durum: yol = {ben, i (geçilen maç), son: [[i, rakip, gb, gr, pb, pr, geçti]], oyn, gal, sinir38}
var yol := {}
var kur_yol_takim := 0
var _yol_onay_son_ms := -1
func yol_var() -> bool: return not yol.is_empty()
func yol_bitti() -> bool: return yol_var() and int(yol.i) >= Yol.TOPLAM
func yol_kaydet() -> void:
	if kariyer_kilit: return
	if yol.is_empty():
		Kariyer.kayit_sil(Yol.KAYIT)
		return
	Kariyer.kayit_yaz(Yol.KAYIT, yol)
func yol_yukle() -> void:
	yol = {}
	var j = Kariyer.kayit_oku(Yol.KAYIT)
	if typeof(j) != TYPE_DICTIONARY or not j.has("ben") or not j.has("i"): return
	if kupa_takim(j.ben).is_empty(): return
	yol = j
# kurulumda seçilecek kulüpler: güçlüden zayıfa
func yol_adaylar() -> Array:
	var H: Array = Yol.havuz(veri).duplicate(); H.reverse()
	return H
func yol_basla(ben: Array) -> void:
	yol = {"ben": [str(ben[0]), str(ben[1])], "i": 0, "son": [], "oyn": 0, "gal": 0}
	yol_kaydet()
func yol_rakip() -> Array: return Yol.rakip(veri, yol.ben, int(yol.i))
# 38 kuralı (G146): sınır bir kez hesaplanır (o ana kadar geçilen maça göre), sonra büyümez
func yol_sinir() -> int:
	if not yol.has("sinir38"): yol.sinir38 = ADIM38 * maxi(1, ceili(int(yol.get("i", 0)) / float(ADIM38)))
	return int(yol.sinir38)
func yol_kilit() -> bool: return TamSurum.kilit_var() and yol_var() and not yol_bitti() and int(yol.i) + 1 > yol_sinir()
func yol_sonuc(g_biz: int, g_rakip: int) -> String:
	if not yol_var() or yol_bitti(): return ""
	var i := int(yol.i); var rk := yol_rakip()
	var fa := float(kupa_takim(yol.ben).get("str", 6)); var fb := float(kupa_takim(rk).get("str", 6))
	var s := Yol.sonuc(g_biz, g_rakip, fa, fb, _krng)
	(yol.son as Array).push_front([i, rk, g_biz, g_rakip, s[1], s[2], s[0]])
	if (yol.son as Array).size() > 12: yol.son = (yol.son as Array).slice(0, 12)
	yol.oyn = int(yol.oyn) + 1
	var pen := (_hb("Penaltılarda %d-%d. ", "%d-%d on penalties. ") % [s[1], s[2]]) if g_biz == g_rakip else ""
	if s[0]:
		yol.gal = int(yol.gal) + 1; yol.i = i + 1
		yol_kaydet()
		if yol_bitti(): return pen + _hb("1923 YOLU TAMAM! Dört kıtanın kulüplerini sırayla yendin; yolun sonunda en güçlüsü de düştü.", "THE 1923 ROAD IS DONE! You beat the clubs of four continents one after another, and the strongest of them fell at the end.")
		return pen + _hb("Kazandın! Sıradaki maç: %s.", "You won! Next up: %s.") % Dil.kisa(str(kupa_takim(yol_rakip()).get("kisa", "")))
	yol_kaydet()
	return pen + _hb("Bu maçı geçemedin; yolda elenme yok, yeniden dene.", "You did not get past this one; there is no knockout on the road, try again.")
func yol_sim_mac() -> void:
	if not yol_var() or yol_bitti(): return
	var r := _kupa_sim(yol.ben, yol_rakip())
	mesaj = _hb("Simülasyon %d-%d. ", "Simulated %d-%d. ") % [int(r[0]), int(r[1])] + yol_sonuc(int(r[0]), int(r[1]))
func yol_satirlari() -> Array:
	if not yol_var(): return ["Takımın", "YOLA ÇIK", "Lige dön", "Ana menü"]
	var r: Array = []
	if yol_kilit(): r = ["TAM SÜRÜM", "Satın alımı geri yükle"]
	elif not yol_bitti(): r = ["MAÇA ÇIK", "Maçı simüle et"]
	if son_rapor != "": r.append("Maç raporu")
	r.append_array(["Yeni yol" if yol_bitti() else "Yolu bırak", "Lige dön", "Ana menü"])
	return r
func yol_satir_metni(s: String, sec: bool) -> String:
	var ok := ("»  " if sec else "")
	match s:
		"Takımın":
			var A := yol_adaylar(); var x: Array = A[posmod(kur_yol_takim, A.size())]; var t := kupa_takim(x)
			return ("‹  " if sec else "") + _hb("Takımın:  ", "Your team:  ") + str(t.get("ad", "?")) + "  (" + _hb("güç ", "strength ") + str(int(t.get("str", 0))) + ")" + ("  ›" if sec else "")
		"YOLA ÇIK": return ok + _hb("1923 YOLUNA ÇIK", "START THE 1923 ROAD")
		"MAÇA ÇIK":
			return ok + _hb("MAÇA ÇIK", "PLAY") + "  ·  " + ("Final" if int(yol.i) == Yol.TOPLAM - 1 else "%d/%d" % [int(yol.i) + 1, Yol.TOPLAM]) + "  ·  " + Dil.kisa(str(kupa_takim(yol.ben).kisa)) + " - " + Dil.kisa(str(kupa_takim(yol_rakip()).kisa))
		"TAM SÜRÜM": return ok + "TAM SÜRÜM  ·  " + TamSurum.fiyat
		"Yolu bırak": return ok + _hb("Yolu bırak", "Leave the road")
		"Yeni yol": return ok + _hb("Yeni yol", "New road")
	return ok + s
func yol_bas(s: String, i: int) -> String:
	if s in ["MAÇA ÇIK", "Maçı simüle et"] and yol_kilit(): return ""
	match s:
		"TAM SÜRÜM": return "tam_al"
		"Satın alımı geri yükle": return "tam_geri"
		"Takımın": kay(i, 1)
		"YOLA ÇIK":
			var A := yol_adaylar(); yol_basla(A[posmod(kur_yol_takim, A.size())]); mesaj = ""
		"MAÇA ÇIK": return "yol_mac"
		"Maçı simüle et": yol_sim_mac()
		"Maç raporu": return "rapor"
		"Lige dön": kip = "lig"; mesaj = ""
		"Ana menü": return "menu"
		"Yeni yol": yol = {}; yol_kaydet(); mesaj = ""
		"Yolu bırak":
			var simdi := Time.get_ticks_msec()
			if simdi > _yol_onay_son_ms: _yol_onay_son_ms = simdi + 4000; mesaj = _hb("Emin misin? Yol silinir; bir kez daha bas", "Are you sure? The road is deleted; press once more")
			else: _yol_onay_son_ms = -1; yol = {}; yol_kaydet(); mesaj = ""
	return ""
# panel ve VR için kısa özet satırları
func yol_ozet() -> String:
	if not yol_var(): return _hb("Kulübünü seç: 1923 maçlık yolda dört kıtanın kulüplerini sırayla yen. Rakipler yavaş yavaş güçlenir, 1923. maç final. Yenilirsen aynı maçı yeniden oynarsın. İlk 38 maç ücretsiz.", "Pick your club and beat the clubs of four continents one by one on a 1923-match road. Opponents get slowly stronger and match 1923 is the final. Lose and you replay the same match. The first 38 matches are free.")
	var t := _hb("Geçilen: %d/%d  ·  Oynanan: %d  ·  Galibiyet: %d", "Passed: %d/%d  ·  Played: %d  ·  Won: %d") % [mini(int(yol.i), Yol.TOPLAM), Yol.TOPLAM, int(yol.oyn), int(yol.gal)]
	if not yol_bitti(): t += "\n" + _hb("Sıradaki: ", "Next: ") + Yol.mac_adi(int(yol.i)) + "  ·  " + str(kupa_takim(yol_rakip()).get("ad", "?")) + "  ·  " + [_hb("Kolay", "Easy"), _hb("Orta", "Medium"), _hb("Zor", "Hard")][Yol.zorluk(int(yol.i))]
	return t
func yol_son_satirlari() -> Array:   # [maç no, rakip adı, skor, geçti mi]
	var out := []
	for x in yol.get("son", []):
		var sk := "%d-%d" % [int(x[2]), int(x[3])] + ((" (%d-%d " + _hb("pen.", "pens") + ")") % [int(x[4]), int(x[5])] if int(x[2]) == int(x[3]) else "")
		out.append([int(x[0]) + 1, str(kupa_takim(x[1]).get("ad", "?")), sk, bool(x[6])])
	return out
