# Kaptan Mecit 3 — stat hoparlöründen çalan müzik (Emre, 13 Ara 2026: "maçta müzik çalmasın; gol olunca stat anonsuna kadar,
# maç başlarken ve biterken çalsın, gerçekçi olsun"). Menüdeki Mr. Anduv! FM maçta tamamen susar; sahada yalnız gerçek
# statlarda olduğu gibi stat hoparlörü çalar: takımlar sahaya çıkarken, golden sonra anonsa kadar birkaç saniye ve son düdükte.
# Kayıtlar Emre'nin kendi şarkılarından (muzik/ kataloğu) kısa kesitler; hoparlör yankısıyla (bant geçiren + yankı) işlendi.
extends Node
class_name StadMuzik

const KLASOR := "res://ses/stad/"
const SES := {"giris": -9.0, "gol": -6.0, "bitis": -8.0, "devre": -10.0}   # spiker ve tribünün altında kalsın

var acik := true
var _oy: AudioStreamPlayer
var _klip := {}
var _son := {}
var _gecikme := 0.0
var _bekleyen: AudioStream = null
var _anons: AudioStreamPlayer
var _kuyruk: Array = []
var _anons_bekle := 0.0
var _gol_acik := false     # gol müziği çalıyor: anons bitene kadar sürer, sonra kısılır
var _gol_t := 0.0
var _tw: Tween = null       # kısma; yeni parça başlarken iptal edilir (yoksa eski kısma yeni müziği durdurur)
const GOL_EN_COK := 60.0   # anons hiç gelmezse (kendi kalesine, numarasız) bir dakikada kısılır

func _ready() -> void:
	_oy = AudioStreamPlayer.new(); add_child(_oy)
	_anons = AudioStreamPlayer.new(); _anons.volume_db = -2.0; add_child(_anons)
	_anons.finished.connect(_sonraki_anons)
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
	if _tw and _tw.is_valid(): _tw.kill()
	_oy.stop(); _oy.volume_db = SES[ad]
	_bekleyen = a[i]; _gecikme = gecikme
	# Emre, 15 Ara 2026: gol müziği "golü atan oyuncu … numara" anonsuna kadar kesilmeden çalar (sevinç, tekrar, santraya
	# dönüş boyunca); 40 sn'lik kesit, uzarsa döner. Anons bitince birkaç saniyede kısılır.
	_gol_acik = ad == "gol"; _gol_t = 0.0
	if _bekleyen is AudioStreamOggVorbis: (_bekleyen as AudioStreamOggVorbis).loop = _gol_acik
	if gecikme <= 0.0: _basla()

# başlama düdüğü: müzik birkaç saniyede kısılıp durur (stat hoparlörü gibi)
func sondur(sure := 1.5) -> void:
	if not _oy.playing: return
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween()
	_tw.tween_property(_oy, "volume_db", -60.0, sure)
	_tw.tween_callback(_oy.stop)

# VAR golü incelerken stat hoparlörü kısılır, karar beklenir (Emre, 18 Ara 2026: gol VAR'da iptal oldu, müzik çalmaya devam etti)
func var_inceleme() -> void:
	if not (_gol_acik or _bekleyen != null): return
	_anons_bekle = 0.0; _kuyruk.clear()
	if _bekleyen != null: _bekleyen = null; return   # müzik daha başlamadıysa hiç başlamaz; gol geçerli sayılırsa yeniden çalar
	if not _oy.playing: return
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween(); _tw.tween_property(_oy, "volume_db", SES.gol - 16.0, 0.8)

func var_gecerli() -> void:   # gol geçerli: müzik eski sesine döner (ya da hiç başlamadıysa şimdi başlar)
	if not acik: return
	if not _oy.playing:
		cal("gol"); return
	if not _gol_acik: return
	if _tw and _tw.is_valid(): _tw.kill()
	_tw = create_tween(); _tw.tween_property(_oy, "volume_db", SES.gol, 0.8)

func gol_iptal() -> void:   # VAR golü iptal etti: gol müziği ve numara anonsu susar
	_gol_acik = false; _bekleyen = null; _kuyruk.clear(); _anons_bekle = 0.0; _anons.stop()
	sondur(1.0)

func sustur() -> void:
	_gol_acik = false
	_oy.stop(); _bekleyen = null; _anons.stop(); _kuyruk.clear(); _anons_bekle = 0.0

# stat anonsu (Emre'nin sesi, hoparlör yankısıyla): "Ve golü kaydeden oyuncu… dokuz numara!"
func anons(no: int, en: bool, gecikme := 1.0) -> void:
	if not acik or no < 1 or no > 99: return
	var d := "en" if en else "tr"
	var on := "res://ses/anons/%s/onek_%d.ogg" % [d, 1 + randi() % 2]
	var nu := "res://ses/anons/%s/no_%02d.ogg" % [d, no]
	if not ResourceLoader.exists(on) or not ResourceLoader.exists(nu): return
	if OS.get_cmdline_user_args().has("spikerdene"): print("ANONS ", d, " ", no)
	_kuyruk = [load(on), load(nu)]; _anons_bekle = gecikme
	if _oy.playing: _oy.volume_db -= 8.0     # müzik anonsun altına çekilir

func _sonraki_anons() -> void:
	if _kuyruk.is_empty():
		if _gol_acik: _gol_acik = false; sondur(3.0)   # numara okundu: müzik birkaç saniyede kısılır, düdüğe sessizlik kalır
		return
	_anons.stream = _kuyruk.pop_front(); _anons.play()

func _basla() -> void:
	if _bekleyen == null: return
	_oy.stream = _bekleyen; _bekleyen = null; _oy.play()

func _process(dt: float) -> void:
	if _gol_acik and _oy.playing:
		_gol_t += dt
		if _gol_t > GOL_EN_COK: _gol_acik = false; sondur(3.0)
	if _anons_bekle > 0.0:
		_anons_bekle -= dt
		if _anons_bekle <= 0.0: _sonraki_anons()
	if _bekleyen != null:
		_gecikme -= dt
		if _gecikme <= 0.0: _basla()
