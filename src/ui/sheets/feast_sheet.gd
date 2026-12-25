extends Sheet
## The gramophone square: the feast of the season in three steps, the year ahead and the festival.

const TINT := {"spring": Color("fbdfe0"), "summer": Color("fdecb4"), "autumn": Color("fad9bb"), "winter": Color("d9e9f4")}
const RIBBON := {"prod": "grain", "trade": "seeds", "craft": "gear_hammer", "joy": "sun"}
const DONE := Color("e3efcb")
const NOW := Color("fbe7b4")
var pick := 0                          # look that is being considered
var ribbon := "prod"
var _state := ""


func prepare() -> void:
	title = Loc.t("feast." + city.season)
	pic = GameUi.SEASON_PIC[city.season]
	share = 0.72
	tabs = [["feast", Ui.G_MUSIC, Loc.t("feast.tab")], ["year", Ui.G_DAY, Loc.t("feast.year")]]
	if city.s.level >= 17:
		tabs.append(["festyn", "trophy", Loc.t("sheet.festyn")])
	tab = arg if arg is String else "feast"
	# offer something that has not been tried yet
	for k in Feasts.LOOKS:
		if not city.feasts.at().tried.has(str(k)):
			pick = k
			break
	var square := city.first("square")
	if square:
		ui.look_at_building(square)


func build() -> void:
	set_title(Loc.t({"feast": "feast." + city.season, "year": "feast.year.t", "festyn": "sheet.festyn"}[tab]))
	_state = ""
	match tab:
		"feast":
			_feast()
		"year":
			_year()
		"festyn":
			_festyn()


func _sign() -> String:
	return "%s %d %s" % [city.season, city.feasts.step(), city.feasts.why_not() if city.feasts.why_not() != "cost" else ""]


# --- the feast of the present season ------------------------------------------------------------------

func _feast() -> void:
	var f := city.feasts
	var s := city.season
	var why := f.why_not()
	_state = _sign()
	live(func() -> void:
		if _sign() != _state:
			rebuild.call_deferred())
	var c := Ui.card(22, TINT[s], 44)
	body.add_child(c)
	var h := Ui.row(22)
	c.add_child(h)
	var chosen := f.look() if f.step() >= 2 or (f.step() == 1 and f.working()) else pick
	h.add_child(Ui.icon("feast_%s_%s" % [s, "abc"[chosen]], 290))
	var v := Ui.col(14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Ui.para(Loc.t("feast.%s.d" % s), 34, Ui.INK))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 10)
	chips.add_theme_constant_override("v_separation", 10)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.add_child(Ui.chip(GameUi.SEASON_PIC[s], Loc.t("feast.glow"), Ui.WHITE))
	chips.add_child(Ui.chip(Ui.G_MOOD, "+10", Ui.WHITE))
	v.add_child(chips)
	var r := Ui.row(14)
	body.add_child(r)
	for k in Feasts.STEPS:
		r.add_child(_step(k))
	match why:
		"square":
			_no_square()
			return
		"held":
			_after()
		"ready":
			_note(Loc.t("feast.ready"))
			_play()
		"busy":
			_note(Loc.t("feast.busy"))
		_:
			if f.step() == 1:
				_looks()
			_pay()
	_prize()
	var sq := f.square()
	if sq:
		var low := Ui.row(14)
		for e: Array in [[Ui.G_MOVE, "bld.move", func() -> void: ui.place(ui.placer.move.bind(sq))], [Ui.G_INFO, "feast.plot", func() -> void: ui.open("building", sq.id)]]:
			var b := Btn.make("", Ui.CREAM, 31, 22, 14)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.sym(e[0], 36)
			b.word(Loc.t(e[1]), 31)
			b.pressed.connect(e[2])
			low.add_child(b)
		body.add_child(low)


func _note(text: String) -> void:
	var t := Ui.para(text, 35, Ui.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)


## One of the three stamps: done, being worked on, or still ahead.
func _step(k: int) -> Control:
	var f := city.feasts
	var done := k < f.step()
	var now := k == f.step()
	var c := Ui.card(16, DONE if done else (NOW if now else Ui.PAPER_LOW), 32)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(0, 176)
	var v := Ui.col(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	var g := Ui.glyph(Ui.G_CHECK, 54, Ui.GREEN.darkened(0.12)) if done else Ui.label(str(k + 1), 54, Ui.ORANGE.darkened(0.12) if now else Ui.GREY.darkened(0.1), true)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(g)
	var l := Ui.label(Loc.t("feast.%s.%d" % [city.season, k + 1]), 30, Ui.INK if done or now else Ui.SOFT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -6)
	l.custom_minimum_size = Vector2(200, 72)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(l)
	if now and f.working():
		var bar := Bar.make(0.0, Ui.ORANGE, 34)
		v.add_child(bar)
		var all: float = f.plan().steps[k].time
		live(func() -> void:
			bar.value = 1.0 - float(f.at().left) / all
			bar.caption = Loc.clock(maxf(float(f.at().left), 0.0)))
	return c


func _looks() -> void:
	section(Loc.t("feast.pick"))
	var f := city.feasts
	var r := Ui.row(14)
	body.add_child(r)
	for k in Feasts.LOOKS:
		var on := k == pick
		var b := Btn.make("", Color("fbe0b0") if on else Ui.WHITE, 30, 8, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 286)
		var v := Ui.col(4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var i := Ui.icon("feast_%s_%s" % ["wreath" if city.season == "summer" else city.season, "abc"[k]], 176)
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(i)
		var l := Ui.label(Loc.t("look.%s.%s" % [city.season, "abc"[k]]), 29, Ui.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -6)
		l.custom_minimum_size.y = 66
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(l)
		b.box.add_child(v)
		if f.at().tried.has(str(k)):
			var t := Ui.glyph(Ui.G_CHECK, 34, Ui.GREEN.darkened(0.1))
			t.position = Vector2(16, 12)
			b.add_child(t)
		b.sound = "tab"
		b.pressed.connect(func() -> void:
			pick = k
			rebuild())
		spots["look:%d" % k] = b
		r.add_child(b)


func _pay() -> void:
	var cost := city.feasts.price()
	var p := price(cost, 40)
	p.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(p)
	var b := Btn.make("", Ui.ORANGE, 46, 40, 24)
	b.pic("gear_hammer", 64)
	b.word(Loc.t("feast.work"), 46)
	b.sound = ""
	live(func() -> void: b.off(not city.has(cost)))
	b.pressed.connect(func() -> void:
		if not city.feasts.prepare(pick):
			Audio.play("error", -4.0))
	spots["work"] = b
	foot.add_child(b)


func _play() -> void:
	var b := Btn.make("", Ui.ORANGE, 50, 40, 28)
	b.sym(Ui.G_MUSIC, 56)
	b.word(Loc.t("feast.go"), 50)
	b.sound = ""
	b.pressed.connect(func() -> void:
		ui.close()
		city.feasts.party())
	spots["play"] = b
	foot.add_child(b)


## Danced already: what the day still holds and what comes next.
func _after() -> void:
	_note(Loc.t("feast.held"))
	var next: String = Defs.SEASON_ORDER[(Defs.SEASON_ORDER.find(city.season) + 1) % 4]
	var c := Ui.card(18, TINT[next], 34)
	var l := Ui.para("", 34, Ui.INK)
	c.add_child(Ui.row(16, [Ui.icon("feast_%s_a" % next, 120), l]))
	body.add_child(c)
	live(func() -> void: l.text = Loc.t("feast.next", [Loc.t("feast." + next), Loc.time(86400.0 - fposmod(city.now, 86400.0))]))


func _prize() -> void:
	var f := city.feasts
	section(Loc.t("feast.prize_next" if f.held() else "feast.prize"))
	var c := Ui.card(18, Ui.WHITE, 34)
	var h := Ui.row(18)
	c.add_child(h)
	body.add_child(c)
	var gifts: Array = f.plan().decor
	var last := f.years() >= gifts.size()
	h.add_child(Ui.amount("acorns", "+%d" % (Feasts.ACORNS + (2 if last else 0)), 42, 76))
	if last:
		h.add_child(Ui.amount("ideas", "+%s" % Loc.num(roundf((3.0 + city.s.level * 0.8) * 8.0)), 42, 76))
	else:
		h.add_child(Ui.icon("decor_" + gifts[f.years()], 128))
		var v := Ui.col(2, [Ui.label(Loc.t("d." + gifts[f.years()]), 35, Ui.INK, true), Ui.para(Loc.t("feast.free"), 30)])
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(Ui.wide(v))
	body.add_child(Ui.para(Loc.t("feast.waits"), 30))


func _no_square() -> void:
	var need := Defs.unlock_level("square")
	if city.s.level < need:
		_note(Loc.t("feast.soon", [need]))
		return
	for b in city.s.buildings:
		if b.type == "square":
			_note(Loc.t("toast.wait", [Loc.t("b.square")]))
			return
	_note(Loc.t("feast.no_square"))
	var b := Btn.make("", Ui.ORANGE, 46, 40, 24)
	b.pic("gear_hammer", 64)
	b.word(Loc.t("feast.build"), 46)
	b.pressed.connect(func() -> void:
		if city.can_build("square") == "queue":
			ui.toast(Loc.t("why.queue"), "hammer")
		else:
			ui.place(ui.placer.build.bind("square")))
	foot.add_child(b)


# --- the year ------------------------------------------------------------------------------------------

func _year() -> void:
	body.add_child(Ui.para(Loc.t("feast.year.d"), 33))
	var from := Defs.SEASON_ORDER.find(city.season)
	for k in 4:
		_season(Defs.SEASON_ORDER[(from + k) % 4], k)


func _season(s: String, days: int) -> void:
	var f := city.feasts
	var n := f.years(s)
	var c := Ui.card(20, TINT[s], 40)
	body.add_child(c)
	var h := Ui.row(20)
	c.add_child(h)
	h.add_child(Ui.icon("feast_%s_%s" % [s, "abc"[maxi(int(f.at(s).look), 0)]], 196))
	var v := Ui.col(6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Ui.row(10, [Ui.wide(Ui.label(Loc.t("feast." + s), 38, Ui.INK, true)), Ui.chip("", Loc.t(["when.today", "when.tomorrow"][days]) if days < 2 else Loc.t("when.days", [days]), Ui.WHITE, Ui.INK, 28)]))
	v.add_child(Ui.para(Loc.t("feast.times", [n]) if n > 0 else Loc.t("feast.never"), 31))
	var r := Ui.row(12)
	v.add_child(r)
	var gifts: Array = Defs.feast_of[s].decor
	for k in gifts.size():
		var i := Ui.icon("decor_" + gifts[k], 96)
		if n <= k:
			i.modulate = Color(0.42, 0.32, 0.22, 0.40)
		r.add_child(i)


# --- the festival ------------------------------------------------------------------------------------------

func _festyn() -> void:
	if not city.progress.festyn_open():
		body.add_child(Ui.icon("trophy", 300))
		body.add_child(Ui.para(Loc.t("festyn.d"), 35))
		body.add_child(Ui.para(Loc.t("festyn.locked", [20]) if city.s.level < 20 else Loc.t("festyn.square"), 38, Ui.INK))
		return
	body.add_child(Ui.para(Loc.t("festyn.d"), 35, Ui.INK))
	var g := Ui.grid(2, 14)
	body.add_child(g)
	for r: String in Progress.RIBBONS:
		var on := ribbon == r
		var b := Btn.make("", Color("fbe0b0") if on else Ui.WHITE, 32, 18, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 188
		b.box.add_child(Ui.icon(RIBBON[r], 104))
		var v := Ui.col(2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var t := Ui.para(Loc.t("festyn." + r), 33, Ui.INK)
		t.custom_minimum_size.x = 260
		v.add_child(t)
		v.add_child(Ui.row(6, [Ui.icon("ribbon", 48), Ui.label(str(int(city.s.ribbons.get(r, 0))), 32, Ui.SOFT, true)]))
		b.box.add_child(v)
		b.sound = "tab"
		b.pressed.connect(func() -> void:
			ribbon = r
			rebuild())
		g.add_child(b)
	var c := city.progress.festyn_cost()
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 22)
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	foot.add_child(f)
	for k: String in c:
		var a := Ui.amount(k, "", 34, 54)
		f.add_child(a)
		var l: Label = a.get_child(1)
		live(func() -> void:
			l.text = "%s/%s" % [Loc.num(minf(floorf(city.amount(k)), c[k])), Loc.num(c[k])] if k != "seeds" else Loc.num(c[k])
			l.add_theme_color_override("font_color", Ui.INK if city.amount(k) >= float(c[k]) else Ui.RED))
	var b := Btn.make("", Ui.ORANGE, 44, 40, 24)
	b.word(Loc.t("festyn.go"), 44)
	b.pic("acorns", 60)
	b.word("+5", 40)
	b.sound = ""
	live(func() -> void: b.off(not city.has(c)))
	b.pressed.connect(func() -> void:
		var p := ribbon
		ui.close()
		city.progress.hold_festyn(p))
	spots["festyn"] = b
	foot.add_child(b)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["feast_work", "feast_step", "level", "built", "removed", "region"]:
		rebuild()
