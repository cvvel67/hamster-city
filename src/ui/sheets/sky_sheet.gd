extends Sheet
## The map of the sky, sewn on a piece of navy cloth. Every night the telescope finds one more
## constellation: pull the thread from star to star, then choose who watches over the town.

const CHOSEN := Color("fbe7b4")
var map: StarMap.Cloth
var _sewn := ""                       # the one that has just been finished
var _got := {}


func prepare() -> void:
	title = Loc.t("sheet.sky")
	pic = Ui.building_icon("observatory", 3)
	share = 0.80


func build() -> void:
	var w := city.works
	var id := w.tonight()
	if _sewn != "":
		_cloth(_sewn, true)
		_present()
	elif id != "":
		_line_(Loc.t("sky.tonight"))
		_cloth(id, false)
		var b := Btn.make(Loc.t("sky.sew"), Ui.CREAM, 34, 30, 14)
		b.pressed.connect(func() -> void: map.finish())
		spots["finish"] = b
		foot.add_child(b)
	else:
		_line_(Loc.t("sky.all" if w.found().size() == Defs.stars.size() else ("sky.tomorrow" if w.next_star() != "" else "sky.more")))
		if w.patron() != "":
			_cloth(w.patron(), true)
	_known()


func _line_(text: String) -> void:
	var t := Ui.para(text, 35, Ui.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)


func _cloth(id: String, done: bool) -> void:
	map = StarMap.Cloth.new()
	map.star = Defs.star_of[id]
	map.custom_minimum_size = Vector2(0, 580 if ui.wide else 640)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(map)
	if done:
		map.complete(_sewn == id and _got.has("fresh"))
		_got.erase("fresh")
	else:
		map.sewn.connect(func() -> void:
			var got := city.works.draw(id)
			if got.is_empty():
				return
			_sewn = id
			_got = got.duplicate()
			_got.fresh = true
			Audio.play("level", -5.0)
			Audio.buzz(40)
			var at := map.global_position + map.size * 0.5
			ui.fly("ideas", 8, at)
			if int(got.acorns) > 0:
				ui.fly("acorns", int(got.acorns), at, 0.2)
			rebuild())
	spots["cloth"] = map


## Name, legend and gift of the constellation that has just been sewn.
func _present() -> void:
	var c := Ui.card(24, CHOSEN, 36)
	body.add_child(c)
	var v := Ui.col(6)
	c.add_child(v)
	var n := Ui.label(Loc.t("star." + _sewn), 46, Ui.INK, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var d := Ui.para(Loc.t("star.%s.d" % _sewn), 34, Ui.INK)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	var h := Ui.row(18, [Ui.amount("ideas", "+" + Loc.num(_got.get("ideas", 0.0)), 36)])
	if int(_got.get("acorns", 0)) > 0:
		h.add_child(Ui.amount("acorns", "+" + str(int(_got.acorns)), 36))
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)


## Everything found so far, the patron with a golden rim.
func _known() -> void:
	var w := city.works
	if w.found().is_empty():
		return
	section(Loc.t("sky.patron"), Ui.G_STAR)
	body.add_child(Ui.para(Loc.t("sky.pick" if w.can_choose() else "sky.locked"), 32))
	var g := Ui.grid(2, 14)
	body.add_child(g)
	for e: Dictionary in Defs.stars:
		if w.found().has(e.id):
			g.add_child(_star(e))


func _star(e: Dictionary) -> Control:
	var w := city.works
	var on: bool = w.patron() == e.id
	var x := Btn.make("", CHOSEN if on else Ui.WHITE, 30, 12, 12)
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.custom_minimum_size.y = 176
	x.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	x.box.offset_left = 14
	x.box.offset_right = -14
	var m := StarMap.Badge.new()
	m.star = e
	m.custom_minimum_size = Vector2(142, 142)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x.box.add_child(m)
	var v := Ui.col(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Ui.label(Loc.t("star." + e.id), 34, Ui.INK, true))
	var t := Ui.para(Cards.fx_text(e.effect, w.strength(e.id)), 27)
	t.add_theme_constant_override("line_spacing", -7)
	v.add_child(t)
	x.box.add_child(v)
	if not on and not w.can_choose():
		x.off(true)
	x.sound = "tab"
	x.pressed.connect(func() -> void:
		if on:
			_sewn = e.id if _sewn != "" else ""
			return
		if w.choose(e.id):
			Audio.play("goal", -4.0)
			ui.toast(Loc.t("toast.patron", [Loc.t("star." + e.id)]), Ui.G_STAR)
			_sewn = ""
			rebuild())
	spots["star:" + e.id] = x
	return x


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "day":
		_sewn = ""
