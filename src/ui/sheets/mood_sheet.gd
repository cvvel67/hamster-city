extends Sheet
## Where the town's good mood comes from and what would lift it further.

const PARTS := [["base", 30.0, "sun"], ["food", 28.0, "buns"], ["home", 12.0, "b_boot_house_1"], ["fun", 40.0, "b_playground_1"], ["beauty", 16.0, "decor_tulips"], ["friends", 8.0, "i_friends"], ["wishes", 10.0, "heart"], ["people", 14.0, "gear_flower"], ["feast", 10.0, "b_square_1"]]


func prepare() -> void:
	title = Loc.t("mood.title")
	pic = "sun"
	share = 0.66


func build() -> void:
	var m := Bar.make(0.0, Ui.GOLD, 56)
	body.add_child(m)
	var t := Ui.para("", 35, Ui.INK)
	body.add_child(t)
	live(func() -> void:
		m.value = city.mood
		m.caption = Loc.pct(city.mood)
		t.text = Loc.t("mood.fx", [Loc.pct(0.5 * city.mood)]))
	body.add_child(Ui.para(Loc.t("mood.curve"), 30))
	for p: Array in PARTS:
		var h := Ui.row(18)
		h.add_child(Ui.icon(p[2], 84))
		var v := Ui.col(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Ui.row(10, [Ui.wide(Ui.label(Loc.t("mood." + p[0]), 35, Ui.INK, true)), Ui.label("+" + Loc.dec(city.mood_parts.get(p[0], 0.0), 0), 35, Ui.GREEN.darkened(0.2), true)]))
		var b := Bar.make(city.mood_parts.get(p[0], 0.0) / float(p[1]), Ui.GREEN, 20)
		v.add_child(b)
		if p[0] != "base":
			v.add_child(Ui.para(Loc.t("mood.%s.d" % p[0]), 29))
		h.add_child(v)
		body.add_child(h)
