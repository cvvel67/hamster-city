extends Sheet
## A decoration that is already standing: move it or put it away.


func prepare() -> void:
	var d := city.decor_by_id(arg)
	title = Loc.t("d." + d.type)
	pic = "decor_" + d.type
	share = 0.4


func build() -> void:
	var d := city.decor_by_id(arg)
	body.add_child(Ui.row(12, [Ui.glyph(Ui.G_MOOD, 42, Ui.GREEN), Ui.label(Loc.t("place.beauty", [Loc.dec(Defs.decor_of[d.type].beauty)]), 38)]))
	tools(self)


## The two buttons under every decoration.
static func tools(sheet: Sheet) -> void:
	var ui := sheet.ui
	var id := int(sheet.arg)
	var h := Ui.row(18)
	var m := Btn.make("", Ui.ORANGE, 40, 30, 22)
	m.sym(Ui.G_MOVE, 42)
	m.word(Loc.t("bld.move"), 40)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.pressed.connect(func() -> void: ui.place(ui.placer.move_decor.bind(id)))
	var r := Btn.make("", Ui.CREAM, 40, 30, 22)
	r.sym(Ui.G_TRASH, 42)
	r.word(Loc.t("bld.stow"), 40)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.pressed.connect(func() -> void:
		ui.close()
		Game.city.remove_decor(id))
	h.add_child(r)
	h.add_child(m)
	sheet.foot.add_child(h)
