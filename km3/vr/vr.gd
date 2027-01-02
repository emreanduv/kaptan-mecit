# Kaptan Mecit 3 — VR (Meta Quest, OpenXR): mide bulandırmayan düzen.
# Kamera hiçbir zaman kendiliğinden hareket etmez: oyuncu sabit koltuklardan birinde oturur, başını çevirerek izler.
# Koltuk değişimi kısa bir kararmayla olur (yapay yürüme/dönme yok). Maket koltuğunda stadyum masanın üstünde küçülür.
extends Node3D
class_name VR

const KOLTUKLAR := ["Maket", "Saha kenarı", "TV", "Dinamik", "Tele", "Stadyum"]
const MAKET_OLCEK := 1.0 / 70.0

var ana: Node3D
var arayuz: Node            # ana'nın CanvasLayer'ı (menü + tabela) burada bir panele çizilir
var xr: XRInterface
var koken: XROrigin3D
var kafa: XRCamera3D
var sol: XRController3D
var sag: XRController3D
var karart: MeshInstance3D
var _karart_mat: StandardMaterial3D
var masa: Node3D
var koltuk := 2
var _dinamik_yon := 0.0
var _gecis := false
var _cubuk_bekle := 0.0
var _imlec := Vector2(-1, -1)
var _tetik_onceki := false
var _afis_t := 0.0
var _takip_t := 1.0

static func baslat(ana_dugum: Node3D, sahte := false) -> VR:
	var x := XRServer.find_interface("OpenXR")
	if not sahte and (x == null or not x.is_initialized()): return null
	var v := VR.new()
	v.ana = ana_dugum
	v.xr = x
	ana_dugum.add_child(v)
	v._kur()
	return v

func _kur() -> void:
	var vp := get_viewport()
	vp.use_xr = xr != null and xr.is_initialized()
	vp.msaa_3d = Viewport.MSAA_2X
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# OpenXRInterface türüne adıyla bağlanmıyoruz: web derlemesinde OpenXR modülü yok, tür adı ana.gd'yi derletmezdi
	if xr != null and xr.get_class() == "OpenXRInterface":
		xr.set("foveation_level", 3)
		xr.set("foveation_dynamic", true)
		var hz: Array = Array(xr.call("get_available_display_refresh_rates"))
		if hz.has(72.0): xr.set("display_refresh_rate", 72.0)
		# yaşam döngüsü: sistem menüsü açılınca / gözlük çıkarılınca oyun durur, sistem kapatınca temiz çıkılır
		xr.connect("session_visible", _odak_kayip)
		xr.connect("session_focussed", _odak_geldi)
		for sinyal in ["session_stopping", "session_loss_pending", "instance_exiting"]:
			if xr.has_signal(sinyal): xr.connect(sinyal, _cik)
		if xr.has_signal("pose_recentered"): xr.connect("pose_recentered", _ortala)
	koken = XROrigin3D.new(); add_child(koken)
	kafa = XRCamera3D.new(); kafa.near = .05; kafa.far = 900; koken.add_child(kafa)
	kafa.current = true
	if not vp.use_xr: kafa.position = Vector3(0, 1.2, 0)   # masaüstü denemesi: oturan göz yüksekliği
	sol = XRController3D.new(); sol.tracker = "left_hand"; koken.add_child(sol)
	sag = XRController3D.new(); sag.tracker = "right_hand"; sag.pose = "aim"; koken.add_child(sag)
	for c in [sol, sag]:
		var el := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.04, .03, .12)
		el.mesh = bm; el.material_override = _duz(Color("#1f3b3c")); c.add_child(el)
	_lazer_kur()
	sag.button_pressed.connect(_sag_bas)
	sag.button_released.connect(_sag_birak)
	sol.button_pressed.connect(_sol_bas)
	# kararma perdesi (kafaya bağlı)
	karart = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); karart.mesh = q
	_karart_mat = StandardMaterial3D.new(); _karart_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_karart_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _karart_mat.albedo_color = Color(0, 0, 0, 0)
	_karart_mat.no_depth_test = true; _karart_mat.render_priority = 100
	karart.material_override = _karart_mat; karart.position = Vector3(0, 0, -.1); karart.visible = false
	kafa.add_child(karart)
	# menü ve afiş: doğrudan 3B yazı (Label3D) — panel dokusuna, lazere ya da açılır pencereye bağlı değil
	_menu3d_kur()
	ana.ui.visible = false   # 2B arayüz gözlükte çizilmez; menü ve afiş 3B
	# maket masası
	masa = Node3D.new(); add_child(masa)
	var tm := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 1.45; cy.bottom_radius = 1.45; cy.height = .06
	tm.mesh = cy; tm.material_override = _std(Color("#3a2a1e"), .6); tm.position = Vector3(0, .74, -1.55); masa.add_child(tm)
	var ay := MeshInstance3D.new(); var ac := CylinderMesh.new(); ac.top_radius = .12; ac.bottom_radius = .3; ac.height = .72
	ay.mesh = ac; ay.material_override = _std(Color("#2a1e16"), .7); ay.position = Vector3(0, .36, -1.55); masa.add_child(ay)
	ana.bilgi.text = "Menü: lazerle seç, tetikle bas · A: maça başla   ·   Maçta: sol çubuk koş (baktığın yöne) · Sağ tetik / A: pas · B / sağ kavrama: şut · kay · Sağ çubuk sola/sağa ya da sol X: koltuk · Sol menü / Y: menü"
	ana.sec_kam.clear()
	for k in KOLTUKLAR: ana.sec_kam.add_item(k)
	ana.sec_kam.item_selected.connect(func(i): koltuga_gec(i))
	koltuga_gec(ana.vr_koltuk, true)
	ana.sec_kam.select(koltuk)
	menu3d_yerlestir()

static func _duz(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c
	return m
static func _std(c: Color, r: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r
	return m

# ---------- koltuklar ----------
func _koltuk_yeri(i: int) -> Array:
	# [konum (gerçek boy dünya), bakılacak nokta]
	var M = ana.M
	var yon := 1.0 if (M == null or M.goal_y_of(0) == 0.0) else -1.0   # ev sahibi -Z'ye (y=0) hücum ediyorsa +1
	match i:
		1: return [Vector3(36.0, 0, 0), Vector3(0, 0, 0)]
		2: return [Vector3(53.0, 18.0, 0), Vector3(0, 0, 0)]
		3: return [Vector3(0, 13.0, yon * 68.0), Vector3(0, 0, -yon * 10.0)]
		4: return [Vector3(46.0, 21.0, 66.0), Vector3(0, 0, 8.0)]
		5: return [Vector3(62.5, 13.6, -14.0), Vector3(0, 0, -6.0)]
	return [Vector3.ZERO, Vector3(0, 0, -1)]

func koltuga_gec(i: int, hemen := false) -> void:
	if _gecis and not hemen: return
	i = posmod(i, KOLTUKLAR.size())
	if hemen:
		_uygula(i); return
	_gecis = true
	karart.visible = true
	var tw := create_tween()
	tw.tween_property(_karart_mat, "albedo_color:a", 1.0, .22)
	tw.tween_callback(_uygula.bind(i))
	tw.tween_interval(.08)
	tw.tween_property(_karart_mat, "albedo_color:a", 0.0, .28)
	tw.tween_callback(func(): karart.visible = false; _gecis = false)

func _uygula(i: int) -> void:
	koltuk = i
	ana.set("vr_koltuk", i)
	var dunya: Node3D = ana.dunya
	var isik: DirectionalLight3D = ana.gunes
	if i == 0:
		dunya.scale = Vector3.ONE * MAKET_OLCEK
		dunya.position = Vector3(0, .78, -1.55)
		masa.visible = true
		koken.global_transform = Transform3D.IDENTITY
		isik.directional_shadow_max_distance = 5.0
	else:
		dunya.scale = Vector3.ONE; dunya.position = Vector3.ZERO
		masa.visible = false
		var k := _koltuk_yeri(i)
		var poz: Vector3 = k[0]; var bak: Vector3 = k[1]
		var ileri := Vector3(bak.x - poz.x, 0, bak.z - poz.z).normalized()
		koken.global_transform = Transform3D(Basis.looking_at(ileri, Vector3.UP), poz)
		isik.directional_shadow_max_distance = 70.0
		ana.stad.koltuk_bosalt(poz, 1.4)
	if ana.M: _dinamik_yon = ana.M.goal_y_of(0)
	ana.afis_goster("KOLTUK", KOLTUKLAR[i], 1.0)

# ---------- girdi ----------
func girdi(M) -> void:
	# sol çubuk: baktığın yöne göre koş
	var v := sol.get_vector2("primary")
	if v.length() < .15: v = Vector2.ZERO
	var b := kafa.global_basis
	var sag_y := b.x; sag_y.y = 0; sag_y = sag_y.normalized()
	var ileri := -b.z; ileri.y = 0; ileri = ileri.normalized()
	var w := sag_y * v.x + ileri * v.y
	if w.length() > 1: w = w.normalized()
	M.giris.x = w.x; M.giris.y = w.z
	var g: float = maxf(M.dolum_orani("pas"), M.dolum_orani("sut"))
	if g > 0: sag.trigger_haptic_pulse("haptic", 0.0, .15 + .6 * g, .03, 0.0)

# Verilerimi sil sorusu (kurallar Mola'da): çubuk Vazgeç / sil arasında gezer, A / tetik seçer, B vazgeçer
func _sil_bas(ad: String) -> void:
	var m: Mola = ana.mola
	if ad == "by_button": m.sil_kapat()
	elif ad == "ax_button" or ad == "trigger_click":
		if m.sil_sonuc != "" or m.sil_sec == 0: m.sil_kapat()
		else: m.sil_basildi(); m.sil_onayla()
func _sil_yazi() -> String:
	var m: Mola = ana.mola
	if m.sil_sonuc != "": return m.sil_sonuc + "\n\n»  " + ("OK" if Dil.en else "Tamam")
	var d := m.sil_dugmeleri(); var t := ""
	for x: String in m.sil_metni(): t += _sar(x, 70) + "\n\n"
	for i in 2: t += ("»  " if m.sil_sec == i else "     ") + d[i] + ("  …" if i == 1 and not m.sil_hazir() else "") + "\n"
	return t + "\n" + ("Stick: choose   ·   A / trigger: select   ·   B: cancel" if Dil.en else "Çubuk: gez   ·   A / tetik: seç   ·   B: vazgeç")
static func _sar(t: String, n: int) -> String:   # Label3D'de satır genişliği yok: sözcükten böl
	var o := ""; var u := 0
	for k in t.split(" "):
		if u > 0 and u + k.length() + 1 > n: o += "\n"; u = 0
		elif u > 0: o += " "; u += 1
		o += k; u += k.length()
	return o

func _sag_bas(ad: String) -> void:
	var M = ana.M
	if ana.mola.sil_acik: _sil_bas(ad); return
	# lazer bir satırın üstündeyse tetik o satırda çalışır; değerli satırda sağ yarı ileri, sol yarı geri
	if ana.menu_acik and ad == "trigger_click" and _lazer_satir >= 0 and not ana.yardim_acik:
		_satir = _lazer_satir
		if _lazer_deger_mi(_satir): _deger(1 if _lazer_yan >= 0 else -1); return
	if ana.menu_acik:
		if ana.lig_acik:
			if ad == "ax_button" or ad == "trigger_click": ana.lig_bas(_satir)
			elif ad == "by_button": ana.lig_goster(false)
			return
		if ad == "ax_button" or ad == "trigger_click":
			if ana.yardim_acik: ana.yardim_goster(false)
			elif ana.mola_mi(): ana.mola.bas(_satir)
			elif _satir == 7: ana.yardim_goster(true)
			elif _satir == 9: ana.lig_goster(true, true)
			elif _satir == 10: ana.dil_degistir()
			else: ana.basla()     # menüde A / tetik: seçili takımlarla maça başla
		elif ad == "by_button" and ana.yardim_acik: ana.yardim_goster(false)
		return
	match ad:
		"trigger_click", "ax_button": if M: M.tus_bas("pas")
		"by_button", "grip_click": if M: M.tus_bas("sut")

# bırakınca: basılı tutulan PAS / ŞUT çıkar (dolarken sağ kol titrer)
func _sag_birak(ad: String) -> void:
	var M = ana.M
	if M == null or ana.menu_acik: return
	match ad:
		"trigger_click", "ax_button": M.tus_birak("pas")
		"by_button", "grip_click": M.tus_birak("sut")

func _sol_bas(ad: String) -> void:
	if ana.mola.sil_acik:
		if ad == "ax_button": ana.mola.sil_basildi()   # art arda X: yalnız beklemeyi uzatır
		elif ad in ["menu_button", "by_button"]: ana.mola.sil_kapat()
		return
	match ad:
		"menu_button", "by_button":
			if ana.M and not ana.M.demo:
				ana.menu_goster(not ana.menu_acik)
				if ana.menu_acik: _satir = 0; _mesaj.text = ""; menu3d_yerlestir()
		"ax_button":
			if ana.menu_acik and ana.yardim_acik and ana.yardim_metin == "": ana.mola.sil_sor()
			else: koltuga_gec(koltuk + 1)

func _process(dt: float) -> void:
	_cubuk_bekle -= dt
	var rs := sag.get_vector2("primary")
	var ls := sol.get_vector2("primary")
	if ana.menu_acik:
		# menü: herhangi bir çubukla yukarı/aşağı satır, sola/sağa değer
		var v := rs if rs.length() > ls.length() else ls
		if _cubuk_bekle <= 0 and v.length() > .7:
			if ana.mola.sil_acik: ana.mola.sil_sec = 1 - ana.mola.sil_sec
			elif absf(v.y) > absf(v.x): _satir = posmod(_satir + (-1 if v.y > 0 else 1), _satir_sayisi())
			else: _deger(1 if v.x > 0 else -1)
			_cubuk_bekle = .28
		elif v.length() < .3: _cubuk_bekle = minf(_cubuk_bekle, 0.0)
		_takip_t -= dt
		if _takip_t <= 0: _takip_t = .5; _menu_takip()
	elif absf(rs.x) > .7 and _cubuk_bekle <= 0:
		koltuga_gec(koltuk + (1 if rs.x > 0 else -1)); _cubuk_bekle = .6
	# devre arası: Dinamik koltuk takımın yeni hücum yönüne geçer
	if koltuk == 3 and ana.M and ana.M.goal_y_of(0) != _dinamik_yon: koltuga_gec(3)
	menu3d.visible = ana.menu_acik
	if menu3d.visible: _menu_ciz()
	_lazer_guncelle()
	afis3d.visible = ana.afis_gorunur() and not ana.menu_acik
	if afis3d.visible:
		afis3d.text = ana.afis_ust.text + ("\n" + ana.afis_alt.text if ana.afis_alt.text != "" else "")

# ---------- yaşam döngüsü ----------
var odakta := true
func _odak_kayip() -> void:
	odakta = false
	ana._donuk = true
	AudioServer.set_bus_mute(0, true)

func _odak_geldi() -> void:
	odakta = true
	ana._donuk = false
	AudioServer.set_bus_mute(0, false)

func _cik() -> void:
	get_tree().quit()

func _ortala() -> void:
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)
	menu3d_yerlestir()

# ---------- lazer: sağ kolun ucundan ışın, menü satırını gösterir, tetik seçer ----------
var _lazer: MeshInstance3D
var _lazer_uc: MeshInstance3D
var _lazer_satir := -1
var _lazer_yan := 0.0

func _lazer_kur() -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.95, 0.83, 0.35, .8); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true; m.render_priority = 70
	_lazer = MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.004, .004, 1.0); _lazer.mesh = bm
	_lazer.material_override = m; _lazer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_lazer)
	_lazer_uc = MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = .012; sp.height = .024; _lazer_uc.mesh = sp
	_lazer_uc.material_override = m; add_child(_lazer_uc)
	_lazer.visible = false; _lazer_uc.visible = false

func _lazer_deger_mi(i: int) -> bool:
	if ana.lig_acik:
		var S: Array = ana.lig.satirlar()
		return i < S.size() and S[i] in ["Lig", "Takımın", "Kupa"]
	if ana.mola_mi(): return i in [1, 2, 4, 5, 6]
	return i < 7 or i == 10

func _lazer_guncelle() -> void:
	_lazer_satir = -1
	var deneme: bool = ana._arg.has("lazer")
	if deneme:   # masaüstü denemesi: sağ kol göğüs hizasından menünün --lazer=y noktasına bakar
		var hedef := menu3d.to_global(Vector3(float(ana._arg.get("lazerx", ".3")), float(ana._arg.lazer), 0))
		sag.global_position = kafa.global_position + Vector3(.2, -.35, -.2)
		sag.look_at(hedef)
	var acik: bool = ana.menu_acik and (sag.get_has_tracking_data() or deneme)
	_lazer.visible = acik; _lazer_uc.visible = false
	if not acik: return
	var o := sag.global_position
	var d := -sag.global_basis.z.normalized()
	var boy := 3.0
	# menü düzlemiyle kesişim
	var n := menu3d.global_basis.z.normalized()
	var pay := d.dot(n)
	if absf(pay) > .01:
		var t := (menu3d.global_position - o).dot(n) / pay
		if t > 0 and t < 4:
			var yerel := menu3d.to_local(o + d * t)
			if absf(yerel.x) < .8 and absf(yerel.y) < .6:
				boy = t
				_lazer_uc.visible = true; _lazer_uc.global_position = o + d * t
				var en_iyi := .045
				for i in _menu_satirlar.size():
					var l: Label3D = _menu_satirlar[i]
					if not l.visible: continue
					var dy := absf(yerel.y - l.position.y)
					var genis := (.16 if _lig_iki_sutun else .32) if ana.lig_acik else .72
					if dy < en_iyi and absf(yerel.x - l.position.x) < genis:
						en_iyi = dy; _lazer_satir = i; _lazer_yan = yerel.x - l.position.x
				if _lazer_satir >= 0 and not ana.yardim_acik: _satir = _lazer_satir
	_lazer.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < .99 else Vector3.FORWARD), o + d * boy * .5)
	_lazer.scale = Vector3(1, 1, boy)

# ---------- 3B menü ----------
const SATIRLAR := ["Lig", "Senin takımın", "Rakip", "Diziliş", "Süre", "Zorluk", "Koltuk", "Nasıl oynanır", "MAÇA BAŞLA", "LİG VE KUPALAR", "Dil / Language", "Maç saati"]
const SURUM := "0.34.0"
var _bas: Label3D
var _ipucu: Label3D
var _mesaj: Label3D
var _yardim: Label3D
var _onceki_mol := false
var _imza: Label3D
var _yardim_alt: Label3D
var menu3d: Node3D
var _menu_satirlar: Array = []
var _lig_iki_sutun := false
var _satir := 8
var afis3d: Label3D

func _yazi(boy: int, renk: Color) -> Label3D:
	var l := Label3D.new(); l.font_size = boy; l.pixel_size = .0011; l.modulate = renk
	l.outline_size = 0; l.shaded = false; l.double_sided = true; l.no_depth_test = true; l.render_priority = 60
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _menu3d_kur() -> void:
	menu3d = Node3D.new(); koken.add_child(menu3d)
	var zemin := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.5, 1.12); zemin.mesh = q
	var zm := StandardMaterial3D.new(); zm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; zm.albedo_color = Color(0.05, 0.1, 0.11, .95)
	zm.no_depth_test = true; zm.render_priority = 55; zm.cull_mode = BaseMaterial3D.CULL_DISABLED
	zemin.material_override = zm; menu3d.add_child(zemin)
	var bas := _yazi(96, Color.WHITE); bas.text = "Kaptan Mecit"; bas.position = Vector3(0, .44, .001); menu3d.add_child(bas); _bas = bas
	var imza := _yazi(36, Color("#cfe3d6")); imza.text = "Bir Mr. Anduv! yapımıdır.  ·  sürüm " + SURUM; imza.position = Vector3(0, .36, .001); menu3d.add_child(imza); _imza = imza
	for i in maxi(Kariyer.SAYI * 2 + 1, maxi(17, maxi(SATIRLAR.size(), Mola.SATIRLAR.size()))):   # KARİYERLER: 10 yuva + 10 Sil + Ana menü = 21 satır   # lig menüsü 14 satıra çıkabiliyor (Rakip raporu + Sezon seyri + Maç raporu + Kupalar)
		var l := _yazi(52, Color.WHITE); l.position = Vector3(0, .25 - i * .085, .001); menu3d.add_child(l)
		_menu_satirlar.append(l)
	var ipucu := _yazi(32, Color(1, 1, 1, .75))
	ipucu.text = "Lazerle göster, tetikle seç  ·  çubukla da gezinebilirsin  ·  A: MAÇA BAŞLA"
	ipucu.position = Vector3(0, -.51, .001); menu3d.add_child(ipucu); _ipucu = ipucu
	_mesaj = _yazi(40, Color("#f3d35a")); _mesaj.position = Vector3(0, -.455, .001); menu3d.add_child(_mesaj)
	_yardim = _yazi(30, Color.WHITE); _yardim.text = Mola.YARDIM + "\n\nA / tetik ya da B: kapat   ·   sol X: Verilerimi sil"; _yardim.position = Vector3(0, -.02, .001)
	_yardim.visible = false; menu3d.add_child(_yardim)
	_yardim_alt = _yazi(36, Color("#f3d35a")); _yardim_alt.position = Vector3(0, -.5, .001); _yardim_alt.visible = false; menu3d.add_child(_yardim_alt)
	_lig3d_kur()
	afis3d = _yazi(72, Color("#f3d35a")); afis3d.visible = false
	koken.add_child(afis3d)

func _secici(i: int) -> Secici:
	if i == 11: return ana.sec_saat
	return [ana.sec_lig, ana.sec_ev, ana.sec_dep, ana.sec_dz, ana.sec_sure, ana.sec_zor, ana.sec_kam][i] if i < 7 else null

func _satir_sayisi() -> int:
	if ana.lig_acik: return ana.lig.satirlar().size()
	return Mola.SIRA.size() if ana.mola_mi() else SATIRLAR.size()

func _deger(d: int) -> void:
	if ana.lig_acik: ana.lig_kay(_satir, d); return
	if ana.mola_mi(): ana.mola.kay(_satir, d); return
	if _satir == 10: ana.dil_degistir(); return
	var s := _secici(_satir)
	if s: s.kay(d)

func mola_bilgi(t: String) -> void: _mesaj.text = t

func _menu_ciz() -> void:
	_lig3d.visible = ana.lig_acik
	if ana.lig_acik: _lig_ciz(); return
	for l in _menu_satirlar: l.position.x = 0
	_imza.visible = true
	var mol: bool = ana.mola_mi()
	if mol and not _onceki_mol: _satir = 0
	_onceki_mol = mol
	var sl: bool = ana.mola.sil_acik
	var yd: bool = ana.yardim_acik or sl
	_yardim.visible = yd
	if sl: _yardim.text = _sil_yazi()
	elif yd: _yardim.text = (ana.yardim_metin + "\n\nA / tetik ya da B: kapat") if ana.yardim_metin != "" else (Mola.YARDIM + "\n\nA / tetik ya da B: kapat   ·   sol X: Verilerimi sil")
	_yardim_alt.visible = yd
	if not yd: _yardim_alt.text = ""
	_alt_yazi(_ipucu, 32, -.51, false); _alt_yazi(_mesaj, 40, -.455, false)
	_ipucu.visible = not yd; _mesaj.visible = not yd; _bas.visible = not yd; _imza.visible = not yd
	var M = ana.M
	_bas.text = ("MOLA  ·  %s  ·  %s'" % [ana.skor_yazi("-"), M.min_label()]) if mol else "Kaptan Mecit"
	_bas.font_size = 64 if mol else 96
	_ipucu.text = "Çubuk yukarı/aşağı: satır  ·  sola/sağa: değiştir  ·  A ya da tetik: seç  ·  menü: maça dön" if mol \
		else "Lazerle göster, tetikle seç  ·  çubukla da gezinebilirsin  ·  A: MAÇA BAŞLA"
	var n := _satir_sayisi()
	_satir = mini(_satir, n - 1)
	for i in _menu_satirlar.size():
		var l: Label3D = _menu_satirlar[i]
		l.visible = i < n and not yd
		if not l.visible: continue
		var sec := i == _satir
		l.position.y = (.27 - i * .075) if mol else (.27 - i * .06)
		if mol:
			l.text = ana.mola.satir_metni(i, sec)
			l.font_size = 44
			l.modulate = Color("#f3d35a") if sec else (Color.WHITE if i in [1, 2, 4, 5] else Color("#e5722f"))
			continue
		l.font_size = 48
		var s := _secici(i)
		if s: l.text = ("‹  " if sec else "") + SATIRLAR[i] + ":  " + s.metin() + ("  ›" if sec else "")
		else: l.text = ("▶  " if sec else "") + SATIRLAR[i] + (("  ·  " + Dil.ad()) if i == 10 else "")
		l.modulate = Color("#f3d35a") if sec else (Color("#e5722f") if s == null else Color.WHITE)

func menu3d_yerlestir() -> void:
	var t := kafa.transform
	var ileri := -t.basis.z; ileri.y = 0
	ileri = ileri.normalized() if ileri.length() > .1 else Vector3.FORWARD
	var goz := t.origin if t.origin.y > .3 else Vector3(0, 1.2, 0)
	menu3d.transform = Transform3D(Basis.looking_at(ileri, Vector3.UP), goz + ileri * 1.5 + Vector3(0, -.08, 0))
	afis3d.transform = Transform3D(Basis.looking_at(ileri, Vector3.UP), goz + ileri * 2.4 + Vector3(0, .25, 0))

func _menu_takip() -> void:
	var ileri := -kafa.transform.basis.z; ileri.y = 0
	if ileri.length() < .1: return
	var yon := menu3d.transform.origin - kafa.transform.origin; yon.y = 0
	if yon.length() < .1 or ileri.normalized().angle_to(yon.normalized()) > deg_to_rad(50) or yon.length() > 3.0:
		menu3d_yerlestir()

# ---------- lig ekranı (3B): solda puan durumu sütunları, sağda eylemler ----------
const LIG_SUTUN := [["#", -.70, 2], ["Takım", -.66, 0], ["O", -.22, 1], ["G", -.15, 1], ["B", -.08, 1], ["M", -.01, 1], ["Av", .07, 1], ["P", .15, 1]]
var _lig3d: Node3D
var _lig_sutun: Array = []
var _lig_biz: MeshInstance3D
var _lig_alt: Label3D

func _lig3d_kur() -> void:
	_lig3d = Node3D.new(); _lig3d.visible = false; menu3d.add_child(_lig3d)
	_lig_biz = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(.92, .034); _lig_biz.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("#2f5d8c")
	m.no_depth_test = true; m.render_priority = 58; _lig_biz.material_override = m; _lig3d.add_child(_lig_biz)
	for c in LIG_SUTUN:
		var l := _yazi(23, Color.WHITE); l.render_priority = 62
		l.horizontal_alignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][c[2]]
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.position = Vector3(c[1], .30, .002); _lig3d.add_child(l); _lig_sutun.append(l)
	_lig_alt = _yazi(30, Color("#cfe3d6")); _lig_alt.position = Vector3(.45, .25, .002); _lig_alt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lig_alt.width = 520; _lig_alt.vertical_alignment = VERTICAL_ALIGNMENT_TOP; _lig3d.add_child(_lig_alt)

# VR tarihçe satırı: dar sütuna sığan kısa biçim ("2026/27 · İSK ★ · hedef tuttu"); uzun satır "Sıra" sütununa taşıyordu
const TARIH_VR_HEDEF := {"Hedef tuttu": "hedef tuttu", "Beklentinin üstü": "hedef aşıldı", "Hedefin altında": "hedef tutmadı"}
const TARIH_VR_UZUNLUK := 34
static func _tarih_vr_satir(x: Array) -> String:
	var s: String = str(x[0]) + "  ·  " + (("hedef: " + str(x[14])) if x[13] else str(x[9]) + (" ★" if x[12] else ""))
	if not x[13] and str(x[14]) != "": s += "  ·  " + str(TARIH_VR_HEDEF.get(str(x[14]), x[14]))
	s = Dil.cevir(s)
	if s.length() > TARIH_VR_UZUNLUK: s = s.left(TARIH_VR_UZUNLUK - 1).strip_edges() + "…"
	return s

const VR_KULUP_ATLA := ["Hazırlık kampı", "xG · atılan - yenilen", "xG · for - against", "Yönetim kurulu", "Kurulun bütçe desteği", "Tesis ve akademi yatırımı", "Derbiler (kazanılan · oynanan)", "Maaş bütçesi (sezon)", "Ödenen primler", "Altyapı", "Sıradaki maç", "Kazanma olasılığı", "Diziliş · ilk 11", "Takımın yıldızı", "SENDEN BEKLENENLER"]   # 0.23.0: sıradaki maç sağ panelde, diziliş Kadro panelinde; mali denetim sığsın
const YENI_SORU_VR := ["Kayıtlı kariyerin şu an açılamıyor; yeni başlarsan oynadıkların kaydedilmez. Yine de başlamak için bir kez daha bas.", "Your saved career cannot be opened right now; a new one will not be saved. Press again to start anyway."]
func _alt_yazi(l: Label3D, boy: int, y: float, sar: bool) -> void:   # panelin altındaki iki yazı; uzunsa 1,4 m'de satır kırar
	l.font_size = boy; l.position.y = y; l.width = 1270.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if sar else TextServer.AUTOWRAP_OFF
func _lig_ciz() -> void:
	var L: Lig = ana.lig
	_yardim.visible = false; _yardim_alt.visible = false
	_bas.visible = true; _imza.visible = false; _ipucu.visible = true; _mesaj.visible = true
	var lg: Dictionary = L.lig_veri()
	_bas.font_size = 60
	_bas.text = "LİG  ·  " + lg.ad + ("  ·  " + L.sezon_adi() + ("  ·  Sezon bitti" if L.bitti() else "  ·  Hafta %d/%d" % [int(L.d.hafta) + 1, L.hafta_sayisi()]) if L.var_mi() else "  ·  Yeni sezon")
	_ipucu.text = "Çubuk yukarı/aşağı: satır  ·  sola/sağa: değiştir  ·  A ya da tetik: seç  ·  B: ana menü"
	_alt_yazi(_ipucu, 32, -.51, false); _alt_yazi(_mesaj, 40, -.455, false)
	if Kariyer.uyari() != "": _ipucu.text = Kariyer.uyari(); _alt_yazi(_ipucu, 28, -.513, true)   # kayıt uyarısı kumanda ipucunun yerinde
	_mesaj.text = L.mesaj
	if L.yeni_soruldu():   # uzun soru: VR'da kısası, iki satır, ipucunun yerine
		_mesaj.text = Lig._hb(YENI_SORU_VR[0], YENI_SORU_VR[1]); _alt_yazi(_mesaj, 30, -.49, true); _ipucu.visible = false
	elif L.kariyer_kilit: _alt_yazi(_mesaj, 30, -.49, true); _ipucu.visible = false   # kilit ve "hangi yuva" soruları da uzun
	if L.mesaj.begins_with("Soru: ") or L.mesaj.begins_with("Question: "): _mesaj.text = Lig.basin_kisa(L.basin()); _mesaj.font_size = 34   # 0.15.0: basın; uzun soru panele sığmaz
	if L.var_mi() and L.bitti() and L.kip != "kupa" and L.mesaj.begins_with("Sezon bitti"): _mesaj.text = ""   # şampiyon, gol kralı ve yönetim sağdaki yazıda; alt satıra sığmıyordu
	if L.mesaj == "" and L.tam_kilit():   # Tam Sürüm kilidi (hafta sonunda): kısa satır, panele sığsın
		_mesaj.text = ("Kupalar Tam Sürüm'de" if L.kip == "kupa" else (Lig._hb("1923 Yolu'nun devamı Tam Sürüm'de", "The rest of the 1923 Road is in the Full Version") if L.kip == "yol" else "Ligin devamı ve kupalar Tam Sürüm'de")) + "  ·  " + "tek seferlik" + " " + TamSurum.fiyat; _mesaj.font_size = 34
	if Dil.cevir(_bas.text).length() > 50: _bas.font_size = 50     # İngilizcede "Season over" başlığı panelden taşıyordu
	if L.secim: _kariyer_secim_ciz(L); return   # KARİYERLER ekranı: lig/kupa tablosu değil, on yuva
	if L.kip == "kupa": _kupa_ciz(L); return
	if L.kip == "yol": _yol_ciz(L); return
	# tablo
	var sutun: Array = []
	for c in LIG_SUTUN: sutun.append(Dil.sutun(c[0]))
	var biz_sira := -1
	if L.var_mi() and L.gorunum == "fikstur":
		# kulübün fikstürü: sıradaki maçın bulunduğu devre (sezon bittiyse ikinci devre)
		var F := L.fikstur_biz()
		var yari := (F.size() + 1) / 2
		var simdi := int(L.d.hafta) + 1
		var dv := 0 if simdi <= yari else 1
		sutun = ["#", ("1. DEVRE" if dv == 0 else "2. DEVRE"), "", "", "", "", "Skor", ""]
		for k in range(dv * yari, mini((dv + 1) * yari, F.size())):
			var x: Array = F[k]
			var skor := "%d-%d" % [int(x[3]), int(x[4])] if int(x[3]) >= 0 else "–"
			var v := [str(x[0]), (Dil.yer("İ" if x[1] else "D") + "  ") + L.takim(int(x[2])).ad, "", "", "", "", skor, Dil.harf(Lig.sonuc_harf(x))]
			for j in v.size(): sutun[j] += "\n" + v[j]
			if int(x[0]) == simdi and not L.bitti(): biz_sira = k - dv * yari + 1
	elif L.var_mi() and L.gorunum == "tarih":
		if L.mesaj == "":
			_mesaj.text = "TARİHÇE  ·  " + L.tarih_ozet() + (("  ·  Maçın adamı: " + L.mo_lideri_metni()) if L.mo_lideri_metni() != "" else "")
			if Dil.cevir(_mesaj.text).length() > 62: _mesaj.font_size = 32     # uzun satır panelden taşmasın
		sutun = ["", "TARİHÇE  ·  ŞAMPİYON", "Sıra", Dil.sutun("G"), Dil.sutun("B"), Dil.sutun("M"), Dil.sutun("Av"), Dil.sutun("P")]
		for x in L.tarih_satirlari().slice(0, 18):
			var v := ["", _tarih_vr_satir(x), "%d." % int(x[1]), str(x[4]), str(x[5]), str(x[6]), ("+" if int(x[7]) > 0 else "") + str(x[7]), str(x[8])]
			for j in v.size(): sutun[j] += "\n" + v[j]
			if x[13]: biz_sira = 1
	elif L.var_mi() and L.gorunum == "kadro":
		if L.mesaj == "": _mesaj.text = "KADRO  ·  " + L.kadro_ozet()
		sutun = ["No", "KADRO", "", "", "Apps" if Dil.en else "Maç", "Rtg" if Dil.en else "Not", "Yet.", "Gol"]
		var ek := int(L.disiplin_metni()[0] != "") + int(L.sakatlik_metni() != "")   # alttaki cezalı/sakat satırları panele sığsın
		for x in L.kadro_satirlari().slice(0, 19 - maxi(1, ek)):
			var v := [str(x[0]), Lig.mevki_adi(x[1]) + "  ·  " + x[2] + L.kaptan_isareti(x[2]) + ("" if x[5] else "  (yedek)"), "", "", str(x[6]), ("%.1f" % float(x[8])) if int(x[6]) > 0 else "–", str(x[3]), str(x[4])]
			for j in v.size(): sutun[j] += "\n" + v[j]
		for dx in [L.disiplin_metni()[0], L.sakatlik_metni()]:     # cezalılar (0.12.0) ve sakatlar (0.13.0); kadro listesinde yoklar
			if dx == "": continue
			var dt: String = dx if dx.length() <= 58 else dx.left(57).strip_edges() + "…"
			sutun[1] += "\n" + dt
			for j in [0, 2, 3, 4, 5, 6, 7]: sutun[j] += "\n"
	elif L.var_mi() and L.gorunum == "odul":
		if L.mesaj == "": _mesaj.text = ("YILIN TEKNİK DİREKTÖRÜ:  " if L.bitti() else "TEKNİK DİREKTÖR YARIŞINDA ÖNDE:  ") + L.yilin_td_metni()
		if Dil.cevir(_mesaj.text).length() > 62: _mesaj.font_size = 32     # uzun kulüp adında panelden taşmasın
		sutun = ["#", "YILIN OYUNCUSU" if L.bitti() else "YILIN OYUNCUSU YARIŞI", "", "", "", "", "Gol", "Puan"]
		for x in L.yilin_oyuncusu_adaylari(5):
			var v := [str(x[0]), Lig.mevki_adi(x[2]) + "  ·  " + x[1] + "  ·  " + x[3], "", "", "", "", str(x[5]), str(x[6])]
			for j in v.size(): sutun[j] += "\n" + v[j]
		var mo := L.mo_lideri_metni()
		sutun[1] += ("\nEN ÇOK MAÇIN ADAMI:  " + mo) if mo != "" else "\n"
		sutun[1] += "\nSEZONUN 11'İ"
		for j in [0, 2, 3, 4, 5, 6, 7]: sutun[j] += "\n\n"
		for x in L.sezonun_11i():
			var v := ["", Lig.mevki_adi(x[1]) + "  ·  " + x[2] + "  ·  " + x[3], "", "", "", "", "", str(x[4])]
			for j in v.size(): sutun[j] += "\n" + v[j]
	elif L.var_mi() and L.gorunum in ["sozlesme", "gelisim"]:   # 0.30.0: masa + seçili teklif + kadronun sözleşmeleri; 0.31.0: gelişim
		var gl: bool = L.gorunum == "gelisim"
		if L.mesaj == "": _mesaj.text = (Lig._hb("OYUNCU GELİŞİMİ  ·  ", "PLAYER DEVELOPMENT  ·  ") if gl else Lig._hb("SÖZLEŞMELER  ·  ", "CONTRACTS  ·  ")) + L.lig_veri().ad + "  ·  " + L.sezon_adi()
		sutun = ["", Lig._hb("OYUNCU GELİŞİMİ", "PLAYER DEVELOPMENT") if gl else Lig._hb("SÖZLEŞMELER", "CONTRACTS"), "", "", "", "", "", ""]
		for x in (L.gelisim_raporu() if gl else L.sozlesme_raporu()).filter(func(x): return x[0] != "n").slice(0, 18):
			var v := ["", (("\u2014 " + x[1] + " \u2014") if x[0] == "b" else x[1] + ":  " + x[2]), "", "", "", "", "", ""]
			if Dil.cevir(v[1]).length() > 58: v[1] = Dil.cevir(v[1]).left(57).strip_edges() + "…"
			for j in v.size(): sutun[j] += "\n" + v[j]
	elif L.var_mi() and L.gorunum == "uyari":   # son uyarı mektubu: en az sıra ve kalan süre (cümleler telefondaki mektupta)
		sutun = ["", "", "", "", "", "", "", ""]
		for x in L.uyari_raporu().filter(func(x): return x[0] != "n"):
			var v := ["", ("\u2014 " + x[1] + " \u2014") if x[0] == "b" else x[1] + ":  " + x[2], "", "", "", "", "", ""]
			if Dil.cevir(v[1]).length() > 58: v[1] = Dil.cevir(v[1]).left(57).strip_edges() + "…"
			for j in v.size(): sutun[j] += "\n" + v[j]
	elif L.var_mi() and L.gorunum in ["milli", "ara"]:   # G65: milli takım sayfası (arama sonuçları telefondan)
		var mi: bool = L.gorunum == "milli"
		if L.mesaj == "": _mesaj.text = ("MİLLİ TAKIM  ·  " + L.milli_adi()) if mi else ("ARAMA  ·  " + L.ara_q)
		sutun = ["", "MİLLİ TAKIM  ·  " + L.milli_adi() if mi else "ARAMA", "", "", "", "", "", ""]
		for x in (L.milli_raporu() if mi else L.arama_raporu()).filter(func(x): return x[0] != "n").slice(0, 18):
			var v := ["", (("\u2014 " + x[1] + " \u2014") if x[0] == "b" else x[1] + ":  " + x[2]), "", "", "", "", "", ""]
			for j in v.size(): sutun[j] += "\n" + v[j]
	elif L.var_mi() and L.gorunum in ["ist", "rakip", "seyir", "kulup", "haber", "altyapi", "transfer", "kurul", "arsiv", "kamp"]:
		var rk: bool = L.gorunum == "rakip"; var sy: bool = L.gorunum == "seyir"; var ku: bool = L.gorunum == "kulup"; var hb: bool = L.gorunum == "haber"; var al: bool = L.gorunum == "altyapi"; var tf: bool = L.gorunum == "transfer"; var kb: bool = L.gorunum == "kurul"; var ar: bool = L.gorunum == "arsiv"; var kp: bool = L.gorunum == "kamp"
		if L.mesaj == "": _mesaj.text = ("HAZIRLIK KAMPI  ·  " if kp else "ARŞİV  ·  " if ar else "YÖNETİM KURULU  ·  " if kb else "TRANSFER  ·  " if tf else "ALTYAPI  ·  " if al else "HABERLER  ·  " if hb else "KULÜP RAPORU  ·  " if ku else "SEZON SEYRİ  ·  " if sy else ("RAKİP RAPORU  ·  " if rk else "İSTATİSTİKLER  ·  ")) + L.lig_veri().ad + "  ·  " + L.sezon_adi()
		sutun = ["", "HAZIRLIK KAMPI" if kp else "ARŞİV" if ar else "YÖNETİM KURULU" if kb else "TRANSFER" if tf else "ALTYAPI" if al else "HABERLER" if hb else "KULÜP RAPORU" if ku else "SEZON SEYRİ" if sy else ("RAKİP RAPORU" if rk else "İSTATİSTİKLER"), "", "", "", "", "", ""]
		var kr: Array = L.kulup_raporu().filter(func(x): return x[0] != "n" and not str(x[1]) in VR_KULUP_ATLA) if ku else []   # 0.16.0: VR'da uzun notlar ve ayrıntı satırları yok; maliye sığsın
		for x in (L.kamp_raporu().filter(func(x): return x[0] != "n" and x[1] != "KONDİSYONERİN NOTU") if kp else L.arsiv_raporu(true).filter(func(x): return x[0] != "n") if ar else L.kurul_raporu().filter(func(x): return x[0] != "n" and x[1] != "KURUL SEKRETERİNİN NOTU") if kb else L.transfer_raporu().filter(func(x): return x[0] != "n" and x[1] != "SPORTİF DİREKTÖRÜN NOTU") if tf else L.altyapi_raporu().filter(func(x): return x[0] != "n" and x[1] != "ALTYAPI ŞEFİNİN NOTU") if al else L.haberler(2).slice(0, 9) if hb else kr.slice(0, 20) if ku else L.sezon_seyri() if sy else (L.rakip_raporu() if rk else L.istatistik())).slice(0, 20 if ku else 18):
			var v := ["", (("\u2014 " + x[1] + " \u2014") if x[0] == "b" else (x[1] if x[0] == "n" else x[1] + ":  " + x[2])), "", "", "", "", "", ""]
			if hb and Dil.cevir(v[1]).length() > 58: v[1] = Dil.cevir(v[1]).left(57).strip_edges() + "…"   # haber satırı sağdaki menüye taşmasın
			for j in v.size(): sutun[j] += "\n" + v[j]
	elif L.var_mi() and L.gorunum == "goller":
		sutun = ["#", "GOL KRALLIĞI", "", "", "", "", "", "Gol"]
		for r in L.gol_krallari(18):
			var v := [str(r[0]), r[1] + "  ·  " + r[2], "", "", "", "", "", str(r[4])]
			for j in v.size(): sutun[j] += "\n" + v[j]
	elif L.var_mi():
		for r in L.tablo_satirlari():
			var v := [str(r[0]), r[2], str(r[3]), str(r[4]), str(r[5]), str(r[6]), ("+" if int(r[9]) > 0 else "") + str(r[9]), str(r[10])]
			for k in v.size(): sutun[k] += "\n" + v[k]
			if r[11]: biz_sira = int(r[0])
	else:
		var T: Array = lg.takimlar.duplicate()
		var bt: Dictionary = T[L.kur_takim]
		T.sort_custom(func(a, b): return int(a.str) > int(b.str))
		sutun[7] = "Güç"
		for k in T.size():
			var v := [str(k + 1), T[k].ad, "", "", "", "", "", str(int(T[k].str))]
			for j in v.size(): sutun[j] += "\n" + v[j]
			if T[k] == bt: biz_sira = k + 1
	var satir_boy := 23 * .0011 * 1.39     # Label3D satır yüksekliği (ölçüldü)
	for k in _lig_sutun.size():
		_lig_sutun[k].text = sutun[k]
	_lig_biz.visible = biz_sira > 0
	_lig_biz.position = Vector3(-.27, .30 - satir_boy * (biz_sira + .5), .001)
	# sonraki maç / sezon sonu
	var alt := ""
	if L.var_mi():
		if L.bitti():
			alt = "ŞAMPİYON: " + L.takim(int(L.d.sampiyon)).ad + "\nSenin takımın %d. bitirdi." % L.sira_biz()
			alt += "\nYönetim: " + Lig.hedef_sonuc(L.sira_biz(), L.hedef_sira())
			if L.gol_krali_metni() != "": alt += "\nGol kralı: " + L.gol_krali_metni()
			if L.yilin_oyuncusu_metni() != "": alt += "\nYılın oyuncusu: " + L.yilin_oyuncusu_metni()
		else:
			var mc := L.sonraki_mac()
			alt = "SONRAKİ MAÇ\n" + L.takim(int(mc[0])).ad + "\n– " + L.takim(int(mc[1])).ad + "\n" + ("İç saha" if int(mc[0]) == L.biz() else "Deplasman") + "  ·  sen %d. sıradasın" % L.sira_biz()
			var g := L.guven()
			alt += "\nYönetim: %s (%s)" % [Lig.guven_adi(g), Lig.yuzde(g)]
		if not L.son_hafta.is_empty():
			for mc in L.son_hafta:
				if int(mc[0]) == L.biz() or int(mc[1]) == L.biz():
					alt += ("\n" if L.bitti() == false else "\n\n") + "Geçen hafta: %s %d-%d %s" % [L.takim(int(mc[0])).kisa, int(mc[2]), int(mc[3]), L.takim(int(mc[1])).kisa]
	else:
		alt = "Ligini ve kulübünü seç. Her hafta kendi maçını oynarsın; diğer maçlar aynı anda sonuçlanır."
	_lig_alt.text = alt
	_lig_eylemler(L)

# KARİYERLER (on yuva): telefondaki kartların VR karşılığı; çalışan kariyerin lig/kupa tablosu çizilmez
func _kariyer_secim_ciz(L: Lig) -> void:
	_bas.text = "KARİYERLER"
	var sutun: Array = []
	for c in LIG_SUTUN: sutun.append("")
	sutun[0] = "#"; sutun[1] = "KARİYER"
	for n in range(1, Kariyer.SAYI + 1):
		var o := L.yuva_ozet(n)
		sutun[0] += "\n" + str(n) + ("  ●" if n == Kariyer.aktif() and not o.is_empty() else "")
		sutun[1] += "\n" + (str(o.get("kulup", "")) if not o.is_empty() else "—") + "\n" + L.yuva_metni(n)
		sutun[0] += "\n"
		for j in range(2, sutun.size()): sutun[j] += "\n\n"
	for k in _lig_sutun.size(): _lig_sutun[k].text = sutun[k]
	_lig_biz.visible = false
	_lig_alt.text = "Kaldığın kariyere devam et, boş yuvada yeni kariyer başlat ya da kayıtlı kariyerini yükle. Silmek için iki kez bas."
	_lig_eylemler(L)

func _lig_eylemler(L: Lig) -> void:
	# eylemler (sağ alt)
	var n := _satir_sayisi()
	_satir = mini(_satir, n - 1)
	for i in _menu_satirlar.size():
		var l: Label3D = _menu_satirlar[i]
		l.visible = i < n
		if not l.visible: continue
		var sec := i == _satir
		l.text = L.satir_metni(i, sec)
		# satır çoğalınca (Rakip raporu, Sezon seyri, Kupalar, Maç raporu) üst üste binmesin: 10'dan fazlaysa iki sütun
		_lig_iki_sutun = n > 10
		var ss := ceili(n / 2.0) if _lig_iki_sutun else n
		var adim := minf(.07, .30 / maxf(1.0, ss - 1.0))
		l.font_size = 38 if adim >= .07 else int(clampf(adim / .07 * 44.0, 28.0, 36.0))
		if L.secim and l.text.count("  ·  ") >= 2:   # KARİYERLER (10 yuva, iki sütun): satırda yalnız "n · eylem"; kulüp ve sezon soldaki tabloda
			var ky := l.text.split("  ·  "); l.text = ky[0] + "  ·  " + ky[1]; l.font_size = mini(l.font_size, 30)
		elif Dil.cevir(l.text).length() > 34 and l.text.count("  ·  ") >= 2:   # uzun kupa satırı (EN "PLAY THE MATCH · Group 2/3 · …") panelden taşmasın: tur adı sağdaki özette
			var pr := l.text.split("  ·  "); l.text = pr[0] + "  ·  " + pr[pr.size() - 1]
		if L.satirlar()[i] in ["A takıma al", "Transfer yap", "Teklifi kabul et", "Sözleşme"] and " (" in l.text: l.text = l.text.left(l.text.find(" (")) + ("  ›" if sec else "")   # 0.17.0: VR'da yalnız ad (sütuna sığsın)
		if Dil.cevir(l.text).length() > 24: l.font_size = mini(l.font_size, 30)
		if _lig_iki_sutun and Dil.cevir(l.text).length() > 22 and (L.satirlar().has("A takıma al") or L.satirlar().has("Transfer yap") or L.satirlar().has("Teklifi kabul et")): l.font_size = mini(l.font_size, 22)   # altyapı görünümünde iki uzun satır yan yana
		if _lig_iki_sutun and L.satirlar()[i] in ["Teklifi kabul et", "Pazarlık yap", "Teklifi reddet", "İstek", "Kurula sun", "Arşiv sezonu", "Kamp yeri", "Kampa git", "Sözleşme", "Teklif", "Sözleşme öner"]: l.font_size = mini(l.font_size, 20)   # 0.20.0: kurul satırları da   # 0.19.0: teklif satırları sağ sütuna sığsın
		if _lig_iki_sutun and i < ss and Dil.cevir(l.text).length() > 20: l.font_size = mini(l.font_size, 26)   # sol sütunda uzun satır (Satın alımı geri yükle) tabloya binmesin
		if _lig_iki_sutun: l.position = Vector3(.26 if i < ss else .62, -.08 - (i % ss) * adim, .001)
		else: l.position = Vector3(.45, -.08 - i * adim, .001)
		l.modulate = Color("#f3d35a") if sec else (Color("#e5722f") if L.satirlar()[i] in ["MAÇA ÇIK", "SEZONA BAŞLA", "YENİ SEZON", "KUPAYA BAŞLA", "TAM SÜRÜM"] else Color.WHITE)

# kupa (lig ekranının kupa kipi): eşleşmeler tablo sütunlarında, özet altta
func _kupa_ciz(L: Lig) -> void:
	var K: Dictionary = L.kupa_tanim(L.kupa.id) if L.kupa_var() else L.KUPALAR[L.kur_kupa]
	_bas.text = "KUPA  ·  " + K.ad + "  ·  " + K.kita
	var sutun: Array = []
	for c in LIG_SUTUN: sutun.append("")
	var satir_say := 0
	if not L.kupa_var():
		sutun[1] = "KATILAN KULÜPLER"; sutun[7] = "Güç"
		var KK: Array = L.kupa_katilim(K.id)
		for x in KK:
			var t: Dictionary = L.kupa_takim(x)
			sutun[0] += "\n" + str(satir_say + 1); sutun[1] += "\n" + str(t.ad); sutun[7] += "\n" + str(int(t.str)); satir_say += 1
		_lig_biz.visible = true
		var satir_boy := 23 * .0011 * 1.39
		_lig_biz.position = Vector3(-.27, .30 - satir_boy * (posmod(L.kur_kupa_takim, KK.size()) + 1.5), .001)
	elif L.grupta():
		# Milletler Kupası grup aşaması: bizim grubun puan durumu, altında grubun maçları
		_lig_biz.visible = false
		var G: Array = L.grup_satirlari()[0]
		sutun = ["#", str(G[0]), Dil.sutun("O"), Dil.sutun("G"), Dil.sutun("B"), Dil.sutun("M"), Dil.sutun("Av"), Dil.sutun("P")]
		for r in G[1]:
			var v := [str(r[0]), ("» " if r[10] else "") + str(r[1]), str(r[2]), str(r[3]), str(r[4]), str(r[5]), ("+" if int(r[8]) > 0 else "") + str(r[8]), str(r[9])]
			for j in v.size(): sutun[j] += "\n" + v[j]
		sutun[1] += "\n\nGRUBUMUZUN MAÇLARI"
		for j in [0, 2, 3, 4, 5, 6, 7]: sutun[j] += "\n\n"
		for m in L.grup_maclarim():
			sutun[0] += "\n" + str(m[0]) + "."; sutun[1] += "\n" + ("» " if m[4] else "") + m[1] + "   " + m[2] + "   " + m[3]
			for j in [2, 3, 4, 5, 6, 7]: sutun[j] += "\n"
		_vr_kupa_gol(L, sutun, 3)
	else:
		_lig_biz.visible = false
		var tavan := 22 if L.kupa_gol_krallari(1).is_empty() else 9   # gol krallığına yer kalsın (bitince Son 16 yerine)
		for tur in L.kupa_turlari():
			if satir_say > tavan: break
			sutun[1] += ("\n" if satir_say > 0 else "") + str(tur[0]); satir_say += 1
			for m in tur[1]:
				sutun[1] += "\n" + ("» " if m[3] else "") + m[0] + "   " + m[1] + "   " + m[2]; satir_say += 1
		if satir_say <= 18: _vr_kupa_gol(L, sutun, mini(5, 21 - satir_say))
	for k in _lig_sutun.size(): _lig_sutun[k].text = sutun[k]
	_lig_alt.text = L.kupa_ozet()
	_lig_eylemler(L)

# 1923 Yolu: geçilen ve sıradaki maçlar (sütun 0 maç no, 1 rakip, 7 zorluk), altında son maçlar
func _yol_ciz(L: Lig) -> void:
	_bas.text = Lig._hb("1923 YOLU", "1923 ROAD") + "  ·  " + ("%d/%d" % [mini(int(L.yol.i), Yol.TOPLAM), Yol.TOPLAM] if L.yol_var() else Lig._hb("Kulübünü seç", "Pick your club"))
	_lig_biz.visible = false
	var sutun: Array = []
	for c in LIG_SUTUN: sutun.append("")
	sutun[0] = "#"; sutun[1] = Lig._hb("RAKİP", "OPPONENT"); sutun[7] = Lig._hb("Zorluk", "Level")
	var A: Array = L.yol_adaylar()
	var ben: Array = L.yol.ben if L.yol_var() else A[posmod(L.kur_yol_takim, A.size())]
	var i0 := int(L.yol.get("i", 0)) if L.yol_var() else 0
	for i in range(maxi(0, i0 - 2), mini(Yol.TOPLAM, i0 + 9)):
		sutun[0] += "\n" + ("✓ " if i < i0 else ("» " if i == i0 else "")) + str(i + 1)
		sutun[1] += "\n" + str(L.kupa_takim(Yol.rakip(L.veri, ben, i)).get("ad", "?"))
		sutun[7] += "\n" + ["Kolay", "Orta", "Zor"][Yol.zorluk(i)]
	for x in L.yol_son_satirlari().slice(0, 5):
		sutun[0] += "\n" + str(x[0]); sutun[1] += "\n" + str(x[1]) + "  " + str(x[2]); sutun[7] += "\n" + ("✓" if x[3] else "✗")
	for k in _lig_sutun.size(): _lig_sutun[k].text = sutun[k]
	_lig_alt.text = L.yol_ozet()
	_lig_eylemler(L)

# kupa gol krallığı (0.10.7): ilk n oyuncu, oyuncu sütun 1'de, gol sütun 7'de (öteki sütunlar boş satırla hizalanır)
func _vr_kupa_gol(L: Lig, sutun: Array, n: int) -> void:
	var GK := L.kupa_gol_krallari(n)
	if GK.is_empty(): return
	var hiza := func():   # bütün sütunlar 1. sütunun satır sayısına (eleme turlarında yalnız 1. sütun dolu)
		var u: int = (sutun[1] as String).count("\n")
		for j in sutun.size():
			if j != 1: sutun[j] += "\n".repeat(maxi(0, u - (sutun[j] as String).count("\n")))
	hiza.call()
	sutun[1] += "\n\nGOL KRALLIĞI"; hiza.call()
	for r in GK:
		sutun[0] += "\n" + str(r[0]) + "."; sutun[1] += "\n" + ("» " if r[5] else "") + str(r[1]) + " (" + str(r[2]) + ")"; sutun[7] += "\n" + str(r[4])
		hiza.call()

func lig_acildi(v: bool) -> void:
	_satir = 0 if v else 9
	menu3d_yerlestir()
