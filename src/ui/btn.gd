class_name Btn
extends BaseButton
## Fabric button with a thick lower edge that gives way under the finger.

const LIP := 9.0                      # height of the lower edge

var tint := Ui.ORANGE
var ink := Ui.WHITE
var box: HBoxContainer
var sound := "tap"
var radius := 34
var pad := Vector2(44, 22)
var _face: StyleBoxFlat
var _edge: StyleBoxFlat
var _light := false
var _tw: Tween


static func make(text: String, color := Ui.ORANGE, size := Ui.L, px := 44.0, py := 22.0) -> Btn:
	var b := Btn.new()
	b.pad = Vector2(px, py)
	b._style(color)
	b.box = Ui.row(12)
	b.box.alignment = BoxContainer.ALIGNMENT_CENTER
	b.box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.box.offset_bottom = -LIP
	b.add_child(b.box)
	b.box.minimum_size_changed.connect(b.update_minimum_size)
	if text != "":
		b.word(text, size)
	return b


## Round button with a single symbol or sticker.
static func round(symbol: String, color := Ui.CREAM, diameter := 112.0) -> Btn:
	var b := Btn.make("", color, Ui.L, 0, 0)
	b.radius = int(diameter * 0.5)
	b._style(color)
	b.custom_minimum_size = Vector2(diameter, diameter)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.box.add_child(Ui.glyph(symbol, int(diameter * 0.46), b.ink) if symbol.length() == 1 else Ui.icon(symbol, diameter * 0.74))
	return b


func _init() -> void:
	focus_mode = Control.FOCUS_NONE


## Inside a list the finger must also reach the scroller. Everywhere else the touch ends here,
## otherwise the town below would take it as a tap of its own.
func _enter_tree() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var p := get_parent()
	while p is Control:
		if p is ScrollContainer:
			mouse_filter = Control.MOUSE_FILTER_PASS
			break
		p = p.get_parent()


func _style(color: Color) -> void:
	tint = color
	ink = Ui.INK if color.get_luminance() > 0.72 else Ui.WHITE
	_face = Ui.flat(color, radius)
	_light = color in [Ui.CREAM, Ui.WHITE, Ui.PAPER]
	_edge = Ui.flat(Color("dfc692") if _light else Ui.darker(color), radius)
	queue_redraw()


func recolor(color: Color) -> void:
	if color != tint:
		_style(color)


func _draw() -> void:
	var low := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var off_ := disabled
	_face.bg_color = Color("ddcfb4") if off_ else (tint.darkened(0.04) if low else tint)
	var e := _edge.bg_color
	if off_:
		_edge.bg_color = Color("c9b897")
	var drop := LIP * 0.7 if low else 0.0
	if _light and not off_:
		_face.border_color = Color("ecd9ad")
		_face.set_border_width_all(3)
	else:
		_face.set_border_width_all(0)
	draw_style_box(_edge, Rect2(0, drop, size.x, size.y - drop))
	draw_style_box(_face, Rect2(0, drop, size.x, size.y - LIP))
	_edge.bg_color = e


func word(text: String, size := Ui.L) -> Label:
	var l := Ui.label(text, size, ink, true)
	box.add_child(l)
	return l


func pic(n: String, px := 60.0) -> TextureRect:
	var i := Ui.icon(n, px)
	box.add_child(i)
	return i


func sym(g: String, px := Ui.L) -> Label:
	var l := Ui.glyph(g, px, ink)
	box.add_child(l)
	return l


func _get_minimum_size() -> Vector2:
	var s := Vector2(pad.x * 2.0, pad.y * 2.0 + LIP)
	return s + box.get_combined_minimum_size() if box else s


func _ready() -> void:
	button_down.connect(_down)
	button_up.connect(_up)
	pressed.connect(func() -> void:
		if sound != "":
			Audio.tap(sound))


func off(v: bool) -> Btn:
	if disabled != v:
		disabled = v
		queue_redraw()
	box.modulate = Color(0.55, 0.45, 0.38, 0.62) if v else Color.WHITE
	return self


func _down() -> void:
	box.position.y += LIP * 0.7
	_squeeze(0.96)


func _up() -> void:
	box.offset_top = 0
	box.offset_bottom = -LIP
	_squeeze(1.0)


func _squeeze(k: float) -> void:
	offset_transform_enabled = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "offset_transform_scale", Vector2.ONE * k, 0.07 if k < 1.0 else 0.22).set_trans(Tween.TRANS_BACK if k >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
