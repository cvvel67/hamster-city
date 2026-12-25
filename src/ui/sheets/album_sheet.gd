extends Sheet
## Treasures found in the garden, arranged like a sticker album.


func prepare() -> void:
	title = Loc.t("sheet.album")
	pic = "gift"
	share = 0.72


func build() -> void:
	body.add_child(Ui.para(Loc.t("album.d"), 33))
	for st: Dictionary in Defs.sets:
		var done: bool = city.s.sets_done.has(st.id)
		var p := Ui.card(24, Color("e3efcb") if done else Ui.WHITE, 36)
		body.add_child(p)
		var v := Ui.col(10)
		p.add_child(v)
		var top := Ui.row(10, [Ui.wide(Ui.label(Loc.t("set." + st.id), 38, Ui.INK, true))])
		if done:
			top.add_child(Ui.glyph(Ui.G_CHECK, 42, Ui.GREEN))
		v.add_child(top)
		var h := Ui.row(8)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		for id: String in st.items:
			var n := int(city.s.treasures.get(id, 0))
			var c := Ui.col(0)
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var i := Ui.icon(id, 138)
			if n == 0:
				i.modulate = Color(0.25, 0.17, 0.1, 0.18)
			c.add_child(i)
			var l := Ui.label("×%d" % n if n > 1 else " ", 26, Ui.SOFT, true)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
			h.add_child(c)
		v.add_child(Ui.para(Cards.fx_text(st.effect, st.value), 32, Ui.GREEN.darkened(0.25) if done else Ui.SOFT))
	var n := city.progress.spare_treasures()
	if city.s.treasures.size() < Defs.treasure_ids.size():
		var b := Btn.make("", Ui.TEAL, 38, 30, 20)
		b.sym(Ui.G_SWAP, 42)
		b.word(Loc.t("album.swap", [mini(n, 3)]), 38)
		b.off(n < 3)
		b.pressed.connect(func() -> void:
			if city.progress.swap_spares() != "":
				rebuild())
		foot.add_child(b)
