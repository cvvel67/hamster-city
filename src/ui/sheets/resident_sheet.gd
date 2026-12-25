extends Sheet
## One hamster: character, talent, home, job, friends, wish. The camera keeps an eye on them.
## Little ones show their carers and how long they stay little.

var r: Resident
var jobs := false
var _yaw := []                        # camera before and after it walked around an obstacle


func prepare() -> void:
	r = city.pop.by_id(arg)
	title = GameUi.Ui_name(r)
	share = 0.60
	_follow()


func _follow() -> void:
	var a: Agent = ui.view.crowd.by_rid.get(r.id)
	if a == null:
		return
	var crowd := ui.view.crowd
	var id := r.id
	var rig := ui.view.rig
	if not a.hidden:
		# walk around whatever stands between the player and the hamster
		_yaw = [rig.t_yaw]
		rig.t_yaw = rig.yaw + ui.view.sight.turn(a.pos, rig.yaw, 0.55)
		_yaw.append(rig.t_yaw)
	rig.fly_to(a.pos, 15.0)
	rig.follow = func() -> Variant:
		var x: Agent = crowd.by_rid.get(id)
		return x.pos if x else null


func shut() -> void:
	if not _shut and _yaw.size() == 2 and is_equal_approx(ui.view.rig.t_yaw, _yaw[1]):
		ui.view.rig.t_yaw = _yaw[0]
	super()


func build() -> void:
	if jobs:
		_jobs()
		return
	var h := Ui.row(26)
	body.add_child(h)
	h.add_child(Face.of(r, 236))
	var v := Ui.col(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var plan := Ui.para("", 34, Ui.SOFT)
	var top := Ui.row(12, [plan])
	v.add_child(top)
	if r.hero == "":
		var n := Btn.make(Loc.t("people.name"), Ui.CREAM, 30, 22, 8)
		n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		n.pressed.connect(func() -> void: ui.card(func(c: VBoxContainer) -> void: Cards.rename(ui, c, r), 860.0))
		top.add_child(n)
	live(func() -> void:
		var a: Agent = ui.view.crowd.by_rid.get(r.id)
		plan.text = Loc.t("plan." + (a.plan if a and a.plan != "" else "walk")))
	var bar := Bar.make(0.0, Ui.GOLD, 40)
	v.add_child(bar)
	live(func() -> void:
		if r.kid > 0.0:
			var left := Bonds.GROW - (city.now - r.kid)
			bar.value = 1.0 - clampf(left / Bonds.GROW, 0.0, 1.0)
			bar.caption = Loc.t("kid.left", [Loc.time(left)]) if left > 0.0 else Loc.t("kid.ready")
			return
		bar.value = r.xp / Population.xp_need(r.level) if r.level < 10 else 1.0
		bar.caption = Loc.t("ui.level_n", [r.level]))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	v.add_child(f)
	if r.kid > 0.0:
		f.add_child(Ui.chip("sprout", Loc.t("kid.title"), Color("e3efcb")))
	elif r.talent != "":
		f.add_child(Ui.chip(Ui.G_STAR, Loc.t("talent." + r.talent), Color("fbe7b4")))
	f.add_child(Ui.chip(r.favourite, Loc.t("people.loves"), Ui.PAPER_LOW))
	if r.hearts > 0:
		f.add_child(Ui.chip("heart", str(r.hearts), Color("f8d3c5")))
	if r.hero == "":
		f.add_child(Ui.chip("", coat_name(r), Color("ece2f5") if Defs.coats[r.fur].has("when") else Ui.PAPER_LOW))
	if r.kid > 0.0:
		_little()
		return
	if r.hero != "":
		body.add_child(Ui.para(Loc.t("h.%s.d" % r.hero), 35, Ui.INK))
	else:
		var t: Dictionary = Defs.trait_of[r.trait_id]
		var p := Ui.card(24)
		p.add_child(Ui.col(2, [Ui.label(Loc.t("trait." + r.trait_id), 36, Ui.INK, true), Ui.para(Loc.t("trait.fx." + t.effect, [roundi(float(t.value) * 100.0)]), 32)]))
		body.add_child(p)
	if not r.wish.is_empty():
		_wish()
	var g := Ui.row(16)
	body.add_child(g)
	g.add_child(_place(Loc.t("people.home"), city.by_id.get(r.home), "people.nohome"))
	g.add_child(_place(Loc.t("people.job"), city.by_id.get(r.job), "people.free"))
	_friends()
	_family()
	var acts := Ui.row(16)
	foot.add_child(acts)
	if r.hero == "":
		var d := Btn.make("", Ui.TEAL, 40, 26, 20)
		d.pic("wear_top", 60)
		d.word(Loc.t("people.dress"), 40)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.pressed.connect(func() -> void: ui.open("wardrobe", r.id))
		spots["dress"] = d
		acts.add_child(d)
	var b := Btn.make("", Ui.ORANGE, 40, 26, 20)
	b.sym(Ui.G_SWAP, 40)
	b.word(Loc.t("people.change"), 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		jobs = true
		rebuild())
	acts.add_child(b)


static func coat_name(x: Resident) -> String:
	var n := Loc.t("coat." + Defs.coats[x.fur].id)
	return n if x.mix == 0 else Loc.t("coat.mixed", [n, Loc.t("coat." + Defs.coats[x.mix - 1].id).to_lower()])


# --- friends and family ------------------------------------------------------------------------

func _friends() -> void:
	section(Loc.t("bond.friends"), Ui.G_HEART)
	var pals: Array = city.bonds.friends(r.id).duplicate()
	if pals.is_empty():
		var id := city.bonds.nearly(r.id)
		if id == 0:
			body.add_child(Ui.para(Loc.t("bond.none"), 32))
			return
		var x := _person(id)
		var bar := Bar.make(city.bonds.close(r.id, id), Ui.RED.lightened(0.15), 30)
		live(func() -> void: bar.value = city.bonds.close(r.id, id))
		x[1].add_child(Ui.label(Loc.t("bond.close", [GameUi.Ui_name(city.pop.by_id(id))]), 32, Ui.INK, true))
		x[1].add_child(bar)
		body.add_child(x[0])
		return
	pals.sort_custom(func(a: int, _b: int) -> bool: return city.bonds.best(r.id, a))
	for id: int in pals:
		var f: Dictionary = city.s.friends[Bonds.key(r.id, id)]
		var o := city.pop.by_id(id)
		var x := _person(id)
		var n := Ui.row(12, [Ui.label(GameUi.Ui_name(o), 38, Ui.INK, true)])
		if f.best:
			n.add_child(Ui.chip("heart", Loc.t("bond.best"), Color("f8d3c5"), Ui.INK, 26))
		x[1].add_child(n)
		x[1].add_child(Ui.para(Loc.t("bond.carousel") if f.how == "carousel" else Loc.t("bond.play") if f.how == "play" or not Defs.building.has(f.how) else Loc.t("bond.home" if Defs.building[f.how].has("homes") else "bond.work", [Loc.t("b." + f.how)]), 28))
		if o.favourite == r.favourite:
			x[2].add_child(Ui.icon(r.favourite, 72))
		body.add_child(x[0])


## A row that leads to somebody else: [button, column for text, row]
func _person(id: int) -> Array:
	var o := city.pop.by_id(id)
	var x := Btn.make("", Ui.WHITE, 32, 18, 10)
	x.custom_minimum_size.y = 128
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	x.box.offset_left = 18
	x.box.offset_right = -22
	x.box.add_theme_constant_override("separation", 18)
	x.box.add_child(Face.of(o, 106))
	var v := Ui.col(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.box.add_child(v)
	x.pressed.connect(func() -> void: ui.show_resident(o))
	return [x, v, x.box]


## Carers on one side, those who were raised by this hamster on the other.
func _family() -> void:
	if r.raised:
		body.add_child(Ui.row(12, [Ui.icon("sprout", 58), Ui.para(Loc.t("kid.raised"), 32, Ui.INK)]))
	_faces("kid.carers", r.carers)
	_faces("people.raised", city.s.residents.filter(func(o: Resident) -> bool: return o.carers.has(r.id)).map(func(o: Resident) -> int: return o.id))


func _faces(key: String, ids: Array) -> void:
	ids = ids.filter(func(id: int) -> bool: return city.pop.by_id(id) != null)
	if ids.is_empty():
		return
	section(Loc.t(key))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 14)
	f.add_theme_constant_override("v_separation", 14)
	body.add_child(f)
	for id: int in ids:
		var o := city.pop.by_id(id)
		var x := Btn.make("", Ui.WHITE, 32, 12, 8)
		x.box.add_child(Face.of(o, 92))
		x.word(GameUi.Ui_name(o), 33)
		x.pressed.connect(func() -> void: ui.show_resident(o))
		f.add_child(x)


## Somebody small: who looks after them and what comes next.
func _little() -> void:
	body.add_child(Ui.para(Loc.t("wish.kid.d"), 33))
	_faces("kid.carers", r.carers)
	var g := Ui.row(16)
	body.add_child(g)
	g.add_child(_place(Loc.t("people.home"), city.by_id.get(r.home), "people.nohome"))
	var b := Btn.make("", Ui.GREEN, 44, 40, 22)
	b.pic("sprout", 62)
	b.word(Loc.t("kid.grow"), 44)
	b.pressed.connect(func() -> void: ui.card(func(c: VBoxContainer) -> void: Cards.grow(ui, c, r), 940.0))
	spots["grow"] = b
	var no := Ui.para(Loc.t("kid.bed"), 32, Ui.RED)
	no.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(no)
	foot.add_child(b)
	live(func() -> void:
		var why := city.bonds.why_not(r)
		b.visible = why != "young"
		b.off(why != "")
		no.visible = why == "bed")


func _place(label: String, b: Building, none: String) -> Control:
	var x := Btn.make("", Ui.WHITE, 30, 18, 14)
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.custom_minimum_size.y = 150
	if b:
		x.box.add_child(Ui.icon(Ui.building_icon(b.type, b.level), 108))
	var n := Ui.label(Loc.t("b." + b.type) if b else Loc.t(none), 31, Ui.INK, true)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size.x = 260
	var v := Ui.col(0, [Ui.label(label, 27, Ui.SOFT), n])
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	x.box.add_child(v)
	if b:
		x.pressed.connect(func() -> void: ui.show_building(b))
	return x


func _wish() -> void:
	var w := r.wish
	var p := Ui.card(24, Color("fde3dc"), 36)
	body.add_child(p)
	var h := Ui.row(18)
	p.add_child(h)
	h.add_child(Ui.icon(Overlay.wish_icon(r), 116))
	var v := Ui.col(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var a := []
	match String(w.kind):
		"good":
			a = [Loc.num(w.n), Loc.t("g." + w.of).to_lower()]
		"decor":
			a = [Loc.t("d." + w.of).to_lower()]
		"job":
			a = [Loc.t("talent." + w.of).to_lower()]
		"kid", "friend":
			a = [GameUi.Ui_name(city.pop.by_id(int(w.of)))]
		"wear":
			a = [Loc.t("wear." + w.of).to_lower()]
	v.add_child(Ui.para(Loc.t("wish." + w.kind, a), 35, Ui.INK))
	if Loc.has("wish.%s.d" % w.kind):
		v.add_child(Ui.para(Loc.t("wish.%s.d" % w.kind), 29))
	if w.kind in ["friend", "wear"] and not city.stories.wish_ready(r):
		# these two can be helped along right here
		var help := Btn.make("", Ui.TEAL, 36, 26, 14)
		if w.kind == "wear":
			help.pic("wear_" + w.of, 52)
			help.word(Loc.t("wish.dress"), 36)
			help.pressed.connect(func() -> void: ui.open("wardrobe", [r.id, w.of]))
		else:
			help.pic("i_friends", 52)
			help.word(Loc.t("wish.assign"), 36)
			help.pressed.connect(func() -> void:
				if city.bonds.pair_up(r, city.pop.by_id(int(w.of))):
					Audio.play("squeak", -6.0)
				rebuild())
		v.add_child(help)
		return
	var b := Btn.make(Loc.t("wish.grant"), Ui.GREEN, 36, 26, 14)
	b.pressed.connect(func() -> void:
		if not city.stories.grant(r).is_empty():
			rebuild())
	v.add_child(b)
	live(func() -> void: b.off(not city.stories.wish_ready(r)))


func _jobs() -> void:
	set_title(Loc.t("people.where", [GameUi.Ui_name(r)]))
	var g := Ui.grid(3, 14)
	body.add_child(g)
	for b in city.s.buildings:
		if b.slots() == 0:
			continue
		var x := Btn.make("", Ui.WHITE if r.job != b.id else Color("e3efcb"), 28, 10, 10)
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.custom_minimum_size.y = 268
		var v := Ui.col(2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.icon(Ui.building_icon(b.type, b.level), 130))
		var l := Ui.label(Loc.t("b." + b.type), 27, Ui.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		var i := Ui.row(8, [Ui.label("%d/%d" % [b.workers.size(), b.slots()], 28, Ui.SOFT, true)])
		if r.talent == b.def.get("talent", "-"):
			i.add_child(Ui.glyph(Ui.G_STAR, 28, Ui.GOLD))
		if city.bonds.at_work(r, b) > 0.0:
			i.add_child(Ui.icon("heart", 38))
		i.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(i)
		x.box.add_child(v)
		x.pressed.connect(func() -> void:
			city.pop.assign(r, b)
			Audio.play("squeak", -6.0)
			jobs = false
			set_title(GameUi.Ui_name(r))
			rebuild())
		g.add_child(x)
	var auto := Btn.make(Loc.t("people.auto"), Ui.TEAL, 40, 40, 20)
	auto.pressed.connect(func() -> void:
		city.pop.assign(r, null)
		jobs = false
		set_title(GameUi.Ui_name(r))
		rebuild())
	foot.add_child(auto)


func on_event(kind: String, d: Dictionary) -> void:
	if jobs:
		return
	if kind == "renamed" and d.id == r.id:
		set_title(GameUi.Ui_name(r))
	if kind in ["wish", "skilled", "granted", "grown"] or (kind in ["friends", "best"] and r.id in [d.a, d.b]):
		rebuild()
