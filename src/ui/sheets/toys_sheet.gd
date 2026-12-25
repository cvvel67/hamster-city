extends Sheet
## The wind-up toys on a shelf. The chosen one introduces itself below: what it does, how much spring it has
## left and what a stronger one would cost.

const RUNS := Color("e3efcb")
const CHOSEN := Color("fbe7b4")
var chosen := ""


func prepare() -> void:
	title = Loc.t("sheet.toys")
	chosen = arg if arg is String and Defs.toy_of.has(arg) else _first()
	pic = "tin_" + chosen
	share = 0.76


## What deserves attention: a toy that can be had, then the next one to come.
func _first() -> String:
	for want: String in ["", "cost", "shop", "level"]:
		for d: Dictionary in Defs.toys:
			if city.toys.why_not(d.id) == want:
				return d.id
	return Defs.toys[0].id


func build() -> void:
	if city.toys.owned() == 0:
		body.add_child(Ui.para(Loc.t("toys.intro"), 33))
	var g := Ui.grid(3, 14)
	body.add_child(g)
	for d: Dictionary in Defs.toys:
		g.add_child(_tile(d.id))
	_detail()


func _tile(id: String) -> Control:
	var t := city.toys
	var k := t.level(id)
	var b := Btn.make("", CHOSEN if id == chosen else (RUNS if t.on(id) else Ui.WHITE), 30, 10, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 236
	var v := Ui.col(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.box.add_child(v)
	var i := Ui.icon("tin_" + id, 132)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if k == 0:
		i.modulate = Color(0.45, 0.36, 0.28, 0.45) if t.why_not(id) == "level" else Color(1, 1, 1, 0.62)
	v.add_child(i)
	var l := Ui.label(Loc.t("toy." + id).get_slice(" the ", 0), 30, Ui.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if t.why_not(id) == "level":
		var h := Ui.row(6, [Ui.glyph(Ui.G_LOCK, 26, Ui.SOFT), Ui.label(Loc.t("ui.bloom_n", [int(Defs.toy_of[id].level)]), 28, Ui.SOFT, true)])
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
	else:
		var s: Control = preload("res://src/ui/sheets/works_sheet.gd").steps(k, Toys.MOST, 22)
		s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(s)
	if k > 0 and not t.on(id):
		var m := Ui.outline(Ui.glyph(Ui.G_MOON, 40, Ui.PLUM), Ui.WHITE, 12)
		m.position = Vector2(18, 10)
		b.add_child(m)
	elif t.why_not(id) == "":
		var u := Ui.outline(Ui.glyph(Ui.G_UPGRADE, 38, Ui.GREEN), Ui.WHITE, 12)
		u.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		u.offset_left = -58
		u.offset_right = -14
		u.offset_top = 8
		b.add_child(u)
	b.pressed.connect(func() -> void:
		chosen = id
		var y := scroll.scroll_vertical
		rebuild()
		scroll.set_deferred("scroll_vertical", y))
	spots["toy:" + id] = b
	return b


func _detail() -> void:
	var t := city.toys
	var d: Dictionary = Defs.toy_of[chosen]
	var k := t.level(chosen)
	var why := t.why_not(chosen)
	var c := Ui.card(26, Ui.WHITE, 38)
	body.add_child(c)
	var v := Ui.col(14)
	c.add_child(v)
	v.add_child(Ui.label(Loc.t("toy." + chosen), 44, Ui.INK, true))
	v.add_child(Ui.para(Loc.t("toy.%s.d" % chosen), 33))
	v.add_child(Ui.para(_chore(maxi(k, 1)), 35, Ui.INK))
	if t.most(chosen) == 0 and k > 0:
		v.add_child(Ui.para(Loc.t("toys.always" if t.on(chosen) else "toys.resting"), 32, Ui.GREEN.darkened(0.25) if t.on(chosen) else Ui.PLUM))
	elif k > 0:
		var bar := Bar.make(t.turns(chosen) / t.most(chosen), Ui.GOLD, 46)
		v.add_child(bar)
		var n := Ui.para("", 32)
		v.add_child(n)
		live(func() -> void:
			bar.value = t.turns(chosen) / t.most(chosen)
			bar.caption = Loc.t("toys.left", [floori(t.turns(chosen) + 0.001), t.most(chosen)])
			var said := _strength(t.most(chosen))
			if not t.on(chosen):
				said = Loc.t("toys.resting")
			elif t.wait(chosen) > 0.0:
				said = Loc.t("toys.wait", [Loc.time(t.wait(chosen))])
			n.text = said)
	else:
		v.add_child(Ui.para(_strength(t.most(chosen, 1)) if t.most(chosen, 1) > 0 else Loc.t("toys.always"), 32))
	if k > 0:
		if Loc.has("toy.%s.n" % chosen) and int(t.at(chosen).done) > 0:
			v.add_child(Ui.para(Loc.t("toy.%s.n" % chosen, [Loc.num(t.at(chosen).done)]), 32))
		_errands(v)
	match why:
		"max":
			v.add_child(Ui.para(Loc.t("toys.max"), 32, Ui.GREEN.darkened(0.25)))
		"level":
			foot.add_child(_locked(Loc.t("works.level", [int(d.level)])))
		"shop":
			body.add_child(_no_shop())
		_:
			if k > 0:
				var a := t.most(chosen)
				var b := t.most(chosen, k + 1)
				if a == 0:
					a = roundi(Toys.WATER[k - 1] * 100.0)
					b = roundi(Toys.WATER[k] * 100.0)
				v.add_child(Ui.para(Loc.t("toys.grow", [b if t.most(chosen) > 0 else "%d%%" % b, a if t.most(chosen) > 0 else "%d%%" % a]), 33, Ui.INK))
			v.add_child(price(t.price(chosen), 34))
			var go := Btn.make(Loc.t("toys.up" if k > 0 else "toys.buy"), Ui.ORANGE, 40, 40, 18)
			go.off(why != "")
			live(func() -> void: go.off(t.why_not(chosen) != ""))
			go.pressed.connect(_buy)
			spots["buy"] = go
			foot.add_child(go)


func _strength(n: int) -> String:
	return Loc.t("toys.trips" if Defs.toy_of[chosen].does == "boat" else "toys.power", [n])


func _chore(k: int) -> String:
	match String(Defs.toy_of[chosen].does):
		"ribbons":
			return Loc.t("toy.%s.j" % chosen, [roundi(Toys.CLAP * k * 100.0)])
		"water":
			return Loc.t("toy.%s.j" % chosen, [roundi(Toys.WATER[k - 1] * 100.0)])
	return Loc.t("toy.%s.j" % chosen)


func _errands(v: VBoxContainer) -> void:
	var on := city.toys.on(chosen)
	var h := Ui.row(14)
	v.add_child(h)
	for e: Array in [["show", Ui.G_EYE, "toys.show"], ["rest", Ui.G_MOON if on else Ui.G_PLAY, "toys.rest" if on else "toys.wake"]]:
		var b := Btn.make("", Ui.CREAM, 34, 24, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.sym(e[1], 38)
		b.word(Loc.t(e[2]), 34)
		b.pressed.connect(func() -> void:
			if e[0] == "rest":
				city.toys.let_run(chosen, not on)
			else:
				_look())
		spots[e[0]] = b
		h.add_child(b)


## The camera walks along with the toy until the player has something else in mind.
func _look() -> void:
	var id := chosen
	var layer := ui.view.toys
	ui.close()
	ui.view.rig.fly_to(layer.where(id), 16.0)
	ui.view.rig.follow = func() -> Variant: return layer.where(id) + Vector3(0, 0.4, 0) if layer.tins.has(id) else null


func _locked(text: String) -> Control:
	var h := Ui.row(10, [Ui.glyph(Ui.G_LOCK, 36, Ui.SOFT), Ui.label(text, 36, Ui.SOFT, true)])
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h


func _no_shop() -> Control:
	var c := Ui.card(22, CHOSEN, 34)
	var h := Ui.row(18, [Ui.icon(Ui.building_icon("toy_shop"), 120), Ui.wide(Ui.para(Loc.t("toys.shop"), 33, Ui.INK))])
	c.add_child(h)
	if city.can_build("toy_shop") in ["", "cost"]:
		var b := Btn.round(Ui.G_NEXT, Ui.ORANGE, 96)
		b.pressed.connect(func() -> void: ui.place(ui.placer.build.bind("toy_shop")))
		spots["shop"] = b
		h.add_child(b)
	return c


func _buy() -> void:
	var id := chosen
	var first := city.toys.level(id) == 0
	if city.toys.wind_up(id) and first:
		# the newcomer is worth a look
		ui.close()
		ui.view.rig.fly_to(ui.view.toys.where(id) + Vector3(0, 0.4, 0), 15.0)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["toy", "toy_rest", "toy_done", "built", "level"]:
		var y := scroll.scroll_vertical
		rebuild()
		scroll.set_deferred("scroll_vertical", y)
