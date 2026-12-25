extends Sheet
## The album of moments: real photographs of this very town. Empty pages say where to look.


func prepare() -> void:
	title = Loc.t("sheet.moments")
	pic = "i_photo"
	share = 0.78


func build() -> void:
	var have := city.s.album.size()
	var bar := Bar.make(have / float(Defs.moments.size()), Ui.GOLD, 44)
	bar.caption = Loc.t("moments.count", [have, Defs.moments.size()])
	body.add_child(bar)
	body.add_child(Ui.para(Loc.t("moments.how"), 31))
	var g := Ui.grid(3, 18)
	body.add_child(g)
	for found: bool in [true, false]:
		for d: Dictionary in Defs.moments:
			if city.s.album.has(d.id) == found:
				g.add_child(_page(d))


func _page(d: Dictionary) -> Control:
	var id: String = d.id
	var got: bool = city.s.album.has(id)
	var hold := Btn.make("", Color.TRANSPARENT, 30, 0, 0)
	for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		hold.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := Polaroid.make(Polaroid.texture(city, id) if got else null, Loc.t("m." + id) if got else Loc.t("m.%s.h" % id), 272.0, 27 if got else 25, 2)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	if not got:
		p.modulate = Color(1, 1, 1, 0.78)
	hold.add_child(p)
	p.minimum_size_changed.connect(func() -> void: hold.custom_minimum_size.y = p.get_combined_minimum_size().y + 6.0)
	hold.custom_minimum_size.y = p.get_combined_minimum_size().y + 6.0
	if got:
		hold.pressed.connect(func() -> void: ui.card(func(v: VBoxContainer) -> void: Cards.moment(ui, v, id, false), 900.0))
	else:
		hold.disabled = true
	return hold


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "snap":
		rebuild()
