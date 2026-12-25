extends Sheet
## The four great works of the town: how far each of them has grown and what comes next.

const STANDS := Color("e3efcb")


func prepare() -> void:
	title = Loc.t("sheet.works")
	pic = Ui.building_icon("carousel", 3)
	share = 0.74


func build() -> void:
	body.add_child(Ui.para(Loc.t("works.intro"), 34))
	for t: String in Works.ALL:
		body.add_child(_work(t))


## The building of a work in whatever state it is, null if nobody has started it yet.
func _find(t: String) -> Building:
	for b in city.s.buildings:
		if b.type == t:
			return b
	return null


func _work(t: String) -> Control:
	var b := _find(t)
	var done := b.level if b and b.phase != Building.Phase.BUILDING else 0
	var why := city.can_build(t) if b == null else city.can_upgrade(b)
	var x := Btn.make("", STANDS if done == 3 else Ui.WHITE, 32, 20, 14)
	x.custom_minimum_size.y = 250
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	x.box.offset_left = 20
	x.box.offset_right = -24
	x.box.add_theme_constant_override("separation", 20)
	var i := Ui.icon(Ui.building_icon(t, maxi(done, 1)), 206)
	if done == 0:
		i.modulate = Color(1, 1, 1, 0.55) if why != "level" else Color(0.45, 0.36, 0.28, 0.45)
	x.box.add_child(i)
	var v := Ui.col(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.box.add_child(v)
	var h := Ui.row(12, [Ui.label(Loc.t("b." + t), 38, Ui.INK, true)])
	if b and city.shelf.find("up", b.id) >= 0 or b == null and city.shelf.find("build", t) >= 0:
		h.add_child(Ui.glyph(Ui.G_PIN, 34, Ui.ORANGE))
	v.add_child(h)
	v.add_child(steps(done, 3, 26))
	if b and b.phase != Building.Phase.READY:
		if b.queued:
			v.add_child(Ui.para(Loc.t("bld.queued"), 31))
		else:
			var bar := Bar.make(0.0, Ui.GREEN, 40)
			v.add_child(bar)
			live(func() -> void:
				bar.value = 1.0 - b.left / maxf(b.total, 0.01)
				bar.caption = Loc.time(b.left))
	elif done == 3:
		v.add_child(Ui.para(says(t, city), 31, Ui.GREEN.darkened(0.25)))
	else:
		v.add_child(Ui.para(Loc.t("works.%s.%d" % [t, done + 1]), 31))
		v.add_child(_next(t, done + 1, why))
	x.pressed.connect(func() -> void:
		if b:
			ui.show_building(b)
		elif why == "level":
			Audio.play("error", -6.0)
		else:
			ui.place(ui.placer.build.bind(t)))
	if why == "level" and b == null:
		x.sound = ""
	spots["work:" + t] = x
	return x


func _next(t: String, n: int, why: String) -> Control:
	match why:
		"level":
			return Ui.row(8, [Ui.glyph(Ui.G_LOCK, 28, Ui.SOFT), Ui.label(Loc.t("ui.bloom_n", [Defs.stage_level(t, n)]), 31, Ui.SOFT, true)])
		"letter":
			return Ui.row(8, [Ui.icon("mail", 44), Ui.label(Loc.t("works.letter.short", [city.guests.pieces().size()]), 31, Ui.SOFT, true)])
	var p := price(city.cost_of(t, n), 30)
	return p


## What a finished work does for the town in one line.
static func says(t: String, c: City) -> String:
	match t:
		"carousel":
			return Cards.fx_text("friends", c.bon("friends"))
		"observatory":
			return Loc.t("works.sky", [c.works.found().size(), Defs.stars.size()])
		"railway":
			return Cards.fx_text(Works.CARGO[c.works.cargo()][0], c.works.rail_value(c.works.cargo()))
	return Loc.t("works.trips", [Loc.num(c.s.stat("balloon"))])


## Stage marks: three little pennants, sewn on one after the other.
static func steps(done: int, most: int, px := 26.0) -> Control:
	var s := Steps.new()
	s.done = done
	s.most = most
	s.px = px
	s.custom_minimum_size = Vector2(most * px * 1.75, px * 1.3)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["built", "upgrading", "upgraded", "placed", "removed", "level", "plan", "guest_talk"]:
		rebuild()


class Steps extends Control:
	var done := 0
	var most := 3
	var px := 26.0

	func _draw() -> void:
		var w := px * 1.75
		draw_line(Vector2(0, px * 0.16), Vector2(w * most, px * 0.16), Ui.THREAD, 4.0, true)
		for i in most:
			var x := i * w + w * 0.5
			var c: Color = [Ui.RED, Ui.GOLD, Ui.TEAL][i % 3] if i < done else Color("e8d5ae")
			draw_colored_polygon(PackedVector2Array([Vector2(x - px * 0.62, px * 0.16), Vector2(x + px * 0.62, px * 0.16), Vector2(x, px * 1.25)]), c)
			if i >= done:
				draw_polyline(PackedVector2Array([Vector2(x - px * 0.62, px * 0.16), Vector2(x, px * 1.25), Vector2(x + px * 0.62, px * 0.16)]), Ui.THREAD, 3.0, true)
