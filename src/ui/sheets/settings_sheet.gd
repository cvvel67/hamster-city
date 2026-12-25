extends Sheet
## Sound, picture quality, language, starting over.


func prepare() -> void:
	title = Loc.t("sheet.settings")
	share = 0.78


func build() -> void:
	for e: Array in [["music", Ui.G_MUSIC], ["sound", Ui.G_SOUND], ["ambient", "decor_tulips"]]:
		var h := Ui.row(18)
		h.add_child(Ui.glyph(e[1], 50, Ui.INK) if String(e[1]).length() == 1 else Ui.icon(e[1], 66))
		h.get_child(0).custom_minimum_size.x = 76
		var l := Ui.label(Loc.t("opt." + e[0]), 36, Ui.INK, true)
		l.custom_minimum_size.x = 270
		h.add_child(l)
		h.add_child(Slide.make(Prefs.at(e[0]), func(v: float) -> void: Prefs.put(e[0], snappedf(v, 0.05))))
		body.add_child(h)
	body.add_child(_choice("opt.quality", "quality", [[-1, "opt.q.auto"], [0, "opt.q.low"], [1, "opt.q.mid"], [2, "opt.q.high"]]))
	body.add_child(_choice("opt.fps", "fps", [[30, "30"], [60, "60"]]))
	body.add_child(_choice("opt.clock", "clock_mode", [[0, "opt.clock.fast"], [1, "opt.clock.real"]]))
	body.add_child(_choice("opt.lang", "lang", [["pl", "Polski"], ["en", "English"]]))
	body.add_child(_choice("opt.haptics", "haptics", [[false, "ui.off"], [true, "ui.on"]]))
	body.add_child(_choice("opt.bubbles", "bubbles", [[false, "ui.off"], [true, "ui.on"]]))
	section(Loc.t("opt.town"))
	var n := LineEdit.new()
	n.text = city.s.name
	n.max_length = 18
	n.add_theme_font_override("font", Ui.bold)
	n.add_theme_font_size_override("font_size", 40)
	n.text_changed.connect(func(t: String) -> void:
		if t.strip_edges() != "":
			city.s.name = t.strip_edges()
			Game.save_soon())
	body.add_child(n)
	var again := Btn.make(Loc.t("opt.restart"), Ui.CREAM, 34, 30, 16)
	var tree := ui.get_tree()              # the answer comes when this sheet is long gone
	again.pressed.connect(func() -> void:
		ui.ask(Loc.t("opt.restart.ask"), Loc.t("opt.restart.d"), Loc.t("opt.restart.yes"), func() -> void:
			Game.new_town(Loc.t("town.default"))
			tree.reload_current_scene(), "clock"))
	body.add_child(again)
	var c := Ui.para(Loc.t("opt.credits", [ProjectSettings.get_setting("application/config/version")]), 28)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(c)
	var l := Btn.make(Loc.t("opt.licenses"), Ui.CREAM, 30, 24, 12)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.pressed.connect(func() -> void: ui.open("licenses"))
	body.add_child(l)


func _choice(label: String, key: String, options: Array) -> Control:
	var h := Ui.row(10)
	var l := Ui.label(Loc.t(label), 34, Ui.INK, true)
	l.custom_minimum_size.x = 250
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	for o: Array in options:
		var on: bool = Prefs.at(key) == o[0]
		var b := Btn.make(Loc.t(o[1]), Ui.ORANGE if on else Ui.CREAM, 31, 12, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Prefs.put(key, o[0])
			if key == "lang":
				get_tree().reload_current_scene()
			else:
				rebuild())
		h.add_child(b)
	return h


class Slide extends Control:
	var value := 0.5
	var done: Callable

	static func make(v: float, then: Callable) -> Slide:
		var s := Slide.new()
		s.value = v
		s.done = then
		s.custom_minimum_size = Vector2(0, 84)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return s

	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			value = clampf((e.position.x - 34.0) / (size.x - 68.0), 0.0, 1.0)
			queue_redraw()
			done.call(value)
			accept_event()
		elif e is InputEventMouseButton and not e.pressed:
			Audio.tap()

	func _draw() -> void:
		var y := size.y * 0.5
		var x := lerpf(34.0, size.x - 34.0, value)
		draw_style_box(Ui.flat(Color("e8d5ae"), 14), Rect2(20, y - 14, size.x - 40, 28))
		draw_style_box(Ui.flat(Ui.ORANGE, 14), Rect2(20, y - 14, x - 20, 28))
		draw_circle(Vector2(x, y + 4), 34, Color(0.3, 0.16, 0.08, 0.18), true, -1, true)
		draw_circle(Vector2(x, y), 34, Ui.WHITE, true, -1, true)
		draw_circle(Vector2(x, y), 27, Ui.GOLD, true, -1, true)
		for o: Vector2 in [Vector2(-8, -8), Vector2(8, -8), Vector2(-8, 8), Vector2(8, 8)]:
			draw_circle(Vector2(x, y) + o, 4.2, Color("a8701a"), true, -1, true)
