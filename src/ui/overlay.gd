class_name Overlay
extends Control
## Everything drawn over the diorama: speech bubbles above roofs, building progress, rising numbers,
## region name plates. One control, one draw call list, positions projected every frame.

signal moment_hint                    # the first scene worth a picture is on

class Bub:
	var kind := ""
	var id := 0
	var pos: Vector3
	var icon := ""
	var glyph := ""
	var tint := Ui.WHITE
	var ink := Ui.INK
	var prio := 0
	var progress := -1.0
	var text := ""
	var at := Vector2.ZERO
	var seen := false
	var scene: StreetScene

class Floater:
	var pos: Vector3
	var icon := ""
	var text := ""
	var age := 0.0
	var life := 1.6
	var size := 40.0
	var ink := Ui.INK

const R := 44.0

var view: CityView
var city: City
var quiet := false                    # placement mode: only the essentials
var hush := false                     # a feast is on: nothing but the camera
var plates := false                   # map mode: region name plates
var notes: Array = []                 # [Vector3, String, Color] labels set by the placer
var _bubs: Array[Bub] = []
var _floats: Array[Floater] = []
var _wait := 0.0
var _t := 0.0
var _born := {}                       # key -> age, for the pop-in


func setup(v: CityView) -> void:
	view = v
	city = v.city
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func floater(pos: Vector3, text: String, icon := "", size := 40.0, ink := Ui.INK) -> void:
	if _floats.size() > 28:
		_floats.pop_front()
	var f := Floater.new()
	f.pos = pos
	f.text = text
	f.icon = icon
	f.size = size
	f.ink = ink
	_floats.append(f)


func _process(dt: float) -> void:
	if city == null:
		return
	_t += dt
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.25
		_collect()
	for i in range(_floats.size() - 1, -1, -1):
		_floats[i].age += dt
		if _floats[i].age > _floats[i].life:
			_floats.remove_at(i)
	queue_redraw()


func refresh() -> void:
	_wait = 0.0


func bubbles() -> Array[Bub]:
	return _bubs


func _bub(kind: String, id: int, pos: Vector3, prio: int) -> Bub:
	var b := Bub.new()
	b.kind = kind
	b.id = id
	b.pos = pos
	b.prio = prio
	_bubs.append(b)
	return b


func roof(b: Building) -> Vector3:
	var v: BuildingLayer.View = view.buildings.views.get(b.id)
	var h := 2.0
	if v and v.body.mesh:
		h = maxf(v.body.mesh.get_aabb().end.y, WorksLayer.height(b))
	return view.buildings.center_of(b) + Vector3(0, h + 0.35, 0)


## Anything going on in the street that is worth a picture.
func _scenes() -> void:
	for sc in view.moments.live:
		if sc.pretty() and not sc.snapped:
			var x := _bub("moment", sc.get_instance_id(), sc.subject() + Vector3(0, sc.eye + 1.0, 0), 8)
			x.glyph = Ui.G_CAMERA
			x.scene = sc
			if not city.s.album.has(sc.id):
				x.tint = Ui.GOLD
				x.ink = Ui.WHITE
				if not city.s.flags.has("snap_hint"):
					city.s.flags["snap_hint"] = true
					moment_hint.emit()


## The gramophone square asks for the next step of the preparations or for the dance itself.
func _feast(b: Building, _roof: Vector3) -> bool:
	var f := city.feasts
	var why := f.why_not()
	if not (why in ["", "ready", "busy"]):
		return false
	var x := _bub("feast", b.id, view.feasts.top(), 9 if why == "ready" else 6)
	match why:
		"busy":
			var all: float = f.plan().steps[f.step()].time
			x.icon = "gear_hammer"
			x.progress = 1.0 - float(f.at().left) / all
			x.text = Loc.clock(maxf(float(f.at().left), 0.0))
		"ready":
			x.glyph = Ui.G_MUSIC
			x.tint = Ui.GOLD
			x.ink = Ui.WHITE
		_:
			x.icon = GameUi.SEASON_PIC[city.season]
	return true


func _collect() -> void:
	_bubs.clear()
	if hush:
		_scenes()
		return
	var hall := city.first("town_hall")
	for b in city.s.buildings:
		var p := roof(b)
		if b.phase != Building.Phase.READY:
			var x := _bub("site", b.id, p, 5)
			if b.queued:
				x.glyph = Ui.G_TIME
				x.ink = Ui.SOFT
			else:
				x.icon = "hammer"
				x.progress = 1.0 - b.left / maxf(b.total, 0.01)
				x.text = Loc.clock(b.left)
				x.tint = Ui.WHITE
			continue
		if quiet:
			continue
		if b == hall and not city.s.flags.has("wound"):
			var x := _bub("wind", b.id, p, 9)
			x.icon = "key"
			continue
		if b.ribbon:
			_bub("ribbon", b.id, p, 8).icon = "ribbon"
			continue
		if b.spec == "" and city.can_spec(b) and Prefs.at("bubbles"):
			var x := _bub("spec", b.id, p, 5)
			x.glyph = Ui.G_STAR
			x.ink = Ui.GOLD.darkened(0.08)
			continue
		match b.type:
			"post":
				if city.trade.ready_orders() > 0:
					var x := _bub("post", b.id, p, 7)
					x.icon = "mail"
					x.text = str(city.trade.ready_orders())
					continue
			"square":
				if _feast(b, p):
					continue
			"harbor":
				if city.trade.boat_full():
					_bub("harbor", b.id, p, 7).icon = "v_boat"
					continue
			"carousel":
				if city.works.can_ride():
					var x := _bub("work", b.id, p, 6)
					x.glyph = Ui.G_HEART
					x.tint = Color("f8d3c5")
					x.ink = Ui.RED
					continue
			"observatory":
				if city.works.tonight() != "":
					var x := _bub("work", b.id, p, 6)
					x.glyph = Ui.G_STAR
					x.tint = Color("3b4778")
					x.ink = Color("ffe391")
					continue
			"balloon":
				if city.s.balloon.get("back", false):
					_bub("work", b.id, p, 7).icon = "gift"
					continue
			"wheel":
				if city.s.boost_left <= 0.0 and city.s.boost_charge >= 1.0:
					var x := _bub("wheel", b.id, p, 6)
					x.glyph = Ui.G_BOOST
					x.tint = Ui.GOLD
					x.ink = Ui.WHITE
					continue
		if b.block == "" or b.block == "paused" or not Prefs.at("bubbles"):
			if b.block == "paused":
				var y := _bub("block", b.id, p, 2)
				y.glyph = Ui.G_PAUSE
				y.ink = Ui.SOFT
			continue
		var w := _bub("block", b.id, p, 4)
		match b.block:
			"input":
				w.icon = missing(b)
				w.text = "!"
			"full":
				w.glyph = Ui.G_STORE
				w.ink = Ui.ORANGE
				w.prio = 3
			"workers":
				w.glyph = Ui.G_PERSON
				w.ink = Ui.BLUE
	if quiet:
		return
	if city.s.caravan.get("here", false):
		var p: Vector3 = view.traffic.caravan_pos()
		if p != Vector3.INF:
			var x := _bub("caravan", 0, p + Vector3(0, 1.7, 0), 6)
			x.icon = city.s.caravan.of
	_scenes()
	if city.guests.waiting() and view.visitors.here() and not view.visitors.talking:
		var x := _bub("guest", 0, view.visitors.head(), 9)
		x.icon = "guest_" + city.guests.who()
		x.tint = Color("fff0c2")
	for r in city.bonds.kids():
		var small: Agent = view.crowd.by_rid.get(r.id)
		if city.bonds.due(r) and small and not small.hidden:
			var x := _bub("kid", r.id, small.pos + Vector3(0, 1.05, 0), 8)
			x.icon = "sprout"
			x.tint = Color("fff0c2")
	for r in city.stories.wishes():
		var a: Agent = view.crowd.by_rid.get(r.id)
		if a and not a.hidden:
			var x := _bub("wish", r.id, a.pos + Vector3(0, 1.25, 0), 6 if city.stories.wish_ready(r) else 3)
			if city.stories.wish_ready(r):
				x.icon = "heart"
			else:
				x.icon = wish_icon(r)


## The input that starves a workshop the most.
func missing(b: Building) -> String:
	var worst := ""
	var low := INF
	for g: String in b.def.get("in", {}):
		var i := Defs.gi(g)
		if city.s.stock[i] < low:
			low = city.s.stock[i]
			worst = g
	return worst if worst != "" else "hammer"


static func wish_icon(r: Resident) -> String:
	match r.wish.get("kind", ""):
		"good":
			return r.wish.of
		"decor":
			return "decor_" + r.wish.of
		"wear":
			return "wear_" + r.wish.of
		"kid":
			return "i_kid"
		"friend":
			return "i_friends"
	return "gear_top"


func pick(screen: Vector2) -> Bub:
	var best: Bub = null
	var near := R * 1.55
	for b in _bubs:
		if b.seen:
			var d := b.at.distance_to(screen)
			if d < near:
				near = d
				best = b
	return best


func _draw() -> void:
	if view == null:
		return
	var cam := view.rig.cam
	var dist := view.rig.dist
	var k := clampf(40.0 / dist, 0.62, 1.12)
	var area := Rect2(Vector2(-60, -60), size + Vector2(120, 120))
	if plates:
		_draw_plates(cam)
		return
	_bubs.sort_custom(func(a: Bub, b: Bub) -> bool: return a.prio > b.prio)
	var placed: Array[Vector2] = []
	var keep := {}
	for b in _bubs:
		b.seen = false
		if dist > 62.0 and b.prio < 6:
			continue
		if b.kind == "wish" or b.kind == "kid":
			var a: Agent = view.crowd.by_rid.get(b.id)
			if a == null or a.hidden:
				continue
			b.pos = a.pos + Vector3(0, 1.25 if b.kind == "wish" else 1.05, 0)
		elif b.kind == "moment":
			if not is_instance_valid(b.scene) or not b.scene.pretty() or b.scene.snapped:
				continue
			b.pos = b.scene.subject() + Vector3(0, b.scene.eye + 1.0, 0)
		if cam.is_position_behind(b.pos):
			continue
		var p := cam.unproject_position(b.pos) - Vector2(0, R * k * 0.9)
		if not area.has_point(p):
			continue
		var clash := false
		for q in placed:
			if q.distance_to(p) < R * k * (1.5 if b.prio >= 6 else 1.9):
				clash = true
				break
		if clash:
			continue
		placed.append(p)
		b.at = p
		b.seen = true
		var key := "%s%d" % [b.kind, b.id]
		var age: float = _born.get(key, 0.0) + get_process_delta_time()
		keep[key] = age
		var pop := 1.0 if age > 0.3 else ease(age / 0.3, 0.35) * (1.0 + 0.25 * sin(age / 0.3 * PI))
		var bob := sin(_t * 2.6 + b.id) * 3.0 if b.prio >= 6 else 0.0
		_draw_bub(b, p + Vector2(0, bob), k * pop)
	_born = keep
	for n: Array in notes:
		var p := cam.unproject_position(n[0])
		_tag(p, n[1], n[2])
	for f in _floats:
		if cam.is_position_behind(f.pos):
			continue
		var u := f.age / f.life
		var p := cam.unproject_position(f.pos) - Vector2(0, 30.0 + 110.0 * (1.0 - pow(1.0 - u, 2.2)))
		if not area.has_point(p):
			continue
		var alpha := (1.0 - smoothstep(0.65, 1.0, u)) * smoothstep(0.0, 0.08, u)
		var s := f.size * k * (0.7 + 0.3 * smoothstep(0.0, 0.12, u))
		if s < 4.0:
			continue
		var w := Ui.bold.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s)).x
		var iw := s * 1.35 if f.icon != "" else 0.0
		var x := p.x - (w + iw) * 0.5
		if f.icon != "":
			draw_texture_rect(Ui.tex(f.icon), Rect2(x, p.y - s * 0.68, iw, iw), false, Color(1, 1, 1, alpha))
		if f.text != "":
			var o := Vector2(x + iw + 2.0, p.y + s * 0.35)
			draw_string_outline(Ui.bold, o, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), int(s * 0.26), Color(Ui.WHITE, alpha))
			draw_string(Ui.bold, o, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), Color(f.ink, alpha))


func _draw_bub(b: Bub, p: Vector2, k: float) -> void:
	var r := R * k
	if r < 5.0:
		return
	var tip := p + Vector2(0, r * 1.42)
	draw_circle(p + Vector2(0, r * 0.10), r * 1.03, Color(0.25, 0.14, 0.06, 0.18), true, -1, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.42, r * 0.82), tip, p + Vector2(r * 0.42, r * 0.82)]), b.tint)
	draw_circle(p, r, b.tint, true, -1, true)
	if b.progress >= 0.0:
		draw_arc(p, r * 0.86, 0, TAU, 40, Color("ecdcb6"), r * 0.17, true)
		draw_arc(p, r * 0.86, -PI * 0.5, -PI * 0.5 + TAU * b.progress, 40, Ui.GREEN, r * 0.17, true)
	else:
		draw_arc(p, r * 0.88, 0, TAU, 40, Color(Ui.THREAD, 0.55) if b.tint == Ui.WHITE else Color(1, 1, 1, 0.45), r * 0.06, true)
	if b.icon != "":
		var s := r * (1.42 if b.progress >= 0.0 else 1.62)
		draw_texture_rect(Ui.tex(b.icon), Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	elif b.glyph != "":
		var fs := int(r * 1.05)
		var w := Ui.bold.get_string_size(b.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Ui.bold, p + Vector2(-w * 0.5, fs * 0.35), b.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, b.ink)
	if b.text != "":
		if b.progress >= 0.0:
			if view.rig.dist < 46.0:
				_word(p - Vector2(0, r * 1.36), b.text, int(r * 0.62))
		else:
			var q := p + Vector2(r * 0.72, -r * 0.66)
			draw_circle(q, r * 0.36, Ui.RED, true, -1, true)
			var fs := int(r * 0.56)
			var w := Ui.bold.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(Ui.bold, q + Vector2(-w * 0.5, fs * 0.35), b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.WHITE)


func _word(p: Vector2, t: String, fs: int) -> void:
	var w := Ui.bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var o := p + Vector2(-w * 0.5, fs * 0.35)
	draw_string_outline(Ui.bold, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.35), Ui.WHITE)
	draw_string(Ui.bold, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.INK)


func _tag(p: Vector2, t: String, c: Color) -> void:
	var fs := 34
	var w := Ui.bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_style_box(Ui.flat(c, 24, Ui.WHITE, 5), Rect2(p - Vector2(w * 0.5 + 22, 30), Vector2(w + 44, 60)))
	draw_string(Ui.bold, p + Vector2(-w * 0.5, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.WHITE)


# --- map mode ------------------------------------------------------------------------------

func plate_at(screen: Vector2) -> String:
	for e: Dictionary in _plates(view.rig.cam):
		if (e.rect as Rect2).grow(18.0).has_point(screen):
			return e.id
	return ""


## Name plates with their places on the screen; plates that would cover each other step aside.
func _plates(cam: Camera3D) -> Array:
	var out := []
	for r in view.world.map.regions:
		var why := city.can_unlock(r.id)
		var y: float = view.world.map.height_of(Vector2i(int(r.cx), int(r.cz)))
		var p := cam.unproject_position(Vector3(r.cx, y + 2.0, r.cz))
		var name := Loc.t("reg." + r.id).trim_prefix("The ")
		var open := why == "open"
		var sub := "" if open else (Loc.t("ui.bloom_n", [int(Defs.region_of[r.id].level)]) if why == "level" else (Loc.t("map.far") if why == "far" else Loc.t("map.ready" if why == "" else "map.can")))
		var theme := city.districts.theme(r.id)
		var w := maxf(maxf(_wide(name, 40), _wide(sub, 30)) + 64, 190) + (50.0 if theme != "" else 0.0)
		var h := 70.0 if open else 112.0
		p.x = clampf(p.x, w * 0.5 + (22.0 if theme != "" else 14.0), size.x - w * 0.5 - 14.0)
		out.append({id = r.id, why = why, name = name, sub = sub, theme = theme, rect = Rect2(p - Vector2(w, h) * 0.5, Vector2(w, h))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rect.position.y < b.rect.position.y)
	for k in 4:
		for i in out.size():
			for j in i:
				var a: Rect2 = out[j].rect.grow_individual(8, 5, 8, 5)
				var b: Rect2 = out[i].rect.grow_individual(8, 5, 8, 5)
				if a.intersects(b):
					var push := (a.end.y - b.position.y) * 0.5
					out[j].rect.position.y -= push
					out[i].rect.position.y += push
	return out


func _wide(t: String, fs: int) -> float:
	return Ui.bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _draw_plates(cam: Camera3D) -> void:
	for e: Dictionary in _plates(cam):
		var r: Rect2 = e.rect
		var open: bool = e.why == "open"
		var tone := Ui.PAPER if open else (Ui.GREEN if e.why == "" else (Ui.ORANGE if e.why == "cost" else Color("b9a98e")))
		draw_style_box(Ui.flat(Color(0.25, 0.14, 0.06, 0.18), 32), Rect2(r.position + Vector2(0, 6), r.size))
		draw_style_box(Ui.flat(tone, 32, Ui.WHITE, 6), r)
		var ink := Ui.INK if open else Ui.WHITE
		var c := r.get_center() + Vector2(26.0 if e.theme != "" else 0.0, 0)
		draw_string(Ui.bold, c + Vector2(-_wide(e.name, 40) * 0.5, 14.0 - (0.0 if open else 20.0)), e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, ink)
		if e.sub != "":
			draw_string(Ui.bold, c + Vector2(-_wide(e.sub, 30) * 0.5, 38), e.sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)
		if e.theme != "":
			draw_texture_rect(Ui.tex("sign_" + e.theme), Rect2(Vector2(r.position.x - 16.0, r.get_center().y - 46.0), Vector2(92, 92)), false)
