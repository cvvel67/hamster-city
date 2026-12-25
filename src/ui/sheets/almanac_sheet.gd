extends Sheet
## The weather glass: what the sky does now, what it will do next and what each season brings.


func prepare() -> void:
	title = Loc.t("sheet.almanac")
	pic = GameUi.SEASON_PIC[city.season]
	share = 0.70


func build() -> void:
	_now()
	section(Loc.t("almanac.seasons"), Ui.G_DAY)
	var g := Ui.row(12)
	body.add_child(g)
	for s: String in Defs.SEASON_ORDER:
		g.add_child(_season(s))
	var t := Ui.para("", 32)
	body.add_child(t)
	live(func() -> void: t.text = "%s\n%s" % [Loc.t("season.%s.d" % city.season), Loc.t("almanac.turn", [Loc.time(86400.0 - fposmod(city.now, 86400.0))])])
	section(Loc.t("almanac.skies"), Ui.G_EYE)
	for k: String in Weather.SPELLS:
		_sky(k)


func _now() -> void:
	var c := Ui.card(24, Ui.WHITE, 36)
	var kind := city.weather.kind()
	var next := city.weather.forecast()
	var h := Ui.row(20)
	c.add_child(h)
	h.add_child(Ui.icon("w_" + kind if kind != "" else "sun", 132))
	var v := Ui.col(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Ui.label(Loc.t("weather." + kind) if kind != "" else Loc.t("weather.clear"), 42, Ui.INK, true))
	v.add_child(Ui.para(Loc.t("weather.%s.d" % (kind if kind != "" else "clear")), 32))
	var bar := Bar.make(0.0, Ui.GOLD, 36)
	v.add_child(bar)
	h.add_child(v)
	body.add_child(c)
	live(func() -> void:
		if city.weather.kind() != kind:
			rebuild.call_deferred()
			return
		var span: float = Weather.CALM[1] if kind == "" else Weather.SPELLS[kind].time[1]
		bar.value = city.weather.left() / span
		bar.caption = Loc.clock(maxf(city.weather.left(), 0.0)))
	if kind == "" or kind == "rain":
		var f := Ui.row(14, [Ui.icon("w_" + next, 76), Ui.wide(Ui.para(Loc.t("almanac.next", [Loc.t("weather." + next).to_lower()]), 33, Ui.INK))])
		body.add_child(f)


func _season(s: String) -> Control:
	var on := s == city.season
	var c := Btn.make("", Color("ffe7a8") if on else Ui.WHITE, 30, 8, 14)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size.y = 232
	c.pressed.connect(func() -> void: ui.open("feast", "year"))
	var v := Ui.col(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var i := Ui.icon(GameUi.SEASON_PIC[s], 84)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(i)
	var l := Ui.label(Loc.t("season." + s), 31, Ui.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var f := Ui.label(Loc.t("feast." + s), 26, Ui.SOFT)
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.add_theme_constant_override("line_spacing", -4)
	f.custom_minimum_size.y = 62
	v.add_child(f)
	c.box.add_child(v)
	return c


func _sky(k: String) -> void:
	var seen := int(city.s.stat("w_" + k))
	var h := Ui.row(18)
	h.add_child(Ui.icon("w_" + k, 88))
	var v := Ui.col(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Ui.row(10, [Ui.wide(Ui.label(Loc.t("weather." + k), 35, Ui.INK, true)), Ui.label(Loc.t("almanac.seen", [seen]) if seen > 0 else Loc.t("almanac.new"), 28, Ui.SOFT, true)]))
	v.add_child(Ui.para(Loc.t("weather.%s.d" % k), 30))
	h.add_child(v)
	body.add_child(h)
