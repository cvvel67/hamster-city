class_name Guide
extends Control
## Teaches by pointing: during the first goals a paw shows the very next thing to touch, later a tap
## on the goal card takes the player to the place where the goal can be met. No text walls, no locks.

const TEACH := 6                      # goals that point by themselves
const PATIENCE := 1.1                 # seconds of hesitation before the paw comes out

var ui: GameUi
var city: City
var at := Vector2.INF                 # where the paw points now
var _want := Vector2.INF
var _idle := 0.0
var _t := 0.0
var _force := 0.0                     # shown on request for a while, whatever the goal
var _alpha := 0.0
var _wait := 0.0


func setup(u: GameUi) -> void:
	ui = u
	city = Game.city
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func next_goal() -> void:
	_idle = 0.0
	_force = 0.0


func touched() -> void:
	_idle = 0.0


func _process(dt: float) -> void:
	if city == null:
		return
	_t += dt
	_idle += dt
	_force = maxf(_force - dt, 0.0)
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.1
		_want = _target() if (city.s.goal < TEACH or _force > 0.0) and ui.modal == null else Vector2.INF
	var show := _want != Vector2.INF and (_idle > PATIENCE or _force > 0.0)
	if show:
		at = _want if _alpha < 0.05 or at == Vector2.INF else at.lerp(_want, 1.0 - exp(-dt * 16.0))
	var was := _alpha
	_alpha = move_toward(_alpha, 1.0 if show else 0.0, dt * 5.0)
	if _alpha > 0.0 or was > 0.0:
		queue_redraw()                     # once more at zero, or a pale paw would stay on the glass


# --- where should the finger go? --------------------------------------------------------------------

func _target() -> Vector2:
	var g := city.progress.goal()
	if g.is_empty():
		return Vector2.INF
	if ui.placer.active():
		var ok: Btn = ui.place_bar.ok_button()
		return _mid(ok) if ok and not ok.disabled else Vector2.INF
	if city.progress.goal_done():
		return _mid(ui.hud.goal_card) if ui.sheet == null else Vector2.INF
	match String(g.kind):
		"wind":
			return _bubble("wind", 0)
		"have":
			return _to_build(g.of)
		"level":
			return _to_upgrade(g.of)
		"region":
			if ui.kind == "map" and ui.sheet:
				return _mid(ui.sheet.spots.get("unlock"))
			return _mid(ui.hud.nav.map) if city.can_unlock(g.of) == "" else Vector2.INF
		"decor":
			if ui.kind == "build" and ui.sheet:
				return _mid(ui.sheet.spots.get("card:flowerbed" if ui.sheet.tab == "decor" else "tab:decor"))
			return _mid(ui.hud.nav.build)
		"boost":
			if city.first("wheel"):
				return _bubble("wheel", city.first("wheel").id)
			return _to_build("wheel")
		"feasts":
			if city.feasts.square() == null:
				return _to_build("square")
			if ui.kind == "feast" and ui.sheet:
				return _mid(ui.sheet.spots.get("play", ui.sheet.spots.get("work"))) if city.feasts.why_not() in ["", "ready"] else Vector2.INF
			return _bubble("feast", 0) if city.feasts.why_not() in ["", "ready"] else Vector2.INF
	return Vector2.INF


func _to_build(type: String) -> Vector2:
	for b in city.s.buildings:
		if b.type == type and b.phase == Building.Phase.BUILDING:
			return Vector2.INF
	if city.can_build(type) != "":
		return Vector2.INF
	if ui.kind == "build" and ui.sheet:
		var cat: String = Defs.building[type].cat
		return _mid(ui.sheet.spots.get("card:" + type if ui.sheet.tab == cat else "tab:" + cat))
	return _mid(ui.hud.nav.build) if ui.sheet == null else Vector2.INF


func _to_upgrade(type: String) -> Vector2:
	var best := _best(type)
	if best == null or best.phase != Building.Phase.READY or not city.has(city.cost_of(type, best.level + 1)):
		return Vector2.INF
	if ui.kind == "building" and ui.sheet and ui.sheet.arg == best.id:
		return _mid(ui.sheet.spots.get("upgrade"))
	if ui.sheet:
		return Vector2.INF
	var cam := ui.view.rig.cam
	var p := ui.view.buildings.center_of(best) + Vector3(0, 0.7, 0)
	return cam.unproject_position(p) if not cam.is_position_behind(p) else Vector2.INF


func _best(type: String) -> Building:
	var best: Building = null
	for b in city.s.buildings:
		if b.type == type and (best == null or b.level > best.level):
			best = b
	return best


func _bubble(kind: String, id: int) -> Vector2:
	if ui.sheet:
		return Vector2.INF
	for b in ui.overlay.bubbles():
		if b.kind == kind and b.seen and (id == 0 or b.id == id):
			return b.at
	return Vector2.INF


func _mid(c: Variant) -> Vector2:
	if c == null or not is_instance_valid(c) or not (c as Control).is_visible_in_tree():
		return Vector2.INF
	if ui.hud.tucked and ui.hud.is_ancestor_of(c):
		return Vector2.INF
	var r: Rect2 = (c as Control).get_global_rect()
	var p := r.get_center()
	if r.size.x > 300.0:
		p.x = r.position.x + r.size.x * 0.84      # wide buttons keep their words uncovered
	# a control scrolled out of its sheet cannot be pointed at
	if ui.sheet and ui.sheet.scroll and ui.sheet.scroll.is_ancestor_of(c):
		var v := ui.sheet.scroll.get_global_rect()
		if not v.has_point(p):
			ui.sheet.scroll.ensure_control_visible(c)
			return Vector2.INF
	return p


# --- "show me" --------------------------------------------------------------------------------------------

## Brings the player to the spot where the present goal can be met.
func show_goal(_asked := false) -> void:
	var g := city.progress.goal()
	if g.is_empty():
		ui.open("tasks")
		return
	_force = 6.0
	_idle = PATIENCE
	go_to(g)


func go_to(g: Dictionary) -> void:
	match String(g.kind):
		"wind":
			ui.look_at_building(city.first("town_hall"), 26.0)
		"have":
			_go_build(g.of)
		"level":
			var b := _best(g.of)
			if b:
				ui.show_building(b)
			else:
				_go_build(g.of)
		"made":
			var maker: String = Defs.maker.get(g.get("of", ""), {}).get("id", "")
			if maker == "":
				ui.open("storage")
			elif _best(maker):
				ui.show_building(_best(maker))
			else:
				_go_build(maker)
		"sold":
			if city.first("market"):
				ui.show_building(city.first("market"))
			else:
				_go_build("market")
		"decor":
			ui.open("build", "decor")
		"residents":
			if city.pop.free_beds() > 0:
				ui.open("people")
			else:
				ui.toast(Loc.t("toast.bed"), Ui.building_icon("acorn_house"))
				ui.open("build", "home")
		"boost":
			_go_or_build("wheel", "")
		"region", "regions":
			ui.open("map", g.get("of", null))
		"gates", "district":
			var r := _district(g.kind == "gates")
			ui.open("district", r)
		"orders":
			_go_or_build("post", "orders")
		"boats":
			_go_or_build("harbor", "harbor")
		"research":
			_go_or_build("library", "research")
		"wishes":
			var list := city.stories.wishes()
			if list.is_empty():
				ui.toast(Loc.t("toast.wish_none"), "heart")
			else:
				ui.show_resident(list[0])
		"treasures", "finds":
			ui.open("album")
		"balloon":
			_go_or_build("balloon", "")
		"festyn":
			ui.open("feast", "festyn")
		"feasts", "looks":
			_go_or_build("square", "feast")
		"plans":
			ui.open("plans")
		"album":
			ui.open("moments")
		"works":
			ui.open("works")
		"rides":
			_go_or_build("carousel", "")
		"stars":
			_go_or_build("observatory", "")
		"toys":
			_go_or_build("toy_shop", "toys")
		"coats":
			ui.open("people", "coats")
		"friends", "kids":
			ui.open("people")
		"upgrades":
			var b := _worth_a_step()
			if b:
				ui.show_building(b)
			else:
				ui.open("tasks")
		_:
			ui.open("tasks")


## The building whose next step costs least right now.
func _worth_a_step() -> Building:
	var best: Building = null
	var low := INF
	for b in city.s.buildings:
		if city.can_upgrade(b) in ["", "cost"]:
			var p := float(city.cost_of(b.type, b.level + 1).get("seeds", 0.0))
			if p < low:
				low = p
				best = b
	return best


## Region to talk about: one without a gate, or the gate that is closest to being finished.
func _district(bare: bool) -> String:
	var best := "polana"
	var top := -1
	for r: String in city.s.regions:
		var has := city.s.districts.has(r)
		if has and int(city.s.districts[r].best) == 3:
			continue
		var v := city.districts.score(r) + 100 if has and not bare else (city.districts.points(r, city.districts.best(r)) if not has else -1)
		if v > top:
			top = v
			best = r
	return best


func _go_or_build(type: String, sheet: String) -> void:
	var b := city.first(type)
	if b == null:
		_go_build(type)
		return
	if sheet == "":
		ui.show_building(b)
	else:
		ui.look_at_building(b)
		ui.open(sheet)


func _go_build(type: String) -> void:
	for b in city.s.buildings:
		if b.type == type and b.phase == Building.Phase.BUILDING:
			ui.look_at_building(b)
			ui.toast(Loc.t("toast.wait", [Loc.t("b." + type)]), Ui.building_icon(type))
			return
	var why := city.can_build(type)
	if why == "region":
		ui.open("map", Defs.building[type].region)
		return
	if why == "level":
		ui.toast(Loc.t("toast.soon", [Defs.unlock_level(type)]), Ui.building_icon(type))
	ui.open("works") if Defs.building[type].cat == "work" else ui.open("build", Defs.building[type].cat)


# --- the paw --------------------------------------------------------------------------------------------------

func _draw() -> void:
	if _alpha <= 0.0 or at == Vector2.INF:
		return
	var beat := 0.5 + 0.5 * sin(_t * 5.0)
	var c := Color(Ui.WHITE, _alpha)
	for i in 2:
		var u := fposmod(_t * 0.75 + i * 0.5, 1.0)
		draw_arc(at, 46.0 + 62.0 * u, 0, TAU, 56, Color(Ui.ORANGE, _alpha * (1.0 - u) * 0.9), 11.0 * (1.0 - u) + 2.0, true)
	# a hamster paw reaching in from below
	var flip := -1.0 if at.x > size.x * 0.72 else 1.0
	var o := at + Vector2(30.0 * flip, 34.0) + Vector2(20.0 * flip, 30.0) * beat
	var fur := Color("e8a558", _alpha)
	var pad := Color("ffc9b8", _alpha)
	var arm := o + Vector2(66.0 * flip, 128.0)
	draw_line(o + Vector2(14.0 * flip, 30.0), arm, c, 86.0, true)
	draw_circle(arm, 43.0, c, true, -1, true)
	draw_circle(o + Vector2(12.0 * flip, 28.0), 55.0, c, true, -1, true)
	var toes := [Vector2(-30, -12), Vector2(-4, -26), Vector2(24, -20), Vector2(44, 2)]
	for p: Vector2 in toes:
		draw_circle(o + Vector2(p.x * flip, p.y), 25.0, c, true, -1, true)
	draw_line(o + Vector2(14.0 * flip, 30.0), arm, fur, 68.0, true)
	draw_circle(arm, 34.0, fur, true, -1, true)
	draw_circle(o + Vector2(12.0 * flip, 28.0), 46.0, fur, true, -1, true)
	for p: Vector2 in toes:
		draw_circle(o + Vector2(p.x * flip, p.y), 17.0, fur, true, -1, true)
		draw_circle(o + Vector2(p.x * flip, p.y - 2.0), 9.0, pad, true, -1, true)
	draw_circle(o + Vector2(10.0 * flip, 30.0), 24.0, pad, true, -1, true)
