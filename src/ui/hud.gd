class_name Hud
extends Control
## The few things that are always visible: bloom level, purse, building materials, the current goal,
## quick buttons for things that wait, and five round buttons at the bottom.

const NAV := [["people", "face", "nav.people"], ["tasks", "star", "nav.tasks"], ["build", "hammer", "nav.build"], ["map", "map", "nav.map"], ["town", "clock", "nav.town"]]
const MATERIALS := ["twigs", "pebbles", "planks", "thread", "bricks", "glass"]

var ui: GameUi
var city: City
var top: Control
var bottom: Control
var side: VBoxContainer
var _row: HBoxContainer
var _nav_row: HBoxContainer
var bloom: Bloom
var purse := {}
var goods: HBoxContainer
var sky: Btn
var _sky_ring: Ring
var _sky_key := ""
var goal_card: PanelContainer
var nav := {}
var badges := {}
var _goal_id := ""
var _goal_done := false
var _goods_key := ""
var _shown := {"seeds": 0.0, "acorns": 0.0, "ideas": 0.0}
var _wait := 0.0
var _side := {}
var _away := false
var tucked := false
var _notes: VBoxContainer
var _notes_key := ""


func setup(u: GameUi) -> void:
	ui = u
	city = Game.city
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in _shown:
		_shown[k] = city.amount(k)
	_build_top()
	_build_bottom()
	_build_side()
	refresh()


# --- top ----------------------------------------------------------------------------------------

func _build_top() -> void:
	top = Control.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var h := Ui.row(14)
	h.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 22
	h.offset_right = -22
	h.offset_top = ui.safe_top + 14
	top.add_child(h)
	_row = h
	bloom = Bloom.new()
	bloom.pressed.connect(func() -> void:
		Audio.tap()
		ui.open("level"))
	var left := Ui.col(4)
	left.add_child(bloom)
	h.add_child(left)
	var v := Ui.col(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var line := Ui.row(12)
	v.add_child(line)
	line.add_child(Ui.wide(_pill("seeds", "storage")))
	line.add_child(_pill("acorns", "acorns"))
	line.add_child(_pill("ideas", "research"))
	goods = Ui.row(6)
	var strip := PanelContainer.new()
	strip.name = "Goods"
	strip.add_theme_stylebox_override("panel", Ui.margins(Ui.flat(Color(Ui.PAPER, 0.86), 28), 16, 6))
	strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	strip.add_child(goods)
	strip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			Audio.tap()
			ui.open("storage"))
	v.add_child(strip)
	sky = Btn.round("sun", Ui.PAPER, 92)
	sky.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sky.pressed.connect(func() -> void: ui.open("almanac"))
	_sky_ring = Ring.new()
	_sky_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky_ring.offset_bottom = -8
	_sky_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_child(_sky_ring)
	left.add_child(sky)
	_notes = Ui.col(16)
	_notes.add_child(Ui.space(2))
	left.add_child(_notes)


func _pill(id: String, target: String) -> Btn:
	var b := Btn.make("", Ui.PAPER, 40, 14, 5)
	b.custom_minimum_size.y = 92
	b.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	b.box.offset_left = 12
	b.box.offset_right = -18
	b.box.add_theme_constant_override("separation", 8)
	b.pic(id, 74)
	var v := Ui.col(-8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := Ui.label("0", 42, Ui.INK, true)
	v.add_child(l)
	var sub: Label = null
	if id == "seeds":
		sub = Ui.label("", 27, Ui.SOFT, true)
		v.add_child(sub)
	b.box.add_child(v)
	b.pressed.connect(func() -> void: ui.open(target))
	purse[id] = [b, l, sub]
	return b


## Screen position of a purse counter, rewards fly there.
func purse_pos(id: String) -> Vector2:
	var b: Control = purse[id][0] if purse.has(id) else purse.seeds[0]
	return b.global_position + Vector2(50, b.size.y * 0.5)


func bump(id: String) -> void:
	if purse.has(id):
		Ui.pop(purse[id][0], 1.08, 0.22)


# --- bottom ---------------------------------------------------------------------------------------

func _build_bottom() -> void:
	bottom = Control.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_nav_row = Ui.row(0)
	_nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_nav_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_child(_nav_row)
	for n: Array in NAV:
		_nav_row.add_child(Ui.wide(_nav_button(n)))
	goal_card = PanelContainer.new()
	goal_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	goal_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	goal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	goal_card.gui_input.connect(_goal_input)
	bottom.add_child(goal_card)


## Phones: goal above the buttons. Wide windows: goal in the left corner, buttons in the right one.
func arrange() -> void:
	var w := ui.root.size.x
	_row.anchor_right = 0.0
	# beside an open panel every number stays in sight
	_row.offset_right = 22.0 + minf(w - (Sheet.WIDTH + 40.0 if ui.wide else 0.0), 1080.0) - 44.0
	_goods_key = ""
	var low := ui.safe_bottom + 18.0
	Ui.column(_nav_row, w)
	_nav_row.offset_bottom = -low
	_nav_row.offset_top = -low
	goal_card.offset_left = 24.0
	if ui.wide:
		_nav_row.anchor_left = 1.0
		_nav_row.anchor_right = 1.0
		_nav_row.offset_right = -30.0
		_nav_row.offset_left = -30.0 - 940.0
		goal_card.offset_bottom = -low - 8.0
	else:
		goal_card.offset_left = maxf(24.0, (w - 1080.0) * 0.5 + 24.0)
		goal_card.offset_bottom = -low - 18.0 - _nav_row.get_combined_minimum_size().y
	goal_card.offset_top = goal_card.offset_bottom
	goal_card.offset_right = goal_card.offset_left


func _nav_button(n: Array) -> Control:
	var main: bool = n[0] == "build"
	var d := 184.0 if main else 144.0
	var v := Ui.col(0)
	v.alignment = BoxContainer.ALIGNMENT_END
	var b := Btn.round(n[1] if n[1] != "face" else Ui.G_PERSON, Ui.ORANGE if main else Ui.PAPER, d)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if n[1] == "face" and city.s.residents.size() > 0:
		Ui.clear(b.box)
		b.box.add_child(Face.of(city.s.residents[0], d * 0.80))
	b.pressed.connect(func() -> void: ui.open(n[0]))
	v.add_child(b)
	var l := Ui.outline(Ui.label(Loc.t(n[2]), 31, Ui.INK, true), Ui.WHITE, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	nav[n[0]] = b
	var dot := PanelContainer.new()
	dot.add_theme_stylebox_override("panel", Ui.margins(Ui.flat(Ui.RED, 26, Ui.WHITE, 5), 13, 2))
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Ui.label("1", 30, Ui.WHITE, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size.x = 22
	dot.add_child(t)
	dot.position = Vector2(d - 44, -8)
	dot.visible = false
	b.add_child(dot)
	badges[n[0]] = [dot, t]
	return v


func badge(id: String, count: int) -> void:
	var e: Array = badges[id]
	if count > 0 and not e[0].visible:
		Ui.pop(e[0], 0.3)
	e[0].visible = count > 0
	e[1].text = str(count)


func _goal_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _goal_done:
			ui.claim_goal(goal_card.global_position + goal_card.size * 0.5)
		else:
			Audio.tap()
			ui.guide.show_goal(true)


func _refresh_goal() -> void:
	var g := city.progress.goal()
	goal_card.visible = not g.is_empty()
	if g.is_empty():
		return
	var done := city.progress.goal_done()
	if g.id != _goal_id or done != _goal_done:
		var fresh: bool = g.id != _goal_id
		_goal_id = g.id
		_goal_done = done
		_build_goal(g, done)
		if fresh or done:
			Ui.pop(goal_card, 0.86)
	var bar: Bar = goal_card.get_meta("bar") if goal_card.has_meta("bar") else null
	if bar and is_instance_valid(bar):
		var c := city.progress.goal_have(g)
		bar.value = c / float(g.n)
		bar.caption = "%s / %s" % [Loc.num(c), Loc.num(g.n)]


func _build_goal(g: Dictionary, done: bool) -> void:
	Ui.clear(goal_card)
	goal_card.remove_meta("bar")
	var b := StitchBox.make(Color("e3efcb") if done else Ui.PAPER, Color("b9d391") if done else Ui.PAPER_EDGE, Color("a9c97d") if done else Ui.THREAD, 44, 10)
	b.pad(24, 18)
	b.width = 3
	b.shadow = 8
	goal_card.add_theme_stylebox_override("panel", b)
	var h := Ui.row(18)
	goal_card.add_child(h)
	h.add_child(Ui.icon(GameUi.goal_icon(g), 92))
	var v := Ui.col(8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := Ui.label(GameUi.goal_text(g), 35, Ui.INK, true)
	l.custom_minimum_size.x = 430
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	h.add_child(v)
	if done:
		var c := Btn.make("", Ui.GREEN, 36, 26, 14)
		c.word(Loc.t("ui.claim"), 36)
		c.pressed.connect(func() -> void: ui.claim_goal(goal_card.global_position + goal_card.size * 0.5))
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c)
	else:
		if float(g.n) > 1.0:
			var bar := Bar.make(0.0, Ui.GREEN, 32)
			v.add_child(bar)
			goal_card.set_meta("bar", bar)
		h.add_child(Ui.glyph(Ui.G_NEXT, 34, Ui.SOFT))
	Ui.refit(goal_card)


# --- quick buttons on the right -----------------------------------------------------------------------

func _build_side() -> void:
	side = Ui.col(30)
	side.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.grow_vertical = Control.GROW_DIRECTION_BOTH
	side.offset_right = -20
	side.offset_top = -120
	side.offset_bottom = -120
	add_child(side)


func _quick(id: String, on: bool, pic: String, text: String, ring := -1.0, tone := Ui.PAPER) -> void:
	if not on:
		if _side.has(id):
			_side[id].queue_free()
			_side.erase(id)
		return
	if _side.has(id) and _side[id].get_meta("pic") != pic:
		_side[id].queue_free()
		_side.erase(id)
	if not _side.has(id):
		var b := Btn.round(pic, tone, 122)
		b.set_meta("pic", pic)
		b.pressed.connect(func() -> void: ui.quick(id))
		var r := Ring.new()
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_bottom = -8
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(r)
		var l := Ui.outline(Ui.label("", 31, Ui.INK, true), Ui.WHITE, 12)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.offset_top = -30
		l.offset_bottom = 14
		b.add_child(l)
		b.set_meta("ring", r)
		b.set_meta("text", l)
		side.add_child(b)
		_side[id] = b
		Ui.pop(b, 0.4)
	(_side[id].get_meta("text") as Label).text = text
	var rg: Ring = _side[id].get_meta("ring")
	rg.visible = ring >= 0.0
	rg.value = ring


class Ring extends Control:
	var value := 0.0:
		set(v):
			if absf(v - value) > 0.002:
				value = v
				queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5 - 7.0
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(value, 0.0, 1.0), 48, Ui.GOLD, 9.0, true)


# --- refresh ----------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if city == null:
		return
	for id: String in _shown:
		var want := city.amount(id)
		var have: float = _shown[id]
		if have != want:
			var next := lerpf(have, want, 1.0 - exp(-dt * 9.0))
			if absf(next - want) < 0.5:
				next = want
			_shown[id] = next
			var t := Loc.num(floorf(next + 0.001))
			if purse[id][1].text != t:
				purse[id][1].text = t
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.25
		refresh()


func refresh() -> void:
	bloom.level = city.s.level
	bloom.value = city.s.xp / Defs.xp_need(city.s.level)
	for id: String in _shown:
		if purse[id][1].text == "0":
			purse[id][1].text = Loc.num(floorf(_shown[id]))
	(purse.seeds[2] as Label).text = Loc.t("ui.per_min", [Loc.num(city.eco.income * (1.0))])
	purse.ideas[0].visible = city.s.ideas > 0.0 or city.first("library") != null
	purse.acorns[0].visible = city.s.acorns > 0 or city.s.level >= 3
	_refresh_goods()
	_refresh_goal()
	_refresh_sky()
	var t := city.trade
	var wheel := city.first("wheel")
	var active := city.s.boost_left > 0.0
	_quick("wheel", wheel != null and (active or city.s.boost_charge >= 1.0), Ui.G_BOOST, Loc.clock(city.s.boost_left) if active else "×%d" % int(city.s.boost_charge), city.s.boost_left / (City.BOOST_TIME + city.bon("boost")) if active else -1.0, Ui.GOLD if not active else Ui.PAPER)
	_quick("post", t.ready_orders() > 0, "mail", str(t.ready_orders()), -1.0, Color("ffd9cc"))
	_quick("harbor", not city.s.boat.is_empty() and city.s.boat.left <= 0.0 and city.s.boat.crates.size() > 0, "v_boat", "%d/%d" % [city.s.boat.get("crates", []).filter(func(k: Dictionary) -> bool: return k.done).size(), city.s.boat.get("crates", []).size()], -1.0, Color("c4e3ea"))
	_quick("caravan", city.s.caravan.get("here", false), "v_caravan", Loc.clock(city.s.caravan.get("left", 0.0)), -1.0, Color("dcecc0"))
	_quick("guest", city.guests.waiting(), "guest_" + city.guests.who(), "", -1.0, Color("ece0f6"))
	var ready := 0
	for r in city.stories.wishes():
		if city.stories.wish_ready(r):
			ready += 1
	_quick("wish", ready > 0, "heart", str(ready), -1.0, Color("ffd9d2"))
	_refresh_notes()
	badge("tasks", city.progress.ready_count())
	badge("map", 1 if ui.can_open_region() else 0)
	badge("town", ui.town_news())


## Slips of paper from the board under the weather.
func _refresh_notes() -> void:
	var key := ""
	for p: Dictionary in city.s.plans:
		key += "%s|%s|%s;" % [p.kind, p.what, Note.picture(p)]
	if key != _notes_key:
		var more := key.length() > _notes_key.length()
		_notes_key = key
		for c in _notes.get_children().slice(1):
			c.free()
		for p: Dictionary in city.s.plans:
			var n := Note.pinned(p, 92.0)
			n.pressed.connect(func() -> void: ui.open("plans"))
			_notes.add_child(n)
		if more:
			Ui.pop(_notes.get_child(-1), 0.4)
	for i in city.s.plans.size():
		(_notes.get_child(i + 1) as Note).share = city.shelf.share(city.s.plans[i])


## Weather while there is some, otherwise the season.
func _refresh_sky() -> void:
	var k := city.weather.kind()
	var pic: String = "w_" + k if k != "" else GameUi.SEASON_PIC[city.season]
	if pic != _sky_key:
		if _sky_key != "":
			Ui.pop(sky, 0.6)
		_sky_key = pic
		Ui.clear(sky.box)
		sky.box.add_child(Ui.icon(pic, 64))
	_sky_ring.visible = k != ""
	if k != "":
		_sky_ring.value = city.weather.left() / float(Weather.SPELLS[k].time[1])


func _refresh_goods() -> void:
	var list := MATERIALS.filter(func(g: String) -> bool: return city.s.stock[Defs.gi(g)] >= 1.0 or city.s.stat("made_" + g) > 0.0)
	var key := ",".join(list)
	var strip: Control = goods.get_parent()
	strip.visible = Prefs.at("hud_goods") and list.size() > 0
	if key != _goods_key:
		_goods_key = key
		Ui.clear(goods)
		for g: String in list:
			var a := Ui.amount(g, "", 27 if ui.wide else 30, 42 if ui.wide else 50)
			a.get_child(1).custom_minimum_size.x = 54 if ui.wide else 64
			goods.add_child(a)
	for i in list.size():
		var g := Defs.gi(list[i])
		var l: Label = goods.get_child(i).get_child(1)
		l.text = Loc.num(floorf(city.s.stock[g]))
		l.add_theme_color_override("font_color", Ui.ORANGE.darkened(0.15) if city.s.stock[g] >= city.eco.cap * 0.985 else Ui.INK)


## Slides the lower part (and optionally the top) out of view.
func tuck(low: bool, high := false) -> void:
	tucked = low
	for e: Array in [[bottom, low, 620.0], [side, low, 0.0], [top, high, -760.0]]:
		var c: Control = e[0]
		c.offset_transform_enabled = true
		c.offset_transform_visual_only = false     # what is out of sight must not catch any fingers
		var to := Vector2(240.0 if c == side else 0.0, e[2]) if e[1] else Vector2.ZERO
		create_tween().tween_property(c, "offset_transform_position", to, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
