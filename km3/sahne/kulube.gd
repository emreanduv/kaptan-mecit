class_name Kulube
extends Node3D
# Saha kenarı (Emre, 15 Ara 2026: "yedek kulübeleri, yedek kulübesinde ısınan oyuncular ve teknik ekip, çıkış tüneli gibi
# detaylar… gerçekçi kaliteli profesyonel bir futbol oyunu"): iki yedek kulübesi (pleksi çatılı, takım renginde koltuklar),
# teknik alan çizgileri, kulübede oturan yedekler ve yardımcı antrenör, teknik alanda ayakta maçı izleyen teknik direktör,
# dördüncü hakem, kenarda yelekle ısınan yedekler ve ana tribünün altından sahaya uzanan körüklü çıkış tüneli.
# Kulübeler yayın kamerasının karşısındaki kenarda (X−): maç oynanırken görünür; tünel ana tribün tarafında (X+), devre arası
# ve maç sonu sinematiklerinde oyuncular buraya yürür (ana.gd _tunel()). Yalnız görünüş: maç kuralına ve skora dokunmaz.
# Dünya: X = x − 34, Z = y − 52.5 (Stadyum ile aynı).

const PW := 68.0
const PL := 105.0
const KX := -39.6           # kulübe ortası (X); ön kenar −38.6 (pano hizası), arka duvar −40.6
const KZ := 9.5             # kulübe ortaları ±KZ (ev sahibi Z−)
const KL := 8.0             # kulübe uzunluğu
const KOLTUK := 14
const TUNEL_X0 := 36.0      # tünel ağzı (sahaya bakan uç)
const TUNEL_X1 := 41.2      # tribün önü
const ISINMA_X := -36.9     # ısınma koridoru: yan hakem çizgisi (−35.6) ile panolar (−38.5) arası

var hafif := false
var _M = null
var _takim: Array = [0, 1]          # [ev sahibi kulübesi (Z−) takımı, deplasman (Z+)]
var _oturan: Array = []             # [{f, p, takim, egil, yan, sevinc}]
var _hoca: Array = []               # [{f, p, takim, pos, hedef, bek, jest, kol}]
var _isinan: Array = []             # [{f, p, takim, pos, hedef, bek, hiz}]
var _dorduncu: Dictionary = {}

func kur(M, ev_takim: int) -> void:
	_M = M
	_takim = [ev_takim, 1 - ev_takim]
	var rng := RandomNumberGenerator.new(); rng.seed = 1923
	for k in 2:
		var z := -KZ if k == 0 else KZ
		var kit: Dictionary = M.T[_takim[k]].kit
		_kulube(z, Color(kit.c1))
		_teknik_alan(z)
		_insanlar(k, z, kit, rng)
	_tunel()
	_dorduncu_hakem()

# ---------- yapı ----------
func _mat(c: Color, alfa := 1.0, parlak := .6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c, alfa); m.roughness = parlak
	if alfa < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.metallic_specular = .9; m.roughness = .08
	return m

func _kutu(boyut: Vector3, poz: Vector3, m: Material, ust: Node3D = self, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = boyut
	mi.mesh = bm; mi.material_override = m; mi.position = poz
	if not golge: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi

func _kulube(z: float, renk: Color) -> void:
	var g := Node3D.new(); g.position = Vector3(KX, 0, z); add_child(g)
	var beton := _mat(Color("#3b4248"), 1.0, .9)
	var cerceve := _mat(Color("#1d2126"), 1.0, .35)
	var pleksi := _mat(Color("#cfe3f0"), .22)
	var koltuk := _mat(renk.darkened(.08), 1.0, .3)
	_kutu(Vector3(2.0, .12, KL), Vector3(0, .06, 0), beton, g)                       # zemin
	_kutu(Vector3(.14, 2.35, KL), Vector3(-1.0, 1.175, 0), beton, g)                 # arka duvar
	_kutu(Vector3(.02, 1.1, KL - .1), Vector3(-.92, 1.55, 0), _mat(renk.darkened(.55), 1.0, .5), g, false)   # arka duvar kaplaması
	for s in [-1.0, 1.0]:
		_kutu(Vector3(2.0, 2.2, .04), Vector3(0, 1.22, s * (KL / 2 - .02)), pleksi, g, false)   # yan camlar
		_kutu(Vector3(.06, 2.3, .06), Vector3(.97, 1.15, s * (KL / 2 - .03)), cerceve, g)       # ön dikmeler
	# çatı: sahaya doğru alçalan pleksi kubbe, çelik çerçeve
	var cati := _kutu(Vector3(2.25, .04, KL + .1), Vector3(.05, 2.32, 0), pleksi, g, false)
	cati.rotation.z = -.13
	var on := _kutu(Vector3(.08, .08, KL + .1), Vector3(1.05, 2.18, 0), cerceve, g)
	on.rotation.z = -.13
	_kutu(Vector3(.08, .08, KL + .1), Vector3(-.98, 2.42, 0), cerceve, g)
	# koltuklar: sahaya dönük, takım renginde kabuk koltuk
	var ara := (KL - .5) / KOLTUK
	for i in KOLTUK:
		var kz := -KL / 2 + .25 + ara * (i + .5)
		_kutu(Vector3(.46, .07, .44), Vector3(-.45, .44, kz), koltuk, g)
		_kutu(Vector3(.06, .52, .44), Vector3(-.7, .7, kz), koltuk, g)
		_kutu(Vector3(.06, .42, .06), Vector3(-.45, .21, kz), cerceve, g, false)
	# önde alçak korkuluk (yedeklerin ayakları sahadan görünmesin diye değil, kulübenin kendisi: dolgulu ön set)
	_kutu(Vector3(.1, .32, KL - .2), Vector3(.96, .16, 0), cerceve, g)

# teknik alan: kulübenin iki yanından 1 m taşan, taç çizgisine 1 m kalan kesik beyaz çizgi
func _teknik_alan(z: float) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color("#f2f2ee"); m.roughness = .9
	var x0 := -38.45; var x1 := -35.0
	var z0 := z - KL / 2 - 1.0; var z1 := z + KL / 2 + 1.0
	var kesik := func(a: Vector3, b: Vector3):
		var d := b - a; var n := int(d.length() / 1.0)
		for i in n:
			var t := (i + .3) / float(n)
			var c := a + d * t
			var bm := Vector3(.1, .012, .6) if absf(d.z) > absf(d.x) else Vector3(.6, .012, .1)
			_kutu(bm, c + Vector3(0, .006, 0), m, self, false)
	kesik.call(Vector3(x1, 0, z0), Vector3(x1, 0, z1))
	kesik.call(Vector3(x0, 0, z0), Vector3(x1, 0, z0))
	kesik.call(Vector3(x0, 0, z1), Vector3(x1, 0, z1))

# körüklü çıkış tüneli: ana tribünün altından sahaya uzanır; içi karanlık, halkaları açık renk
func _tunel() -> void:
	var g := Node3D.new(); add_child(g)
	var boy := TUNEL_X1 - TUNEL_X0
	var orta := (TUNEL_X0 + TUNEL_X1) / 2.0
	var dis := _mat(Color("#1c2a3b"), 1.0, .55); dis.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ic := _mat(Color("#07090c"), 1.0, .95)
	ic.cull_mode = BaseMaterial3D.CULL_DISABLED
	var halka := _mat(Color("#c9ced4"), 1.0, .4)
	var cm := CylinderMesh.new(); cm.top_radius = 1.75; cm.bottom_radius = 1.75; cm.height = boy
	cm.cap_top = false; cm.cap_bottom = false; cm.radial_segments = 28
	var tup := MeshInstance3D.new(); tup.mesh = cm; tup.material_override = dis
	tup.rotation.z = PI / 2; tup.position = Vector3(orta, .95, 0); g.add_child(tup)
	var cm2 := CylinderMesh.new(); cm2.top_radius = 1.68; cm2.bottom_radius = 1.68; cm2.height = boy - .2
	cm2.cap_top = false; cm2.cap_bottom = false; cm2.radial_segments = 28
	var ici := MeshInstance3D.new(); ici.mesh = cm2; ici.material_override = ic
	ici.rotation.z = PI / 2; ici.position = Vector3(orta + .1, .95, 0); g.add_child(ici)
	_kutu(Vector3(.1, 2.8, 3.4), Vector3(TUNEL_X1 - .4, 1.3, 0), ic, g, false)          # dipte karanlık (soyunma odası koridoru)
	var n := int(boy / .9)
	for i in n + 1:
		var tm := TorusMesh.new(); tm.inner_radius = 1.72; tm.outer_radius = 1.82; tm.rings = 28; tm.ring_segments = 6
		var r := MeshInstance3D.new(); r.mesh = tm; r.material_override = halka
		r.rotation.z = PI / 2; r.position = Vector3(TUNEL_X0 + boy * i / float(n), .95, 0); g.add_child(r)
	# zemine gömülü kısım görünmesin: tünel tabanı (kauçuk yol)
	_kutu(Vector3(boy + .3, .05, 3.3), Vector3(orta, .025, 0), _mat(Color("#2a2f35"), 1.0, .95), g, false)

# ---------- insanlar ----------
func _renk(forma: String, serit: String, sort: String, tozluk: String, rng: RandomNumberGenerator, stil := -1) -> Dictionary:
	var tenler := ["#f1c9a5", "#e0ac7e", "#c68a5a", "#8d5a3b", "#f5d6b8", "#d9a27a"]
	var saclar := ["#1c1510", "#2a1a10", "#4a3020", "#111111", "#6b4a2b", "#8a8a8a"]
	return {"forma": forma, "serit": serit, "sort": sort, "tozluk": tozluk, "ten": tenler[rng.randi() % tenler.size()],
		"sac": saclar[rng.randi() % saclar.size()], "stil": stil if stil >= 0 else rng.randi() % 3}

func _oy(takim: int, x: float, y: float):
	var p := Mac.Oy.new()
	p.role = "O"; p.team = takim; p.x = x; p.y = y
	return p

# dünya → motor
static func _m(w: Vector3) -> Vector2: return Vector2(w.x + PW / 2, w.z + PL / 2)

func _yelek(kit: Dictionary) -> String:
	# ısınma yeleği: formadan ayrışan fosforlu renk
	var c := Color(kit.c1)
	return "#ff7a1a" if absf(c.h - .22) < .12 and c.s > .4 else "#c8f23a"

func _insanlar(k: int, z: float, kit: Dictionary, rng: RandomNumberGenerator) -> void:
	var takim: int = _takim[k]
	var c1: String = kit.c1; var c2: String = kit.c2
	var koyu := Color(c1).darkened(.45).to_html(false)
	var ara := (KL - .5) / KOLTUK
	var yon := 1.0 if k == 0 else -1.0        # kulübenin orta çizgiye bakan ucu: teknik ekip oraya oturur
	var dolu: Array = []
	# yardımcı antrenör ve kondisyoner orta çizgiye yakın uçta; yedekler (biri kaleci) yanlarında
	var kisi := 9 if not hafif else 6
	for j in kisi:
		dolu.append(KOLTUK - 1 - j if yon > 0 else j)
	for j in dolu.size():
		var i: int = dolu[j]
		var kz := z - KL / 2 + .25 + ara * (i + .5)
		var r: Dictionary
		if j == 0: r = _renk("#2b303a", "#e9e9e6", "#23262d", "#141414", rng)                 # yardımcı antrenör (koyu ceket)
		elif j == 1: r = _renk(koyu, c2, "#1d2228", "#1d2228", rng)                         # kondisyoner (takım eşofmanı)
		elif j == 2: r = _renk("#3ec46d" if takim == 1 else "#f3d35a", "#1d1d1d", "#1d1d1d", "#1d1d1d", rng)   # yedek kaleci
		else: r = _renk(c1, c2, "#1d2228", "#1d2228", rng)                                  # yedekler: maç eşofmanı
		var f := Futbolcu.new(); add_child(f)
		f.kur(r, 0, .95 + rng.randf() * .07)
		f.position = Vector3(KX - .45, 0, kz)
		f.yaw = PI / 2
		var e := rng.randf_range(0, .5); var y := rng.randf_range(-.6, .6)
		f.otur(e, y)
		var p = _oy(takim, f.position.x + PW / 2, kz + PL / 2)
		_oturan.append({"f": f, "p": p, "takim": takim, "egil": e, "yan": y, "sevinc": false, "kz": kz})
	# teknik direktör: teknik alanda ayakta
	var h := Futbolcu.new(); add_child(h)
	h.kur(_renk("#2b303a", "#e9e9e6", "#23262d", "#0f0f0f", rng, 1), 0, 1.0)     # takım elbise, beyaz gömlek
	var hp = _oy(takim, -36.4 + PW / 2, z + PL / 2)
	_hoca.append({"f": h, "p": hp, "takim": takim, "pos": Vector2(hp.x, hp.y), "hedef": Vector2(hp.x, hp.y), "bek": 2.0, "jest": 5.0 + rng.randf() * 6.0, "kol": 0.0, "z": z})
	# ısınan yedekler: yelek, kenarda koşar adım gider gelir, arada esner
	var yelek := _yelek(kit)
	var n := 3 if not hafif else 2
	for j in n:
		var w := Futbolcu.new(); add_child(w)
		w.kur(_renk(yelek, yelek, c2 if Mac.renk_farki(c2, yelek) > 60 else "#1d2228", c1, rng), 0, .96 + rng.randf() * .06)
		var zz := (-1.0 if k == 0 else 1.0) * rng.randf_range(24.0, 44.0)
		var wp = _oy(takim, ISINMA_X + PW / 2, zz + PL / 2)
		_isinan.append({"f": w, "p": wp, "takim": takim, "pos": Vector2(wp.x, wp.y), "hedef": Vector2(wp.x, wp.y),
			"bek": rng.randf_range(.5, 4.0), "hiz": rng.randf_range(2.4, 3.6), "k": k})

func _dorduncu_hakem() -> void:
	var f := Futbolcu.new(); add_child(f)
	f.kur({"forma": "#161616", "serit": "#f4f4f4", "sort": "#161616", "tozluk": "#161616", "ten": "#b98663", "sac": "#1c1510", "stil": 1}, 0, 1.0)
	var p = _oy(9, -36.2 + PW / 2, PL / 2)
	_dorduncu = {"f": f, "p": p}
	# dördüncü hakemin masası: iki kulübenin arasında
	_kutu(Vector3(.7, .75, 1.4), Vector3(-39.2, .375, 0), _mat(Color("#20252b"), 1.0, .5))
	_kutu(Vector3(.72, .04, 1.42), Vector3(-39.2, .77, 0), _mat(Color("#d8dde2"), 1.0, .4))

# ---------- her kare ----------
func guncelle(dt: float, M, gol: int, now: float) -> void:
	if M == null: return
	var b = M.ball
	# teknik direktör: teknik alanın önünde, topun hizasına doğru birkaç adım; ara sıra kolunu uzatıp yön verir
	for h: Dictionary in _hoca:
		var f: Futbolcu = h.f; var p = h.p
		h.bek -= dt; h.jest -= dt
		if h.bek <= 0.0:
			var tz := clampf(float(b.y) - PL / 2, h.z - 3.2, h.z + 3.2)
			h.hedef = Vector2(randf_range(-37.4, -35.4) + PW / 2, tz + PL / 2)
			h.bek = randf_range(2.5, 6.0)
		_yuru(h, dt, 1.3)
		f.position = Vector3(h.pos.x - PW / 2, 0, h.pos.y - PL / 2)
		f.poz(p, M, now, gol)     # kendi golünde sevinir, yenilen golde başını eğer
		_topa_bak(f, h.pos, b, dt, p)
		var hedef_kol := 0.0
		if h.jest < 0.0:
			hedef_kol = 1.0
			if h.jest < -1.3: h.jest = randf_range(6.0, 12.0)
		h.kol = move_toward(h.kol, hedef_kol, dt * 4.0)
		if gol < 0: f.kol_bindir("omuzR", Vector3(-1.45, 0, .15), h.kol)
	# kulübe: kendi takımı gol atınca yedekler ve ekip ayağa fırlar, sevinir; sonra yeniden oturur
	for o: Dictionary in _oturan:
		var f: Futbolcu = o.f
		if gol >= 0 and gol == o.takim:
			if not o.sevinc: o.sevinc = true; f.position.x = KX + .25
			f.poz(o.p, M, now, gol)
		elif o.sevinc:
			o.sevinc = false; f.position.x = KX - .45; f.yaw = PI / 2; f.otur(o.egil, o.yan)
	# ısınanlar: koşu koridorunda gidip gelir
	for w: Dictionary in _isinan:
		var f: Futbolcu = w.f; var p = w.p
		w.bek -= dt
		var var_mi: bool = (w.hedef as Vector2).distance_to(w.pos) > .2
		if not var_mi and w.bek <= 0.0:
			var yon := -1.0 if w.k == 0 else 1.0
			w.hedef = Vector2(ISINMA_X + randf_range(-.4, .4) + PW / 2, yon * randf_range(22.0, 46.0) + PL / 2)
			w.bek = randf_range(1.5, 5.0); w.hiz = randf_range(2.2, 3.8)
		_yuru(w, dt, w.hiz)
		f.position = Vector3(w.pos.x - PW / 2, 0, w.pos.y - PL / 2)
		f.poz(p, M, now, gol if gol == w.takim else -1)
		if not var_mi: _topa_bak(f, w.pos, b, dt, p)
	# dördüncü hakem: iki kulübenin arasında, topa bakar
	if not _dorduncu.is_empty():
		var f: Futbolcu = _dorduncu.f
		f.position = Vector3(-36.2, 0, 0)
		f.poz(_dorduncu.p, M, now, -1)
		_topa_bak(f, Vector2(_dorduncu.p.x, _dorduncu.p.y), b, dt, _dorduncu.p)

func _yuru(h: Dictionary, dt: float, hiz: float) -> void:
	var p = h.p
	var fark: Vector2 = (h.hedef as Vector2) - (h.pos as Vector2)
	var d := fark.length()
	var v := Vector2.ZERO
	if dt > 0.0 and d > .15: v = fark / d * minf(hiz, d * 1.5)
	h.pos += v * dt
	p.x = h.pos.x; p.y = h.pos.y
	p.anim += v.length() * dt
	p.vx = v.x; p.vy = v.y
	if v.length() > .3: p.dx = v.x; p.dy = v.y

func _topa_bak(f: Futbolcu, pos: Vector2, b, dt: float, p) -> void:
	var bak := Vector2(b.x, b.y) - pos
	if Vector2(p.vx, p.vy).length() <= .3 and bak.length() > .01:
		f.yaw = lerp_angle(f.yaw, atan2(bak.x, bak.y), minf(1.0, dt * 3.0))
