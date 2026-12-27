# Kaptan Mecit 3 — mola ekranı (yedek kulübesi) ve oyuncu rehberi. Ekranda da VR'da da aynı satırlar kullanılır:
# ana.gd düz ekran paneli çizer, vr.gd 3B paneli; ikisi de buradaki metni okur, buradaki eylemleri çağırır.
extends RefCounted
class_name Mola

const SATIRLAR := ["DEVAM ET", "Çıkan", "Giren", "DEĞİŞİKLİĞİ YAP", "Asistan değişiklikleri", "Kamera", "Takım konuşması", "Nasıl oynanır", "MAÇI BIRAK", "Kontrol", "Spiker", "İzleme", "Müzik", "Ses efektleri", "Grafik", "Ekran ölçeği", "Arkadaşına öner"]
const SIRA := [0, 1, 2, 3, 4, 5, 11, 10, 12, 13, 14, 15, 6, 7, 8]   # 15 Ekran ölçeği (yalnız PC/masaüstü tarayıcı; CBM 4.29.10 karşılığı, Emre 23 Ara 2026: "pc ölçekleri"); 14 Grafik (G152, Emre 21 Ara 2026: Otomatik / Düşük / Orta / Yüksek); 12 Müzik, 13 Ses efektleri (G150, Emre 19 Ara 2026: Spotify dinleyen müziği kapatır)
# 16 Arkadaşına öner (G160, Testers Community Gök Yolu raporu, Ara 2026): düz ekranda Ekran ölçeğinin altında, ana.gd _mola_sira ekler (VR satırları SIRA ile sayılır, değişmez)
# ekrandaki sıra; 9 (Kontrol) gizli: Emre, 11 Kas 2026 — futbolda dokunmatik daha iyi, klasik kumanda yok
# takım konuşması (Champion Battle Manager 4.6'daki gibi): ilk yarının başında maç önü, devre arası / ikinci yarının başında devre arası
const KONUSMA := {"once": ["Sakin olun, oyununuzu oynayın", "Size güveniyorum", "Hırslı olun, her topa basın"],
	"devre": ["Aynen devam", "Daha fazlasını istiyorum", "Hayal kırıklığına uğradım"]}
var konus_sec := 0
func konus_an() -> String:
	var M = ana.M
	if M == null or M.demo: return ""
	if M.half == 1 and M.minute() <= 10: return "" if M.konus.has("once") else "once"
	if M.half == 2 and (M.state == "half" or M.minute() <= 55): return "" if M.konus.has("devre") else "devre"
	return ""
# İzleme (Champion Battle Manager 4.28 "Önemli anlar / Tam maç"ın karşılığı; G149, Emre 19 Ara 2026):
# kendin oynarsın ya da asistan oynar; asistan oynarken "önemli anlar" sakin dakikaları hızla geçer, ceza sahası, duran top,
# gol ve son saniyeler normal hızda oynar. Sonuç aynı motordan çıkar, yalnız izleme hızı değişir.
const IZLEME := ["Kendim oynuyorum", "Asistan oynasın · tam maç", "Asistan oynasın · önemli anlar"]

# devre arası oyuncu tablosu (CBM devreOyuncular'ın karşılığı): sahadaki 11, mevki, kondisyon, moral, o ana kadarki maç notu.
# Satırlar: {no, ad, mevki, kond (0-100), moral, not_, sakat}
func devre_oyuncular() -> Array:
	var M = ana.M
	if M == null or M.demo or not ("oy_ist" in M): return []
	var notlar := {}
	for o in M.rapor().oy:
		if int(o.team) == BIZ: notlar[str(o.n)] = float(o.not_)
	var moral: String = Lig.moral_adi(M.moral) if int(M.moral) >= 0 else "—"
	var a: Array = M.P.filter(func(p): return p.team == BIZ and not M.atilan.has(p))
	a.sort_custom(func(x, y): return "GDOF".find(POZ.get(x.role, "O")) < "GDOF".find(POZ.get(y.role, "O")))
	return a.map(func(p): return {"no": p.no, "ad": p.n, "mevki": POZ.get(p.role, "O"), "kond": int(round(p.st * 100)), "moral": moral,
		"not_": notlar.get(str(p.n), 6.0), "sakat": p.inj})
const POZ := {"GK": "G", "LB": "D", "LCB": "D", "RCB": "D", "RB": "D", "SS": "O", "DM": "O", "CM": "O", "RW": "O", "AM": "F", "ST": "F", "G": "G", "D": "D", "O": "O", "F": "F"}

const MEVKI := {"G": "kaleci", "D": "defans", "O": "orta saha", "F": "forvet"}
const ROL := {"G": "kaleci", "D": "defans", "O": "orta saha", "F": "forvet"}
const BIZ := 0

var ana
var cikan := 0
var giren := 0
var mesaj := ""

func _init(a) -> void: ana = a

func _sahadakiler() -> Array:
	var a: Array = ana.M.P.filter(func(p): return p.team == BIZ)
	# önce sakatlar, sonra en yorgunlar
	a.sort_custom(func(x, y): return (10.0 if x.inj else 0.0) + 1.0 - x.st > (10.0 if y.inj else 0.0) + 1.0 - y.st)
	return a

# kulübe, çıkacak oyuncunun mevkisine göre sıralı: aynı mevki önce, kaleci yalnız kaleci çıkarken öne gelir
func _kulube() -> Array:
	var b: Array = ana.M.B[BIZ].duplicate()
	var p = secili_cikan()
	if p == null: return b
	var puan := func(x) -> int: return (0 if x.mevki == p.role else 1) + (4 if (x.mevki == "G") != (p.role == "G") else 0)
	b.sort_custom(func(x, y): return puan.call(x) < puan.call(y))
	return b

func secili_cikan():
	var a := _sahadakiler()
	return a[posmod(cikan, a.size())] if a.size() > 0 else null

func secili_giren():
	var b := _kulube()
	return b[posmod(giren, b.size())] if b.size() > 0 else null

func deger(i: int) -> String:
	var M = ana.M
	match i:
		1:
			var p = secili_cikan()
			if p == null: return "-"
			return "%d %s · %s · kondisyon %%%d%s" % [p.no, p.n, ROL.get(p.role, ""), int(round(p.st * 100)), "  · SAKAT" if p.inj else ""]
		2:
			var b = secili_giren()
			if b == null: return "kulübede kimse kalmadı"
			return "%d %s · %s" % [int(b.no), b.n, MEVKI.get(b.mevki, "")]
		3:
			var k: Dictionary = M.kalan(BIZ)
			if not M.degisebilir(BIZ): return "şu an yapılamaz (%d hak kaldı)" % k.hak if k.hak > 0 else "hak kalmadı"
			return "%d hak · %d ara kaldı" % [k.hak, maxi(0, k.ara)]
		4: return "Açık" if M.asistan[BIZ] else "Kapalı (sakatlıkta yine girer)"
		5: return ana.vr.KOLTUKLAR[ana.vr.koltuk] if ana.vr else ana.KAMERALAR[ana.kam_mod]
		10: return ("On" if ana.spiker.acik else "Off") if Dil.en else ("Açık" if ana.spiker.acik else "Kapalı")
		11: return IZLEME[ana.izle_kip]
		12: return ("On" if ana.muzik_acik else "Off") if Dil.en else ("Açık" if ana.muzik_acik else "Kapalı")
		13: return ("On" if ana.ses.acik else "Off") if Dil.en else ("Açık" if ana.ses.acik else "Kapalı")
		14: return ana.grafik_ad()
		15: return ana.olcek_ad()
		9: return "oyun kolu" if ana.vr else ("Klasik kumanda" if ana.klasik else "Dokunmatik çubuk")
		6:
			var an := konus_an()
			if an == "": return str(M.konus.get("sonuc", "şimdi değil (maç başında ve devre arasında)"))
			return ("maç önü" if an == "once" else "devre arası") + ":  " + KONUSMA[an][posmod(konus_sec, 3)]
	return ""

func satir_metni(i: int, secili: bool) -> String:
	var d := deger(i)
	var ad: String = ("Koltuk" if ana.vr else "Kamera") if i == 5 else SATIRLAR[i]
	if i in [1, 2, 4, 5, 9, 10, 11, 12, 13, 14, 15] or (i == 6 and konus_an() != ""): return ("‹  " if secili else "") + ad + ":  " + d + ("  ›" if secili else "")
	return ("»  " if secili else "") + SATIRLAR[i] + (("   ·   " + d) if d != "" else "")

func kay(i: int, d: int) -> void:
	match i:
		1: cikan += d; giren = 0
		2: giren += d
		4: ana.M.asistan[BIZ] = not ana.M.asistan[BIZ]
		5:
			if ana.vr: ana.vr.koltuga_gec(ana.vr.koltuk + d)
			else: ana._kamera(posmod(ana.kam_mod + d, ana.KAMERALAR.size()))
		6: konus_sec += d
		9: pass     # klasik kumanda kaldırıldı
		11: ana.izle_ayarla(posmod(ana.izle_kip + d, IZLEME.size()))
		10:
			ana.spiker.acik = not ana.spiker.acik
			if not ana.spiker.acik: ana.spiker.sustur()
			var c := ConfigFile.new(); c.load(AYAR); c.set_value("ses", "spiker", ana.spiker.acik); c.save(AYAR)
			ana.ses_ayar_web()
		12:
			ana.muzik_acik = not ana.muzik_acik
			if ana.stad_muzik:
				ana.stad_muzik.acik = ana.muzik_acik
				if not ana.muzik_acik: ana.stad_muzik.sustur()
			var c := ConfigFile.new(); c.load(AYAR); c.set_value("ses", "muzik", ana.muzik_acik); c.save(AYAR)
			ana.ses_ayar_web()
		13:
			ana.ses.acik = not ana.ses.acik
			var c := ConfigFile.new(); c.load(AYAR); c.set_value("ses", "efekt", ana.ses.acik); c.save(AYAR)
			ana.ses_ayar_web()
		14: ana.grafik_ayarla(d)
		15: ana.olcek_ayarla(d)

func bas(i: int) -> void:
	var M = ana.M
	match i:
		0: ana.menu_goster(false)
		1, 2: kay(i, 1)
		3:
			var p = secili_cikan(); var b = secili_giren()
			if p != null and b != null and M.degistir(BIZ, p, b, "TEKNİK DİREKTÖR"):
				mesaj = "%d %s oyuna girdi, %s çıktı" % [int(b.no), b.n, M.degisiklikler.back().out]
				ana.mola_bilgi(mesaj)
				cikan = 0; giren = 0
			else:
				ana.mola_bilgi("Değişiklik şu an yapılamıyor")
		4, 5: kay(i, 1)
		6:
			var an := konus_an()
			if an == "": return
			var t: String = M.konus_yap(an, posmod(konus_sec, 3))
			ana.mola_bilgi(t); konus_sec = 0
		7: ana.yardim_goster(not ana.yardim_acik)
		8: ana.maci_birak_iste()
		16: ana.paylas()
		9, 10, 11, 12, 13, 14, 15: kay(i, 1)

# ---------- rehber: ilk maçlarda, yeri gelince bir kez gösterilen ipuçları ----------
const AYAR := "user://km3-ayar.cfg"
static func spiker_ayar() -> bool:
	var c := ConfigFile.new()
	return c.get_value("ses", "spiker", true) if c.load(AYAR) == OK else true
# Ayarlar: Müzik / Ses efektleri / Spiker ayrı ayrı aç-kapa (G150). Web'de ortak ayar (localStorage mranduv_ses_ayar) önceliklidir.
static func ses_ayar(k: String) -> bool:
	var c := ConfigFile.new()
	return c.get_value("ses", k, true) if c.load(AYAR) == OK else true
const IPUCU := {
	"kos": ["KOŞ", "Sol çubuk: baktığın yöne koş", "WASD / oklar ya da sol çubuk: koş", "Ekranın soluna parmağını koy ve kaydır: koş", "Yön haçı: koş (çaprazlar dahil)"],
	"pas": ["PAS VE ŞUT", "A ya da tetik: pas  ·  B ya da kavrama: şut", "X: pas  ·  Z / boşluk: şut", "Sağ altta PAS ve ŞUT", "Sağda A: şut  ·  B: pas"],
	"guc": ["BASILI TUT", "Şut tuşunu ne kadar tutarsan şut o kadar sert  ·  pası basılı tutup bırak: ara pas", "Z'yi ne kadar tutarsan şut o kadar sert  ·  X'i basılı tutup bırak: ara pas", "ŞUT'u ne kadar tutarsan şut o kadar sert  ·  PAS'ı basılı tutup bırak: ara pas", "A'yı ne kadar tutarsan şut o kadar sert  ·  B'yi basılı tutup bırak: ara pas"],
	"kap": ["TOPU KAP", "Topu kapmak için rakibin üstüne koş, şut tuşu: kayarak müdahale", "Rakibin üstüne koş, Z / boşluk: kayarak müdahale", "Rakibin üstüne koş, ŞUT: kayarak müdahale", "Rakibin üstüne koş, A: kayarak müdahale"],
	"koltuk": ["KOLTUK", "Sağ çubuk sola/sağa ya da X: başka bir koltuğa geç", "C: kamerayı değiştir", "Kamerayı molada değiştirebilirsin", "Kamerayı molada değiştirebilirsin"],
	"mola": ["MOLA", "Menü düğmesi: mola, oyuncu değişikliği ve Nasıl oynanır", "M / Esc: mola, oyuncu değişikliği ve Nasıl oynanır", "Üstteki II: mola, oyuncu değişikliği ve Nasıl oynanır", "MENÜ: mola, oyuncu değişikliği ve Nasıl oynanır"],
}
var _gorulen := {}
var _sira: Array = []
var _bekle := 0.0

func rehber_yukle() -> void:
	var c := ConfigFile.new()
	if c.load(AYAR) == OK: _gorulen = c.get_value("rehber", "gorulen", {})

# Verilerimi sil: önce görünür soru (ne gider, ne kalır). Onay, soru açıldıktan SIL_BEKLE sonra BAŞLAYAN bir basışla geçer; erken
# basış sayılmaz ve bekleme yeniden başlar (art arda hızlı dokunuş silmez). Vazgeçmek hiçbir şeye dokunmaz.
# Düz ekran: arayuz/sil_sorusu.gd · VR: vr/vr.gd (sil_sec: 0 Vazgeç, 1 sil).
const SIL_BEKLE := .7
var sil_acik := false
var sil_sonuc := ""     # silindikten sonra gösterilen sonuç
var sil_sec := 0
var _sil_t := 0.0
var _sil_taze := false
func _simdi() -> float: return Time.get_ticks_msec() / 1000.0
# aynı soru penceresi başka geri dönüşsüz işlerde de (klavye / kolla basınca): metin [başlık, satır…], onay düğmesi, onaylanınca iş
var _soru := {}
func soru_sor(metin: Array, onay: String, eylem: Callable) -> void:
	if sil_acik: return
	_soru = {"metin": metin, "onay": onay, "is": eylem}
	sil_sor()
func sil_sor() -> void:
	if sil_acik: return
	sil_acik = true; sil_sonuc = ""; sil_sec = 0; _sil_t = _simdi(); _sil_taze = false
	if ana.has_method("sil_ekrani"): ana.sil_ekrani()
func sil_kapat() -> void:
	sil_acik = false; sil_sonuc = ""; _sil_taze = false; _soru = {}
	if ana.has_method("sil_ekrani"): ana.sil_ekrani()
func sil_hazir() -> bool: return sil_acik and sil_sonuc == "" and _simdi() - _sil_t >= SIL_BEKLE
func sil_basildi() -> void:   # bir basış başladı
	_sil_taze = sil_hazir()
	if not _sil_taze: _sil_t = _simdi()
func sil_onayla() -> bool:    # basış bitti; true: silme çalıştı
	if not _sil_taze or not sil_hazir(): return false
	_sil_taze = false
	if not _soru.is_empty():
		var f: Callable = _soru["is"]
		sil_kapat(); f.call(); return true
	sil_sonuc = _veri_sil()
	if ana.has_method("sil_ekrani"): ana.sil_ekrani()
	return true
var sil_web := OS.has_feature("web")   # web'de ses / grafik seçimi sayfaların ortak ayarıdır (Klasik ile)
func sil_metni() -> Array:
	if not _soru.is_empty(): return _soru.metin
	var m := _sil_metni()
	if sil_web: m.insert(2, "Sound and graphics settings are shared with the Classic game; they go back to default there too." if Dil.en else "Ses ve grafik ayarları Klasik oyunla ortaktır; orada da varsayılana döner.")
	return m
func _sil_metni() -> Array:
	if Dil.en: return ["Delete your data?",
		"Will be deleted: all your careers (league, cup, national team, 1923 Road), your settings and the tips you have seen. A match in progress ends too.",
		"Will stay: your Full Version purchase and the club and player names you edited.",
		"Deleted careers cannot be brought back."]
	return ["Verilerin silinsin mi?",
		"Silinecek: bütün kariyerlerin (lig, kupa, milli takım, 1923 Yolu), ayarların ve gördüğün ipuçları. Süren maç da biter.",
		"Kalacak: Tam Sürüm satın alımın ve düzenlediğin kulüp ve oyuncu adları.",
		"Silinen kariyerler geri gelmez."]
func sil_dugmeleri() -> Array: return ["Cancel" if Dil.en else "Vazgeç", str(_soru.get("onay", "Yes, delete" if Dil.en else "Evet, sil"))]

func _veri_sil() -> String:
	if FileAccess.file_exists(AYAR): DirAccess.remove_absolute(ProjectSettings.globalize_path(AYAR))
	_gorulen = {}; _sira.clear()
	var ok: bool = ana.lig.verileri_sil()   # lig, kupa, milli takım ve kariyer yuvaları (kilitliyken de)
	# süren maç biter, ayarlar varsayılana döner: ikisi de silinen kaydı geri yazamaz (denemelerdeki sahte ana'da yok)
	if ana.has_method("veri_silindi"): ana.veri_silindi()
	if not ok or FileAccess.file_exists(AYAR):
		return "Some saves could not be deleted; try again" if Dil.en else "Bazı kayıtlar silinemedi; yeniden dene"
	return "Your data on this device was deleted" if Dil.en else "Cihazdaki verilerin silindi"

func rehber_sifirla() -> void:
	_gorulen = {}; _kaydet()

func _kaydet() -> void:
	var c := ConfigFile.new(); c.load(AYAR)
	c.set_value("rehber", "gorulen", _gorulen); c.save(AYAR)

func ipucu(ad: String) -> void:
	if _gorulen.has(ad) or _sira.has(ad): return
	_sira.append(ad)

# her karede: maç durumuna göre ipucunu sıraya koy, sıradakini afişte göster
func rehber(dt: float, kip: int) -> void:     # kip: 0 ekran, 1 VR, 2 dokunmatik
	var M = ana.M
	if M == null or M.demo or ana.menu_acik: return
	if M.state == "play":
		ipucu("kos")
		if M.ball.owner != null:
			if M.ball.owner.team == BIZ and M.ball.owner == M.ctrl:
				ipucu("pas")
				if M.clock > 20: ipucu("guc")
			elif M.ball.owner.team != BIZ and M.clock > 8: ipucu("kap")
		if M.clock > 40: ipucu("koltuk")
		if M.clock > 75: ipucu("mola")
	_bekle -= dt
	if _bekle > 0 or _sira.is_empty(): return
	var ad: String = _sira.pop_front()
	var t: Array = IPUCU[ad]
	ana.afis_goster(t[0], (t[4] if kip == 2 and ana.klasik else [t[2], t[1], t[3]][kip]), 4.0)
	_gorulen[ad] = true; _kaydet()
	_bekle = 6.0

const YARDIM := """NASIL OYNANIR

Seçili oyuncun ayağının altındaki sarı halkadır. Top sende değilken
pas tuşu, topa en yakın oyuncuna geçer.

VR (Quest):  sol çubuk koş  ·  A / tetik pas  ·  B / kavrama şut ve kayarak
müdahale  ·  sağ çubuk ya da X: koltuk  ·  menü düğmesi: mola
Dokunmatik:  ekranın solunda parmakla koş  ·  sağ altta PAS / ŞUT  ·  üstte II mola
Ekran:  WASD / oklar koş  ·  X pas  ·  Z / boşluk şut  ·  C kamera  ·  M mola
Oyun kolu:  sol çubuk koş  ·  A pas  ·  B şut  ·  Y kamera  ·  Start mola
Lig ekranı:  W S / oklar gez  ·  Enter aç  ·  Esc geri  ·  Q / E bölüm  ·  A D ‹ › değer
Menülerde kol:  yön / sol çubuk gez  ·  A seç  ·  B geri  ·  LB / RB bölüm  ·  sağ çubuk kaydır
Şut tuşunu ne kadar tutarsan şut o kadar sert; pas tuşunu basılı tutup
bırakırsan ara pas (top arkadaşının önündeki boşluğa gider).

Kurallar:  faul, avantaj, sarı / kırmızı kart, penaltı, ofsayt ve VAR var.
Duran topta rakip 9,15 m uzakta bekler; serbest vuruşta baraj kurulur.
Arkadan ve kutu içinde kayarak müdahale karta gider.
Oyuncular yorulur: molada kondisyonlarına bakıp değişiklik yap
(5 hak, devre arası dışında 3 ara). Asistanı kapatırsan değişiklikler senin.

Spiker:  maç anlatımı önceden kaydedilmiştir (ElevenLabs ile üretildi);
molada Spiker satırından kapatılır. Türkçe ve İngilizce.

Verilerin: oyun seninle ilgili hiçbir veri toplamaz; cihazda yalnızca
gördüğün ipuçları tutulur. Silmek için: Verilerimi sil.
Görüş ve öneri: emreanduvart@gmail.com

LİSANSLAR VE KAYNAKLAR
Futbolcu gövdesi: Quaternius, Universal Animation Library mankeni (CC0 1.0).
Hareket yakalama: Carnegie Mellon Üniversitesi hareket veritabanı (mocap.cs.cmu.edu).
Kaleci, kayma ve gol sevinci hareketleri: Mixamo (Adobe), yalnız oyun içinde.
Top, file ve direk sesleri, tribün "ooo"su: ElevenLabs ses efekti üretici (kendi hesabımız).
Tribün sesleri: Gregor Quendel, Free Crowd Cheering Sounds (CC BY 4.0).
Kod, çizim, stadyum ve diğer sesler: Mr. Anduv! (kendi üretimi)."""
