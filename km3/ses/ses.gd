# Kaptan Mecit 3 — ses. Tribün uğultusu, gol sevinci ve ritmik tezahürat gerçek stadyum kaydı (Gregor Quendel, CC BY 4.0; sesler/LISANSLAR-SES.md);
# düdük, top vuruşu, "ooo" yordamsal.
# Sesler açılışta BİR KEZ üretilip hazır dalga (AudioStreamWAV) olarak saklanır; maç sırasında örnek örnek hesap yapılmaz
# (Quest'te işlemciyi yormamak için).
extends Node
class_name Ses

const HZ := 22050
var acik := true
var _tribun: AudioStreamPlayer
var _tribun2: AudioStreamPlayer
var _klip := {}
var _havuz: Array = []
var _hey := 0.08
var _hey_hedef := 0.08
var _basladi := false

# taraftar: her tribünün kendi sesi, tribünün yerinden gelir (VR'da başını çevirince duyulur).
# 0 = ev sahibi (ana tribün + güney kale arkası), 1 = misafir (kuzey kale arkası). Klipler araclar/ses/tezahurat.py ile sentezlenir.
const TARAF_KLIP := {"tezahurat1": "res://ses/klip/tezahurat1.wav", "tezahurat2": "res://ses/klip/tezahurat2.wav",
	"alkis": "res://ses/klip/alkis.wav", "islik": "res://ses/klip/islik.wav", "yuh": "res://ses/klip/yuh.wav"}
const TARAF_YER := [[Vector3(0, 9, 68), Vector3(-50, 12, 0)], [Vector3(0, 9, -68)]]
var _taraf: Array = [[], []]           # her taraf için AudioStreamPlayer3D'ler
var _taraf_klip := {}
var _taraf_t := [12.0, 20.0]           # sıradaki kendiliğinden tezahürata kalan süre
var _taraf_hey := [0.0, 0.0]
var taraf_acik := true

static func _wav(ornekler: PackedFloat32Array, dongu := false) -> AudioStreamWAV:
	var b := PackedByteArray(); b.resize(ornekler.size() * 2)
	for i in ornekler.size(): b.encode_s16(i * 2, int(clampf(ornekler[i], -1, 1) * 32000))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = HZ; w.stereo = false; w.data = b
	if dongu: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = ornekler.size()
	return w

static func _pembe(n: int, tohum: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new(); r.seed = tohum
	var o := PackedFloat32Array(); o.resize(n)
	var b0 := 0.0; var b1 := 0.0; var b2 := 0.0
	for i in n:
		var w := r.randf() * 2 - 1
		b0 = .99765 * b0 + w * .099; b1 = .963 * b1 + w * .2965; b2 = .57 * b2 + w * 1.0526
		o[i] = (b0 + b1 + b2 + w * .1848) * .11
	return o

func _ready() -> void:
	# tribün uğultusu: kalabalık mırıltısı döngüsü (araclar/ses/tezahurat.py), gürültü değil
	_tribun = _oynatici(load("res://ses/klip/ugultu.wav"), -14)     # döngü: içe aktarma ayarında (edit/loop_mode=2)
	_tribun2 = _oynatici(null, -80)
	# düdük: hakem düdüğü (içinde bilye) — ~3.2 kHz temel + harmonikler, bilyenin 40 Hz civarı titreşimi, nefes hışırtısı
	_klip.duduk = _wav(_duduk_ses(.32))
	_klip.duduk_uzun = _wav(_duduk_ses(.95))
	# vuruş
	var v := PackedFloat32Array(); v.resize(int(HZ * .12)); var r := RandomNumberGenerator.new(); r.seed = 3
	for i in v.size():
		var t := float(i) / HZ
		v[i] = (r.randf() * 2 - 1) * exp(-t * 45) * .5 + sin(TAU * 90 * t) * exp(-t * 30) * .7
	_klip.vurus_sentez = _wav(v)     # yedek: gerçek kayıt yüklenemezse
	# gerçek kayıtlar (ElevenLabs ses efekti, Emre'nin hesabı): deri top + krampon, file, direk, tribün "ooo"
	_klip.vurus = _yukle_ya("res://ses/klip/vurus_gercek.wav", _klip.vurus_sentez)
	_klip.vurus2 = _yukle_ya("res://ses/klip/vurus_gercek2.wav", _klip.vurus)
	_klip.vurus3 = _yukle_ya("res://ses/klip/vurus_gercek3.wav", _klip.vurus)
	_klip.file = load("res://ses/klip/file.wav")
	_klip.file2 = _yukle_ya("res://ses/klip/file2.wav", _klip.file)
	_klip.direk1 = load("res://ses/klip/direk1.wav")
	_klip.direk2 = load("res://ses/klip/direk2.wav")
	_klip.ooo2 = load("res://ses/klip/ooo2.wav")
	# "ooo" ve gol: bağıran kalabalık
	_klip.ooo = load("res://ses/klip/ooo.wav")
	_klip.gol = load("res://ses/klip/gol.wav")
	var tk := PackedFloat32Array(); tk.resize(int(HZ * .07))
	for i in tk.size():
		var t := float(i) / HZ; tk[i] = sin(TAU * (880 + 6000 * t) * t) * exp(-t * 40) * .3
	_klip.tik = _wav(tk)
	for i in 6: _havuz.append(_oynatici(null, 0))
	for ad in TARAF_KLIP: _taraf_klip[ad] = load(TARAF_KLIP[ad])
	for t in 2:
		for yer: Vector3 in TARAF_YER[t]:
			var a := AudioStreamPlayer3D.new()
			a.position = yer; a.unit_size = 38.0; a.max_db = 0.0; a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			a.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED; a.panning_strength = .8
			add_child(a); _taraf[t].append(a)

func _duduk_ses(sure: float) -> PackedFloat32Array:
	var d := PackedFloat32Array(); d.resize(int(HZ * sure))
	var r := RandomNumberGenerator.new(); r.seed = 11
	var faz := 0.0; var nf := 0.0
	for i in d.size():
		var t := float(i) / HZ
		var bilye := sin(TAU * (41.0 + 3.0 * sin(TAU * 1.3 * t)) * t)
		faz += TAU * (3180.0 + 170.0 * bilye + 60.0 * minf(1, t / .06)) / HZ
		var am := .62 + .38 * absf(bilye)
		var ton := sin(faz) * .62 + sin(faz * 2.0) * .16 + sin(faz * 3.0) * .05
		nf = lerpf(nf, r.randf() * 2 - 1, .55)                       # nefes: yumuşatılmış gürültü
		var zarf := minf(1, t / .018) * minf(1, (sure - t) / .045)
		d[i] = (ton * am + nf * .07) * zarf * .55
	return d

func _kalabalik(sure: float, guc: float) -> PackedFloat32Array:
	var n := int(HZ * sure * 2.2)
	var p := _pembe(n, 21)
	for i in n:
		var t := float(i) / HZ
		var e := minf(1, t / .25) * (1.0 if t < sure else exp(-(t - sure) / (sure * .35)))
		p[i] *= e * guc * 2.4
	return p

func _oynatici(s: AudioStream, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new(); a.stream = s; a.volume_db = db; add_child(a)
	return a

func baslat() -> void:
	if _basladi: return
	_basladi = true
	_tribun.play()

func _yukle_ya(yol: String, yedek: AudioStream) -> AudioStream:
	var a = load(yol) if ResourceLoader.exists(yol) else null
	return a if a != null else yedek

var _son_ad := ""
var _son_perde := 1.0
func _cal(ad: String, db := 0.0, gecikme := 0.0, perde := 1.0) -> void:
	if not acik or not _basladi or not _klip.has(ad): return
	if gecikme > 0:
		get_tree().create_timer(gecikme).timeout.connect(func(): _cal(ad, db, 0.0, perde))
		return
	for a: AudioStreamPlayer in _havuz:
		if not a.playing:
			a.stream = _klip[ad]; a.volume_db = db; a.pitch_scale = perde; a.play(); return

# aynı ses art arda aynı çalmasın: perde ±%6, bir öncekinden farklı
func _degisken(ad: String) -> float:
	var p := randf_range(.94, 1.06)
	if ad == _son_ad and absf(p - _son_perde) < .025: p = 2.0 - p if absf(2.0 - p - 1.0) <= .06 else 1.0
	_son_ad = ad; _son_perde = p
	return p

func heyecan(h: float) -> void: _hey_hedef = .08 + .22 * clampf(h, 0, 1)
func duduk(kez := 1) -> void:
	for k in kez: _cal("duduk_uzun" if (kez == 3 and k == 2) else "duduk", -6.0, k * .45)
func vurus(guc := 1.0) -> void:
	# güçlü vuruş tok ve yüksek, pas daha yumuşak ve biraz daha ince
	var g := clampf(guc, .2, 1.2)
	_vurus_i = (_vurus_i + 1 + randi() % 2) % 3          # üç kayıt, art arda aynısı gelmez
	_cal(["vurus", "vurus2", "vurus3"][_vurus_i], linear_to_db(clampf(g, .2, 1.0)) - 3, 0.0, _degisken("vurus") * lerpf(1.08, .96, clampf(g, 0, 1)))
func ooo() -> void:
	if randf() < .5: _cal("ooo", -6.0, 0.0, _degisken("ooo"))
	else: _cal("ooo2", -5.0, 0.0, _degisken("ooo"))
var _vurus_i := 0
var _file_i := 0
func file() -> void:
	_file_i = 1 - _file_i
	_cal("file" if _file_i == 0 else "file2", -4.0, 0.0, _degisken("file"))
func direk() -> void: _cal("direk1" if randf() < .5 else "direk2", -2.0, 0.0, _degisken("direk"))
func tik() -> void: _cal("tik", -10.0)
func gol() -> void: _cal("gol", 0.0)

# taraf (0 ev, 1 misafir) tribünü bir tezahürat / alkış / ıslık / yuh başlatır. Aynı tribün aynı anda tek şey söyler;
# ıslık ve yuh bir tezahüratı keser (tepki önce gelir).
func taraftar(taraf: int, tur: String, gecikme := 0.0) -> void:
	if not acik or not taraf_acik or not _basladi or taraf < 0 or taraf > 1: return
	if gecikme > 0:
		get_tree().create_timer(gecikme).timeout.connect(func(): taraftar(taraf, tur))
		return
	if tur == "tezahurat": tur = "tezahurat1" if randf() < .55 else "tezahurat2"
	var kes := tur == "islik" or tur == "yuh"
	var oyn: Array = _taraf[taraf]
	if not kes:
		for a: AudioStreamPlayer3D in oyn:
			if a.playing: return
	var db := 0.0 if taraf == 0 else -3.0            # misafir tribünü daha az kalabalık
	for i in oyn.size():
		var a: AudioStreamPlayer3D = oyn[i]
		a.stream = _taraf_klip[tur]; a.volume_db = db - (4.0 if i > 0 else 0.0)
		a.pitch_scale = (1.0 if taraf == 0 else .94) * randf_range(.97, 1.03)
		a.play(randf_range(0, .03) if i > 0 else 0.0)
	_taraf_t[taraf] = randf_range(16, 30)

# kendiliğinden tezahürat için tribün coşkusu (0..1): hücumdayken, öndeyken yükselir
func taraf_heyecan(ev: float, dep: float) -> void: _taraf_hey = [ev, dep]
func taraf_sustur(taraf: int, sure: float) -> void: _taraf_t[taraf] = maxf(_taraf_t[taraf], sure)

func _process(dt: float) -> void:
	if not _basladi: return
	for t in 2:
		_taraf_t[t] -= dt * (1.0 + 2.5 * _taraf_hey[t])
		if _taraf_t[t] <= 0:
			taraftar(t, "alkis" if (_taraf_hey[t] > .5 and randf() < .5) else "tezahurat")
			_taraf_t[t] = maxf(_taraf_t[t], 6.0)
	_hey += (_hey_hedef - _hey) * minf(1, dt * 1.5)
	_tribun.volume_db = linear_to_db(maxf(.001, _hey * 3.0)) - 2 if acik else -80.0
