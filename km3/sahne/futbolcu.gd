# Kaptan Mecit 3 — iskeletli futbolcu. Gövde: Quaternius UAL mankeni (CC0), araclar/futbolcu/govde.py ile bu iskelete taşınır (veri/govde.json); yoksa yordamsal gövde.
# Gövde, uzuvlar ve baş yordamsal üretilir; köşelere renk bölgesi işlenir (forma, şerit, şort, tozluk, krampon, ten, saç, eldiven).
# Hareketler motorun oyuncu durumundan üretilir: koşu/depar, nefes, kaleci hazır duruşu ve uçuşu, şut, kayma, düşme, gol sevinci.
extends Node3D
class_name Futbolcu

const KEMIK := ["kok", "kalca", "bel", "gogus", "boyun", "bas", "omuzL", "dirsekL", "omuzR", "dirsekR", "bacakL", "dizL", "bilekL", "bacakR", "dizR", "bilekR"]
const BAG := {
	"kok": Vector3(0, 0, 0), "kalca": Vector3(0, .95, 0), "bel": Vector3(0, 1.08, 0), "gogus": Vector3(0, 1.28, 0), "boyun": Vector3(0, 1.5, 0), "bas": Vector3(0, 1.6, 0),
	"omuzL": Vector3(-.2, 1.44, 0), "dirsekL": Vector3(-.23, 1.15, 0), "omuzR": Vector3(.2, 1.44, 0), "dirsekR": Vector3(.23, 1.15, 0),
	"bacakL": Vector3(-.095, .93, 0), "dizL": Vector3(-.1, .5, .01), "bilekL": Vector3(-.1, .085, 0),
	"bacakR": Vector3(.095, .93, 0), "dizR": Vector3(.1, .5, .01), "bilekR": Vector3(.1, .085, 0)}
const EBEVEYN := {"kalca": "kok", "bel": "kalca", "gogus": "bel", "boyun": "gogus", "bas": "boyun", "omuzL": "gogus", "dirsekL": "omuzL",
	"omuzR": "gogus", "dirsekR": "omuzR", "bacakL": "kalca", "dizL": "bacakL", "bilekL": "dizL", "bacakR": "kalca", "dizR": "bacakR", "bilekR": "dizR"}

# ---------- taban geometri (bir kez üretilir, tüm futbolcular paylaşır) ----------
static var _taban: Dictionary = {}
static var hafif := false   # Quest / telefon: daha az üçgen
static var seremoni := false   # maç önü dizilişi: kaleciler de hazır duruşa geçmez, düz durur
# Gerçek gövde modeli (Quaternius UAL mankeni, CC0; araclar/futbolcu/govde.py ile KM3 iskeletine taşınır). Yoksa yordamsal gövde.
static var _model: Dictionary = {}
static var _bag: Dictionary = BAG
static var _bas_fark := Vector3.ZERO   # göz/kaş/saç ekleri: yeni baş merkezi − eski baş merkezi (baş kemiğine göre)
static var _sirt_z := -.138
static func _model_yukle() -> void:
	if not _model.is_empty(): return
	_model = {"yok": true}
	if not FileAccess.file_exists("res://veri/govde.json"): return
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://veri/govde.json"))
	if j == null or not j.has("BAG"): return
	_model = j
	var b := {}
	for k in j.BAG: b[k] = Vector3(j.BAG[k][0], j.BAG[k][1], j.BAG[k][2])
	_bag = b
	var m: Array = j.bas_merkez
	_bas_fark = Vector3(m[0], m[1], m[2]) - b["bas"] - Vector3(0, .1, .005)
	_bas_fark.z = float(j.get("goz_z", .11)) - .006 - b["bas"].z - .103
	_sirt_z = float(j.sirt_z) - b["gogus"].z - .008
static func _modelden(Y: Yapici) -> bool:
	_model_yukle()
	if _model.has("yok"): return false
	var d: Dictionary = _model.hafif if hafif else _model.tam
	Y.pos = _v3(Marshalls.base64_to_raw(d.pos).to_float32_array())
	Y.nor = _v3(Marshalls.base64_to_raw(d.nor).to_float32_array())
	var bi := Marshalls.base64_to_raw(d.bi); var bw := Marshalls.base64_to_raw(d.bw)
	Y.bones = PackedInt32Array(); Y.weights = PackedFloat32Array()
	Y.bones.resize(bi.size()); Y.weights.resize(bw.size())
	for i in bi.size():
		Y.bones[i] = bi[i]; Y.weights[i] = bw[i] / 255.0
	Y.bolge = Marshalls.base64_to_raw(d.bol)
	var ix := Marshalls.base64_to_raw(d.idx)
	Y.idx = PackedInt32Array(); Y.idx.resize(ix.size() / 2)
	for i in Y.idx.size(): Y.idx[i] = ix.decode_u16(i * 2)
	return true
static func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var r := PackedVector3Array(); r.resize(f.size() / 3)
	for i in r.size(): r[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return r

static func _k(ad: String) -> int: return KEMIK.find(ad)

class Yapici:
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var bolge := PackedByteArray()
	var idx := PackedInt32Array()
	# kemik: String ya da Callable(v) -> [[ad, ağırlık], ...]; bolge: int ya da Callable(v) -> int
	func ekle(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array, kemik, bolge_f) -> void:
		var taban := pos.size()
		for i in v.size():
			var p := v[i]
			pos.append(p); nor.append(n[i])
			var kb: Array = kemik.call(p) if kemik is Callable else [[kemik, 1.0]]
			var t := 0.0
			for j in 4:
				if j < kb.size(): t += kb[j][1]
			if t == 0: t = 1
			for j in 4:
				if j < kb.size():
					bones.append(Futbolcu._k(kb[j][0])); weights.append(kb[j][1] / t)
				else:
					bones.append(0); weights.append(0.0)
			bolge.append(bolge_f.call(p) if bolge_f is Callable else bolge_f)
		for k in ix: idx.append(taban + k)

# küre (enlem-boylam), ölçek ve öteleme ile
static func _kure(r: float, seg: int, hs: int, olcek := Vector3.ONE, oteleme := Vector3.ZERO) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for y in hs + 1:
		var th := PI * y / hs
		for x in seg + 1:
			var ph := TAU * x / seg
			var d := Vector3(-cos(ph) * sin(th), cos(th), sin(ph) * sin(th))
			v.append(d * r * olcek + oteleme); n.append((d / olcek).normalized())
	for y in hs:
		for x in seg:
			var a := y * (seg + 1) + x; var b := a + seg + 1
			ix.append_array([a, a + 1, b, b, a + 1, b + 1])
	return [v, n, ix]

# a'dan b'ye konik silindir (uçları ayrı küreler kapatır)
static func _silindir(a: Vector3, b: Vector3, r0: float, r1: float, seg: int, hs := 0) -> Array:
	if hs <= 0: hs = 6 if hafif else 14
	if hafif: seg = maxi(6, seg - 2)
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var yon := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(yon.y) > .9 else Vector3.UP
	var u := yon.cross(ref).normalized(); var w := yon.cross(u).normalized()
	var egim := (r0 - r1) / maxf(.001, a.distance_to(b))
	for y in hs + 1:
		var t := float(y) / hs
		var c := a.lerp(b, t); var r := lerpf(r0, r1, t)
		for x in seg + 1:
			var ph := TAU * x / seg
			var rad := u * cos(ph) + w * sin(ph)
			v.append(c + rad * r); n.append((rad + yon * egim).normalized())
	for y in hs:
		for x in seg:
			var i0 := y * (seg + 1) + x; var i1 := i0 + seg + 1
			ix.append_array([i0, i1, i0 + 1, i0 + 1, i1, i1 + 1])
	return [v, n, ix]

static func _kapsul(Y: Yapici, a: Vector3, b: Vector3, r0: float, r1: float, kemik, bolge, seg := 10) -> void:
	var s := _silindir(a, b, r0, r1, seg)
	Y.ekle(s[0], s[1], s[2], kemik, bolge)
	var k0 := _kure(r0, seg, 6, Vector3.ONE, a); Y.ekle(k0[0], k0[1], k0[2], kemik, bolge)
	var k1 := _kure(r1, seg, 6, Vector3.ONE, b); Y.ekle(k1[0], k1[1], k1[2], kemik, bolge)

static func _kutu(boyut: Vector3, merkez: Vector3) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var h := boyut / 2
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var nn := Vector3.ZERO; nn[ax] = sg
			var u := Vector3.ZERO; u[(ax + 1) % 3] = 1
			var w := Vector3.ZERO; w[(ax + 2) % 3] = 1
			var c := merkez + nn * h[ax]
			var b0 := v.size()
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				v.append(c + u * h[(ax + 1) % 3] * q[0] + w * h[(ax + 2) % 3] * q[1]); n.append(nn)
			if sg > 0: ix.append_array([b0, b0 + 1, b0 + 2, b0, b0 + 2, b0 + 3])
			else: ix.append_array([b0, b0 + 2, b0 + 1, b0, b0 + 3, b0 + 2])
	return [v, n, ix]

static func _taban_uret() -> void:
	var Y := Yapici.new()
	if _modelden(Y):
		_taban = {"Y": Y}; return
	# gövde: profil boyunca eliptik kesit
	var prof := [[.86, .15], [.95, .165], [.965, .163], [.975, .161], [1.05, .15], [1.18, .165], [1.3, .195], [1.4, .205], [1.46, .19], [1.5, .1]]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var seg := 14
	for i in prof.size():
		var yy: float = prof[i][0]; var r: float = prof[i][1]
		var dr := 0.0
		if i > 0 and i < prof.size() - 1: dr = (prof[i + 1][1] - prof[i - 1][1]) / (prof[i + 1][0] - prof[i - 1][0])
		for x in seg + 1:
			var ph := TAU * x / seg
			var d := Vector3(sin(ph), 0, cos(ph))
			v.append(Vector3(d.x * r, yy, d.z * r * .66)); n.append(Vector3(d.x, -dr * .6, d.z / .66).normalized())
	for i in prof.size() - 1:
		for x in seg:
			var a := i * (seg + 1) + x; var b := a + seg + 1
			ix.append_array([a, b, a + 1, a + 1, b, b + 1])
	var govde_kemik := func(p: Vector3) -> Array:
		var yy := p.y
		if yy < 1.0: return [["kalca", 1.0]]
		if yy < 1.12: return [["kalca", (1.12 - yy) / .12], ["bel", (yy - 1.0) / .12]]
		if yy < 1.26: return [["bel", (1.26 - yy) / .14], ["gogus", (yy - 1.12) / .14]]
		return [["gogus", 1.0]]
	var govde_bolge := func(p: Vector3) -> int:
		if p.y < .97: return 2
		if p.y > 1.45 and absf(p.x) < .06 and p.z > 0: return 1
		return 0
	Y.ekle(v, n, ix, govde_kemik, govde_bolge)
	_kapsul(Y, Vector3(0, 1.48, 0), Vector3(0, 1.6, 0), .055, .05, "boyun", 5, 8)
	var bas := _kure(.11, 14, 10, Vector3(.9, 1.08, 1), Vector3(0, 1.7, .005))
	Y.ekle(bas[0], bas[1], bas[2], "bas", func(p: Vector3) -> int: return 6 if (p.y > 1.735 or (p.z < -.03 and p.y > 1.62)) else 5)
	for sx in [-1.0, 1.0]:
		var kul := _kure(.025, 6, 4, Vector3.ONE, Vector3(.1 * sx, 1.69, 0)); Y.ekle(kul[0], kul[1], kul[2], "bas", 5)
	for t in [[-1.0, "omuzL", "dirsekL"], [1.0, "omuzR", "dirsekR"]]:
		var s: float = t[0]
		_kapsul(Y, Vector3(s * .2, 1.44, 0), Vector3(s * .23, 1.15, 0), .062, .05, t[1], func(p: Vector3) -> int: return 0 if p.y > 1.3 else 7, 8)
		_kapsul(Y, Vector3(s * .23, 1.15, 0), Vector3(s * .245, .9, .02), .046, .035, t[2], 7, 8)
		var el := _kure(.045, 8, 6, Vector3(.8, 1.2, .6), Vector3(s * .25, .85, .025)); Y.ekle(el[0], el[1], el[2], t[2], 7)
	for t in [[-1.0, "bacakL", "dizL", "bilekL"], [1.0, "bacakR", "dizR", "bilekR"]]:
		var s: float = t[0]
		_kapsul(Y, Vector3(s * .095, .93, 0), Vector3(s * .1, .5, .01), .088, .058, t[1], func(p: Vector3) -> int: return 2 if p.y > .7 else 5, 10)
		_kapsul(Y, Vector3(s * .1, .5, .01), Vector3(s * .1, .1, 0), .056, .038, t[2], func(p: Vector3) -> int: return 5 if p.y > .44 else 3, 10)
		var ay := _kutu(Vector3(.1, .075, .26), Vector3(s * .1, .04, .055)); Y.ekle(ay[0], ay[1], ay[2], t[3], 4)
	_taban = {"Y": Y}

# ---------- örnek ----------
var iskelet: Skeleton3D
var govde: MeshInstance3D
var yaw := 0.0
var faz := randf() * 6.0
var _e: Array = []   # kemik başına Euler (XYZ)
var _kok_y := 0.0

static func _malzeme() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true     # renkler (forma, ten) sRGB onaltılık: doğrusal okunursa açık renkler beyaza kaçıyordu
	m.roughness = .78
	# kumaş dokusu: ince dokuma ağı, üçlü (triplanar) izdüşüm; gövdenin UV'si yok, bu yüzden dünya koordinatından okunur
	m.albedo_texture = _kumas_doku()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 6.25     # dokuma ağının periyodu ≈1 cm
	return m

static var _kumas: ImageTexture = null
static func _kumas_doku() -> ImageTexture:
	if _kumas != null: return _kumas
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new(); r.seed = 7
	for y in 64:
		for x in 64:
			# 4 pikselde bir tekrar eden dokuma (çapraz ağ) + çok hafif lif gürültüsü; renk taşımaz, yalnız yüzeyi kırar
			var agi := .5 + .5 * sin(x * TAU / 4.0) * sin(y * TAU / 4.0)
			var g := .9 + .07 * agi + r.randf_range(-.015, .015)
			im.set_pixel(x, y, Color(g, g, g))
	_kumas = ImageTexture.create_from_image(im)
	return _kumas

static var _mat: StandardMaterial3D = null

func kur(renk: Dictionary, no: int, boy := 1.0, ad := "") -> Futbolcu:
	if _taban.is_empty(): _taban_uret()
	if _mat == null: _mat = _malzeme()
	var Y: Yapici = _taban.Y
	var stil: int = int(renk.get("stil", 0))
	var sac_bolge = renk.sac
	if stil == 1: sac_bolge = Color(renk.ten).lerp(Color(renk.sac), .35).to_html(false)    # kazınmış / çok kısa
	# ten: projektör ışığı ve filmik ton eşlemesinde açık tenler beyaza kaçıyordu; biraz koyulaştır, doygunluğu koru
	var t0 := Color(renk.ten)
	var ten := Color.from_hsv(t0.h, clampf(t0.s * 1.1 + .04, .36, 1.0), minf(t0.v * .9, .8)).to_html(false)
	var R := [renk.forma, renk.serit, renk.sort, renk.tozluk, "#151515", ten, sac_bolge, renk.get("eldiven", ten)]
	var C: Array = []
	for c in R: C.append(Color(c if c != null else ten))
	var col := PackedColorArray(); col.resize(Y.bolge.size())
	for i in Y.bolge.size(): col[i] = C[Y.bolge[i]]
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = Y.pos; a[Mesh.ARRAY_NORMAL] = Y.nor; a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_BONES] = Y.bones; a[Mesh.ARRAY_WEIGHTS] = Y.weights; a[Mesh.ARRAY_INDEX] = Y.idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, _mat)
	iskelet = Skeleton3D.new()
	add_child(iskelet)
	for k in KEMIK: iskelet.add_bone(k)
	for k in KEMIK:
		var i := _k(k)
		if EBEVEYN.has(k):
			iskelet.set_bone_parent(i, _k(EBEVEYN[k]))
			iskelet.set_bone_rest(i, Transform3D(Basis(), _bag[k] - _bag[EBEVEYN[k]]))
		else:
			iskelet.set_bone_rest(i, Transform3D(Basis(), _bag[k]))
	iskelet.reset_bone_poses()
	govde = MeshInstance3D.new()
	govde.mesh = mesh
	iskelet.add_child(govde)
	govde.skeleton = NodePath("..")
	govde.skin = iskelet.create_skin_from_rest_transforms()
	govde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	govde.extra_cull_margin = 2.0
	# sırt: soyadı (üstte) ve numara; göğüs: numara. Hakem ve yan hakemde (no = 0) yazı yok.
	var ba := BoneAttachment3D.new()
	ba.bone_name = "gogus"
	iskelet.add_child(ba)
	var fc := Color(renk.forma)
	var yazi := Renk.okunur(fc, Color("#141414") if fc.get_luminance() > .6 else Color("#f4f4f4"), 3.0)   # büyük yazı: en az 3:1 (turuncu forma, G154)
	if no > 0:
		_forma_yazi(ba, str(no), yazi, 64, .0026, Vector3(0, .06, _sirt_z), Vector3(0, PI, 0))      # sırt numarası
		_forma_yazi(ba, str(no), yazi, 48, .0021, Vector3(0, .06, -_sirt_z), Vector3.ZERO)          # göğüs numarası
	if ad != "":
		var soyad := ad.strip_edges().split(" ")[-1].to_upper().left(12)
		_forma_yazi(ba, soyad, yazi, 40, .0019, Vector3(0, .19, _sirt_z), Vector3(0, PI, 0))       # sırtta soyad
	_yuz_ve_sac(renk, stil)
	scale = Vector3.ONE * boy
	_e.resize(KEMIK.size())
	return self

# forma yazısı: gövde kemiğine bağlı etiket (sırt / göğüs numarası, sırt soyadı)
func _forma_yazi(ba: BoneAttachment3D, metin: String, renk: Color, boyut: int, piksel: float, poz: Vector3, don: Vector3) -> void:
	var l := Label3D.new()
	l.text = metin
	l.font_size = boyut
	l.pixel_size = piksel
	l.outline_size = 0
	l.modulate = renk
	l.position = poz
	l.rotation = don
	l.double_sided = false
	l.shaded = true
	ba.add_child(l)

# Yedek kulübesinde oturuş (Emre, 15 Ara 2026: kulübe, yedekler, teknik ekip). Kalça oturağa (≈.47 m) iner, uyluklar öne
# yatay, baldırlar dik; gövde hafif öne eğik, eller dizlerde. egil 0..1: maç heyecanında öne doğru eğilme.
# Kayıtlı oturma hareketi yok; duruş bir kez kurulur, her karede yeniden hesaplanmaz (kulübede çok kişi var).
func otur(egil := 0.0, yan := 0.0) -> void:
	if iskelet == null: return
	_sifirla()
	_kok_y = -.48
	_x("bacakL", -1.5); _x("bacakR", -1.5); _z("bacakL", -.1 - .05 * yan); _z("bacakR", .1 + .05 * yan)
	_x("dizL", 1.55); _x("dizR", 1.5); _x("bilekL", -.05); _x("bilekR", -.05)
	_x("bel", .12 + .3 * egil); _x("gogus", .05 + .15 * egil); _x("bas", -.1 - .2 * egil); _y("boyun", .25 * yan)
	_s("omuzL", Vector3(-.3 - .25 * egil, 0, -.14)); _s("omuzR", Vector3(-.3 - .25 * egil, 0, .14))
	_x("dirsekL", -1.05); _x("dirsekR", -1.0)
	_uygula()

# el ile poz (hakem kartı, yan hakem bayrağı): kemiği verilen Euler açısına w oranında karıştırır.
# Her karede hareket kaydından sonra çağrılır; w = 0 ise hareket aynen kalır.
func kol_bindir(kemik: String, e: Vector3, w: float) -> void:
	if w <= 0.001 or iskelet == null: return
	var i := _k(kemik)
	if i < 0: return
	var cur: Quaternion = iskelet.get_bone_pose_rotation(i)
	iskelet.set_bone_pose_rotation(i, cur.slerp(Basis.from_euler(e, EULER_ORDER_XYZ).get_rotation_quaternion(), clampf(w, 0.0, 1.0)))

# kemiğe bağlı küçük nesne (kart, bayrak) için bağlantı noktası
func kemik_eki(kemik: String) -> BoneAttachment3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = kemik
	iskelet.add_child(ba)
	return ba

# Yüz ve saç modeli: gözler, kaşlar ve oyuncuya göre saç (kısa / kazınmış / dolgun / kıvırcık / arkadan uzun).
# Kaynak tek tip baş küresi; ekler baş kemiğine bağlı küçük şekiller (oyuncu başına birkaç yüz üçgen).
static var _renk_mat := {}
static func _rm(c: Color) -> StandardMaterial3D:
	var k := c.to_html(false)
	if not _renk_mat.has(k):
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .85; _renk_mat[k] = m
	return _renk_mat[k]

func _parca(ust: Node3D, mesh: Mesh, c: Color, poz: Vector3, olcek := Vector3.ONE) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = _rm(c); mi.position = poz; mi.scale = olcek
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)

static var _kure_m := {}
static func _km(r: float, seg: int) -> SphereMesh:
	var k := "%f/%d" % [r, seg]
	if not _kure_m.has(k):
		var m := SphereMesh.new(); m.radius = r; m.height = r * 2; m.radial_segments = seg; m.rings = maxi(4, seg / 2); _kure_m[k] = m
	return _kure_m[k]

func _yuz_ve_sac(renk: Dictionary, stil: int) -> void:
	var ba0 := BoneAttachment3D.new(); ba0.bone_name = "bas"; iskelet.add_child(ba0)
	var ba := Node3D.new(); ba.position = _bas_fark; ba0.add_child(ba)
	var sac := Color(renk.sac); var ten := Color(renk.ten)
	# baş küresinin merkezi kemiğe göre (0, .1, .005); yüz +Z
	var goz := Color("#141414")
	var golge := ten.darkened(.22)
	for sx in [-1.0, 1.0]:
		_parca(ba, _km(.016, 8), Color("#ece8e0"), Vector3(.034 * sx, .09, .097), Vector3(1.15, .7, .5))   # göz akı
		_parca(ba, _km(.0095, 6), goz, Vector3(.034 * sx, .09, .103))                                        # göz bebeği
		var kas := BoxMesh.new(); kas.size = Vector3(.038, .009, .012)
		_parca(ba, kas, sac.darkened(.25), Vector3(.036 * sx, .11, .1))
		_parca(ba, _km(.024, 6), golge, Vector3(.104 * sx, .08, .0), Vector3(.45, 1.0, .75))                  # kulak
	_parca(ba, _km(.019, 6), golge, Vector3(0, .066, .11), Vector3(.75, 1.35, 1.0))             # burun
	var agiz := BoxMesh.new(); agiz.size = Vector3(.04, .008, .01)
	_parca(ba, agiz, ten.darkened(.55), Vector3(0, .036, .1))
	var seg := 8 if hafif else 12
	match stil:
		2:  # dolgun, üstü uzun
			_parca(ba, _km(.12, seg), sac, Vector3(0, .15, -.012), Vector3(.95, .62, 1.05))
		3:  # kıvırcık / afro
			_parca(ba, _km(.15, seg), sac, Vector3(0, .155, -.025), Vector3(1.0, .82, 1.0))
		4:  # arkadan uzun (omuza doğru)
			_parca(ba, _km(.118, seg), sac, Vector3(0, .14, -.015), Vector3(.97, .6, 1.03))
			var arka := BoxMesh.new(); arka.size = Vector3(.17, .17, .06)
			_parca(ba, arka, sac, Vector3(0, .04, -.085))

func _sifirla() -> void:
	for i in _e.size(): _e[i] = Vector3.ZERO
	_kok_y = 0.0

func _r(ad: String) -> Vector3: return _e[_k(ad)]
func _s(ad: String, v: Vector3) -> void: _e[_k(ad)] = v
func _x(ad: String, v: float) -> void: var e: Vector3 = _e[_k(ad)]; e.x = v; _e[_k(ad)] = e
func _y(ad: String, v: float) -> void: var e: Vector3 = _e[_k(ad)]; e.y = v; _e[_k(ad)] = e
func _z(ad: String, v: float) -> void: var e: Vector3 = _e[_k(ad)]; e.z = v; _e[_k(ad)] = e

func _uygula() -> void:
	_y("kok", yaw)
	for i in KEMIK.size():
		iskelet.set_bone_pose_rotation(i, Basis.from_euler(_e[i], EULER_ORDER_XYZ).get_rotation_quaternion())
	iskelet.set_bone_pose_position(0, Vector3(0, _kok_y, 0))

# motor oyuncusundan duruş: p = Mac.Oy, M = Mac
func _poz_yordamsal(p, M, now: float, gol_takim: int) -> void:
	var dx: float = p.dx; var dy: float = p.dy
	if dx != 0 or dy != 0:
		var t := atan2(dx, dy)
		var d := wrapf(t - yaw, -PI, PI)
		# vuruş anında gövde hemen topun gittiği yöne döner (yavaş dönüşte vuruş topuk gibi görünüyordu)
		yaw += d * (1.0 if M.ball.kicker == p and p.cd > 0 else .3)
	_sifirla()
	_z("omuzL", -.12); _z("omuzR", .12)
	var spd := sqrt(p.vx * p.vx + p.vy * p.vy)
	var a := clampf(spd / 7.5, 0, 1)
	var fz: float = p.anim * 3.9
	var sL := sin(fz); var sR := -sL
	if p.slide > 0 or _yerde(p):
		var kay: bool = p.slide > 0
		_kok_y = .16 if kay else .12
		_x("kalca", -1.25 if kay else -1.5)
		_x("bacakR", -.25 if kay else .1); _x("dizR", .08 if kay else .4); _x("bacakL", .35 if kay else .2); _x("dizL", 1.1 if kay else .5)
		_s("omuzL", Vector3(-.6, 0, -1.0)); _s("omuzR", Vector3(-.2, 0, 1.1)); _x("dirsekL", -.5); _x("bas", .6 if kay else .3)
		_uygula(); return
	if "kafa" in p and p.kafa > 0:
		# kafa vuruşu: sıçra (yarım saniye), kollar dengede açık, baş önce geride sonra topa doğru vurur
		var k: float = clampf(1.0 - p.kafa / .5, 0, 1)
		var h := sin(k * PI)
		_kok_y = .4 * h
		_x("bacakL", -.55 * h); _x("bacakR", -.15 * h); _x("dizL", 1.05 * h); _x("dizR", .6 * h)
		_s("omuzL", Vector3(-.35, 0, -.12 - 1.25 * h)); _s("omuzR", Vector3(-.35, 0, .12 + 1.25 * h)); _x("dirsekL", -.6); _x("dirsekR", -.6)
		var vur := clampf((k - .3) / .25, 0, 1)
		_x("gogus", -.25 + .45 * vur); _x("bas", -.4 + .95 * vur)
		_uygula(); return
	var kaleci: bool = p.role == "G"
	if kaleci and p.ucus > 0:
		_kaleci_ucus(p, M); return
	var top = M.ball
	var top_yakin := sqrt((top.x - p.x) ** 2 + (top.y - p.y) ** 2)
	var adim := .12 + .78 * a
	_x("bacakL", -sL * adim); _x("bacakR", -sR * adim)
	_x("dizL", .06 + a * (.25 + 1.25 * maxf(0, sin(fz - 1.2))))
	_x("dizR", .06 + a * (.25 + 1.25 * maxf(0, sin(fz + PI - 1.2))))
	_x("bilekL", -.25 * a * maxf(0, -sL)); _x("bilekR", -.25 * a * maxf(0, -sR))
	_y("kalca", sL * .12 * a); _y("gogus", -sL * .18 * a); _x("bel", .06 + .22 * a); _x("bas", -.18 * a)
	_x("omuzL", sL * (.18 + .75 * a)); _x("omuzR", sR * (.18 + .75 * a))
	_x("dirsekL", -(.25 + 1.2 * a)); _x("dirsekR", -(.25 + 1.2 * a))
	_kok_y = absf(cos(fz)) * .055 * a - .02 * a
	if spd < .5:
		var n := sin(now / .9 + faz)
		_x("gogus", .02 * n); _z("kalca", .02 * sin(now / 1.6 + faz))
		_x("dirsekL", -.15); _x("dirsekR", -.15)
	if kaleci and p.dive == 1 and spd > 2:
		# plonjon: hareket yönüne yana uzanır
		var yan := signf(p.vx * cos(yaw) - p.vy * sin(yaw))
		_z("kok", -yan * .9); _kok_y = .25
		_s("omuzL", Vector3(-.2, 0, -2.6)); _s("omuzR", Vector3(-.2, 0, 2.6))
	elif kaleci and top.owner == p and not p.ayak:
		# top elde: göğse bastırılmış, iki el topun iki yanında (yürürken de)
		_s("omuzL", Vector3(-.75, 0, -.28)); _s("omuzR", Vector3(-.75, 0, .28)); _x("dirsekL", -1.55); _x("dirsekR", -1.55); _x("bas", .15)
	elif kaleci and top_yakin < 22 and spd < 3 and not seremoni:
		_kok_y = -.1; _x("bacakL", -.45); _x("bacakR", -.45); _x("dizL", .8); _x("dizR", .8); _x("bel", .35)
		_z("bacakL", -.12); _z("bacakR", .12); _s("omuzL", Vector3(-.9, 0, -.45)); _s("omuzR", Vector3(-.9, 0, .45)); _x("dirsekL", -.6); _x("dirsekR", -.6)
	if top.kicker == p and p.cd > .1:
		var k := clampf((p.cd - .1) / .25, 0, 1)
		var sav := sin(k * PI)
		_x("bacakR", -1.35 * sav + .5 * (1 - k)); _x("dizR", .2 + .9 * (1 - k) * k * 2); _x("bacakL", .15); _x("dizL", .25)
		_s("omuzL", Vector3(-.3, 0, -.9)); _s("omuzR", Vector3(.4, 0, .3)); _x("bel", -.05); _y("gogus", .25 * sav)
	if gol_takim == p.team:
		_s("omuzL", Vector3(-2.8, 0, -.35)); _s("omuzR", Vector3(-2.8, 0, .35)); _x("dirsekL", -.2); _x("dirsekR", -.2); _x("bas", -.3)
	elif gol_takim >= 0:
		_x("bel", .45); _x("bas", .35); _x("omuzL", .1); _x("omuzR", .1)
	_uygula()

# kaleci kurtarışı: yükle → yana uç (kollar topa uzanır) → yere düş → kalk. Motor konumu iniş yerinde; görüntü oraya süzülür.
const UCUS_T := 1.5
func _kaleci_ucus(p, M) -> void:
	var fwd: float = M.fwd_of(p.team)
	yaw = 0.0 if fwd > 0 else PI
	if p.ucus_tur == 0:
		# göğüste tutma: çömel, kollar öne, top gövdeye
		var e: float = .7 - p.ucus
		var c := sin(clampf(e / .7, 0, 1) * PI)
		_kok_y = -.18 * c
		_x("bacakL", -.55 * c); _x("bacakR", -.55 * c); _x("dizL", 1.0 * c); _x("dizR", 1.0 * c); _x("bel", .45 * c); _x("bas", .2 * c)
		_s("omuzL", Vector3(-1.25, 0, -.25)); _s("omuzR", Vector3(-1.25, 0, .25)); _x("dirsekL", -1.3); _x("dirsekR", -1.3)
		_uygula(); return
	var e: float = UCUS_T - p.ucus
	var yuk := clampf(e / .12, 0, 1) * (1.0 - clampf((e - .12) / .08, 0, 1))      # kısa çömelme (yük alma)
	var k := smoothstep(.1, .5, e)                                                 # uçuş ilerleyişi
	var kalk := smoothstep(1.05, 1.5, e)                                           # kalkış
	var yuksek: float = clampf(p.ucus_z / 2.0, 0, 1)
	var aci := (1.5 - .45 * yuksek * (1.0 - smoothstep(.55, .75, e))) * k * (1.0 - kalk)   # yüksek topta havada dikçe, inişte yatay
	var s_: float = p.ucus_yan * (1.0 if fwd > 0 else -1.0)
	_z("kok", -s_ * aci)
	var kemer := sin(clampf((e - .1) / .5, 0, 1) * PI) * (.35 + .55 * yuksek)    # havadaki yay
	_kok_y = -.14 * yuk + (.16 * k + kemer) * (1.0 - kalk)        # kök ayak hizasında: yan yatınca gövde yerden ~16 cm
	# kollar başın üstünden topa uzanır, alttaki kol hafif bükük
	var kol := maxf(k, yuk * .4) * (1.0 - kalk)
	_s("omuzL", Vector3(-.25 * kol, 0, -2.75 * kol - .12)); _s("omuzR", Vector3(-.25 * kol, 0, 2.75 * kol + .12))
	_x("dirsekL", -.15); _x("dirsekR", -.15)
	_x("bas", -.15 * k)
	# bacaklar: üstteki bacak dizden bükük, alttaki uzanık
	_x("bacakL", -.2 * k - .5 * yuk); _x("bacakR", -.2 * k - .5 * yuk); _x("dizL", .2 + .7 * yuk + .5 * k * (1 if s_ < 0 else 0)); _x("dizR", .2 + .7 * yuk + .5 * k * (1 if s_ > 0 else 0))
	_z("bacakL", -.2 * k); _z("bacakR", .2 * k)
	if kalk > 0:
		_x("bel", .5 * sin(kalk * PI)); _x("dizL", .9 * sin(kalk * PI)); _x("dizR", .9 * sin(kalk * PI))
	# görüntü eski yerden iniş yerine süzülür
	var o: Vector2 = p.ucus_ofs * (1.0 - smoothstep(.1, .55, e))
	position += Vector3(o.x, 0, o.y)
	_uygula()

# =================== Kaptan Mecit 3: gerçek hareket (CMU hareket yakalama) ===================
# Yürüme / koşu / depar döngüleri ve vuruş, gerçek insan kayıtlarından bizim iskelete aktarıldı (araclar/mocap/donustur.py).
# Hıza göre iki komşu döngü harmanlanır; adım evresi oyuncunun gerçekten katettiği yola bağlıdır (ayak kaymaz).
static var _hareket: Dictionary = {}
var _evre := 0.0
var _egim := 0.0
var _egim_t := 0.0
var _egim_yaw := 0.0
var _son_yol := -1.0
var _kat := 0                # 0 ayakta, 1 kayıyor, 2 yerde (düşüş/kalkış)
var _gecis := 0.0
var _makas := false          # bu kafa topu makas vuruşu olarak mı oynanıyor
var _kafa_onceki := 0.0
var _elde := 0.0             # kaleci topu elinde tutuyordu (sn önce sıfırlanır)
var _atis_klip := ""         # kalecinin seçtiği atış: gk_yuvarla / gk_atis / gk_vole
var _q: Array = []

static func _hareket_yukle() -> void:
	if not _hareket.is_empty(): return
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://veri/hareket.json"))
	if j == null: _hareket = {"yok": true}; return
	for ad in j.klipler:
		var k: Dictionary = j.klipler[ad]
		var kareler: Array = []
		for f in k.kare:
			var qs: Array = []
			for q in f: qs.append(Quaternion(q[0], q[1], q[2], q[3]))
			kareler.append(qs)
		k["Q"] = kareler
		_hareket[ad] = k

static func _ornek(k: Dictionary, evre: float, dongu := true) -> Array:
	var Q: Array = k.Q
	var n := Q.size()
	var x := evre * (n if dongu else n - 1)
	var i0 := int(floor(x)); var t := x - i0
	var a: Array = Q[posmod(i0, n) if dongu else clampi(i0, 0, n - 1)]
	var b: Array = Q[posmod(i0 + 1, n) if dongu else clampi(i0 + 1, 0, n - 1)]
	var r: Array = []
	for i in a.size(): r.append((a[i] as Quaternion).slerp(b[i], t))
	return r

static func _klip_kok(k: Dictionary, evre: float, dongu := true) -> float:
	var Y: Array = k.kok_y
	var n := Y.size()
	var x := evre * (n if dongu else n - 1)
	var i0 := int(floor(x)); var t := x - i0
	var a: float = Y[posmod(i0, n) if dongu else clampi(i0, 0, n - 1)]
	var b: float = Y[posmod(i0 + 1, n) if dongu else clampi(i0 + 1, 0, n - 1)]
	return lerpf(a, b, t)

# Duruşlar arası geçiş yumuşatılır: ayakta → koşu, koşu → vuruş, kaleci duruşu → uçuş artık bir karede sıçramaz.
var _son_now := -1.0
func poz(p, M, now: float, gol_takim: int) -> void:
	_poz_ham(p, M, now, gol_takim)
	var dt := now - _son_now if _son_now >= 0 else 1.0
	_son_now = now
	if dt <= 0 or dt > .25 or _q.size() != KEMIK.size() + 1:
		_q = []
		for i in KEMIK.size(): _q.append(iskelet.get_bone_pose_rotation(i))
		_q.append(iskelet.get_bone_pose_position(0))
		return
	var hizli: bool = (p.role == "G" and p.ucus > 0) or (M.ball.kicker == p and p.cd > .1)
	# koşu ↔ kayma ↔ yerde ↔ kalkış geçişlerinde kısa harmanlama: duruş bir karede sıçramaz (15 Ara 2026)
	var kat: int = 1 if p.slide > 0 else (2 if _yerde(p) else 0)
	if kat != _kat:
		_gecis = .22 if not (_kat == 1 and kat == 2) else .12
		_kat = kat
	_gecis = maxf(0.0, _gecis - dt)
	var f := 1.0 - exp(-dt * (30.0 if hizli else (7.0 if _gecis > 0 else 16.0)))
	for i in KEMIK.size():
		var h: Quaternion = iskelet.get_bone_pose_rotation(i)
		var q: Quaternion = (_q[i] as Quaternion).slerp(h, f)
		_q[i] = q; iskelet.set_bone_pose_rotation(i, q)
	var kp: Vector3 = (_q[KEMIK.size()] as Vector3).lerp(iskelet.get_bone_pose_position(0), f)
	_q[KEMIK.size()] = kp; iskelet.set_bone_pose_position(0, kp)

func _kafa_mocap(p) -> void:
	var dx: float = p.dx; var dy: float = p.dy
	if dx != 0 or dy != 0: yaw += wrapf(atan2(dx, dy) - yaw, -PI, PI) * .3
	var K: Dictionary = _hareket.kafa
	var k: float = clampf(1.0 - p.kafa / .5, 0, 1)          # 0 → 1, tepe ortada (motor topu başın hizasında oynar)
	var q := _ornek(K, k, false)
	var vur := clampf((k - .35) / .25, 0, 1)                 # baş önce geride, sonra topa doğru
	var gogus_ek := Quaternion(Vector3.RIGHT, -.22 + .42 * vur)
	var bas_ek := Quaternion(Vector3.RIGHT, -.35 + .85 * vur)
	# kollar: kafa vuruşunda denge ve rakibe karşı kaldıraç için yana-öne açılır (kayıtta kollar sarkık)
	var h := sin(k * PI)
	var kol := {"omuzL": Vector3(-.45 * h, 0, -.15 - 1.05 * h), "omuzR": Vector3(-.45 * h, 0, .15 + 1.05 * h), "dirsekL": Vector3(-.55 * h - .15, 0, 0), "dirsekR": Vector3(-.55 * h - .15, 0, 0)}
	iskelet.set_bone_pose_rotation(0, Quaternion(Vector3.UP, yaw))
	for i in range(1, KEMIK.size()):
		var r: Quaternion = q[i]
		if i == _k("gogus"): r = r * gogus_ek
		elif i == _k("bas"): r = r * bas_ek
		elif kol.has(KEMIK[i]): r = Basis.from_euler(kol[KEMIK[i]], EULER_ORDER_XYZ).get_rotation_quaternion()
		iskelet.set_bone_pose_rotation(i, r)
	iskelet.set_bone_pose_position(0, Vector3(0, maxf(0.0, _klip_kok(K, k, false)) * .88, 0))

# kaydın bir anını iskelete basar: kök = yön (+ isteğe bağlı yatma), öbür kemikler kayıttan, kök yüksekliği kayıttan
func _klip_bas(K: Dictionary, ev: float, y_carp := 1.0) -> void:
	var q := _ornek(K, ev, false)
	iskelet.set_bone_pose_rotation(0, Quaternion(Vector3.UP, yaw))
	for i in range(1, KEMIK.size()): iskelet.set_bone_pose_rotation(i, q[i])
	iskelet.set_bone_pose_position(0, Vector3(0, _klip_kok(K, ev, false) * y_carp, 0))

static func _klip_dizi(K: Dictionary, alan: String, ev: float) -> float:
	var Y: Array = K[alan]
	var x := clampf(ev, 0, 1) * (Y.size() - 1)
	var i0 := int(floor(x))
	return lerpf(float(Y[i0]), float(Y[mini(i0 + 1, Y.size() - 1)]), x - i0)

# kayıt karesi (30 fps özgün) → evre; parça parça doğrusal zaman eşlemesi
static func _zaman_esle(e: float, noktalar: Array) -> float:
	for i in range(1, noktalar.size()):
		var a: Vector2 = noktalar[i - 1]; var b: Vector2 = noktalar[i]
		if e <= b.x or i == noktalar.size() - 1:
			return lerpf(a.y, b.y, clampf((e - a.x) / maxf(b.x - a.x, .001), 0, 1))
	return noktalar[-1].y

func _kaleci_mocap(p, M) -> void:
	var fwd: float = M.fwd_of(p.team)
	yaw = 0.0 if fwd > 0 else PI
	if p.ucus_tur == 0:
		var T: Dictionary = _hareket.tutma
		_klip_bas(T, clampf((.7 - p.ucus) / .7, 0, 1) * .9 + .05)
		return
	var e: float = UCUS_T - p.ucus
	var s_: float = p.ucus_yan * (1.0 if fwd > 0 else -1.0)
	var K: Dictionary = _hareket.plonjon_sol if s_ > 0 else _hareket.plonjon_sag
	# oyunun 1,5 sn'lik kurtarışı: yük alma → uçuş (top elde) → yere iniş → kalkış; kayıt kareleri (30 fps) buna eşlenir
	var f := _zaman_esle(e, [Vector2(0, 6), Vector2(.12, 16), Vector2(.55, 40), Vector2(1.05, 64), Vector2(1.5, 92)])
	var ev := clampf((f / 2.0) / float(K.kare.size() - 1), 0, 1)
	_klip_bas(K, ev)
	# görüntü eski yerden iniş yerine, kaydın yanal yolu kadar süzülür
	var o: Vector2 = p.ucus_ofs * (1.0 - clampf(_klip_dizi(K, "yan", ev), 0, 1))
	position += Vector3(o.x, 0, o.y)

# Kayarak müdahale (15 Ara 2026): önceden 1,8 sn'lik kaydın 3-36. kareleri oyunun 0,42 sn'sine sıkıştırılıyordu (≈4 kat hız,
# "komik ve keskin"). Şimdi motorun kayışı (0,42 sn) yalnız yere iniş + kayış karelerine, kaydın kendi hızına yakın eşlenir;
# kayıştan sonraki yerde kalış ve kalkış dus süresinde kendi hızında oynar (_yerde_mocap). İki kayıt: düz (soccer tackle 2)
# ve yandan (soccer tackle).
const KAYMA_ARALIK := [Vector2(9, 24), Vector2(27, 36)]     # özgün 30 fps kareler: motorun kayışına denk gelen kısım
func _kayma_klip(tur: int) -> Dictionary: return _hareket.kayma2 if tur == 1 and _hareket.has("kayma2") else _hareket.kayma

static func _kare_ev(K: Dictionary, f: float) -> float:   # özgün 30 fps kare → klip evresi (alt örneklenmiş kayıtlar dahil)
	var adim: float = 30.0 / float(K.get("fps", 30.0))
	return clampf((f / adim) / float(K.kare.size() - 1), 0, 1)

func _kayma_mocap(p) -> void:
	var dx: float = p.dx; var dy: float = p.dy
	if dx != 0 or dy != 0: yaw = atan2(dx, dy)
	var tur: int = int(p.kayma_tur) if "kayma_tur" in p else 0
	var yan := tur == 1 and _hareket.has("kayma2")
	var K := _kayma_klip(tur)
	var a: Vector2 = KAYMA_ARALIK[1 if yan else 0]
	var k: float = clampf(1.0 - p.slide / .42, 0, 1)
	_klip_bas(K, _kare_ev(K, lerpf(a.x, a.y, k)))

func _yerde(p) -> bool: return "dus" in p and p.dus > 0

# yerdeki oyuncu: motorun dus zamanına bağlı tek bir zaman çizgisi (kayıtların kendi hızı, 30 fps özgün kareler)
#   dus_tur 0   öne düşüş (soccer trip 9-36) → yerde kalış (trip 36-46) → kalkış (standing up 6-50; düşüşün son karesine hizalı)
#   dus_tur 10  düz kaymadan kalkış (soccer tackle 2, 24-53)
#   dus_tur 11  yandan kaymadan kalkış (soccer tackle, 36-81)
func _yerde_mocap(p) -> void:
	var e: float = float(p.dus_sure) - float(p.dus)
	var tur: int = int(p.dus_tur)
	if tur >= 10:
		var yan := tur == 11 and _hareket.has("kayma2")
		var K := _kayma_klip(tur - 10)
		var bas: float = 36.0 if yan else 24.0
		_klip_bas(K, _kare_ev(K, bas + e * 30.0)); return
	var D: Dictionary = _hareket.dusme
	var dus_bit := 0.9; var yat_bit: float = float(p.dus_sure) - 1.4
	if e < dus_bit: _klip_bas(D, _kare_ev(D, 9.0 + e * 30.0))
	elif e < yat_bit: _klip_bas(D, _kare_ev(D, minf(36.0 + (e - dus_bit) * 30.0, 46.0)))
	else:
		var Kk: Dictionary = _hareket.kalk
		_klip_bas(Kk, _kare_ev(Kk, 6.0 + (e - yat_bit) * 30.0))

func _poz_ham(p, M, now: float, gol_takim: int) -> void:
	_hareket_yukle()
	var spd := sqrt(p.vx * p.vx + p.vy * p.vy)
	var kaleci_hazir: bool = p.role == "G" and p.ucus <= 0 and not seremoni and spd < 3 and sqrt((M.ball.x - p.x) ** 2 + (M.ball.y - p.y) ** 2) < 22
	var kuruyor: bool = "kur" in p and p.kur > 0
	var vuruyor: bool = (M.ball.kicker == p and p.cd > .1) or kuruyor
	# kafa vuruşu: gerçek dikey sıçrama kaydı (CMU 13_40) + üstüne baş/göğüs vuruşu
	if "kafa" in p:
		if p.kafa > 0 and _kafa_onceki <= 0:
			_makas = _hareket.has("makas") and randf() < .22      # yüksek ortaların bir kısmı makas vuruşuyla karşılanır
		_kafa_onceki = p.kafa
	if "kafa" in p and p.kafa > 0 and _hareket.has("kafa"):
		_son_yol = p.anim
		if _makas:
			# makas: sırtı rakip kaleye döner, top başın üstünden kaleye gider
			var arka := 0.0 if M.fwd_of(p.team) < 0 else PI
			yaw += wrapf(arka - yaw, -PI, PI) * .35
			var Mk: Dictionary = _hareket.makas
			var k_: float = clampf(1.0 - p.kafa / .5, 0, 1)
			_klip_bas(Mk, lerpf(10.0, 40.0, k_) / 2.0 / float(Mk.kare.size() - 1))   # temas (özgün 25. kare) vuruşun ortasında
			return
		_kafa_mocap(p); return
	# kaleci topu elinde: göğsünde tutar, son 0,4 sn'de atışa hazırlanır; bırakınca topun hızına göre yuvarlar, atar ya da havadan vurur
	if p.role == "G" and _hareket.has("gk_tutus"):
		var tutuyor: bool = M.ball.owner == p and not p.ayak
		if tutuyor:
			_elde = .5; _atis_klip = ""
			_son_yol = p.anim
			var hold: float = p.hold
			if hold < .6:
				var Tt: Dictionary = _hareket.gk_tutus
				_klip_bas(Tt, fposmod(now / float(Tt.sure), 1.0))
			else:
				var Ta: Dictionary = _hareket.gk_atis
				_klip_bas(Ta, lerpf(0.0, 14.0, clampf((hold - .6) / .4, 0, 1)) / 2.0 / float(Ta.kare.size() - 1))
			iskelet.set_bone_pose_position(0, Vector3.ZERO)
			return
		if _elde > 0 and M.ball.kicker == p and p.cd > 0:
			if _atis_klip == "":
				var bvx: float = M.ball.vx if "vx" in M.ball else 15.0
				var bvy: float = M.ball.vy if "vy" in M.ball else 0.0
				var bvz: float = M.ball.vz if "vz" in M.ball else 0.0
				var hz := sqrt(bvx * bvx + bvy * bvy)
				_atis_klip = "gk_vole" if (hz > 22 or bvz > 6) else ("gk_atis" if hz > 12 else "gk_yuvarla")
			var Ka: Dictionary = _hareket[_atis_klip]
			var temas: float = {"gk_vole": 64.0, "gk_atis": 44.0, "gk_yuvarla": 33.0}[_atis_klip]
			var f_ := lerpf(temas - 4.0, temas + 16.0, clampf((.35 - p.cd) / .35, 0, 1))
			_son_yol = p.anim
			_klip_bas(Ka, f_ / 2.0 / float(Ka.kare.size() - 1))      # kök yüksekliği kayıttan (yuvarlarken çömelir)
			return
		_elde = maxf(0.0, _elde - .05) if M.ball.kicker != p else _elde
	# kaleci hazır bekleyişi (top yakın, kaleci duruyor): gerçek kayıt, döngü; yana kayarken el yapımı duruş sürer
	if kaleci_hazir and spd < .6 and _hareket.has("gk_hazir"):
		_son_yol = p.anim
		var fwd_: float = M.fwd_of(p.team)
		var bak_ := Vector2(M.ball.x - p.x, M.ball.y - p.y)
		var hedef_yaw := atan2(bak_.x, bak_.y) if bak_.length() > .5 else (0.0 if fwd_ > 0 else PI)
		yaw += wrapf(hedef_yaw - yaw, -PI, PI) * .15
		var Hz: Dictionary = _hareket.gk_hazir
		_klip_bas(Hz, fposmod(now / float(Hz.sure) + float(p.no) * .31, 1.0))
		iskelet.set_bone_pose_position(0, Vector3.ZERO)
		return
	# kaleci plonjonu / göğse alma ve kayarak müdahale: gerçek hareket kaydı (Mixamo Futbol Oyun Paketi)
	if p.role == "G" and p.ucus > 0 and _hareket.has("plonjon_sol"):
		_son_yol = p.anim
		_kaleci_mocap(p, M); return
	if p.slide > 0 and _hareket.has("kayma"):
		_son_yol = p.anim
		_kayma_mocap(p); return
	# yerde: çelme/faul düşüşü, yerde kalış, kalkış ya da kayarak müdahaleden kalkış — hepsi kaydın kendi hızında
	if _yerde(p) and _hareket.has("kalk"):
		_son_yol = p.anim
		_yerde_mocap(p); return
	# taç: top başın arkasında bekleyiş, sonra adım alıp iki elle atış
	if _hareket.has("tac") and "set_piece" in M:
		var T: Dictionary = _hareket.tac
		var sp = M.set_piece
		var n := float(T.kare.size() - 1)
		if sp != null and sp.get("tac", false) and sp.p == p and M.ball.owner == p:
			_son_yol = p.anim
			_klip_bas(T, 15.0 / n); iskelet.set_bone_pose_position(0, Vector3.ZERO); return
		if M.ball.atis and M.ball.kicker == p and p.cd > 0:
			_son_yol = p.anim
			_klip_bas(T, lerpf(17.0, 28.0, clampf((.35 - p.cd) / .35, 0, 1)) / n); iskelet.set_bone_pose_position(0, Vector3.ZERO); return
	# gol sevinci, dururken: gerçek kayıt (iki farklı sevinç, oyuncuya göre), döngü
	if gol_takim == p.team and spd < .45 and _hareket.has("sevinc"):
		_son_yol = p.anim
		var dx0: float = p.dx; var dy0: float = p.dy
		if dx0 != 0 or dy0 != 0: yaw += wrapf(atan2(dx0, dy0) - yaw, -PI, PI) * .3
		var S: Dictionary = _hareket.sevinc if p.no % 2 == 0 else _hareket.sevinc2
		_klip_bas(S, fposmod(now / float(S.sure) + float(p.no) * .13, 1.0))
		iskelet.set_bone_pose_position(0, Vector3.ZERO)
		return
	# yere düşme, kaleci hazır duruşu, gol sevinci ve duran oyuncu: el yapımı hareketler
	if _hareket.has("yok") or ("kafa" in p and p.kafa > 0) or p.slide > 0 or _yerde(p) or kaleci_hazir or (p.role == "G" and (p.dive == 1 or p.ucus > 0)) or spd < .45 and not vuruyor:
		_son_yol = p.anim
		_poz_yordamsal(p, M, now, gol_takim); return
	var dx: float = p.dx; var dy: float = p.dy
	if dx != 0 or dy != 0:
		yaw += wrapf(atan2(dx, dy) - yaw, -PI, PI) * .3
	var Y: Dictionary = _hareket.yuru; var K: Dictionary = _hareket.kos; var D: Dictionary = _hareket.depar
	var poz_q: Array; var ky := 0.0
	if vuruyor:
		var V: Dictionary = _hareket.vurus
		var k := 1.0 - clampf((p.cd - .1) / .25, 0, 1)                 # 0 → 1
		# motor topu temas anında bırakır: kısa bir kurulma + vuruş + takip gösterilir
		var ev: float = lerpf(float(V.temas) - .22, minf(1.0, float(V.temas) + .38), k)
		if kuruyor: ev = float(V.temas) - .22 * clampf(p.kur / .1, 0, 1)          # son adım + bacak geride
		elif "kur_son" in p and p.kur_son: ev = lerpf(float(V.temas), minf(1.0, float(V.temas) + .38), k)   # kurulma görüldü: temastan devam
		poz_q = _ornek(V, ev, false); ky = _klip_kok(V, ev, false)
	else:
		# hıza göre iki komşu döngü ve harman ağırlığı
		var a: Dictionary; var b: Dictionary; var w: float
		if spd < float(K.hiz): a = Y; b = K; w = clampf((spd - float(Y.hiz)) / (float(K.hiz) - float(Y.hiz)), 0, 1)
		else: a = K; b = D; w = clampf((spd - float(K.hiz)) / (float(D.hiz) - float(K.hiz)), 0, 1)
		var adim: float = lerpf(float(a.adim_boyu), float(b.adim_boyu), w)
		if spd > float(D.hiz): adim *= lerpf(1.0, 1.25, clampf((spd - float(D.hiz)) / 3.0, 0, 1))   # depar: daha uzun adım
		if _son_yol < 0: _son_yol = p.anim
		_evre = fposmod(_evre + maxf(0, p.anim - _son_yol) / adim, 1.0)
		var qa := _ornek(a, _evre); var qb := _ornek(b, _evre)
		poz_q = []
		for i in qa.size(): poz_q.append((qa[i] as Quaternion).slerp(qb[i], w))
		ky = lerpf(_klip_kok(a, _evre), _klip_kok(b, _evre), w)
	_son_yol = p.anim
	# kök: oyunun verdiği yön; dönüşte gövde virajın içine yatar (koşu hızı × dönüş hızı), diğer kemikler kayıttan
	var edt := clampf(now - _egim_t, 1.0 / 240.0, .1); _egim_t = now
	var yhiz := wrapf(yaw - _egim_yaw, -PI, PI) / edt; _egim_yaw = yaw
	var hedef_egim := clampf(-yhiz * spd * .03, -.3, .3) if not vuruyor else 0.0
	# çalım: gövde önce bir yana sonra öbür yana (aldatma), yön değişimiyle birlikte
	if "calim" in p and p.calim > 0:
		var ck: float = clampf(1.0 - p.calim / .4, 0, 1)
		hedef_egim += float(p.calim_yon) * .32 * sin(TAU * ck)
	# omuz omuza: yanındaki rakibe doğru yaslan (top mücadelesi)
	if "P" in M and not vuruyor and spd > 2.0:
		for q in M.P:
			if q.team == p.team or q.role == "G": continue
			var ox: float = q.x - p.x; var oz: float = q.y - p.y
			if ox * ox + oz * oz < 1.1 * 1.1:
				var lx := ox * cos(yaw) - oz * sin(yaw)
				hedef_egim += .16 if lx < 0 else -.16
				break
	_egim = lerpf(_egim, hedef_egim, minf(1.0, edt * (22.0 if ("calim" in p and p.calim > 0) else 10.0)))
	iskelet.set_bone_pose_rotation(0, Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, _egim))
	for i in range(1, KEMIK.size()): iskelet.set_bone_pose_rotation(i, poz_q[i])
	iskelet.set_bone_pose_position(0, Vector3(0, ky, 0))
	# gol sevinci koşarken: bacaklar koşu kaydından, kollar ve baş sevinç kaydından (yumruklar havada)
	if gol_takim == p.team:
		if _hareket.has("sevinc"):
			var S: Dictionary = _hareket.sevinc
			var sq := _ornek(S, fposmod(now / float(S.sure) + float(p.no) * .13, 1.0))
			for ad in ["omuzL", "dirsekL", "omuzR", "dirsekR", "boyun", "bas"]:
				iskelet.set_bone_pose_rotation(_k(ad), sq[_k(ad)])
		else:
			iskelet.set_bone_pose_rotation(_k("omuzL"), Basis.from_euler(Vector3(-2.8, 0, -.35), EULER_ORDER_XYZ).get_rotation_quaternion())
			iskelet.set_bone_pose_rotation(_k("omuzR"), Basis.from_euler(Vector3(-2.8, 0, .35), EULER_ORDER_XYZ).get_rotation_quaternion())
			iskelet.set_bone_pose_rotation(_k("dirsekL"), Quaternion(Vector3.RIGHT, -.2))
			iskelet.set_bone_pose_rotation(_k("dirsekR"), Quaternion(Vector3.RIGHT, -.2))
