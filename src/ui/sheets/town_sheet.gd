extends Sheet
## The town as a whole: season, mood and the doors to everything that is not a building.


func prepare() -> void:
	title = city.s.name
	pic = "clock"
	share = 0.72


func build() -> void:
	var h := Ui.row(14)
	body.add_child(h)
	var s := Ui.card(22, Ui.WHITE, 34)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(Ui.row(16, [Ui.icon(GameUi.SEASON_PIC[city.season], 96), Ui.wide(Ui.col(0, [Ui.label("%s · %s" % [Loc.t("season." + city.season), Loc.t("chron.day", [int(city.s.stat("days"))])], 36, Ui.INK, true), Ui.para(Loc.t("season.%s.d" % city.season), 31)]))]))
	h.add_child(s)
	var m := Btn.make("", Ui.WHITE, 34, 26, 18)
	m.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	m.box.offset_left = 26
	m.box.offset_right = -26
	m.sym(Ui.G_MOOD, 60)
	var bar := Bar.make(city.mood, Ui.GOLD, 44)
	bar.caption = "%s %s" % [Loc.t("mood.title"), Loc.pct(city.mood)]
	m.box.add_child(bar)
	m.custom_minimum_size.y = 104
	m.pressed.connect(func() -> void: ui.open("mood"))
	body.add_child(m)
	var g := Ui.grid(4 if ui.wide else 3, 14)
	body.add_child(g)
	# doors open as the town grows; the next one is already there, with a lock on it
	var locked := false
	for e: Array in doors():
		if city.s.level >= int(e[3]):
			g.add_child(_door(e[0], e[1], e[2]))
		elif not locked:
			locked = true
			g.add_child(_door(e[0], e[1], false, int(e[3])))


## [id, picture, something to do there, Bloom level]
func doors() -> Array:
	var p := city.progress
	var research := city.first("library") != null and Defs.research.any(func(r: Dictionary) -> bool: return p.research_open(r) and city.has(p.research_cost(r)))
	return [
		["chronicle", "book", false, 1],
		["storage", "gear_c_crate", false, 1],
		["album", "gift", p.spare_treasures() >= 3 and city.s.treasures.size() < Defs.treasure_ids.size(), 2],
		["moments", "i_photo", false, 2],
		["guests", "guest_" + (city.guests.who() if city.guests.here() else "wrobel"), city.guests.waiting(), Guests.FROM],
		["almanac", GameUi.SEASON_PIC[city.season], false, 3],
		["plans", "hammer", false, Shelf.FROM],
		["feast", "b_square_1", city.feasts.why_not() in ["", "ready"] or p.festyn_open() and city.has(p.festyn_cost()), Feasts.FROM],
		["research", "ideas", research, Defs.unlock_level("library")],
		["works", Ui.building_icon("carousel", 3), city.works.news(), Defs.unlock_level("carousel")],
		["toys", "tin_bear", city.toys.news(), int(Defs.toys[0].level)],
		["settings", "gear", false, 1]]


func _door(id: String, icon: String, news: bool, soon := 0) -> Control:
	var b := Btn.make("", Ui.WHITE if soon == 0 else Ui.PAPER_LOW, 32, 12, 18)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 222
	var v := Ui.col(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var i := Ui.icon(icon, 126)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(i)
	b.box.add_child(v)
	if soon > 0:
		i.modulate = Color(0.45, 0.36, 0.28, 0.45)
		var h := Ui.row(6, [Ui.glyph(Ui.G_LOCK, 28, Ui.SOFT), Ui.label(Loc.t("ui.bloom_n", [soon]), 30, Ui.SOFT, true)])
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		b.sound = ""
		b.pressed.connect(func() -> void:
			Audio.play("error", -8.0)
			ui.toast(Loc.t("toast.soon", [soon]), icon))
		return b
	var l := Ui.label(Loc.t("door." + id) if Loc.has("door." + id) else Loc.t("sheet." + id), 31, Ui.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if news:
		var d := Panel.new()
		d.add_theme_stylebox_override("panel", Ui.flat(Ui.RED, 18, Ui.WHITE, 5))
		d.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		d.offset_left = -46
		d.offset_right = -12
		d.offset_top = 12
		d.offset_bottom = 46
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(d)
	b.pressed.connect(func() -> void: ui.open(id))
	spots["door:" + id] = b
	return b
