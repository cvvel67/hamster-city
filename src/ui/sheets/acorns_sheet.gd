extends Sheet
## Golden acorns: never sold, always earned. Says where they come from and what they are for.


func prepare() -> void:
	title = Loc.t("g.acorns")
	pic = "acorns"
	share = 0.6


func build() -> void:
	body.add_child(Ui.para(Loc.t("acorns.d"), 36, Ui.INK))
	for e: Array in [["star", "acorns.achievements", "tasks", "done"], ["sun", "acorns.daily", "tasks", "daily"], ["v_boat", "acorns.boats", "", null], ["gift", "acorns.sets", "album", null]]:
		var r := Ui.row(18, [Ui.icon(e[0], 88), Ui.para(Loc.t(e[1]), 34, Ui.INK)])
		if e[2] != "":
			var b := Btn.round(Ui.G_NEXT, Ui.CREAM, 88)
			b.pressed.connect(func() -> void: ui.open(e[2], e[3]))
			r.add_child(b)
		body.add_child(r)
	section(Loc.t("acorns.use"))
	for e: Array in [["hammer", "acorns.rush"], ["gear_crown", "acorns.heroes"], ["decor_statue", "acorns.statue"]]:
		body.add_child(Ui.row(18, [Ui.icon(e[0], 88), Ui.para(Loc.t(e[1]), 34, Ui.INK)]))
