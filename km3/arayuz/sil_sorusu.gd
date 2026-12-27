# "Verilerimi sil" sorusu (düz ekran): bütün ekranı kaplar; ne gider, ne kalır yazar. Kurallar Mola'dadır (sil_sor / sil_basildi /
# sil_onayla), VR aynı kuralları kendi panelinde kullanır (vr/vr.gd). Vazgeç öne seçilidir; Esc / B / geri tuşu vazgeçer (ana.gd).
extends ColorRect
class_name SilSorusu

const DUGME_BOY := 76.0   # mantıksal birim: telefonda en az 44 nokta (dik 390 → 600, yatay 390 → 624 birim)
var mola: Mola
var vazgec: Button
var onay: Button
var _hazir := false

func _init(m: Mola) -> void:
	mola = m
	color = Color(0.02, 0.04, 0.05, .82)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED

func _ready() -> void: kur()

func _yazi(t: String, boy: int, renk: Color) -> Label:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", boy); l.add_theme_color_override("font_color", renk)
	return l

func _dugme(t: String, renk: Color) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(0, DUGME_BOY); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 23)
	_boya(b, renk)
	return b

func _boya(b: Button, renk: Color) -> void:
	Renk.dugme(b, _kutu(renk), Color.WHITE)
	var o := _kutu(renk); o.draw_center = false; o.border_color = Color("#f3d35a"); o.set_border_width_all(5)
	b.add_theme_stylebox_override("focus", o)

func _kutu(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(12); s.set_content_margin_all(12)
	return s

func kur() -> void:
	for x in get_children(): remove_child(x); x.queue_free()
	vazgec = null; onay = null
	var orta := CenterContainer.new(); orta.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(orta)
	var p := PanelContainer.new(); p.custom_minimum_size.x = minf(700.0, get_viewport_rect().size.x - 24.0)
	var ks := _kutu(Color("#24302f")); ks.set_content_margin_all(20); ks.border_color = Color("#f3d35a"); ks.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", ks); orta.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v)
	if mola.sil_sonuc != "":
		v.add_child(_yazi(mola.sil_sonuc, 24, Color.WHITE))
		vazgec = _dugme("OK" if Dil.en else "Tamam", Color("#2c5d86")); v.add_child(vazgec)
		vazgec.pressed.connect(mola.sil_kapat)
		_odak_kilitle([vazgec])
	else:
		var m := mola.sil_metni()
		v.add_child(_yazi(m[0], 30, Color("#f3d35a")))
		for i in range(1, m.size()): v.add_child(_yazi(m[i], 20, Color.WHITE))
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); v.add_child(h)
		vazgec = _dugme(mola.sil_dugmeleri()[0], Color("#2c5d86")); h.add_child(vazgec)
		vazgec.pressed.connect(mola.sil_kapat)
		onay = _dugme(mola.sil_dugmeleri()[1], Color("#4a5452")); h.add_child(onay)
		_hazir = false
		# basış da bırakış da soru okunur olduktan sonra: beklerken başlamış basış, bırakılınca silmez
		onay.button_down.connect(mola.sil_basildi)
		onay.pressed.connect(mola.sil_onayla)
		_odak_kilitle([vazgec, onay])
	vazgec.grab_focus()

# odak sorunun dışına çıkmaz (arkadaki düğmelere oklarla / kolla gidilmez)
func _odak_kilitle(D: Array) -> void:
	for i in D.size():
		var b: Button = D[i]; var ben := b.get_path(); var once: NodePath = D[posmod(i - 1, D.size())].get_path(); var sonra: NodePath = D[(i + 1) % D.size()].get_path()
		b.focus_neighbor_left = once; b.focus_neighbor_right = sonra; b.focus_previous = once; b.focus_next = sonra
		b.focus_neighbor_top = ben; b.focus_neighbor_bottom = ben

func _process(_dt: float) -> void:
	if onay and mola.sil_hazir() != _hazir:   # beklerken gri, basılabilir olunca kırmızı
		_hazir = not _hazir
		_boya(onay, Color("#a3271c") if _hazir else Color("#4a5452"))
