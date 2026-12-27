# ◀ değer ▶ seçici: açılır liste yerine iki büyük ok düğmesi. VR lazeri, dokunmatik ve fare için güvenilir
# (açılır pencere gerektirmez). OptionButton'ın kullandığımız parçalarını taklit eder.
extends HBoxContainer
class_name Secici

signal item_selected(i: int)

var _ogeler: PackedStringArray = []
var selected := -1
var _etiket: Label
var _kutu: PanelContainer

func _init() -> void:
	add_theme_constant_override("separation", 6)
	custom_minimum_size = Vector2(0, 46)
	var sol := _ok("<")
	sol.pressed.connect(func(): _kay(-1))
	add_child(sol)
	var kutu := PanelContainer.new(); kutu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s := StyleBoxFlat.new(); s.bg_color = Color("#706b63"); s.set_corner_radius_all(8); s.set_content_margin_all(8)
	s.content_margin_left = 4; s.content_margin_right = 4
	kutu.add_theme_stylebox_override("panel", s)
	_etiket = Label.new(); _etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_etiket.add_theme_font_size_override("font_size", 18); _etiket.add_theme_color_override("font_color", Color.WHITE)
	_etiket.clip_text = true; _etiket.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	kutu.add_child(_etiket); add_child(kutu); _kutu = kutu
	kutu.resized.connect(_sigdir)
	var sag := _ok(">")
	sag.pressed.connect(func(): _kay(1))
	add_child(sag)
	_sol = sol; _sag = sag

var _sol: Button; var _sag: Button
# yönle gezinti: ‹ ve › birbirine bağlı; yan yana duran seçicide › sonrakinin ‹'ine geçer (kendiliğinden aramada atlanıyordu)
func _ready() -> void:
	_sol.focus_neighbor_right = _sol.get_path_to(_sag); _sag.focus_neighbor_left = _sag.get_path_to(_sol)
static func yan_yana(a: Secici, b: Secici) -> void:
	a._sag.focus_neighbor_right = a._sag.get_path_to(b._sol); b._sol.focus_neighbor_left = b._sol.get_path_to(a._sag)

func dar(v: bool) -> void:   # küçük masaüstü penceresinde üçlü sıra: oklar daralır, yazıya yer kalır
	for b: Button in [_sol, _sag]: b.custom_minimum_size.x = 34 if v else 52

func _ok(t: String) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(52, 46)
	b.add_theme_font_size_override("font_size", 22)
	var s := StyleBoxFlat.new(); s.set_corner_radius_all(8); s.bg_color = Color("#1f3b3c")
	Renk.dugme(b, s, Color.WHITE, Color("#2c5354"))
	var o := s.duplicate() as StyleBoxFlat; o.draw_center = false; o.border_color = Color("#f3d35a"); o.set_border_width_all(3)
	b.add_theme_stylebox_override("focus", o)   # yalnız çerçeve: basılı zemini örtmez, kolla / klavyeyle gezerken yer görünür
	# basılınca turuncu: yazısı da turuncuda okunan renge döner
	var sb := s.duplicate() as StyleBoxFlat; sb.bg_color = Color("#e5722f")
	b.add_theme_stylebox_override("pressed", sb); b.add_theme_color_override("font_pressed_color", Renk.okunur(sb.bg_color))
	return b

func _kay(d: int) -> void:
	if _ogeler.is_empty(): return
	select(posmod(selected + d, _ogeler.size()))
	item_selected.emit(selected)

func add_item(t: String) -> void:
	_ogeler.append(t)
	if selected < 0: select(0)

func clear() -> void:
	_ogeler.clear(); selected = -1; _etiket.text = ""

func select(i: int) -> void:
	if _ogeler.is_empty(): return
	selected = clampi(i, 0, _ogeler.size() - 1)
	_etiket.text = _ogeler[selected]
	_sigdir()

# dar kutuda (telefonda üçlü sıra: Süre · Zorluk · Kamera) yazı kesilmesin: sığana kadar küçülür (en az 10)
# dil çevirisi yazıyı select() dışında değiştirebilir: yazı değişince yeniden sığdır
var _sigan := ""
func _process(_dt: float) -> void:
	if _etiket.tr(_etiket.text) != _sigan: _sigdir()

func _sigdir() -> void:
	if _kutu == null or _kutu.size.x <= 0: return
	_sigan = _etiket.tr(_etiket.text)   # ekranda görünen (çevrilmiş) yazı
	var yer := _kutu.size.x - 10.0
	var yazi := _etiket.get_theme_font("font")
	var b := 18
	while b > 10 and yazi.get_string_size(_sigan, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x > yer: b -= 1
	_etiket.add_theme_font_size_override("font_size", b)

func kay(d: int) -> void: _kay(d)
func metin() -> String: return _etiket.text
