class_name Bar
extends Control
## Rounded progress bar with an optional caption.

var value := 0.0: set = _set_value
var tint := Ui.GREEN
var track := Color("e8d5ae")
var caption := "": set = _set_caption
var shown := 0.0


static func make(v := 0.0, color := Ui.GREEN, h := 30.0, w := 0.0) -> Bar:
	var b := Bar.new()
	b.tint = color
	b.custom_minimum_size = Vector2(w, h)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w == 0.0:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.shown = v
	b.value = v
	return b


func _set_value(v: float) -> void:
	value = clampf(v, 0.0, 1.0)
	set_process(true)


func _set_caption(t: String) -> void:
	if t != caption:
		caption = t
		queue_redraw()


func _process(dt: float) -> void:
	var before := shown
	shown = lerpf(shown, value, 1.0 - exp(-dt * 10.0))
	if absf(shown - value) < 0.002:
		shown = value
		set_process(false)
	if absf(shown - before) > 0.0001 or shown == value:
		queue_redraw()


func _draw() -> void:
	var h := size.y
	var r := int(h * 0.5)
	draw_style_box(Ui.flat(track, r), Rect2(Vector2.ZERO, size))
	if shown > 0.001:
		var w := maxf(size.x * shown, h)
		draw_style_box(Ui.flat(tint, r), Rect2(0, 0, w, h))
		draw_style_box(Ui.flat(tint.lightened(0.22), int(h * 0.12)), Rect2(h * 0.32, h * 0.18, maxf(w - h * 0.64, 2.0), h * 0.22))
	if caption != "":
		var fs := int(h * 0.80)
		var tw := Ui.bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2((size.x - tw) * 0.5, h * 0.5 + fs * 0.35)
		draw_string_outline(Ui.bold, p, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Ui.WHITE)
		draw_string(Ui.bold, p, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.INK)
