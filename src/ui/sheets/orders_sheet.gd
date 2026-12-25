extends Sheet
## Letters asking for goods. No deadlines: a letter waits until it is answered or put away.


func prepare() -> void:
	title = Loc.t("sheet.orders")
	pic = "mail"
	share = 0.70


func build() -> void:
	for i in city.s.orders.size():
		body.add_child(_letter(i))


func _letter(i: int) -> Control:
	var o: Dictionary = city.s.orders[i]
	if float(o.get("wait", 0.0)) > 0.0:
		var w := Ui.card(26)
		var l := Ui.label("", 34, Ui.SOFT, true)
		w.add_child(Ui.row(16, [Ui.glyph(Ui.G_TIME, 40, Ui.SOFT), l]))
		live(func() -> void: l.text = Loc.t("orders.wait", [Loc.clock(o.wait)]))
		return w
	var p := PanelContainer.new()
	var s := StitchBox.make(Ui.WHITE, Ui.PAPER_EDGE, Color("e9a79b"), 36, 10)
	s.pad(28, 24)
	s.width = 3
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := Ui.col(14)
	p.add_child(v)
	var h := Ui.row(18)
	v.add_child(h)
	h.add_child(Face.make(120).show_look("o%d" % int(o.id), int(o.fur), int(o.cloth), [["straw"], ["glasses"], ["bow"], ["scarf"], ["beret"], ["chef"], ["thimble"], ["captain"], ["top"], ["bag"], ["flower"], ["scarf"]][int(o.who) % 12]))
	h.add_child(Ui.wide(Ui.col(2, [Ui.label(Loc.t("who.%d" % int(o.who)), 34, Ui.INK, true), Ui.para(Loc.t("who.%d.d" % int(o.who)), 30)])))
	var need := Ui.row(14)
	v.add_child(need)
	for w: Array in o.wants:
		var c := Ui.card(16, Ui.PAPER_LOW, 28)
		var l := Ui.label("", 34, Ui.INK, true)
		c.add_child(Ui.row(8, [Ui.icon(w[0], 70), l]))
		var g := Defs.gi(w[0])
		var n := float(w[1])
		live(func() -> void:
			l.text = "%s/%s" % [Loc.num(minf(floorf(city.s.stock[g]), n)), Loc.num(n)]
			l.add_theme_color_override("font_color", Ui.GREEN.darkened(0.2) if city.s.stock[g] >= n else Ui.INK))
		need.add_child(c)
	var f := Ui.row(14)
	v.add_child(f)
	f.add_child(Ui.amount("seeds", Loc.num(o.seeds), 40))
	if o.get("treasure", false):
		f.add_child(Ui.icon("gift", 62))
	f.add_child(Ui.spring())
	var no := Btn.round(Ui.G_TRASH, Ui.CREAM, 100)
	no.pressed.connect(func() -> void:
		city.trade.skip_order(i)
		rebuild())
	f.add_child(no)
	var go := Btn.make(Loc.t("orders.send"), Ui.GREEN, 38, 34, 18)
	live(func() -> void: go.off(not city.trade.order_ready(i)))
	go.pressed.connect(func() -> void:
		var at := go.global_position + go.size * 0.5
		if not city.trade.fill_order(i).is_empty():
			ui.fly("seeds", 9, at)
			rebuild())
	f.add_child(go)
	return p


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "order":
		rebuild()
