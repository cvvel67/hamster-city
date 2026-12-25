extends Sheet
## The wardrobe. One hamster stands model in front of the camera and every piece can be tried on
## before the town owns it. arg = resident id or [resident id, piece to begin with].

const TABS := [["hat", "wear_top"], ["side", "wear_bow"], ["face", "wear_glasses"], ["neck", "wear_scarf"], ["back", "wear_backpack"], ["dye", "paint"]]
const ON := Color("e3efcb")
const TRIAL := Color("fbe7b4")

var r: Resident
var trial := ""                       # tried on, but not in the wardrobe yet
var _before := []


func prepare() -> void:
	r = city.pop.by_id(int(arg[0] if arg is Array else arg))
	title = Loc.t("wear.title", [r.name])
	share = 0.56
	for t: Array in TABS:
		tabs.append([t[0], t[1], ""])
	if arg is Array:
		tab = Defs.wear_of[arg[1]].slot
		if not city.wardrobe.owned(arg[1]):
			trial = arg[1]
	_stage()


## The hamster comes out, stops and looks at the player, the camera leans in.
func _stage() -> void:
	var a := _agent()
	if a == null:
		return
	var rig := ui.view.rig
	_before = [rig.t_dist, rig.t_yaw]
	ui.view.crowd.brain.model(a, true)
	rig.follow = Callable()
	rig.closest = 5.0
	rig.t_yaw = rig.yaw + ui.view.sight.turn(a.pos, rig.yaw, 0.42)
	_before.append(rig.t_yaw)
	a.want_yaw = rig.t_yaw + 0.25
	rig.fly_to(a.pos + Vector3(0, 0.45, 0), 5.8)
	ui.view.crowd.spotlight = a.pos


func shut() -> void:
	if not _shut:
		var a := _agent()
		if a:
			ui.view.crowd.brain.model(a, false)
		ui.view.crowd.restyle(r.id)
		ui.view.crowd.spotlight = Vector3.INF
		var rig := ui.view.rig
		rig.closest = CameraRig.MIN_DIST
		if _before.size() == 3:
			if is_equal_approx(rig.t_yaw, _before[2]):
				rig.t_yaw = _before[1]
			if rig.t_dist < 12.0:
				rig.t_dist = clampf(_before[0], 15.0, 40.0)
	super()


func _agent() -> Agent:
	return ui.view.crowd.by_rid.get(r.id)


## Puts the piece that is only being tried on over the real clothes.
func _show() -> void:
	var crowd := ui.view.crowd
	crowd.restyle(r.id)
	var a := _agent()
	if a == null or trial == "":
		return
	var slot: String = Defs.wear_of[trial].slot
	if slot == "hat":
		a.hat = crowd.gear(trial)
		return
	a.extras.clear()
	for w in r.wear:
		if not Defs.wear_of.has(w) or Defs.wear_of[w].slot != slot:
			a.extras.append(crowd.gear(w))
	a.extras.append(crowd.gear(trial))


func build() -> void:
	live(_show)
	if tab == "dye":
		_dye()
	else:
		_pieces()
	_buttons()


func _pieces() -> void:
	var own := 0
	var list := Defs.wear.filter(func(w: Dictionary) -> bool: return w.slot == tab)
	for w: Dictionary in list:
		if city.wardrobe.owned(w.id):
			own += 1
	body.add_child(Ui.row(12, [Ui.wide(Ui.label(Loc.t("wear." + tab), 38, Ui.INK, true)), Ui.label(Loc.t("wear.owned", [own, list.size()]), 32, Ui.SOFT, true)]))
	var g := Ui.grid(4, 14)
	body.add_child(g)
	var now := city.wardrobe.worn(r, tab)
	if tab == "hat":
		var b: Building = city.by_id.get(r.job)
		var h: String = b.def.get("hat", "") if b else ""
		g.add_child(_plain("wear_" + h if h != "" else Ui.G_PERSON, "wear.work", now == "" and trial == "", func() -> void: city.wardrobe.take_off(r, "hat")))
		g.add_child(_plain(Ui.G_CLOSE, "wear.bare", now == Wardrobe.BARE and trial == "", func() -> void: city.wardrobe.bare(r)))
	else:
		g.add_child(_plain(Ui.G_CLOSE, "wear.none", now == "" and trial == "", func() -> void: city.wardrobe.take_off(r, tab)))
	# what hangs ready comes first, then whatever can be bought soonest
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _order(x) < _order(y))
	for w: Dictionary in list:
		g.add_child(_piece(w))
	var t := Ui.para(Loc.t("wear.once"), 29)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(t)


func _order(w: Dictionary) -> int:
	return Defs.wear.find(w) + (0 if city.wardrobe.owned(w.id) else (1000 if w.has("from") else 100))


func _tile(on: bool, tone: Color, then: Callable) -> Array:
	var x := Btn.make("", tone, 26, 6, 10)
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.custom_minimum_size.y = 236
	x.sound = ""
	x.pressed.connect(then)
	var v := Ui.col(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.box.add_child(v)
	if on:
		var c := Ui.outline(Ui.glyph(Ui.G_CHECK, 40, Ui.GREEN), Ui.WHITE, 10)
		c.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		c.offset_left = -52
		c.offset_right = -10
		c.offset_top = 4
		x.add_child(c)
	return [x, v]


func _caption(text: String) -> Label:
	var l := Ui.label(text, 25, Ui.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _plain(pic_: String, key: String, on: bool, then: Callable) -> Btn:
	var t := _tile(on, ON if on else Ui.WHITE, func() -> void:
		trial = ""
		then.call()
		_glad()
		rebuild())
	if pic_.length() > 1:
		t[1].add_child(Ui.icon(pic_, 124))
	else:
		var g := Ui.glyph(pic_, 76, Ui.THREAD)
		g.custom_minimum_size.y = 124
		t[1].add_child(g)
	t[1].add_child(_caption(Loc.t(key)))
	return t[0]


func _piece(w: Dictionary) -> Btn:
	var id: String = w.id
	var st := city.wardrobe.state(id)
	var on := trial == "" and city.wardrobe.wears(r, id)
	var t := _tile(on, ON if on else (TRIAL if trial == id else Ui.WHITE), func() -> void: _choose(id))
	var v: VBoxContainer = t[1]
	var i := Ui.icon("wear_" + id, 124)
	if st in ["level", "from"]:
		i.modulate = Color(1, 1, 1, 0.42)
	v.add_child(i)
	v.add_child(_caption(Loc.t("wear." + id)))
	if st in ["cost", "buy"]:
		var h := Ui.row(6)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for k: String in w.cost:
			h.add_child(Ui.amount(k, Loc.num(w.cost[k]), 25, 36, Ui.INK if city.amount(k) >= float(w.cost[k]) else Ui.RED))
		v.add_child(h)
	elif st == "level":
		var h := Ui.row(4, [Ui.glyph(Ui.G_LOCK, 25, Ui.SOFT), Ui.label(str(int(w.level)), 27, Ui.SOFT, true)])
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
	elif st == "from":
		v.add_child(Ui.glyph(Ui.G_LOCK, 25, Ui.SOFT))
	if r.wish.get("kind", "") == "wear" and r.wish.of == id:
		var s := Ui.icon("heart", 52)
		s.position = Vector2(10, 6)
		t[0].add_child(s)
	spots["wear:" + id] = t[0]
	return t[0]


func _choose(id: String) -> void:
	if not city.wardrobe.owned(id):
		Audio.tap("tab")
		trial = "" if trial == id else id
	else:
		trial = ""
		if city.wardrobe.wears(r, id):
			city.wardrobe.take_off(r, Defs.wear_of[id].slot)
		else:
			city.wardrobe.put_on(r, id)
	_glad()
	rebuild()


## The model is pleased with every new look.
func _glad() -> void:
	var a := _agent()
	if a:
		ui.view.crowd.brain.delight(a)


func _dye() -> void:
	body.add_child(Ui.para(Loc.t("wear.dye.d"), 33))
	var g := Ui.grid(6, 20)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(g)
	for i in Face.DYE.size():
		var b := Blob.new()
		b.tone = Face.DYE[i]
		b.on = r.cloth == i
		b.pressed.connect(func() -> void:
			city.wardrobe.dye(r, i)
			_glad()
			rebuild())
		g.add_child(b)


func _buttons() -> void:
	if trial == "":
		var h := Ui.row(16)
		var d := Btn.make("", Ui.CREAM, 40, 30, 20)
		d.pic("toy_dice", 58)
		d.word(Loc.t("people.dice"), 40)
		d.sound = ""
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.pressed.connect(_shuffle)
		h.add_child(d)
		var ok := Btn.make(Loc.t("wear.done"), Ui.GREEN, 42, 30, 20)
		ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ok.pressed.connect(func() -> void: ui.show_resident(r))
		h.add_child(ok)
		foot.add_child(h)
		return
	var w: Dictionary = Defs.wear_of[trial]
	var st := city.wardrobe.state(trial)
	if st == "from":
		foot.add_child(_note(Loc.t("wear.from", [Loc.t("b." + w.from)])))
		return
	if st == "level":
		foot.add_child(_note(Loc.t("coats.level", [int(w.level)])))
		return
	var go := Btn.make("", Ui.ORANGE, 42, 34, 20)
	go.sound = ""
	go.word(Loc.t("wear.buy"), 42)
	for k: String in w.cost:
		go.box.add_child(Ui.amount(k, Loc.num(w.cost[k]), 40, 58, Ui.WHITE))
	live(func() -> void: go.off(not city.has(w.cost)))
	go.pressed.connect(func() -> void:
		var id := trial
		if city.wardrobe.buy(id):
			trial = ""
			city.wardrobe.put_on(r, id)
			_glad()
			rebuild())
	spots["wear.buy"] = go
	foot.add_child(go)


func _note(text: String) -> Control:
	var l := Ui.para(text, 34, Ui.INK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A surprise out of everything that hangs in the wardrobe.
func _shuffle() -> void:
	var w := city.wardrobe
	for slot: String in Wardrobe.SLOTS:
		var have := Defs.wear.filter(func(x: Dictionary) -> bool: return x.slot == slot and w.owned(x.id))
		if have.size() > 0 and randf() < {"hat": 0.85, "neck": 0.6}.get(slot, 0.4):
			w.put_on(r, have[randi() % have.size()].id)
		else:
			w.take_off(r, slot)
	w.dye(r, randi() % Face.DYE.size())
	_glad()
	rebuild()


func on_event(kind: String, _d: Dictionary) -> void:
	if kind == "granted":
		rebuild()


## A drop of dye with a running stitch around the chosen one.
class Blob extends BaseButton:
	var tone := Color.WHITE
	var on := false

	func _init() -> void:
		custom_minimum_size = Vector2(136, 136)
		mouse_filter = Control.MOUSE_FILTER_PASS
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var c := size * 0.5
		if on:
			draw_circle(c, 66, Ui.WHITE, true, -1, true)
			for i in 16:
				draw_arc(c, 60, TAU * i / 16.0, TAU * (i + 0.55) / 16.0, 4, Ui.INK, 5, true)
		draw_circle(c + Vector2(0, 5), 48, Ui.darker(tone), true, -1, true)
		draw_circle(c, 48, tone, true, -1, true)
