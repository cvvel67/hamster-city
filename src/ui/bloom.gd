class_name Bloom
extends BaseButton
## The town's level as a sewn flower: petals fill one after another while bloom points come in.

const PETALS := 10
var level := 1: set = _set_level
var value := 0.0: set = _set_value
var shown := 0.0
var _label: Label


func _init() -> void:
	custom_minimum_size = Vector2(156, 156)
	focus_mode = Control.FOCUS_NONE
	_label = Ui.label("1", 58, Ui.INK, true)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.offset_top = -4
	add_child(_label)


func _set_level(v: int) -> void:
	level = v
	_label.text = str(v)
	_label.add_theme_font_size_override("font_size", 58 if v < 100 else 46)


func _set_value(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	set_process(true)


func _process(dt: float) -> void:
	shown = lerpf(shown, value, 1.0 - exp(-dt * 6.0))
	if absf(shown - value) < 0.002:
		shown = value
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	for i in PETALS:
		var a := -PI * 0.5 + (i + 0.5) * TAU / PETALS
		var p := c + Vector2(cos(a), sin(a)) * r * 0.70
		draw_circle(p + Vector2(0, 5), r * 0.29, Color(0.3, 0.16, 0.08, 0.16), true, -1, true)
	for i in PETALS:
		var a := -PI * 0.5 + (i + 0.5) * TAU / PETALS
		var p := c + Vector2(cos(a), sin(a)) * r * 0.70
		var f := clampf(shown * PETALS - i, 0.0, 1.0)
		draw_circle(p, r * 0.29, Ui.WHITE, true, -1, true)
		draw_circle(p, r * 0.23, Color("eed9ae").lerp(Ui.ORANGE, f), true, -1, true)
	draw_circle(c, r * 0.62, Ui.WHITE, true, -1, true)
	draw_circle(c, r * 0.54, Color("ffd766"), true, -1, true)
	draw_arc(c, r * 0.46, 0, TAU, 40, Color("e9b53c"), 3.0, true)
