# Kaptan Mecit 3 — maç anlatımı (Champion Battle Manager 4.28 src/mac/anlatim.js'in karşılığı; otomatik çapraz derç, Emre 19 Ara 2026).
# Skorun altındaki ince şeritte, sahada o an ne olduğunu anlatan kısa cümleler: topun yerinden, kimde olduğundan, skordan ve dakikadan çıkar.
# Yalnız gösterim: maç motorunun sonucuna ve rastgele üretecine dokunmaz (kendi üretecini kullanır).
extends RefCounted
class_name Anlatim

const PL := 105.0
const PW := 68.0

var M
var rng := RandomNumberGenerator.new()
var bosluk := 0.0
var beklenen := 5.5
var sus := 0.0
var tepki := ""
var tepki_t := 0.0
var son := ""
var son_ceyrek := -1

func _init(mac) -> void:
	M = mac; rng.randomize()

static func T(tr: String, en: String) -> String: return en if Dil.en else tr

func _ad(t: int) -> String: return str(M.T[t].t.kisa)

func _sec(a: Array) -> String:
	var b := a.filter(func(x): return x != null and str(x) != "" and str(x) != son)
	return "" if b.is_empty() else str(b[rng.randi() % b.size()])

# motorun önemli olaylarından sonra: anlatım bir süre susar (afiş okunsun), sonra kısa bir tepki cümlesi gelir
func olay(tur: String, takim := -1) -> void:
	sus = 3.2; bosluk = 0.0
	var ad := _ad(takim) if takim >= 0 else ""
	var R: Array = []
	match tur:
		"gol": R = [T("Tribünler ayağa kalktı!", "The crowd is on its feet!"), T("Bu gol maçın havasını değiştirebilir", "That goal could change the whole mood of the match"), T("Gol sevinci sürüyor, santra bekleniyor", "The celebrations go on, the restart is waiting")]
		"kurtaris": R = [T("Kaleci yerini çok iyi tuttu", "The keeper was perfectly positioned"), T("Önemli bir kurtarış", "An important save"), (T("%s bu fırsatı değerlendiremedi", "%s could not make it count") % ad) if ad != "" else ""]
		"kirmizi": R = [T("Bu kart maçın dengesini değiştirir", "That card changes the balance of the match"), T("Tribünlerden büyük tepki", "A big reaction from the stands")]
		"penalti": R = [T("Stadyumda nefesler tutuldu", "The whole stadium holds its breath")]
		"korner": R = [(T("%s ceza sahasına kalabalık geliyor", "%s send bodies forward") % ad) if ad != "" else "", T("Ceza sahasında itiş kakış", "Plenty of jostling in the box")]
		"sakat": R = [T("Sağlık ekibi sahada", "The medical staff are on the pitch")]
	tepki = _sec(R) if not R.is_empty() else ""
	tepki_t = 2.2

# topun takımın hücum yönündeki derinliği (0: kendi kalesi, 105: rakip kalesi) ve sağ/sol kanat
func _derin(t: int) -> float: return absf(M.ball.y - M.own_goal_y(t))

func _durum() -> String:
	var dk: int = M.minute()
	var s0: int = M.T[0].score; var s1: int = M.T[1].score
	var ceyrek := int(dk / 15)
	if ceyrek != son_ceyrek and ceyrek > 0 and dk % 15 < 2:
		son_ceyrek = ceyrek
		var tt: float = M.ist.top[0] + M.ist.top[1]
		if tt > 30.0:
			var y0 := roundi(M.ist.top[0] / tt * 100.0)
			var ust := 0 if y0 >= 50 else 1
			var y := y0 if ust == 0 else 100 - y0
			if y >= 58: return _sec([T("%s oyunun kontrolünü elinde tutuyor (%%%d topla oynama)", "%s are in control here (%d%% possession)") % [_ad(ust), y],
				T("%s topa pek dokunamıyor", "%s are struggling to get on the ball") % _ad(1 - ust)])
			if s0 == s1: return T("%d. dakika, %d-%d; iki takım da dengeli", "%d minutes gone, %d-%d; evenly matched so far") % [dk, s0, s1]
	if dk >= 80 and M.half == 2 and s0 != s1 and rng.randf() < .35:
		var geride := 0 if s0 < s1 else 1
		return _sec([T("Son dakikalar! %s beraberlik golünü arıyor", "Into the closing stages, %s are chasing an equaliser") % _ad(geride),
			T("%s skoru korumaya çalışıyor", "%s are trying to see it out") % _ad(1 - geride)])
	var p = M.ball.owner
	if p == null:
		if M.ball.z > 1.2: return ""        # top havada: pas / şut zaten görülüyor
		return _sec([T("Top sahipsiz kaldı", "The ball is loose"), T("İkinci top mücadelesi", "A battle for the second ball")])
	var t: int = p.team; var ad: String = str(p.n); var tk := _ad(t)
	var rx := _derin(t)
	# kanat: hücum yönüne göre sağ/sol
	var yan: float = M.ball.x if M.fwd_of(t) < 0 else PW - M.ball.x
	var kanat := ""
	if yan > PW - 18: kanat = T("sağ kanattan", "down the right flank")
	elif yan < 18: kanat = T("sol kanattan", "down the left flank")
	if rx > 88: return _sec([T("Tehlike! %s ceza sahasında", "Danger! %s is in the box") % ad, T("%s kale önünde fırsat kolluyor", "%s looks for an opening in front of goal") % ad, T("%s kaleye çok yaklaştı", "%s are knocking on the door") % tk])
	if rx > 70: return _sec([(T("%s %s içeri giriyor", "%s cuts in %s") % [ad, kanat.replace("down the", "from the")]) if kanat != "" else "", T("%s baskı kuruyor", "%s are piling on the pressure") % tk, T("%s ceza sahasına yaklaşıyor", "%s edges towards the area") % ad, T("%s pas arıyor", "%s looks for a pass") % ad])
	if rx > 40: return _sec([(T("%s %s ilerliyor", "%s moves %s") % [ad, kanat]) if kanat != "" else "", T("%s orta sahada topla buluştu", "%s picks it up in midfield") % ad, T("%s orta alanda pas yapıyor", "%s are passing it around in midfield") % tk, T("%s sabırla oyun kuruyor", "%s are building patiently") % tk])
	return _sec([T("%s topu kendi yarı sahasında çeviriyor", "%s keep it in their own half") % tk, T("%s arkadan oyun kuruyor", "%s plays it out from the back") % ad, T("%s acele etmiyor", "%s are in no hurry") % tk])

# her karede (oyun zamanıyla): söylenecek yeni bir cümle varsa döner, yoksa ""
func tik(dt: float) -> String:
	if tepki != "":
		tepki_t -= dt
		if tepki_t <= 0.0:
			son = tepki; tepki = ""; bosluk = 0.0; return son
		return ""
	bosluk += dt; sus -= dt
	if sus > 0.0 or bosluk < beklenen: return ""
	bosluk = 0.0; beklenen = 4.5 + rng.randf() * 3.5
	var x := _durum()
	if x != "": son = x
	return x
