extends Sheet
## The guest book: the torn postcard on top, everybody who has ever stopped by below it.

var _wide := ""                       # whose entry is unfolded


func prepare() -> void:
	title = Loc.t("sheet.guests")
	pic = "guest_wrobel"
	share = 0.74


func build() -> void:
	var have := city.guests.pieces()
	body.add_child(Postcard.make(have))
	var t := Ui.para(Loc.t("postcard.tale" if have.size() == 8 else ("postcard.none" if have.is_empty() else "postcard.n"), [have.size()]), 33)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)
	for g: Dictionary in Defs.guests:
		body.add_child(_entry(g))
	body.add_child(Ui.para(Loc.t("guests.d"), 31))


func _entry(g: Dictionary) -> Control:
	var id: String = g.id
	var met: Dictionary = city.s.guests.met.get(id, {})
	var picks := city.guests.picks(id)
	var here := city.guests.who() == id
	var known := here or not met.is_empty()
	var b := Btn.make("", Color("fff0c2") if here and city.guests.waiting() else Ui.WHITE, 36, 26, 16)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.box.offset_left = 26
	b.box.offset_right = -26
	var i := Ui.icon("guest_" + id, 148)
	i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if _wide == id else Control.SIZE_SHRINK_CENTER
	if not known:
		i.modulate = Color(0.42, 0.32, 0.22, 0.42)
	b.box.add_child(i)
	var v := Ui.col(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.box.add_child(v)
	var top := Ui.row(10)
	v.add_child(top)
	top.add_child(Ui.wide(Ui.label(Loc.t("guest." + id) if known else "?", 38, Ui.INK, true)))
	if known:
		for k in 3:
			var heart := Ui.icon("heart", 46)
			heart.modulate = Color.WHITE if k < picks.size() else Color(0.55, 0.45, 0.35, 0.30)
			top.add_child(heart)
	if known:
		v.add_child(Ui.para(Loc.t("guest.%s.d" % id), 31))
	var state := ""
	if here and city.guests.waiting():
		state = Loc.t("guests.wait")
	elif not known and int(g.level) > city.s.level:
		state = Loc.t("guests.soon", [int(g.level)])
	elif picks.size() >= 3:
		state = Loc.t("guests.friend")
	else:
		state = Loc.t("guests.away")
	v.add_child(Ui.label(state, 30, Ui.ORANGE.darkened(0.1) if here else Ui.SOFT, true))
	if _wide == id:
		for k in picks.size():
			v.add_child(Ui.label(Loc.t("guest.%s.c%d.t" % [id, k + 1]), 33, Ui.INK, true))
			v.add_child(Ui.para(Loc.t("guests.picked", [Loc.t("guest.%s.c%d.%s" % [id, k + 1, "abc"[int(picks[k])]])]), 31))
			var o: Dictionary = g.chapters[k][int(picks[k])]
			if o.has("perk"):
				v.add_child(Ui.para(preload("res://src/ui/sheets/guest_sheet.gd").effect(o), 30, Ui.GREEN.darkened(0.22)))
	spots["guest:" + id] = b
	b.pressed.connect(func() -> void:
		if here:
			ui.quick("guest")
		elif picks.size() > 0:
			_wide = "" if _wide == id else id
			rebuild())
	if not known:
		b.sound = "error"
	return b


func on_event(kind: String, _d: Dictionary) -> void:
	if kind in ["guest", "guest_gone", "guest_talk"]:
		rebuild()
