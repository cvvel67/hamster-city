class_name Toasts
extends VBoxContainer
## Short notes under the top bar. New ones push older ones down, each leaves by itself.

const KEEP := 3.2
const MOST := 3
var _wait: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	alignment = BoxContainer.ALIGNMENT_BEGIN


func note(text: String, pic := "", who: Resident = null, tap := Callable()) -> void:
	_wait.append([text, pic, who, tap])
	_next()


func _next() -> void:
	if _wait.is_empty() or get_child_count() >= MOST:
		return
	var n: Array = _wait.pop_front()
	var p := PanelContainer.new()
	var b := StitchBox.make(Ui.PAPER, Ui.PAPER_EDGE, Ui.THREAD, 40, 9)
	b.pad(26, 13)
	b.shadow = 10
	b.width = 3
	p.add_theme_stylebox_override("panel", b)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := Ui.row(14)
	if n[2]:
		h.add_child(Face.of(n[2], 78))
	elif n[1] != "":
		h.add_child(Ui.icon(n[1], 74) if String(n[1]).length() > 1 else Ui.glyph(n[1], 48))
	var l := Ui.label(n[0], 34, Ui.INK, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = minf(Ui.bold.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 6, 640)
	h.add_child(l)
	p.add_child(h)
	var go: Callable = n[3]
	if go.is_valid():
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				go.call()
				p.modulate.a = 0.0)
	else:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	Ui.pop(p, 0.8)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.15)
	tw.tween_interval(KEEP)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		remove_child(p)
		p.queue_free()
		_next())
