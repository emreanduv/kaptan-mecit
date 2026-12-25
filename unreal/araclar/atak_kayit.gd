# Kaptan Mecit → Unreal: gerçek maç motorunun bir atağını kaydeder (unreal/OKU.md).
# İş akışı bu dosyayı km3/dene/ altına kopyalayıp çalıştırır; oyunun koduna dokunmaz.
#   kayıt : godot --headless --path km3 --fixed-fps 60 -s dene/atak_kayit.gd -- --kip=kayit --cikti=/tmp/a --mac --gosterim --tekrarsiz --dilsorma --tohum=3
#   çizim : godot --path km3 --fixed-fps 30 -s dene/atak_kayit.gd -- --kip=ciz --cikti=/tmp/a ... (aynı tohum); kareleri PNG yazar
# Kare düzeni (float32): kamera konum3 dörtlü4 fov1 | top konum3 dörtlü4 | kişi başına: görünür1 konum3 dörtlü4 kök3 kemik16×4
extends SceneTree

const ONCE := 20.0     # golden önce kaç saniye
const SONRA := 5.0
const HZ := 60
var arg := {}
var ana: Node
var kisiler: Array = []
var kareler: Array = []
var gol_kare := -1
var n := 0
var iz: PackedFloat32Array
var boy := 0
var hazir := false
var kuruldu := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(arg.cikti)
	ana = load("res://ana.tscn").instantiate()
	root.add_child(ana)

func _kisi_bul(d: Node, l: Array) -> void:
	if d.is_queued_for_deletion(): return
	if d is Futbolcu: l.append(d)
	for c in d.get_children(): _kisi_bul(c, l)

func _process(_dt: float) -> bool:
	n += 1
	if n < 5: return false
	if not hazir:
		if arg.kip == "ciz" and not kuruldu:      # pencereli açılışta gösterim maçı rastgele takımla kurulabiliyor: kayıttaki maçı kur
			kuruldu = true; n = 0
			var lg: String = ana.veri.ligler[0].id
			ana._mac_kur(Taktik.kadro_kur(ana._takim(0, 0), lg, "", [], [], false), Taktik.kadro_kur(ana._takim(0, 1), lg, "", [], [], false), 4, 1, true)
			return false
		hazir = true
		_kisi_bul(ana.dunya, kisiler)
		ana.ui.visible = false
		if arg.kip == "ciz": return _ciz_hazirla()
		_sahne_yaz()
	if arg.kip == "ciz": return _ciz_kare()
	return _kayit_kare()

# ---------- kayıt ----------
func _kayit_kare() -> bool:
	var k := PackedFloat32Array()
	var c: Camera3D = ana.kam
	_ekle(k, c.global_transform); k.append(c.fov)
	_ekle(k, ana.top.global_transform)
	for f in kisiler:
		k.append(1.0 if f.is_visible_in_tree() else 0.0)
		_ekle(k, f.global_transform)
		var r: Vector3 = f.iskelet.get_bone_pose_position(0)
		k.append(r.x); k.append(r.y); k.append(r.z)
		for i in 16:
			var q: Quaternion = f.iskelet.get_bone_pose_rotation(i)
			k.append(q.x); k.append(q.y); k.append(q.z); k.append(q.w)
	kareler.append(k)
	if gol_kare < 0:
		if kareler.size() > int((ONCE) * HZ): kareler.pop_front()
		if str(ana.M.state) == "goal": gol_kare = kareler.size() - 1
	elif kareler.size() - gol_kare > int(SONRA * HZ): return _bitir()
	if n > 60 * 700:
		print("ATAK gol yok tohum=", arg.get("tohum", "-")); quit(0); return true
	return false

func _ekle(k: PackedFloat32Array, t: Transform3D) -> void:
	var q := t.basis.get_rotation_quaternion()
	for v in [t.origin.x, t.origin.y, t.origin.z, q.x, q.y, q.z, q.w]: k.append(v)

func _bitir() -> bool:
	var f := FileAccess.open(arg.cikti + "/atak.bin", FileAccess.WRITE)
	for k in kareler: f.store_buffer(k.to_byte_array())
	f.close()
	var M = ana.M
	var o := {"tohum": arg.get("tohum", ""), "hz": HZ, "kare": kareler.size(), "boy": kareler[0].size(), "gol_kare": gol_kare, "kisi": kisiler.size(),
		"skor": [M.T[0].score, M.T[1].score], "golcu": str(M.gol_atan.n) if M.gol_atan else "", "golcu_takim": M.gol_atan.team if M.gol_atan else -1,
		"saat": M.clock, "pas": M.ist.pas, "sut": M.ist.sut}
	f = FileAccess.open(arg.cikti + "/atak.json", FileAccess.WRITE); f.store_string(JSON.stringify(o, " ")); f.close()
	print("ATAK TAMAM ", JSON.stringify(o)); quit(0); return true

# ---------- sahne ve kişi verisi ----------
func _yaz(ad: String, d) -> void:
	var f := FileAccess.open(arg.cikti + "/" + ad, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()

func _tr(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, t.origin.x, t.origin.y, t.origin.z]

func _mal(m) -> Dictionary:
	if m is BaseMaterial3D:
		return {"renk": m.albedo_color.to_html(), "puruz": m.roughness, "isik": m.emission.to_html() if m.emission_enabled else "", "guc": m.emission_energy_multiplier if m.emission_enabled else 0.0,
			"kose_renk": m.vertex_color_use_as_albedo, "doku": m.albedo_texture != null}
	if m is ShaderMaterial: return {"shader": m.shader.code.left(400)}
	return {}

func _b64(a) -> String: return Marshalls.raw_to_base64(a.to_byte_array()) if a != null and a.size() > 0 else ""
func _mesh(m: Mesh) -> Array:
	var L := []
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		L.append({"v": _b64(a[Mesh.ARRAY_VERTEX]), "n": _b64(a[Mesh.ARRAY_NORMAL]), "uv": _b64(a[Mesh.ARRAY_TEX_UV]), "c": _b64(a[Mesh.ARRAY_COLOR]), "i": _b64(a[Mesh.ARRAY_INDEX]), "mal": _mal(m.surface_get_material(s))})
	return L

func _dolas(d: Node, taban: Transform3D, L: Array, yol: String) -> void:
	if d is Futbolcu or d.is_queued_for_deletion(): return
	if d is VisualInstance3D or d is Label3D:
		var e := {"yol": yol + "/" + str(d.name), "tur": d.get_class(), "t": _tr(taban * d.global_transform), "gorunur": d.is_visible_in_tree()}
		if d is Label3D:
			e.merge({"yazi": d.text, "boyut": d.font_size, "piksel": d.pixel_size, "renk": d.modulate.to_html()})
		elif d is MeshInstance3D and d.mesh:
			e.merge({"mesh": _mesh(d.mesh), "mal": _mal(d.material_override)})
		elif d is MultiMeshInstance3D and d.multimesh and d.multimesh.mesh:
			var mm: MultiMesh = d.multimesh
			e.merge({"mesh": _mesh(mm.mesh), "mal": _mal(d.material_override), "adet": mm.instance_count, "ornek": _b64(mm.buffer), "renkli": mm.use_colors, "ozel": mm.use_custom_data})
		L.append(e)
	for c in d.get_children(): _dolas(c, taban, L, yol + "/" + (str(d.get_script().get_global_name()) if d.get_script() else str(d.name)))

func _sahne_yaz() -> void:
	var L := []
	_dolas(ana.dunya, Transform3D(), L, "")
	_yaz("sahne.json", L)
	var K := []
	for f in kisiler:
		var bolge: PackedByteArray = Futbolcu._taban.Y.bolge
		var a: Array = f.govde.mesh.surface_get_arrays(0)
		var renk := {}
		for i in bolge.size():
			if not renk.has(str(bolge[i])): renk[str(bolge[i])] = a[Mesh.ARRAY_COLOR][i].to_html()
		var ek := []
		for ba in f.iskelet.get_children():
			if not (ba is BoneAttachment3D): continue
			var kemik: int = Futbolcu._k(ba.bone_name)
			_ekler(ba, Transform3D(), kemik, ek)
		var p = f.get_meta("oy") if f.has_meta("oy") else null
		K.append({"boy": f.scale.x, "renk": renk, "ek": ek, "takim": p.team if p else -1, "no": p.no if p else 0, "ad": str(p.n) if p else "", "rol": p.role if p else "", "ust": str(f.get_parent().get_script().get_global_name()) if f.get_parent().get_script() else ""})
	var Y = Futbolcu._taban.Y
	var bag := []
	for k in Futbolcu.KEMIK: bag.append([Futbolcu._bag[k].x, Futbolcu._bag[k].y, Futbolcu._bag[k].z])
	_yaz("kisiler.json", {"kemik": Futbolcu.KEMIK, "ebeveyn": Futbolcu.EBEVEYN, "bag": bag, "v": _b64(Y.pos), "n": _b64(Y.nor), "bi": _b64(Y.bones), "bw": _b64(Y.weights),
		"bolge": Marshalls.raw_to_base64(Y.bolge), "i": _b64(Y.idx), "kisiler": K, "kit": [ana.M.T[0].kit, ana.M.T[1].kit], "panolar": ana.veri.panolar})

func _ekler(d: Node, t: Transform3D, kemik: int, L: Array) -> void:
	for c in d.get_children():
		if not (c is Node3D): continue
		var ct: Transform3D = t * c.transform
		if c is Label3D: L.append({"kemik": kemik, "t": _tr(ct), "yazi": c.text, "boyut": c.font_size, "piksel": c.pixel_size, "renk": c.modulate.to_html()})
		elif c is MeshInstance3D and c.mesh: L.append({"kemik": kemik, "t": _tr(ct), "tur": c.mesh.get_class(), "mesh": _mesh(c.mesh), "mal": _mal(c.material_override if c.material_override else c.mesh.surface_get_material(0))})
		_ekler(c, ct, kemik, L)

# ---------- aynı atağın Godot çizimi ----------
var ck := -1
func _ciz_hazirla() -> bool:
	var o = JSON.parse_string(FileAccess.get_file_as_string(arg.cikti + "/atak.json"))
	iz = FileAccess.get_file_as_bytes(arg.cikti + "/atak.bin").to_float32_array(); boy = int(o.boy)
	if int(o.kisi) != kisiler.size():
		push_error("ATAK kisi sayisi tutmuyor %d %d" % [int(o.kisi), kisiler.size()]); quit(1); return true
	ana.set_process(false); ana.isaret.visible = false
	print("CIZIM kit ", ana.M.T[0].kit, ana.M.T[1].kit)
	ck = int(arg.get("ilk", "0"))
	_uygula(ck)
	return false

func _uygula(k: int) -> void:
	var j := k * boy
	ana.kam.global_transform = _oku(j); ana.kam.fov = iz[j + 7]; j += 8
	ana.top.global_transform = _oku(j); j += 7
	for i in kisiler.size():
		var f = kisiler[i]
		f.visible = iz[j] > .5
		var s: Vector3 = f.scale
		f.global_transform = _oku(j + 1); f.scale = s; j += 8
		f.iskelet.set_bone_pose_position(0, Vector3(iz[j], iz[j + 1], iz[j + 2])); j += 3
		for b in 16:
			f.iskelet.set_bone_pose_rotation(b, Quaternion(iz[j], iz[j + 1], iz[j + 2], iz[j + 3])); j += 4
		if i < 22 and ana.pgolge: ana._pgolge_guncelle(i, Vector3(f.position.x, 0, f.position.z), 1.8)

func _oku(j: int) -> Transform3D:
	return Transform3D(Basis(Quaternion(iz[j + 3], iz[j + 4], iz[j + 5], iz[j + 6]).normalized()), Vector3(iz[j], iz[j + 1], iz[j + 2]))

func _ciz_kare() -> bool:
	if n < 8: return false       # ilk kareler: gölge ve dokular otursun
	root.get_viewport().get_texture().get_image().save_jpg(arg.cikti + "/godot_%05d.jpg" % ck, .93)
	ck += int(arg.get("adim", "2"))
	if ck >= mini(iz.size() / boy, int(arg.get("son", "999999"))): print("CIZIM TAMAM"); quit(0); return true
	_uygula(ck)
	return false
