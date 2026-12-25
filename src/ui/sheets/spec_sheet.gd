extends Sheet
## The one lasting decision about a grown building: what it should be known for.

var b: Building


func prepare() -> void:
	b = city.by_id.get(arg)
	title = Loc.t("sheet.spec")
	pic = Ui.building_icon(b.type, b.level)
	share = 0.74


static func shown(effect: String, v: float) -> String:
	return Loc.dec(v) if effect in ["beauty", "beds", "depot"] else Loc.pct(v)


func build() -> void:
	body.add_child(Ui.para(Loc.t("spec.pick" if b.spec == "" else "spec.swap"), 35))
	var master := b.level >= Defs.spec_master(b.type)
	var hint := city.spec_hint(b) if b.spec == "" else ""
	var cost := city.spec_cost(b)
	for sp: Dictionary in Defs.specs_for(b.type):
		var on: bool = b.spec == sp.id
		var p := Ui.card(24, Color("fbe0b0") if on else Ui.PAPER_LOW, 36)
		body.add_child(p)
		var h := Ui.row(22)
		p.add_child(h)
		h.add_child(Ui.icon("spec_" + sp.id, 150))
		var v := Ui.col(8)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(Ui.para(Loc.t("spec." + sp.id), 42, Ui.INK))
		(v.get_child(0) as Label).add_theme_font_override("font", Ui.bold)
		v.add_child(Ui.para(Loc.t("spec.%s.d" % sp.id, [shown(sp.effect, sp.value[1 if master else 0])]), 34))
		if not master:
			v.add_child(Ui.para(Loc.t("spec.master", [Defs.spec_master(b.type), shown(sp.effect, sp.value[1])]), 29, Ui.TEAL.darkened(0.2)))
		if hint == sp.id:
			var c := Ui.chip(Ui.G_STAR, Loc.t("spec.hint"), Color("fbe7b4"))
			c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			v.add_child(c)
		if on:
			var c := Ui.chip(Ui.G_CHECK, Loc.t("spec.now"), Color("e3efcb"))
			c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			v.add_child(c)
			continue
		var go := Btn.make("", Ui.ORANGE, 38, 34, 16)
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.word(Loc.t("spec.take"), 38)
		if cost.size() > 0:
			go.box.add_child(Ui.amount("seeds", Loc.num(cost.seeds), 36, 50, Ui.WHITE))
			live(func() -> void: go.off(not city.has(cost)))
		go.sound = ""
		go.pressed.connect(func() -> void:
			if city.choose_spec(b, sp.id):
				ui.close())
		v.add_child(go)
		if hint == sp.id:
			spots["spec"] = go
