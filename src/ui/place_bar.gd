class_name PlaceBar
extends PanelContainer
## Controls for the ghost: what it costs, what the spot gives, turn, cancel, build.

var ui: GameUi
var placer: Placer
var _name: Label
var _info: VBoxContainer
var _ok: Btn
var _turn: Btn
var _styles: HBoxContainer
var _tw: Tween


func setup(u: GameUi, p: Placer) -> void:
	ui = u
	placer = p
	var b := StitchBox.make(Ui.PAPER, Ui.PAPER_EDGE, Ui.THREAD, 60, 14)
	b.pad(36, 28)
	b.shadow = 18
	add_theme_stylebox_override("panel", b)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 24
	offset_right = -24
	offset_bottom = -(ui.safe_bottom + 26)
	visible = false
	var v := Ui.col(18)
	add_child(v)
	_name = Ui.title("", 46)
	v.add_child(_name)
	_info = Ui.col(8)
	v.add_child(_info)
	_styles = Ui.row(14)
	v.add_child(_styles)
	var h := Ui.row(20)
	v.add_child(h)
	var no := Btn.round(Ui.G_CLOSE, Ui.CREAM, 128)
	no.sound = "close"
	no.pressed.connect(placer.cancel)
	h.add_child(no)
	_turn = Btn.round(Ui.G_TURN, Ui.CREAM, 128)
	_turn.sound = ""
	_turn.pressed.connect(placer.turn)
	h.add_child(_turn)
	_ok = Btn.make("", Ui.GREEN, 48, 40, 26)
	_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ok.sound = ""
	_ok.pressed.connect(placer.confirm)
	h.add_child(_ok)
	placer.changed.connect(refresh)


func arrange() -> void:
	Ui.column(self, ui.root.size.x)


func open() -> void:
	visible = true
	refresh()
	offset_transform_enabled = true
	offset_transform_position = Vector2(0, 700)
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "offset_transform_position", Vector2.ZERO, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func ok_button() -> Btn:
	return _ok if visible else null


func shut() -> void:
	if visible:
		if _tw:
			_tw.kill()
		_tw = create_tween()
		_tw.tween_property(self, "offset_transform_position", Vector2(0, size.y + 200), 0.18)
		_tw.tween_callback(hide)


func refresh() -> void:
	if not placer.active():
		return
	Ui.clear(_info)
	Ui.clear(_styles)
	Ui.clear(_ok.box)
	var city := Game.city
	var cost := {}
	var caption := Loc.t("place.build")
	_turn.visible = not placer.fixed()
	match placer.job:
		Placer.Job.BUILD:
			_name.text = Loc.t("b." + placer.type)
			cost = city.cost_of(placer.type, 1)
			_facts()
		Placer.Job.MOVE:
			_name.text = Loc.t("b." + placer.type)
			caption = Loc.t("place.here")
			_facts()
		Placer.Job.DECOR:
			_name.text = Loc.t("d." + placer.type)
			cost = city.decor_cost(placer.type)
			var got := Ui.row(8, [Ui.glyph(Ui.G_MOOD, 34, Ui.GREEN), Ui.label(Loc.t("place.beauty", [Loc.dec(Defs.decor_of[placer.type].beauty)]), 34, Ui.SOFT)])
			_info.add_child(got)
		Placer.Job.MOVE_DECOR:
			_name.text = Loc.t("d." + placer.type)
			caption = Loc.t("place.here")
		Placer.Job.GATE, Placer.Job.MOVE_GATE:
			_name.text = Loc.t("gate." + placer.type)
			if placer.job == Placer.Job.GATE:
				cost = city.districts.price()
				_info.add_child(Ui.para(Loc.t("gate.place", [Loc.t("reg." + placer.region)]), 34))
			else:
				caption = Loc.t("place.here")
		Placer.Job.PAVE:
			_name.text = Loc.t("place.pave")
			_info.add_child(Ui.para(Loc.t("place.pave.d", [Loc.num(4 + city.s.level)]), 34))
			caption = Loc.t("ui.done")
			_turn.visible = false
			for i: int in [1, 2, 0]:
				var b := Btn.make(Loc.t("d.pave%d" % i), Ui.ORANGE if placer.style == i else Ui.CREAM, 30, 16, 16)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.pressed.connect(func() -> void:
					placer.style = i
					refresh())
				_styles.add_child(b)
	_styles.visible = _styles.get_child_count() > 0
	if placer.why != "":
		_info.add_child(Ui.row(10, [Ui.glyph(Ui.G_CLOSE, 30, Ui.RED), Ui.label(Loc.t("why." + placer.why), 34, Ui.RED, true)]))
	var later := placer.later()
	var parts := cost.keys().filter(func(k: String) -> bool: return float(cost[k]) > 0.0)
	if later:
		# the button marks out a plot, so the price moves above it and shows what is still missing
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", 20)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k: String in parts:
			line.add_child(Ui.amount(k, Loc.num(cost[k]), 38, 54, Ui.RED if city.amount(k) + 0.001 < float(cost[k]) else Ui.INK))
		_info.add_child(line)
		_ok.sym(Ui.G_PIN, 46)
		_ok.word(Loc.t("plans.mark"), 42)
	elif parts.size() > 0:
		var small := parts.size() > 3      # four goods still have to fit on a phone
		for k: String in parts:
			var short := city.amount(k) + 0.001 < float(cost[k])
			_ok.box.add_child(Ui.amount(k, Loc.num(cost[k]), 34 if small else 42, 46 if small else 62, Color("ffe1d6") if short else Ui.WHITE))
	else:
		_ok.word(caption, 46)
		if cost.size() > 0:
			_ok.word("·  " + Loc.t("ui.free"), 42)
	_ok.recolor(Ui.GOLD if later else Ui.GREEN)
	if later and placer.why == "":
		_info.add_child(Ui.para(Loc.t("plans.place"), 33))
	_ok.off(placer.why != "" or (cost.size() > 0 and not city.has(cost) and not later))


func _facts() -> void:
	var city := Game.city
	var d: Dictionary = Defs.building[placer.type]
	var h := Ui.row(14)
	if d.has("out") or d.has("sell") or d.has("idea"):
		var v := placer.routes
		h.add_child(Ui.chip(Ui.G_ROUTE, Loc.pct(v), Color("e3efcb") if v > 0.93 else (Color("fbe7b4") if v > 0.8 else Color("f8d3c5")), Ui.INK, 34))
	if d.has("adj"):
		h.add_child(Ui.chip(Ui.G_NEAR, "+" + Loc.pct(placer.near), Color("e3efcb") if placer.near > 0.0 else Ui.PAPER_LOW, Ui.INK, 34))
		var like := Ui.row(2)
		for k: String in d.adj:
			if city.s.level >= Defs.unlock_level(k):
				like.add_child(Ui.icon(Ui.building_icon(k), 68))
		if like.get_child_count() > 0:
			h.add_child(Ui.label(Loc.t("place.likes"), 32, Ui.SOFT))
			h.add_child(like)
	if d.has("homes"):
		h.add_child(Ui.chip(Ui.G_BED, "+%d" % Defs.beds(placer.type, 1), Ui.PAPER_LOW, Ui.INK, 34))
	if d.has("store"):
		h.add_child(Ui.chip(Ui.G_STORE, "+%d" % int(d.store), Ui.PAPER_LOW, Ui.INK, 34))
	if d.has("fun"):
		h.add_child(Ui.chip(Ui.G_MOOD, "+%d" % int(d.fun), Ui.PAPER_LOW, Ui.INK, 34))
	if h.get_child_count() > 0:
		_info.add_child(h)
	if placer.job == Placer.Job.BUILD:
		_info.add_child(Ui.row(8, [Ui.glyph(Ui.G_TIME, 32, Ui.SOFT), Ui.label(Loc.time(city.time_of(placer.type, 1)), 34, Ui.SOFT)]))
