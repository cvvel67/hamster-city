extends Sheet
## The story goal, three optional tasks for today and long-term achievements.


func prepare() -> void:
	title = Loc.t("nav.tasks")
	share = 0.68
	tabs = [["goals", Ui.G_PIN, Loc.t("tasks.goals")], ["daily", Ui.G_DAY, Loc.t("tasks.daily")], ["done", Ui.G_STAR, Loc.t("tasks.achievements")]]
	if arg is String:
		tab = arg


func build() -> void:
	match tab:
		"goals":
			_goals()
		"daily":
			_daily()
		"done":
			_achievements()


func _goals() -> void:
	var g := city.progress.goal()
	if city.s.goal >= Defs.goals.size():
		body.add_child(Ui.para(Loc.t("tasks.all_done"), 34, Ui.INK))
	if not g.is_empty():
		body.add_child(_goal(g, true))
	if city.s.goal >= Defs.goals.size():
		var n := int(city.s.dreams.get("n", 0))
		if n > 0:
			section(Loc.t("tasks.dreams", [n]))
		return
	var next := city.progress.coming(3)
	if g.id != Defs.goals[city.s.goal].id:         # one from further down has been met first
		next.erase(g)
		next.push_front(Defs.goals[city.s.goal])
	if next.size() > 0:
		section(Loc.t("tasks.next"))
		for n: Dictionary in next:
			body.add_child(_goal(n, false))
	var done := city.s.goal + city.s.ahead.size()
	section(Loc.t("tasks.path", [done, Defs.goals.size()]))
	body.add_child(Bar.make(done / float(Defs.goals.size()), Ui.ORANGE, 26))


func _goal(g: Dictionary, now: bool) -> Control:
	var p := Ui.card(24, Ui.WHITE if now else Ui.PAPER_LOW, 36)
	var h := Ui.row(20)
	p.add_child(h)
	h.add_child(Ui.icon(GameUi.goal_icon(g), 128 if now else 84))
	var v := Ui.col(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var who := city.pop.by_id(int(g.who)) if g.has("who") else null
	if who:
		v.add_child(Ui.row(12, [Face.of(who, 76), Ui.label(Loc.t("tasks.dream", [who.name]), 31, Ui.SOFT, true)]))
	v.add_child(Ui.para(GameUi.goal_text(g), 40 if now else 33, Ui.INK if now else Ui.SOFT))
	if now:
		if Loc.has("goal.%s.d" % g.id):
			v.add_child(Ui.para(Loc.t("goal.%s.d" % g.id), 31))
		var bar := Bar.make(0.0, Ui.GREEN, 38)
		v.add_child(bar)
		live(func() -> void:
			var c := city.progress.goal_have(g)
			bar.value = c / float(g.n)
			bar.caption = "%s / %s" % [Loc.num(c), Loc.num(g.n)])
		var r := Ui.row(18, [Ui.amount("seeds", Loc.num(g.seeds), 36)])
		if int(g.acorns) > 0:
			r.add_child(Ui.amount("acorns", str(int(g.acorns)), 36))
		r.add_child(Ui.spring())
		if city.progress.goal_done():
			var b := Btn.make(Loc.t("ui.claim"), Ui.GREEN, 38, 30, 16)
			b.pressed.connect(func() -> void:
				ui.claim_goal(b.global_position + b.size * 0.5)
				rebuild())
			r.add_child(b)
		else:
			var b := Btn.make(Loc.t("tasks.show"), Ui.CREAM, 34, 26, 14)
			b.pressed.connect(func() -> void:
				ui.close()
				ui.guide.show_goal(true))
			r.add_child(b)
		v.add_child(r)
	return p


func _daily() -> void:
	var list: Array = city.s.daily.get("tasks", [])
	if list.is_empty():
		body.add_child(Ui.para(Loc.t("tasks.daily.soon"), 38))
		return
	body.add_child(Ui.para(Loc.t("tasks.daily.d"), 33))
	for i in list.size():
		var t: Dictionary = list[i]
		var p := Ui.card(24, Color("e3efcb") if t.done else Ui.WHITE, 36)
		body.add_child(p)
		var h := Ui.row(20)
		p.add_child(h)
		h.add_child(Ui.icon(GameUi.goal_icon(t), 104))
		var v := Ui.col(10)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(Ui.para(GameUi.task_text(t), 36, Ui.INK))
		if t.done:
			h.add_child(Ui.glyph(Ui.G_CHECK, 60, Ui.GREEN))
			continue
		var bar := Bar.make(0.0, Ui.GREEN, 34)
		v.add_child(bar)
		live(func() -> void:
			var c := city.progress.daily_progress(t)
			bar.value = c / float(t.n)
			bar.caption = "%s / %s" % [Loc.num(c), Loc.num(t.n)])
		if city.progress.daily_progress(t) >= float(t.n):
			var b := Btn.make("", Ui.GREEN, 36, 24, 18)
			b.box.add_child(Ui.amount("seeds", Loc.num(city.progress.daily_reward()), 36, 54, Ui.WHITE))
			b.pressed.connect(func() -> void:
				var at := b.global_position + b.size * 0.5
				if not city.progress.claim_daily(i).is_empty():
					ui.fly("seeds", 8, at)
					rebuild())
			h.add_child(b)
		else:
			h.add_child(Ui.amount("seeds", Loc.num(city.progress.daily_reward()), 34))
	var all: bool = city.s.daily.get("bonus", false)
	var e := Ui.row(14, [Ui.icon("acorns", 80), Ui.para(Loc.t("tasks.daily.bonus"), 34, Ui.INK)])
	if all:
		e.add_child(Ui.glyph(Ui.G_CHECK, 50, Ui.GREEN))
	body.add_child(e)


func _achievements() -> void:
	var list := Defs.achievements.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(city.progress.achievement_ready(a)) > int(city.progress.achievement_ready(b)))
	for a: Dictionary in list:
		var k := city.progress.achievement_step(a)
		var top: bool = k >= a.steps.size()
		var want := float(a.steps[mini(k, a.steps.size() - 1)])
		var have := city.progress.count_for({kind = a.stat})
		var p := Ui.card(22, Ui.WHITE if city.progress.achievement_ready(a) else Ui.PAPER_LOW, 34)
		body.add_child(p)
		var h := Ui.row(18)
		p.add_child(h)
		var medal := Ui.icon("trophy" if k >= 3 else "ribbon", 104)
		if k == 0:
			medal.modulate = Color(0.5, 0.4, 0.3, 0.35)
		h.add_child(medal)
		var v := Ui.col(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var stars := Ui.row(2)
		for i in 3:
			stars.add_child(Ui.glyph(Ui.G_STAR, 30, Ui.GOLD if i < k else Color("dcc79c")))
		v.add_child(Ui.row(10, [Ui.wide(Ui.label(Loc.t("a." + a.id), 36, Ui.INK, true)), stars]))
		v.add_child(Ui.para(Loc.t("a.%s.d" % a.id, [Loc.num(want)]), 30))
		if not top:
			var bar := Bar.make(have / want, Ui.GOLD, 30)
			bar.caption = "%s / %s" % [Loc.num(minf(have, want)), Loc.num(want)]
			v.add_child(bar)
			if city.progress.achievement_ready(a):
				var b := Btn.make("", Ui.GREEN, 36, 22, 16)
				b.box.add_child(Ui.amount("acorns", "+%d" % (k + 1), 38, 56, Ui.WHITE))
				b.pressed.connect(func() -> void:
					var at := b.global_position + b.size * 0.5
					var n := city.progress.claim_achievement(a)
					if n > 0:
						ui.fly("acorns", n, at)
						rebuild())
				h.add_child(b)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "daily":
		rebuild()
