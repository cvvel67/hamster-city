class_name WorksPanel
extends RefCounted
## What the sheet of a building shows for the great works: tickets for the carousel, the map of the
## sky, the timetable of the railway and the trips of the balloon.

const ROSE := Color("fbdfe0")
const NIGHT := Color("dfe3f6")
const LEAF := Color("e3efcb")
const PICKED := Color("fbe7b4")


static func show(s: Sheet, b: Building) -> void:
	match b.type:
		"carousel":
			_ride(s)
		"observatory":
			_sky(s)
		"railway":
			_rail(s)
		"balloon":
			_trips(s)


static func _box(s: Sheet, tone: Color) -> VBoxContainer:
	var c := Ui.card(24, tone, 40)
	s.body.add_child(c)
	var v := Ui.col(16)
	c.add_child(v)
	return v


static func _head(v: VBoxContainer, text: String) -> void:
	var l := Ui.label(text, 38, Ui.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)


## Rebuilds the sheet as soon as the question is answered differently.
static func _watch(s: Sheet, state: Callable) -> void:
	var now: Variant = state.call()
	s.live(func() -> void:
		if state.call() != now:
			s.rebuild.call_deferred())


# --- carousel ---------------------------------------------------------------------------------------

static func _ride(s: Sheet) -> void:
	var w := s.city.works
	var v := _box(s, ROSE)
	var on := w.riding()
	var list := on if on.size() > 0 else w.pairs()
	_watch(s, func() -> Array: return [w.riding().size() > 0, w.wait() > 0.0, s.city.s.residents.size() >= 2])
	if list.is_empty():
		v.add_child(Ui.para(Loc.t("ride.nobody"), 34, Ui.INK))
		return
	_head(v, Loc.t("ride.title"))
	for p: Array in list:
		v.add_child(_pair(s, p))
	if on.size() > 0:
		var look := Btn.make("", Ui.TEAL, 42, 34, 20)
		look.sym(Ui.G_EYE, 46)
		look.word(Loc.t("ride.look"), 42)
		look.pressed.connect(func() -> void: s.ui.watch_ride())
		v.add_child(look)
		return
	if w.wait() > 0.0:
		var bar := Bar.make(0.0, Ui.GOLD, 46)
		v.add_child(bar)
		s.live(func() -> void:
			bar.value = 1.0 - w.wait() / Works.REST[maxi(w.stage("carousel"), 1) - 1]
			bar.caption = Loc.t("ride.wait", [Loc.time(maxf(w.wait(), 1.0))]))
		return
	var h := Ui.row(14)
	v.add_child(h)
	var mix := Btn.make("", Ui.WHITE, 36, 26, 20)
	mix.sym(Ui.G_SWAP, 42)
	mix.word(Loc.t("ride.mix", [list.size()]), 34)
	mix.pressed.connect(func() -> void:
		w.shuffle()
		s.rebuild())
	s.spots["mix"] = mix
	h.add_child(mix)
	var go := Btn.make("", Ui.ORANGE, 44, 30, 20)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.sym(Ui.G_MUSIC, 46)
	go.word(Loc.t("ride.go"), 44)
	go.sound = ""
	go.pressed.connect(func() -> void:
		if w.ride().is_empty():
			Audio.play("error", -4.0)
		else:
			s.ui.watch_ride())
	s.spots["ride"] = go
	h.add_child(go)


## Two faces with a thread between them that will be a little shorter tomorrow.
static func _pair(s: Sheet, p: Array) -> Control:
	var a := s.city.pop.by_id(int(p[0]))
	var b := s.city.pop.by_id(int(p[1]))
	var h := Ui.row(14)
	for i in 2:
		var r: Resident = [a, b][i]
		var x := Btn.round(Ui.G_PERSON, Ui.CREAM, 122)
		Ui.clear(x.box)
		x.box.add_child(Face.of(r, 104))
		x.pressed.connect(func() -> void: s.ui.show_resident(r))
		h.add_child(x)
		if i == 0:
			var v := Ui.col(4)
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var n := Ui.label(Loc.t("ride.pair", [GameUi.Ui_name(a), GameUi.Ui_name(b)]), 33, Ui.INK, true)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			n.add_theme_constant_override("line_spacing", -8)
			v.add_child(n)
			var g := Closer.new()
			g.before = float(p[2])
			g.after = float(p[3])
			g.best = bool(p[4])
			g.custom_minimum_size = Vector2(0, 40)
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(g)
			var will := float(p[3]) >= 0.999
			var t := Ui.label(Loc.t(("ride.best" if will else "ride.near") if p[4] else ("ride.friends" if will else ("ride.new" if float(p[2]) < 0.05 else "ride.close"))), 28, Ui.RED.darkened(0.12) if will else Ui.SOFT, will)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(t)
			h.add_child(v)
	return h


class Closer extends Control:
	var before := 0.0
	var after := 0.0
	var best := false
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var h := size.y
		var r := int(h * 0.5)
		draw_style_box(Ui.flat(Color("f3cfc9"), r), Rect2(Vector2.ZERO, size))
		var tone := Ui.PLUM if best else Ui.RED
		var beat := 0.35 + 0.20 * sin(_t * 4.0)
		draw_style_box(Ui.flat(Color(tone.lightened(0.35), 0.45 + beat), r), Rect2(0, 0, maxf(size.x * after, h), h))
		if before > 0.01:
			draw_style_box(Ui.flat(tone, r), Rect2(0, 0, maxf(size.x * before, h), h))


# --- observatory ----------------------------------------------------------------------------------------

static func _sky(s: Sheet) -> void:
	var w := s.city.works
	var v := _box(s, NIGHT)
	_watch(s, func() -> Array: return [w.tonight(), w.patron(), w.found().size()])
	if w.patron() != "":
		var h := Ui.row(20)
		var m := StarMap.Badge.new()
		m.star = Defs.star_of[w.patron()]
		m.custom_minimum_size = Vector2(170, 170)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(m)
		var x := Ui.col(2)
		x.alignment = BoxContainer.ALIGNMENT_CENTER
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.add_child(Ui.label(Loc.t("sky.patron"), 30, Ui.SOFT, true))
		x.add_child(Ui.label(Loc.t("star." + w.patron()), 42, Ui.INK, true))
		x.add_child(Ui.para(Cards.fx_text(Defs.star_of[w.patron()].effect, w.strength(w.patron())), 32, Ui.INK))
		h.add_child(x)
		v.add_child(h)
	else:
		v.add_child(Ui.para(Loc.t("sky.first"), 35, Ui.INK))
	var seen := Bar.make(w.found().size() / float(Defs.stars.size()), Ui.BLUE, 42)
	seen.caption = Loc.t("works.sky", [w.found().size(), Defs.stars.size()])
	v.add_child(seen)
	var go := Btn.make("", Ui.ORANGE if w.tonight() != "" else Ui.WHITE, 42, 34, 20)
	go.sym(Ui.G_STAR, 46)
	go.word(Loc.t("sky.new" if w.tonight() != "" else "sheet.sky"), 42)
	go.pressed.connect(func() -> void: s.ui.open("sky"))
	s.spots["sky"] = go
	v.add_child(go)


# --- railway --------------------------------------------------------------------------------------------------

static func _rail(s: Sheet) -> void:
	var w := s.city.works
	var v := _box(s, LEAF)
	_head(v, Loc.t("rail.ring" if w.closed() else "rail.route"))
	var m := Route.new()
	m.reach = w.reach()
	m.custom_minimum_size = Vector2(0, 330)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.train = func() -> float: return s.ui.view.works.rail.along()
	v.add_child(m)
	if not w.closed():
		v.add_child(Ui.para(Loc.t("rail.more"), 31))
	var go := Btn.make("", Ui.TEAL, 44, 34, 20)
	go.pic("v_train", 72)
	go.word(Loc.t("rail.board"), 44)
	go.sound = ""
	go.pressed.connect(func() -> void: s.ui.ride_train())
	s.spots["board"] = go
	v.add_child(go)
	s.section(Loc.t("rail.cargo"))
	var g := Ui.grid(3, 14)
	s.body.add_child(g)
	for k: String in Works.CARGO:
		var on := w.cargo() == k
		var x := Btn.make("", PICKED if on else Ui.WHITE, 30, 8, 12)
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.custom_minimum_size.y = 262
		var c := Ui.col(4)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var i := Ui.icon("v_" + k, 118)
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(i)
		var l := Ui.label(Loc.t("rail." + k), 33, Ui.INK, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		var t := Ui.para(Cards.fx_text(Works.CARGO[k][0], w.rail_value(k)), 27)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_constant_override("line_spacing", -7)
		c.add_child(t)
		x.box.add_child(c)
		x.sound = "tab"
		x.pressed.connect(func() -> void:
			w.set_cargo(k)
			s.rebuild())
		s.spots["cargo:" + k] = x
		g.add_child(x)


## The ring with its six stops, roughly where they lie in the garden.
class Route extends Control:
	const AT := {"klosz": Vector2(0.13, 0.10), "skalniak": Vector2(0.50, 0.04), "staw": Vector2(0.90, 0.16), "polana": Vector2(0.80, 0.94), "grzadka": Vector2(0.43, 1.0), "sad": Vector2(0.08, 0.86)}
	var reach := []
	var train := Callable()

	func _process(_dt: float) -> void:
		queue_redraw()

	func _pos(id: String) -> Vector2:
		return Vector2(76, 42) + AT[id] * (size - Vector2(152, 126))

	## Stretch of the ring between two neighbours, bent outwards a little.
	func _bend(a: String, b: String) -> PackedVector2Array:
		var p := _pos(a)
		var q := _pos(b)
		var m := (p + q) * 0.5
		var out := (m - size * Vector2(0.5, 0.45)).normalized() * 34.0
		var pts := PackedVector2Array()
		for i in 17:
			var k := i / 16.0
			pts.append(p.lerp(m + out, k).lerp((m + out).lerp(q, k), k))
		return pts

	func _draw() -> void:
		var ring: Array = Works.RING
		var n := ring.size()
		for i in n:
			var a: String = ring[i]
			var b: String = ring[(i + 1) % n]
			var pts := _bend(a, b)
			var open := reach.size() == n
			for j in reach.size() - 1:
				open = open or reach[j] == a and reach[j + 1] == b
			if open:
				draw_polyline(pts, Color("a7865c"), 13.0, true)
				draw_polyline(pts, Color("e9d3a4"), 5.0, true)
			else:
				for j in range(0, 16, 2):
					draw_line(pts[j], pts[j + 1], Color("b9c99a"), 5.0, true)
		for id: String in ring:
			var on := reach.has(id)
			var p := _pos(id)
			var r := 37.0 if id == "polana" else 32.0
			draw_circle(p, r, Ui.ORANGE if id == "polana" else (Ui.TEAL if on else Color("b9c99a")), true, -1, true)
			draw_circle(p, r - 6.0, Ui.WHITE if on else Color("eef4dd"), true, -1, true)
			draw_texture_rect(Ui.tex("r_" + id), Rect2(p - Vector2(24, 24), Vector2(48, 48)), false, Color(1, 1, 1, 1.0 if on else 0.35))
			var t := Loc.t("reg." + id)
			var w := Ui.bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
			var o := Vector2(clampf(p.x - w * 0.5, 4.0, size.x - w - 4.0), p.y + r + 27.0)
			draw_string_outline(Ui.bold, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 9, LEAF)
			draw_string(Ui.bold, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Ui.INK if on else Ui.SOFT)
		if train.is_valid():
			var u: float = train.call()
			if u >= 0.0:
				var i := int(u) % n
				var pts := _bend(ring[i], ring[(i + 1) % n])
				var k := (u - int(u)) * 16.0
				var p := pts[int(k)].lerp(pts[mini(int(k) + 1, 16)], k - int(k))
				draw_circle(p, 15.0, Ui.WHITE, true, -1, true)
				draw_circle(p, 11.0, Ui.RED, true, -1, true)


# --- balloon ------------------------------------------------------------------------------------------------------

static func _trips(s: Sheet) -> void:
	var st := s.city.stories
	var x: Dictionary = s.city.s.balloon
	_watch(s, func() -> Array: return [s.city.s.balloon.get("back", false), float(s.city.s.balloon.get("left", 0.0)) > 0.0])
	var v := _box(s, NIGHT)
	if x.get("back", false):
		_head(v, Loc.t("balloon.back"))
		var b := Btn.make("", Ui.GREEN, 46, 40, 24)
		b.pic("gift", 66)
		b.word(Loc.t("balloon.unload"), 46)
		b.pressed.connect(func() -> void:
			var at := b.global_position + b.size * 0.5
			var got := st.unload_balloon()
			if not got.is_empty():
				s.ui.fly("acorns", int(got.acorns), at)
				s.ui.fly("ideas", 6, at, 0.2)
				if is_instance_valid(s) and not s._shut:
					s.rebuild())
		s.spots["unload"] = b
		v.add_child(b)
		return
	if float(x.get("left", 0.0)) > 0.0:
		var all := float(Stories.TRIPS[int(x.trip)].hours) * 3600.0
		_head(v, Loc.t("balloon.away", [Loc.t("trip." + Stories.TRIPS[int(x.trip)].id)]))
		var bar := Bar.make(0.0, Ui.BLUE, 46)
		v.add_child(bar)
		s.live(func() -> void:
			var left := float(s.city.s.balloon.get("left", 0.0))
			bar.value = 1.0 - left / all
			bar.caption = Loc.time(maxf(left, 1.0)))
		return
	_head(v, Loc.t("balloon.choose"))
	for i in Stories.TRIPS.size():
		var t: Dictionary = Stories.TRIPS[i]
		var open := st.balloon_stage() > i
		var b := Btn.make("", Ui.WHITE, 38, 26, 16)
		b.box.alignment = BoxContainer.ALIGNMENT_BEGIN
		b.box.offset_left = 26
		b.box.offset_right = -26
		b.box.add_child(Ui.wide(Ui.col(0, [Ui.label(Loc.t("trip." + t.id), 38, Ui.INK if open else Ui.SOFT, true), Ui.label(Loc.time(t.hours * 3600.0), 31, Ui.SOFT)])))
		if open:
			b.box.add_child(Ui.amount("gift", str(int(t.treasures)), 35))
			b.box.add_child(Ui.amount("acorns", str(int(t.acorns)), 35))
			b.box.add_child(Ui.amount("ideas", str(int(t.ideas)), 35))
		else:
			b.box.add_child(Ui.row(8, [Ui.glyph(Ui.G_LOCK, 32, Ui.SOFT), Ui.label(Loc.t("works.stage", [i + 1, 3]), 31, Ui.SOFT, true)]))
			b.sound = "error"
		b.custom_minimum_size.y = 122
		b.pressed.connect(func() -> void:
			if st.launch(i):
				Audio.play("region", -4.0)
				s.ui.watch_balloon())
		s.spots["trip:%d" % i] = b
		v.add_child(b)
