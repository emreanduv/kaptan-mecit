# Kaptan Mecit 3 — ana sahne: menü, maç döngüsü (60 Hz sabit adım), görüntü eşlemesi, yayın kameraları, skor tabelası, ses.
extends Node3D

const PW := 68.0
const PL := 105.0
const ADIM := 1.0 / 60.0
const KAMERALAR := ["Yayın", "Tele", "Dinamik", "Saha kenarı", "Yakın", "Taktik", "Menajer", "2B saha"]   # 7: FM2010 2B saha (CBM 4.29.9 karşılığı)
const SURELER := [2, 4, 6, 8]
const ZORLUK := ["Kolay", "Orta", "Zor"]

var veri: Dictionary
var M = null     # Mac; CBM Modern izleme modunda DisMac (motor/dis_mac.gd)
var stad: Stadyum = null
var oyuncular: Array = []
var hakemler: Hakemler = null      # hakem ve yan hakemler (görünüş)
var kulube: Kulube = null          # yedek kulübeleri, teknik ekip, ısınanlar, dördüncü hakem, çıkış tüneli (görünüş)
var top: MeshInstance3D
var _top_ekran_say := 0
var isaret: MeshInstance3D
var kam: Camera3D
var kam_mod := 0
var _kam_hedef := Vector3.ZERO
var _birikim := 0.0
# Çizim ara değeri: motor 60 Hz sabit adımla ilerler, ekran ise kendi hızında (telefonda 30–120 Hz, düzensiz) çizer.
# Her adımdan önceki konumlar saklanır, çizimde iki adım arası kalan süre oranında harmanlanır; böylece bir karede
# 0, ötekinde 2 adım düşse de oyuncular ve top titremeden akar (CBM izleme modu bunu kareler arasında zaten yapıyordu).
var _onceki: PackedVector2Array = PackedVector2Array()
var _onceki_top := Vector3.ZERO
var _ara := 1.0
var ses: Ses
var spiker: Spiker
var stad_muzik: StadMuzik
var sec := {"lig": 0, "ev": 0, "dep": 1, "sure": 1, "zor": 1}
var menu_acik := true
var dunya: Node3D
var gunes: DirectionalLight3D
var golgeler: MultiMeshInstance3D = null
# gece maçı: dört köşe projektöründen dört soluk, uzun gölge (yayın görüntüsündeki "yıldız" gölge)
var pgolge: MultiMeshInstance3D = null
const PROJEKTOR := [Vector2(-50, -72), Vector2(50, -72), Vector2(-50, 72), Vector2(50, 72)]
var vr: VR = null
var vr_koltuk := 2
# telefon / tablet tarayıcısı (mobil uygulamadaki Modern de budur): hafif çizim, düşük 3B çözünürlük
var mobil_web := OS.has_feature("web") and (OS.has_feature("web_ios") or OS.has_feature("web_android") or DisplayServer.is_touchscreen_available())
var hafif := OS.has_feature("android") or mobil_web

# arayüz
var ui: CanvasLayer
var tabela: Label
var dakika: Label
var afis: PanelContainer
var afis_ust: Label
var afis_alt: Label
var _afis_t := 0.0
var bilgi: Label
var menu: PanelContainer
var sec_lig: Secici
var sec_ev: Secici
var sec_dep: Secici
var sec_sure: Secici
var sec_zor: Secici
var sec_kam: Secici
var sec_saat: Secici
var sec_zih: Secici            # oyun anlayışı (CBM'deki zihniyet): Savunma / Dengeli / Hücum
var sec_dz: Secici

# mola (yedek kulübesi), rehber, Nasıl oynanır
var mola: Mola
var mola_panel: PanelContainer
var mola_baslik: Label
var mola_dugmeler: Array = []
var mola_mesaj: Label
var mola_karne: Label
var canli_serit: Label
var _canli_t := 0.0
var mola_satir := 0
var yardim_acik := false
var yardim_metin := ""     # boş: Nasıl oynanır; dolu: maç raporu
var son_rapor := ""
var _rapor_lig := false
var _yardim_dugmeler: Array = []
var yardim_panel: PanelContainer
var dok: Dokunmatik
var dokunmatik := false
var klasik := false     # Klasik kumanda (Gameboy modu): yön haçı solda, A/B sağda, oyun ortada (molada Kontrol satırı)
func klasik_degistir() -> void:
	klasik = not klasik
	var c := ConfigFile.new(); c.load(Mola.AYAR); c.set_value("kontrol", "klasik", klasik); c.save(Mola.AYAR)
	if dok: dok.klasik = klasik; dok.queue_redraw()
	_yerlesim()

# lig modu
var lig: Lig
var lig_ekran: LigEkran
var lig_acik := false
var lig_maci := false
var kupa_maci := false
var yol_maci := false   # 1923 Yolu maçı (kupa_maci da açık: lig canlı skoru/şeridi gizlenir)
var _lig_bitis := 0.0

# test / ekran görüntüsü (komut satırı)
var _arg := {}
var _donuk := false
var tekrar := Tekrar.new()
var _tekrar_kutu: Control
var _sinema_bant: Array = []     # gol sürecinde üstte ve altta siyah sinema bantları
var _sinema := 0.0

func _ready() -> void:
	# gömülü yazıda (Open Sans) olmayan işaretler (★ → ▶ ◀ ✓ …) için yedek yazı: web, telefon ve Quest'te kutu çıkmasın
	var simge = load("res://yazi/simge.ttf")
	if simge: ThemeDB.fallback_font.fallbacks = [simge]
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if _arg.has("tohum"): seed(int(_arg.tohum))
	if _arg.has("hafif"): hafif = true
	if OS.has_feature("web") and not hafif and not _web_gpu_tam():
		# bu tarayıcı/ekran kartı çok örnekli kayan noktalı çizim tamponunu kabul etmiyor
		# (Dell RX 580 + Claude tarayıcı paneli: GL 36061 FRAMEBUFFER_UNSUPPORTED) → hafif çizim
		hafif = true
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if _arg.has("dil"): Dil.ayarla(_arg.dil == "en", false)
	else: Dil.kur()
	_geri_tusu_kur()
	veri = JsonOku.dosya("res://veri/takimlar.json")
	Duzen.yukle(); Duzen.uygula(veri)     # oyuncunun düzenlemeleri / yüklediği paket (PES option file usulü)
	TamSurum.baslat(str(_arg.get("magaza", "")))   # Quest'te Meta mağazası; web/masaüstünde satın alma yok → kilit görünmez
	lig = Lig.new(veri)
	_ortam()
	dunya = Node3D.new(); add_child(dunya)
	kam = Camera3D.new(); kam.current = true; kam.near = .3; kam.far = 900
	add_child(kam)
	top = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = .12; sm.height = .24; sm.radial_segments = 24; sm.rings = 12
	top.mesh = sm
	var tm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = TOP_SHADER; tm.shader = sh
	top.material_override = tm
	dunya.add_child(top)
	isaret = MeshInstance3D.new()
	var tor := TorusMesh.new(); tor.inner_radius = .62; tor.outer_radius = .78; tor.rings = 32
	isaret.mesh = tor; isaret.scale = Vector3(1, .05, 1)
	var im := StandardMaterial3D.new(); im.albedo_color = Color("#f3d35a"); im.emission_enabled = true; im.emission = Color("#f3d35a"); im.emission_energy_multiplier = 1.5
	im.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	isaret.material_override = im; isaret.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dunya.add_child(isaret)
	ses = Ses.new(); add_child(ses); ses.acik = Mola.ses_ayar("efekt"); muzik_acik = Mola.ses_ayar("muzik")
	spiker = Spiker.new(); add_child(spiker); spiker.acik = Mola.spiker_ayar()
	stad_muzik = StadMuzik.new(); add_child(stad_muzik); stad_muzik.acik = muzik_acik
	ses_ayar_web(true)
	mola = Mola.new(self); mola.rehber_yukle()
	_kol_onay_kur()
	_arayuz()
	if mobil_web or _arg.has("mobil"):
		# telefon ekranı 3 kat yoğun: 3B sahneyi düşük çözünürlükte çiz, arayüz keskin kalsın
		get_viewport().scaling_3d_scale = .65
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_hafif_ilk = hafif; grafik_uygula(); olcek_uygula()
	get_tree().root.size_changed.connect(_yerlesim)
	_yerlesim()
	kam_mod = int(_arg.get("kamera", "0"))
	sec_kam.select(kam_mod)
	# açılışta arkada gösterim maçı döner (Kaptan Mecit'teki gibi)
	_mac_kur(Taktik.kadro_kur(_takim(0, 0), veri.ligler[0].id, "", [], [], false), Taktik.kadro_kur(_takim(0, 1), veri.ligler[0].id, "", [], [], false), 4, 1, true)   # açılış gösterimi: kariyer gelişimi girmez
	if _arg.has("koltuk"): vr_koltuk = int(_arg.koltuk)
	vr = VR.baslat(self, _arg.has("vrsahte"))
	if vr:
		kam.current = false
		ses.baslat()
	if _arg.has("ligsezon"):
		# deneme: bir ligde bir kulüple sezon kur, n haftayı hızlı simüle et
		lig.sil(); lig.yeni_sezon(int(_arg.get("liglig", "0")), int(_arg.get("ligtakim", "0")))
		for i in int(_arg.ligsezon):
			if lig.bitti(): lig.sonraki_sezon()    # deneme: hafta sayısı sezonu aşarsa yeni sezona geç (tarihçe dolar)
			if _arg.has("ligkarne"):   # deneme: oyuncu karnesini doldur (ilk 11 oynadı sayılır)
				var oy: Array = lig.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return {"n": x[2], "not_": 5.5 + float(posmod(hash(x[2] + str(i)), 30)) / 10.0, "a": posmod(hash(str(i) + x[2]), 7) / 6})
				lig._karne_yaz(oy); lig._mo_yaz(oy)
			lig.haftayi_simule()
	if _arg.has("ligsakat") and lig.var_mi():   # deneme: ilk 11'den iki oyuncu sakat (0.13.0)
		var I: Array = lig.kadro_satirlari().filter(func(x): return x[5]).map(func(x): return str(x[2]))
		if not lig.d.has("sak"): lig.d.sak = {}
		lig.d.sak[I[3]] = [2, 2]; lig.d.sak[I[8]] = [27, 7]; lig.kaydet()
	if _arg.has("ligant") and lig.var_mi():   # deneme: antrenman programı ve zindelik, ör. --ligant=3:52 (0.14.0)
		var pa := str(_arg.ligant).split(":")
		lig.d.ant = int(pa[0])
		if pa.size() > 1: lig.d.zin = int(pa[1])
		lig.kaydet()
	if _arg.has("ligbas") and lig.var_mi():   # deneme: sıradaki maç için basın toplantısı, ör. --ligbas=1 (0.15.0)
		lig.d.bas = int(_arg.ligbas); lig.mesaj = lig.basin_soru() + " " + Lig.basin_cevap(lig.basin()); lig.kaydet()
	if _arg.has("ligsoy") and lig.var_mi() and not lig.bitti():   # deneme: bu haftaya giden söylentisi (G31)
		var K: Array = lig.kadro_satirlari().filter(func(x): return x[5])
		if not lig.d.has("sy"): lig.d.sy = {}
		lig.d.sy[str(int(lig.d.hafta))] = {"t": "g", "n": str(K[9][2]), "m": str(K[9][1]), "ye": int(K[9][3]), "k": "Madrid Beyaz", "b": 42.0}
		lig.d.sy[str(int(lig.d.hafta) - 1)] = {"t": "a", "n": "Deneme Oyuncu", "m": "SF", "ye": 70, "k": str(lig.takim((lig.biz() + 3) % 18).ad), "b": 8.5}
		lig.gorunum = str(_arg.ligsoy) if str(_arg.ligsoy) != "" and str(_arg.ligsoy) != "1" else "tablo"
	if _arg.has("ligkov") and lig.var_mi():   # deneme: görevden alınma ekranı (G144), ör. --ligkov / --ligkov=istifa
		lig.gorunum = "tablo"
		if str(_arg.ligkov) == "istifa": lig.onay_ver("İstifa et"); lig.istifa_et()
		else: lig._is_kovul("hafta")
	if _arg.has("ligprim") and lig.var_mi():   # deneme: sıradaki maç için galibiyet primi, ör. --ligprim=2 (0.16.0)
		lig.d.prim = int(_arg.ligprim); lig.prim_degistir(0)
	# açılışta dil sorusu: her açılışta, güncellemeden sonra da (CBM 4.29.5 karşılığı, Emre'nin TestFlight bildirimi 23 Ara 2026);
	# web'de yalnız aynı oturumdaki yeniden yüklenmede ve adreste ?dil= varsa atlanır. CBM izleme modunda, VR'de (orada menüde
	# Dil / Language satırı var) ve denemelerde sorulmaz.
	if not vr and not _arg.has("dil") and not _arg.has("dilsorma") and not _dis_mi() and _dil_sor_gerek():
		_dil_sor.call_deferred()
	if _arg.has("molaac"): menu_goster.call_deferred(true)
	if _arg.has("saat"): sec_saat.select(int(_arg.saat)); saat_uygula(int(_arg.saat))
	if _arg.has("duzen") or (OS.has_feature("web") and str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('duzen') || ''", true)) == "1"): duzen_ac.call_deferred()
	if _arg.has("ligtarih"): lig.gorunum = "tarih"
	if _arg.has("ligfik"): lig.gorunum = "fikstur"
	if _arg.has("liggol"): lig.gorunum = "goller"
	if _arg.has("ligkadro"): lig.gorunum = "kadro"
	if _arg.has("ligodul"): lig.gorunum = "odul"
	if _arg.has("ligist"): lig.gorunum = "ist"
	if _arg.has("ligrakip"): lig.gorunum = "rakip"
	if _arg.has("ligseyir"): lig.gorunum = "seyir"
	if _arg.has("lighaber"): lig.gorunum = "haber"
	if _arg.has("ligkulup"): lig.gorunum = "kulup"
	if _arg.has("ligalt"): lig.gorunum = "altyapi"   # 0.17.0
	if _arg.has("ligtr"): lig.gorunum = "transfer"   # 0.18.0
	if _arg.has("ligtral") and lig.var_mi():   # deneme: n transfer yap (kasaya yetecek para konur), ör. --ligtral=2
		for _i in int(_arg.ligtral):
			var A := lig.transfer_adaylar()
			if A.is_empty(): break
			lig.d.kasa = maxf(lig.kasa(), float(A[0].b)); lig.transfer_yap(0)
		lig.mesaj = ""
	if _arg.has("ligtksat") and lig.var_mi():   # deneme (0.19.0): n teklifi kabul et, ör. --ligtksat=1
		for _i in int(_arg.ligtksat):
			lig._teklif_uret(true); lig.teklif_kabul()
		lig.mesaj = ""
	if _arg.has("ligtk") and lig.var_mi(): lig._teklif_uret(true); lig.mesaj = ""   # deneme (0.19.0): bekleyen bir teklif
	if _arg.has("ligaltal") and lig.var_mi():   # deneme: n genci A takıma al, ör. --ligaltal=2
		for _i in int(_arg.ligaltal): lig.altyapi_yukselt(0)
		lig.mesaj = ""
	if _arg.has("ligkurul"): lig.gorunum = "kurul"   # 0.20.0
	if _arg.has("liggel"):   # 0.31.0: gelişim görünümü; --liggeloz=n: n. oyuncuya özel çalışma; --liggelyaz: bir sezon sonu gelişimi
		lig.gorunum = "gelisim"
		if _arg.has("liggeloz") and lig.var_mi(): lig.gel_ozel_degistir(int(_arg.liggeloz))
		if _arg.has("liggelyaz") and lig.var_mi(): lig.d.erase("gelss"); lig._gel_sezon_sonu(); lig._gel_bagla(); lig._transfer_guc()
		lig.mesaj = ""
	if _arg.has("ligsz"): lig.gorunum = "sozlesme"; lig.sz_sec = int(_arg.get("ligszsec", 0)); lig.sz_tek = int(_arg.get("ligsztek", 0))   # 0.30.0
	if _arg.has("ligxg") and lig.var_mi():   # deneme (0.22.0): n tane 3B lig maçının xG kaydı
		lig.d.xgm = []
		for _i in int(_arg.ligxg): lig.d.xgm.append([_i + 1, 1.1 + 0.3 * (_i % 4), 0.9 + 0.2 * (_i % 3), 1 + _i % 3, _i % 2])
		lig.kaydet()
	if _arg.has("ligarsiv"): lig.gorunum = "arsiv"; lig.ar_sec = int(_arg.get("ligarsec", 0))   # 0.21.0: arşiv (--ligarsec=n: n sezon geriye)
	if _arg.has("ligkurulsun") and lig.var_mi():   # deneme (0.20.0): şu isteği kurula sun (0 bütçe, 1 tesis, 2 akademi, 3 güvenoyu), ör. --ligkurulsun=1
		lig.kur_sec = maxi(0, lig.kurul_istekleri().find(int(_arg.ligkurulsun))); lig.kurul_sun(); lig.mesaj = ""
	if _arg.has("ligkursec") and lig.var_mi(): lig.kur_sec = maxi(0, lig.kurul_istekleri().find(int(_arg.ligkursec)))   # deneme: seçili istek
	if _arg.has("ligmd") and lig.var_mi():   # deneme (0.23.0): mali denetim cezası (--ligmd=1 para cezası, 2 + yaz transfer yasağı) ve aşan bir tahmin
		var n := int(_arg.ligmd)
		lig.d.mdc = {"c": snappedf(lig.maas_butcesi() * lig.MD_CEZA * (1.5 if n >= 2 else 1.0), .01), "y": n >= 2, "a": n}
		lig._mal_ekle("mc", float(lig.d.mdc.c)); lig._mal_ekle("t", lig.maas_butcesi() * .3); lig.d.prim = 3; lig.mesaj = ""; lig.kaydet()
	if _arg.has("ligkamp") and lig.var_mi(): lig.gorunum = "kamp"; lig.kamp_sec = int(_arg.get("ligkampsec", 1))   # 0.24.0: hazırlık kampı görünümü (--ligkampsec=k seçili yer)
	if _arg.has("ligkampgit") and lig.var_mi(): lig.kamp_yap(int(_arg.ligkampgit)); lig.mesaj = ""   # deneme (0.24.0): kampa git (−1: yardımcı)
	if _arg.has("ligkupa"): lig.kip = "kupa"   # deneme: kupa kipi (Tam Sürüm kilidi: --magaza=sahte)
	if _arg.has("ligyol"):   # deneme (1923 Yolu): --ligyol yolu açar; --yoli=i ilk adayla başlatıp i maç geçilmiş sayar
		lig.kip = "yol"
		if _arg.has("yoli"): lig.yol_basla(lig.yol_adaylar()[0]); lig.yol.i = int(_arg.yoli); lig.yol_kaydet()
	if _arg.has("yolmac") and lig.yol_var(): yol_mac_basla()
	if _arg.has("milli"):
		# deneme: Milletler Kupası, katılım listesindeki takımla; n maçımızı simüle et (milli=21:2)
		var mp := str(_arg.milli).split(":")
		lig.kip = "kupa"; lig.kupa_basla("mil", lig.kupa_katilim("mil")[int(mp[0])])
		for i in int(mp[1]) if mp.size() > 1 else 0:
			if _arg.has("kupakarne") and lig.kupa_benim_mac() != null:   # deneme: kupa karnesini doldur (ilk 11 oynadı sayılır)
				lig._kupa_karne_yaz(Taktik.kadro_kur(lig.kupa_takim(lig.kupa.ben), str(lig.kupa.ben[0]), "", [], [], false).get("oy", []).map(func(x): return {"n": str(x.n), "not_": 5.6 + float(posmod(hash(str(x) + str(i)), 28)) / 10.0, "a": posmod(hash(str(i) + str(x)), 7) / 6}))
			lig.kupa_sim_mac()
	if _arg.has("ara") and lig.var_mi(): lig.ara(str(_arg.ara).replace("_", " "))   # deneme (G65): --ara=ist_sar
	if _arg.has("millisayfa") and lig.var_mi(): lig.gorunum = "milli"; lig.milli_sec = int(_arg.millisayfa)
	if _arg.has("millikariyer"):
		# deneme (G47): milli takım kariyeri, katılım listesindeki ülkeyle; ":n" kadroyu açıklayıp n maç simüle eder (millikariyer=5:2)
		var mp := str(_arg.millikariyer).split(":")
		lig.sil(); lig.kip = "kupa"; lig.mk_basla(str(lig.kupa_katilim("mil")[int(mp[0])][1])); lig.mk_sec = 3
		if mp.size() > 1:
			lig.mk_acikla()
			for i in int(mp[1]): lig.kupa_sim_mac()
	if _arg.has("lig"): lig_goster(true, _arg.has("kariyerler"))
	if _arg.has("ligmac"): lig_mac_basla()
	if _arg.has("mac"):
		menu_goster(false); _mac_kur(Taktik.kadro_kur(_takim(0, 0), veri.ligler[0].id, _arg.get("dz", ""), [], [], false), Taktik.kadro_kur(_takim(0, 1), veri.ligler[0].id, "", [], [], false), 4, 1, _arg.has("gosterim"))
		if _arg.has("seremoni"):   # deneme: maç önü seremonisinin t. saniyesi
			ses.baslat(); _seremoni_baslat(); _seremoni_t = float(_arg.seremoni)
	if _arg.has("ligmac") and lig.var_mi():   # deneme (G149): lig maçı; seremoni geçilir (canlı puan durumu, anlatım, izleme)
		lig_mac_basla(); _seremoni_bitir(); izle_ayarla(int(_arg.get("izle", "0")))
		if _anl: _anl.beklenen = 0.0
		if _arg.has("izledene"):   # deneme: n kare (1/60 sn) oynat, oyun dakikasını yaz (önemli anlar hızlı geçiyor mu)
			var c0: float = M.clock
			for i in int(_arg.izledene): _process(1.0 / 60.0)
			print("IZLEDENE kip=", izle_kip, " kare=", _arg.izledene, " oyun_sn=", snappedf(M.clock - c0, .01), " dk=", _saat_yazi(), " skor=", M.T[0].score, "-", M.T[1].score)
	if _arg.has("sontablo"):   # deneme (G149): maçı asistanla sonuna kadar oynat, maç sonu oyuncu notları tablosunu göster
		_seremoni_bitir(); M.T[0].human = false
		var n := 0
		while M.state != "over" and n < 60 * 60 * 10: M.step(ADIM); n += 1
		son_rapor = M.rapor_metni(0); _son_bb_kaydet()
		print("SONTABLO ", M.T[0].score, "-", M.T[1].score, " satir=", _son_bb.count("[cell]") / 9, " kart=", M.kartlar, " deg=", M.degisiklikler.size())
	if _arg.has("devre"):   # deneme: devre arası sinemasının t. saniyesi (ilk yarı başsız oynanır)
		_seremoni_bitir()
		var n := 0
		while _devre_t < 0.0 and n < 60 * 60 * 20: _adim(); M.olaylar.clear(); n += 1
		for i in int(float(_arg.devre) * 60): _devre_kare(1.0 / 60.0)
		print("DEVRE t=", snappedf(_devre_t, .01), " state=", M.state, " yarı=", M.half, " gizli=", _devre_gizli.size(), " görünen=", oyuncular.filter(func(f): return f.visible).size())
	if _arg.has("son"):   # deneme: maç sonu sinemasının t. saniyesi
		_seremoni_bitir()
		var n := 0
		while _son_t < 0.0 and n < 60 * 60 * 20:
			_adim(); M.olaylar.clear(); n += 1
			if _devre_t >= 0.0: _devre_bitir()
		for i in int(float(_arg.son) * 60): _son_kare(1.0 / 60.0)
		print("SON t=", snappedf(_son_t, .01), " skor ", M.T[0].score, "-", M.T[1].score, " kazanan=", _son_kazanan, " gizli=", _son_gizli.size())
	if _arg.has("pozdene"):   # deneme: düşüş/kayma/kalkış duruşu, "tür,sn" (dus | k0 | k1); oyun donar, kamera oyuncuda
		_seremoni_bitir()
		var a: PackedStringArray = str(_arg.pozdene).split(",")
		var t := float(a[1]) if a.size() > 1 else 0.0
		var p = M.P[9]
		p.x = PW / 2 + 6; p.y = PL / 2; p.dx = 0; p.dy = 1; p.vx = 0; p.vy = 0
		M.ball.owner = null; M.ball.x = p.x - 2.5; M.ball.y = p.y - 1.0; M.ball.vx = 0; M.ball.vy = 0
		if a[0] == "dus":
			p.dus_sure = M.DUS_SURE; p.dus = maxf(.001, M.DUS_SURE - t); p.dus_tur = 0; p.stun = p.dus
		else:
			p.kayma_tur = 1 if a[0] == "k1" else 0
			if t < .42: p.slide = .42 - t
			else:
				var k: float = M.KALK_KAYMA[p.kayma_tur]
				p.dus_sure = k; p.dus = maxf(.001, k - (t - .42)); p.dus_tur = 10 + p.kayma_tur; p.stun = p.dus
		M.state = "over"
		_pozdene_oy = p
	if _arg.has("gol"):
		var n := 0
		while M.state != "goal" and n < 60 * 600: _adim(); n += 1
		for i in int(float(_arg.gol) * 60): _adim()
	if _arg.has("tekrar"):
		# deneme: golden sonra tekrarın t. saniyesine git
		tekrar.kare(Tekrar.BEKLE + .01); tekrar.kare(float(_arg.tekrar))
	if _arg.has("dalis"):
		# deneme: bir kaleci şuta erken atlayana kadar oynat, sonra dalis saniye ilerlet (görüntü denetimi)
		var n := 0
		while n < 60 * 900:
			_adim(); n += 1
			var uc := false
			for p in M.P:
				if p.role == "G" and p.ucus > 1.45 and M.ball.shot: uc = true
			if uc: break
		for i in int(float(_arg.dalis) * 60): _adim()
	if _arg.has("kafa"):
		# deneme: biri kafaya çıkana kadar oyna, sonra kafa = saniye ilerle
		var n := 0
		while n < 60 * 1800:
			_adim(); n += 1
			var var_mi := false
			for p in M.P: if p.kafa > 0: var_mi = true
			if var_mi: break
		for i in int(float(_arg.kafa) * 60): _adim()
	if _arg.has("tutus"):
		# deneme: kaleci topu tutsun (tutus = yakalamadan sonra geçen saniye)
		var n := 0
		while n < 60 * 900:
			_adim(); n += 1
			if M.ball.owner != null and M.ball.owner.role == "G" and not M.ball.owner.ayak and M.ball.owner.ucus > 0: break
		for i in int(float(_arg.tutus) * 60): _adim()
	if _arg.has("ileri"):
		var n := int(float(_arg.ileri) * 60)
		for i in n: _adim()
	if _arg.has("eldetop"):
		for p in M.P:
			if p.role == "G": M.ball.owner = p; p.ayak = false; p.ucus = 0.0; p.dec = 5.0; p.hold = 0.0; break
	if _arg.has("dene"):
		# başsız deneme: maçı sonuna kadar oynat, skor ve olay sayısını yaz
		var t0 := Time.get_ticks_msec()
		var n := 0
		while M.state != "over" and n < 60 * 60 * 20:
			if n % 90 == 0: M.giris.x = randf_range(-1, 1); M.giris.y = randf_range(-1, 1); M.giris.pasE = randf() < .3; M.giris.sutE = randf() < .2
			M.step(ADIM)
			for o in M.olaylar:
				if _arg.has("spikerdene"): _spiker_olay(o)
				if o[0] == "banner" and o[1] in ["PENALTI", "OFSAYT", "VAR", "SAKATLIK"] or o[0] == "kart": print("  ", M.min_label(), "' ", o[1], " · ", o[2])
			M.olaylar.clear(); n += 1
			if _arg.has("spikerdene"): spiker.adim(ADIM, M.state == "play")
		print("TEST bitti: ", M.T[0].t.kisa, " ", M.T[0].score, "-", M.T[1].score, " ", M.T[1].t.kisa, " adım=", n, " dk=", M.min_label(), " goller=", M.events, " süre(ms)=", Time.get_ticks_msec() - t0, " faul=", M.faul, " ofsayt=", M.ofsayt, " kart=", M.kartlar, " korner=", M.korner, " değişiklik=", M.degisiklikler.map(func(d): return str(d.min) + "' " + d.in + "↔" + d.out))
		if lig_maci:
			_lig_bitir()
			print("LİG: hafta ", int(lig.d.hafta), " sıra ", lig.sira_biz(), " · son hafta ", lig.son_hafta.map(func(m): return lig.takim(int(m[0])).kisa + " " + str(int(m[2])) + "-" + str(int(m[3])) + " " + lig.takim(int(m[1])).kisa))
		get_tree().quit(); return
	if _arg.has("plonjon"):
		# deneme: misafir kalecisini uçuşun t. saniyesinde dondur
		for p in M.P:
			if p.role == "G" and p.team == int(_arg.get("kt", "1")):
				p.ucus_tur = int(_arg.get("tur", "1")); p.ucus = Futbolcu.UCUS_T - float(_arg.plonjon); p.ucus_yan = float(_arg.get("yan", "1"))
				p.ucus_z = float(_arg.get("z", ".8")); p.ucus_ofs = Vector2.ZERO
				M.ball.x = p.x + 3; M.ball.y = p.y + M.fwd_of(p.team) * 9; M.ball.owner = null; M.ball.vx = 0; M.ball.vy = 0
		_donuk = true
	if _dis_mi(): _dis_basla()
	if _arg.has("ekran"):
		if vr and _arg.has("bak"): vr.kafa.rotation_degrees = Vector3(float(_arg.bak), float(_arg.get("don", "0")), 0)
		if not _arg.has("lig"): menu_goster(_arg.has("menu"))
		if _arg.has("yardim"): yardim_goster(true)
		if _arg.has("rapor"):   # deneme: uzun maç raporu (kariyer satırı ekranı aşacak kadar uzun)
			son_rapor = "MAÇ RAPORU\nAnkara Siyah  1 - 3  İstanbul Sarı-Lacivert\n\nMAÇIN YILDIZI:  I. Yokzek  (İSL)  ·  8.1\n  Kariyeri: " + " · ".join(range(8).map(func(i): return "2021–22 Bursa Spor (29 M · 3 G) kiralık")) + "\n" + "\nSATIR".repeat(40)
			rapor_goster()
		if _arg.has("macrapor"):   # deneme (0.22.0): gerçek bir yapay zekâ maçının raporu (maçın akışı dahil)
			var v = JsonOku.dosya("res://veri/takimlar.json")
			seed(int(_arg.get("tohum", "3")))
			var R := Mac.new(Taktik.kadro_kur(v.ligler[0].takimlar[0], "tr", "", [], [], false), Taktik.kadro_kur(v.ligler[0].takimlar[3], "tr", "", [], [], false), 4, 1, false)
			R.T[0].human = false
			for _i in 60 * 60 * 8:
				R.step(1.0 / 60.0)
				if R.state == "over": break
			son_rapor = R.rapor_metni(0)
			if str(_arg.macrapor) == "akis": son_rapor = "MAÇ RAPORU\n" + son_rapor.substr(son_rapor.find("\nİSTATİSTİK") + 1)   # ekran görüntüsü için akışa kaydır
			rapor_goster()
		if _arg.has("sontablo"):
			rapor_goster()
			await get_tree().create_timer(.4).timeout
			(yardim_panel.get_parent().get_parent() as ScrollContainer).scroll_vertical = int(_arg.get("rapkay", "0"))
		if _arg.has("kaydir") and lig_ekran:   # deneme (0.23.0): lig ekranının gövdesini n piksel aşağı kaydır (uzun raporun altı)
			await get_tree().create_timer(.5).timeout
			for sc in lig_ekran.find_children("*", "ScrollContainer", true, false): (sc as ScrollContainer).scroll_vertical = int(_arg.kaydir)
		await get_tree().create_timer(float(_arg.get("bekle", "1.5"))).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_arg.ekran)
		print("ekran kaydedildi: ", _arg.ekran, " dk=", _saat_yazi() if M else "", " seyirci=", stad.seyirci_sayisi(), " fps=", Engine.get_frames_per_second(),
			" çizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" üçgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_tree().quit()

# ---------- CBM Modern: Champion Battle Manager maçını izleme (maçı CBM oynatır, burada yalnız çizilir) ----------
var dis: DisMac = null
var _dis_bekle := 0.0
var _dis_hiz := 1.0
# Mr. Anduv! FM film müziği (FIFA gibi): menülerde Mr. Anduv! şarkıları çalar, maça çıkınca susar. Çalan sayfadaki JS radyodur
# (export_presets head_include: mranduv-fm.js); Godot yalnız "menüdeyiz / maçtayız" bilgisini değişince bir kez verir.
var _muzik_menu := -1
# G150 (Emre, 19 Ara 2026): Ayarlar'da Müzik / Ses efektleri / Spiker ayrı ayrı. Müzik kapalıyken stat hoparlörü ve menüdeki
# Mr. Anduv! FM susar (Spotify dinleyen oyuncu için); efektler ve spiker sürer. Web'de ortak ayarla (mranduv_ses_ayar) eşitlenir.
var muzik_acik := true
func ses_ayar_web(ilk := false) -> void:
	if not OS.has_feature("web"): return
	if ilk:   # sayfadaki ortak ayar (başka bir Mr. Anduv! sayfasında değiştirilmiş olabilir) önce okunur
		var r = JavaScriptBridge.eval("(function(){try{var a=JSON.parse(localStorage.getItem('mranduv_ses_ayar')||'null');return a?[a.muzik!==false,a.efekt!==false,a.konusma!==false].join(','):''}catch(e){return ''}})()", true)
		var p := str(r).split(",")
		if p.size() == 3:
			muzik_acik = p[0] == "true"; ses.acik = p[1] == "true"; spiker.acik = p[2] == "true"
			if stad_muzik: stad_muzik.acik = muzik_acik
	var js := "(function(m,e,k){try{var a={muzik:m,efekt:e,konusma:k};localStorage.setItem('mranduv_ses_ayar',JSON.stringify(a));if(window.SesAyar&&SesAyar.ayarla){SesAyar.ayarla('muzik',m);SesAyar.ayarla('efekt',e);SesAyar.ayarla('konusma',k);return}window.SesAyar=window.SesAyar||{muzik:function(){var b=JSON.parse(localStorage.getItem('mranduv_ses_ayar')||'{}');return b.muzik!==false},efekt:function(){return true},konusma:function(){return true}};dispatchEvent(new CustomEvent('mranduv-sesayar',{detail:a}));dispatchEvent(new CustomEvent('mranduv-dismuzik',{detail:!m}));var F=window.MrAnduvFM;if(F&&!m&&F.oyunBitti)F.oyunBitti()}catch(x){}})(%s,%s,%s)"
	JavaScriptBridge.eval(js % [str(muzik_acik).to_lower(), str(ses.acik).to_lower(), str(spiker.acik).to_lower()])
	_muzik_menu = -1; _muzik_bildir()
func _muzik_bildir() -> void:
	if not OS.has_feature("web"): return
	var m := 1 if (menu_acik and (M == null or M.demo) and muzik_acik) else 0
	if m == _muzik_menu: return
	_muzik_menu = m
	JavaScriptBridge.eval("window.kmMuzik&&kmMuzik(%d)" % m)

func _dis_mi() -> bool:
	if _arg.has("cbmdene"): return true
	return OS.has_feature("web") and str(JavaScriptBridge.eval("location.search", true)).contains("cbm=1")
func _dis_js(ifade: String) -> String:
	if not OS.has_feature("web"): return ""
	var r = JavaScriptBridge.eval(ifade, true)
	return "" if r == null else str(r)
func _dis_basla() -> void:
	dis = DisMac.new()
	_arg["tekrarsiz"] = "1"; menu_goster(false); menu.visible = false; ui.visible = false
	AudioServer.set_bus_mute(0, true)       # sesler CBM'den gelir (taraftar, düdük, spiker)
	if OS.has_feature("web"): JavaScriptBridge.eval("window.__cbmHazir = true", true)
func _dis_kur(d: Dictionary) -> void:
	dis.kur(d); M = dis; _lig_bitis = 0.0
	# maç saati (G22, CBM): CBM "saat" gönderirse o (0 gece, 1 gün batımı, 2 gündüz); yoksa eşleşmeden sabit seçim:
	# maçların çoğu akşam (gece %55, gün batımı %25, gündüz %20); aynı eşleşme her izleyişte aynı saatte oynanır
	var sa := int(d.get("saat", -1))
	if sa < 0:
		var h := absi(hash(str(d.get("ev", {}).get("ad", "")) + "|" + str(d.get("dep", {}).get("ad", "")))) % 100
		sa = 0 if h < 55 else (1 if h < 80 else 2)
	if sec_saat: sec_saat.select(sa)
	saat_uygula(sa)
	if stad: stad.queue_free()
	stad = Stadyum.new(); stad.hafif = hafif; dunya.add_child(stad)
	stad.kur(M.T[0].kit, M.T[1].kit, veri.panolar)
	stad.pankart_kur(_takim_kisa(0), _takim_kisa(1))
	Futbolcu.hafif = hafif
	for f in oyuncular: f.queue_free()
	oyuncular.clear()
	for p in M.P: _futbolcu_kur(p)
	_hakem_kur()
	if hafif: _golge_kur()
	_pgolge_kur()
	stad.skor(skor_yazi("-"))
func _dis_kare(dt: float) -> void:
	var kurulum := ""
	if _arg.has("cbmdene"):
		if M != dis: kurulum = FileAccess.get_file_as_string(_arg.cbmdene + ".kurulum.json")
	else:
		kurulum = _dis_js("(function(){var k=window.__cbmKurulum||'';window.__cbmKurulum='';return k})()")
	if kurulum != "": _dis_kur(JsonOku.metin(kurulum))
	if M != dis: return
	var kare := ""
	if _arg.has("cbmdene"):
		_dis_bekle += dt
		var L: Array = JSON.parse_string(FileAccess.get_file_as_string(_arg.cbmdene + ".kareler.json"))
		var i := mini(int(_dis_bekle * 30), L.size() - 1)
		kare = JSON.stringify(L[i])
	else:
		kare = _dis_js("window.__cbmKare||''")
		var km := _dis_js("window.__cbmKamera==null?'':String(window.__cbmKamera)")
		if km != "" and int(km) != kam_mod: kam_mod = int(km) % KAMERALAR.size()
	if kare != "":
		var f = JSON.parse_string(kare)
		if f is Dictionary:
			# CBM maçı hızlandırınca (x2, x4) ya da tekrarı ağır çekimde oynatınca çizim de aynı oyun zamanında akar:
			# kaleci uçuşu, vuruş, kamera takibi oyunun hızına uyar (yoksa x4'te kaleci geç atlar, kamera topu kaçırır)
			_dis_hiz = clampf(float(f.get("h", 1.0)), 0.05, 6.0)
			dis.kare(f, dt * _dis_hiz)
			for o in f.get("o", []):
				var c := dis.olay(o)
				if c.size(): _olay(c)
	var ol := _dis_js("JSON.stringify((window.__cbmOlay||[]).splice(0))")
	if ol != "":
		var L = JsonOku.metin(ol)
		if L is Array:
			for o in L:
				var c := dis.olay(o)
				if c.size(): _olay(c)
	_ciz(dt * _dis_hiz)
	# CBM'in üst bilgi alanı top altındayken saydamlaşsın diye topun ekrandaki yeri (0–1 oranı) iframe penceresine yazılır
	_top_ekran_say += 1
	if OS.has_feature("web") and _top_ekran_say % 6 == 0 and is_instance_valid(top) and is_instance_valid(kam):
		var vp := get_viewport().get_visible_rect().size
		var g := top.global_position
		var yer := Vector2(-1, -1) if kam.is_position_behind(g) else kam.unproject_position(g)
		JavaScriptBridge.eval("window.__kmTop=[%.3f,%.3f]" % [yer.x / maxf(vp.x, 1.0), yer.y / maxf(vp.y, 1.0)])

# saç modeli oyuncunun adından (her maçta aynı oyuncu aynı görünür): %45 kısa, %15 kazınmış, %20 dolgun, %10 kıvırcık, %10 arkadan uzun
static func _sac_stili(ad: String) -> int:
	var h := absi(ad.hash()) % 100
	return 0 if h < 45 else (1 if h < 60 else (2 if h < 80 else (3 if h < 90 else 4)))

func _hakem_kur() -> void:
	if hakemler: hakemler.queue_free()
	hakemler = Hakemler.new()
	dunya.add_child(hakemler)
	hakemler.kur()
	if kulube: kulube.queue_free()
	kulube = Kulube.new(); kulube.hafif = hafif
	dunya.add_child(kulube)
	kulube.kur(M, _y(0))

func _futbolcu_kur(p) -> Futbolcu:
	var kit: Dictionary = M.T[p.team].kit
	var gk: bool = p.role == "G"
	var serit: String = kit.c2 if Mac.renk_farki(kit.c1, kit.c2) > 128 else "#ffffff"
	var renk := {"forma": ("#f3d35a" if p.team == 0 else "#3ec46d") if gk else kit.c1,
		"serit": "#1d1d1d" if gk else serit, "sort": "#1d1d1d" if gk else kit.c2,
		"tozluk": "#1d1d1d" if gk else kit.c1, "ten": p.ten, "sac": p.sac, "eldiven": "#f4f4f4" if gk else null,
		"stil": _sac_stili(str(p.n) if str(p.n) != "" else "%d-%d" % [p.team, p.no])}
	var f := Futbolcu.new()
	dunya.add_child(f)
	f.kur(renk, p.no, .96 + float((p.no * 37) % 9) / 100.0, str(p.n))
	oyuncular.append(f)
	f.set_meta("oy", p)
	return f

# oyuncu değişikliği / eldiven giyen saha oyuncusu: o oyuncunun görünümünü yeniden kur
func _yeniden_kur(p) -> void:
	for f in oyuncular:
		if f.get_meta("oy") == p:
			oyuncular.erase(f); f.queue_free(); break
	var yeni := _futbolcu_kur(p)
	yeni.position = W(p.x, p.y)

func _golge_kur() -> void:
	if golgeler: golgeler.queue_free()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := PlaneMesh.new(); q.size = Vector2(1, 1); mm.mesh = q
	mm.instance_count = M.P.size() + 1
	golgeler = MultiMeshInstance3D.new(); golgeler.multimesh = mm
	var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, cull_disabled;\nvoid fragment(){ float d = length(UV - vec2(.5)) * 2.0; ALBEDO = vec3(0.0); ALPHA = .45 * (1.0 - smoothstep(.35, 1.0, d)); }"
	sm.shader = sh; golgeler.material_override = sm
	golgeler.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dunya.add_child(golgeler)

func _pgolge_kur() -> void:
	if pgolge: pgolge.queue_free()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := PlaneMesh.new(); q.size = Vector2(1, 1); mm.mesh = q
	mm.instance_count = (M.P.size() + 1) * PROJEKTOR.size()
	pgolge = MultiMeshInstance3D.new(); pgolge.multimesh = mm
	var sm := ShaderMaterial.new(); var sh := Shader.new()
	# UV.y: 0 ayak ucu, 1 gölgenin ucu — ayakta koyu, uca doğru silinir; yanlar yumuşak
	sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, cull_disabled;\nvoid fragment(){ float x = abs(UV.x - .5) * 2.0; float y = UV.y; ALBEDO = vec3(0.0); ALPHA = .2 * (1.0 - smoothstep(.25, 1.0, x)) * (1.0 - smoothstep(.0, 1.0, y)) * smoothstep(-.02, .08, y); }"
	sm.shader = sh; pgolge.material_override = sm
	pgolge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dunya.add_child(pgolge)

func _pgolge_guncelle(i: int, wp: Vector3, boy: float) -> void:
	var mm := pgolge.multimesh
	for j in PROJEKTOR.size():
		var t: Vector2 = PROJEKTOR[j]
		var yon := Vector2(wp.x - t.x, wp.z - t.y)
		var uz := yon.length()
		yon /= maxf(uz, .001)
		# projektör yüksekliği ~40 m: gölge boyu = boy × uzaklık / yükseklik (yakın direğin gölgesi kısa)
		var L := clampf(boy * uz / 40.0, .9, 4.0)
		var x := Vector3(-yon.y, 0, yon.x) * .5
		var z := Vector3(yon.x, 0, yon.y) * L
		mm.set_instance_transform(i * PROJEKTOR.size() + j, Transform3D(Basis(x, Vector3.UP, z), wp + Vector3(yon.x, 0, yon.y) * (L * .5 - .05) + Vector3(0, .02 + j * .001, 0)))

func _takim(lig: int, i: int) -> Dictionary: return veri.ligler[lig].takimlar[i]

# ---------- ortam: gece maçı ----------
func _ortam() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color("#070b18"); ps.sky_horizon_color = Color("#1c2638")
	ps.ground_bottom_color = Color("#0b0d10"); ps.ground_horizon_color = Color("#1c2638")
	ps.sun_angle_max = 0.0
	sky.sky_material = ps; _gok = ps; _env = env
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8ea4c4"); env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 1.05
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_bloom = .05; env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.08
	if hafif or _arg.has("mobil"):
		env.glow_enabled = false; env.adjustment_enabled = false
	we.environment = env
	add_child(we)
	# projektörlerin birleşik ışığı: hafif sıcak beyaz, gölgeli
	var gl := DirectionalLight3D.new()
	gl.rotation_degrees = Vector3(-58, 28, 0)
	gl.light_color = Color("#fff4e2"); gl.light_energy = 1.35
	gl.shadow_enabled = true; gl.shadow_bias = .03; gl.shadow_normal_bias = 1.2
	gl.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gl.directional_shadow_max_distance = 140.0
	add_child(gl); gunes = gl
	if hafif:
		# Quest / telefon: gerçek gölge haritası yerine oyuncu altı yumuşak leke (çok daha ucuz)
		gl.shadow_enabled = false
	# karşı projektör: gölgesiz dolgu
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-50, 208, 0); dl.light_color = Color("#e8eeff"); dl.light_energy = .55
	add_child(dl); _dolgu = dl
	_hafif_isik(0)

# Maç saati: 0 gece (projektörler), 1 gün batımı, 2 gündüz. Aynı stadyum, farklı gök ve ışık (FIFA'daki saat seçimi gibi).
var _gok: ProceduralSkyMaterial
var _env: Environment
var _dolgu: DirectionalLight3D
const SAATLER := ["Gece", "Gün batımı", "Gündüz"]
func saat_uygula(i: int) -> void:
	if _gok == null: return
	match i:
		1:
			_gok.sky_top_color = Color("#2b3a66"); _gok.sky_horizon_color = Color("#f08a4b")
			_gok.ground_horizon_color = Color("#9a5a3a"); _gok.ground_bottom_color = Color("#1a1210")
			_env.ambient_light_color = Color("#d9a88a"); _env.ambient_light_energy = .6
			gunes.light_color = Color("#ffc38a"); gunes.light_energy = 1.25; gunes.rotation_degrees = Vector3(-22, 62, 0)
			_dolgu.light_color = Color("#9fb4ff"); _dolgu.light_energy = .45
		2:
			_gok.sky_top_color = Color("#3d7fd6"); _gok.sky_horizon_color = Color("#b9d6f2")
			_gok.ground_horizon_color = Color("#b9d6f2"); _gok.ground_bottom_color = Color("#3a4a3a")
			_env.ambient_light_color = Color("#d8e6f7"); _env.ambient_light_energy = 1.05
			gunes.light_color = Color("#fffbf2"); gunes.light_energy = 1.85; gunes.rotation_degrees = Vector3(-48, 120, 0)
			_dolgu.light_color = Color("#dfe9ff"); _dolgu.light_energy = .35
		_:
			_gok.sky_top_color = Color("#070b18"); _gok.sky_horizon_color = Color("#1c2638")
			_gok.ground_horizon_color = Color("#1c2638"); _gok.ground_bottom_color = Color("#0b0d10")
			_env.ambient_light_color = Color("#8ea4c4"); _env.ambient_light_energy = .55
			gunes.light_color = Color("#fff4e2"); gunes.light_energy = 1.35; gunes.rotation_degrees = Vector3(-58, 28, 0)
			_dolgu.light_color = Color("#e8eeff"); _dolgu.light_energy = .55
	_hafif_isik(i)

# Telefon / Quest (hafif çizim): parıltı (glow) ve kontrast/doygunluk ayarı kapalı, gerçek gölge yok; bunların yerine ışık
# biraz güçlendirilir ki çim ve çizgiler masaüstündeki kadar aydınlık görünsün (Emre, 20 Ara 2026: "görüntü biraz karanlık").
# Gece ve gün batımında fark en çok; gündüzde az. iPhone (web_ios) WebGL çıkışı ayrıca bir tık daha koyu düşer.
func _hafif_isik(i: int) -> void:
	if not hafif or _env == null: return
	var k: float = [1.45, 1.3, 1.12][clampi(i, 0, 2)]
	if mobil_web and OS.has_feature("web_ios"): k *= 1.12
	_env.ambient_light_energy *= k; gunes.light_energy *= k; _dolgu.light_energy *= k
	_env.tonemap_exposure = 1.05 * (1.0 + (k - 1.0) * .5)

# ---------- maç kurulumu ----------
func _mac_kur(ev: Dictionary, dep: Dictionary, sure: int, zor: int, gosterim: bool, deplasman := false) -> void:
	M = Mac.new(ev, dep, sure, zor, gosterim, deplasman); _lig_bitis = 0.0
	if stad: stad.queue_free()
	stad = Stadyum.new(); stad.hafif = hafif; dunya.add_child(stad)
	# tribünler ve taraftar sesi gerçek ev sahibine göre: kullanıcı deplasmandaysa stat rakibin rengindedir
	stad.kur(M.T[_y(0)].kit, M.T[_y(1)].kit, veri.panolar)
	stad.pankart_kur(_takim_kisa(_y(0)), _takim_kisa(_y(1)))
	_kore_t = 0.0; _mes_t = [0.0, 0.0]
	Futbolcu.hafif = hafif
	for f in oyuncular: f.queue_free()
	oyuncular.clear()
	for p in M.P: _futbolcu_kur(p)
	_hakem_kur()
	_birikim = 0.0
	if hafif: _golge_kur()
	_pgolge_kur()
	_tabela()
	_anl = Anlatim.new(M) if not gosterim else null
	if _yorum: _yorum.text = ""; _yorum.visible = false
	izle_ayarla(0)
	_ctab_t = 0.0

# ---------- döngü ----------
func _process(dt: float) -> void:
	if dis: _dis_kare(dt); return
	_kol_kare(dt)
	_muzik_bildir()
	_girdi()
	var tekrarda := tekrar.kare(dt) if (M != null and vr == null) else false
	if _tekrar_kutu: _tekrar_kutu.visible = tekrarda
	if tekrarda: _birikim = 0.0; afis.visible = false; _afis_t = 0.0
	# en çok 2 motor adımı / kare: yavaş bir karenin ardından "yetişmeye çalışıp" kareleri daha da yavaşlatma sarmalı olmasın
	var odt := dt * (.3 if _yavas > 0 else 1.0); _yavas -= dt
	# İzleme · önemli anlar: asistan oynarken sakin dakikalar hızla geçer (CBM ATLA_K = 14 adım / kare)
	var adim_sinir := 2
	if izle_kip == 2 and M != null and not M.demo and not menu_acik and not tekrarda and not _onemli_an(): adim_sinir = 14; _birikim = ADIM * 14
	_birikim = minf(_birikim + odt, ADIM * adim_sinir)
	var adim := 0
	if _seremoni_t >= 0.0: _seremoni_kare(dt); _birikim = 0.0
	if _devre_t >= 0.0: _devre_kare(dt); _birikim = 0.0
	if _son_t >= 0.0: _son_kare(dt); _birikim = 0.0
	while _birikim >= ADIM and adim < adim_sinir and not _donuk and not tekrarda and _seremoni_t < 0.0 and _devre_t < 0.0 and _son_t < 0.0:
		_birikim -= ADIM; adim += 1
		_adim()
	_ara = 1.0 if (tekrarda or _donuk or (menu_acik and M != null and not M.demo)) else clampf(_birikim / ADIM, 0.0, 1.0)
	_sinema_guncelle(dt, tekrarda)
	_ciz(dt)
	if M != null and not M.demo and not menu_acik and not tekrarda: spiker.adim(dt, M.state == "play")
	if _anl != null and M != null and not menu_acik and not tekrarda and M.state != "over" and _seremoni_t < 0.0:
		var yz: String = _anl.tik(dt)
		if yz != "": _yorum.text = yz; _yorum.visible = true
	_ctab_guncelle(dt)
	if not _arg.has("temiz"): mola.rehber(dt, 1 if vr != null else (2 if dokunmatik else 0))
	if mola_panel.visible: _mola_ciz()
	_canli_guncelle(dt)
	if mola.sil_acik: pass   # soru açıkken biten maç işlenmez, vazgeçince kaldığı yerden
	elif lig_maci and M and M.state == "over":
		# lig maçı bitti: düdükten birkaç saniye sonra sonuç işlenir, lig ekranına dönülür
		_lig_bitis += dt
		if _lig_bitis > 4.5 and _son_t < 0.0: _lig_bitir()
	elif M and M.state == "over" and not M.demo and not lig_maci:
		# hızlı maç bitti: düdükten birkaç saniye sonra ana menüye dönülür, skor afişte kalır (aynı eşleşme MAÇA BAŞLA ile yeniden oynanır)
		_lig_bitis += dt
		if _lig_bitis > 4.5 and _son_t < 0.0: _hizli_bitir()
	if _afis_t > 0:
		_afis_t -= dt
		if _afis_t <= 0: afis.visible = false

func _adim() -> void:
	if M == null: return
	if not menu_acik or M.demo:
		_onceki.resize(M.P.size())
		for i in M.P.size(): _onceki[i] = Vector2(M.P[i].x, M.P[i].y)
		_onceki_top = Vector3(M.ball.x, M.ball.y, M.ball.z)
		M.step(ADIM)
		tekrar.adim(M)
	for o in M.olaylar: _olay(o)
	M.olaylar.clear()
	if M.state == "over" and M.demo:
		# gösterim maçı biter bitmez yenisi başlar
		var lg: Dictionary = veri.ligler[randi() % veri.ligler.size()]
		var L: Array = lg.takimlar
		var a := randi() % L.size(); var b := (a + 1 + randi() % (L.size() - 1)) % L.size()
		_mac_kur(Taktik.kadro_kur(L[a], lg.id, "", [], [], false), Taktik.kadro_kur(L[b], lg.id, "", [], [], false), 4, 1, true)

func _olay(o: Array) -> void:
	if M != null and not M.demo: _spiker_olay(o)
	if _anl != null and M != null and not M.demo: _anlatim_olay(o)
	match o[0]:
		"banner":
			afis_goster(o[1], o[2], 2.2)
			if o[1] == "DEVRE ARASI": _devre_baslat()
			if o[1] == "MAÇ SONU": _son_baslat()
			if o[1] == "OFSAYT" and hakemler: hakemler.bayrak(M.ball.x < PW / 2)
		"flash": afis_goster(o[1], "", 1.0)
		"duduk":
			ses.duduk(int(o[1]))
			if hakemler: hakemler.duduk()
		"vurus": ses.vurus(float(o[1]))
		"sut":
			# vuruşun ağırlığı (FIFA hissi): bir an ağır çekim, kamera hafifçe sarsılır, telefonda kısa titreşim
			_yavas = .07; _sarsinti = maxf(_sarsinti, .35 * float(o[2]))
			if vr == null and dokunmatik and not M.demo: Input.vibrate_handheld(25)
			if vr and not M.demo: vr.sag.trigger_haptic_pulse("haptic", 0.0, .8, .06, 0.0)
		"ooo": ses.ooo()
		"direk":
			ses.direk(); _sarsinti = maxf(_sarsinti, .35)
		"gol":
			ses.file(); ses.gol(); _sarsinti = 1.0
			if not M.demo: _yavas = .9      # top ağlara gidince bir an ağır çekim
			if vr == null and dokunmatik and not M.demo: Input.vibrate_handheld(90)
			if vr and not M.demo:
				vr.sag.trigger_haptic_pulse("haptic", 0.0, 1.0, .2, 0.0); vr.sol.trigger_haptic_pulse("haptic", 0.0, 1.0, .2, 0.0)
			if vr == null and not _arg.has("tekrarsiz"): tekrar.gol()
			ses.taraftar(_y(int(o[1])), "tezahurat", 2.4); ses.taraf_sustur(_y(1 - int(o[1])), 25.0)
			_tabela()
		"taraftar": ses.taraftar(_y(int(o[1])), o[2])
		"tik": ses.tik()
		"kart":
			if hakemler: hakemler.kart(o[1] == "S")
			afis_goster({"S": "SARI KART", "K": "KIRMIZI KART", "K2": "İKİNCİ SARI · KIRMIZI"}[o[1]], o[2], 2.6)
		"degisiklik", "kaleci_degisti": _yeniden_kur(o[1])
		"gol_iptal":
			if stad_muzik: stad_muzik.gol_iptal()   # Emre, 18 Ara 2026: iptal edilen golün müziği çalmaya devam etmesin
			_tabela(); ses.taraftar(_y(int(o[1])), "yuh"); ses.taraftar(_y(1 - int(o[1])), "alkis", 1.2)
		"atildi":
			for f in oyuncular:
				if f.get_meta("oy") == o[1]: f.visible = false

# ---------- CBM 4.28'den çapraz derç (G149): anlatım olayları, izleme, canlı puan durumu, oyuncu tabloları ----------
const MVK_TR := {"G": "KL", "D": "DF", "O": "OS", "F": "FV"}
const MVK_EN := {"G": "GK", "D": "DF", "O": "MF", "F": "FW"}
static func mvk(r: String) -> String: return (MVK_EN if Dil.en else MVK_TR).get(r, r)

func _anlatim_olay(o: Array) -> void:
	match str(o[0]):
		"gol": _anl.olay("gol", int(o[1]))
		"ooo": _anl.olay("kurtaris")
		"kart": _anl.olay("kirmizi" if str(o[1]) != "S" else "")
		"flash":
			if str(o[1]) == "KORNER": _anl.olay("korner", 1 - int(M.ball.last_team))
		"banner":
			match str(o[1]):
				"PENALTI": _anl.olay("penalti")
				"SAKATLIK": _anl.olay("sakat")
				_: _anl.olay("")

# önemli an: gol / tekrar / VAR, kaleye 35 m'den yakın duran top (korner, frikik, penaltı), top kaleye 22 m'den yakın,
# şut havada, başlama vuruşunun ilk dakikası ve devrelerin son dakikası. Taç, aut ve orta sahadaki pas trafiği hızlı geçer.
func _onemli_an() -> bool:
	var st := str(M.state)
	if st != "play" and st != "pre": return true
	var y: float = M.ball.y
	if st == "pre" or M.set_piece != null: return y < 35.0 or y > PL - 35.0
	if M.clock < M.dur / 90.0 or M.minute() % 45 >= 44 or M.minute() >= 88: return true
	if y < 22.0 or y > PL - 22.0: return true
	return bool(M.ball.shot)

func izle_ayarla(k: int) -> void:
	izle_kip = k
	if M == null or M.demo or dis: return
	M.T[0].human = k == 0

# yan ekranda imzanın altında sağda; dik ekranda sağ üst dar olduğu için skor tabelasının altında solda
func _canli_yerlestir() -> void:
	if _canli_dugme == null or _imza == null or _canli_yer.is_empty(): return
	var ust: float = _canli_yer.ust; var sol: float = _canli_yer.sol; var sag: float = _canli_yer.sag
	var iy: float = 16 + ust + _imza.get_combined_minimum_size().y + 8
	_canli_dugme.offset_right = -14 - sag; _canli_dugme.offset_left = _canli_dugme.offset_right - maxf(_canli_dugme.get_combined_minimum_size().x, 200.0)
	_canli_dugme.offset_top = iy; _canli_dugme.offset_bottom = iy + 34
	_canli_sc.custom_minimum_size.y = minf(230.0, float(_canli_yer.h) * (.28 if dikey else .42))
	if dikey and _tp:
		_canli.set_anchors_preset(Control.PRESET_TOP_LEFT)
		var alt_y: float = _tp.position.y + _tp.size.y
		if canli_serit and canli_serit.visible: alt_y += canli_serit.size.y + 6
		var cy: float = maxf(alt_y, iy + 34) + 8
		_canli.offset_left = 18 + sol; _canli.offset_right = _canli.offset_left + 290
		_canli.offset_top = cy; _canli.offset_bottom = cy + _canli_sc.custom_minimum_size.y + 20
	else:
		_canli.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		var cy2: float = iy + 42
		_canli.offset_right = -14 - sag; _canli.offset_left = _canli.offset_right - 290
		_canli.offset_top = cy2; _canli.offset_bottom = cy2 + _canli_sc.custom_minimum_size.y + 20

func _ctab_guncelle(dt: float) -> void:
	if _canli == null: return
	# öbür maçların skor şeridi skor tabelasının (anlatım ve zaman çizgisiyle uzayan) hemen altında
	if canli_serit and _tp: canli_serit.position = Vector2(_tp.position.x, _tp.position.y + _tp.size.y + 6)
	# telefonda duyuru (GOL, KART, ilk maç ipucu) bunların altında kalıp okunmuyordu: duyuru sürerken çakışan şerit / tablo çekilir
	for k: Control in [canli_serit, _canli]:
		if k: k.modulate.a = 0.0 if afis.visible and afis.get_global_rect().intersects(k.get_global_rect()) else 1.0
	var goster: bool = lig_maci and not kupa_maci and M != null and not M.demo and lig.var_mi() and not lig.bitti() and not menu_acik and vr == null and _seremoni_t < 0.0 and dis == null
	_canli_dugme.visible = goster
	_canli.visible = goster and canli_acik
	if not goster: _canli_once = {}; return
	_canli_dugme.text = ("Hide table" if canli_acik else "League table") if Dil.en else ("Puan durumunu gizle" if canli_acik else "Puan durumu")
	if not canli_acik: return
	_ctab_t -= dt
	if _ctab_t > 0.0: return
	_ctab_t = 1.0
	_canli_yerlestir()
	_canli_yazi.text = canli_tablo()
	if Time.get_ticks_msec() - _canli_el > 6000:
		var n: int = (lig.d.takimlar as Array).size()
		var ben := 0
		var T: Array = lig.canli_tablo(M.minute(), M.T[0].score, M.T[1].score)
		for k in T.size():
			if int(T[k].i) == lig.biz(): ben = k
		var satir: float = _canli_yazi.get_content_height() / float(n + 1)
		_canli_sc.scroll_vertical = int(maxf(0.0, (ben - 3) * satir))

# maç içi canlı puan durumu (BBCode): sıra (maç başına göre ▲▼), takım, O, Av, P; bizim satır altın, oynanan maçlardaki takımlar canlı
func canli_tablo() -> String:
	var T: Array = lig.canli_tablo(M.minute(), M.T[0].score, M.T[1].score)
	if T.is_empty(): return ""
	if _canli_once.is_empty():
		var T0: Array = lig.tablo()
		for k in T0.size(): _canli_once[int(T0[k].i)] = k
	var t := "[table=5][cell][b]#[/b][/cell][cell][b]%s[/b][/cell][cell][b]%s[/b][/cell][cell][b]%s[/b][/cell][cell][b]%s[/b][/cell]" % (["Team", "Pld", "GD", "Pts"] if Dil.en else ["Takım", "O", "Av", "P"])
	for k in T.size():
		var r: Dictionary = T[k]
		var once: int = int(_canli_once.get(int(r.i), k))
		var ok := ""
		if once > k: ok = " [color=#5fd17a]▲[/color]"
		elif once < k: ok = " [color=#ff8a7a]▼[/color]"
		var ad: String = str(lig.takim(int(r.i)).get("kisa", lig.takim(int(r.i)).ad))
		var ben: bool = int(r.i) == lig.biz()
		var a := "[color=#f3d35a][b]" if ben else ""; var b := "[/b][/color]" if ben else ""
		t += "[cell]%s%d%s%s  [/cell][cell]%s%s%s  [/cell][cell]%d  [/cell][cell]%+d  [/cell][cell]%s%d%s[/cell]" % [a, k + 1, b, ok, a, ad, b, int(r.O), int(r.Av), a, int(r.P), b]
	return t + "[/table]"

# devre arası / mola oyuncu tablosu (BBCode, açık zeminde koyu yazı)
func _devre_bb() -> String:
	var R: Array = mola.devre_oyuncular()
	if R.is_empty(): return ""
	var t := "[table=6][cell][b]%s  [/b][/cell][cell][b]%s  [/b][/cell][cell][b]%s  [/b][/cell][cell][b]%s  [/b][/cell][cell][b]%s  [/b][/cell][cell][b]%s[/b][/cell]" % (["Pos", "No", "Player", "Fitness", "Morale", "Rating"] if Dil.en else ["Mvk", "No", "Oyuncu", "Kondisyon", "Moral", "Not"])
	for r in R:
		var kc := "#1f7a35" if int(r.kond) >= 75 else ("#8a5200" if int(r.kond) >= 60 else "#b02a1f")
		var nc := "#1f7a35" if float(r.not_) >= 7.0 else ("#1d2b2c" if float(r.not_) >= 6.0 else "#b02a1f")
		t += "[cell]%s  [/cell][cell]%d  [/cell][cell]%s%s  [/cell][cell][color=%s]%s[/color]  [/cell][cell]%s  [/cell][cell][color=%s][b]%.1f[/b][/color][/cell]" % [
			mvk(str(r.mevki)), int(r.no), r.ad, ("  [color=#b02a1f]+[/color]" if r.sakat else ""), kc, Mac.yuzde_m(int(r.kond)), r.moral, nc, float(r.not_)]
	return t + "[/table]"

# maç sonu oyuncu notları (CBM sonOyuncular'ın karşılığı): iki takımın oyunda forma giyen herkesi, gol, asist, kart,
# girdiği / çıktığı dakika, kondisyon ve not; maçın yıldızı ★
func son_oyuncular() -> String:
	if M == null or M.demo or not ("oy_ist" in M): return ""
	var R: Dictionary = M.rapor()
	var yid := "" if R.yildiz == null else str(R.yildiz.team) + ":" + str(R.yildiz.n)
	var cikis := {}
	for dg in M.degisiklikler: cikis[str(dg.team) + ":" + str(dg.out)] = int(dg.min)
	var kartk := {}
	for k in M.kartlar:
		var key := str(k[0]) + ":" + str(k[1])
		kartk[key] = str(kartk.get(key, "")) + str(k[2])
	var sahada := {}
	for p in M.P:
		if not M.atilan.has(p): sahada[str(p.team) + ":" + p.n] = p
	var sira := "GDOF"
	var t := ""
	var ev: int = _y(0)
	for ti in [ev, 1 - ev]:
		var L: Array = (R.oy as Array).filter(func(o): return int(o.team) == ti)
		var var_ := {}
		for o in L: var_[str(o.n)] = true
		for p in M.P:
			if p.team == ti and not var_.has(p.n): L.append({"n": p.n, "no": p.no, "team": ti, "rol": p.role, "g": 0, "a": 0, "gir": 0, "not_": 6.0})
		L.sort_custom(func(a, b):
			var sa: int = 1 if int(a.gir) > 0 else 0; var sb: int = 1 if int(b.gir) > 0 else 0
			if sa != sb: return sa < sb
			return sira.find(str(a.rol)) < sira.find(str(b.rol)))
		t += "\n[b][color=#f3d35a]%s · %s[/color][/b]\n" % [M.T[ti].t.ad, ("PLAYER RATINGS" if Dil.en else "OYUNCU NOTLARI")]
		var bas: Array = ["Pos", "No", "Player", "⚽", "A", "Card", "Min", "Fit.", "Rating"] if Dil.en else ["Mvk", "No", "Oyuncu", "⚽", "A", "Kart", "Dk", "Knd", "Not"]
		t += "[table=9]"
		for h in bas.size(): t += "[cell][b]%s%s[/b][/cell]" % [bas[h], "  " if h < 8 else ""]
		for o in L:
			var key := str(ti) + ":" + str(o.n)
			var kart := ""
			for c in str(kartk.get(key, "")): kart += "[color=#f3d35a]■[/color]" if c == "S" else "[color=#ff5a4a]■[/color]"
			var dk := ""
			if int(o.gir) > 0: dk += "[color=#5fd17a]▲%d'[/color]" % int(o.gir)
			if cikis.has(key): dk += ("  " if dk != "" else "") + "[color=#ff8a7a]▼%d'[/color]" % int(cikis[key])
			var p = sahada.get(key)
			var knd: String = Mac.yuzde_m(int(round(p.st * 100))) if p != null else "—"
			var nt: float = float(o.not_)
			var nc := "#5fd17a" if nt >= 7.0 else ("#ffffff" if nt >= 6.0 else "#ff8a7a")
			var yl := "  [color=#f3d35a]★[/color]" if key == yid else ""
			t += "[cell]%s  [/cell][cell]%d  [/cell][cell]%s  [/cell][cell]%s  [/cell][cell]%s  [/cell][cell]%s  [/cell][cell]%s  [/cell][cell]%s  [/cell][cell][color=%s][b]%.1f[/b][/color]%s[/cell]" % [
				mvk(str(o.rol)), int(o.no), str(o.n), str(int(o.g)) if int(o.g) > 0 else "", str(int(o.a)) if int(o.a) > 0 else "", kart, dk, knd, nc, nt, yl]
		t += "[/table]\n"
	return t

func _son_bb_kaydet() -> void:
	_son_bb = son_oyuncular(); _son_bb_rapor = son_rapor

func _sinema_guncelle(dt: float, tekrarda: bool) -> void:
	if _sinema_bant.is_empty(): return
	var hedef := 1.0 if (M != null and not M.demo and vr == null and not dis and (tekrarda or _seremoni_t >= 0.0 or _devre_t >= 0.0 or _son_t >= 0.0 or str(M.state) in ["goal", "donus", "var"])) else 0.0
	_sinema = move_toward(_sinema, hedef, dt * 1.6)
	var h := get_viewport().get_visible_rect().size.y * .085 * smoothstep(0.0, 1.0, _sinema)
	for i in 2:
		var b: ColorRect = _sinema_bant[i]
		b.visible = h > .5
		if i == 0: b.offset_top = 0; b.offset_bottom = h
		else: b.offset_top = -h; b.offset_bottom = 0

# ---------- maç önü seremonisi (Emre, 13 Ara 2026) ----------
# Takımlar orta sahada ana tribüne dönük dizilir; stat hoparlöründen giriş müziği çalar, tribün coşar, kamera önce
# stadı havadan dolaşır, sonra dizilen oyuncuların önünden geçer, en son yayın kamerasına yükselir; başlama düdüğüyle
# müzik kısılır. Bir dokunuş / tuş seremoniyi geçer.
const SEREMONI := 12.0
var _seremoni_t := -1.0
var _kore_t := 0.0          # koreografi: seremonide ve ilk başlama vuruşundan sonra birkaç saniye
var _mes_t := [0.0, 0.0]    # meşale süresi: [ev sahibi, misafir] (gol sevinci)

func _takim_kisa(i: int) -> String:
	if M == null or i < 0 or i >= M.T.size(): return ""
	var t = M.T[i].t
	if t == null: return ""
	if t is Dictionary: return str(t.get("kisa", ""))
	return str(t.kisa) if "kisa" in t else ""
var _seremoni_oldu := false
var _seremoni_olay: Array = []
var _seremoni_yer: Array = []
var _seremoni_hud: Array = [true, true]

func _seremoni_baslat() -> void:
	Futbolcu.seremoni = false
	if M == null or M.demo or vr != null or dis != null or _arg.has("seremonisiz"): return
	if _seremoni_t < 0.0: _seremoni_hud = [_tp.visible, bilgi.visible]   # seremoni sürerken yeni maç kurulursa gizli tabela "görünür hâli" sanılmasın
	_seremoni_t = 0.0; _seremoni_oldu = true; Futbolcu.seremoni = true
	_seremoni_olay = M.olaylar.duplicate(); M.olaylar.clear()      # başlama afişi ve düdük seremoniden sonra
	_seremoni_yer.clear()
	var sira := [0, 0]
	var dizi := [[], []]
	for p in M.P: dizi[p.team].append(p)
	for t in 2:
		# kaleci başta, sonra forma numarasına göre
		dizi[t].sort_custom(func(a, b): return (0 if a.role == "G" else 1) * 100 + int(a.no) < (0 if b.role == "G" else 1) * 100 + int(b.no))
	for p in M.P: _seremoni_yer.append(Vector2(p.x, p.y))
	for t in 2:
		var n: int = dizi[t].size()
		for i in n:
			var p = dizi[t][i]
			# ev sahibi kuzeyde (z<0), misafir güneyde; sıra orta çizgiye doğru, aralarında hakem boşluğu
			var z := -(1.6 + (n - 1 - i) * .95) if _y(t) == 0 else (1.6 + i * .95)
			p.x = PW / 2 + 9.0; p.y = PL / 2 + z; p.vx = 0; p.vy = 0; p.dx = 1.0; p.dy = 0.0; p.cd = 0; p.slide = 0; p.stun = 0
	for f: Futbolcu in oyuncular: f.yaw = PI / 2
	_tp.visible = false; bilgi.visible = false      # sinema: skor ve tuş bilgisi seremonide gizli (imza kalır)
	_stad("giris")
	ses.heyecan(1.0)
	ses.taraftar(0, "tezahurat", 1.5); ses.taraftar(1, "alkis", 3.0)
	afis.visible = false

func _seremoni_kare(dt: float) -> void:
	if menu_acik: return      # molada seremoni de durur
	_seremoni_t += dt
	if _seremoni_t >= SEREMONI: _seremoni_bitir()

func _seremoni_bitir() -> void:
	Futbolcu.seremoni = false
	if _seremoni_t < 0.0: return
	_seremoni_t = -1.0
	for i in mini(M.P.size(), _seremoni_yer.size()):
		var p = M.P[i]; p.x = _seremoni_yer[i].x; p.y = _seremoni_yer[i].y; p.dx = 0; p.dy = M.fwd_of(p.team)
	_onceki.clear()
	_tp.visible = _seremoni_hud[0]; bilgi.visible = _seremoni_hud[1]
	for o in _seremoni_olay: _olay(o)
	_seremoni_olay.clear()
	ses.heyecan(.3)
	kam.position = Vector3.ZERO; _kam_hedef = Vector3.ZERO      # yayın kamerası yeniden kurulur

func _seremoni_kamera() -> void:
	var t := _seremoni_t
	var dizi := W(PW / 2 + 9.0, PL / 2)          # dizilişin ortası
	var poz: Vector3; var bak: Vector3; var fov: float
	if t < 4.2:
		# havadan stadın etrafında yay: tribünler, ışıklar, kalabalık
		var a := lerpf(-2.3, -.9, smoothstep(0.0, 4.2, t))
		poz = Vector3(cos(a) * 78.0, lerpf(46.0, 30.0, smoothstep(0.0, 4.2, t)), sin(a) * 78.0)
		bak = Vector3(0, 0, 0); fov = 50.0
	elif t < 9.4:
		# alçak kamera dizilişin önünden geçer: ev sahibi → misafir
		var k := smoothstep(4.2, 9.4, t)
		var z := lerpf(-13.0, 13.0, k)
		poz = dizi + Vector3(5.2, 1.55, z - 1.5); bak = dizi + Vector3(0, 1.45, z + 1.2); fov = 38.0
	else:
		# yayın kamerasına yükselir
		var k := smoothstep(9.4, SEREMONI, t)
		poz = (dizi + Vector3(5.2, 1.55, 11.5)).lerp(Vector3(49, 19, 0), k)
		bak = (dizi + Vector3(0, 1.45, 14.0)).lerp(Vector3(0, 0, 0), k); fov = lerpf(38.0, 27.0, k)
	var eb := get_viewport().get_visible_rect().size.aspect()
	if eb < 1.0: fov = minf(fov / sqrt(maxf(eb, .35)) * .95, 72.0)      # dik ekranda kadraj daralmasın
	kam.position = poz; kam.fov = fov; kam.look_at(bak)

# ---------- devre arası sineması (Emre, 14 Ara 2026) ----------
# İlk yarı biter: oyuncular ana tribünün altındaki tünele, soyunma odasına yürür; stat hoparlöründen müzik çalar,
# kamera stadı havadan dolaşır. Bu arada dokununca yedek kulübesi (değişiklik, takım konuşması) açılır; kapanınca
# ya da süre dolunca kaleler değişir, oyuncular tünelden tek sıra halinde çıkıp ikinci yarı dizilişine koşar, düdük çalar.
const DEVRE_CIK := 7.0      # tünele yürüyüş
const DEVRE_ARA := 13.0     # havadan stat + yedek kulübesi çağrısı
const DEVRE_SON := 21.0     # tünelden dönüş bitti, ikinci yarı düdüğü
var _pozdene_oy = null
var _devre_t := -1.0
var _devre_menu := false
var _devre_hedef: Array = []
var _devre_bas: Array = []
var _devre_olay: Array = []
var _devre_gizli: Array = []
var _devre_hud := true
var _devre_muzik := false
var _devre_donuldu := false   # ikinci yarı dizilişi kuruldu mu (kulübe kapanınca atlanmasın; Emre, 18 Ara 2026)

func _tunel() -> Vector2: return Vector2(PW + 2.5, PL / 2)      # ana tribünün altı, orta çizgi hizası (yayın kamerası tarafı)

func _devre_baslat() -> void:
	if M == null or M.demo or vr != null or dis != null or _arg.has("devresiz") or _devre_t >= 0.0: return
	_devre_t = 0.0; _devre_menu = false; _devre_muzik = false; _devre_donuldu = false
	_devre_hedef.clear(); _devre_bas.clear(); _devre_olay.clear(); _devre_gizli.clear()
	_devre_hud = bilgi.visible; bilgi.visible = false
	Futbolcu.seremoni = true      # kaleciler hazır duruşa geçmez
	ses.heyecan(.25)
	ses.taraftar(0, "alkis", 1.2); ses.taraftar(1, "alkis", 1.6)

func _devre_kare(dt: float) -> void:
	if menu_acik:
		_devre_menu = true; return       # yedek kulübesi açıkken sinema durur
	if _devre_menu and _devre_t < DEVRE_ARA:
		# kulübe kapandı: oyuncular sahaya dönsün. Eskiden _devre_t doğrudan DEVRE_ARA yapılıyordu; aşağıdaki "t0 < DEVRE_ARA"
		# sınaması hiç tutmadığı için dönüş kurulmuyor, oyuncular tünelde görünmez kalıyor, sahada yalnız gölgeleri
		# görünüyordu (Emre, 18 Ara 2026, takım konuşmasından sonra). Dönüş artık burada kurulur.
		_devre_menu = false; _devre_t = DEVRE_ARA
		_devre_donus_kur()
		return
	var t0 := _devre_t
	_devre_t += dt
	var t := _devre_t
	if not _devre_muzik and t > 1.2:
		_devre_muzik = true; _stad("devre", 1.5)      # spikerin devre cümlesinden sonra stat hoparlörü
	if t0 < DEVRE_CIK + .3 and t >= DEVRE_CIK + .3:
		afis_goster("DEVRE ARASI", "Yedek kulübesi ve takım konuşması için dokun", 5.0)
	if t < DEVRE_ARA:
		_devre_yuru_tunele(dt)
	else:
		if not _devre_donuldu: _devre_donus_kur()
		_devre_yuru_sahaya(dt, t - DEVRE_ARA)
		if t0 < DEVRE_SON - 2.0 and t >= DEVRE_SON - 2.0 and stad_muzik: stad_muzik.sondur(1.8)
	if t >= DEVRE_SON: _devre_bitir()

# soyunma odasına: yakındakiler yürür, uzaktakiler hafif koşar; tünel ağzına varan görünmez olur
func _devre_yuru_tunele(dt: float) -> void:
	var tn := _tunel()
	for p in M.P:
		var d := Vector2(tn.x - p.x, tn.y - p.y)
		var u := d.length()
		if u < .6:
			if not _devre_gizli.has(p):
				_devre_gizli.append(p)
				for f: Futbolcu in oyuncular:
					if f.get_meta("oy") == p: f.visible = false
			p.vx = 0; p.vy = 0
			continue
		var kalan := maxf(DEVRE_CIK - _devre_t, .8)
		var v := clampf(u / kalan, 1.5, 7.5)
		var s := minf(u, v * dt)
		p.x += d.x / u * s; p.y += d.y / u * s; p.anim += s
		p.dx = d.x / u; p.dy = d.y / u; p.vx = d.x / u * v; p.vy = d.y / u * v
		p.slide = 0; p.stun = 0; p.cd = 0

# kaleler değişir, ikinci yarı dizilişi kurulur; herkes tünel ağzından sırayla çıkar
func _devre_donus_kur() -> void:
	if _devre_donuldu: return
	_devre_donuldu = true
	M.devre_bitir()
	_devre_olay = M.olaylar.duplicate(); M.olaylar.clear()       # "2. YARI" afişi ve düdük dönüşten sonra
	var tn := _tunel()
	var sira: Array = M.P.duplicate()
	sira.sort_custom(func(a, b): return (int(a.team) * 100 + (0 if a.role == "G" else 1) * 50 + int(a.no)) < (int(b.team) * 100 + (0 if b.role == "G" else 1) * 50 + int(b.no)))
	_devre_hedef.clear(); _devre_bas.clear()
	for p in M.P:
		_devre_hedef.append(Vector2(p.x, p.y))
		_devre_bas.append(.3 + sira.find(p) * .22 + (.6 if int(p.team) == 1 else 0.0))   # iki takım iki kafile
		p.x = tn.x + .4; p.y = tn.y + (.6 if int(p.team) == 0 else -.6); p.vx = 0; p.vy = 0
	for f: Futbolcu in oyuncular:
		if _devre_gizli.has(f.get_meta("oy")): f.visible = true
	_devre_gizli.clear()
	_onceki.clear()
	afis.visible = false; _afis_t = 0.0
	ses.heyecan(.7); ses.taraftar(0, "tezahurat", 2.0); ses.taraftar(1, "tezahurat", 2.4)

func _devre_yuru_sahaya(dt: float, gecen: float) -> void:
	var sure := DEVRE_SON - DEVRE_ARA
	for i in M.P.size():
		var p = M.P[i]
		if i >= _devre_hedef.size(): continue
		var h: Vector2 = _devre_hedef[i]
		var d := Vector2(h.x - p.x, h.y - p.y)
		var u := d.length()
		if gecen < _devre_bas[i] or u < .05:
			if u < .05: p.x = h.x; p.y = h.y; p.dx = 0; p.dy = M.fwd_of(p.team)
			p.vx = 0; p.vy = 0
			continue
		var kalan := maxf(sure - 1.2 - gecen, .5)
		var v := clampf(u / kalan, 2.0, 7.0)
		var s := minf(u, v * dt)
		p.x += d.x / u * s; p.y += d.y / u * s; p.anim += s
		p.dx = d.x / u; p.dy = d.y / u; p.vx = d.x / u * v; p.vy = d.y / u * v

func _devre_bitir() -> void:
	if _devre_t < 0.0: return
	_devre_donus_kur()   # kurulmadıysa (kendini korur)
	for f: Futbolcu in oyuncular:   # tünelde kimse görünmez kalmasın (oyundan atılan M.P'de yok, gizli kalır)
		if M.P.has(f.get_meta("oy")): f.visible = true
	_devre_t = -1.0
	for i in mini(M.P.size(), _devre_hedef.size()):
		var p = M.P[i]; p.x = _devre_hedef[i].x; p.y = _devre_hedef[i].y; p.vx = 0; p.vy = 0; p.dx = 0; p.dy = M.fwd_of(p.team)
	_devre_hedef.clear()
	_onceki.clear()
	bilgi.visible = _devre_hud
	Futbolcu.seremoni = false
	for o in _devre_olay: _olay(o)
	_devre_olay.clear()
	ses.heyecan(.3)
	kam.position = Vector3.ZERO; _kam_hedef = Vector3.ZERO      # yayın kamerası yeniden kurulur

func _devre_kamera() -> void:
	var t := _devre_t
	var tn := W(_tunel().x, _tunel().y)
	var poz: Vector3; var bak: Vector3; var fov: float
	if t < DEVRE_CIK:
		# tünelin yanından sahaya bakan alçak kamera: oyuncular kameraya doğru yürür
		var k := smoothstep(0.0, DEVRE_CIK, t)
		poz = tn + Vector3(-4.5, lerpf(6.5, 2.6, k), lerpf(-15.0, -8.0, k))      # saha içinde, tünelin yanında (tribünün içinde değil)
		bak = Vector3(0, 1.0, 0).lerp(tn + Vector3(-1.0, 1.2, 0), k * .35); fov = 44.0
	elif t < DEVRE_ARA:
		# havadan stat: boş saha, tribünler, ışıklar
		var a := lerpf(.85, 2.1, smoothstep(DEVRE_CIK, DEVRE_ARA, t))      # ana tribünün arkasından değil, köşeden
		poz = Vector3(cos(a) * 80.0, lerpf(34.0, 44.0, smoothstep(DEVRE_CIK, DEVRE_ARA, t)), sin(a) * 80.0)
		bak = Vector3.ZERO; fov = 50.0
	else:
		# tünel ağzından sahaya: oyuncular çıkar, kamera yayın açısına yükselir
		var k := smoothstep(DEVRE_SON - 3.2, DEVRE_SON, t)
		var tp := tn + Vector3(3.0, 1.7, 3.5); var tb := tn + Vector3(-14.0, 1.2, -2.0)
		poz = tp.lerp(Vector3(49, 19, 0), k); bak = tb.lerp(Vector3.ZERO, k); fov = lerpf(40.0, 27.0, k)
	var eb := get_viewport().get_visible_rect().size.aspect()
	if eb < 1.0: fov = minf(fov / sqrt(maxf(eb, .35)) * .95, 72.0)      # dik ekranda kadraj daralmasın
	kam.position = poz; kam.fov = fov; kam.look_at(bak)

# ---------- maç sonu sineması (Emre, 14 Ara 2026) ----------
# Son düdük: herkes durur. Kazananlar orta yuvarlakta toplanıp sevinir, kaybedenler başları önde tünele yürür
# (berabere biterse iki takım da tünele yürür). Stat hoparlöründen bitiş müziği çalar; kamera kazananların etrafında
# döner, sonra stadı havadan gösterir. Bir dokunuş sinemayı geçer; ardından her zamanki gibi lig ekranına / menüye dönülür.
const SON_SURE := 15.0
var _son_t := -1.0
var _son_kazanan := -1
var _son_hedef: Array = []
var _son_gizli: Array = []

func _son_baslat() -> void:
	if M == null or M.demo or vr != null or dis != null or _arg.has("sonsuz") or _son_t >= 0.0: return
	_son_t = 0.0; _son_gizli.clear(); _son_hedef.clear()
	_son_kazanan = 0 if M.T[0].score > M.T[1].score else (1 if M.T[1].score > M.T[0].score else -1)
	Futbolcu.seremoni = true      # kaleciler hazır duruşa geçmez
	bilgi.visible = false
	var tn := _tunel()
	var k := 0
	for p in M.P:
		if int(p.team) == _son_kazanan:
			# orta yuvarlakta, kameraya bakan bir küme
			var a := k * 2.39996; var r := 1.2 + sqrt(float(k)) * 1.05
			_son_hedef.append(Vector2(PW / 2 + 2.0 + cos(a) * r, PL / 2 + sin(a) * r)); k += 1
		else:
			_son_hedef.append(tn)
		p.vx = 0; p.vy = 0
	ses.heyecan(1.0 if _son_kazanan >= 0 else .5)
	if _son_kazanan >= 0: ses.taraftar(_y(_son_kazanan), "tezahurat", 2.0)

func _son_kare(dt: float) -> void:
	if menu_acik: return
	_son_t += dt
	if _son_t < 1.8: return           # düdük: herkes olduğu yerde
	var tn := _tunel()
	for i in mini(M.P.size(), _son_hedef.size()):
		var p = M.P[i]
		var h: Vector2 = _son_hedef[i]
		var d := Vector2(h.x - p.x, h.y - p.y)
		var u := d.length()
		var tunele: bool = h == tn
		if u < (.6 if tunele else .08):
			p.vx = 0; p.vy = 0
			if tunele and not _son_gizli.has(p):
				_son_gizli.append(p)
				for f: Futbolcu in oyuncular:
					if f.get_meta("oy") == p: f.visible = false
			elif not tunele:
				p.dx = 1.0; p.dy = 0.0      # yayın kamerasına dönük
			continue
		var v := clampf(u / maxf(9.0 - _son_t, 1.0), 1.4, 6.0) if tunele else clampf(u / maxf(6.5 - _son_t, .8), 1.8, 7.5)
		var s := minf(u, v * dt)
		p.x += d.x / u * s; p.y += d.y / u * s; p.anim += s
		p.dx = d.x / u; p.dy = d.y / u; p.vx = d.x / u * v; p.vy = d.y / u * v
		p.slide = 0; p.stun = 0
	if _son_t >= SON_SURE: _son_bitir()

func _son_bitir() -> void:
	if _son_t < 0.0: return
	_son_t = -1.0
	Futbolcu.seremoni = false
	for f: Futbolcu in oyuncular:
		if _son_gizli.has(f.get_meta("oy")): f.visible = true
	_son_gizli.clear()
	_lig_bitis = maxf(_lig_bitis, 4.5)      # sinema bitti: lig ekranına / menüye hemen geçilir

func _son_kamera() -> void:
	var t := _son_t
	var merkez := W(PW / 2 + 2.0, PL / 2)
	var poz: Vector3; var bak: Vector3; var fov: float
	if t < 9.0:
		# kazananların (berabere: orta sahanın) etrafında alçak, yavaş bir tur
		var a := lerpf(-.35, .55, smoothstep(0.0, 9.0, t))
		var r := lerpf(16.0, 8.5, smoothstep(0.0, 6.0, t))
		poz = merkez + Vector3(cos(a) * r, lerpf(4.0, 2.1, smoothstep(0.0, 6.0, t)), sin(a) * r)
		bak = merkez + Vector3(0, 1.3, 0); fov = 40.0
	else:
		# stat havadan; yükselen, uzaklaşan son kare
		var k := smoothstep(9.0, SON_SURE, t)
		var a := lerpf(.85, 1.45, k)
		poz = Vector3(cos(a) * lerpf(40.0, 86.0, k), lerpf(12.0, 48.0, k), sin(a) * lerpf(40.0, 86.0, k))
		bak = merkez.lerp(Vector3.ZERO, k); fov = 48.0
	var eb := get_viewport().get_visible_rect().size.aspect()
	if eb < 1.0: fov = minf(fov / sqrt(maxf(eb, .35)) * .95, 72.0)
	kam.position = poz; kam.fov = fov; kam.look_at(bak)

func _stad(ad: String, gecikme := 0.0) -> void:
	if stad_muzik: stad_muzik.acik = muzik_acik; stad_muzik.cal(ad, gecikme)

func _mac_bitti_mi() -> bool:
	return M != null and str(M.state) == "over"

# maç spikeri (Emre'nin sesi): motorun olaylarını spikerin cümlelerine çevirir
func _spiker_olay(o: Array) -> void:
	match o[0]:
		"banner":
			match str(o[1]):
				"BAŞLAMA VURUŞU": pass
				"GOOOL!": spiker.soyle("gol"); _stad("gol", 1.2)
				"FAUL": spiker.soyle("faul")
				"PENALTI": spiker.soyle("penalti")
				"DEVRE ARASI": spiker.soyle("devre")
				"2. YARI": spiker.soyle("ikinci")
				"MAÇ SONU": spiker.soyle("bitis"); _stad("bitis", .8)
				"VAR":   # gol incelemesi: stat müziği kısılır; karar geçerliyse geri gelir (iptal "gol_iptal" olayında susar)
					if stad_muzik and str(o[2]) == "GOL GEÇERLİ": stad_muzik.acik = muzik_acik; stad_muzik.var_gecerli()
					elif stad_muzik and str(o[2]).ends_with("…"): stad_muzik.var_inceleme()   # inceleme sürüyor
			if str(o[2]).begins_with("BAŞLAMA VURUŞU"):
				spiker.soyle("acilis")
				if _seremoni_oldu: stad_muzik.sondur(1.6)   # takımlar sahada dizildi, müzik çaldı: düdükle kısılır
				else: _stad("giris")
		"flash":
			match str(o[1]):
				"TAÇ": spiker.soyle("tac")
				"KORNER": spiker.soyle("korner")
				"AUT": spiker.soyle("aut")
		"ooo": spiker.soyle("kurtaris")
		"donus":
			if stad_muzik and int(o[2]) > 0:
				stad_muzik.acik = muzik_acik; stad_muzik.anons(int(o[2]), Dil.en, 1.4)
		"sut": spiker.soyle("uzak")

# tekrar oynarken herhangi bir tuş / dokunuş tekrarı geçer
# Parmakla kaydırma: menü, düzenleme, yardım ve rapor panelleri ekrandan uzunsa parmak sürüklenince kayar
# (Godot'nun kaydırma kutusu düğmelerin üstünden sürüklemeyi her telefonda almıyor). 14 pikselden fazla sürüklenirse
# dokunulan düğme basılmış sayılmaz.
var _kaydiricilar: Array = []
var _surukle := {}
func _kaydirici_bul(pos: Vector2) -> ScrollContainer:
	# lig ekranı her yenilemede kaydırma kutusunu yeniden kurar; kayıtlı listeye girmez, burada aranır (16 Ara 2026:
	# yeni lig menüsünde parmakla yukarı/aşağı kaymıyordu)
	var adaylar: Array = _kaydiricilar.duplicate()
	if lig_ekran and lig_ekran.is_visible_in_tree():
		adaylar.append_array(lig_ekran.find_children("*", "ScrollContainer", true, false))
	var en: ScrollContainer = null
	for sc: ScrollContainer in adaylar:
		if is_instance_valid(sc) and not sc.is_queued_for_deletion() and sc.is_visible_in_tree() and sc.get_global_rect().has_point(pos) and sc.get_v_scroll_bar().max_value > sc.size.y + 2:
			if en == null or sc.get_global_rect().get_area() < en.get_global_rect().get_area(): en = sc   # en içteki
	return en

func _kaydirma_girdi(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		if e.pressed:
			var sc := _kaydirici_bul(e.position)
			_surukle = {"i": e.index, "y0": e.position.y, "aktif": false, "sc": sc} if sc else {}
			return false
		var vardi: bool = _surukle.get("aktif", false)
		_surukle = {}
		return vardi
	if e is InputEventScreenDrag and not _surukle.is_empty() and e.index == _surukle.i:
		var sc: ScrollContainer = _surukle.sc
		if not _surukle.aktif and absf(e.position.y - _surukle.y0) > 14:
			_surukle.aktif = true
			# basılı düğmeyi bırak (ekran dışında bırakma: düğme "basıldı" saymaz)
			var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = false; b.position = Vector2(-9999, -9999); b.global_position = b.position
			Input.parse_input_event(b)
		if _surukle.aktif:
			if is_instance_valid(sc): sc.scroll_vertical -= int(round(e.relative.y))
			if sc == _canli_sc: _canli_el = Time.get_ticks_msec()
			return true
		return false
	if _surukle.get("aktif", false) and (e is InputEventMouseMotion or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and e.position.x > -9000)):
		return true
	return false

# ---------- Verilerimi sil sorusu (kurallar Mola'da) ----------
var _sil_perde: SilSorusu = null
var _sil_odak: Control = null   # soru kapanınca odak döner
func sil_ekrani() -> void:   # Mola.sil_* durumu değişince
	if vr: return
	if mola.sil_acik:
		if _sil_perde == null:
			_surukle = {}; _sil_odak = get_viewport().gui_get_focus_owner()
			_sil_perde = SilSorusu.new(mola); ui.add_child(_sil_perde)
		else: _sil_perde.kur.call_deferred()   # basılan düğmenin sinyali bitsin
	elif _sil_perde:
		_sil_perde.visible = false; _sil_perde.queue_free(); _sil_perde = null
		if is_instance_valid(_sil_odak) and _sil_odak.is_visible_in_tree(): _sil_odak.grab_focus()
		_sil_odak = null
func _sil_girdi(e: InputEvent) -> void:
	var basis: bool = e.is_pressed() and not e.is_echo()
	if basis and ((e is InputEventKey and (e.physical_keycode == KEY_ESCAPE or e.keycode == KEY_ESCAPE)) or (e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START])):
		mola.sil_kapat(); get_viewport().set_input_as_handled(); return
	# beklerken her dokunuş / onay basışı beklemeyi yeniden başlatır (hızlı dokunuş dizisi süreyi dolduramaz)
	if basis and not mola.sil_hazir() and (e is InputEventMouseButton or e is InputEventScreenTouch or e.is_action("ui_accept")): mola.sil_basildi()
# Mola._veri_sil çağırır: süren maç biter (sonucu işlenmez), ayarlar varsayılana döner; silinen kayıt geri yazılmaz
func veri_silindi() -> void:
	lig_maci = false; kupa_maci = false; yol_maci = false; _rapor_lig = false; _lig_bitis = 0.0
	son_rapor = ""; _son_bb = ""; _son_bb_rapor = ""
	muzik_acik = true; ses.acik = true; spiker.acik = true; canli_acik = true
	if stad_muzik: stad_muzik.acik = true
	ses_ayar_web()
	grafik_sec = "oto"; grafik_web(); grafik_uygula(false)
	olcek_sec = "oto"; olcek_uygula(false)
	izle_ayarla(0)
	if M != null and not M.demo:
		_gosterim_kur(); menu_goster(true)
	elif ayar_acik: ayar_goster(true)   # açılış değerleri de yenilenir: "Kaydetmeden çık" eski ayarları geri yazmaz

# Oyun kolu ve klavye okları: açık panelde odak yoksa ilk yön / A tuşu odağı ilk düğmeye koyar; gerisi Godot'nun kendi odak gezintisi
var _kol_son := false
func _kol_onay_kur() -> void:   # Godot'nun hazır ui_accept'inde kolun A tuşu yok
	for e in InputMap.action_get_events("ui_accept"):
		if e is InputEventJoypadButton: return
	var a := InputEventJoypadButton.new(); a.device = -1; a.button_index = JOY_BUTTON_A
	InputMap.action_add_event("ui_accept", a)
func _kol_odak(e: InputEvent) -> bool:
	if vr or not menu_acik or lig_acik or _dil_perde or (_cikis_kutu and _cikis_kutu.visible): return false
	if not ((e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]) or (e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and absf(e.axis_value) > .6)
		or (e is InputEventKey and e.pressed and e.physical_keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] and not mola_panel.visible)): return false   # molada klavyenin kendi satır gezintisi var
	if get_viewport().gui_get_focus_owner() != null: return false
	for p: Control in [yardim_panel, ayar_panel, mola_panel, duzen_ekran, menu]:
		if p == null or not p.is_visible_in_tree(): continue
		for b: BaseButton in p.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.focus_mode == Control.FOCUS_ALL: b.grab_focus(); return true
	return false
func _kol_kaydir(v: bool) -> void:   # kolla gezerken odak ekran dışındaki düğmeye de gider ve panel kayar; dokunuşta kapalı (parmağın altından kaymasın)
	if v == _kol_son: return
	_kol_son = v
	for sc: ScrollContainer in _kaydiricilar: sc.follow_focus = v

func _input(e: InputEvent) -> void:
	if _sil_perde: _sil_girdi(e); return
	if e is InputEventJoypadButton or (e is InputEventKey and e.pressed) or (e is InputEventJoypadMotion and absf(e.axis_value) > .6): _kol_kaydir(true)
	elif e is InputEventMouseButton or e is InputEventScreenTouch: _kol_kaydir(false); lig_ekran.dokunuldu()
	if e is InputEventJoypadMotion and e.axis == JOY_AXIS_RIGHT_Y: _kaydir_hiz = e.axis_value if absf(e.axis_value) > .25 else 0.0
	if _kol_odak(e): get_viewport().set_input_as_handled(); return
	if _kaydirma_girdi(e): get_viewport().set_input_as_handled(); return
	if _seremoni_t >= 0.0 and _seremoni_t > 1.0 and not menu_acik and (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventJoypadButton) and e.pressed:
		_seremoni_bitir(); get_viewport().set_input_as_handled(); return
	if _devre_t > 1.0 and not menu_acik and (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventJoypadButton) and e.pressed:
		# devre arası: ilk dokunuş yedek kulübesini açar; oyuncular sahaya dönerken dokunuş sinemayı geçer
		if _devre_t < DEVRE_ARA: menu_goster(true)
		else: _devre_bitir()
		get_viewport().set_input_as_handled(); return
	if _son_t > 1.5 and not menu_acik and (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventJoypadButton) and e.pressed:
		_son_bitir(); get_viewport().set_input_as_handled(); return
	if not tekrar.aktif: return
	if (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventJoypadButton) and e.pressed:
		tekrar.bitir(); if _tekrar_kutu: _tekrar_kutu.visible = false
		get_viewport().set_input_as_handled()

func _girdi() -> void:
	if dok: dok.visible = dokunmatik and M != null and not M.demo and not menu_acik and vr == null and not tekrar.aktif and _devre_t < 0.0 and _son_t < 0.0
	if M == null or M.demo or menu_acik: return
	if vr: vr.girdi(M); return
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	if Input.is_physical_key_pressed(KEY_W): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S): v.y += 1
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > .2: v = joy
	if dok and dok.vec != Vector2.ZERO: v = dok.vec
	if dok and dok.pas: M.tus_bas("pas"); dok.pas = false
	if dok and dok.sut: M.tus_bas("sut"); dok.sut = false
	if dok and dok.pas_birak: M.tus_birak("pas"); dok.pas_birak = false
	if dok and dok.sut_birak: M.tus_birak("sut"); dok.sut_birak = false
	if dok: dok.guc_ayarla(M.dolum_orani("pas"), M.dolum_orani("sut"))
	if v.length() > 1: v = v.normalized()
	# ekran yönünü sahaya çevir: kameranın sağı ve ileri yönü (yere izdüşüm)
	var sag := kam.global_basis.x; sag.y = 0; sag = sag.normalized()
	var ileri := _ekran_ileri()
	var w := sag * v.x - ileri * v.y
	M.giris.x = w.x; M.giris.y = w.z

# ekranın "yukarı"sının sahadaki karşılığı; 2B tepeden (ortografik) kamerada -Z aşağı baktığı için ekranın yukarısı kullanılır
func _ekran_ileri() -> Vector3:
	var ileri := -kam.global_basis.z; ileri.y = 0
	if kam.projection == Camera3D.PROJECTION_ORTHOGONAL or ileri.length() < .01: ileri = kam.global_basis.y; ileri.y = 0
	return ileri.normalized()

# ---------- lig ekranı ve panellerde kol / klavye ----------
var _kaydir_hiz := 0.0      # sağ çubuk
var _tut := ""              # basılı tutulan yön (tekrar eder)
var _tut_t := 0.0
func _acik_kaydirici() -> ScrollContainer:
	if lig_ekran.visible: return lig_ekran._sc
	for p: Control in [yardim_panel, ayar_panel, mola_panel, duzen_ekran, menu]:
		if p and p.is_visible_in_tree(): return p.get_parent().get_parent() as ScrollContainer
	return null
func _tus_kaydir(kesir: float) -> void:   # görünen yüksekliğin katı kadar
	var sc := _acik_kaydirici()
	if sc: sc.scroll_vertical += int(sc.size.y * kesir)
func _kol_kare(dt: float) -> void:
	if not menu_acik or _sil_perde: _tut = ""; return
	if _kaydir_hiz != 0.0: _tus_kaydir(_kaydir_hiz * dt * 1.6)
	if _tut == "": return
	if not lig_ekran.visible: _tut = ""; return
	_tut_t -= dt
	if _tut_t <= 0.0: _tut_t = .11; _lig_komut(_tut, true)
func _lig_komut(k: String, kolla: bool) -> void:
	if lig.onay_birak(): lig_ekran.yenile()   # fareyle / dokunuşla başlanan onay kol ve tuşla sürmez
	if lig_ekran.klavye_kullan(kolla) and k in ["yukari", "asagi", "sol", "sag", "sec"]: return   # ilk tuş odağı gösterir
	match k:
		"yukari": lig_ekran.adim(-1)
		"asagi": lig_ekran.adim(1)
		"sol", "sag":
			var y := -1 if k == "sol" else 1
			if lig_ekran.deger_mi(): lig_kay(lig_ekran.satir, y)
			else: lig_ekran.adim(y)
		"sekme-": lig_ekran.sekme_kay(-1)
		"sekme+": lig_ekran.sekme_kay(1)
		"sec":
			if not lig_ekran.odak_gecerli(): lig_ekran._odak_ilk(); return
			if lig_ekran.ozel_bas(): return
			var ad: String = lig_ekran.odak_adi(); var so := _lig_soru(ad)
			if so.is_empty(): lig_bas(lig_ekran.satir); return
			mola.soru_sor(so[0], so[1], func():
				var i := lig.satirlar().find(ad)
				if i >= 0: lig.onayli_bas(i); lig_ekran.yenile())
		"geri": geri_tusu()
func _lig_kol(e: InputEvent) -> void:
	if e is InputEventJoypadMotion:
		if not e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]: return
		var dik: bool = e.axis == JOY_AXIS_LEFT_Y
		var y := "" if absf(e.axis_value) < .6 else (("asagi" if dik else "sag") if e.axis_value > 0 else ("yukari" if dik else "sol"))
		if y == "":
			if absf(e.axis_value) < .4 and _tut in (["asagi", "yukari"] if dik else ["sag", "sol"]): _tut = ""
		elif y != _tut: _tut = y; _tut_t = .42; _lig_komut(y, true)
		return
	var K := {JOY_BUTTON_DPAD_UP: "yukari", JOY_BUTTON_DPAD_DOWN: "asagi", JOY_BUTTON_DPAD_LEFT: "sol", JOY_BUTTON_DPAD_RIGHT: "sag"}
	if K.has(e.button_index):
		if e.pressed: _tut = K[e.button_index]; _tut_t = .42; _lig_komut(_tut, true)
		else: _tut = ""
	elif e.pressed:
		match e.button_index:
			JOY_BUTTON_A: _lig_komut("sec", true)
			JOY_BUTTON_B: _lig_komut("geri", true)
			JOY_BUTTON_LEFT_SHOULDER: _lig_komut("sekme-", true)
			JOY_BUTTON_RIGHT_SHOULDER: _lig_komut("sekme+", true)
# geri dönüşü olmayan lig satırları: klavye / kolda görünür soru [metin, onay]; dokunuşta eskisi gibi ikinci dokunuş
func _lig_soru(ad: String) -> Array:
	var h := func(tr: String, en: String) -> String: return en if Dil.en else tr
	var birak: String = h.call("Evet, bırak", "Yes, quit"); var gelmez: String = h.call("Silinen geri gelmez.", "This cannot be undone.")
	if ad.begins_with("Kariyeri sil "):
		var n := int(ad.trim_prefix("Kariyeri sil "))
		return [[h.call("%d. kariyer silinsin mi?", "Delete career %d?") % n, str(lig.yuva_ozet(n).get("kulup", "")) + "  ·  " + lig.yuva_metni(n), h.call("Öbür kariyerlerin kalır. ", "Your other careers stay. ") + gelmez], h.call("Evet, sil", "Yes, delete")]
	match ad:
		"Ligi bırak": return [[h.call("Lig bırakılsın mı?", "Quit the league?"), h.call("Bu kariyer silinir: lig, kupa ve milli görev. Öbür kayıt yuvaların kalır.", "This career is deleted: league, cup and national team job. Your other save slots stay."), gelmez], birak]
		"İstifa et": return [[h.call("İstifa edilsin mi?", "Resign?"), h.call("Kulüpten ayrılırsın; başka kulüplerden iş teklifi gelir.", "You leave the club; other clubs will make job offers.")], h.call("Evet, istifa et", "Yes, resign")]
		"Kupayı bırak": return [[h.call("Kupa bırakılsın mı?", "Quit the cup?"), h.call("Bu kupadaki ilerlemen silinir. ", "Your progress in this cup is deleted. ") + gelmez], birak]
		"Görevi bırak": return [[h.call("Milli görev bırakılsın mı?", "Leave the national team?"), h.call("Milli takımdaki görevin biter. ", "Your national team job ends. ") + gelmez], birak]
		"Yolu bırak": return [[h.call("Yol bırakılsın mı?", "Quit the road?"), h.call("1923 Yolu'ndaki ilerlemen silinir. ", "Your 1923 Road progress is deleted. ") + gelmez], birak]
	return []
func maci_birak_iste() -> void:   # moladan: klavye / kolda önce sorar
	if not _kol_son or vr: maci_birak(); return
	mola.soru_sor(["Quit the match?" if Dil.en else "Maç bırakılsın mı?", "The score of this match is not saved." if Dil.en else "Bu maçın skoru kaydedilmez."], "Yes, quit" if Dil.en else "Evet, bırak", maci_birak)

func _unhandled_input(e: InputEvent) -> void:
	if _sil_perde: return   # soru açıkken arkadaki ekranın kısayolları çalışmaz
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B and menu_acik and vr == null:   # kolda B: açık pencereyi kapat
		if yardim_acik or ayar_acik or lig_acik or duzen_ekran.visible or mola_mi(): geri_tusu(); return   # ana menü kök ekrandır
	if e is InputEventKey and e.pressed and e.physical_keycode in [KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END] and menu_acik:
		_tus_kaydir({KEY_PAGEUP: -.85, KEY_PAGEDOWN: .85, KEY_HOME: -1000.0, KEY_END: 1000.0}[e.physical_keycode]); return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE and (yardim_acik or duzen_ekran.visible):
		geri_tusu(); return
	if (e is InputEventJoypadButton or e is InputEventJoypadMotion) and lig_ekran.visible: _lig_kol(e); return
	if e is InputEventKey and e.pressed and lig_ekran.visible:
		match e.physical_keycode:
			KEY_UP, KEY_W: _lig_komut("yukari", false)
			KEY_DOWN, KEY_S: _lig_komut("asagi", false)
			KEY_Q: _lig_komut("sekme-", false)     # sekmeler (CBM gibi)
			KEY_E: _lig_komut("sekme+", false)
			KEY_LEFT, KEY_A: _lig_komut("sol", false)
			KEY_RIGHT, KEY_D: _lig_komut("sag", false)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not e.echo: _lig_komut("sec", false)   # basılı tutmak art arda hafta oynatmasın
			KEY_ESCAPE, KEY_M:
				if not e.echo: _lig_komut("geri", false)   # bölümdeyse önce menüye
		return
	if e is InputEventKey and e.pressed and ayar_acik and e.physical_keycode in [KEY_ESCAPE, KEY_M]:
		if not e.echo: geri_tusu()   # Ayarlar ekranı: Esc kapatır (değişiklik varsa önce sorar)
		return
	if e is InputEventKey and e.pressed and mola_panel.visible:
		match e.physical_keycode:
			KEY_UP, KEY_W: var sr := _mola_sira(); mola_satir = sr[posmod(sr.find(mola_satir) - 1, sr.size())]; return
			KEY_DOWN, KEY_S: var sr := _mola_sira(); mola_satir = sr[posmod(sr.find(mola_satir) + 1, sr.size())]; return
			KEY_LEFT, KEY_A: mola.kay(mola_satir, -1); return
			KEY_RIGHT, KEY_D: mola.kay(mola_satir, 1); return
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: mola.bas(mola_satir); return
	# bırakınca: basılı tutulan PAS / ŞUT çıkar
	if M and e is InputEventKey and not e.pressed:
		match e.physical_keycode:
			KEY_X, KEY_K: M.tus_birak("pas")
			KEY_Z, KEY_SPACE, KEY_L: M.tus_birak("sut")
	elif M and e is InputEventJoypadButton and not e.pressed:
		match e.button_index:
			JOY_BUTTON_A: M.tus_birak("pas")
			JOY_BUTTON_B, JOY_BUTTON_X: M.tus_birak("sut")
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_X, KEY_K: if M: M.tus_bas("pas")
			KEY_Z, KEY_SPACE, KEY_L: if M: M.tus_bas("sut")
			KEY_C: _kamera((kam_mod + 1) % KAMERALAR.size())
			KEY_ESCAPE, KEY_M, KEY_P: if M and not M.demo: menu_goster(not menu_acik)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT: if mola_panel.visible: mola.kay(mola_satir, -1 if e.button_index == JOY_BUTTON_DPAD_LEFT else 1)
			JOY_BUTTON_A: if M: M.tus_bas("pas")
			JOY_BUTTON_B, JOY_BUTTON_X: if M: M.tus_bas("sut")
			JOY_BUTTON_Y: _kamera((kam_mod + 1) % KAMERALAR.size())
			JOY_BUTTON_START: if M and not M.demo: menu_goster(not menu_acik)

static func W(x: float, y: float, z := 0.0) -> Vector3: return Vector3(x - PW / 2, z, y - PL / 2)

# oyuncunun ekranda görüneceği yer (iki motor adımı arası harmanlanmış); ışınlanmada (serbest vuruş dizilişi, santra) atlamaz
func _gorunen(i: int, p) -> Vector2:
	var su := Vector2(p.x, p.y)
	if dis or _ara >= 1.0 or i < 0 or i >= _onceki.size(): return su
	var o := _onceki[i]
	return su if o.distance_squared_to(su) > 4.0 else o.lerp(su, _ara)

func _gorunen_top() -> Vector3:
	var b = M.ball
	var su := Vector3(b.x, b.y, b.z)
	if dis or _ara >= 1.0 or _onceki.is_empty() or _onceki_top.distance_squared_to(su) > 9.0: return su
	return _onceki_top.lerp(su, _ara)

func _ciz(dt: float) -> void:
	if M == null: return
	var now := Time.get_ticks_msec() / 1000.0
	var gol: int = -1 if tekrar.aktif else M.son_gol_takimi()
	if _son_t >= 0.0: gol = _son_kazanan      # maç sonu: kazananlar sevinir
	for f: Futbolcu in oyuncular:
		if not f.visible: continue
		var p = f.get_meta("oy")
		var g := _gorunen(M.P.find(p), p)
		f.position = W(g.x, g.y)
		f.poz(p, M, now, gol)
	if hakemler: hakemler.guncelle(dt, M, M.ball.x, M.ball.y, _seremoni_t >= 0.0, now)
	if kulube: kulube.guncelle(dt, M, gol, now)
	var b = M.ball
	var tg := _gorunen_top()
	top.position = W(tg.x, tg.y, tg.z + .12)
	# kaleci topu tutuyorsa top yerde değil ellerinin arasında görünür (yakalama, göğse alma, atlayıp tutma)
	if b.owner != null and b.owner.role == "G" and not b.owner.ayak:
		for f: Futbolcu in oyuncular:
			if f.get_meta("oy") != b.owner: continue
			var sk: Skeleton3D = f.iskelet
			var eL: Vector3 = sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("dirsekL")) * Vector3(0, -.27, 0))
			var eR: Vector3 = sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("dirsekR")) * Vector3(0, -.27, 0))
			var ileri: Vector3 = sk.global_transform.basis.z.normalized()
			top.position = (eL + eR) * .5 + ileri * .1
			break
	top.rotate(Vector3(b.vy, 0, -b.vx).normalized() if (b.vx != 0 or b.vy != 0) else Vector3.UP, Vector2(b.vx, b.vy).length() * dt / .12)
	if golgeler:
		var mm := golgeler.multimesh
		for i in M.P.size():
			var p = M.P[i]
			var g := _gorunen(i, p)
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(.9, 1, .9) * (1.6 if p.slide > 0 else 1.0)), W(g.x, g.y, .03)))
		mm.set_instance_transform(M.P.size(), Transform3D(Basis().scaled(Vector3(.28, 1, .28) * (1.0 / (1.0 + tg.z * .4))), W(tg.x, tg.y, .03)))
		for i in range(M.P.size() + 1, mm.instance_count): mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * .001), Vector3(0, -5, 0)))
	if pgolge:
		pgolge.visible = sec_saat == null or sec_saat.selected == 0
		if pgolge.visible:
			for i in M.P.size():
				var g := _gorunen(i, M.P[i])
				_pgolge_guncelle(i, W(g.x, g.y, 0), .4 if M.P[i].slide > 0 else 1.8)
			_pgolge_guncelle(M.P.size(), W(tg.x, tg.y, 0), .22 / (1.0 + tg.z * .4))
	isaret.visible = M.ctrl != null and not M.demo
	if isaret.visible:
		var ig := _gorunen(M.P.find(M.ctrl), M.ctrl)
		isaret.position = W(ig.x, ig.y, .02)
	# tribün heyecanı: gol, top kaleye yaklaştıkça
	# her tribün kendi takımı için coşar: golde atan takımın taraftarı zıplar, diğeri yıkılır;
	# hücumda top rakip kaleye yaklaştıkça hücum edenin taraftarı kıpırdanır
	var hucum: int = b.owner.team if b.owner != null else b.last_team
	var yakin := 1.0 - clampf(absf(b.y - M.goal_y_of(hucum)) / 30.0, 0, 1)
	# tribün tarafları gerçek ev/deplasman: _y(takım) → taraf (0 ev sahibi tribünleri, 1 misafir)
	var gy := _y(gol) if gol >= 0 else -1; var hy := _y(hucum)
	# koreografi ve meşale (Emre, 16 Ara 2026): seremonide kartlar kalkar, iki kale arkasında meşaleler yanar;
	# golde atan takımın taraftarı meşale yakar
	var seremonide := _seremoni_t >= 0.0 or _arg.has("tezdene")   # tezdene: deneme kamerasıyla koreografi/meşale görüntüsü
	if seremonide: _kore_t = 6.0
	else: _kore_t = maxf(0.0, _kore_t - dt)
	if gy >= 0: _mes_t[gy] = 20.0
	for k in 2: _mes_t[k] = maxf(0.0, _mes_t[k] - dt)
	stad.tezahurat(1.0 if seremonide else clampf(_kore_t / 2.0, 0.0, 1.0), 1.0 if seremonide or _mes_t[0] > 0.0 else 0.0, 1.0 if seremonide or _mes_t[1] > 0.0 else 0.0, dt)
	if gy >= 0: stad.heyecan(1.0 if gy == 0 else 0.0, 1.0 if gy == 1 else 0.0, 1.0 if gy == 1 else 0.0, 1.0 if gy == 0 else 0.0)
	else: stad.heyecan(yakin * .3 if hy == 0 else 0.0, yakin * .3 if hy == 1 else 0.0)
	ses.heyecan(1.0 if gol >= 0 else yakin)
	var fark: int = M.T[_y(0)].score - M.T[_y(1)].score
	ses.taraf_heyecan(clampf((yakin if hy == 0 else 0.0) + .15 * fark, 0, 1), clampf((yakin if hy == 1 else 0.0) - .15 * fark, 0, 1))
	dakika.text = _saat_yazi()
	_baski_serit(dt)
	_kamera_guncelle(dt)

# maç saati yazısı: KM3 maçında dakika:saniye (Mac.saat_label); CBM izleme modunda (DisMac) CBM yalnız dakika gönderir ("45+1"),
# DisMac.saat_label de aynı dakikayı verir (kesme işaretsiz)
func _saat_yazi() -> String: return M.min_label() + "'" if M is DisMac else M.saat_label()

var _yavas := 0.0
var _sarsinti := 0.0
func _kamera_guncelle(dt: float) -> void:
	if vr: return
	if _arg.has("kamdene"):   # deneme: sabit kamera "x,y,z,bx,by,bz,fov" (kulübe, tünel gibi saha kenarı ayrıntılarını görmek için)
		var c: PackedStringArray = str(_arg.kamdene).split(",")
		kam.position = Vector3(float(c[0]), float(c[1]), float(c[2])); kam.fov = float(c[6]) if c.size() > 6 else 40.0
		kam.look_at(Vector3(float(c[3]), float(c[4]), float(c[5]))); return
	if _pozdene_oy != null:   # deneme kamerası: oyuncunun yanından, omuz yüksekliğinde
		var w := W(_pozdene_oy.x, _pozdene_oy.y)
		kam.position = w + Vector3(4.2, 1.6, -3.0); kam.fov = 40.0; kam.look_at(w + Vector3(0, .5, 0)); return
	if _seremoni_t >= 0.0 or _devre_t >= 0.0 or _son_t >= 0.0: _ikib_kapat()
	if _seremoni_t >= 0.0: _seremoni_kamera(); return
	if _devre_t >= 0.0: _devre_kamera(); return
	if _son_t >= 0.0: _son_kamera(); return
	var b = M.ball
	var tg := _gorunen_top()
	var bw := W(tg.x, tg.y, tg.z)
	var ileri_y := 1.0 if M.goal_y_of(0) == 0.0 else -1.0     # ev sahibinin hücum yönü (dünya Z'de ters)
	var poz: Vector3; var bak: Vector3; var fov: float
	var mod := 4 if tekrar.aktif else kam_mod     # tekrar: yakın yayın kamerası
	if mod == 7 and vr == null: _kamera_2b(); return
	_ikib_kapat()
	match mod:
		0:  # yayın: yan tribün üstü, topu yatayda izler
			# FIFA 2000 ölçüsü: biraz daha yakın, oyuncular telefonda daha büyük; top hızlanınca (uzun pas, şut) hafifçe açılır
			var bhiz: float = Vector2(b.vx, b.vy).length() if b.owner == null else 0.0
			poz = Vector3(49, 19, clampf(bw.z * .8, -34, 34)); bak = Vector3(bw.x * .6, 0, bw.z); fov = 27.0 + 4.0 * clampf((bhiz - 8.0) / 16.0, 0, 1)
		1:  # tele: köşe, yüksek
			poz = Vector3(46, 24, 66); bak = Vector3(bw.x * .7, 0, bw.z * .85); fov = 34
		2:  # dinamik: ev sahibinin arkasından, hücum yönüne bakar
			poz = Vector3(bw.x * .55, 15, clampf(bw.z + ileri_y * 26, -PL / 2 - 14, PL / 2 + 14)); bak = Vector3(bw.x * .8, 0, bw.z - ileri_y * 8); fov = 48
		5:  # taktik: yüksek ve geniş; sahanın üçte ikisi ve bütün diziliş görünür (CBM'de izlemenin varsayılanı)
			# kamera çatının iç kenarının (x≈52) berisinde kalır: telefonda dik ekranda alt kısım çatının altına bakıp sahayı örtmesin
			poz = Vector3(49, 54, clampf(bw.z * .55, -26, 26)); bak = Vector3(bw.x * .3, 0, bw.z * .72); fov = 46
		6:  # menajer (FM2010 3B maç görünümü, Emre Ara 2026): yan tribünün yükseğinden, topun gerisinden çapraz bakar;
			# sahanın yarısı ve iki takımın dizilişi aynı anda görünür, kamera yumuşak süzülür, top kadrajın ortasında kalır
			# ortada tam yandan; top bir kaleye yaklaştıkça kamera o kalenin dışına kayar, içeri doğru çapraz bakar (tribün değil saha görünür)
			var fz := bw.z * .75 + 18.0 * clampf(bw.z / 26.0, -1.0, 1.0)
			poz = Vector3(58, 41, fz); bak = Vector3(bw.x * .45, 0, bw.z - 6.0 * clampf(bw.z / 26.0, -1.0, 1.0)); fov = 38.0
			if get_viewport().get_visible_rect().size.aspect() < 1.0: poz = Vector3(50, 38, fz)
		4:  # yakın yayın: topu yandan, yakından ve alçaktan izler (gerçek hareketler en iyi burada görünür)
			poz = Vector3(39.5, 6.5, clampf(bw.z + 3, -48, 48)); bak = Vector3(bw.x, .8, bw.z); fov = clampf(46 - (39.5 - bw.x) * .38, 18, 46)
		_:  # saha kenarı: göz hizası
			poz = Vector3(PW / 2 + 5, 1.75, clampf(bw.z, -40, 40) * .7); bak = Vector3(bw.x, .9, bw.z); fov = 52
	if (dis and M == dis) or _arg.has("dikdene"):
		# CBM Modern telefonda/tablette dik ekranda izlenir: yatay görüş çok dar kalır, köşe vuruşunda top kadrajdan çıkar.
		# Dik ekranda görüş açısı ekran oranına göre genişler; ama yalnız genişletmek ekranın üst yarısını karşı tribüne
		# verir (Emre, Aralık 2026: Android tablette saha alt yarıya sıkışmıştı). Bu yüzden kamera eğimi de ekrana göre
		# kurulur: karşı taç çizgisi ekranın üst kenarının hemen altına oturur, üstte yalnız ince bir tribün şeridi kalır;
		# top her zaman kadrajda tutulur.
		var en_boy := get_viewport().get_visible_rect().size.aspect()
		if en_boy < 1.0:
			fov = minf(fov / sqrt(maxf(en_boy, .35)) * .85, 72.0)
			bak = Vector3(bw.x * (.55 if mod in [5, 6] else 1.0), bak.y, bw.z)
			if mod in [0, 5, 6]:
				# yalnız yandan bakan kameralar (Tele köşeden bakar: bu hesap onu karşı tribüne çeviriyordu, Emre 11 Ara: "ekranlar kaydı")
				# dik ekranda kamera topun hizasına daha çok yaklaşır: kaleye yakın akınlarda yandan çapraz bakış topu kadrajın kenarına itiyordu (Emre 13 Ara)
				if mod == 5: poz.z = clampf(bw.z * .85, -40, 40)
				# eğim, kameradan topa giden düzlemde hesaplanır (yön sabit kalır, top yatayda hep ortada)
				var yon := Vector2(bw.x - poz.x, bw.z - poz.z)
				var d_top := maxf(yon.length(), 1.0); yon = yon / d_top
				var t_karsi := (poz.x - (-PW / 2.0 - 2.5)) / maxf(-yon.x, .15)   # bu yönde karşı taç çizgisine yatay uzaklık
				var a_karsi := rad_to_deg(atan2(poz.y, t_karsi))
				var a_top := rad_to_deg(atan2(poz.y - maxf(bw.y, 0.0), d_top))
				var merkez := a_karsi + fov * .5 - 2.0                    # karşı çizgi üst kenarın ~2° altında
				merkez = maxf(merkez, a_top - fov * .5 + fov * .24)       # top üst kenara kaçmasın: üstteki ~%20 CBM bilgi alanının altında kalır
				merkez = minf(merkez, a_top + fov * .5 - 6.0)             # top alt kenara kaçmasın
				merkez = clampf(merkez, 5.0, 85.0)
				var yer := poz.y / tan(deg_to_rad(merkez))
				bak = Vector3(poz.x + yon.x * yer, 0.0, poz.z + yon.y * yer)
	if vr == null and not tekrar.aktif and not M.demo and M != dis and M.gol_atan != null and str(M.state) in ["goal", "donus"]:
		# sinematik: sevinçte golcüye yandan, alçak ve yakın; santraya dönüşte biraz açılır ve onu izler
		var gp: Vector3 = W(M.gol_atan.x, M.gol_atan.y)
		var yon := -signf(gp.z) if absf(gp.z) > .5 else 1.0
		if str(M.state) == "goal":
			poz = gp + Vector3(7.5, 2.6, yon * 4.5); bak = gp + Vector3(0, 1.1, 0); fov = 32.0
		else:
			poz = gp + Vector3(15.0, 5.5, yon * 9.0); bak = gp.lerp(Vector3.ZERO, .35) + Vector3(0, 1.0, 0); fov = 38.0
		poz.x = minf(poz.x, 46.0)
		var eb := get_viewport().get_visible_rect().size.aspect()
		if eb < 1.0: fov = minf(fov / sqrt(maxf(eb, .35)) * .95, 70.0)   # dik ekranda kadraj daralmasın
	if _arg.has("golcu") and M.gol_atan != null:
		var g := W(M.gol_atan.x, M.gol_atan.y)
		kam.position = g + Vector3(-9.0 if g.x > 0 else 9.0, 4.0, 6.0); kam.fov = 45; kam.look_at(g + Vector3(0, .9, 0)); return
	if _arg.has("kyakin"):
		# deneme: uçan kaleciye yakın, sahadan kaleye bakan kamera
		for p in M.P:
			if p.role == "G" and (p.ucus > 0 or absf(p.y - M.ball.y) < 12):
				var g := W(p.x, p.y); var ic := -signf(g.z) if g.z != 0 else 1.0
				kam.position = g + Vector3(2.5, 1.6, -ic * 6.5 * float(_arg.get("kyon", "-1"))); kam.fov = 40; kam.look_at(g + Vector3(0, .8, 0)); return
	if _arg.has("yakin"):
		if b.owner != null: bw = W(b.owner.x, b.owner.y)
		kam.position = bw + Vector3(4.0, 1.9, 3.0); kam.fov = 42; kam.look_at(bw + Vector3(0, .9, 0)); return
	var k := 1.0 - exp(-dt * 3.2)
	if kam.position == Vector3.ZERO: kam.fov = fov
	kam.position = kam.position.lerp(poz, k) if kam.position != Vector3.ZERO else poz
	_kam_hedef = _kam_hedef.lerp(bak, 1.0 - exp(-dt * 4.5)) if _kam_hedef != Vector3.ZERO else bak
	kam.fov = lerpf(kam.fov, fov, k)
	kam.look_at(_kam_hedef)
	if _sarsinti > .01:
		var g := _sarsinti * _sarsinti * .012
		kam.rotate_object_local(Vector3.RIGHT, randf_range(-g, g)); kam.rotate_object_local(Vector3.UP, randf_range(-g, g))
		_sarsinti *= exp(-dt * 7.0)

# ---------- 2B saha (FM2010 2B maç görünümü; CBM 4.29.9 src/mac/egik.js render2B karşılığı) ----------
# Saha tam tepeden, dik açılı (ortografik) görünür: yatay ekranda saha yatay, dik ekranda dikey. 3B oyuncular tepeden
# küçük kaldığı için her oyuncunun üstüne forma renginde numaralı daire çizilir; topu süren sarı halkalı ve adı yazılı,
# hakemler tepeden 3B görünür. Bütün saha hep görünür, kamera kıpırdamaz (FM2010'daki gibi).
var _ikib: Control
func _ikib_kapat() -> void:
	if kam.projection != Camera3D.PROJECTION_PERSPECTIVE: kam.projection = Camera3D.PROJECTION_PERSPECTIVE; kam.position = Vector3.ZERO; _kam_hedef = Vector3.ZERO
	if _ikib: _ikib.visible = false
func _kamera_2b() -> void:
	var en_boy := get_viewport().get_visible_rect().size.aspect()
	var dik := en_boy < 1.0
	var pay := 1.12 if (dis and M == dis) else 1.0     # CBM'de üstteki bilgi şeridi sahayı örtmesin
	_sarsinti = 0.0     # 2B'de sarsıntı yok; 3B'ye dönüşte eski sarsıntı kalmasın
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL     # boy ekranın dikeyini metre olarak verir
	kam.size = (maxf(PL + 10.0, (PW + 8.0) / en_boy) if dik else maxf(PW + 8.0, (PL + 10.0) / en_boy)) * pay
	var yukari := Vector3(0, 0, -1) if dik else Vector3(-1, 0, 0)     # yatayda karşı taç çizgisi yukarıda (yayın tarafı altta)
	var mrk := Vector3(0, 140, 0) - yukari * (kam.size * (pay - 1.0) * .5)
	kam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, yukari), mrk)
	if _ikib == null:
		_ikib = Control.new(); _ikib.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ikib.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ikib.draw.connect(_ikib_ciz)
		ui.add_child(_ikib); ui.move_child(_ikib, 0)    # bütün arayüzün altında
	_ikib.visible = true; _ikib.queue_redraw()
static func _bagil_isik(c: Color) -> float:
	var l := c.srgb_to_linear()
	return .2126 * l.r + .7152 * l.g + .0722 * l.b
static func _kontrast(a: Color, b: Color) -> float:
	var x := _bagil_isik(a); var y := _bagil_isik(b)
	return (maxf(x, y) + .05) / (minf(x, y) + .05)
func _ikib_ciz() -> void:
	if M == null: return
	var vp := get_viewport().get_visible_rect().size
	var m := vp.y / kam.size     # ekranda bir metrenin piksel karşılığı
	var r := clampf(m * 1.5, 8.0, 15.0)
	var yazi := ThemeDB.fallback_font
	var fs := int(clampf(r * 1.15, 10.0, 17.0))
	var b = M.ball
	for p in M.P:
		if p.inj and M is DisMac: continue     # CBM: inj = sahadan çıkan / atılan (son yerinde kalmasın); KM3 maçında sakat oyuncu sahada kalabilir
		var e := kam.unproject_position(W(p.x, p.y))
		var kit: Dictionary = M.T[p.team].kit
		var gk: bool = p.role == "G"
		var c1 := Color(("#f3d35a" if p.team == 0 else "#3ec46d") if gk else str(kit.c1))
		var c2 := Color(str(kit.c2)) if Mac.renk_farki(str(kit.c1), str(kit.c2)) > 110 else (Color.BLACK if c1.get_luminance() > .55 else Color.WHITE)
		var sahip: bool = b.owner == p
		_ikib.draw_circle(e + Vector2(1.5, 2.0), r, Color(0, 0, 0, .35))
		if sahip: _ikib.draw_circle(e, r + 3.5, Color("#ffd23a"))
		_ikib.draw_circle(e, r, c1)
		_ikib.draw_arc(e, r, 0, TAU, 28, c2, 2.0, true)
		var no := str(p.no)
		var yc := Color.BLACK if _kontrast(c1, Color.BLACK) >= _kontrast(c1, Color.WHITE) else Color.WHITE   # G154: daha okunur olan
		var ol := yazi.get_string_size(no, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		_ikib.draw_string(yazi, e + Vector2(-ol.x * .5, fs * .36), no, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yc)
		if sahip and str(p.n) != "":
			var ad := str(p.n).get_slice(" ", str(p.n).get_slice_count(" ") - 1)
			var ao := yazi.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var kp := e + Vector2(-ao.x * .5 - 5, -r - 22)
			_ikib.draw_rect(Rect2(kp, Vector2(ao.x + 10, 18)), Color(0.04, 0.07, 0.09, .85))
			_ikib.draw_string(yazi, kp + Vector2(5, 14), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	# top: beyaz, siyah kenarlı; havadaysa gölgesi yerde, kendisi biraz büyük
	var tg := _gorunen_top()
	var te := kam.unproject_position(W(tg.x, tg.y))
	var tr := clampf(m * .55, 4.0, 7.0) * (1.0 + clampf(tg.z / 6.0, 0.0, .6))
	if tg.z > .4: _ikib.draw_circle(te + Vector2(2, 3), tr * .8, Color(0, 0, 0, .35))
	_ikib.draw_circle(te, tr + 1.2, Color.BLACK); _ikib.draw_circle(te, tr, Color.WHITE)

func _kamera(i: int) -> void:
	kam_mod = i
	sec_kam.select(i)
	afis_goster("KAMERA", KAMERALAR[i], .9)

# ---------- arayüz ----------
func _arayuz() -> void:
	ui = CanvasLayer.new(); add_child(ui)
	var tema := Theme.new()
	tema.default_font_size = 18
	# tabela (sol üst)
	var tp := PanelContainer.new()
	tp.add_theme_stylebox_override("panel", _kutu(Color(0.04, 0.07, 0.09, .82), 10))
	tp.position = Vector2(18, 16); _tp = tp
	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 14)
	tp.add_child(th)
	tabela = Label.new(); tabela.add_theme_font_size_override("font_size", 24)
	dakika = Label.new(); dakika.add_theme_font_size_override("font_size", 24); dakika.add_theme_color_override("font_color", Color("#f3d35a"))
	th.add_child(tabela); th.add_child(dakika)
	# canlı baskı şeridi (G129): skorun altında ince çubuk; son ~20 sn'nin baskısı, renkler takımların formaları
	var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", 4)
	tp.remove_child(th); tp.add_child(tv); tv.add_child(th)
	_bs_serit = HBoxContainer.new(); _bs_serit.add_theme_constant_override("separation", 0); _bs_serit.custom_minimum_size = Vector2(0, 5)
	_bs_sol = ColorRect.new(); _bs_sag = ColorRect.new()
	for c in [_bs_sol, _bs_sag]: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.custom_minimum_size = Vector2(0, 5); _bs_serit.add_child(c)
	tv.add_child(_bs_serit)
	_cizgi = Cizgi.new(self); _cizgi.custom_minimum_size = Vector2(300, 16); tv.add_child(_cizgi)
	_yorum = Label.new(); _yorum.add_theme_font_size_override("font_size", 15); _yorum.add_theme_color_override("font_color", Color("#e9eef0"))
	_yorum.custom_minimum_size = Vector2(300, 0); _yorum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _yorum.visible = false
	tv.add_child(_yorum)
	ui.add_child(tp)
	# afiş (orta)
	afis = PanelContainer.new()
	afis.add_theme_stylebox_override("panel", _kutu(Color(0.04, 0.07, 0.09, .86), 14))
	afis.custom_minimum_size = Vector2(520, 0)
	var av := VBoxContainer.new(); av.alignment = BoxContainer.ALIGNMENT_CENTER
	afis_ust = Label.new(); afis_ust.add_theme_font_size_override("font_size", 40); afis_ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	afis_ust.add_theme_color_override("font_color", Color("#f3d35a"))
	afis_alt = Label.new(); afis_alt.add_theme_font_size_override("font_size", 20); afis_alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av.add_child(afis_ust); av.add_child(afis_alt); afis.add_child(av)
	afis.visible = false
	var ak := CenterContainer.new(); ak.set_anchors_preset(Control.PRESET_TOP_WIDE); ak.offset_top = 110; ak.offset_bottom = 260
	ak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ak.add_child(afis); ui.add_child(ak); _ak = ak
	# tekrar şeridi
	var tk := PanelContainer.new(); tk.add_theme_stylebox_override("panel", _kutu(Color(0.62, 0.08, 0.1, .88), 10))
	var tkh := HBoxContainer.new(); tkh.add_theme_constant_override("separation", 14); tk.add_child(tkh)
	var tl := Label.new(); tl.text = "TEKRAR"; tl.add_theme_font_size_override("font_size", 26); tl.add_theme_color_override("font_color", Color.WHITE)
	var tl2 := Label.new(); tl2.text = "Geçmek için dokun"; tl2.add_theme_font_size_override("font_size", 16); tl2.add_theme_color_override("font_color", Color(1, 1, 1, .8))
	tl2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tkh.add_child(tl); tkh.add_child(tl2)
	var tkc := CenterContainer.new(); tkc.set_anchors_preset(Control.PRESET_TOP_WIDE); tkc.offset_top = 70; tkc.offset_bottom = 120
	tkc.mouse_filter = Control.MOUSE_FILTER_IGNORE; tkc.add_child(tk); ui.add_child(tkc)
	tkc.visible = false; _tekrar_kutu = tkc
	for i in 2:
		var bant := ColorRect.new(); bant.color = Color(0, 0, 0, 1); bant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bant.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		bant.visible = false; ui.add_child(bant); ui.move_child(bant, 0); _sinema_bant.append(bant)   # skor tabelası bantların üstünde kalır
	# kısayollar (sol alt)
	bilgi = Label.new()
	bilgi.text = "WASD / oklar: koş · X: pas / oyuncu seç · Z / boşluk: şut · kay · C: kamera · M: menü   ·   Kol: sol çubuk koş · A pas · B şut · Y kamera"
	bilgi.add_theme_font_size_override("font_size", 14); bilgi.add_theme_color_override("font_color", Color(1, 1, 1, .92))
	bilgi.add_theme_stylebox_override("normal", _kutu(Color(0.04, 0.07, 0.09, .72), 8))   # yazı doğrudan çimin / tribünün üstünde kalmasın
	bilgi.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); bilgi.position = Vector2(18, -34)
	ui.add_child(bilgi)
	# öbür maçların canlı skorları (CBM 4.28 karşılığı): lig maçında skor tabelasının altında tek satır
	canli_serit = Label.new(); canli_serit.visible = false; canli_serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canli_serit.add_theme_stylebox_override("normal", _kutu(Color(0.04, 0.07, 0.09, .72), 8))
	canli_serit.add_theme_font_size_override("font_size", 14); canli_serit.add_theme_color_override("font_color", Color(1, 1, 1, .92))
	canli_serit.set_anchors_preset(Control.PRESET_TOP_LEFT); canli_serit.position = Vector2(18, 62)
	ui.add_child(canli_serit)
	var imza := Label.new(); imza.text = "Bir Mr. Anduv! yapımıdır."
	imza.add_theme_stylebox_override("normal", _kutu(Color(0.04, 0.07, 0.09, .7), 8))
	imza.add_theme_font_size_override("font_size", 15); imza.add_theme_color_override("font_color", Color(1, 1, 1, .8))
	imza.set_anchors_preset(Control.PRESET_TOP_RIGHT); imza.position = Vector2(-250, 16); _imza = imza
	ui.add_child(imza)
	# maç içi canlı puan durumu (lig maçında, sağ üstte; aç/kapa düğmesi, seçim cihazda saklanır)
	var kc0 := ConfigFile.new(); kc0.load(Mola.AYAR); canli_acik = bool(kc0.get_value("mac", "canli_tablo", true))
	_canli_dugme = Button.new(); _canli_dugme.focus_mode = Control.FOCUS_NONE; _canli_dugme.add_theme_font_size_override("font_size", 14); _canli_dugme.focus_mode = Control.FOCUS_NONE
	Renk.dugme(_canli_dugme, _kutu(Color(0.04, 0.07, 0.09, .86), 8))   # tribünün üstünde: yarı saydam gri düğmede yazı okunmuyordu
	_canli_dugme.set_anchors_preset(Control.PRESET_TOP_RIGHT); _canli_dugme.visible = false
	_canli_dugme.pressed.connect(func():
		canli_acik = not canli_acik
		var kc := ConfigFile.new(); kc.load(Mola.AYAR); kc.set_value("mac", "canli_tablo", canli_acik); kc.save(Mola.AYAR); _ctab_t = 0.0)
	ui.add_child(_canli_dugme)
	_canli = PanelContainer.new(); _canli.add_theme_stylebox_override("panel", _kutu(Color(0.04, 0.07, 0.09, .86), 10))
	_canli.set_anchors_preset(Control.PRESET_TOP_RIGHT); _canli.visible = false; _canli.mouse_filter = Control.MOUSE_FILTER_PASS
	_canli_sc = ScrollContainer.new(); _canli_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _canli_sc.custom_minimum_size = Vector2(270, 230)
	_canli_yazi = RichTextLabel.new(); _canli_yazi.bbcode_enabled = true; _canli_yazi.fit_content = true; _canli_yazi.scroll_active = false
	_canli_yazi.custom_minimum_size = Vector2(262, 0); _canli_yazi.add_theme_font_size_override("normal_font_size", 14); _canli_yazi.add_theme_font_size_override("bold_font_size", 14)
	_canli_yazi.add_theme_color_override("default_color", Color("#e9eef0")); _canli_yazi.mouse_filter = Control.MOUSE_FILTER_PASS
	_canli_sc.add_child(_canli_yazi); _canli.add_child(_canli_sc); ui.add_child(_canli)
	_kaydiricilar.append(_canli_sc)
	# dokunmatik (telefon / tablet)
	dokunmatik = DisplayServer.is_touchscreen_available() or _arg.has("dokun")
	if dokunmatik:
		bilgi.visible = false
		dok = Dokunmatik.new(); dok.visible = false; ui.add_child(dok)
		var kc := ConfigFile.new()
		klasik = false     # klasik kumanda kaldırıldı (11 Kas 2026); eski ayar yok sayılır
		dok.klasik = klasik
		dok.mola_istendi.connect(func(): if M and not M.demo: menu_goster(true))
	# menü
	menu = PanelContainer.new()
	menu.add_theme_stylebox_override("panel", _kutu(Color("#f5ecd8"), 16))
	menu.custom_minimum_size = Vector2(800, 0)
	var mv := VBoxContainer.new(); mv.add_theme_constant_override("separation", 10)
	var bas := PanelContainer.new(); bas.add_theme_stylebox_override("panel", _kutu(Color("#1f3b3c"), 12))
	var bv := VBoxContainer.new()
	var bl := Label.new(); bl.text = "Kaptan Mecit"; bl.add_theme_font_size_override("font_size", 34); bl.add_theme_color_override("font_color", Color.WHITE)
	var bl2 := Label.new(); bl2.text = "Bir Mr. Anduv! yapımıdır."; bl2.add_theme_font_size_override("font_size", 15); bl2.add_theme_color_override("font_color", Color("#cfe3d6"))
	bv.add_child(bl); bv.add_child(bl2); bas.add_child(bv); mv.add_child(bas)
	# yan ekranda iki sütun (solda seçimler, sağda düğmeler) ki menü telefon yüksekliğine sığsın; dikeyde tek sütun
	_menu_kolon = BoxContainer.new(); _menu_kolon.add_theme_constant_override("separation", 16)
	var kol1 := VBoxContainer.new(); kol1.add_theme_constant_override("separation", 8); kol1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kol2 := VBoxContainer.new(); kol2.add_theme_constant_override("separation", 8); kol2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_kolon.add_child(kol1); _menu_kolon.add_child(kol2); mv.add_child(_menu_kolon)
	sec_lig = _secici(kol1, "Lig"); sec_ev = _secici(kol1, "Senin takımın"); sec_dep = _secici(kol1, "Rakip")
	sec_dz = _secici(kol1, "Diziliş (Otomatik: asistan kadroya en uygununu seçer)")
	sec_dz.add_item("Otomatik")
	for d in Taktik.siralama(): sec_dz.add_item(d)
	var sat := HBoxContainer.new(); sat.add_theme_constant_override("separation", 10)
	sec_sure = _secici(sat, "Süre"); sec_zor = _secici(sat, "Zorluk"); sec_kam = _secici(sat, "Kamera")
	var sat2 := HBoxContainer.new(); sat2.add_theme_constant_override("separation", 10)
	sec_zih = _secici(sat2, "Oyun anlayışı")
	for z in ["Savunma", "Dengeli", "Hücum"]: sec_zih.add_item(z)
	sec_zih.select(1)
	Secici.yan_yana(sec_sure, sec_zor); Secici.yan_yana(sec_zor, sec_kam)
	sec_saat = _secici(sat2, "Maç saati")
	for z in SAATLER: sec_saat.add_item(z)
	Secici.yan_yana(sec_zih, sec_saat)
	sec_saat.select(0)
	sec_saat.item_selected.connect(func(i): saat_uygula(i))
	kol1.add_child(sat); kol2.add_child(sat2)
	for l in veri.ligler: sec_lig.add_item(l.ad + " · " + l.ulke)
	for s in SURELER: sec_sure.add_item(str(s) + " dk")
	for z in ZORLUK: sec_zor.add_item(z)
	for k in KAMERALAR: sec_kam.add_item(k)
	sec_sure.select(1); sec_zor.select(1)
	sec_lig.item_selected.connect(func(_i): _takimlari_doldur())
	sec_kam.item_selected.connect(func(i): kam_mod = i)
	_takimlari_doldur()
	var dug := Button.new(); dug.text = "Maça başla"; dug.add_theme_font_size_override("font_size", 24)
	Renk.dugme(dug, _kutu(Color("#e5722f"), 12), Color.WHITE, Color("#f08442"), Color("#c95f22"))
	dug.custom_minimum_size = Vector2(0, 58)
	dug.pressed.connect(basla)
	kol2.add_child(dug)
	var lgd := Button.new(); lgd.text = "Lig · Kupalar"; lgd.add_theme_font_size_override("font_size", 22)
	Renk.dugme(lgd, _kutu(Color("#2f5d8c"), 12), Color.WHITE, Color("#3a6fa3"), Color("#24486d"))
	lgd.custom_minimum_size = Vector2(0, 50)
	lgd.pressed.connect(func(): lig_goster(true, true))
	kol2.add_child(lgd)
	if not OS.has_feature("android") or OS.has_feature("web"):    # Quest (yerel Android) derlemesinde klavye yok: düzenleme yalnız telefon/web/masaüstünde
		var dz := Button.new(); dz.text = "Düzenleme modu  ·  kulüp ve oyuncu adları"; dz.add_theme_font_size_override("font_size", 18)
		Renk.dugme(dz, _kutu(Color("#5a4a7a"), 10), Color.WHITE, Color("#6a5a8c"))
		dz.custom_minimum_size = Vector2(0, 46)
		dz.pressed.connect(duzen_ac)
		kol2.add_child(dz)
	var yd := Button.new(); yd.text = "Nasıl oynanır"; yd.add_theme_font_size_override("font_size", 18)
	Renk.dugme(yd, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
	yd.pressed.connect(func(): yardim_goster(not yardim_acik))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10)
	yd.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(yd)
	dil_dugme = Button.new(); dil_dugme.add_theme_font_size_override("font_size", 18); dil_dugme.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Renk.dugme(dil_dugme, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
	dil_dugme.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	dil_dugme.pressed.connect(dil_degistir); alt.add_child(dil_dugme)
	# Ayarlar (Emre, 25 Ara 2026: "grafikler iyi mi olsun kötü mü olsun… ben nereden seçeceğim"): ana menüden de açılır
	var ayb := Button.new(); ayb.text = "Ayarlar"; ayb.add_theme_font_size_override("font_size", 18); ayb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Renk.dugme(ayb, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
	ayb.pressed.connect(func(): ayar_goster(true)); alt.add_child(ayb); _ayar_dugme = ayb
	# mobil uygulamanın içindeyken (Klasik / Modern seçimli kabuk): oyun seçimine dön
	if OS.has_feature("web") and str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('kabuk') || ''", true)) == "1":
		var ks := Button.new(); ks.text = "Oyun seçimi"; ks.add_theme_font_size_override("font_size", 18); ks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Renk.dugme(ks, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
		ks.pressed.connect(func(): JavaScriptBridge.eval("location.href='../index.html?sec=1'"))
		alt.add_child(ks)
	kol2.add_child(alt)
	# standart: puan ver (yalnız telefon uygulamasında), arkadaşına öner, bize yaz
	var alt2 := HBoxContainer.new(); alt2.add_theme_constant_override("separation", 10)
	var std := [["Arkadaşına öner", paylas], ["Bize yaz", bize_yaz]]
	if kabuk(): std.push_front(["★ Puan ver", puan_ver])
	for x in std:
		var sb := Button.new(); sb.text = x[0]; sb.add_theme_font_size_override("font_size", 16); sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Renk.dugme(sb, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
		sb.pressed.connect(x[1]); alt2.add_child(sb)
	kol2.add_child(alt2)
	_dil_yaz()
	menu.add_child(mv)
	ui.add_child(_kaydirmali(menu))
	_ayar_kur()
	# düzenleme modu
	duzen_ekran = DuzenEkran.new(self, veri); ui.add_child(_kaydirmali(duzen_ekran))
	duzen_ekran.kapandi.connect(func(degisti):
		if degisti:
			var ls := sec_lig.selected; var es := sec_ev.selected; var ds := sec_dep.selected
			sec_lig.clear()
			for l in veri.ligler: sec_lig.add_item(l.ad + " · " + l.ulke)
			sec_lig.select(ls); _takimlari_doldur(); sec_ev.select(es); sec_dep.select(ds)
		menu.visible = menu_acik and not lig_acik and not (M != null and not M.demo))
	# lig ekranı (tam ekran)
	lig_ekran = LigEkran.new(lig); ui.add_child(lig_ekran)
	lig_ekran.eylem.connect(func(a):
		if a == "geri": lig_kay(lig_ekran.satir, -1)
		elif a == "ileri": lig_kay(lig_ekran.satir, 1)
		else: lig_bas(lig_ekran.satir))
	# mola: yedek kulübesi
	mola_panel = PanelContainer.new(); mola_panel.visible = false
	mola_panel.add_theme_stylebox_override("panel", _kutu(Color("#f5ecd8"), 16))
	mola_panel.custom_minimum_size = Vector2(760, 0)
	var ov := VBoxContainer.new(); ov.add_theme_constant_override("separation", 5)
	var ob := PanelContainer.new(); ob.add_theme_stylebox_override("panel", _kutu(Color("#1f3b3c"), 12))
	mola_baslik = Label.new(); mola_baslik.add_theme_font_size_override("font_size", 26); mola_baslik.add_theme_color_override("font_color", Color.WHITE)
	ob.add_child(mola_baslik); ov.add_child(ob)
	# devre karnesi (CBM 4.28 karşılığı): devre arasında oyuncularımızın kondisyonu, devre notu, morali ve konuşmanın etkisi
	mola_karne = Label.new(); mola_karne.add_theme_font_size_override("font_size", 15); mola_karne.add_theme_color_override("font_color", Color("#1d2b2c"))
	mola_karne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mola_karne.visible = false
	var kp := PanelContainer.new(); kp.add_theme_stylebox_override("panel", _kutu(Color(1, 1, 1, .7), 8)); kp.add_child(mola_karne)
	mola_karne.visibility_changed.connect(func(): kp.visible = mola_karne.visible); kp.visible = false
	_mola_oy = RichTextLabel.new(); _mola_oy.bbcode_enabled = true; _mola_oy.fit_content = true; _mola_oy.scroll_active = false
	_mola_oy.add_theme_font_size_override("normal_font_size", 15); _mola_oy.add_theme_font_size_override("bold_font_size", 15)
	_mola_oy.add_theme_color_override("default_color", Color("#1d2b2c")); _mola_oy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in Mola.SATIRLAR.size():
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 17)
		b.add_theme_stylebox_override("normal", _kutu(Color(1, 1, 1, .55), 8)); b.add_theme_stylebox_override("hover", _kutu(Color(1, 1, 1, .9), 8))
		b.add_theme_stylebox_override("pressed", _kutu(Color("#f3d35a"), 8)); b.add_theme_stylebox_override("focus", _kutu(Color(1, 1, 1, .9), 8))
		b.add_theme_stylebox_override("hover_pressed", _kutu(Color("#f3d35a"), 8))
		# her durumda koyu yazı (dokununca/odakta beyaz zeminde yazı kayboluyordu)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Color("#1d2b2c"))
		b.pressed.connect(func(): mola_satir = i; mola.bas(i))
		b.focus_entered.connect(func(): mola_satir = i)   # kolla gezerken satır işareti odakla yürür
		mola_dugmeler.append(b)
	for i in Mola.SIRA: ov.add_child(mola_dugmeler[i])   # ekranda sıra (Kontrol satırı gizli)
	ov.add_child(mola_dugmeler[16]); ov.move_child(mola_dugmeler[16], mola_dugmeler[15].get_index() + 1)   # G160 Arkadaşına öner, ayar satırlarının sonunda
	mola_dugmeler[15].visible = olcek_goster()   # Ekran ölçeği yalnız PC'de
	ov.add_child(_mola_oy)   # oyuncu tablosu (G149) ve devre karnesi / canlı puan durumu düğmelerin altında: "Devam et" kaydırmadan görünür
	ov.add_child(kp)   # devre karnesi ve canlı puan durumu düğmelerin altında: "Devam et" kaydırmadan görünür
	mola_mesaj = Label.new(); mola_mesaj.add_theme_font_size_override("font_size", 15); mola_mesaj.add_theme_color_override("font_color", Color("#5b6466"))
	mola_mesaj.text = "Oklar: satır ve değer  ·  Enter: seç  ·  M / Esc: maça dön"
	ov.add_child(mola_mesaj)
	mola_panel.add_child(ov)
	ui.add_child(_kaydirmali(mola_panel))
	# Nasıl oynanır
	yardim_panel = PanelContainer.new(); yardim_panel.visible = false
	yardim_panel.add_theme_stylebox_override("panel", _kutu(Color(0.04, 0.07, 0.09, .95), 16))
	var yv := VBoxContainer.new()
	var yl := Label.new(); _yardim_yazi = yl; yl.text = Mola.YARDIM; yl.add_theme_font_size_override("font_size", 17); yl.add_theme_color_override("font_color", Color.WHITE)
	var yk := Button.new(); yk.text = "Kapat"; yk.pressed.connect(func(): yardim_goster(false))
	var ys := Button.new(); ys.text = "Rehberi baştan göster"; ys.pressed.connect(func(): mola.rehber_sifirla(); yardim_goster(false))
	var yvs := Button.new(); yvs.text = "Verilerimi sil"
	yvs.custom_minimum_size = Vector2(150, 72); yvs.pressed.connect(mola.sil_sor)   # 72 birim: telefonda 44 nokta
	var yh := HBoxContainer.new(); yh.add_theme_constant_override("separation", 10); yh.add_child(ys); yh.add_child(yvs); yh.add_child(yk)
	_yardim_dugmeler = [ys, yvs]
	# üstte de her zaman görünen bir kapatma düğmesi (uzun maç raporunda alttaki düğme ekran dışında kalabiliyordu)
	var yu := HBoxContainer.new(); var ybos := Control.new(); ybos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; yu.add_child(ybos)
	var yk2 := Button.new(); yk2.text = "Kapat  ×"; yk2.add_theme_font_size_override("font_size", 20); yk2.custom_minimum_size = Vector2(150, 52)
	yk2.pressed.connect(func(): yardim_goster(false)); yu.add_child(yk2); _yardim_ust_dugme = yk2
	yk.custom_minimum_size = Vector2(150, 52)
	_son_tablo = RichTextLabel.new(); _son_tablo.bbcode_enabled = true; _son_tablo.fit_content = true; _son_tablo.scroll_active = false
	_son_tablo.add_theme_font_size_override("normal_font_size", 16); _son_tablo.add_theme_font_size_override("bold_font_size", 16)
	_son_tablo.add_theme_color_override("default_color", Color.WHITE); _son_tablo.mouse_filter = Control.MOUSE_FILTER_IGNORE; _son_tablo.visible = false
	yv.add_child(yu); yv.add_child(yl); yv.add_child(_son_tablo); yv.add_child(yh); yardim_panel.add_child(yv)
	ui.add_child(_kaydirmali(yardim_panel))

# küçük ekranda sığmayan panel parmakla kaydırılır; panel gizliyken dokunuşları yutmasın diye kap da gizlenir
# ---------- Ayarlar ekranı (ana menüden; molada aynı satırlar da var) ----------
# Grafik (Otomatik / Düşük / Orta / Yüksek), Ekran ölçeği, Müzik, Ses efektleri, Spiker, İzleme; Dil, Nasıl oynanır, Bize yaz,
# Verilerimi sil (görünür soru: arayuz/sil_sorusu.gd). Satırlar moladakiyle aynı işi yapar (Mola.kay / deger): ayar tek yerde saklanır.
const AYAR_SATIR := [14, 15, 12, 13, 10, 11]
var ayar_panel: PanelContainer
var ayar_acik := false
var _ayar_dugme: Button
var _ayar_etiket: Array = []
var _ayar_baslik: Label
var _ayar_ilk := {}          # açılıştaki değerler (G162: Vazgeç / Kaydetmeden çık bunlara döner)
var _ayar_kaydet: Button
var _ayar_vazgec: Button
var _ayar_soru: HBoxContainer
var _ayar_alt: HBoxContainer
func _ayar_degisti() -> bool:
	for x in _ayar_etiket:
		if mola.deger(x[0]) != str(_ayar_ilk.get(x[0], "")): return true
	return false
func _ayar_geri_al() -> void:
	# her satır döngüsel: açılıştaki değere gelene kadar ileri (en çok 12 adım)
	for x in _ayar_etiket:
		var i: int = x[0]; var n := 0
		while mola.deger(i) != str(_ayar_ilk.get(i, "")) and n < 12: mola.kay(i, 1); n += 1
func ayar_kapat_iste() -> void:
	if _ayar_degisti():
		_ayar_odak = get_viewport().gui_get_focus_owner()
		_ayar_soru.visible = true; _ayar_alt.visible = false
		if _kol_son: (_ayar_soru.get_child(1) as Button).grab_focus()   # Kaydet öne seçili
	else: ayar_goster(false)
var _ayar_odak: Control = null
func _ayar_soru_kapat() -> void:   # soruda geri: yalnız soru kapanır, değişiklik ekranda durur (çift basış bir şey kaybettirmez)
	_ayar_soru.visible = false; _ayar_alt.visible = true
	if not _kol_son: return
	var o: Control = _ayar_odak if is_instance_valid(_ayar_odak) and _ayar_odak.is_visible_in_tree() else _ayar_kaydet
	o.grab_focus()
func _ayar_kur() -> void:
	ayar_panel = PanelContainer.new(); ayar_panel.visible = false
	ayar_panel.add_theme_stylebox_override("panel", _kutu(Color("#f5ecd8"), 16)); ayar_panel.custom_minimum_size = Vector2(760, 0)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12)
	var ust := PanelContainer.new(); ust.add_theme_stylebox_override("panel", _kutu(Color("#1f3b3c"), 12))
	_ayar_baslik = Label.new(); _ayar_baslik.add_theme_font_size_override("font_size", 30); _ayar_baslik.add_theme_color_override("font_color", Color.WHITE)
	ust.add_child(_ayar_baslik); v.add_child(ust)
	_ayar_etiket.clear()
	for i in AYAR_SATIR:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
		var sol := Button.new(); sol.text = "<"; sol.custom_minimum_size = Vector2(76, 58); sol.add_theme_font_size_override("font_size", 24)
		var sag := Button.new(); sag.text = ">"; sag.custom_minimum_size = Vector2(76, 58); sag.add_theme_font_size_override("font_size", 24)
		for b in [sol, sag]:
			Renk.dugme(b, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
		var l := Label.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 21); l.add_theme_color_override("font_color", Color("#1d2b2c"))
		var ki: int = i
		sol.pressed.connect(func(): mola.kay(ki, -1); _ayar_yaz())
		sag.pressed.connect(func(): mola.kay(ki, 1); _ayar_yaz())
		h.add_child(sol); h.add_child(l); h.add_child(sag); v.add_child(h)
		_ayar_etiket.append([i, l])
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10)
	var dg := [["Nasıl oynanır", func(): ayar_goster(false); yardim_goster(true)], ["Bize yaz", bize_yaz]]
	for x in dg:
		var b := Button.new(); b.text = x[0]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 54); b.add_theme_font_size_override("font_size", 18)
		Renk.dugme(b, _kutu(Color("#1f3b3c"), 10), Color.WHITE, Color("#2a4e50"))
		b.pressed.connect(x[1]); alt.add_child(b)
	var vs := Button.new(); vs.text = "Verilerimi sil"; vs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; vs.custom_minimum_size = Vector2(0, 72); vs.add_theme_font_size_override("font_size", 18)
	Renk.dugme(vs, _kutu(Color("#ffffff"), 10), Color("#a3271c"))
	var vo := _kutu(Color("#ffffff"), 10); vo.draw_center = false; vo.border_color = Color("#a3271c"); vo.set_border_width_all(3)
	vs.add_theme_stylebox_override("focus", vo)   # beyaz düğmede odak görünsün
	vs.pressed.connect(mola.sil_sor); alt.add_child(vs)
	v.add_child(alt)
	var dugme := func(t: String, renk: String, f: Callable) -> Button:
		var b := Button.new(); b.text = t; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 21); Renk.dugme(b, _kutu(Color(renk), 12))
		b.add_theme_stylebox_override("disabled", _kutu(Color("#c9c2b3"), 12)); b.add_theme_color_override("font_disabled_color", Color("#4a4a4a"))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.pressed.connect(f); return b
	_ayar_alt = HBoxContainer.new(); _ayar_alt.add_theme_constant_override("separation", 10)
	_ayar_vazgec = dugme.call("Vazgeç", "#1f3b3c", func(): _ayar_geri_al(); ayar_goster(false))
	_ayar_kaydet = dugme.call("Değişiklikleri kaydet", "#e8772e", func(): ayar_goster(false))
	_ayar_alt.add_child(_ayar_vazgec); _ayar_alt.add_child(_ayar_kaydet); v.add_child(_ayar_alt)
	_ayar_soru = HBoxContainer.new(); _ayar_soru.add_theme_constant_override("separation", 10); _ayar_soru.visible = false
	var sl := Label.new(); sl.text = "Değişiklikler kaydedilsin mi?"; sl.add_theme_font_size_override("font_size", 19); sl.add_theme_color_override("font_color", Color("#1d2b2c"))
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _ayar_soru.add_child(sl)
	_ayar_soru.add_child(dugme.call("Kaydet", "#e8772e", func(): ayar_goster(false)))
	_ayar_soru.add_child(dugme.call("Kaydetmeden çık", "#1f3b3c", func(): _ayar_geri_al(); ayar_goster(false)))
	v.add_child(_ayar_soru)
	var imz := Label.new(); imz.text = "Bir Mr. Anduv! yapımıdır."; imz.add_theme_font_size_override("font_size", 15); imz.add_theme_color_override("font_color", Color("#4a5a5b"))
	v.add_child(imz)
	ayar_panel.add_child(v)
	ui.add_child(_kaydirmali(ayar_panel))
func _ayar_yaz() -> void:
	if _ayar_baslik: _ayar_baslik.text = "  " + ("Settings" if Dil.en else "Ayarlar")
	for x in _ayar_etiket:
		var i: int = x[0]
		var ad: String = Mola.SATIRLAR[i]
		if Dil.en: ad = {"Grafik": "Graphics", "Ekran ölçeği": "Screen scale", "Müzik": "Music", "Ses efektleri": "Sound effects", "Spiker": "Commentator", "İzleme": "Watch mode"}.get(ad, ad)
		var dg: String = mola.deger(i)
		var degisik: bool = dg != str(_ayar_ilk.get(i, dg))
		(x[1] as Label).text = ad + ":  " + dg + ("  •" if degisik else "")
		(x[1] as Label).add_theme_color_override("font_color", Color("#a34a10") if degisik else Color("#1d2b2c"))
	if _ayar_kaydet:
		_ayar_kaydet.disabled = not _ayar_degisti()
		_ayar_kaydet.text = "Save changes" if Dil.en else "Değişiklikleri kaydet"
		_ayar_vazgec.text = "Cancel" if Dil.en else "Vazgeç"
		var sc := _ayar_soru.get_children()
		(sc[0] as Label).text = "Save your changes?" if Dil.en else "Değişiklikler kaydedilsin mi?"
		(sc[1] as Button).text = "Save" if Dil.en else "Kaydet"
		(sc[2] as Button).text = "Leave without saving" if Dil.en else "Kaydetmeden çık"
func ayar_goster(v: bool) -> void:
	ayar_acik = v
	if v:
		_ayar_ilk.clear()
		for x in _ayar_etiket: _ayar_ilk[x[0]] = mola.deger(x[0])
		_ayar_soru.visible = false; _ayar_alt.visible = true
		_ayar_yaz()
	ayar_panel.visible = v and vr == null
	menu.visible = menu_acik and not v and not lig_acik and not (M != null and not M.demo)

func _kaydirmali(p: Control) -> Control:
	var sc := ScrollContainer.new(); sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var cc := CenterContainer.new(); cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p); sc.add_child(cc)
	sc.visible = p.visible
	p.visibility_changed.connect(func(): sc.visible = p.visible)
	_kaydiricilar.append(sc)
	return sc

func _canli_acik() -> bool: return lig_maci and not kupa_maci and M != null and not M.demo and lig.var_mi()
func _biz_skor() -> Array: return [int(M.T[0].score), int(M.T[1].score)]   # kullanıcı hep T[0]
func _canli_guncelle(dt: float) -> void:
	_canli_t -= dt
	if _canli_t > 0.0: return
	_canli_t = 1.0
	var ac := _canli_acik() and not menu_acik and _seremoni_t < 0.0 and _son_t < 0.0
	var t: String = lig.canli_serit(M.minute()) if ac else ""
	canli_serit.text = ("  " + t + "  ") if t != "" else ""
	canli_serit.visible = t != ""
	if t != "":   # dik telefonda ekrana sığmayan kısım "…" ile kesilir
		var gen := canli_serit.get_theme_font("font").get_string_size(canli_serit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0
		canli_serit.clip_text = true; canli_serit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		canli_serit.size = Vector2(minf(gen, get_viewport().get_visible_rect().size.x - 36.0), canli_serit.size.y)
func devre_karnesi_acik() -> bool:   # ikinci yarının ilk dakikasına kadar (devre arası sineması ve kulübe dahil)
	return M != null and not M.demo and int(M.half) == 2 and M.minute() <= 46
func _mola_ciz() -> void:
	mola_baslik.text = ("HALF-TIME" if Dil.en else "DEVRE ARASI") + "   ·   %s" % skor_yazi("-") if devre_karnesi_acik() else "MOLA   ·   %s   ·   %s'" % [skor_yazi("-"), M.min_label()]
	# oyuncular G149 tablosunda (_mola_oy); kartta yalnız takım morali ve takım konuşmasının etkisi kalır
	var kt := ""
	if devre_karnesi_acik():
		if int(M.moral) >= 0: kt += ("Team morale: %s\n" if Dil.en else "Takım morali: %s\n") % Lig.moral_adi(M.moral)
		if M.konus.has("devre"): kt += ("Team talk: %s\n" if Dil.en else "Takım konuşması: %s\n") % str(M.konus.devre)
	if _canli_acik():
		var sk := _biz_skor()
		var ct := lig.canli_metni(M.minute(), sk[0], sk[1])
		if ct != "": kt += ("\n" if kt != "" else "") + ct
	mola_karne.visible = kt != ""
	if kt != "": mola_karne.text = kt.strip_edges()
	for i in mola_dugmeler.size():
		mola_dugmeler[i].text = mola.satir_metni(i, i == mola_satir)
	if _mola_oy:
		var yeni := _devre_bb()
		if yeni != _mola_oy_metin: _mola_oy_metin = yeni; _mola_oy.text = yeni
		_mola_oy.visible = yeni != ""

var dil_dugme: Button

# ---------- yerleşim: dik telefon ekranında arayüz büyür, çentik / ana çubuk payı bırakılır ----------
var _tp: Control
var _bs_serit: HBoxContainer; var _bs_sol: ColorRect; var _bs_sag: ColorRect
var _bs_onceki := [0.0, 0.0]; var _baski := .5

# Canlı baskı şeridi: maçın akışı kaydındaki (G129) baskı birikiminin son ~20 sn'lik ortalaması; sol ev sahibi
func _baski_serit(dt: float) -> void:
	if _bs_serit == null: return
	var var_mi: bool = "akis" in M and not M.akis.is_empty()
	_bs_serit.visible = var_mi
	if not var_mi: return
	var top := [0.0, 0.0]
	for a in M.akis: top[0] += float(a.bs[0]); top[1] += float(a.bs[1])
	var d0: float = maxf(0.0, top[0] - _bs_onceki[0]); var d1: float = maxf(0.0, top[1] - _bs_onceki[1])
	_bs_onceki = top
	if d0 + d1 > 0.0001 and d0 + d1 < 5.0:
		_baski = lerpf(_baski, d0 / (d0 + d1), 1.0 - exp(-dt / 20.0))
	var ev: int = _y(0)
	var oran: float = _baski if ev == 0 else 1.0 - _baski
	_bs_sol.size_flags_stretch_ratio = maxf(.02, oran); _bs_sag.size_flags_stretch_ratio = maxf(.02, 1.0 - oran)
	_bs_sol.color = Color(str(M.T[_y(0)].kit.c1)); _bs_sag.color = Color(str(M.T[_y(1)].kit.c1))
var _imza: Control
# ---- CBM 4.28'den otomatik çapraz derç (G149, Emre 19 Ara 2026): anlatım, zaman çizgisi, canlı puan durumu, izleme, oyuncu tabloları ----
var _cizgi: Cizgi
var _yorum: Label
var _anl: Anlatim = null
var izle_kip := 0          # Mola.IZLEME: 0 kendim, 1 asistan tam maç, 2 asistan önemli anlar
var _canli: PanelContainer
var _canli_yazi: RichTextLabel
var _canli_sc: ScrollContainer
var _canli_dugme: Button
var canli_acik := true
var _ctab_t := 0.0
var _mola_oy: RichTextLabel
var _son_tablo: RichTextLabel
var _son_bb := ""          # son maçın oyuncu notları tablosu (BBCode); _son_bb_rapor hangi rapora ait olduğunu tutar
var _son_bb_rapor := ""
var _canli_el := -100000   # puan durumu parmakla en son ne zaman kaydırıldı (6 sn kendiliğinden kaymaz)
var _canli_once := {}       # maç başındaki sıralar: {takım: sıra}
var _mola_oy_metin := ""
var _canli_yer := {}
var _ak: Control
var _yardim_yazi: Label
var _yardim_ust_dugme: Button
var dikey := false

func _css() -> Dictionary:
	if _arg.has("css"):   # deneme: --css=430x932x59x34 (genişlik x yükseklik x üst pay x alt pay)
		var a: PackedStringArray = _arg.css.split("x")
		var d := {"w": float(a[0]), "h": float(a[1])}
		for i in range(2, a.size()): d[["t", "b", "l", "r"][i - 2]] = float(a[i])
		return d
	if not OS.has_feature("web"): return {}
	var j = JavaScriptBridge.eval("(function(){var d=document.getElementById('__gv');if(!d){d=document.createElement('div');d.id='__gv';d.style.cssText='position:fixed;left:0;top:0;width:0;height:0;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.appendChild(d)}var s=getComputedStyle(d);return JSON.stringify({w:innerWidth,h:innerHeight,t:parseFloat(s.paddingTop)||0,b:parseFloat(s.paddingBottom)||0,l:parseFloat(s.paddingLeft)||0,r:parseFloat(s.paddingRight)||0})})()", true)
	var r = JSON.parse_string(j) if j is String else null
	return r if r is Dictionary else {}

func _yerlesim() -> void:
	var w := get_tree().root
	var ps := Vector2(w.size)
	if ps.x < 2 or ps.y < 2: return
	var c := _css()
	var cw: float = c.get("w", ps.x)
	var ch: float = c.get("h", ps.y)
	dikey = ch > cw
	# dikeyde mantıksal genişlik ≈ CSS genişliğinin 1,45 katı: 18'lik yazı telefonda ~12 nokta okunur
	var f := 1280.0 / clampf(cw * 1.45, 600.0, 1280.0) if dikey else 720.0 / clampf(ch * 1.6, 600.0, 720.0)
	var tb := Vector2(w.content_scale_size) if w.content_scale_size.x > 0 else Vector2(1280, 720)   # Ekran ölçeği seçimi (800×600 vb.)
	# masaüstünde küçük pencere (ör. 960×600): en küçük yazı (13) 12 noktanın altına inmesin; mantıksal genişlik 1000'in altına düşmez
	if not dikey and ch >= 540 and olcek_goster():
		var nokta := minf(ps.x / tb.x, ps.y / tb.y) * f * cw / ps.x
		var hedef := minf(12.1 / 13.0, cw / 1000.0)
		if nokta < hedef: f *= hedef / nokta
	w.content_scale_factor = f
	var s0 := minf(ps.x / tb.x, ps.y / tb.y) * f
	var mantik := ps / s0
	var kucuk: bool = not dikey and mantik.x < 1100 and olcek_goster()
	var ust: float = float(c.get("t", 0.0)) * mantik.y / ch
	var alt: float = float(c.get("b", 0.0)) * mantik.y / ch
	var sol: float = float(c.get("l", 0.0)) * mantik.x / cw
	var sag: float = float(c.get("r", 0.0)) * mantik.x / cw
	var sag0 := sag
	if dok and dok.klasik and dokunmatik:     # klasik kumandada tabela ve imza iki yandaki panellerin içine kaçmasın
		var pg: float = dok.panel(mantik.x); sol += pg; sag += pg
	if _tp: _tp.position = Vector2(18 + sol, 16 + ust)
	if _imza:
		_imza.visible = not (dok and dok.klasik and dokunmatik)   # klasik kumandada imza sağ panelde zaten yazılı
		_imza.offset_right = -14 - sag; _imza.offset_left = _imza.offset_right - _imza.get_combined_minimum_size().x
		_imza.offset_top = 16 + ust; _imza.offset_bottom = _imza.offset_top + _imza.get_combined_minimum_size().y
	if _ak: _ak.offset_top = 110 + ust; _ak.offset_bottom = 260 + ust
	_canli_yer = {"ust": ust, "sol": sol, "sag": sag, "h": mantik.y}
	_canli_yerlestir()
	if _son_tablo: _son_tablo.custom_minimum_size.x = minf(mantik.x - 60 - sol - sag, 1100.0)
	if _tekrar_kutu: _tekrar_kutu.offset_top = 70 + ust; _tekrar_kutu.offset_bottom = 120 + ust
	if menu:
		var iki := not dikey and mantik.x >= 1000
		if _menu_kolon: _menu_kolon.vertical = not iki
		for x: Secici in [sec_sure, sec_zor, sec_kam]:
			if x: x.dar(kucuk)
		menu.custom_minimum_size.x = minf(1240.0 if iki else 800.0, mantik.x - 24)
	if mola_panel: mola_panel.custom_minimum_size.x = minf(760, mantik.x - 24)
	if ayar_panel: ayar_panel.custom_minimum_size.x = minf(760, mantik.x - 24)
	if duzen_ekran: duzen_ekran.yerlestir(mantik.x)
	if bilgi:   # dik ekranda tuş satırı sarılır, aşağıdan yukarı büyür
		bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if dikey else TextServer.AUTOWRAP_OFF
		bilgi.grow_vertical = Control.GROW_DIRECTION_BEGIN
		bilgi.offset_left = 18; bilgi.offset_right = mantik.x - 18 if dikey else 18.0; bilgi.offset_top = -7; bilgi.offset_bottom = -7
	if afis: afis.custom_minimum_size.x = minf(520, mantik.x - 24)
	if _yardim_yazi:
		# her yönde ekran genişliğine sarılır (uzun satır paneli ekrandan taşırıp düğmeleri dışarı itiyordu)
		_yardim_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_yardim_yazi.custom_minimum_size.x = minf(mantik.x - 60 - sol - sag, 1100.0)
	if dok: dok.ust = ust; dok.alt = alt; dok.sag = sag0; dok.queue_redraw()
	if lig_ekran: lig_ekran.dikey = dikey; lig_ekran.kucuk = kucuk; lig_ekran.ust = ust; if lig_ekran.visible: lig_ekran.yenile()
func _dil_yaz() -> void:
	if dil_dugme: dil_dugme.text = "Dil / Language: " + Dil.ad()
	if _ayar_dugme: _ayar_dugme.text = "Settings" if Dil.en else "Ayarlar"
	if ayar_acik: _ayar_yaz()

# Açılışta dil sorusu (Mr. Anduv! standardı 9: ilk ekranda sorulur, atlanmaz; ilk açılışta Türkçe öne seçili, sonra kayıtlı dil).
var _dil_perde: Control = null
const DIL_OTURUM_JS := "(function(){try{return sessionStorage.getItem('km3_dil_soruldu')||''}catch(e){return ''}})()"
func _dil_sor_gerek() -> bool:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('dil') || ''", true)
		if q is String and q != "": return false
		var o = JavaScriptBridge.eval(DIL_OTURUM_JS, true)
		if o is String and o == "1": return false
	return true
func _dil_sor() -> void:
	_dil_perde = ColorRect.new()
	(_dil_perde as ColorRect).color = Color(0.02, 0.04, 0.05, .78)
	_dil_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dil_perde.mouse_filter = Control.MOUSE_FILTER_STOP
	var orta := CenterContainer.new(); orta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dil_perde.add_child(orta)
	var p := PanelContainer.new()
	var ks := _kutu(Color("#24302f"), 14); ks.set_content_margin_all(26)
	ks.border_color = Color("#f3d35a"); ks.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", ks)
	orta.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var bas := Label.new(); bas.text = "Kaptan Mecit"; bas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bas.add_theme_font_size_override("font_size", 34); bas.add_theme_color_override("font_color", Color("#f3d35a"))
	bas.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var soru := Label.new(); soru.text = "Dil seçin  ·  Choose your language"; soru.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	soru.add_theme_font_size_override("font_size", 20); soru.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(bas); v.add_child(soru)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var ilk: Button = null
	for d in [["Türkçe", false, Color("#e07a2e"), Color("#ef8d42")], ["English", true, Color("#2c5d86"), Color("#3a72a0")]]:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size = Vector2(220, 64)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.add_theme_font_size_override("font_size", 24); Renk.dugme(b, _kutu(d[2], 12), Color.WHITE, d[3])
		var odak := _kutu(d[3], 12); odak.border_color = Color("#f3d35a"); odak.set_border_width_all(3)
		b.add_theme_stylebox_override("focus", odak)
		b.pressed.connect(_dil_secildi.bind(d[1]))
		h.add_child(b)
		if ilk == null or (Dil.secildi() and d[1] == Dil.en): ilk = b
	var imza := Label.new(); imza.text = "Bir Mr. Anduv! yapımıdır."; imza.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	imza.add_theme_font_size_override("font_size", 15); imza.add_theme_color_override("font_color", Color(1, 1, 1, .7))
	imza.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(imza)
	ui.add_child(_dil_perde)
	if ilk: ilk.grab_focus.call_deferred()    # ilk açılışta Türkçe, sonra kayıtlı dil öne seçili: Enter / Boşluk / A ile onaylanır

func _dil_secildi(ingilizce: bool) -> void:
	Dil.ayarla(ingilizce)    # kaydedilir (bir dahaki açılışta öne seçili gelir); Ayarlar'daki Dil / Language düğmesiyle de değişir
	if OS.has_feature("web"): JavaScriptBridge.eval("try{sessionStorage.setItem('km3_dil_soruldu','1')}catch(e){}", true)
	_dil_yaz()
	for s in [sec_lig, sec_ev, sec_dep, sec_dz, sec_sure, sec_zor, sec_kam, sec_zih]:
		if s: s.select(s.selected)
	if M: _tabela()
	if _dil_perde: _dil_perde.queue_free(); _dil_perde = null

func dil_degistir() -> void:
	Dil.ayarla(not Dil.en)
	_dil_yaz()
	# seçicilerdeki yazılar ve tabela yeniden çevrilsin
	for s in [sec_lig, sec_ev, sec_dep, sec_dz, sec_sure, sec_zor, sec_kam, sec_zih]:
		if s: s.select(s.selected)
	if M: _tabela()

# Arka plana geçince (bildirim, arama, kilit, pencere odak kaybı) maç kendiliğinden molaya girer (G128)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if M != null and not M.demo and not menu_acik and vr == null: menu_goster(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		geri_tusu()

# G158 Android geri tuşu (Testers Community, Tamga Yolu raporu, Ara 2026; CBM 4.29.11 karşılığı): geri tuşu oyunu sorusuz kapatmaz.
# Uygulama kabuğunda MainActivity window.mrGeri() sorar; KM3 sayfası bunu kendisi karşılar. Yerel Godot derlemesinde
# NOTIFICATION_WM_GO_BACK_REQUEST gelir (quit_on_go_back kapalı). Sıra: açık pencere kapanır → lig ekranında bir adım geri →
# maçta mola / moladan maça → ana menüde kabukta oyun seçimine (orada "Oyundan çıkılsın mı?" sorulur), kabuksuz "Oyundan çıkılsın mı?".
var _geri_cb = null
var _cikis_kutu: ConfirmationDialog = null
func _geri_tusu_kur() -> void:
	get_tree().quit_on_go_back = false
	if OS.has_feature("web"):
		_geri_cb = JavaScriptBridge.create_callback(func(_a): geri_tusu.call_deferred())
		JavaScriptBridge.get_interface("window").kmGeri = _geri_cb
		JavaScriptBridge.eval("window.mrGeri=function(){try{window.kmGeri()}catch(e){};return 'tamam'}", true)

func geri_tusu() -> String:   # ne yapıldığını döndürür (deneme için)
	if _cikis_kutu and _cikis_kutu.visible: _cikis_kutu.hide(); return "hayir"
	if mola.sil_acik: mola.sil_kapat(); return "sil"
	if yardim_acik: yardim_goster(false); return "yardim"
	if ayar_acik:   # değişiklik varsa önce sorar; soruda geri = Ayarlar'a dön
		if _ayar_soru.visible: _ayar_soru_kapat()
		else: ayar_kapat_iste()
		return "ayar"
	if duzen_ekran and duzen_ekran.visible: duzen_ekran.kapat(); return "duzen"
	if lig_ekran and lig_ekran.visible:
		if not lig_ekran.geri(): lig_goster(false)
		return "lig"
	if M != null and not M.demo:
		menu_goster(not menu_acik); return "mola" if menu_acik else "devam"
	if kabuk():
		JavaScriptBridge.eval("location.href='../index.html?sec=1'"); return "secim"
	_cikis_sor(); return "sor"

func _cikis_sor() -> void:
	if _cikis_kutu == null:
		_cikis_kutu = ConfirmationDialog.new()
		_cikis_kutu.confirmed.connect(func():
			if OS.has_feature("web"): JavaScriptBridge.eval("window.MrAndroid&&window.MrAndroid.cik()")
			else: get_tree().quit())
		add_child(_cikis_kutu)
	_cikis_kutu.title = "Kaptan Mecit"
	_cikis_kutu.dialog_text = "Exit the game?" if Dil.en else "Oyundan çıkılsın mı?"
	_cikis_kutu.ok_button_text = "Yes" if Dil.en else "Evet"
	_cikis_kutu.cancel_button_text = "No" if Dil.en else "Hayır"
	_cikis_kutu.popup_centered()
	_cikis_kutu.get_cancel_button().grab_focus()   # Hayır öne seçili

func mola_mi() -> bool: return M != null and not M.demo and menu_acik

func mola_bilgi(t: String) -> void:
	mola_mesaj.text = t
	if vr: vr.mola_bilgi(t)

func yardim_goster(v: bool, metin := "") -> void:
	yardim_acik = v
	yardim_metin = metin if v else ""
	if _yardim_yazi: _yardim_yazi.text = metin if metin != "" else Mola.YARDIM
	# maç sonu: oyuncu notları tablo olarak (iki takım); metindeki NOTLAR bölümü tabloya bırakılır
	var tablo_var: bool = v and metin != "" and metin == _son_bb_rapor and _son_bb != "" and vr == null
	if _son_tablo: _son_tablo.visible = tablo_var; _son_tablo.text = _son_bb if tablo_var else ""
	if tablo_var and _yardim_yazi:
		var kes := metin.find("\nNOTLAR · ") if metin.find("\nNOTLAR · ") > 0 else metin.find("\nRATINGS · ")
		if kes > 0: _yardim_yazi.text = metin.substr(0, kes)
	if _yardim_ust_dugme: _yardim_ust_dugme.text = "Devam  ›" if metin != "" else "Kapat  ×"
	if v and yardim_panel and yardim_panel.get_parent() and yardim_panel.get_parent().get_parent() is ScrollContainer:
		(yardim_panel.get_parent().get_parent() as ScrollContainer).scroll_vertical = 0
	for b in _yardim_dugmeler: b.visible = metin == ""
	yardim_panel.visible = v and vr == null
	if not v and _rapor_lig:
		# lig ekranından açılan maç raporu kapandı: lig ekranına dön
		_rapor_lig = false; lig_acik = true
		lig_ekran.visible = menu_acik and vr == null; lig_ekran.yenile()
		if vr: vr.lig_acildi(true)
		return
	# Nasıl oynanır açıkken arkadaki menü / mola paneli gizlenir
	var mol: bool = menu_acik and M != null and not M.demo
	menu.visible = menu_acik and not mol and not v
	mola_panel.visible = mol and vr == null and not v

func maci_birak() -> void:
	yardim_goster(false)
	if lig_maci:
		# lig / kupa maçı yarıda bırakıldı: oynanmamış sayılır, lig ekranına dönülür
		lig_maci = false
		_gosterim_kur()
		lig.mesaj = Lig._hb("Maç yarıda kaldı; yol maçı oynanmadı.", "Match abandoned; the road match was not played.") if yol_maci else ("Maç yarıda kaldı; kupa maçı oynanmadı." if kupa_maci else "Maç yarıda kaldı; hafta oynanmadı.")
		kupa_maci = false; yol_maci = false
		lig_goster(true); return
	var lg: Dictionary = veri.ligler[sec_lig.selected]
	_mac_kur(Taktik.kadro_kur(lg.takimlar[sec_ev.selected], lg.id, "", [], [], false), Taktik.kadro_kur(lg.takimlar[sec_dep.selected], lg.id, "", [], [], false), 4, 1, true)
	menu_goster(true)

func _secici(kap: Container, ad: String) -> Secici:
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new(); l.text = ad; l.add_theme_font_size_override("font_size", 14); l.add_theme_color_override("font_color", Color("#5b6466"))
	var o := Secici.new()
	v.add_child(l); v.add_child(o); kap.add_child(v)
	return o

func _zih() -> int: return (sec_zih.selected - 1) if sec_zih else 0

func _takimlari_doldur() -> void:
	var L: Array = veri.ligler[sec_lig.selected].takimlar
	for o in [sec_ev, sec_dep]:
		o.clear()
		for t in L: o.add_item("%s   ·   güç %d" % [t.ad, int(t.str)])
	sec_ev.select(0); sec_dep.select(1)

func basla() -> void:
	var L: Array = veri.ligler[sec_lig.selected].takimlar
	var a := sec_ev.selected; var b := sec_dep.selected
	if a == b: b = (b + 1) % L.size()
	menu_goster(false)
	var lig: String = veri.ligler[sec_lig.selected].id
	var dz: String = "" if sec_dz.selected <= 0 else sec_dz.metin()
	var ev := Taktik.kadro_kur(L[a], lig, dz, [], [], false)   # hızlı maç: kariyer gelişimi girmez
	ev["zih"] = _zih()
	var dep := Taktik.kadro_kur(L[b], lig, "", [], [], false)
	_mac_kur(ev, dep, SURELER[sec_sure.selected], sec_zor.selected, false)
	afis_goster(ev.dzAd + "  ·  " + ev.kisa, "rakip " + dep.kisa + " · " + dep.dzAd, 2.4)
	kam_mod = sec_kam.selected
	ses.baslat()
	_seremoni_baslat()

func menu_goster(v: bool) -> void:
	menu_acik = v
	if ayar_acik and ayar_panel: ayar_acik = false; ayar_panel.visible = false
	if v and spiker: spiker.sustur()
	if v and stad_muzik and M != null and not M.demo and not _mac_bitti_mi(): stad_muzik.sustur()
	var mol: bool = v and M != null and not M.demo
	if mol or not v: lig_acik = false
	menu.visible = v and not mol and not lig_acik
	lig_ekran.visible = v and lig_acik and vr == null
	mola_panel.visible = mol and vr == null
	if mol: mola_satir = 0; mola.cikan = 0; mola.giren = 0; mola_mesaj.text = "Oklar: satır ve değer  ·  Enter: seç  ·  M / Esc: maça dön"
	yardim_goster(false)

# takım → tribün tarafı / tabela sırası: lig maçında kullanıcı deplasmandaysa ev sahibi T[1]
func _y(t: int) -> int: return 1 - t if (M != null and M.kul_dep) else t

# tabela her zaman ev sahibi önce ("EV 1-0 DEP"), sıra ile kullanıcının T[0] olmasından bağımsız
func skor_yazi(ara := " - ") -> String:
	var a: Dictionary = M.T[_y(0)]; var b: Dictionary = M.T[_y(1)]
	return "%s %d%s%d %s" % [a.t.kisa, a.score, ara, b.score, b.t.kisa]

func _tabela() -> void:
	var a: Dictionary = M.T[_y(0)]; var b: Dictionary = M.T[_y(1)]
	tabela.text = "%s  %d - %d  %s" % [a.t.kisa, a.score, b.score, b.t.kisa]
	stad.skor(skor_yazi("-"))

func afis_gorunur() -> bool: return afis.visible

func afis_goster(ust: String, alt, sure: float) -> void:
	if _arg.has("temiz"): return     # mağaza görüntüsü: afiş yok
	afis_ust.text = ust; afis_alt.text = str(alt) if alt != null else ""
	afis_alt.visible = afis_alt.text != ""
	afis.visible = true; _afis_t = sure

static func _kutu(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c
	s.set_corner_radius_all(r); s.set_content_margin_all(12)
	return s

const TOP_SHADER := """
shader_type spatial;
varying vec3 n;
void vertex(){ n = normalize(VERTEX); }
void fragment(){
	// klasik top: 12 siyah beşgen (ikosahedron köşeleri)
	float t = 1.618034;
	vec3 v[12] = vec3[](vec3(-1,t,0),vec3(1,t,0),vec3(-1,-t,0),vec3(1,-t,0),vec3(0,-1,t),vec3(0,1,t),vec3(0,-1,-t),vec3(0,1,-t),vec3(t,0,-1),vec3(t,0,1),vec3(-t,0,-1),vec3(-t,0,1));
	float m = 0.0;
	for (int i = 0; i < 12; i++) m = max(m, dot(n, normalize(v[i])));
	vec3 c = m > 0.93 ? vec3(0.02) : vec3(0.9);
	if (m > 0.915 && m < 0.93) c = vec3(0.5);
	ALBEDO = c; ROUGHNESS = 0.45;
}
"""

# ---------- lig modu ----------
var duzen_ekran: DuzenEkran
var _menu_kolon: BoxContainer
func duzen_ac() -> void:
	menu.visible = false
	duzen_ekran.ac()

# kariyerler: ana menüden açılınca önce KARİYERLER ekranı (devam et / yeni kariyer / yükle; motor/kariyer.gd)
func lig_goster(v: bool, kariyerler := false) -> void:
	lig.onay_birak()
	if v and kariyerler: lig.kur_lig = sec_lig.selected; lig.kur_takim = sec_ev.selected   # boş yuvada yeni kariyer ana menüdeki seçimle kurulur
	elif v and not lig.var_mi(): lig.kur_lig = sec_lig.selected; lig.kur_takim = sec_ev.selected
	if v and str(lig.veri.ligler[lig.kur_lig].id) == "mt":
		# milli takım seçiliyse: Milletler Kupası o takımla açılır (milli takımların ligi yok)
		var mt_id := str(lig.veri.ligler[lig.kur_lig].takimlar[lig.kur_takim].id)
		lig.kur_lig = 0; lig.kur_takim = 0
		if not lig.kupa_var():
			for k in Lig.KUPALAR.size():
				if Lig.KUPALAR[k].id == "mil":
					lig.kur_kupa = k; lig.kip = "kupa"
					var KK: Array = lig.kupa_katilim("mil")
					for j in KK.size():
						if str(KK[j][1]) == mt_id: lig.kur_kupa_takim = j
	if v: lig.diz = "" if sec_dz.selected <= 0 else sec_dz.metin()
	if v and kariyerler and lig.yuva_var(): lig.secim_ac()
	elif not v: lig.secim = false
	if v:
		lig_ekran.satir = 0
		if lig.gorunum == "tablo": lig_ekran.sekme = "ana"   # lig ekranı menüyle açılır (PES gibi)
		lig_ekran._ozel = ""; lig_ekran._klavye = _kol_son and vr == null
		lig_ekran.yenile()
	else: lig.mesaj = ""
	lig_acik = v
	menu_goster(true)
	if vr: vr.lig_acildi(v)

func lig_kay(i: int, yon: int) -> void:
	lig.kay(i, yon); lig_ekran.yenile()

func lig_bas(i: int) -> void:
	var ad: String = lig.satirlar()[i]
	var r := lig.bas(i)
	if r == "mac": lig_mac_basla()
	elif r == "menu": lig_goster(false)
	elif r == "rapor": rapor_goster()
	elif r == "kupa_mac": kupa_mac_basla()
	elif r == "yol_mac": yol_mac_basla()
	elif r == "ara": _ara_sor()
	elif r == "tam_al" or r == "tam_geri": _tam_islem(r == "tam_al")
	else:
		# satır sayısı değişince seçim aynı düğmede kalır (araya satır girince başka işe kaymasın)
		var yeni := lig.satirlar().find(ad)
		lig_ekran.satir = yeni if yeni >= 0 else mini(lig_ekran.satir, lig.satirlar().size() - 1)
		lig_ekran.yenile()

# G65 arama: web'de (telefon uygulaması dahil) cihazın kendi giriş kutusu, masaüstünde küçük bir pencere; VR'de klavye yok
func _ara_sor() -> void:
	if vr:
		lig.mesaj = Lig._hb("Arama telefonda ve bilgisayarda; VR'de klavye yok.", "Search works on phone and desktop; there is no keyboard in VR."); lig_ekran.yenile(); return
	var bas := Lig._hb("Oyuncu, kulüp, lig ya da ülke ara (ör. “ist sar”, “sf ka”):", "Search a player, club, league or country (e.g. “ist sar”, “st ka”):")
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("(function(){var r=prompt(" + JSON.stringify(bas) + ", " + JSON.stringify(lig.ara_q) + ");return r===null?'\\u0000':r})()", true)
		var q := str(r)
		if q != String.chr(0): lig.ara(q)
		lig_ekran.yenile(); return
	var dl := AcceptDialog.new(); dl.title = Lig._hb("Ara", "Search"); dl.dialog_text = bas
	var le := LineEdit.new(); le.text = lig.ara_q; le.custom_minimum_size = Vector2(420, 40); dl.add_child(le); dl.register_text_enter(le)
	dl.confirmed.connect(func(): lig.ara(le.text); lig_ekran.yenile(); dl.queue_free())
	dl.canceled.connect(func(): dl.queue_free())
	dl.window_input.connect(func(e): if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B: dl.queue_free())
	add_child(dl); dl.popup_centered(); le.grab_focus()

# Tam Sürüm: satın al / geri yükle (Meta'da ödeme penceresi açılır; sonuç gelince lig ekranı ve VR paneli tazelenir)
func _tam_islem(al: bool) -> void:
	if TamSurum.mesgul: return
	lig.mesaj = "Mağazaya bağlanılıyor…"; lig_ekran.yenile()
	var m: String = (await TamSurum.satin_al()) if al else (await TamSurum.geri_yukle())
	lig.mesaj = m
	lig_ekran.satir = 0 if TamSurum.alindi else mini(lig_ekran.satir, lig.satirlar().size() - 1)
	if lig_acik: lig_ekran.yenile()

func lig_mac_basla() -> void:
	var mc := lig.sonraki_mac()
	if mc.is_empty(): return
	var lg := lig.lig_veri()
	var biz := lig.biz()
	var rk: int = int(mc[1]) if int(mc[0]) == biz else int(mc[0])
	var dz: String = "" if sec_dz.selected <= 0 else sec_dz.metin()
	# maç motorunda kullanıcı her zaman T[0]; sonuç Lig'de doğru ev/deplasman tarafına yazılır
	var ev := Taktik.kadro_kur(lg.takimlar[biz], lg.id, dz, lig.kadro_haric(), lig.kadro_ek())   # 0.19.0 satılanlar yok; 0.18.0 transferler; cezalı ve sakat oyuncular kadroda yok; A takıma alınan gençler var (0.17.0)
	ev["zih"] = _zih()
	ev["moral"] = mini(99, lig.moral() + lig.prim_moral() + lig.kamp_moral())   # 0.24.0: kamp uyumu ilk haftalarda   # 0.16.0: galibiyet primi oyuncuları kamçılar
	ev["zin"] = lig.zindelik_3b()   # 0.14.0: antrenman zindeliği → oyuncularımızın başlangıç kondisyonu
	var dep := lig.kulup_kadro(rk)   # 0.18.0: bize sattığı oyuncular rakipte oynamaz
	lig_acik = false; lig_maci = true; _lig_bitis = 0.0
	lig.canli_hazirla()   # öbür maçların sonuçları ve gol dakikaları (canlı skor / canlı puan durumu)
	menu_goster(false)
	_mac_kur(ev, dep, SURELER[sec_sure.selected], sec_zor.selected, false, int(mc[0]) != biz)
	afis_goster("HAFTA %d  ·  %s" % [int(lig.d.hafta) + 1, "İÇ SAHA" if int(mc[0]) == biz else "DEPLASMAN"], (ev.kisa + " - " + dep.kisa) if int(mc[0]) == biz else (dep.kisa + " - " + ev.kisa), 2.4)
	kam_mod = sec_kam.selected
	ses.baslat()
	_seremoni_baslat()

# kupa maçı: kullanıcı her zaman T[0] (tarafsız saha)
func kupa_mac_basla() -> void:
	var m = lig.kupa_benim_mac()
	if m == null: return
	var ben: Array = lig.kupa.ben; var rk: Array = m.b if Lig._ayni(m.a, ben) else m.a
	var dz: String = "" if sec_dz.selected <= 0 else sec_dz.metin()
	var ev := Taktik.kadro_kur(lig.kupa_takim(ben), str(ben[0]), dz, [], [], false)   # kupa ayrı mod: kariyer gelişimi girmez
	ev["zih"] = _zih()
	var dep := Taktik.kadro_kur(lig.kupa_takim(rk), str(rk[0]), "", [], [], false)
	lig_acik = false; lig_maci = true; kupa_maci = true; _lig_bitis = 0.0
	menu_goster(false)
	_mac_kur(ev, dep, SURELER[sec_sure.selected], sec_zor.selected, false, false)
	afis_goster(lig.kupa_tanim(lig.kupa.id).ad + "  ·  " + lig.kupa_tur_adi(int(lig.kupa.tur)), ev.kisa + " - " + dep.kisa, 2.4)
	kam_mod = sec_kam.selected
	ses.baslat()
	_seremoni_baslat()

# 1923 Yolu maçı (motor/yol.gd): kullanıcı T[0], tarafsız saha; zorluk yolun yerine göre (Kolay → Orta → Zor), kariyer gelişimi girmez
func yol_mac_basla() -> void:
	if not lig.yol_var() or lig.yol_bitti(): return
	var ben: Array = lig.yol.ben; var rk: Array = lig.yol_rakip()
	var dz: String = "" if sec_dz.selected <= 0 else sec_dz.metin()
	var ev := Taktik.kadro_kur(lig.kupa_takim(ben), str(ben[0]), dz, [], [], false)
	ev["zih"] = _zih()
	var dep := Taktik.kadro_kur(lig.kupa_takim(rk), str(rk[0]), "", [], [], false)
	lig_acik = false; lig_maci = true; kupa_maci = true; yol_maci = true; _lig_bitis = 0.0
	menu_goster(false)
	_mac_kur(ev, dep, SURELER[sec_sure.selected], Yol.zorluk(int(lig.yol.i)), false, false)
	afis_goster(Lig._hb("1923 YOLU", "1923 ROAD") + "  ·  " + Yol.mac_adi(int(lig.yol.i)), ev.kisa + " - " + dep.kisa, 2.4)
	kam_mod = sec_kam.selected
	ses.baslat()
	_seremoni_baslat()

# ---------- puan ver · arkadaşına öner · bize yaz (bütün oyunlarda standart) ----------
func kabuk() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('kabuk') || ''", true)) == "1"

const PAY_METIN := "Kaptan Mecit: üç boyutlu stadyumda futbol. Dört kıtada 28 lig, kupalar, lig modu. Bir maç yapalım mı?"
func puan_ver() -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("try{var R=window.Capacitor&&Capacitor.Plugins&&Capacitor.Plugins.InAppReview;if(R&&R.requestReview)R.requestReview()}catch(e){}")

func paylas() -> void:
	var metin := Dil.cevir(PAY_METIN)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""(function(t){var ios=window.Capacitor&&Capacitor.getPlatform&&Capacitor.getPlatform()==='ios';
			var u=ios?'https://apps.apple.com/search?term=Kaptan%20Mecit':(window.Capacitor&&Capacitor.getPlatform&&Capacitor.getPlatform()==='android'?'https://play.google.com/store/apps/details?id=com.anduv.kaptanmecit':'https://emreanduv.github.io/kaptan-mecit-3/');
			var P=window.Capacitor&&Capacitor.Plugins&&Capacitor.Plugins.Share;
			var kopya=function(){try{navigator.clipboard.writeText(t+' '+u)}catch(e){}};
			try{if(P&&P.share){P.share({title:'Kaptan Mecit',text:t,url:u}).catch(kopya);return}if(navigator.share){navigator.share({title:'Kaptan Mecit',text:t,url:u}).catch(kopya);return}}catch(e){}
			kopya()})(""" + JSON.stringify(metin) + ")")
		afis_goster("Arkadaşına öner", "Paylaşım açıldı ya da bağlantı kopyalandı", 3.0)
	else:
		DisplayServer.clipboard_set(metin + " https://emreanduv.github.io/kaptan-mecit-3/")
		afis_goster("Arkadaşına öner", "Bağlantı panoya kopyalandı", 3.0)

func bize_yaz() -> void:
	var surum: String = str(load("res://vr/vr.gd").SURUM)
	var url: String = "mailto:emreanduvart@gmail.com?subject=" + ("Kaptan Mecit – Görüş ve öneri (" + surum + ", " + OS.get_name() + ")").uri_encode() + "&body=" + ("Merhaba, oyunla ilgili görüşüm:\n\n\n— " + OS.get_name() + (" · lig: " + lig.lig_veri().ad if lig.var_mi() else "")).uri_encode()
	if OS.has_feature("web"): JavaScriptBridge.eval("location.href=" + JSON.stringify(url))
	else: OS.shell_open(url)

func _hizli_bitir() -> void:
	_lig_bitis = 0.0
	var e: int = 1 if M.kul_dep else 0
	var skor: String = M.T[e].t.kisa + " " + str(M.T[e].score) + " - " + str(M.T[1 - e].score) + " " + M.T[1 - e].t.kisa
	son_rapor = M.rapor_metni(e); lig.son_rapor = ""
	_son_bb_kaydet()
	maci_birak()
	if vr: vr.mola_bilgi("MAÇ SONU  ·  " + skor)
	afis_goster("MAÇ SONU", skor, 5.0)
	rapor_goster()

# maç raporu: Nasıl oynanır panelinde (ekran) / menü panelinde (VR); lig ekranından açılırsa kapanınca oraya dönülür
func rapor_goster() -> void:
	if son_rapor == "": return
	if lig_acik:
		_rapor_lig = true; lig_acik = false; lig_ekran.visible = false
		if vr: vr.lig_acildi(false)
	menu.visible = false
	yardim_goster(true, son_rapor)

func _lig_bitir() -> void:
	if not lig_maci: return
	lig_maci = false
	if yol_maci:
		yol_maci = false; kupa_maci = false
		son_rapor = M.rapor_metni(0); lig.son_rapor = son_rapor
		_son_bb_kaydet()
		lig.mesaj = lig.yol_sonuc(M.T[0].score, M.T[1].score)
		_gosterim_kur()
		lig_goster(true)
		rapor_goster()
		return
	if kupa_maci:
		kupa_maci = false
		son_rapor = M.rapor_metni(0); lig.son_rapor = son_rapor
		_son_bb_kaydet()
		lig.mesaj = lig.kupa_sonuc(M.T[0].score, M.T[1].score, M.events, M.rapor().oy.filter(func(o): return int(o.team) == 0))
		if lig.kupa_kazandi(): lig.mesaj = "ŞAMPİYONSUN!  " + lig.kupa_tanim(lig.kupa.id).ad
		_gosterim_kur()
		lig_goster(true)
		rapor_goster()
		return
	son_rapor = M.rapor_metni(1 if M.kul_dep else 0); lig.son_rapor = son_rapor
	_son_bb_kaydet()
	lig.kullanici_sonuc(M.T[0].score, M.T[1].score, M.events, M.rapor().oy.filter(func(o): return int(o.team) == 0), M.kartlar.filter(func(k): return int(k[0]) == 0),
		M.sakatlar.filter(func(k): return int(k[0]) == 0).map(func(k): return str(k[1])), [M.ist.xg[0], M.ist.xg[1]])
	_gosterim_kur()
	lig_goster(true)
	rapor_goster()

func _gosterim_kur() -> void:
	var lg: Dictionary = lig.lig_veri() if lig.var_mi() else veri.ligler[sec_lig.selected]
	var L: Array = lg.takimlar
	var a := randi() % L.size(); var b := (a + 1 + randi() % (L.size() - 1)) % L.size()
	_mac_kur(Taktik.kadro_kur(L[a], lg.id, "", [], [], false), Taktik.kadro_kur(L[b], lg.id, "", [], [], false), 4, 1, true)   # gösterim: kariyer gelişimi girmez

# ---------- web: ekran kartı yoklaması ----------
# Godot uyumluluk çizicisi MSAA + parıltıda çok örnekli RGBA16F tampon ister. Bazı tarayıcı/ekran
# kartı ikilileri (yazılım çizici, eski sürücü, gömülü tarayıcı) bunu reddeder ve maç açılınca
# çizim çöker. Açılışta küçük bir WebGL2 tuvalinde aynı tamponu kurup sınarız; olmazsa hafif çizim.
func _web_gpu_tam() -> bool:
	var js := """(function(){try{
var c=document.createElement('canvas');var g=c.getContext('webgl2');if(!g)return 0;
var ok=function(fmt,s){var fb=g.createFramebuffer(),rb=g.createRenderbuffer();g.bindFramebuffer(g.FRAMEBUFFER,fb);g.bindRenderbuffer(g.RENDERBUFFER,rb);
if(s>0)g.renderbufferStorageMultisample(g.RENDERBUFFER,Math.min(s,g.getParameter(g.MAX_SAMPLES)),fmt,64,64);else g.renderbufferStorage(g.RENDERBUFFER,fmt,64,64);
g.framebufferRenderbuffer(g.FRAMEBUFFER,g.COLOR_ATTACHMENT0,g.RENDERBUFFER,rb);var st=g.checkFramebufferStatus(g.FRAMEBUFFER);
g.bindFramebuffer(g.FRAMEBUFFER,null);g.deleteFramebuffer(fb);g.deleteRenderbuffer(rb);return st===g.FRAMEBUFFER_COMPLETE&&g.getError()===0;};
if(!g.getExtension('EXT_color_buffer_float'))return 0;
var d=g.getExtension('WEBGL_debug_renderer_info');var r=d?String(g.getParameter(d.UNMASKED_RENDERER_WEBGL)):'';
if(/swiftshader|llvmpipe|software|basic render/i.test(r))return 0;
var t=ok(g.RGBA16F,2)&&ok(g.RGBA16F,0)&&ok(g.RGBA8,2);
var l=g.getExtension('WEBGL_lose_context');if(l)l.loseContext();return t?1:0;
}catch(e){return 0;}})()"""
	var r = JavaScriptBridge.eval(js, true)
	return int(r) == 1

# G152 (Emre, 21 Ara 2026): Ayarlar › Grafik: Otomatik / Düşük / Orta / Yüksek (molada "Grafik" satırı). Web'de ortak ayar
# (grafik-ayar.js, localStorage mranduv_grafik): piksel oranı sınırını sayfa çekirdeği koyar, burada 3B çözünürlük, MSAA ve gölge.
# Otomatik cihaza bakar (telefon / zayıf ekran kartı hafif başlar). Yerelde seçim km3-ayar.cfg'de. Quest kendi ayarını kullanır.
const GRAFIK := ["oto", "dusuk", "orta", "yuksek"]
var grafik_sec := "oto"
var _hafif_ilk := false
func _grafik_seviye() -> String:
	if grafik_sec != "oto": return grafik_sec
	if OS.has_feature("web"):
		var r = JavaScriptBridge.eval("(function(){try{return window.GrafikAyar?GrafikAyar.seviye():''}catch(e){return ''}})()", true)
		if str(r) in ["dusuk", "orta", "yuksek"]: return str(r)
	return "orta" if _hafif_ilk else "yuksek"
# ---------- Ekran ölçeği (PC; CBM 4.29.10 src/ui/ayarlar.js karşılığı) ----------
# Büyük ekranda yazılar küçük kalmasın: oyun seçilen çözünürlükteymiş gibi ölçeklenir (FM'deki 800×600 gibi). Otomatik,
# projenin taban ölçüsü 1280×720 (şimdiki görünüm). Arayüz canvas_items ile ölçeklenir, 3B sahne ekranın kendi çözünürlüğünde
# çizilir. Telefonda ve VR'da gösterilmez.
const OLCEK := ["oto", "1600x900", "1366x768", "1280x720", "1024x768", "800x600"]
var olcek_sec := "oto"
func olcek_goster() -> bool:
	if vr != null or _arg.has("mobil"): return false
	if OS.has_feature("web"): return not mobil_web
	return OS.has_feature("pc")
func _mola_sira() -> Array:
	var sr: Array = Mola.SIRA.duplicate()
	sr.insert(sr.find(15) + 1, 16)   # G160 Arkadaşına öner (yalnız düz ekran)
	if not olcek_goster(): sr.erase(15)
	return sr
func olcek_ad() -> String:
	if olcek_sec == "oto": return ("Auto" if Dil.en else "Otomatik") + " (1280×720)"
	return olcek_sec.replace("x", "×")
func olcek_ayarla(d: int) -> void:
	olcek_sec = OLCEK[posmod(OLCEK.find(olcek_sec) + d, OLCEK.size())]
	var c := ConfigFile.new(); c.load(Mola.AYAR); c.set_value("ekran", "olcek", olcek_sec); c.save(Mola.AYAR)
	olcek_uygula(false)
func olcek_uygula(oku := true) -> void:
	if oku:
		var c := ConfigFile.new()
		if c.load(Mola.AYAR) == OK: olcek_sec = str(c.get_value("ekran", "olcek", olcek_sec))
		if not olcek_sec in OLCEK: olcek_sec = "oto"
	if not olcek_goster(): return
	var t := "1280x720" if olcek_sec == "oto" else olcek_sec
	get_window().content_scale_size = Vector2i(int(t.get_slice("x", 0)), int(t.get_slice("x", 1)))
	_yerlesim()

func grafik_ad() -> String:
	var ad := {"oto": ["Otomatik", "Auto"], "dusuk": ["Düşük", "Low"], "orta": ["Orta", "Medium"], "yuksek": ["Yüksek", "High"]}
	var i := 1 if Dil.en else 0
	var t: String = ad[grafik_sec][i]
	if grafik_sec == "oto": t += " (" + str(ad[_grafik_seviye()][i]) + ")"
	return t
func grafik_ayarla(d: int) -> void:
	grafik_sec = GRAFIK[posmod(GRAFIK.find(grafik_sec) + d, GRAFIK.size())]
	var c := ConfigFile.new(); c.load(Mola.AYAR); c.set_value("grafik", "secim", grafik_sec); c.save(Mola.AYAR)
	grafik_web()
	grafik_uygula(false)
func grafik_web() -> void:   # sayfadaki ortak ayar
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(v){try{if(window.GrafikAyar)GrafikAyar.ayarla(v);else localStorage.setItem('mranduv_grafik',v)}catch(e){}})('%s')" % grafik_sec)
func grafik_uygula(oku := true) -> void:
	if oku:
		var c := ConfigFile.new()
		if c.load(Mola.AYAR) == OK: grafik_sec = str(c.get_value("grafik", "secim", grafik_sec))
		if OS.has_feature("web"):   # başka bir Mr. Anduv! sayfasında seçilmiş ortak ayar öncelikli
			var r = JavaScriptBridge.eval("(function(){try{return window.GrafikAyar?GrafikAyar.secim():(localStorage.getItem('mranduv_grafik')||'')}catch(e){return ''}})()", true)
			if str(r) in GRAFIK: grafik_sec = str(r)
	if vr: return
	var vp := get_viewport()
	match _grafik_seviye():
		"dusuk":
			vp.scaling_3d_scale = .55; vp.msaa_3d = Viewport.MSAA_DISABLED
			if gunes: gunes.shadow_enabled = false
		"orta":
			vp.scaling_3d_scale = .65 if _hafif_ilk else 1.0; vp.msaa_3d = Viewport.MSAA_DISABLED
			if gunes: gunes.shadow_enabled = not _hafif_ilk
		"yuksek":
			vp.scaling_3d_scale = 1.0
			if not OS.has_feature("web") or _web_gpu_tam(): vp.msaa_3d = Viewport.MSAA_2X
			if gunes: gunes.shadow_enabled = true
