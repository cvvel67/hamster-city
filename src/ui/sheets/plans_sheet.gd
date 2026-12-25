extends Sheet
## The board: purchases the town saves up for and makes by itself, and everything that is being set aside.

const WHY := {"order": "mail", "boat": "v_boat", "wish": "heart", "guest": "gear_flower", "feast": "b_square_1", "goal": "star", "plan": "hammer", "gate": "gear_brush"}


func prepare() -> void:
	title = Loc.t("sheet.plans")
	pic = "hammer"
	share = 0.66


func build() -> void:
	var sh := city.shelf
	if city.s.plans.is_empty():
		body.add_child(Ui.para(Loc.t("plans.d"), 35, Ui.INK))
	for i in city.s.plans.size():
		body.add_child(_plan(i))
	for i in range(city.s.plans.size(), sh.room()):
		body.add_child(_free())
	var next := 3 if city.hall_level() < 3 else (5 if city.hall_level() < 5 else 0)
	if next > 0:
		body.add_child(Ui.row(12, [Ui.glyph(Ui.G_LOCK, 32, Ui.SOFT), Ui.para(Loc.t("plans.more", [next]), 31)]))
	_shelf()


func _plan(i: int) -> Control:
	var p: Dictionary = city.s.plans[i]
	var c := Ui.card(20, Color("fff7cf") if p.kind == "up" else (Color("e3f0f7") if p.kind == "build" else Color("e8f3d8")), 34)
	var h := Ui.row(20)
	c.add_child(h)
	var n := Note.pinned(p, 150)
	n.pressed.connect(func() -> void: show_plan(ui, p))
	spots["plan:%d" % i] = n
	h.add_child(n)
	var v := Ui.col(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Ui.label(Note.words(p), 37, Ui.INK, true))
	var cost := city.shelf.cost(p)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 16)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(f)
	for k: String in cost:
		if float(cost[k]) <= 0.0:
			continue
		var a := Ui.amount(k, "", 31, 46)
		f.add_child(a)
		var l: Label = a.get_child(1)
		live(func() -> void:
			var have := city.amount(k)
			var ok := have + 0.001 >= float(cost[k])
			l.text = Loc.num(cost[k]) if ok else "%s/%s" % [Loc.num(floorf(have)), Loc.num(cost[k])]
			l.add_theme_color_override("font_color", Ui.GREEN.darkened(0.25) if ok else Ui.INK))
	var t := Ui.para("", 31)
	v.add_child(t)
	live(func() -> void:
		n.share = city.shelf.share(p)
		t.text = outlook(p))
	var x := Btn.round(Ui.G_CLOSE, Ui.CREAM, 84)
	x.pressed.connect(func() -> void: city.shelf.take_down(city.s.plans.find(p)))
	spots["down:%d" % i] = x
	h.add_child(x)
	return c


## When it is going to happen, or what stands in the way.
static func outlook(p: Dictionary) -> String:
	var city := Game.city
	match city.shelf.state(p):
		"":
			return Loc.t("plans.ready" if p.kind == "region" else "plans.now")
		"cost":
			var t := city.shelf.wait(p)
			if t < INF:
				return Loc.t("plans.soon", [Loc.time(maxf(t, 1.0))])
			var k := city.shelf.cost(p)
			for id: String in k:
				if city.amount(id) < float(k[id]) and (not Defs.good_index.has(id) or city.eco.net(Defs.gi(id)) <= 0.0001):
					return Loc.t("plans.stuck", [Loc.t("g." + id)])
		"store":
			return Loc.t("plans.store")
		"hall":
			return Loc.t("bld.need_hall", [city.hall_level() + 1])
		"busy", "queue":
			return Loc.t("plans.queue")
		"letter":
			return Loc.t("works.letter", [city.guests.pieces().size()])
		"level", "limit":
			return Loc.t("plans.level")
	return Loc.t("plans.wait")


static func show_plan(u: GameUi, p: Dictionary) -> void:
	match String(p.kind):
		"up":
			if u.city.by_id.has(int(p.what)):
				u.show_building(u.city.by_id[int(p.what)])
		"region":
			u.open("map", p.what)
		_:
			if p.pos.x >= 0:
				u._home_view = []
				var n := int(Defs.building[p.what].size)
				u.view.rig.fly_to(Vector3(p.pos.x + n * 0.5, u.view.world.map.height_of(p.pos), p.pos.y + n * 0.5), 22.0)
			if u.kind != "plans":
				u.open("plans")


func _free() -> Control:
	var goal := city.progress.goal_plan()
	var c := Ui.card(20, Ui.PAPER_LOW, 34)
	if goal.is_empty() or city.shelf.find(goal.kind, goal.what) >= 0 or goal.kind == "build" or spots.has("goal"):
		c.add_child(Ui.row(18, [Ui.glyph(Ui.G_PIN, 54, Ui.GREY), Ui.para(Loc.t("plans.free"), 33)]))
		return c
	# the present goal is a good idea for an empty place
	var b := Btn.make("", Ui.GOLD, 33, 22, 14)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.sym(Ui.G_PIN, 36)
	b.word(Loc.t("plans.pin"), 33)
	b.pressed.connect(func() -> void: city.shelf.pin(goal.kind, goal.what))
	spots["goal"] = b
	c.add_child(Ui.row(18, [Ui.icon(Note.picture(goal), 100), Ui.wide(Ui.col(2, [Ui.label(Loc.t("plans.goal"), 29, Ui.SOFT, true), Ui.para(Note.words(goal), 35, Ui.INK)])), b]))
	return c


## Goods on the shelf and who is waiting for them.
func _shelf() -> void:
	var sh := city.shelf
	if sh.want.is_empty():
		return
	section(Loc.t("plans.shelf"))
	body.add_child(Ui.para(Loc.t("plans.shelf.d"), 31))
	var g := Ui.grid(2, 12)
	body.add_child(g)
	for id: String in sh.want:
		var c := Ui.card(14, Ui.WHITE, 26)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bar := Bar.make(0.0, Ui.GREEN, 28)
		var why := Ui.row(6)
		for r: String in sh.why.get(id, {}):
			why.add_child(Ui.icon(WHY[r], 38))
		why.alignment = BoxContainer.ALIGNMENT_END
		c.add_child(Ui.row(12, [Ui.icon(id, 76), Ui.wide(Ui.col(6, [Ui.row(6, [Ui.wide(Ui.label(Loc.t("g." + id), 30, Ui.INK, true)), why]), bar]))]))
		g.add_child(c)
		live(func() -> void:
			var n: float = sh.want.get(id, 0.0)
			var have := minf(floorf(city.amount(id)), n)
			bar.value = have / maxf(n, 0.001)
			bar.tint = Ui.GREEN if have >= n else Ui.GOLD
			bar.caption = "%s / %s" % [Loc.num(have), Loc.num(n)])


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["plan", "plan_go", "plan_ready", "upgraded", "built", "level", "region", "order", "removed"]:
		rebuild()
