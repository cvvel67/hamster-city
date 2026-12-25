class_name FeastLayer
extends Node3D
## The gramophone square through the year: the record that turns, the centrepiece as far as it has been
## prepared, a coloured pebble for every feast danced here and small things beside the doors of a town
## that is looking forward to something.

signal over(got: Dictionary)           # the dance has ended

const TOP := 0.10                      # height of the record above the grass
const PEBBLES := {"spring": Color("f7a5b8"), "summer": Color("f6c445"), "autumn": Color("ee7f35"), "winter": Color("86c5ea")}
const MOST := 72
const ARM := 0.55                      # how far the needle swings out while the record rests

var view: CityView
var city: City
var hold: Node3D                       # moves and bounces with the building
var record: MeshInstance3D
var arm: MeshInstance3D
var parts: Array[MeshInstance3D] = []  # centrepiece, ornaments, lights
var party: FeastScene
var _stones: MultiMeshInstance3D
var _porch: MultiMeshInstance3D
var _doors: Array = []                 # [Transform3D, seconds until it pops up]
var _names := ["", "", ""]
var _half := -1                        # the part that is being worked on
var _speed := 0.0
var _note := 0.0
var _due := true
var _lit := ""
var _shown := ""                       # season and step the doors are dressed for
var _grow := 99.0


func setup(v: CityView) -> void:
	view = v
	city = v.city
	hold = Node3D.new()
	add_child(hold)
	record = Models.instance("square", "record")
	record.set_instance_shader_parameter("fx", Vector4(1, 0, 2, 0))       # somebody sweeps it every morning
	hold.add_child(record)
	arm = Models.instance("square", "arm")
	arm.position = Vector3(1.36, 0, -1.10)
	arm.rotation.y = ARM
	hold.add_child(arm)
	for i in 3:
		var p := MeshInstance3D.new()
		p.material_override = Models.world_mat
		p.visible = false
		hold.add_child(p)
		parts.append(p)
	_stones = _many(Models.mesh("feasts", "stone"), true)
	hold.add_child(_stones)
	_porch = _many(null, false)
	add_child(_porch)
	sync()
	_grow = 99.0


func _many(m: Mesh, tinted: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.use_colors = tinted
	mi.multimesh.mesh = m
	mi.material_override = Models.world_mat
	return mi


func mark() -> void:
	_due = true


func center() -> Vector3:
	return view.buildings.center_of(city.feasts.square())


## Bubble and photograph look at the middle of what stands on the record.
func top() -> Vector3:
	return center() + Vector3(0, 2.4 if city.feasts.step() == 0 else 4.3, 0)


# --- what stands on the record -----------------------------------------------------------------------

func sync() -> void:
	_due = false
	var sq := city.feasts.square()
	hold.visible = sq != null
	if sq == null:
		_light(false)
		_dress_up()
		return
	var f := city.feasts
	var look := "abc"[f.look()]
	_half = f.step() if f.working() else -1
	var want := ["%s_1" % city.season, "%s_2%s" % [city.season, look], "%s_3" % city.season]
	for i in 3:
		var on := i < f.step() or i == _half
		var p := parts[i]
		if on and _names[i] != want[i]:
			_names[i] = want[i]
			p.mesh = Models.mesh("feasts", want[i])
			p.set_instance_shader_parameter("site_top", p.mesh.get_aabb().end.y)
		p.visible = on and not (party and party.hides(i))
		p.material_override = Models.site_mat if i == _half else Models.world_mat
		p.set_instance_shader_parameter("fx", Vector4(1, 0, 0, 0))
		# faces and flowers look at the player no matter how the square has been turned
		p.rotation.y = -sq.rot * PI * 0.5 if i < 2 else 0.0
	_pebbles()
	_light(f.step() >= Feasts.STEPS)
	_dress_up()


## A row of coloured pebbles along the rim: one for every feast, oldest first.
func _pebbles() -> void:
	var list := []
	var most := 0
	for x: Dictionary in Defs.feasts:
		most = maxi(most, city.feasts.years(x.id))
	for year in most:
		for x: Dictionary in Defs.feasts:
			if city.feasts.years(x.id) > year:
				list.append(PEBBLES[x.id])
	var mm := _stones.multimesh
	var n := mini(list.size(), MOST)
	if mm.instance_count < n or mm.instance_count == 0:
		mm.instance_count = MOST
	mm.visible_instance_count = n
	for i in n:
		# the first circle lies on the sand, the second one outside of it
		var a := deg_to_rad(52.0) + (i % 36) * TAU / 36.0
		var r := 1.93 if i < 36 else 2.10
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * (1.25 if i < 36 else 1.1)), Vector3(sin(a) * r, 0.055 if i < 36 else 0.0, cos(a) * r)))
		mm.set_instance_color(i, list[i].srgb_to_linear())


func _light(on: bool) -> void:
	var k := ""
	if on:
		var c := center()
		k = "%s" % c
		if k != _lit:
			view.buildings.show_fire("feast", [Vector2(c.x, c.z), 4.4, 0.9, c.y])
	elif _lit != "":
		view.buildings.hide_fire("feast")
	_lit = k


# --- beside the doors -----------------------------------------------------------------------------------

## Homes first, then the workshops, at last everything with a door.
func _dress_up() -> void:
	var f := city.feasts
	var step := f.step() if f.square() else 0
	var now := "%s%d" % [city.season, step]
	if now != _shown:
		_grow = 0.0 if step > 0 and _shown != "" else 99.0
	_shown = now
	_doors.clear()
	_porch.visible = step > 0
	if step == 0:
		return
	var c := center()
	for b in city.s.buildings:
		var cat: String = b.def.cat
		if b.phase == Building.Phase.BUILDING or cat == "raw" or b.type in ["square", "cable_tower", "harbor"]:
			continue
		if cat == "home" or step >= 3 or (step == 2 and cat == "craft"):
			var x := _beside(b)
			_doors.append([x, x.origin.distance_to(c) * 0.07])
	var mm := _porch.multimesh
	mm.mesh = Models.mesh("feasts", "porch_" + city.season)
	mm.instance_count = _doors.size()
	_pop(_grow)


## A spot next to the door that the shop sign has left free, on the viewer's side.
func _beside(b: Building) -> Transform3D:
	var h := b.size() * 0.5
	var turn := -b.rot * PI * 0.5
	var sign_ := Vector2.INF
	if b.spec != "":
		var s := view.buildings.sign_spot(b).origin
		sign_ = Vector2(s.x, s.z) - b.center()
	var best := Vector2.ZERO
	var top_ := -INF
	for o: Vector2 in [Vector2(0.62, h - 0.02), Vector2(-0.62, h - 0.02), Vector2(h * 0.72 + 0.1, h - 0.06), Vector2(-h * 0.72 - 0.1, h - 0.06), Vector2(h - 0.06, h * 0.45), Vector2(-h + 0.06, h * 0.45)]:
		if absf(o.x) > h - 0.05:
			continue
		var p := o.rotated(turn)
		var v := (p.x + p.y) * 0.30 - absf(o.x) * 0.15 - (0.5 if o.y < h - 0.1 else 0.0)
		if sign_ != Vector2.INF:
			v -= maxf(0.8 - p.distance_to(sign_), 0.0) * 3.0
		if v > top_:
			top_ = v
			best = p
	var c := b.center() + best
	return Transform3D(Basis(Vector3.UP, PI * 0.25 + (b.id % 5 - 2) * 0.16), Vector3(c.x, view.world.map.height_of(b.pos), c.y))


func _pop(time: float) -> void:
	var mm := _porch.multimesh
	for i in _doors.size():
		var k := clampf((time - float(_doors[i][1])) / 0.35, 0.0, 1.0)
		var x: Transform3D = _doors[i][0]
		x.basis = x.basis.scaled(Vector3.ONE * maxf(k * (1.0 + 0.35 * sin(k * PI)), 0.001) * 1.12)
		mm.set_instance_transform(i, x)


# --- every frame -------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if city == null:
		return
	if _due or not _shown.begins_with(city.season):
		sync()
	if _grow < 9.0:
		_grow += dt
		_pop(_grow)
	var sq := city.feasts.square()
	if sq == null or not view.buildings.views.has(sq.id):
		return
	hold.transform = (view.buildings.views[sq.id] as BuildingLayer.View).root.transform
	if _half >= 0:
		var all: float = city.feasts.plan().steps[_half].time
		parts[_half].set_instance_shader_parameter("fx", Vector4(clampf(1.0 - float(city.feasts.at().left) / all, 0.0, 1.0), 0, 0, 0))
	# on the day of the feast the record goes on playing for whoever is still around
	var plays := party != null or (city.feasts.held() and not view.world.atmosphere.is_night())
	_speed = move_toward(_speed, (0.55 if party else 0.20) if plays else 0.0, dt * 0.35)
	record.rotation.y = fposmod(record.rotation.y - _speed * dt, TAU)
	arm.rotation.y = lerp_angle(arm.rotation.y, 0.0 if plays else ARM, 1.0 - exp(-dt * 3.0))
	if plays:
		_note -= dt
		if _note <= 0.0:
			_note = 0.55 if party else 1.6
			if view.rig.dist < 40.0:
				view.fx.notes(hold.transform * Vector3(1.05, 1.95, -0.95), 1)


# --- the dance -------------------------------------------------------------------------------------------------

## Calls the town together. `what` is a season or "ball" for the great festival.
func dance(what: String, got: Dictionary) -> FeastScene:
	if party:
		party.stop()
	var sq := city.feasts.square()
	if sq == null:
		return null
	view.moments.clear()
	view.world.atmosphere.stay = true
	var sc := FeastScene.make(what)
	sc.layer = self
	sc.got = got
	sc.turn = sq.rot * PI * 0.5
	view.moments.stage(sc, center(), _dancers(sc.wants))
	party = sc
	sync()
	return sc


func ended(sc: FeastScene) -> void:
	if party != sc:
		return
	party = null
	_due = true
	view.world.atmosphere.release()
	over.emit(sc.got)


## Whoever lives closest comes first, even from bed; the smallest ones watch.
func _dancers(n: int) -> Array[Agent]:
	var pool := []
	var c := center()
	for a in view.crowd.agents:
		if a.rid > 0 and a.scene == null and not a.pose and not a.kid:
			pool.append([a.pos.distance_to(c) + (6.0 if a.hidden else 0.0), a])
	var nearer := func(x: Array, y: Array) -> bool: return x[0] < y[0]
	pool.sort_custom(nearer)
	pool = pool.slice(0, n * 2 + 6)
	# a gate or a row of houses can make a short distance long, so the way on foot decides
	var goal := city.net.near(Vector2(c.x, c.z))
	for e: Array in pool:
		var way := city.net.path(city.net.near(Vector2(e[1].pos.x, e[1].pos.z)), goal)
		var walk := 0.0
		for i in range(1, way.size()):
			walk += way[i].distance_to(way[i - 1])
		e[0] = walk + (4.0 if e[1].hidden else 0.0) if way.size() > 0 else 999.0
	pool.sort_custom(nearer)
	var out: Array[Agent] = []
	for e: Array in pool.slice(0, n):
		out.append(e[1])
	return out
