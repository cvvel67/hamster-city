extends Sheet
## Bird's-eye view: tap a name plate in the clouds to learn what lies there.

var region := ""


func prepare() -> void:
	share = 0.46
	region = arg if arg is String else ""
	if region == "":
		region = "polana"
		for r: Dictionary in Defs.regions:
			if not city.s.regions.has(r.id) and city.can_unlock(r.id) != "far":
				region = r.id
				break
	title = Loc.t("reg." + region)
	pic = "r_" + region


func choose(id: String) -> void:
	region = id
	set_title(Loc.t("reg." + id))
	(head.get_child(0) as TextureRect).texture = Ui.tex("r_" + id)
	Audio.tap()
	rebuild()


func build() -> void:
	body.add_child(Ui.para(Loc.t("reg.%s.d" % region), 36, Ui.INK))
	var why := city.can_unlock(region)
	var r: Dictionary = Defs.region_of[region]
	var h := Ui.row(10)
	for d: Dictionary in Defs.buildings:
		if d.region == region:
			h.add_child(Ui.icon(Ui.building_icon(d.id), 120))
			if d.has("out"):
				h.add_child(Ui.glyph("→", 34, Ui.SOFT))
				h.add_child(Ui.icon(d.out.keys()[0], 90))
	if h.get_child_count() > 0:
		body.add_child(h)
	if why == "open":
		var d := city.districts
		var line := Ui.row(16)
		foot.add_child(line)
		if d.open():
			var theme := d.theme(region)
			var q := Btn.make("", Ui.CREAM if theme != "" else Ui.GOLD, 40, 26, 18)
			q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			q.pic("sign_" + (theme if theme != "" else d.best(region)), 84)
			q.word(Loc.t("gate." + theme if theme != "" else "gate.none"), 38)
			if theme != "":
				q.word("%d/%d" % [d.score(region), Districts.MOST], 38)
			q.pressed.connect(func() -> void: ui.open("district", region))
			spots["district"] = q
			line.add_child(q)
		elif city.s.level >= Districts.FROM - 4:
			body.add_child(Ui.row(12, [Ui.glyph(Ui.G_LOCK, 34, Ui.SOFT), Ui.para(Loc.t("map.gate.level", [Districts.FROM]), 33)]))
		var b := Btn.make("", Ui.ORANGE, 42, 40, 22)
		b.sym(Ui.G_EYE, 44)
		b.word(Loc.t("map.go"), 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not d.open() else Control.SIZE_FILL
		b.pressed.connect(func() -> void:
			var p := Vector3.ZERO
			for m in ui.view.world.map.regions:
				if m.id == region:
					p = Vector3(m.cx, ui.view.world.map.height_of(Vector2i(int(m.cx), int(m.cz))), m.cz)
			ui._home_view = []
			ui.close()
			ui.view.rig.fly_to(p, 36.0))
		line.add_child(b)
		return
	if why == "far":
		foot.add_child(Ui.row(12, [Ui.glyph(Ui.G_LOCK, 40, Ui.SOFT), Ui.para(Loc.t("map.far.d"), 35)]))
		return
	if why == "level":
		foot.add_child(Ui.row(12, [Ui.glyph(Ui.G_LOCK, 40, Ui.SOFT), Ui.label(Loc.t("map.level", [int(r.level)]), 36, Ui.SOFT, true)]))
	foot.add_child(price(r.cost, 42))
	var go := Btn.make(Loc.t("map.unlock"), Ui.GREEN, 46, 40, 26)
	spots["unlock"] = go
	live(func() -> void: go.off(city.can_unlock(region) != ""))
	go.pressed.connect(func() -> void: city.unlock_region(region))
	var h2 := Ui.row(16, [go])
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(h2)
	if why == "cost" and city.shelf.open():
		var i := city.shelf.find("region", region)
		var x := Btn.make("", Ui.CREAM if i >= 0 else Ui.GOLD, 38, 30, 26)
		x.sym(Ui.G_PIN, 44)
		x.word(Loc.t("plans.off" if i >= 0 else "plans.save"), 38)
		x.sound = ""
		x.pressed.connect(func() -> void:
			if i >= 0:
				Audio.tap()
				city.shelf.take_down(city.shelf.find("region", region))
			elif not city.shelf.pin("region", region):
				Audio.play("error", -4.0)
				ui.toast(Loc.t("toast.plan_full"), "hammer"))
		spots["pin"] = x
		h2.add_child(x)
		if i >= 0:
			var t := Ui.para("", 32)
			live(func() -> void: t.text = preload("res://src/ui/sheets/plans_sheet.gd").outlook({kind = "region", what = region}))
			foot.add_child(t)


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "plan":
		rebuild()
