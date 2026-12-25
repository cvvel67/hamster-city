extends Sheet
## What can be put on the ground: houses, farms, workshops, town buildings, decorations, paving.


func prepare() -> void:
	title = Loc.t("nav.build")
	share = 0.60
	tabs = [["home", "b_acorn_house_1", ""], ["raw", "grain", ""], ["craft", "gear_hammer", ""], ["city", "b_town_hall_1", ""], ["decor", "decor_tulips", ""], ["path", Ui.G_PAVE, ""]]
	tab = arg if arg is String else "home"


func build() -> void:
	set_title(Loc.t("build." + tab))
	if tab == "path":
		_paths()
		return
	var g := Ui.grid(3, 16)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(g)
	if tab == "decor":
		for e: Array in shelf(city):
			g.add_child(_decor(e[0], e[1]))
		return
	var teased := 0
	for d: Dictionary in Defs.buildings:
		if d.cat != tab or d.id == "town_hall":
			continue
		var why := city.can_build(d.id)
		if why == "level":
			teased += 1
			if teased > 3:
				continue
		g.add_child(_building(d, why))
	if tab == "city":
		section(Loc.t("sheet.works"))
		var big := Ui.grid(3, 16)
		big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(big)
		for t: String in Works.ALL:
			big.add_child(_building(Defs.building[t], city.can_build(t)))


## Decorations as the player sees them: everything that can be had, then the next three by bloom and the next
## prize of every feast. [definition, open]
static func shelf(c: City) -> Array:
	var out := []
	var soon := []
	var prize := {}
	for d: Dictionary in Defs.decor:
		if c.decor_open(d):
			out.append([d, true])
		elif d.has("feast"):
			if not prize.has(d.feast) and c.feasts.square():
				prize[d.feast] = [d, false]
		elif not d.has("guest"):
			soon.append([d, false])
	soon.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0].level) < int(b[0].level))
	return out + soon.slice(0, 3) + prize.values()


func _tile(pic: String, name: String, faded: bool) -> Array:
	var b := Btn.make("", Ui.WHITE, Ui.S, 10, 12)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 352)
	var v := Ui.col(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var i := Ui.icon(pic, 176)
	if faded:
		i.modulate = Color(0.45, 0.36, 0.28, 0.45)
	v.add_child(i)
	var l := Ui.label(name, 31, Ui.INK, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = 74
	l.add_theme_constant_override("line_spacing", -6)
	v.add_child(l)
	b.box.add_child(v)
	return [b, v]


func _building(d: Dictionary, why: String) -> Control:
	var e := _tile(Ui.building_icon(d.id), Loc.t("b." + d.id), why == "level")
	var b: Btn = e[0]
	var v: VBoxContainer = e[1]
	spots["card:" + d.id] = b
	match why:
		"level":
			v.add_child(_lock(Loc.t("ui.bloom_n", [Defs.unlock_level(d.id)])))
			b.sound = "error"
			return b
		"limit":
			var next := Defs.next_limit_level(d.id, city.s.level)
			v.add_child(_lock(Loc.t("ui.bloom_n", [next]) if next > 0 else Loc.t("build.all"), Ui.G_CHECK if next < 0 else Ui.G_LOCK))
			b.sound = "error"
		"region":
			v.add_child(_lock(Loc.t("reg." + d.region)))
			b.pressed.connect(func() -> void: ui.open("map", d.region))
		_:
			v.add_child(_cost(city.cost_of(d.id, 1)))
			b.pressed.connect(func() -> void:
				if why == "queue":
					Audio.play("error", -4.0)
					ui.toast(Loc.t("why.queue"), "hammer")
				else:
					ui.place(ui.placer.build.bind(String(d.id))))
	var n := city.count(d.id)
	var most := Defs.limit(d.id, city.s.level)
	if most > 1 or n > 0:
		var c := Ui.label("%d/%d" % [n, most], 27, Ui.SOFT, true)
		c.position = Vector2(18, 10)
		b.add_child(c)
	return b


func _lock(text: String, g := Ui.G_LOCK) -> Control:
	var r := Ui.row(6, [Ui.glyph(g, 27, Ui.SOFT), Ui.label(text, 29, Ui.SOFT, true)])
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	return r


## At most three price parts fit under a tile, the full list is on the build button.
func _cost(c: Dictionary) -> Control:
	var h := Ui.row(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var ok := city.has(c)
	if c.has("acorns"):
		h.add_child(Ui.amount("acorns", Loc.num(c.acorns), 33, 44, Ui.INK if ok else Ui.RED))
	if c.has("seeds"):
		h.add_child(Ui.amount("seeds", Loc.num(c.seeds) if float(c.seeds) > 0 else Loc.t("ui.free"), 33, 44, Ui.INK if city.s.seeds >= float(c.seeds) else Ui.RED))
	for k: String in c:
		if Defs.good_index.has(k) and city.amount(k) < float(c[k]):
			var i := Ui.icon(k, 42)
			h.add_child(i)
			h.add_child(Ui.label("!", 33, Ui.RED, true))
			break
	return h


func _decor(d: Dictionary, open: bool) -> Control:
	var e := _tile("decor_" + d.id, Loc.t("d." + d.id), not open)
	var b: Btn = e[0]
	var v: VBoxContainer = e[1]
	spots["card:" + d.id] = b
	if not open and d.has("feast"):
		v.add_child(_lock(Loc.t("season." + d.feast)))
		b.pressed.connect(func() -> void: ui.open("feast", "year"))
		return b
	if not open:
		v.add_child(_lock(Loc.t("ui.bloom_n", [int(d.level)])))
		b.sound = "error"
		return b
	v.add_child(_cost(city.decor_cost(d.id)))
	var m := Ui.row(2, [Ui.glyph(Ui.G_MOOD, 25, Ui.GREEN), Ui.label("+" + Loc.dec(d.beauty), 27, Ui.GREEN.darkened(0.15), true)])
	m.position = Vector2(16, 10)
	b.add_child(m)
	b.pressed.connect(func() -> void: ui.place(ui.placer.decorate.bind(String(d.id))))
	return b


func _paths() -> void:
	body.add_child(Ui.para(Loc.t("build.path.d"), 36))
	for i: int in [1, 2, 0]:
		var b := Btn.make(Loc.t("d.pave%d" % i), Ui.WHITE, 40, 40, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i > 0:
			b.box.add_child(Ui.amount("seeds", Loc.num(4 + city.s.level), 38, 54))
		b.pressed.connect(func() -> void: ui.place(ui.placer.pave.bind(i)))
		body.add_child(b)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["level", "region"]:
		rebuild()
