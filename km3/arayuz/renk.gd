# Okunur renkler (G154, 26 Ara 2026): yazının rengi, üstünde durduğu zemine göre TEK yerden seçilir.
# Kök nedenler buradaydı: (1) düğmelerde yalnız "font_color" ve "normal" zemin veriliyor, üstüne gelme / basılı / odak durumunda
# Godot'nun kendi beyaz yazısı ve gri zemini görünüyordu (beyaz düğmede beyaz yazı); (2) kulüp kutularında yazı rengi, okunurluğa değil
# iki rengin RGB uzaklığına göre seçiliyordu (yeşil üstüne kırmızı). Yeni düğme ve renkli kutu buradan geçer.
extends RefCounted
class_name Renk

const KOYU_YAZI := Color("#1a2322")
const ESIK := 4.5         # WCAG AA, normal yazı

static func _isik(c: Color) -> float:
	var r := c.srgb_to_linear()
	return .2126 * r.r + .7152 * r.g + .0722 * r.b
static func oran(a: Color, b: Color) -> float:
	var x := _isik(a); var y := _isik(b)
	return (maxf(x, y) + .05) / (minf(x, y) + .05)

# istenen yazı rengi bu zeminde okunuyorsa kendisi; okunmuyorsa beyaz ya da koyu yazıdan hangisi okunuyorsa o
static func okunur(zemin: Color, istenen := Color.WHITE, esik := ESIK) -> Color:
	for y in [istenen, Color.WHITE, KOYU_YAZI]:
		if oran(zemin, y) >= esik: return y
	return Color.BLACK

# kulüp verisindeki renk (boş / bozuksa yedek)
static func veri(c, yedek := Color.WHITE) -> Color:
	return Color(str(c)) if c != null and Color.html_is_valid(str(c)) else yedek
# kulüp kutusu → [zemin, yazı]: zemin birinci renk, yazı ikinci renk (yetmezse beyaz, koyu). Renk az farkla kalıyorsa zemin en çok
# %15 koyulur / açılır ki kulübün kendi renk çifti korunsun (kırmızı üstüne beyaz gibi)
static func kulup(c1, c2) -> Array:
	var z := veri(c1, Color("#444444"))
	for y in [veri(c2), Color.WHITE, KOYU_YAZI]:
		for k in 6:
			var zk := z.darkened(k * .03) if _isik(y) > _isik(z) else z.lightened(k * .03)
			if oran(zk, y) >= ESIK: return [zk, y]
	return [z, Color.BLACK]

# zeminin, bu yazıyla hâlâ okunan bir tonu (üstüne gelince / basılınca)
static func _ton(zemin: Color, yazi: Color, adaylar: Array) -> Color:
	for c in adaylar:
		if oran(c, yazi) >= ESIK: return c
	return zemin

# düğmenin BÜTÜN durumları: normal, üstüne gelince, basılı, seçili. kutu: normal zeminin StyleBoxFlat'ı (renk, köşe, pay oradan)
static func dugme(b: Button, kutu: StyleBoxFlat, yazi := Color.WHITE, ustunde = null, basili = null) -> void:
	var z := kutu.bg_color
	var y := okunur(z, yazi)
	var hz: Color = ustunde if ustunde != null and oran(ustunde, y) >= ESIK else _ton(z, y, [z.lightened(.12), z.darkened(.08)])
	var bz: Color = basili if basili != null and oran(basili, y) >= ESIK else _ton(z, y, [z.darkened(.14), z.lightened(.25)])
	b.add_theme_stylebox_override("normal", kutu)
	for d in [["hover", hz], ["pressed", bz], ["hover_pressed", bz]]:
		var s := kutu.duplicate() as StyleBoxFlat; s.bg_color = d[1]
		b.add_theme_stylebox_override(d[0], s)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, y)
