class_name Hakemler
extends Node3D
# Maç görevlileri: bir hakem (kart gösterir, düdük çalar) ve iki yan hakem (ofsayt bayrağı).
# Yalnız görünüş ve yer: maç kuralına, skora ve olaylara dokunmaz. Hareket kaydı gerçek koşu (Futbolcu.poz) ile oynar.

const PW := 68.0
const PL := 105.0
const HIZ := 6.5
const KOL_YUKARI := Vector3(-2.7, 0.0, 0.0)    # sağ kol yukarı: kart ve bayrak
const KOL_DUDUK := Vector3(-1.9, 0.0, 0.0)     # düdük: kol göğse doğru

var _h: Array = []          # [{f, p, pos: Vector2, kart, bayrak}]
var _kart_t := 0.0
var _duduk_t := 0.0
var _bayrak_t := 0.0
var _bayrak_i := 0          # 0 sol kenar (yan hakem 1), 1 sağ kenar (yan hakem 2)
var _kol: Array = [0.0, 0.0, 0.0]

func kur() -> void:
	var hakem := {"forma": "#161616", "serit": "#f4f4f4", "sort": "#161616", "tozluk": "#161616",
		"ten": "#c58f68", "sac": "#1c1510", "stil": 0}   # eldiven yok: yalnız kaleciler eldiven takar (Emre, Ara 2026)
	var yan := {"forma": "#d9e02b", "serit": "#161616", "sort": "#161616", "tozluk": "#161616",
		"ten": "#8d5b3e", "sac": "#120d0b", "stil": 1}
	var renkler := [hakem, yan, yan]
	var baslangic := [Vector2(PW / 2 - 8.0, PL / 2), Vector2(-1.6, PL / 2), Vector2(PW + 1.6, PL / 2)]
	for i in 3:
		var f := Futbolcu.new()
		add_child(f)
		f.kur(renkler[i], 0, 1.0)
		var p := Mac.Oy.new()
		p.role = "O"
		p.team = 9          # hiçbir takımdan değil: gol sevinci / üzüntüsü görevlilere geçmesin
		# kart ve bayrak elde: önkol kemiğine bağlı (el kemiği hareketi kaydında güvenilir değil)
		var kart := _kutu(Vector3(.025, .14, .1), Color("#e8c11a"))
		var flama := Node3D.new()
		var sap := _kutu(Vector3(.02, .5, .02), Color("#dedede"))
		var bez := _kutu(Vector3(.01, .16, .22), Color("#ff6a00"))
		flama.add_child(sap); sap.position = Vector3(0, -.22, 0)
		flama.add_child(bez); bez.position = Vector3(0, -.44, .11)
		var el := f.kemik_eki("dirsekR")
		el.add_child(kart); kart.position = Vector3(0, -.3, 0); kart.visible = false
		el.add_child(flama); flama.visible = false
		_h.append({"f": f, "p": p, "pos": baslangic[i], "kart": kart, "bayrak": flama})

func _kutu(boyut: Vector3, renk: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = boyut
	var m := StandardMaterial3D.new()
	m.albedo_color = renk; m.roughness = .6
	mi.mesh = bm; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# olaylar (ana.gd'den)
func kart(sari: bool) -> void:
	_kart_t = 2.4
	var kart: MeshInstance3D = _h[0].kart
	(kart.material_override as StandardMaterial3D).albedo_color = Color("#e8c11a") if sari else Color("#d21f1f")
	kart.visible = true

func duduk() -> void: _duduk_t = .9

func bayrak(sol_kenar: bool) -> void:
	_bayrak_t = 1.6
	_bayrak_i = 0 if sol_kenar else 1

func guncelle(dt: float, M, bx: float, by: float, cer: bool, now: float) -> void:
	_kart_t = maxf(0.0, _kart_t - dt)
	_duduk_t = maxf(0.0, _duduk_t - dt)
	_bayrak_t = maxf(0.0, _bayrak_t - dt)
	for i in _h.size():
		var h: Dictionary = _h[i]
		var f: Futbolcu = h.f
		var p = h.p
		var hedef := _hedef(i, bx, by, cer)
		var fark: Vector2 = hedef - (h.pos as Vector2)
		var mesafe := fark.length()
		var v := Vector2.ZERO
		if dt > 0.0 and mesafe > .15:
			v = fark / mesafe * minf(HIZ, mesafe * 1.6)     # yaklaştıkça yavaşlar
		h.pos += v * dt
		p.anim += v.length() * dt      # katedilen yol: koşu adımının evresi buna bağlı (yoksa ayak kayar)
		p.vx = v.x; p.vy = v.y
		var bak: Vector2 = Vector2(bx, by) - (h.pos as Vector2)
		if v.length() > .3:
			p.dx = v.x; p.dy = v.y
		f.position = Vector3(h.pos.x - PW * .5, 0.0, h.pos.y - PL * .5)
		f.poz(p, M, now, -1)
		if v.length() <= .3 and bak.length() > .01:
			# durunca topa bakar (duruş yönü yordamsal harekette kendiliğinden güncellenmez)
			f.yaw = lerp_angle(f.yaw, atan2(bak.x, bak.y), minf(1.0, dt * 4.0))
		_jestler(i, f, dt)

func _jestler(i: int, f: Futbolcu, dt: float) -> void:
	var h: Dictionary = _h[i]
	var hedef := 0.0
	var euler := KOL_DUDUK
	if i == 0:
		if _kart_t > 0.0: hedef = 1.0; euler = KOL_YUKARI
		elif _duduk_t > 0.0: hedef = .55
		h.kart.visible = _kart_t > 0.0
	else:
		if _bayrak_t > 0.0 and i - 1 == _bayrak_i: hedef = 1.0; euler = KOL_YUKARI
		h.bayrak.visible = _bayrak_t > 0.0 and i - 1 == _bayrak_i
	_kol[i] = move_toward(_kol[i], hedef, dt * 5.0)
	f.kol_bindir("omuzR", euler, _kol[i])

func _hedef(i: int, bx: float, by: float, cer: bool) -> Vector2:
	if i == 0:
		if cer: return Vector2(PW / 2 + 9.0, PL / 2)
		# hakem topun yanında, oyun alanının orta tarafında, iki adım geride
		var yan := 1.0 if bx < PW / 2 else -1.0
		return Vector2(clampf(bx + yan * 8.0, 4.0, PW - 4.0), clampf(by, 6.0, PL - 6.0))
	# yan hakemler kendi çizgisinde, topla aynı hizada
	var kenar := -1.6 if i == 1 else PW + 1.6
	return Vector2(kenar, clampf(by, 3.0, PL - 3.0))
