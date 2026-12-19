# Kaptan Mecit 3 — skorun altındaki zaman çizgisi: 0–90' ilerleyiş, devre arası çentiği ve gol / kart / değişiklik işaretleri
# (Champion Battle Manager 4.28 egik.js cizgiIsaret'in karşılığı; otomatik çapraz derç, Emre 19 Ara 2026).
# Üstte ev sahibinin (soldaki takım), altta misafirin olayları; renk takımın forması.
extends Control
class_name Cizgi

var ana

func _init(a) -> void:
	ana = a
	custom_minimum_size = Vector2(0, 16)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if visible: queue_redraw()

# zaman çizgisi işaretleri: [dakika, takım (tabela sırası 0 sol / 1 sağ), tür "g" / "s" / "k" / "d"]
func cizgi_isaret() -> Array:
	var M = ana.M
	var a: Array = []
	if M == null or ana.dis != null: return a
	for e in M.events: a.append([int(e.min), ana._y(int(e.team)), "g"])
	for k in M.kartlar:
		if (k as Array).size() > 3: a.append([int(k[3]), ana._y(int(k[0])), "k" if str(k[2]) == "K" else "s"])
	for dg in M.degisiklikler: a.append([int(dg.min), ana._y(int(dg.team)), "d"])
	return a

func _draw() -> void:
	var M = ana.M
	if M == null or ana.dis != null: return
	var w := size.x; var orta := size.y * .5
	draw_rect(Rect2(0, orta - 1.5, w, 3), Color(1, 1, 1, .22))
	var dk: float = clampf(float(M.clock) / maxf(float(M.dur), 1.0), 0.0, 1.0)
	draw_rect(Rect2(0, orta - 1.5, w * dk, 3), Color("#f3d35a"))
	draw_rect(Rect2(w * .5 - 1, orta - 4, 2, 8), Color(1, 1, 1, .6))   # devre arası
	for x in cizgi_isaret():
		var px: float = clampf(float(x[0]) / 90.0, 0.0, 1.0) * w
		var ust: bool = int(x[1]) == 0
		var y: float = orta - 5.5 if ust else orta + 5.5
		match str(x[2]):
			"g":
				var r := Color(str(M.T[ana._y(int(x[1]))].kit.c1))
				draw_circle(Vector2(px, y), 4.2, Color(.05, .07, .09))
				draw_circle(Vector2(px, y), 3.3, Color.WHITE if r.get_luminance() < .3 else r)
			"s": draw_rect(Rect2(px - 2, y - 3.5, 4, 7), Color("#f3d35a"))
			"k": draw_rect(Rect2(px - 2, y - 3.5, 4, 7), Color("#e0392b"))
			"d":
				var c := Color("#5fd17a")
				draw_line(Vector2(px, y - 3.5), Vector2(px, y + 3.5), c, 2.0)
				draw_line(Vector2(px - 3, y), Vector2(px + 3, y), c, 2.0)
