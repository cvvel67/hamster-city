class_name Placer
extends Node3D
## Putting things on the ground: new buildings, moves, decorations and paving share one ghost,
## one set of rules (CityGrid.check) and one set of gestures.

signal changed                        # ghost moved or validity changed, the bar refreshes
signal finished(done: bool)

enum Job { NONE, BUILD, MOVE, DECOR, MOVE_DECOR, PAVE, GATE, MOVE_GATE }

var view: CityView
var city: City
var overlay: Overlay
var job := Job.NONE
var type := ""
var size := 2
var tile := Vector2i.ZERO
var rot := 0
var why := ""                         # empty = allowed here
var target := 0                       # building or decor id being moved
var region := ""                      # whose gate is being placed; its character is in `type`
var style := 1
var routes := 1.0                     # preview of the road factor
var near := 0.0                       # preview of the neighbour bonus
var _ghost: MeshInstance3D
var _plot: MeshInstance3D
var _plot_mat: ShaderMaterial
var _drag := false
var _grab := Vector2.ZERO
var _goal := Vector3.ZERO
var _last_paint := -1
var _finger := Vector2.ZERO
var _t := 0.0


func setup(v: CityView, o: Overlay) -> void:
	view = v
	city = v.city
	overlay = o
	_plot = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	_plot.mesh = q
	_plot_mat = ShaderMaterial.new()
	_plot_mat.shader = load("res://assets/shaders/plot.gdshader")
	_plot.material_override = _plot_mat
	_plot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plot.visible = false
	add_child(_plot)
	view.rig.pressed.connect(_on_press)
	view.rig.dragged.connect(_on_drag)
	view.rig.released.connect(_on_release)


func active() -> bool:
	return job != Job.NONE


# --- starting ---------------------------------------------------------------------------------

func build(t: String, around := Vector2i(-1, -1)) -> void:
	var d: Dictionary = Defs.building[t]
	_begin(Job.BUILD, t, int(d.size))
	_show(BuildingLayer.tier_mesh(t, 1), WorksLayer.parts(t, 1))
	var only := Defs.spot(t)
	if not only.is_empty():
		_put(Vector2i(int(only[0]), int(only[1])), int(only[2]))
		_look()
		return
	var from := around if around.x >= 0 else _focus_tile()
	if d.region != "":
		for r in view.world.map.regions:
			if r.id == d.region and city.grid.region_id(from) != r.id:
				from = Vector2i(int(r.cx), int(r.cz))
	var at := _propose(t, from) if around.x < 0 else city.grid.find_spot(size, from, city.grid.region_id(from), 1)
	_put(at if at.x >= 0 else from, 0)
	_look()


## A good first spot: near what the player is looking at, in front rather than behind, next to
## neighbours this building likes and not far from a market or store.
func _propose(t: String, from: Vector2i) -> Vector2i:
	var d: Dictionary = Defs.building[t]
	var a := view.rig.t_yaw
	var toward := Vector2(sin(a), cos(a))
	var want := Vector2(from) + toward * (3.0 + size * 0.5)
	var hubs := []
	for b in city.s.buildings:
		if b.type in City.FIND_HUB and b.active():
			hubs.append(b.center())
	var found := []
	for dz in range(-13, 14):
		for dx in range(-13, 14):
			var p := Vector2i(want) + Vector2i(dx, dz)
			var r := Rect2i(p, Vector2i(size, size))
			if city.grid.check(r, d.region) != "":
				continue
			var c := Vector2(p) + Vector2.ONE * size * 0.5
			var v := c.distance_to(want) * 0.07
			if not city.grid.roomy(r.grow(1)):
				v += 0.35
			if d.has("adj"):
				v -= city.neighbour_bonus(t, r) * 7.0
			if d.has("out") or d.has("sell"):
				var near_hub := 99.0
				for h: Vector2 in hubs:
					near_hub = minf(near_hub, h.distance_to(c))
				v += maxf(near_hub - 6.0, 0.0) * 0.05
			for b in city.s.buildings:
				# straight behind a tall neighbour the new house could not be seen
				var o: Vector2 = b.center() - c
				if o.length() < 7.0 and o.normalized().dot(toward) > 0.75:
					v += 0.5
			found.append([v, p])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for e: Array in found.slice(0, 40):
		if city.grid.check_house(Rect2i(e[1], Vector2i(size, size)), d.region) == "":
			return e[1]
	return city.grid.find_spot(size, from, d.region, 1)


## Lifts a building; with `around` the ghost already waits on free ground over there.
func move(b: Building, around := Vector2i(-1, -1)) -> void:
	_begin(Job.MOVE, b.type, b.size())
	target = b.id
	_show(BuildingLayer.tier_mesh(b.type, Defs.tier(b.type, b.level)), WorksLayer.parts(b.type, b.level))
	view.buildings.views[b.id].root.visible = false
	var at := city.grid.find_spot(size, around, city.grid.region_id(around), 1) if around.x >= 0 else b.pos
	_put(at if at.x >= 0 else b.pos, b.rot)
	_look()


func decorate(t: String, around := Vector2i(-1, -1)) -> void:
	_begin(Job.DECOR, t, int(Defs.decor_of[t].size))
	_show(Models.mesh("decor", t))
	var from := around if around.x >= 0 else _focus_tile()
	var at := _open_spot(from) if around.x < 0 else city.grid.find_spot(size, from, "", 0)
	_put(at if at.x >= 0 else from, rot if around.x >= 0 else 0)
	_look()


## A free place nearby that no house hides from the camera, else simply the nearest one.
func _open_spot(from: Vector2i) -> Vector2i:
	var first := city.grid.find_spot(size, from, "", 0)
	var tried := {first: true}
	for step: Vector2i in [Vector2i.ZERO, Vector2i(0, 2), Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, 5), Vector2i(-4, 4), Vector2i(4, 4), Vector2i(0, -4), Vector2i(-6, 0), Vector2i(6, 0), Vector2i(0, 8)]:
		var p := city.grid.find_spot(size, from + step, "", 0, 5)
		if p.x < 0 or (tried.has(p) and step != Vector2i.ZERO):
			continue
		tried[p] = true
		if _in_sight(p):
			return p
	return first


func _in_sight(p: Vector2i) -> bool:
	var mid := Vector2(p) + Vector2.ONE * size * 0.5
	var top := _ghost.mesh.get_aabb().size.y + (1.2 if type == Statues.TYPE else 0.0)
	# the camera flies there afterwards and keeps its angle
	var back := view.rig.cam.global_basis.z
	for h: float in [0.2, 0.9]:
		var at := Vector3(mid.x, view.world.map.height_of(p) + top * h, mid.y)
		if view.buildings.hides(at, back):
			return false
	return true


func move_decor(id: int) -> void:
	var d := city.decor_by_id(id)
	_begin(Job.MOVE_DECOR, d.type, int(Defs.decor_of[d.type].size))
	target = id
	view.decor.hidden = id
	view.decor.sync()
	_show(Models.mesh("decor", d.type))
	_put(d.pos, int(d.rot))
	_look()


## A new gate for a region; it first shows up where most paws already walk.
func gate(r: String, theme: String) -> void:
	_begin(Job.GATE, theme, Districts.SIZE)
	region = r
	_show(GateLayer.mesh(theme, Districts.stage_for(city.districts.points(r, theme))))
	var e := _busy_spot(r)
	_put(e[0], e[1])
	_look()


func move_gate(r: String) -> void:
	_begin(Job.MOVE_GATE, city.districts.theme(r), Districts.SIZE)
	region = r
	view.gates.hidden = r
	view.gates.sync()
	_show(GateLayer.mesh(type, city.districts.stage(r)))
	_put(city.districts.at(r).pos, int(city.districts.at(r).rot))
	_look()


## Best place for a gate: open ground across the most trodden path of the region.
func _busy_spot(r: String) -> Array:
	var m := view.world.map
	var mid := Vector2i(48, 48)
	for e in m.regions:
		if e.id == r:
			mid = Vector2i(int(e.cx), int(e.cz))
	var wear := city.s.wear_map
	var found := []
	var own := CityGrid.gate_id(city.grid, r)
	for z in range(mid.y - 16, mid.y + 15):
		for x in range(mid.x - 16, mid.x + 15):
			var p := Vector2i(x, z)
			if city.grid.check(Rect2i(p, Vector2i.ONE * Districts.SIZE), r, own) != "":
				continue
			for q in 2:
				var v := -0.02 * Vector2(p + Vector2i.ONE - mid).length()
				for k in range(-2, 5):
					var t := p + (Vector2i(1, k) if q == 0 else Vector2i(k, 1))
					var i := m.idx(t) if m.inside(t) else -1
					if i < 0 or not city.net.vacant(i):
						v -= 1.0          # a gate should not lead into a wall
					else:
						v += (wear[i] / 255.0 if wear.size() > i else 0.0) + (0.6 if city.s.paving.has(i) else 0.0)
				found.append([v, p, q])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e: Array in found.slice(0, 40):
		if city.districts.check(r, e[1], e[2]) == "":
			return [e[1], e[2]]
	return [mid - Vector2i.ONE, 0]


func pave(s: int) -> void:
	_begin(Job.PAVE, "", 1)
	style = s
	why = ""
	_plot.visible = false
	view.rig.pan_locked = true
	changed.emit()


func _begin(j: Job, t: String, n: int) -> void:
	if active():
		cancel()
	job = j
	type = t
	size = n
	target = 0
	why = ""
	overlay.quiet = true
	overlay.refresh()
	if view.rig.t_dist > 44.0:
		view.rig.t_dist = 38.0


func _show(m: Mesh, more: Array[Mesh] = []) -> void:
	_ghost = MeshInstance3D.new()
	_ghost.mesh = m
	_ghost.material_override = Models.world_mat
	add_child(_ghost)
	for x in more:
		var part := MeshInstance3D.new()
		part.mesh = x
		part.material_override = Models.world_mat
		_ghost.add_child(part)
	_plot.visible = true
	_plot.scale = Vector3(size + 0.12, 1, size + 0.12)
	_plot_mat.set_shader_parameter("tiles", size + 0.12)


func _focus_tile() -> Vector2i:
	return Vector2i(int(view.rig.t_focus.x), int(view.rig.t_focus.z))


func _look() -> void:
	var c := Vector2(tile) + Vector2.ONE * size * 0.5
	view.rig.fly_to(Vector3(c.x, view.world.map.height_of(tile), c.y))


# --- finishing ----------------------------------------------------------------------------------

## Not enough in the store yet, but there is room for a note on the board.
func later() -> bool:
	return job == Job.BUILD and city.shelf.open() and not city.has(city.cost_of(type, 1))


func confirm() -> bool:
	if not active() or why != "":
		Audio.play("error", -4.0)
		return false
	if later():
		if city.shelf.find("build", type) >= 0:
			city.shelf.take_down(city.shelf.find("build", type))
		if not city.shelf.pin("build", type, tile, rot):
			Audio.play("error", -4.0)
			finished.emit(false)
			return false
		_clean()
		finished.emit(true)
		return true
	var ok := false
	var j := job
	match job:
		Job.BUILD:
			ok = city.build(type, tile, rot) != null
		Job.MOVE:
			view.buildings.views[target].root.visible = true
			ok = city.move(city.by_id[target], tile, rot)
		Job.DECOR:
			ok = not city.place_decor(type, tile, rot).is_empty()
			if ok:
				Audio.play("place", -2.0, 1.2)
				# keep decorating while there is money and room
				if type != Statues.TYPE and city.has(city.decor_cost(type)):
					var next := tile
					var t := type
					_clean()
					decorate(t, next)
					return true
		Job.MOVE_DECOR:
			view.decor.hidden = 0
			ok = city.move_decor(target, tile, rot)
			view.decor.sync()
		Job.GATE:
			ok = city.districts.put(region, type, tile, rot)
		Job.MOVE_GATE:
			view.gates.hidden = ""
			ok = city.districts.carry(region, tile, rot)
			view.gates.sync()
		Job.PAVE:
			ok = true
	if ok:
		if j in [Job.BUILD, Job.MOVE, Job.GATE, Job.MOVE_GATE]:
			Audio.play("place")
			Audio.buzz(24)
		_clean()
		finished.emit(true)
	else:
		Audio.play("error", -4.0)
	return ok


func cancel() -> void:
	if not active():
		return
	if job == Job.MOVE and view.buildings.views.has(target):
		view.buildings.views[target].root.visible = true
	if job == Job.MOVE_DECOR:
		view.decor.hidden = 0
		view.decor.sync()
	if job == Job.MOVE_GATE:
		view.gates.hidden = ""
		view.gates.sync()
	_clean()
	finished.emit(false)


func _clean() -> void:
	job = Job.NONE
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	_plot.visible = false
	_drag = false
	view.rig.pan_locked = false
	view.world.terrain_mat.set_shader_parameter("grid_focus", Vector4.ZERO)
	overlay.quiet = false
	overlay.notes = []
	overlay.refresh()


func turn() -> void:
	if fixed():
		return
	Audio.play("turn", -4.0)
	_put(tile, (rot + 1) % 4)


func fixed() -> bool:
	return job in [Job.BUILD, Job.MOVE] and not Defs.spot(type).is_empty()


# --- moving the ghost -------------------------------------------------------------------------------

func _put(t: Vector2i, r: int) -> void:
	tile = t
	rot = r
	var c := Vector2(tile) + Vector2.ONE * size * 0.5
	_goal = Vector3(c.x, view.world.map.height_of(tile + Vector2i.ONE * (size / 2)), c.y)
	if _ghost and _ghost.position == Vector3.ZERO:
		_ghost.position = _goal
		_ghost.rotation.y = rot * PI * 0.5
	_judge()
	changed.emit()


func _judge() -> void:
	var rect := Rect2i(tile, Vector2i(size, size))
	var note := []
	routes = 1.0
	near = 0.0
	match job:
		Job.BUILD, Job.MOVE:
			var d: Dictionary = Defs.building[type]
			why = "" if fixed() else city.grid.check_house(rect, d.region, target)
			if why == "":
				near = city.neighbour_bonus(type, rect, target)
				for o in city.s.buildings:
					var gain := 0.0
					if o.id == target or not o.active():
						continue
					if CityGrid.gap(rect, o.rect()) <= 4:
						gain += float(d.get("adj", {}).get(o.type, 0.0))
						if gain == 0.0:
							gain = float(o.def.get("adj", {}).get(type, 0.0))
					if gain > 0.0:
						note.append([view.buildings.center_of(o) + Vector3(0, 1.6, 0), "+%d%%" % roundi(gain * 100.0), Ui.GREEN])
				if d.has("out") or d.has("sell") or d.has("idea"):
					routes = _route()
		Job.DECOR, Job.MOVE_DECOR:
			why = city.grid.check(rect, "", -target)
		Job.GATE, Job.MOVE_GATE:
			why = city.districts.check(region, tile, rot)
	overlay.notes = note
	_plot_mat.set_shader_parameter("tint", Color("79b84a") if why == "" else Color("e2604f"))


## Road factor from the future front door to the nearest hub.
func _route() -> float:
	return city.logistic_factor(city.route_cost(Rect2i(tile, Vector2i(size, size)), rot, city.hub_doors(target)))


func _process(dt: float) -> void:
	if not active():
		return
	_t += dt
	if job == Job.PAVE:
		return
	var k := 1.0 - exp(-dt * 18.0)
	_ghost.position = _ghost.position.lerp(_goal + Vector3(0, 0.16 + 0.05 * sin(_t * 3.0) + (0.25 if _drag else 0.0), 0), k)
	_ghost.rotation.y = lerp_angle(_ghost.rotation.y, rot * PI * 0.5, k)
	_plot.position = _goal
	_plot.rotation.y = rot * PI * 0.5
	_ghost.set_instance_shader_parameter("accent", Color(1, 0.35, 0.3, 0.0 if why == "" else 0.8))
	_ghost.set_instance_shader_parameter("fx", Vector4(1.0, 0.35 + 0.15 * sin(_t * 4.0), 1.0, 0.0))
	view.world.terrain_mat.set_shader_parameter("grid_focus", Vector4(_goal.x, _goal.z, 9.0 + size, 1.0))
	if _drag:
		_edge_pan(dt)


## Holding the building near the edge of the screen scrolls the town.
func _edge_pan(dt: float) -> void:
	var s := get_viewport().get_visible_rect().size
	var v := Vector2.ZERO
	var m := 110.0
	if _finger.x < m: v.x = -1.0 + _finger.x / m
	if _finger.x > s.x - m: v.x = 1.0 - (s.x - _finger.x) / m
	if _finger.y < m * 2.2: v.y = -1.0 + _finger.y / (m * 2.2)
	if _finger.y > s.y * 0.74: v.y = minf((_finger.y - s.y * 0.74) / 160.0, 1.0)
	if v != Vector2.ZERO:
		var a := view.rig.yaw
		var d := Vector3(v.x * cos(a) + v.y * sin(a), 0, -v.x * sin(a) + v.y * cos(a)) * view.rig.dist * 0.55 * dt
		view.rig.t_focus += d
		_drag_to(_finger)


## Ground tile under the finger, respecting terraces.
func tile_at(screen: Vector2) -> Vector2i:
	var m := view.world.map
	for lv in range(4, -1, -1):
		var p := view.rig.ground_point(screen, lv * m.step)
		var t := Vector2i(floori(p.x), floori(p.z))
		if m.inside(t) and m.region_at(t) != 255 and m.level_at(t) == lv:
			return t
	var p0 := view.rig.ground_point(screen, _goal.y)
	return Vector2i(floori(p0.x), floori(p0.z))


func _on_press(screen: Vector2) -> void:
	if not active():
		return
	_finger = screen
	if job == Job.PAVE:
		_last_paint = -1
		_paint(screen)
		return
	if fixed():
		return
	var p := view.rig.ground_point(screen, _goal.y)
	var c := Vector2(tile) + Vector2.ONE * size * 0.5
	var d := Vector2(p.x, p.z) - c
	var on := BuildingLayer.ray_box(_ghost.global_transform, _ghost.mesh.get_aabb().grow(0.35), view.rig.cam.project_ray_origin(screen), view.rig.cam.project_ray_normal(screen)) < INF
	if on or maxf(absf(d.x), absf(d.y)) < size * 0.5 + 0.7:
		_drag = true
		_grab = c - Vector2(p.x, p.z)
		view.rig.pan_locked = true
		Audio.play("lift", -8.0)


func _on_drag(screen: Vector2, _rel: Vector2) -> void:
	_finger = screen
	if job == Job.PAVE:
		_paint(screen)
	elif _drag:
		_drag_to(screen)


func _drag_to(screen: Vector2) -> void:
	var m := view.world.map
	var got := Vector2i(-99, -99)
	for lv in range(4, -1, -1):
		var p := view.rig.ground_point(screen, lv * m.step)
		var c := Vector2(p.x, p.z) + _grab
		var t := Vector2i(roundi(c.x - size * 0.5), roundi(c.y - size * 0.5))
		var mid := t + Vector2i.ONE * (size / 2)
		if m.inside(mid) and m.region_at(mid) != 255 and m.level_at(mid) == lv:
			got = t
			break
	if got.x == -99:
		var p := view.rig.ground_point(screen, _goal.y)
		got = Vector2i(roundi(p.x + _grab.x - size * 0.5), roundi(p.z + _grab.y - size * 0.5))
	if got != tile and view.world.map.inside(got):
		Audio.play("tick", -14.0)
		_put(got, rot)


func _on_release(_screen: Vector2) -> void:
	if _drag:
		_drag = false
		view.rig.pan_locked = false


## A tap next to the ghost brings it there.
func tap(screen: Vector2) -> void:
	if job == Job.PAVE or fixed():
		return
	var t := tile_at(screen) - Vector2i.ONE * (size / 2)
	if t != tile and view.world.map.inside(t):
		Audio.play("tick", -10.0)
		_put(t, rot)


func _paint(screen: Vector2) -> void:
	var t := tile_at(screen)
	var i := view.world.map.idx(t)
	if i == _last_paint or not view.world.map.inside(t):
		return
	_last_paint = i
	if style == 0 and not city.s.paving.has(i):
		return
	if city.pave(i, style):
		Audio.play("pave", -6.0)
	changed.emit()
