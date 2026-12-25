extends Sheet
## Everything about one building: what it does, who works there, what holds it back, what comes next.

var b: Building


func prepare() -> void:
	b = city.by_id.get(arg)
	share = 0.62
	title = Loc.t("b." + b.type)
	pic = Ui.building_icon(b.type, b.level)


func _process(dt: float) -> void:
	super(dt)
	if b and not _shut:
		ui.view.buildings.highlight(b.id, 0.30 + 0.12 * sin(Time.get_ticks_msec() * 0.005))


func shut() -> void:
	if b:
		ui.view.buildings.highlight(b.id, 0.0)
	super()


func build() -> void:
	var d := b.def
	var lv := Ui.row(16)
	if b.def.cat == "work":
		var done := b.level if b.phase != Building.Phase.BUILDING else 0
		lv.add_child(Ui.label(Loc.t("works.stage", [maxi(done, 1), 3]), 38, Ui.INK, true))
		lv.add_child(preload("res://src/ui/sheets/works_sheet.gd").steps(done, 3, 30))
	else:
		lv.add_child(Ui.label(Loc.t("ui.level_n", [b.level]), 38, Ui.INK, true))
		lv.add_child(_pips(b.level, Defs.max_level(b.type)))
	body.add_child(lv)
	body.add_child(Ui.para(Loc.t("b.%s.d" % b.type), 34))
	if b.phase != Building.Phase.READY:
		_site()
	if b.phase != Building.Phase.BUILDING:
		if d.has("out"):
			_flow()
		if d.has("out") or d.has("sell") or d.has("idea"):
			_staff()
			_factors()
		_special()
		_spec()
	_actions()
	if b.phase == Building.Phase.READY:
		_upgrade()


func _pips(n: int, most: int) -> Control:
	var r := Ui.row(5)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in most:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(22, 22)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", Ui.flat(Ui.ORANGE if i < n else Color("e8d5ae"), 11))
		r.add_child(p)
	return r


# --- building site ------------------------------------------------------------------------------------

func _site() -> void:
	var p := Ui.card(26)
	body.add_child(p)
	var v := Ui.col(14)
	p.add_child(v)
	if b.queued:
		v.add_child(Ui.para(Loc.t("bld.queued"), 36, Ui.INK))
		return
	var bar := Bar.make(1.0 - b.left / maxf(b.total, 0.01), Ui.GREEN, 48)
	v.add_child(bar)
	live(func() -> void:
		bar.value = 1.0 - b.left / maxf(b.total, 0.01)
		bar.caption = Loc.time(b.left))
	var k := city.rush_cost(b)
	var go := Btn.make(Loc.t("bld.rush"), Ui.TEAL, 38, 30, 16)
	var tag := Ui.amount("acorns", str(k), 38, 54, Ui.WHITE)
	go.box.add_child(tag)
	live(func() -> void:
		var c := city.rush_cost(b)
		tag.visible = c > 0
		(tag.get_child(1) as Label).text = str(c)
		go.off(city.s.acorns < c))
	go.pressed.connect(func() -> void:
		if city.rush(b):
			Audio.play("hammer"))
	v.add_child(go)


# --- production -----------------------------------------------------------------------------------------

func _flow() -> void:
	var p := Ui.card(26)
	body.add_child(p)
	var v := Ui.col(14)
	p.add_child(v)
	var h := Ui.row(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	var ins: Dictionary = b.def.get("in", {})
	for g: String in ins:
		h.add_child(Ui.amount(g, str(int(ins[g])), 44, 86))
	if ins.size() > 0:
		h.add_child(Ui.glyph("→", 48, Ui.SOFT))
	var o: String = b.def.out.keys()[0]
	h.add_child(Ui.icon(o, 104))
	var r := Ui.label("", 50, Ui.INK, true)
	h.add_child(r)
	var bar := Bar.make(b.use, Ui.GREEN, 34)
	v.add_child(bar)
	var w := Ui.para("", 33, Ui.RED)
	w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(w)
	live(func() -> void:
		r.text = Loc.t("ui.rate", [Loc.rate(b.rate * b.use)])
		bar.value = b.use
		bar.tint = Ui.GREEN if b.use > 0.7 else (Ui.GOLD if b.use > 0.35 else Ui.RED)
		bar.caption = Loc.pct(b.use)
		w.visible = b.block != ""
		if b.block != "":
			var a := []
			if b.block == "input":
				var g := ui.overlay.missing(b)
				if city.shelf.short(Defs.gi(g)):
					w.text = Loc.t("block.shelf", [Loc.t("g." + g)])
					return
				a = [Loc.t("g." + g)]
			elif b.block == "full":
				a = [Loc.t("g." + o)]
			w.text = Loc.t("block." + b.block, a))


func _staff() -> void:
	var h := Ui.row(14)
	h.add_child(Ui.label(Loc.t("bld.staff"), 34, Ui.SOFT, true))
	body.add_child(h)
	for i in b.slots():
		var r: Resident = city.pop.by_id(b.workers[i]) if i < b.workers.size() else null
		var s := Btn.round(Ui.G_PERSON, Ui.CREAM, 122)
		if r:
			Ui.clear(s.box)
			s.box.add_child(Face.of(r, 104))
			if r.talent == b.def.get("talent", "-"):
				var st := Ui.glyph(Ui.G_STAR, 36, Ui.GOLD.darkened(0.06))
				Ui.outline(st, Ui.WHITE, 10)
				st.position = Vector2(82, -10)
				s.add_child(st)
		s.pressed.connect(func() -> void: ui.open("people", {job = b.id, swap = r.id if r else 0}))
		h.add_child(s)
	h.add_child(Ui.spring())
	var pr := Btn.make("", Ui.CREAM if b.prio == 0 else (Ui.GREEN if b.prio > 0 else Ui.GREY), 30, 20, 16)
	pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pr.sym([Ui.G_DOWN, Ui.G_SWAP, Ui.G_UP][b.prio + 1], 32)
	pr.word(Loc.t(["bld.last", "bld.normal", "bld.first"][b.prio + 1]), 30)
	pr.pressed.connect(func() -> void:
		city.set_prio(b, (b.prio + 2) % 3 - 1)
		ui.toast(Loc.t("bld.prio%d" % (b.prio + 1)), Ui.building_icon(b.type, b.level))
		rebuild())
	h.add_child(pr)


func _factors() -> void:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 12)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(f)
	var good := Color("e3efcb")
	if city.cut_off(b):
		f.add_child(Ui.chip(Ui.G_ROUTE, Loc.t("bld.cut"), Color("f8d3c5")))
		body.add_child(Ui.para(Loc.t("bld.cut.d"), 32))
	elif not b.def.has("idea") and not b.def.has("sell"):
		f.add_child(Ui.chip(Ui.G_ROUTE, Loc.pct(b.logistics), good if b.logistics > 0.93 else (Color("fbe7b4") if b.logistics > 0.8 else Color("f8d3c5"))))
		if b.neighbours > 0.0:
			f.add_child(Ui.chip(Ui.G_NEAR, "+" + Loc.pct(b.neighbours), good))
	if city.districts.help(b) > 0.0:
		f.add_child(_quarter())
	f.add_child(Ui.chip(Ui.G_MOOD, "+" + Loc.pct(0.5 * city.mood), good))
	var warm := 0.0
	for id in b.workers:
		warm += city.bonds.at_work(city.pop.by_id(id), b)
	if warm > 0.0:
		f.add_child(Ui.chip("heart", "+" + Loc.pct(warm / b.workers.size()), Color("f8d3c5")))
	if b.def.has("out"):
		var o: String = b.def.out.keys()[0]
		if city.season_bonus(o) > 0.0:
			f.add_child(Ui.chip("sun" if city.season == "summer" else ("blossom" if city.season == "spring" else "mapleleaf"), "+" + Loc.pct(city.season_bonus(o)), good))
	if city.s.boost_left > 0.0 and not b.def.has("idea"):
		f.add_child(Ui.chip(Ui.G_BOOST, "+" + Loc.pct(city.boost_mult() - 1.0), Color("fbe7b4")))


## Leads to the district this building belongs to and says what it gets from it.
func _quarter(full := false) -> Btn:
	var region := city.districts.region_of(b)
	var id := city.districts.theme(region)
	var x := Btn.make("", Color("e3efcb"), 30, 18, 8)
	x.pic("sign_" + id, 64 if full else 40)
	if full:
		x.word(Loc.t("gate." + id), 36)
	x.word("+" + Loc.pct(city.districts.help(b)), 36 if full else 30)
	x.pressed.connect(func() -> void: ui.open("district", region))
	spots["quarter"] = x
	return x


# --- per type ------------------------------------------------------------------------------------------------

func _big(text: String, target: String, icon: String, tone := Ui.TEAL) -> Btn:
	var x := Btn.make("", tone, 42, 30, 20)
	x.pic(icon, 72)
	x.word(text, 42)
	x.pressed.connect(func() -> void: ui.open(target))
	body.add_child(x)
	return x


func _line(g: String, text: String) -> Label:
	var l := Ui.para(text, 36, Ui.INK)
	body.add_child(Ui.row(14, [Ui.icon(g, 66) if g.length() > 1 else Ui.glyph(g, 46, Ui.SOFT), l]))
	return l


func _special() -> void:
	match b.type:
		"town_hall":
			_line(Ui.G_UPGRADE, Loc.t("bld.hall.cap", [b.level * 2]))
			_line(Ui.G_MOON, Loc.t("bld.hall.away", [Loc.pct(city.offline_efficiency())]))
			_line("hammer", Loc.t("bld.hall.crews", [city.crews()]))
		"market":
			var l := _line("seeds", "")
			live(func() -> void: l.text = Loc.t("bld.market", [Loc.rate(city.eco.market_rate), Loc.pct(city.eco.market_use)]))
			_big(Loc.t("sheet.storage"), "storage", "gear_c_crate")
		"tin_store":
			_line(Ui.G_STORE, Loc.t("bld.store", [Loc.num(float(b.def.store) * Defs.level_mult(b.level) * (1.0 + b.spec_value("store"))), Loc.num(city.eco.cap)]))
			_big(Loc.t("sheet.storage"), "storage", "gear_c_crate")
		"post":
			_big(Loc.t("sheet.orders"), "orders", "mail")
		"harbor":
			_big(Loc.t("sheet.harbor"), "harbor", "v_boat")
		"library":
			var l := _line("ideas", "")
			live(func() -> void: l.text = Loc.t("bld.library", [Loc.dec(city.eco.idea_rate, 2)]))
			_big(Loc.t("sheet.research"), "research", "ideas")
		"wheel":
			_wheel()
		"cable_tower":
			_line(Ui.G_ROUTE, Loc.t("bld.tower" if city.count("cable_tower") > 1 else "bld.tower1"))
		"carousel", "observatory", "railway", "balloon":
			WorksPanel.show(self, b)
		"toy_shop":
			if city.toys.open():
				spots["toys"] = _big(Loc.t("sheet.toys"), "toys", "tin_bear")
	if b.def.has("homes"):
		_home()
	if b.def.has("fun"):
		_line(Ui.G_MOOD, Loc.t("bld.fun", [Loc.dec(city.fun_of(b))]))
	if (b.def.has("homes") or b.def.has("fun")) and city.districts.help(b) > 0.0:
		body.add_child(_quarter(true))


## The speciality: a promise at first, a choice later, a proud sign in the end.
func _spec() -> void:
	if Defs.specs_for(b.type).is_empty():
		return
	if b.level < Defs.spec_level(b.type):
		_line(Ui.G_LOCK, Loc.t("spec.later", [Defs.spec_level(b.type)]))
		return
	if not city.can_spec(b):
		return
	var x := Btn.make("", Ui.GOLD if b.spec == "" else Ui.WHITE, 40, 26, 14)
	if b.spec == "":
		x.sym(Ui.G_STAR, 48)
		x.word(Loc.t("spec.open"), 40)
	else:
		var sp: Dictionary = Defs.spec_of[b.spec]
		x.custom_minimum_size.y = 138
		x.box.offset_left = 24
		x.box.offset_right = -24
		x.pic("spec_" + b.spec, 100)
		var v := Ui.col(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.label(Loc.t("spec." + b.spec), 38, Ui.INK, true))
		var t := Ui.para(Loc.t("spec.%s.d" % b.spec, [preload("res://src/ui/sheets/spec_sheet.gd").shown(sp.effect, b.spec_value(sp.effect))]).get_slice(". ", 0).trim_suffix(".") + ".", 30)
		v.add_child(t)
		x.box.add_child(v)
	x.pressed.connect(func() -> void: ui.open("spec", b.id))
	spots["spec"] = x
	body.add_child(x)


func _wheel() -> void:
	_line(Ui.G_BOOST, Loc.t("bld.wheel", [Loc.pct(float(b.def.boost[b.level - 1])), Loc.time(City.BOOST_TIME + city.bon("boost"))]))
	var go := Btn.make("", Ui.GOLD, 44, 30, 22)
	go.sound = ""
	var w := go.word("", 44)
	live(func() -> void:
		var on := city.s.boost_left > 0.0
		if on:
			w.text = Loc.clock(city.s.boost_left)
		elif city.s.boost_charge >= 1.0:
			w.text = Loc.t("bld.wheel.go", [int(city.s.boost_charge)])
		else:
			w.text = Loc.t("bld.wheel.wait", [Loc.time((1.0 - city.s.boost_charge) * City.CHARGE_TIME)])
		go.off(on or city.s.boost_charge < 1.0))
	go.pressed.connect(func() -> void:
		if city.start_boost():
			ui.close())
	body.add_child(go)


func _home() -> void:
	var list := city.s.residents.filter(func(r: Resident) -> bool: return r.home == b.id)
	var rent := float(b.def.rent) * (1.0 + 0.15 * (b.level - 1)) * list.size()
	var h := Ui.row(12)
	h.add_child(Ui.chip(Ui.G_BED, "%d/%d" % [list.filter(func(r: Resident) -> bool: return r.kid == 0.0 and not r.nest).size(), city.pop.beds_in(b)]))
	h.add_child(Ui.chip("seeds", Loc.t("ui.per_min", [Loc.dec(rent)])))
	body.add_child(h)
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 12)
	for r: Resident in list:
		var x := Btn.round(Ui.G_PERSON, Ui.CREAM, 122)
		Ui.clear(x.box)
		x.box.add_child(Face.of(r, 104))
		x.pressed.connect(func() -> void: ui.show_resident(r))
		f.add_child(x)
	body.add_child(f)


# --- actions and upgrade ----------------------------------------------------------------------------------------

func _actions() -> void:
	var h := Ui.row(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	(body if ui.wide else foot).add_child(h)     # a wide window is low, its fixed part stays short
	var add := func(g: String, text: String, then: Callable, tone := Ui.CREAM) -> void:
		var x := Btn.make("", tone, 32, 22, 14)
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if g.length() > 1:
			x.pic(g, 46)
		else:
			x.sym(g, 36)
		x.word(text, 31)
		x.pressed.connect(then)
		h.add_child(x)
	if Defs.spot(b.type).is_empty():
		add.call(Ui.G_MOVE, Loc.t("bld.move"), func() -> void: ui.place(ui.placer.move.bind(b)))
	if b.phase == Building.Phase.READY and not (b.def.cat in ["raw", "work"]):
		add.call("gear_brush", Loc.t("bld.paint"), func() -> void: ui.open("paint", b.id))
	if b.slots() > 0:
		add.call(Ui.G_PLAY if b.paused else Ui.G_PAUSE, Loc.t("bld.resume" if b.paused else "bld.pause"), func() -> void:
			city.set_paused(b, not b.paused)
			rebuild(), Ui.GOLD if b.paused else Ui.CREAM)
	if not b.def.get("fixed", false):
		add.call(Ui.G_TRASH, Loc.t("bld.remove"), func() -> void:
			var back := []
			var c := city.refund_of(b)
			for k: String in c:
				if float(c[k]) > 0.0:
					back.append("%s %s" % [Loc.num(c[k]), Loc.t("g." + k).to_lower()])
			var id := b.id
			var town := city                # the answer comes when this sheet is long gone
			ui.ask(Loc.t("bld.remove.ask", [Loc.t("b." + b.type)]), Loc.t("bld.remove.back", [", ".join(back)]), Loc.t("bld.remove"), func() -> void:
				if town.by_id.has(id):
					town.remove(town.by_id[id]), Ui.building_icon(b.type, b.level)))


func _gain() -> String:
	var d := b.def
	var n := b.level + 1
	var out := []
	if d.cat == "work":
		return Loc.t("works.%s.%d" % [b.type, n])
	if b.type == "town_hall":
		out.append(Loc.t("gain.hall", [n * 2]))
		out.append(Loc.t("gain.away"))
		if n == 3:
			out.append(Loc.t("gain.crew"))
	if d.has("out") or d.has("sell") or d.has("idea"):
		out.append(Loc.t("gain.rate", [roundi((Defs.level_mult(n) / Defs.level_mult(b.level) - 1.0) * 100.0)]))
		if Defs.slots(b.type, n) > Defs.slots(b.type, b.level):
			out.append(Loc.t("gain.slot"))
	if d.has("homes"):
		var more := Defs.beds(b.type, n) - Defs.beds(b.type, b.level)
		out.append(Loc.t("gain.bed", [more]) if more > 0 else Loc.t("gain.comfort"))
	if d.has("store"):
		out.append(Loc.t("gain.store", [Loc.num(float(d.store) * 0.25)]))
	if d.has("fun"):
		out.append(Loc.t("gain.fun"))
	if d.has("orders"):
		out.append(Loc.t("gain.orders") if int(d.orders[n - 1]) > int(d.orders[b.level - 1]) else Loc.t("gain.nicer"))
	if d.has("boost"):
		out.append(Loc.t("gain.boost", [Loc.pct(d.boost[n - 1])]))
	if b.type == "harbor":
		out.append(Loc.t("gain.harbor"))
	return " · ".join(out)


func _upgrade() -> void:
	if b.level >= Defs.max_level(b.type):
		if Defs.max_level(b.type) > 1:
			var t := Ui.row(10, [Ui.glyph(Ui.G_STAR, 38, Ui.GOLD), Ui.label(Loc.t("bld.max"), 36, Ui.SOFT, true)])
			t.alignment = BoxContainer.ALIGNMENT_CENTER
			(body if ui.wide else foot).add_child(t)
			if b.def.cat == "work":
				(t.get_child(1) as Label).text = Loc.t("works.done")
		return
	var cost := city.cost_of(b.type, b.level + 1)
	var info := Ui.row(14)
	info.add_child(Ui.para(_gain(), 33, Ui.GREEN.darkened(0.22)))
	info.add_child(Ui.row(6, [Ui.glyph(Ui.G_TIME, 30, Ui.SOFT), Ui.label(Loc.time(city.time_of(b.type, b.level + 1)), 32, Ui.SOFT, true)]))
	foot.add_child(info)
	if city.can_upgrade(b) == "hall":
		var x := Btn.make("", Ui.CREAM, 38, 26, 18)
		x.pic(Ui.building_icon("town_hall", city.hall_level()), 70)
		x.word(Loc.t("bld.need_hall", [city.hall_level() + 1]), 36)
		x.pressed.connect(func() -> void: ui.show_building(city.first("town_hall")))
		foot.add_child(x)
		return
	var p := price(cost, 38)
	p.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(p)
	if _waits():
		return
	if _short():
		_pin()
		return
	var go := Btn.make("", Ui.ORANGE, 46, 40, 24)
	go.sym(Ui.G_UPGRADE, 44)
	go.word(Loc.t("works.build" if b.def.cat == "work" else "bld.upgrade", [b.level + 1]), 46)
	go.sound = ""
	go.pressed.connect(func() -> void:
		if not city.upgrade(b):
			Audio.play("error", -4.0)
			var w := city.can_upgrade(b)
			if w == "queue":
				ui.toast(Loc.t("why.queue"), "hammer"))
	spots["upgrade"] = go
	live(func() -> void:
		go.off(not city.has(cost))
		if _short():
			rebuild.call_deferred())
	foot.add_child(go)


## The next stage of a great work may have to wait for the town to grow or for a letter.
func _waits() -> bool:
	match city.can_upgrade(b):
		"level":
			var t := Ui.row(10, [Ui.glyph(Ui.G_LOCK, 36, Ui.SOFT), Ui.label(Loc.t("works.level", [Defs.stage_level(b.type, b.level + 1)]), 36, Ui.SOFT, true)])
			t.alignment = BoxContainer.ALIGNMENT_CENTER
			foot.add_child(t)
			return true
		"letter":
			foot.add_child(Ui.para(Loc.t("works.letter", [city.guests.pieces().size()]), 33, Ui.INK))
			var x := Btn.make("", Ui.GOLD, 40, 30, 20)
			x.pic("mail", 64)
			x.word(Loc.t("works.letter.go"), 40)
			x.pressed.connect(func() -> void: ui.open("guests"))
			foot.add_child(x)
			return true
	return false


## Something is missing or all crews are busy, so a note on the board can take care of it.
func _short() -> bool:
	return city.shelf.open() and city.can_upgrade(b) in ["cost", "queue"]


func _pin() -> void:
	var i := city.shelf.find("up", b.id)
	var t := Ui.para("", 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if i >= 0:
		foot.add_child(t)
	live(func() -> void:
		if i >= 0:
			t.text = preload("res://src/ui/sheets/plans_sheet.gd").outlook({kind = "up", what = b.id})
		if not _short() and city.shelf.find("up", b.id) < 0:
			rebuild.call_deferred())
	var x := Btn.make("", Ui.CREAM if i >= 0 else Ui.GOLD, 42, 34, 24)
	x.sym(Ui.G_PIN, 44)
	x.word(Loc.t("plans.off" if i >= 0 else "plans.up_later"), 40)
	x.sound = ""
	x.pressed.connect(func() -> void:
		if i >= 0:
			Audio.tap()
			city.shelf.take_down(city.shelf.find("up", b.id))
		elif not city.shelf.pin("up", b.id):
			Audio.play("error", -4.0)
			ui.toast(Loc.t("toast.plan_full"), "hammer", null, ui.open.bind("plans")))
	spots["pin"] = x
	foot.add_child(x)


func on_event(kind: String, d: Dictionary) -> void:
	if kind == "removed" and d.get("id") == b.id:
		ui.close()
	elif kind in ["upgrading", "upgraded", "built"] and d.get("id") == b.id or kind in ["jobs", "resident", "moved", "spec", "plan", "ride_ready", "star", "patron", "cargo", "balloon"]:
		rebuild()
