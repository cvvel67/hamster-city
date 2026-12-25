class_name Sheet
extends Control
## Paper sheet that slides up from the bottom. Subclasses fill `body` in `build` and register
## `live` callbacks for numbers that move; the town above stays visible and touchable.

signal closing

const WIDTH := 1000.0                  # beside the town in wide windows

var ui: GameUi
var city: City
var arg: Variant
var share := 0.52                      # most of the screen height the sheet may take
var title := ""
var pic := ""
var tabs: Array = []                   # [id, icon or glyph, caption]
var tab := ""
var panel: PanelContainer
var head: HBoxContainer
var tab_row: HBoxContainer
var scroll: ScrollContainer
var body: VBoxContainer
var foot: VBoxContainer                # stays put below the scrolling part
var spots := {}                        # named controls the guide can point at
var _tab_spots := {}
var _live: Array[Callable] = []
var _wait := 0.0
var _shut := false
var _title: Label


## Subclasses set title, share and tabs here.
func prepare() -> void:
	pass


func build() -> void:
	pass


func on_event(_kind: String, _d: Dictionary) -> void:
	pass


func start(owner_ui: GameUi, a: Variant) -> void:
	ui = owner_ui
	city = Game.city
	arg = a
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	prepare()
	if tab == "" and tabs.size() > 0:
		tab = tabs[0][0]
	panel = PanelContainer.new()
	var box := StitchBox.make(Ui.PAPER, Ui.PAPER_EDGE, Ui.THREAD, 64, 16)
	box.only_top = true
	box.shadow = 22
	box.content_margin_left = 40
	box.content_margin_right = 40
	box.content_margin_top = 34
	box.content_margin_bottom = 24 + ui.safe_bottom
	panel.add_theme_stylebox_override("panel", box)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	panel.offset_top = 0
	_stand()
	var all := Ui.col(18)
	panel.add_child(all)
	head = Ui.row(18)
	all.add_child(head)
	if pic != "":
		head.add_child(Ui.icon(pic, 92))
	_title = Ui.title(title)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.resized.connect(_fit_title)
	head.add_child(_title)
	var x := Btn.round(Ui.G_CLOSE, Ui.CREAM, 96)
	x.sound = "close"
	x.pressed.connect(ui.close)
	head.add_child(x)
	if tabs.size() > 0:
		tab_row = Ui.row(12)
		all.add_child(tab_row)
		_build_tabs()
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 14
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	body = Ui.col(18)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	foot = Ui.col(14)
	all.add_child(foot)
	body.minimum_size_changed.connect(_fit)
	foot.minimum_size_changed.connect(_fit)
	rebuild()
	_fit()
	panel.offset_transform_enabled = true
	panel.offset_transform_position = Vector2(0, 4000)
	_slide()


func _stand() -> void:
	if ui.wide:
		panel.anchor_left = 1.0
		panel.anchor_right = 1.0
		panel.offset_left = -WIDTH - 28.0
		panel.offset_right = -28.0
	else:
		Ui.column(panel, ui.root.size.x, 1240.0, 0.0)


## The window has a new shape.
func arrange() -> void:
	if not _shut:
		_stand()
		_fit()


func set_title(t: String) -> void:
	title = t
	if _title:
		_title.text = t
		_fit_title()


## Long names get smaller letters before they lose their end.
func _fit_title() -> void:
	var px := Ui.XL
	while px > 42 and Ui.bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > _title.size.x - 4.0:
		px -= 2
	if _title.get_theme_font_size("font_size") != px:
		_title.add_theme_font_size_override("font_size", px)


func _build_tabs() -> void:
	Ui.clear(tab_row)
	for t: Array in tabs:
		var on: bool = t[0] == tab
		var b := Btn.make("", Ui.ORANGE if on else Ui.CREAM, Ui.S, 18, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 104
		if String(t[1]) != "":
			if String(t[1]).length() == 1:
				b.sym(t[1], 44)
			else:
				b.pic(t[1], 62)
		if String(t[2]) != "":
			b.word(t[2], 32)
		b.sound = "tab"
		b.pressed.connect(func() -> void:
			if tab != t[0]:
				tab = t[0]
				_build_tabs()
				scroll.scroll_vertical = 0
				rebuild())
		tab_row.add_child(b)
		_tab_spots["tab:" + String(t[0])] = b


func rebuild() -> void:
	if _shut:
		return
	_live.clear()
	spots = _tab_spots.duplicate()
	Ui.clear(body)
	Ui.clear(foot)
	build()
	_run_live()
	_fit.call_deferred()


## Runs now and four times a second for as long as the present content is shown. A part of the content may not be
## exchanged by itself: `c` would go on with nodes that are gone, which stops the browser version. Use rebuild().
func live(c: Callable) -> void:
	_live.append(c)


func _run_live() -> void:
	for c in _live:
		c.call()


func _process(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0 and not _shut:
		_wait = 0.25
		_run_live()


func _fit() -> void:
	if scroll == null:
		return
	var screen := get_viewport_rect().size.y
	var fixed := head.get_combined_minimum_size().y + foot.get_combined_minimum_size().y + (tab_row.get_combined_minimum_size().y + 18 if tab_row else 0.0) + 130 + ui.safe_bottom
	# low windows give a sheet a larger part of their height
	var most := screen * 0.95 if ui.wide else maxf(screen * share, minf(screen * 0.74, 2280.0 * share))
	var room := maxf(most - fixed, 200.0)
	var want := body.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = minf(want, room)
	if not _shut:
		_measure.call_deferred()


func _measure() -> void:
	if panel and not _shut:
		ui.covered(panel.size.y / maxf(get_viewport_rect().size.y, 1.0))


func _slide() -> void:
	await get_tree().process_frame
	if _shut or not is_inside_tree():
		return
	panel.offset_transform_position = Vector2(0, panel.size.y + 60)
	create_tween().tween_property(panel, "offset_transform_position", Vector2.ZERO, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_measure()


func shut() -> void:
	if _shut:
		return
	_shut = true
	GameUi.numb(panel)
	closing.emit()
	var tw := create_tween()
	panel.offset_transform_enabled = true
	tw.tween_property(panel, "offset_transform_position", Vector2(0, panel.size.y + 60), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


# --- shared pieces -----------------------------------------------------------------------------

func section(text: String, g := "") -> Control:
	var r := Ui.row(10)
	if g != "":
		r.add_child(Ui.glyph(g, Ui.M, Ui.SOFT))
	r.add_child(Ui.label(text, Ui.M, Ui.SOFT, true))
	body.add_child(r)
	return r


## Price tag that turns red while something is missing. Refreshes itself.
func price(cost: Dictionary, size := Ui.M) -> HBoxContainer:
	var h := Ui.row(18)
	for k: String in ["seeds", "acorns", "ideas"]:
		if cost.has(k) and float(cost[k]) > 0.0:
			_price_bit(h, k, float(cost[k]), size)
	for k: String in cost:
		if Defs.good_index.has(k):
			_price_bit(h, k, float(cost[k]), size)
	return h


func _price_bit(h: HBoxContainer, k: String, v: float, size: int) -> void:
	var a := Ui.amount(k, Loc.num(v), size)
	h.add_child(a)
	var l: Label = a.get_child(1)
	live(func() -> void:
		if is_instance_valid(l):
			l.add_theme_color_override("font_color", Ui.INK if city.amount(k) + 0.001 >= v else Ui.RED))
