extends Sheet
## The bloom level: how far to the next one and what it will bring.


func prepare() -> void:
	title = Loc.t("level.title", [city.s.level])
	share = 0.60


func build() -> void:
	var bar := Bar.make(0.0, Ui.ORANGE, 52)
	body.add_child(bar)
	live(func() -> void:
		var need := Defs.xp_need(city.s.level)
		bar.value = city.s.xp / need
		bar.caption = "%s / %s" % [Loc.num(floorf(city.s.xp)), Loc.num(need)])
	body.add_child(Ui.para(Loc.t("level.d"), 33))
	var shown := 0
	for l in range(city.s.level + 1, city.s.level + 9):
		var u := city.progress.unlocks_at(l)
		if u.is_empty():
			continue
		section(Loc.t("ui.bloom_n", [l]))
		var g := Ui.grid(3, 14)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for e: Dictionary in u:
			g.add_child(Cards.unlock_tile(e, 140))
		body.add_child(g)
		shown += 1
		if shown >= 3:
			break


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "level":
		set_title(Loc.t("level.title", [city.s.level]))
		rebuild()
