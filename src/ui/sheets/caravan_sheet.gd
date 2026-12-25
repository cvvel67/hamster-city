extends Sheet
## The beetle merchant buys one product far above the market price, then rolls on.


func prepare() -> void:
	title = Loc.t("sheet.caravan")
	pic = "v_caravan"
	share = 0.5


func build() -> void:
	var c: Dictionary = city.s.caravan
	if not c.get("here", false):
		body.add_child(Ui.para(Loc.t("caravan.gone"), 38, Ui.INK))
		return
	var gi := Defs.gi(c.of)
	var left := Ui.para("", 34)
	body.add_child(left)
	var h := Ui.row(24)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(h)
	h.add_child(Ui.icon(c.of, 190))
	var v := Ui.col(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Ui.label(Loc.t("g." + c.of), 44, Ui.INK, true))
	var pr := Ui.row(12, [Ui.amount("seeds", Loc.num(c.price), 42), Ui.chip("", "×2,4" if Loc.lang == "pl" else "×2.4", Color("e3efcb"))])
	v.add_child(pr)
	var n := Ui.label("", 34, Ui.SOFT, true)
	v.add_child(n)
	h.add_child(v)
	var go := Btn.make("", Ui.GREEN, 44, 40, 24)
	var w := go.word("", 44)
	foot.add_child(go)
	live(func() -> void:
		var k: Dictionary = city.s.caravan
		if not k.get("here", false):
			return
		left.text = Loc.t("caravan.left", [Loc.time(k.left)])
		var q := floorf(minf(city.s.stock[gi], k.room))
		n.text = Loc.t("caravan.room", [Loc.num(k.room), Loc.num(floorf(city.s.stock[gi]))])
		w.text = Loc.t("caravan.sell", [Loc.num(q), Loc.num(q * float(k.price))])
		go.off(q < 1.0))
	go.pressed.connect(func() -> void:
		var at := go.global_position + go.size * 0.5
		if city.trade.sell_to_caravan() > 0.0:
			ui.fly("seeds", 12, at))


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "caravan":
		rebuild()
