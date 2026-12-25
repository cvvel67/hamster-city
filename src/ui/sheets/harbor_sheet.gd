extends Sheet
## The paper boat: fill its crates, wave it off. A full boat comes back with something golden.


func prepare() -> void:
	title = Loc.t("sheet.harbor")
	pic = "v_boat"
	share = 0.62


func build() -> void:
	var s: Dictionary = city.s.boat
	if s.is_empty() or float(s.left) > 0.0:
		var l := Ui.para("", 38, Ui.INK)
		body.add_child(Ui.row(18, [Ui.icon("v_boat", 150), l]))
		live(func() -> void: l.text = Loc.t("harbor.away", [Loc.time(city.s.boat.get("left", 0.0))]))
		body.add_child(Ui.para(Loc.t("harbor.away.d"), 33))
		return
	body.add_child(Ui.para(Loc.t("harbor.d"), 34))
	var g := Ui.grid(3, 14)
	body.add_child(g)
	for i in s.crates.size():
		var k: Dictionary = s.crates[i]
		var b := Btn.make("", Color("e3efcb") if k.done else Ui.WHITE, 30, 10, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 290
		var v := Ui.col(6)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.box.add_child(v)
		v.add_child(Ui.icon(k.of, 130))
		if k.done:
			v.add_child(Ui.glyph(Ui.G_CHECK, 60, Ui.GREEN))
			b.sound = ""
		else:
			var l := Ui.label("", 34, Ui.INK, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
			var gi := Defs.gi(k.of)
			live(func() -> void:
				l.text = "%s/%s" % [Loc.num(minf(floorf(city.s.stock[gi]), k.n)), Loc.num(k.n)]
				l.add_theme_color_override("font_color", Ui.GREEN.darkened(0.2) if city.s.stock[gi] >= float(k.n) else Ui.RED))
			var a := Ui.amount("seeds", Loc.num(k.seeds), 32, 44)
			a.alignment = BoxContainer.ALIGNMENT_CENTER
			v.add_child(a)
			b.pressed.connect(func() -> void:
				var at := b.global_position + b.size * 0.5
				if city.trade.load_crate(i) > 0.0:
					ui.fly("seeds", 8, at)
					rebuild()
				else:
					Audio.play("error", -4.0))
		g.add_child(b)
	var full := city.trade.boat_full()
	var some: bool = s.crates.any(func(k: Dictionary) -> bool: return k.done)
	var go := Btn.make("", Ui.ORANGE if full else Ui.CREAM, 44, 40, 24)
	go.word(Loc.t("harbor.sail" if full else "harbor.sail_part"), 42)
	if full:
		go.pic("acorns", 64)
	go.off(not some)
	go.pressed.connect(func() -> void:
		var at := go.global_position + go.size * 0.5
		var got := city.trade.sail()
		if int(got.get("acorns", 0)) > 0:
			ui.fly("acorns", got.acorns, at)
		rebuild())
	foot.add_child(go)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "boat":
		rebuild()
