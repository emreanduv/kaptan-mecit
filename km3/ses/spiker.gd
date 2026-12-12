# Kaptan Mecit 3 — maç spikeri. Cümleler Emre'nin kendi ses klonuyla (ElevenLabs, Eleven v4) önceden üretilmiş kayıtlardır;
# maç anında ağa bağlanılmaz. Her olay için birden çok okuma var, aynı kayıt art arda çalmaz.
# Önemli an (gol, penaltı, devre, maç sonu) konuşmayı keser; sıradan an (taç, korner, kurtarış) yalnız spiker susuyorsa
# ve son konuşmadan beri birkaç saniye geçtiyse söylenir (seyrek ve doğal kalsın).
# Türkçe ve İngilizce paket var (Emre'nin Türkçe ve İngilizce klonları); oyunun diline göre seçilir.
extends Node
class_name Spiker

const KLASOR := "res://ses/spiker/%s/"
# olay -> [kayıt adları, öncelik (2: keser, 1: önemli, 0: sıradan), olasılık]
const OLAY := {
	"acilis": [["acilis"], 2, 1.0],
	"baslama": [["baslama"], 1, .5],
	"gol": [["gol", "gol2"], 2, 1.0],
	"penalti": [["penalti"], 2, 1.0],
	"devre": [["devre"], 2, 1.0],
	"ikinci": [["ikinci"], 2, 1.0],
	"bitis": [["bitis"], 2, 1.0],
	"faul": [["faul"], 1, .7],
	"kurtaris": [["kurtaris"], 1, .8],
	"korner": [["korner"], 0, .6],
	"tac": [["tac"], 0, .25],
	"aut": [["aut"], 0, .6],
	"uzak": [["uzak"], 0, .35],
	"pas": [["pas"], 0, 1.0],
}
const ARA := 4.5          # sıradan cümleler arasında en az bu kadar saniye
const SESSIZ_PAS := 24.0  # bu kadar sessizlikten sonra oyun akarken "pas oyunu" cümlesi

var acik := true
var _oy: AudioStreamPlayer
var _klip := {"tr": {}, "en": {}}   # dil -> ad -> [AudioStream...]
var _son := {}             # ad -> son çalınan okuma sırası
var _onc := -1
var _sessiz := 0.0

var _kalan := 0.0         # çalan cümlenin kalan süresi (ses sürücüsünden bağımsız sayılır: başsız denemede de doğru)
var _dene := false

func _ready() -> void:
	_dene = OS.get_cmdline_user_args().has("spikerdene")
	_oy = AudioStreamPlayer.new(); _oy.volume_db = 2.0; add_child(_oy)
	for dil: String in _klip:
		for o in OLAY.values():
			for ad: String in o[0]:
				if _klip[dil].has(ad): continue
				var a: Array = []
				for k in range(1, 4):
					var yol := (KLASOR % dil) + "%s_%d.ogg" % [ad, k]
					if ResourceLoader.exists(yol): a.append(load(yol))
				_klip[dil][ad] = a

func konusuyor() -> bool: return _kalan > 0.0

func sustur() -> void:
	_oy.stop(); _kalan = 0.0; _onc = -1

func soyle(olay: String) -> void:
	if not acik or not OLAY.has(olay): return
	var o: Array = OLAY[olay]
	var onc: int = o[1]
	if randf() > float(o[2]): return
	if konusuyor():
		if onc < 2 or _onc >= 2: return            # yalnız önemli an keser, o da başka önemli anı kesmez
	elif onc == 0 and _sessiz < ARA: return
	var adlar: Array = o[0]
	var ad: String = adlar[randi() % adlar.size()]
	var a: Array = _klip["en" if Dil.en else "tr"].get(ad, [])
	if a.is_empty(): return
	var i := randi() % a.size()
	if a.size() > 1 and i == _son.get(ad, -1): i = (i + 1) % a.size()
	_son[ad] = i
	if _dene: print("SPIKER ", olay, " ", ad, "_", i + 1)
	var st: AudioStream = a[i]
	_oy.stream = st; _oy.play(); _onc = onc; _sessiz = 0.0; _kalan = st.get_length() + .3

func _process(dt: float) -> void:
	if not _dene: _say(dt)

func _say(dt: float) -> void:
	if _kalan > 0.0:
		_kalan -= dt
		if _kalan <= 0.0: _onc = -1

# maç akarken çağrılır: top oyundayken uzun sessizlikte ara cümle
func adim(dt: float, oyunda: bool) -> void:
	if _dene: _say(dt)
	if konusuyor(): return
	_sessiz += dt
	if oyunda and _sessiz > SESSIZ_PAS: soyle("pas")
