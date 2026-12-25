extends Sheet
## Residents, heroes and the collection of coats. With {job = id} it asks who should work at a building.

var _rows: Array = []
var _list: VBoxContainer
var _coat := ""


const TRIED := Color("fbe7b4")


func prepare() -> void:
	share = 0.70
	if arg is Dictionary:
		title = Loc.t("people.choose")
		pic = Ui.building_icon(city.by_id[arg.job].type, city.by_id[arg.job].level)
	else:
		title = Loc.t("nav.people")
		if arg is String:
			tab = arg
		tabs = [["all", Ui.G_PERSON, Loc.t("nav.people")], ["heroes", Ui.G_STAR, Loc.t("people.heroes")], ["coats", "i_rare", Loc.t("coats.title")]]


func build() -> void:
	_rows.clear()
	if tab == "heroes":
		_heroes()
		return
	if tab == "coats":
		_coats()
		return
	if not arg is Dictionary:
		var h := Ui.row(14)
		h.add_child(Ui.chip(Ui.G_PERSON, str(city.s.residents.size())))
		h.add_child(Ui.chip(Ui.G_BED, "%d/%d" % [city.pop.sleepers(), city.pop.beds()]))
		var m := Btn.make("", Ui.CREAM, 34, 22, 8)
		m.sym(Ui.G_MOOD, 36)
		m.word("%s  %s" % [Loc.t("mood.title"), Loc.pct(city.mood)], 32)
		m.pressed.connect(func() -> void: ui.open("mood"))
		h.add_child(m)
		body.add_child(h)
	_list = Ui.col(12)
	body.add_child(_list)
	_rows = city.s.residents.duplicate()
	if arg is Dictionary:
		var b: Building = city.by_id[arg.job]
		var t: String = b.def.get("talent", "")
		_rows = _rows.filter(func(x: Resident) -> bool: return x.kid == 0.0)
		var v := {}
		for x: Resident in _rows:
			v[x.id] = x.efficiency(t) + city.bonds.at_work(x, b) + (0.01 if x.job != b.id else 0.0)
		_rows.sort_custom(func(x: Resident, y: Resident) -> bool: return v[x.id] > v[y.id])
	else:
		_rows.sort_custom(func(x: Resident, y: Resident) -> bool: return _rank(x) > _rank(y))
	_more(10)


func _rank(r: Resident) -> float:
	return (1500.0 if city.bonds.due(r) else 0.0) + (1000.0 if not r.wish.is_empty() else 0.0) + (600.0 if r.kid > 0.0 else 0.0) + (400.0 if r.hero != "" else 0.0) + r.level * 10.0 + r.id * 0.001


## Long lists are filled a few rows per frame so opening stays smooth.
func _more(n: int) -> void:
	for i in mini(n, _rows.size()):
		_list.add_child(_row(_rows.pop_front()))


func _process(dt: float) -> void:
	super(dt)
	if _rows.size() > 0 and _list and is_instance_valid(_list):
		_more(3)


func _row(r: Resident) -> Control:
	var x := Btn.make("", Ui.WHITE, 32, 18, 10)
	x.custom_minimum_size.y = 142
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	x.box.offset_left = 18
	x.box.offset_right = -22
	x.box.add_theme_constant_override("separation", 18)
	x.box.add_child(Face.of(r, 118))
	var v := Ui.col(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := Ui.row(10, [Ui.label(GameUi.Ui_name(r), 38, Ui.INK, true)])
	if r.kid == 0.0:
		n.add_child(Ui.label("%d" % r.level, 30, Ui.ORANGE.darkened(0.1), true))
		n.add_child(Ui.glyph(Ui.G_STAR, 26, Ui.GOLD))
	if not r.wish.is_empty():
		n.add_child(Ui.icon("heart", 46))
	v.add_child(n)
	x.box.add_child(v)
	if r.kid > 0.0:
		var left := Bonds.GROW - (city.now - r.kid)
		v.add_child(Ui.label(Loc.t("kid.left", [Loc.time(left)]) if left > 0.0 else Loc.t("kid.ready"), 29, Ui.SOFT if left > 0.0 else Ui.GREEN.darkened(0.2)))
		x.box.add_child(Ui.icon("sprout", 84))
		x.pressed.connect(func() -> void: ui.show_resident(r))
		return x
	v.add_child(Ui.label(Loc.t("trait." + r.trait_id), 29, Ui.SOFT))
	if arg is Dictionary:
		var b: Building = city.by_id[arg.job]
		var e := r.efficiency(b.def.get("talent", ""))
		var warm := city.bonds.at_work(r, b)
		if warm > 0.0:
			x.box.add_child(Ui.chip("heart", "+" + Loc.pct(warm), Color("f8d3c5"), Ui.INK, 30))
		x.box.add_child(Ui.chip(Ui.G_STAR if r.talent == b.def.get("talent", "-") else "", Loc.pct(e), Color("e3efcb") if e >= 1.2 else Ui.PAPER_LOW, Ui.INK, 34))
		if r.job == b.id:
			x.box.add_child(Ui.glyph(Ui.G_CHECK, 40, Ui.GREEN))
		elif city.by_id.has(r.job):
			x.box.add_child(Ui.icon(Ui.building_icon(city.by_id[r.job].type), 84))
		x.pressed.connect(func() -> void:
			var id: int = arg.job
			city.pop.assign(r, b)
			Audio.play("squeak", -6.0)
			ui.open("building", id))
	else:
		if city.by_id.has(r.job):
			x.box.add_child(Ui.icon(Ui.building_icon(city.by_id[r.job].type, city.by_id[r.job].level), 100))
		else:
			x.box.add_child(Ui.label(Loc.t("people.free"), 30, Ui.SOFT, true))
		x.pressed.connect(func() -> void: ui.show_resident(r))
	return x


func _heroes() -> void:
	body.add_child(Ui.para(Loc.t("people.heroes.d"), 34))
	for h: Dictionary in Defs.heroes:
		var here: bool = city.s.heroes.has(h.id)
		var ok := city.pop.hero_ready(h)
		var p := Ui.card(22, Ui.WHITE if ok or here else Ui.PAPER_LOW, 34)
		var r := Ui.row(20)
		p.add_child(r)
		var f := Face.make(150).show_look("h_" + h.id, int(h.fur), int(h.cloth), h.wear)
		if not here:
			f.modulate = Color.WHITE if ok else Color(0.55, 0.45, 0.38, 0.55)
		else:
			f.ring = Ui.GOLD
		r.add_child(f)
		var v := Ui.col(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.label(Loc.t("h." + h.id), 40, Ui.INK, true))
		v.add_child(Ui.para(Loc.t("h.%s.d" % h.id), 31))
		v.add_child(Ui.row(8, [Ui.icon(Ui.building_icon(h.work), 58), Ui.label(Loc.t("people.hero_fx"), 30, Ui.GREEN.darkened(0.2), true)]))
		r.add_child(v)
		if here:
			r.add_child(Ui.glyph(Ui.G_CHECK, 54, Ui.GREEN))
		elif ok:
			var b := Btn.make("", Ui.GREEN, 34, 22, 18)
			if int(h.acorns) > 0:
				b.pic("acorns", 50)
				b.word(str(int(h.acorns)), 36)
			else:
				b.word(Loc.t("people.invite"), 34)
			b.off(city.s.acorns < int(h.acorns) or city.pop.free_beds() <= 0)
			b.pressed.connect(func() -> void: city.invite_hero(h.id))
			r.add_child(b)
		else:
			var bar := Bar.make(city.progress.count_for(h.when) / float(h.when.n), Ui.GOLD, 36)
			bar.caption = "%s / %s" % [Loc.num(minf(city.progress.count_for(h.when), h.when.n)), Loc.num(h.when.n)]
			v.add_child(Ui.para(GameUi.task_text(h.when), 30, Ui.INK))
			v.add_child(bar)
		if ok and not here and city.pop.free_beds() <= 0:
			v.add_child(Ui.para(Loc.t("people.no_bed"), 30, Ui.RED))
		body.add_child(p)


# --- coats -------------------------------------------------------------------------------------

## Sixteen rare coats with riddles, fourteen everyday ones. The card on top tells about the chosen one.
func _coats() -> void:
	var rare := Defs.coats.filter(func(d: Dictionary) -> bool: return d.has("when"))
	rare.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.level) < int(y.level))
	if _coat == "":
		_coat = rare[0].id
		for d: Dictionary in rare:
			if not city.coats.seen(d.id):
				_coat = d.id
				break
	body.add_child(Ui.para(Loc.t("coats.intro"), 31))
	body.add_child(_coat_card(Defs.coat_of[_coat]))
	section(Loc.t("coats.rare", [city.coats.rare(), rare.size()]))
	var g := Ui.grid(6, 14)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(g)
	for d: Dictionary in rare:
		g.add_child(_coat_face(d, 146))
	var plain := Defs.coats.filter(func(d: Dictionary) -> bool: return not d.has("when"))
	section(Loc.t("coats.common", [city.coats.common(), plain.size()]))
	var k := Ui.grid(7, 12)
	k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(k)
	for d: Dictionary in plain:
		k.add_child(_coat_face(d, 122))


func _coat_face(d: Dictionary, px: float) -> Btn:
	var x := Btn.round(Ui.G_PERSON, TRIED if _coat == d.id else Ui.CREAM, px)
	Ui.clear(x.box)
	x.box.add_child(_bust(d, px - 16.0))
	x.pressed.connect(func() -> void:
		_coat = d.id
		var y := scroll.scroll_vertical
		rebuild()
		scroll.set_deferred("scroll_vertical", mini(y, 0 if d.has("when") else y)))
	spots["coat:" + String(d.id)] = x
	return x


func _bust(d: Dictionary, px: float) -> Face:
	var f := Face.make(px)
	f.riddle = not city.coats.seen(d.id)
	return f.show_look("coat_" + d.id, int(d.fur), int(d.fur) * 5 % 12)


func _coat_card(d: Dictionary) -> Control:
	var here := city.coats.seen(d.id)
	var rare := d.has("when")
	var p := Ui.card(24, Color("ece2f5") if rare and here else Ui.WHITE, 36)
	var h := Ui.row(24, [_bust(d, 210)])
	p.add_child(h)
	var v := Ui.col(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Ui.label(Loc.t("coat." + d.id) if here or not rare else "? ? ?", 42, Ui.INK, true))
	if here:
		if rare:
			v.add_child(Ui.para(Loc.t("coat.%s.d" % d.id), 32))
			v.add_child(Ui.row(8, [Ui.icon("gift", 46), Ui.para(Cards.fx_text(d.gift, d.v), 32, Ui.GREEN.darkened(0.25))]))
		var e: Dictionary = city.s.coats.seen[d.id]
		var who := city.pop.by_id(int(e.who))
		if who:
			var b := Btn.make("", Ui.CREAM, 32, 18, 8)
			b.word(Loc.t("coats.who", [GameUi.Ui_name(who), maxi(int(e.day), 1)]), 31)
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			b.pressed.connect(func() -> void: ui.show_resident(who))
			v.add_child(b)
	elif rare:
		v.add_child(Ui.para(Loc.t("coat.%s.h" % d.id), 34, Ui.INK))
		if city.s.level < int(d.level):
			v.add_child(Ui.row(8, [Ui.glyph(Ui.G_LOCK, 30, Ui.SOFT), Ui.label(Loc.t("coats.level", [int(d.level)]), 31, Ui.SOFT, true)]))
	else:
		v.add_child(Ui.para(Loc.t("coats.soon"), 32))
	return p


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["hero", "rare", "kid", "grown"] or (kind == "resident" and city.s.residents.size() < 12):
		rebuild()
