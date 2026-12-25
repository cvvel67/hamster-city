extends Sheet
## Four branches of five ideas and a sixth without end. The chosen one explains itself below the tree.

const PICS := {"shopfront": "b_market_1", "wheels": "v_snail_cart", "regulars": "mail", "ledger": "book", "contacts": "v_caravan", "sharp": "gear_axe", "order": "planks", "recipes": "gear_ladle", "practice": "star", "carts": "gear", "nests": "fluff", "letters": "gift", "corners": "decor_tulips", "bunks": "b_boot_house_1", "legends": "key_chest", "oil": "clock", "ladders": "hammer", "tins": "b_tin_store_1", "bearings": "b_wheel_1", "crew": "gear_thimble", "fame": "trophy", "mastery": "gear_hammer", "circle": "book", "attic": "gear_c_crate"}
const TONES := {"trade": Color("f3c565"), "work": Color("ef9a72"), "home": Color("a8cd7e"), "tech": Color("86bfd0")}

var chosen := ""


func prepare() -> void:
	title = Loc.t("sheet.research")
	pic = "ideas"
	share = 0.74


func build() -> void:
	if city.first("library") == null:
		body.add_child(Ui.para(Loc.t("research.none", [Defs.unlock_level("library")]), 38, Ui.INK))
	if chosen == "":
		for r: Dictionary in Defs.research:
			if city.progress.research_open(r):
				chosen = r.id
				break
	var h := Ui.row(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(h)
	for br: String in ["trade", "work", "home", "tech"]:
		var v := Ui.col(10)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := Ui.label(Loc.t("r." + br), 32, Ui.INK, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		for r: Dictionary in Defs.research:
			if r.branch == br:
				v.add_child(_node(r))
		h.add_child(v)
	_detail()


func _node(r: Dictionary) -> Control:
	var lv := city.progress.research_level(r.id)
	var open := city.progress.research_open(r)
	var full := lv >= int(r.max)
	var b := Btn.round(PICS[r.id], TONES[r.branch] if lv > 0 or open else Color("e2d3b4"), 142)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not open and lv == 0:
		(b.box.get_child(0) as CanvasItem).modulate = Color(0.5, 0.42, 0.34, 0.45)
	var p := Ui.row(4)
	if r.has("grow"):
		p.add_child(Ui.chip("", str(lv) if lv > 0 else "+", 30))
	for i in (0 if r.has("grow") else int(r.max)):
		var d := Panel.new()
		d.custom_minimum_size = Vector2(22, 22)
		d.add_theme_stylebox_override("panel", Ui.flat(Ui.ORANGE if i < lv else Ui.WHITE, 11, Ui.WHITE if i < lv else Color("d8c08d"), 4))
		p.add_child(d)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = -22
	p.offset_bottom = 0
	b.add_child(p)
	if chosen == r.id:
		var ring := Panel.new()
		var s := Ui.flat(Color.TRANSPARENT, 80, Ui.ORANGE, 8)
		s.draw_center = false
		ring.add_theme_stylebox_override("panel", s)
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -8)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ring)
	elif open and city.has(city.progress.research_cost(r)):
		var g := Ui.outline(Ui.glyph(Ui.G_UPGRADE, 38, Ui.GREEN), Ui.WHITE, 12)
		g.position = Vector2(104, -8)
		b.add_child(g)
	if full:
		var g := Ui.outline(Ui.glyph(Ui.G_CHECK, 40, Ui.GREEN), Ui.WHITE, 12)
		g.position = Vector2(104, -8)
		b.add_child(g)
	b.pressed.connect(func() -> void:
		chosen = r.id
		var y := scroll.scroll_vertical
		rebuild()
		scroll.set_deferred("scroll_vertical", y))
	return b


func _detail() -> void:
	if chosen == "":
		return
	var r: Dictionary = Defs.research_of[chosen]
	var lv := city.progress.research_level(chosen)
	var p := Ui.card(26, Ui.WHITE, 36)
	foot.add_child(p)
	var v := Ui.col(10)
	p.add_child(v)
	v.add_child(Ui.label(Loc.t("r." + chosen), 42, Ui.INK, true))
	v.add_child(Ui.para(Cards.fx_text(r.effect, r.value), 35, Ui.GREEN.darkened(0.25)))
	if lv >= int(r.max):
		v.add_child(Ui.label(Loc.t("research.done"), 34, Ui.SOFT, true))
		return
	if not city.progress.research_open(r):
		v.add_child(Ui.label(Loc.t("research.locked"), 34, Ui.SOFT, true))
		return
	var cost := city.progress.research_cost(r)
	var h := Ui.row(16)
	v.add_child(h)
	var pr := price(cost, 40)
	pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(pr)
	var b := Btn.make(Loc.t("research.go"), Ui.TEAL, 40, 40, 18)
	live(func() -> void: b.off(not city.has(cost)))
	b.pressed.connect(func() -> void:
		if city.progress.do_research(chosen):
			rebuild())
	h.add_child(b)
