extends Sheet
## Every good in town: how much, where it is heading, what the market does with it.

const MODES := [["storage.auto", Ui.G_SWAP, Color("fff6e0")], ["storage.keep", Ui.G_LOCK, Color("f2b23c")], ["storage.sell", "seeds", Color("7aa94a")]]


func prepare() -> void:
	title = Loc.t("sheet.storage")
	pic = "gear_c_crate"
	share = 0.70


func build() -> void:
	var top := Ui.card(22)
	var l := Ui.para("", 34, Ui.INK)
	top.add_child(l)
	body.add_child(top)
	if city.shelf.open():
		var x := Btn.make("", Ui.CREAM, 34, 26, 14)
		x.sym(Ui.G_PIN, 36)
		x.word(Loc.t("sheet.plans"), 34)
		x.pressed.connect(func() -> void: ui.open("plans"))
		body.add_child(x)
	live(func() -> void: l.text = Loc.t("storage.sum", [Loc.num(city.eco.income), Loc.num(city.eco.income - city.eco.rent), Loc.num(city.eco.rent), Loc.num(city.eco.cap)]))
	for cat: String in ["product", "mid", "raw"]:
		var rows := []
		for i in Defs.goods.size():
			var g: Dictionary = Defs.goods[i]
			if g.cat == cat and (city.s.stock[i] > 0.0 or city.s.stat("made_" + g.id) > 0.0):
				rows.append(i)
		if rows.is_empty():
			continue
		section(Loc.t("g.cat." + cat))
		for i: int in rows:
			body.add_child(_row(i))


func _row(i: int) -> Control:
	var g: Dictionary = Defs.goods[i]
	var p := Ui.card(18, Ui.WHITE, 30)
	var h := Ui.row(18)
	p.add_child(h)
	h.add_child(Ui.icon(g.id, 96))
	var v := Ui.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var flow := Ui.label("", 31, Ui.SOFT, true)
	v.add_child(Ui.row(10, [Ui.wide(Ui.label(Loc.t("g." + g.id), 35, Ui.INK, true)), flow]))
	var bar := Bar.make(city.s.stock[i] / city.eco.cap, Ui.GREEN, 34)
	v.add_child(bar)
	var low := Ui.row(18, [Ui.amount("seeds", Loc.t("storage.price", [Loc.dec(city.eco.price[i])]), 28, 38, Ui.SOFT)])
	v.add_child(low)
	var held := Ui.label("", 28, Ui.SOFT)
	var pin := Ui.row(5, [Ui.glyph(Ui.G_PIN, 26, Ui.ORANGE), held])
	low.add_child(pin)
	live(func() -> void:
		var n := city.eco.net(i)
		flow.text = ("+" if n > 0.05 else "") + Loc.t("ui.rate", [Loc.rate(n) if n >= 0.0 else "−" + Loc.rate(-n)]) if absf(n) > 0.05 else ""
		flow.add_theme_color_override("font_color", Ui.GREEN.darkened(0.2) if n > 0.0 else Ui.RED)
		bar.value = city.s.stock[i] / city.eco.cap
		bar.tint = Ui.ORANGE if city.s.stock[i] >= city.eco.cap * 0.985 else Ui.GREEN
		bar.caption = "%s / %s" % [Loc.num(floorf(city.s.stock[i])), Loc.num(city.eco.cap)]
		var set_aside: float = city.shelf.want.get(g.id, 0.0)
		pin.visible = set_aside > 0.0
		held.text = Loc.t("storage.held", [Loc.num(set_aside)]))
	var m: Array = MODES[city.s.modes[i]]
	var b := Btn.make("", m[2], 28, 14, 12)
	b.custom_minimum_size.x = 176
	var c := Ui.col(0)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(Ui.glyph(m[1], 36, b.ink) if String(m[1]).length() == 1 else Ui.icon(m[1], 48))
	var t := Ui.label(Loc.t(m[0]), 27, b.ink, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(t)
	b.box.add_child(c)
	b.pressed.connect(func() -> void:
		city.set_mode(i, (city.s.modes[i] + 1) % 3)
		ui.toast(Loc.t(MODES[city.s.modes[i]][0] + ".d", [Loc.t("g." + g.id)]), g.id)
		rebuild())
	h.add_child(b)
	return p
