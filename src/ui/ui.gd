class_name Ui
extends RefCounted
## Look of the interface: palette, type, icons and small factories. Paper cards, fabric buttons, thread.

const INK := Color("4a3428")
const SOFT := Color("8f745e")
const PAPER := Color("fff4dc")
const PAPER_LOW := Color("f7e7c6")
const PAPER_EDGE := Color("e6cf9f")
const THREAD := Color("dcc18c")
const WHITE := Color("fffaf0")
const ORANGE := Color("f08a3c")
const GREEN := Color("7aa94a")
const TEAL := Color("4aa79a")
const RED := Color("dc5b4c")
const GOLD := Color("f2b23c")
const BLUE := Color("5b93c4")
const PLUM := Color("8d6ba8")
const CREAM := Color("fff6e0")
const GREY := Color("cbbda6")

const S := 30                     # small text
const M := 36                     # body
const L := 44                     # emphasis
const XL := 58                    # titles
const XXL := 92

# symbols in the Pestka typeface
const G_CLOSE := "\uE000"
const G_TURN := "\uE001"
const G_MOVE := "\uE002"
const G_TRASH := "\uE003"
const G_GEAR := "\uE004"
const G_BACK := "\uE005"
const G_NEXT := "\uE006"
const G_UP := "\uE007"
const G_DOWN := "\uE008"
const G_PAUSE := "\uE009"
const G_PLAY := "\uE00A"
const G_CAMERA := "\uE00B"
const G_MUSIC := "\uE00C"
const G_SOUND := "\uE00D"
const G_PERSON := "\uE00E"
const G_INFO := "\uE00F"
const G_PAVE := "\uE010"
const G_PIN := "\uE011"
const G_TIME := "\uE012"
const G_BOOST := "\uE013"
const G_BED := "\uE014"
const G_MOOD := "\uE015"
const G_SWAP := "\uE016"
const G_HEART := "\uE017"
const G_UPGRADE := "\uE018"
const G_ROUTE := "\uE019"
const G_NEAR := "\uE01A"
const G_LANG := "\uE01B"
const G_MOON := "\uE01C"
const G_LOCK := "\uE01D"
const G_STORE := "\uE01E"
const G_DAY := "\uE01F"
const G_STAR := "\uE020"
const G_BOOK := "\uE021"
const G_EYE := "\uE022"
const G_CHECK := "✓"

static var bold: FontVariation
static var medium: FontVariation
static var _atlas: Array[Texture2D] = []
static var _index := {}
static var _cache := {}
static var theme: Theme


static func setup() -> void:
	if theme:
		return
	bold = FontVariation.new()
	bold.base_font = load("res://assets/fonts/Pestka-Bold.ttf")
	medium = FontVariation.new()
	medium.base_font = load("res://assets/fonts/Pestka-Medium.ttf")
	medium.spacing_top = -2
	_atlas = [load("res://assets/icons/items.png"), load("res://assets/icons/buildings.png"), load("res://assets/icons/wear.png"), load("res://assets/icons/feasts.png"), load("res://assets/icons/works.png")]
	_index = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	theme = Theme.new()
	theme.default_font = medium
	theme.default_font_size = M
	theme.set_color("font_color", "Label", INK)
	theme.set_constant("line_spacing", "Label", -2)
	for st: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(st, "VScrollBar", StyleBoxEmpty.new())
		theme.set_stylebox(st, "HScrollBar", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	theme.set_constant("separation", "HBoxContainer", 14)
	theme.set_constant("separation", "VBoxContainer", 14)
	for st: String in ["normal", "focus", "read_only"]:
		var b := flat(PAPER_LOW, 30, PAPER_EDGE, 4)
		b.content_margin_left = 30
		b.content_margin_right = 30
		b.content_margin_top = 18
		b.content_margin_bottom = 18
		theme.set_stylebox(st, "LineEdit", b)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("caret_color", "LineEdit", ORANGE)
	theme.set_color("font_placeholder_color", "LineEdit", SOFT)


const ALIAS := {"acorns": "acorn", "ideas": "idea"}


static func has_icon(n: String) -> bool:
	return _index.has(ALIAS.get(n, n))


static func tex(n: String) -> Texture2D:
	if not _cache.has(n):
		var e: Variant = _index.get(ALIAS.get(n, n))
		if e == null:
			push_warning("No icon " + n)
			e = _index["gift"]
		var a := AtlasTexture.new()
		a.atlas = _atlas[int(e[0])]
		a.region = Rect2(e[1], e[2], e[3], e[3])
		a.filter_clip = true
		_cache[n] = a
	return _cache[n]


static func icon(n: String, size := 64.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(n)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return t


static func building_icon(type: String, level := 1) -> String:
	return "b_%s_%d" % [type, Defs.tier(type, level)]


static func label(text: String, size := M, color := INK, strong := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if strong:
		l.add_theme_font_override("font", bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func title(text: String, size := XL) -> Label:
	return label(text, size, INK, true)


## Text that wraps to the available width.
static func para(text: String, size := M, color := SOFT) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func glyph(g: String, size := M, color := INK) -> Label:
	var l := label(g, size, color, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func outline(l: Label, color := WHITE, px := 12) -> Label:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", px)
	return l


static func flat(c: Color, r := 36, edge := Color.TRANSPARENT, w := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.corner_detail = 10
	if w > 0:
		s.border_color = edge
		s.set_border_width_all(w)
	return s


static func margins(s: StyleBox, x: float, y: float) -> StyleBox:
	s.content_margin_left = x
	s.content_margin_right = x
	s.content_margin_top = y
	s.content_margin_bottom = y
	return s


static func paper(padding := 34.0, r := 48.0, low := false) -> PanelContainer:
	var p := PanelContainer.new()
	var b := StitchBox.make(PAPER_LOW if low else PAPER, PAPER_EDGE, THREAD, r)
	b.pad(padding, padding * 0.85)
	p.add_theme_stylebox_override("panel", b)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


## Quiet inset card for list rows.
static func card(padding := 22.0, color := PAPER_LOW, r := 32) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", margins(flat(color, r), padding, padding * 0.75))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func row(gap := 14, items: Array = []) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: Control in items:
		h.add_child(i)
	return h


static func col(gap := 12, items: Array = []) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: Control in items:
		v.add_child(i)
	return v


static func grid(columns: int, gap := 16) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


## A bar at the bottom keeps the width of a phone in the middle of wide windows.
static func column(c: Control, room: float, most := 1080.0, side := 24.0) -> void:
	var w := minf(room, most) - side * 2.0
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.offset_left = -w * 0.5
	c.offset_right = w * 0.5


static func wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


static func space(w := 0.0, h := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func spring() -> Control:
	return wide(space())


## Icon plus number, e.g. a price or a stock figure.
static func amount(id: String, text: String, size := M, px := 0.0, color := INK) -> HBoxContainer:
	var h := row(6, [icon(id, px if px > 0.0 else size * 1.45), label(text, size, color, true)])
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h


static func chip(g: String, text: String, color := PAPER_LOW, ink := INK, size := S) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", margins(flat(color, 26), 18, 7))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := row(8)
	if g != "":
		h.add_child(icon(g, size * 1.35) if g.length() > 1 else glyph(g, size, ink))
	h.add_child(label(text, size, ink, true))
	p.add_child(h)
	return p


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## A box that stands on its own keeps the size of its emptied state when the new contents happen to be exactly as
## big as the old ones. Call this after filling it again.
static func refit(c: Control) -> void:
	if c.visible:
		c.visible = false
		c.visible = true


static func darker(c: Color) -> Color:
	var d := c.darkened(0.24)
	d.h = fposmod(d.h - 0.012, 1.0)
	return d


## Pops a control in with a small overshoot, independent of container layout.
static func pop(c: Control, from := 0.7, time := 0.32) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	c.offset_transform_scale = Vector2.ONE * from
	c.create_tween().tween_property(c, "offset_transform_scale", Vector2.ONE, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
