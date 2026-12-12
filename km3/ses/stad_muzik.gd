# Kaptan Mecit 3 — stat hoparlöründen çalan müzik (Emre, 13 Ara 2026: "maçta müzik çalmasın; gol olunca stat anonsuna kadar,
# maç başlarken ve biterken çalsın, gerçekçi olsun"). Menüdeki Mr. Anduv! FM maçta tamamen susar; sahada yalnız gerçek
# statlarda olduğu gibi stat hoparlörü çalar: takımlar sahaya çıkarken, golden sonra anonsa kadar birkaç saniye ve son düdükte.
# Kayıtlar Emre'nin kendi şarkılarından (muzik/ kataloğu) kısa kesitler; hoparlör yankısıyla (bant geçiren + yankı) işlendi.
extends Node
class_name StadMuzik

const KLASOR := "res://ses/stad/"
const SES := {"giris": -9.0, "gol": -6.0, "bitis": -8.0}   # spiker ve tribünün altında kalsın

var acik := true
var _oy: AudioStreamPlayer
var _klip := {}
var _son := {}
var _gecikme := 0.0
var _bekleyen: AudioStream = null

func _ready() -> void:
	_oy = AudioStreamPlayer.new(); add_child(_oy)
	for ad: String in SES:
		var a: Array = []
		for k in range(1, 4):
			var yol := KLASOR + "%s_%d.ogg" % [ad, k]
			if ResourceLoader.exists(yol): a.append(load(yol))
		_klip[ad] = a

func cal(ad: String, gecikme := 0.0) -> void:
	if not acik or not _klip.has(ad): return
	var a: Array = _klip[ad]
	if a.is_empty(): return
	var i := randi() % a.size()
	if a.size() > 1 and i == _son.get(ad, -1): i = (i + 1) % a.size()
	_son[ad] = i
	if OS.get_cmdline_user_args().has("spikerdene"): print("STAD ", ad, "_", i + 1, " +", gecikme)
	_oy.stop(); _oy.volume_db = SES[ad]
	_bekleyen = a[i]; _gecikme = gecikme
	if gecikme <= 0.0: _basla()

func sustur() -> void:
	_oy.stop(); _bekleyen = null

func _basla() -> void:
	if _bekleyen == null: return
	_oy.stream = _bekleyen; _bekleyen = null; _oy.play()

func _process(dt: float) -> void:
	if _bekleyen != null:
		_gecikme -= dt
		if _gecikme <= 0.0: _basla()
