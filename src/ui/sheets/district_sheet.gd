extends Sheet
## One region and its character: choosing a gate, watching the district fill up with what suits it,
## and tidying the town, because everything that is missing can be brought here with one tap.

const HERE := Color("e3efcb")
const HALF := Color("fff0c2")
const CHOSEN := Color("fbe0b0")
const TINT := {"craft": Color("fad9cf"), "garden": Color("e3efcb"), "trade": Color("fde3c2"), "play": Color("d9e9f4"), "quiet": Color("ece2f5")}

var region := ""
var pick := ""
var changing := false
var order: Array[String] = []         # characters, the best match for this place first


func prepare() -> void:
	region = arg if arg is String else "polana"
	pick = city.districts.theme(region)
	share = 0.66
	if pick == "":
		pick = city.districts.best(region)
	for t: Dictionary in Defs.districts:
		order.append(t.id)
	order.sort_custom(func(a: String, b: String) -> bool:
		var x := city.districts.points(region, a)
		var y := city.districts.points(region, b)
		return x > y or x == y and a < b)
	pic = "r_" + region
	title = _name()
	for m in ui.view.world.map.regions:
		if m.id == region:
			var to := ui.view.gates.center(region) if city.s.districts.has(region) else Vector3(m.cx, ui.view.world.map.height_of(Vector2i(int(m.cx), int(m.cz))), m.cz)
			ui._home_view = []
			ui.view.rig.fly_to(to, clampf(ui.view.rig.t_dist, 18.0, 30.0))


func _name() -> String:
	return Loc.t("gate." + city.districts.theme(region)) if city.s.districts.has(region) and not changing else Loc.t("reg." + region)


func build() -> void:
	set_title(_name())
	if city.s.districts.has(region) and not changing:
		_stands()
	else:
		_choose()


# --- choosing a character --------------------------------------------------------------------------------

func _choose() -> void:
	body.add_child(Ui.para(Loc.t("gate.intro", [Districts.GROWN_AT]), 34))
	var top := city.districts.best(region)
	for id in order:
		body.add_child(_offer(Defs.district_of[id], id == top))
	var now := city.districts.theme(region)
	var cost := city.districts.price(region)
	var go := Btn.make("", Ui.GREEN, 46, 40, 24)
	go.sound = ""
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spots["go"] = go
	var line := Ui.row(16)
	if now != "":
		var back := Btn.round(Ui.G_BACK, Ui.CREAM, 112)
		back.pressed.connect(func() -> void:
			changing = false
			pick = now
			rebuild())
		line.add_child(back)
	line.add_child(go)
	if now == pick:
		go.word(Loc.t("gate.same"), 42)
		go.off(true)
	else:
		foot.add_child(price(cost, 40))
		go.word(Loc.t("gate.put" if now == "" else "gate.change"), 46)
		live(func() -> void: go.off(not city.has(cost)))
	go.pressed.connect(func() -> void:
		if now == "":
			ui.place(ui.placer.gate.bind(region, pick))
		elif city.districts.turn_into(region, pick):
			changing = false
			rebuild())
	foot.add_child(line)


func _offer(t: Dictionary, best: bool) -> Control:
	var on: bool = t.id == pick
	var b := Btn.make("", CHOSEN if on else Ui.WHITE, 32, 20, 12)
	b.sound = "tab"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 190
	b.box.alignment = BoxContainer.ALIGNMENT_BEGIN
	b.box.offset_left = 18
	b.box.offset_right = -22
	b.box.add_theme_constant_override("separation", 18)
	b.box.add_child(Ui.icon("gate_" + t.id, 164))
	var v := Ui.col(5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Ui.label(Loc.t("gate." + t.id), 37, Ui.INK, true))
	v.add_child(Ui.para(Loc.t("gate.%s.s" % t.id), 29))
	b.box.add_child(v)
	var n := city.districts.points(region, t.id)
	var c := Ui.col(4)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.custom_minimum_size.x = 150
	var l := Ui.label("%d/%d" % [n, Districts.MOST], 40, Ui.GREEN.darkened(0.2) if n > 0 else Ui.SOFT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	if best and n > 0:
		var s := Ui.label(Loc.t("gate.best"), 26, Ui.ORANGE.darkened(0.15), true)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size.x = 150
		s.add_theme_constant_override("line_spacing", -6)
		c.add_child(s)
	b.box.add_child(c)
	b.pressed.connect(func() -> void:
		pick = t.id
		rebuild())
	spots["pick:" + t.id] = b
	return b


# --- a gate that stands ----------------------------------------------------------------------------------

func _stands() -> void:
	var d := city.districts
	var t: Dictionary = Defs.district_of[d.theme(region)]
	var n := d.score(region)
	var c := Ui.card(20, TINT[t.id], 44)
	body.add_child(c)
	var h := Ui.row(20)
	c.add_child(h)
	h.add_child(Ui.icon("gate_" + t.id, 250))
	var v := Ui.col(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	for e: String in effects(t, n, d.stage(region)):
		v.add_child(Ui.row(10, [Ui.glyph(Ui.G_UP, 32, Ui.GREEN.darkened(0.1)), Ui.wide(Ui.para(e, 32, Ui.INK))]))
	var bar := Marks.new()
	bar.value = n
	bar.tint = Color(t.tone)
	v.add_child(bar)
	var k := d.stage(region)
	v.add_child(Ui.para(Loc.t("gate.full") if k == 3 else Loc.t("gate.next%d" % (k + 1), [Districts.STAGES[k]]), 29))
	var said := Ui.para(Loc.t("gate.%s.d" % t.id), 33)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(said)
	section(Loc.t("gate.houses", [Districts.GROWN_AT]))
	body.add_child(_kinds(t.fits, true))
	section(Loc.t("gate.things"))
	body.add_child(_kinds(t.decor, false))
	var low := Ui.row(14)
	for e: Array in [["gear_brush", "gate.paint", func() -> void: ui.open("paint", region)], [Ui.G_MOVE, "bld.move", func() -> void: ui.place(ui.placer.move_gate.bind(region))], [Ui.G_SWAP, "gate.swap", func() -> void:
			changing = true
			scroll.scroll_vertical = 0
			rebuild()]]:
		var b := Btn.make("", Ui.CREAM, 33, 14, 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if String(e[0]).length() == 1:
			b.sym(e[0], 40)
		else:
			b.pic(e[0], 52)
		b.word(Loc.t(e[1]), 33)
		b.pressed.connect(e[2])
		spots[e[1]] = b
		low.add_child(b)
	foot.add_child(low)


## What a district gives with n points, in words.
static func effects(t: Dictionary, n: int, stage: int) -> Array[String]:
	var out: Array[String] = [Loc.t("gate.%s.1" % t.id, [roundi(float(t.each) * n * 100.0)]), Cards.fx_text(t.effect, float(t.value) * n)]
	if t.has("beds") and int(t.beds[stage - 1]) > 0:
		out.append(Loc.t("gate.beds", [int(t.beds[stage - 1])]))
	return out


func _kinds(list: Array, house: bool) -> Control:
	var g := Ui.grid(6, 12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var here: Dictionary = city.districts.have.get(region, {})
	var ids := list.duplicate()
	ids.sort_custom(func(a: String, b: String) -> bool: return _rank(a, house, here) < _rank(b, house, here))
	for id: String in ids:
		if not house and not here.has(id) and not city.decor_open(Defs.decor_of[id]) and _rank(id, house, here) > 200:
			continue                        # keepsakes of guests and feasts stay a surprise
		g.add_child(_kind(id, house, here.has(id)))
	return g


## First what stands here, then what can be had now, then the rest by level.
func _rank(id: String, house: bool, here: Dictionary) -> int:
	if here.has(id):
		return 0
	if house:
		return 1 + Defs.unlock_level(id)
	var d: Dictionary = Defs.decor_of[id]
	if city.decor_open(d):
		return 1
	return 300 if d.has("guest") or d.has("feast") else 1 + int(d.level)


func _kind(id: String, house: bool, here: bool) -> Control:
	var known: bool = city.s.level >= Defs.unlock_level(id) if house else city.decor_open(Defs.decor_of[id])
	var full: bool = here and (not house or city.districts.have[region][id] >= Districts.GROWN)
	var b := Btn.make("", HERE if full else (HALF if here else (Ui.WHITE if known else Ui.PAPER_LOW)), 30, 4, 6)
	b.custom_minimum_size = Vector2(146, 168)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var i := Ui.icon(Ui.building_icon(id, 1) if house else "decor_" + id, 104)
	i.modulate = Color.WHITE if here else (Color(1, 1, 1, 0.72) if known else Color(0.45, 0.36, 0.28, 0.42))
	var v := Ui.col(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(i)
	var l: Label
	if full:
		l = Ui.glyph(Ui.G_CHECK, 32, Ui.GREEN.darkened(0.15))
	elif here:
		l = Ui.label("%s%d/%d" % [Ui.G_UPGRADE, _tallest(id).level, Districts.grown_at(id)], 30, Ui.ORANGE.darkened(0.12), true)
	elif known:
		l = Ui.label("+%d" % (Districts.HOUSE if house else Districts.THING), 31, Ui.ORANGE.darkened(0.12), true)
	else:
		l = Ui.label(Ui.G_LOCK + str(Defs.unlock_level(id) if house else int(Defs.decor_of[id].level)), 28, Ui.SOFT, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	b.box.add_child(v)
	b.sound = "" if not here else "tap"
	b.pressed.connect(func() -> void:
		if here and house:
			ui.show_building(_tallest(id))
		elif here:
			Audio.tap()
		elif not known:
			Audio.play("error", -6.0)
			ui.toast(Loc.t("toast.soon", [Defs.unlock_level(id) if house else int(Defs.decor_of[id].level)]), Ui.building_icon(id) if house else "decor_" + id)
		elif house:
			_bring(id)
		else:
			ui.place(ui.placer.decorate.bind(id, _middle())))
	spots["kind:" + id] = b
	return b


## The building of a kind that counts here: the one with the highest level.
func _tallest(id: String) -> Building:
	var best: Building = null
	for b in city.s.buildings:
		if b.type == id and b.active() and city.districts.region_of(b) == region and (best == null or b.level > best.level):
			best = b
	return best


func _middle() -> Vector2i:
	for m in ui.view.world.map.regions:
		if m.id == region:
			return Vector2i(int(m.cx), int(m.cz))
	return Vector2i(48, 48)


## A missing building is put up here, or the copy that is needed least elsewhere moves in.
func _bring(id: String) -> void:
	var why := city.can_build(id)
	if why in ["", "cost"]:
		ui.place(ui.placer.build.bind(id, _middle()))
		return
	var b := spare(city, id, region)
	if b:
		ui.place(ui.placer.move.bind(b, _middle()))
		return
	Audio.play("error", -6.0)
	ui.toast(Loc.t("why." + (why if Loc.has("why." + why) else "terrain")), Ui.building_icon(id))


## Copy of a building in another region that can come over without spoiling a district there.
static func spare(c: City, id: String, to: String) -> Building:
	if Defs.building[id].region != "" and Defs.building[id].region != to or Defs.building[id].get("fixed", false) or not Defs.spot(id).is_empty():
		return null
	var best: Building = null
	var top := INF
	for b in c.s.buildings:
		if b.type != id or b.phase != Building.Phase.READY or c.districts.region_of(b) == to:
			continue
		var r := c.districts.region_of(b)
		var t: Dictionary = Defs.district_of.get(c.districts.theme(r), {})
		var needed: bool = not t.is_empty() and id in t.fits
		var twins := c.s.buildings.filter(func(o: Building) -> bool: return o.type == id and c.districts.region_of(o) == r).size()
		var v := b.level + (0.0 if not needed else (20.0 if twins > 1 else 100.0))
		if v < top:
			top = v
			best = b
	return best


func on_event(kind: String, d: Dictionary) -> void:
	if kind in ["gate", "gate_grows", "level", "decor", "decor_removed", "built", "upgraded", "moved", "removed"] and city.s.districts.has(region):
		if kind == "gate":
			pick = city.districts.theme(region)
		(func() -> void:
			if not _shut:
				rebuild()).call_deferred()


## Twelve beads on a string; the two larger ones are the stages of the gate.
class Marks extends Control:
	var value := 0
	var tint := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(300, 62)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var n := Districts.MOST
		var step := (size.x - 56.0) / (n - 1)
		var y := size.y * 0.5
		draw_line(Vector2(24, y), Vector2(size.x - 24, y), Ui.THREAD, 6.0, true)
		for i in n:
			var big := i + 1 in Districts.STAGES
			var p := Vector2(26 + step * i, y)
			var r := (23.0 if big else 15.0) * minf(1.0, step / 42.0)
			draw_circle(p + Vector2(0, 3), r + 5.0, Color("dfc692"), true, -1, true)
			draw_circle(p, r + 5.0, Ui.WHITE, true, -1, true)
			draw_circle(p, r, tint if i < value else Ui.PAPER_EDGE, true, -1, true)
			if big:
				var g: String = Ui.G_CHECK if i < value else Ui.G_STAR
				var fs := int(r * 1.35)
				var w := Ui.bold.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string(Ui.bold, p + Vector2(-w * 0.5, fs * 0.36), g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.WHITE)
