extends Sheet
## A monument: who stands there, how, in which metal and what the plaque says. Everything shows at once on the
## plinth in the town; only a nobler metal costs acorns.

const TONE := [Color("c98a55"), Color("c9ced6"), Color("f0bd45")]
const CHOSEN := Color("fbe7b4")
const FACES := 60                      # so many models in the row, everybody else through their own card

var d: Dictionary


func prepare() -> void:
	d = city.decor_by_id(int(arg))
	title = Loc.t("d.statue")
	pic = "decor_statue"
	share = 0.66
	var at: Vector3 = ui.view.decor.items[int(arg)][1].origin
	ui.view.rig.fly_to(at + Vector3(0, 0.9, 0), 13.0)


func build() -> void:
	var st := city.statues
	var who := city.pop.by_id(int(d.get("who", 0)))
	# the plaque
	var p := Ui.card(24, Color("f7dd9a"), 36)
	body.add_child(p)
	var h := Ui.row(18)
	p.add_child(h)
	if who:
		h.add_child(Face.of(who, 132))
	var l := st.line(d)
	var args: Array = l[1].map(func(a: String) -> String: return Loc.t(a).to_lower() if a.begins_with("talent.") else a)
	var v := Ui.col(4, [Ui.label(d.name, 44, Ui.INK, true), Ui.para(Loc.t(l[0], args), 34, Ui.INK)])
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	if st.lines(d).size() > 1:
		var n := Btn.round(Ui.G_SWAP, Ui.CREAM, 92)
		n.pressed.connect(func() -> void:
			st.next_line(int(arg))
			_again())
		spots["words"] = n
		h.add_child(n)
	# the model
	section(Loc.t("statue.who"), Ui.G_PERSON)
	var row := ScrollContainer.new()
	row.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	row.custom_minimum_size.y = 190
	body.add_child(row)
	var faces := Ui.row(10)
	row.add_child(faces)
	var list := st.models().slice(0, FACES)
	if who:
		list.erase(who)
		list.push_front(who)
	for r: Resident in list:
		var b := Btn.make("", CHOSEN if r == who else Ui.WHITE, 26, 12, 10)
		var c := Ui.col(2, [Face.of(r, 104)])
		var name := Ui.label(r.name, 26, Ui.INK, true)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(name)
		b.box.add_child(c)
		b.pressed.connect(func() -> void:
			st.cast(int(arg), r.id)
			_again())
		spots["who:%d" % r.id] = b
		faces.add_child(b)
	# the pose
	section(Loc.t("statue.pose"))
	var g := Ui.grid(3, 12)
	body.add_child(g)
	for k: String in Statues.POSES:
		var b := Btn.make(Loc.t("statue.pose." + k), CHOSEN if d.pose == k else Ui.WHITE, 33, 12, 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			st.pose(int(arg), k)
			_again())
		spots["pose:" + k] = b
		g.add_child(b)
	# the metal
	section(Loc.t("statue.metal"))
	var m := Ui.grid(3, 12)
	body.add_child(m)
	for i in 3:
		var here: bool = i == int(d.metal)
		var b := Btn.make("", CHOSEN if here else Ui.WHITE, 30, 12, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var disc := Panel.new()
		disc.custom_minimum_size = Vector2(74, 74)
		disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		disc.add_theme_stylebox_override("panel", Ui.flat(TONE[i], 37, TONE[i].darkened(0.22), 5))
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := Ui.col(4, [disc])
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		for t: Array in [[Loc.t("statue." + Statues.METALS[i]), 33, Ui.INK], [Loc.t("statue.fx", [roundi(Statues.PRIDE[i] * 100.0)]), 27, Ui.GREEN.darkened(0.2)]]:
			var x := Ui.label(t[0], t[1], t[2], true)
			x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(x)
		if here:
			var ok := Ui.glyph(Ui.G_CHECK, 40, Ui.GREEN)
			ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			c.add_child(ok)
		elif i > int(d.metal):
			var cost := Ui.amount("acorns", str(st.price(d, i)), 34, 48)
			cost.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			c.add_child(cost)
			live(func() -> void: b.off(city.s.acorns < st.price(d, i)))
			b.pressed.connect(func() -> void:
				if st.gild(int(arg), i):
					_again())
		else:
			b.modulate = Color(1, 1, 1, 0.5)
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.box.add_child(c)
		spots["metal:%d" % i] = b
		m.add_child(b)
	body.add_child(Ui.para(Loc.t("statue.d"), 31))
	preload("res://src/ui/sheets/decor_sheet.gd").tools(self)


func _again() -> void:
	var y := scroll.scroll_vertical
	rebuild()
	scroll.set_deferred("scroll_vertical", y)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "decor_removed" and city.decor_by_id(int(arg)).is_empty():
		ui.close()
