class_name RailwayLine
extends Node3D
## The clockwork railway: a trestle around the whole garden that grows with every opened region, its
## stops and the train that goes back and forth, or round and round once the ring is closed.

const ACC := 0.75
const PACE := [0.0, 1.25, 1.6, 2.1]    # tiles per second at each stage
const LONG := {"pump": 1.22, "loco": 1.98, "tender": 0.98, "goods": 1.44, "people": 1.44, "mail": 1.44}
const PIER := 6                        # every how many pieces of track the trestle stands on a leg
const HATS := ["straw", "bow", "beret", "top", "flower", "winter", "sprout", "post", "bandana"]

class Car:
	var node: MeshInstance3D
	var kind := ""
	var off := 0.0                     # tiles from the middle of the train
	var riders: Array[Agent] = []

var layer: WorksLayer
var view: CityView
var city: City
var cars: Array[Car] = []
var stage := 0
var u := 0.0                           # middle of the train, in points of the line
var way := 1
var speed := 0.0
var riding := false                    # the player sits on the train
var _pts := PackedVector3Array()
var _step := 0.5
var _long := 0.0
var _lo := 0.0
var _hi := 0.0
var _ring := false
var _stops: Array[float] = []
var _names: Array[String] = []
var _next := 0
var _hold := 3.0
var _key := ""
var _track: MultiMeshInstance3D
var _piers: MultiMeshInstance3D
var _halts: MultiMeshInstance3D
var _ends: MultiMeshInstance3D
var _back := []
var _joint := 0.0


func setup(l: WorksLayer) -> void:
	layer = l
	view = l.view
	city = l.city
	var d := Works.line()
	_step = float(d.step)
	for p: Array in d.points:
		_pts.append(Vector3(p[0], p[1], p[2]))
	_track = _many("track", false)
	_track.set_instance_shader_parameter("fx", Vector4(1, 0, 2, 0))
	_piers = _many("pier", false)
	_piers.material_override = view.world.wall_mat
	_halts = _many("halt", true)
	_ends = _many("buffer", true)


func _many(part: String, shadow: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = Models.mesh("train", part)
	mi.material_override = Models.world_mat
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


static func _fill(mi: MultiMeshInstance3D, list: Array[Transform3D]) -> void:
	mi.visible = list.size() > 0
	mi.multimesh.instance_count = list.size()
	for i in list.size():
		mi.multimesh.set_instance_transform(i, list[i])


# --- the line -----------------------------------------------------------------------------------------------

func at(x: float) -> Vector3:
	var k := _pts.size()
	x = fposmod(x, k)
	var i := int(x)
	return _pts[i % k].lerp(_pts[(i + 1) % k], x - i)


func sync(first := false) -> void:
	var b := layer.find("railway")
	stage = b.level if b else 0
	var key := "%d %s %s" % [stage, city.works.cargo(), city.works.reach()]
	if key == _key:
		return
	var grown := _key != "" and not first and stage > 0
	_key = key
	if stage == 0:
		for m in [_track, _piers, _halts, _ends]:
			m.visible = false
		_couple([])
		leave()
		return
	var kind := city.works.cargo()
	_couple([["pump", kind], ["pump", kind, "goods" if kind == "mail" else kind], ["loco", "tender", kind, kind, "people" if kind == "mail" else kind]][stage - 1])
	_lay(grown)


## Works out which part of the ring exists and puts the pieces down.
func _lay(grown: bool) -> void:
	var line := Works.line()
	var k := _pts.size()
	var run := {}
	for r: Array in line.runs:
		run[r[0]] = [float(r[1]), float(r[2])]
	var reach := city.works.reach()
	var bound := next_name()
	_ring = city.works.closed()
	_stops.clear()
	_names.clear()
	var x: float = run[reach[0]][0]
	_lo = x
	for id: String in reach:
		_stops.append(x + fposmod(float(line.stops[id]) - run[id][0], k))
		_names.append(id)
		x += run[id][1]
	_hi = x
	var tail := (_long * 0.5 + 0.9) / _step
	if _ring:
		u = fposmod(u, k)
	else:
		_lo = _stops[0] - tail
		_hi = _stops[-1] + tail
	if u < _lo or u > _hi or cars.is_empty() or not grown:
		u = _stops[_names.find("polana")]
		_next = _names.find("polana")
		_hold = 4.0
		speed = 0.0
	else:
		# the train keeps rolling to where it was going, whatever has been added at either end
		_next = maxi(_names.find(bound), 0)
		if _ring:
			way = 1
		elif speed > 0.0 or _hold <= 0.0:
			way = 1 if _stops[_next] >= u else -1
	var track: Array[Transform3D] = []
	var piers: Array[Transform3D] = []
	var from := ceili(_lo)
	var to := from + k if _ring else floori(_hi)
	for i in range(from, to):
		var a := at(i)
		var b := at(i + 1)
		track.append(_along((a + b) * 0.5, b - a, a.distance_to(b) / 0.5))
		if (i - from) % PIER == 2:
			piers.append(_along(a, Vector3(b.x - a.x, 0, b.z - a.z), 1.0))
	_fill(_track, track)
	_fill(_piers, piers)
	var halts: Array[Transform3D] = []
	for i in _stops.size():
		if _names[i] != "polana":
			halts.append(stop(_names[i]))
	_fill(_halts, halts)
	var ends: Array[Transform3D] = []
	if not _ring:
		ends.append(_along(at(from + 0.4), at(from) - at(from + 1.0), 1.0))
		ends.append(_along(at(to - 0.4), at(to) - at(to - 1.0), 1.0))
	_fill(_ends, ends)
	if grown:
		for h in halts:
			view.fx.confetti(h.origin + Vector3(0, 1.4, 0), 18, 0.8)


static func _along(p: Vector3, dir: Vector3, long: float) -> Transform3D:
	var f := dir.normalized()
	var r := Vector3.UP.cross(f).normalized()
	return Transform3D(Basis(r, f.cross(r), f * long), p)


## Platform of a region, its front to the rails.
func stop(id: String) -> Transform3D:
	var i := float(Works.line().stops[id])
	var p := at(i)
	var t := at(i + 1.0) - at(i - 1.0)
	var out := Vector3(t.z, 0, -t.x).normalized()
	for r in view.world.map.regions:
		if r.id == id and out.dot(Vector3(p.x - float(r.cx), 0, p.z - float(r.cz))) < 0.0:
			out = -out
	return Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(p.x, p.y, p.z) - out * 1.12)


# --- the train --------------------------------------------------------------------------------------------------

func _couple(kinds: Array) -> void:
	if cars.map(func(c: Car) -> String: return c.kind) == kinds:
		return
	for c in cars:
		c.node.queue_free()
		for a in c.riders:
			view.crowd.agents.erase(a)
	cars.clear()
	_long = 0.0
	for id: String in kinds:
		_long += LONG[id]
	var x := _long * 0.5
	for id: String in kinds:
		var c := Car.new()
		c.kind = id
		c.off = x - LONG[id] * 0.5
		x -= LONG[id]
		c.node = Models.instance("train", id)
		add_child(c.node)
		cars.append(c)
		match id:
			"pump":
				for i in 2:
					_seat(c, Vector3(0, 0.285, 0.40 - 0.80 * i), PI * (1 - i), "captain" if i == 0 else "thimble", Agent.ROW)
			"tender":
				_seat(c, Vector3(0, 0.62, 0.10), 0.0, "captain", Agent.SIT)
			"people":
				for i in 3:
					_seat(c, Vector3(0.0, 0.565, 0.40 - 0.40 * i), 0.0, HATS[randi() % HATS.size()], Agent.SIT)


func _seat(c: Car, p: Vector3, turn: float, hat: String, clip: int) -> void:
	var a := Agent.new()
	a.guest = true
	a.look = Resident.code(randi() % 14, randi() % 12, randi() % 8)
	a.hat = view.crowd.gear(hat)
	a.size = 0.74
	a.seed = randi() % 1000
	a.phase = PI * 0.5 if turn > 1.0 else 0.0
	a.carried = _ride.bind(c, p, turn, clip)
	a.play(clip)
	c.riders.append(a)
	view.crowd.agents.append(a)


func _ride(a: Agent, dt: float, c: Car, p: Vector3, turn: float, clip: int) -> void:
	a.pos = c.node.transform * p
	a.yaw = atan2(c.node.basis.z.x, c.node.basis.z.z) + turn
	a.want_yaw = a.yaw
	if clip == Agent.ROW:
		a.play(Agent.ROW if speed > 0.05 else (Agent.WAVE if fmod(a.phase, 6.0) < 3.0 else Agent.GROOM), 0.5 + speed * 0.7)
		return
	a.fidget -= dt
	if a.fidget <= 0.0:
		var wave := randf() < (0.35 if speed > 0.05 else 0.7)
		a.play(Agent.WAVE if wave else Agent.SIT)
		a.fidget = randf_range(1.8, 3.2) if wave else randf_range(3.0, 8.0)


func _process(dt: float) -> void:
	if stage == 0 or cars.is_empty():
		return
	dt = minf(dt, 0.1)
	_drive(dt)
	for i in cars.size():
		var c := cars[i]
		var x := u + c.off / _step
		var a := at(x + 0.36 / _step)
		var b := at(x - 0.36 / _step)
		c.node.transform = _along((a + b) * 0.5 + Vector3(0, sin((x + i) * 1.3) * 0.006 * speed, 0), a - b, 1.0)
		# wheels stand, roll or roll backwards; nothing that moves collects snow
		c.node.set_instance_shader_parameter("fx", Vector4(1, 0, 1.0 if speed < 0.02 else (0.0 if way > 0 else 2.0), 0))
	if riding:
		_look(dt)


func _drive(dt: float) -> void:
	if _hold > 0.0:
		_hold -= dt
		if _hold <= 0.0:
			_choose()
			if stage >= 2:
				_noise("whistle", -9.0)
		return
	var goal := _stops[_next]
	var left := (fposmod(goal - u, _pts.size()) if _ring else absf(goal - u)) * _step
	speed = minf(move_toward(speed, PACE[stage], ACC * dt), maxf(sqrt(2.0 * ACC * left), 0.06))
	if left <= speed * dt:
		u = fposmod(goal, _pts.size()) if _ring else goal
		speed = 0.0
		_hold = 9.0 if _names[_next] == "polana" else 5.0
		_noise("bell", -14.0)
		return
	u += way * speed * dt / _step
	_joint += speed * dt
	if _joint > 1.7:
		_joint = 0.0
		_noise("clack", -13.0 if riding else -17.0)


## Round and round on the closed ring, otherwise back and forth between the ends.
func _choose() -> void:
	if _stops.size() < 2:
		way = -way
		_stops[0] = _stops[0]
		_hold = 6.0
		return
	if _ring:
		way = 1
		_next = (_next + 1) % _stops.size()
		return
	if _next + way < 0 or _next + way >= _stops.size():
		way = -way
	_next += way


func _noise(n: String, db: float) -> void:
	if view.rig.dist < 60.0:
		var d := spot().distance_to(view.rig.focus)
		if d < 26.0:
			Audio.play(n, db - d * 0.55 - maxf(view.rig.dist - 20.0, 0.0) * 0.2)


func spot() -> Vector3:
	return at(u)


func next_name() -> String:
	return _names[_next] if _names.size() > _next else "polana"


func moving() -> bool:
	return speed > 0.05


## Where the train is on the ring of stops: 2.5 = half way between the third and the fourth, -1 = nowhere.
func along() -> float:
	if stage == 0 or _stops.is_empty():
		return -1.0
	var line := Works.line()
	var k := _pts.size()
	var x := fposmod(u, k)
	for i in Works.RING.size():
		var a := float(line.stops[Works.RING[i]])
		var b := float(line.stops[Works.RING[(i + 1) % Works.RING.size()]])
		var long := fposmod(b - a, k)
		if fposmod(x - a, k) <= long:
			return i + fposmod(x - a, k) / long
	return -1.0


func pick(screen: Vector2, reach := 74.0) -> bool:
	if stage == 0:
		return false
	for c in cars:
		var p := c.node.position + Vector3(0, 0.45, 0)
		if not view.rig.cam.is_position_behind(p) and view.rig.cam.unproject_position(p).distance_to(screen) < reach:
			return true
	return false


# --- a ride along -------------------------------------------------------------------------------------------------

## The camera takes a seat: it stays outside of the garden and lets the whole town pass by.
func board() -> void:
	if stage == 0 or riding:
		return
	riding = true
	_back = [view.rig.t_focus, view.rig.t_dist, view.rig.t_yaw]
	view.rig.bounds = []
	view.rig.seated = true
	view.rig.glance = 0.0
	view.rig.t_dist = 17.0
	view.rig.follow = func() -> Variant: return spot() + Vector3(0, 0.9, 0) if riding else null
	_hold = minf(_hold, 1.2) if _hold > 0.0 else _hold


func leave() -> void:
	if not riding:
		return
	riding = false
	view.rig.seated = false
	view.rig.bounds = view.world.camera_bounds() + layer.bounds()
	view.rig.t_yaw = _back[2]
	view.rig.fly_to(_back[0], _back[1])


func _look(dt: float) -> void:
	var c := Vector3.ZERO
	var m := view.world.map
	var n := 0
	for r in m.regions:
		if city.s.regions.has(r.id):
			c += Vector3(float(r.cx), 0, float(r.cz))
			n += 1
	c /= maxf(n, 1)
	var p := spot()
	if view.rig.fingers == 0:
		view.rig.glance *= exp(-dt * 0.35)
	var want := atan2(p.x - c.x, p.z - c.z) - way * 0.30 + view.rig.glance
	view.rig.t_yaw = lerp_angle(view.rig.t_yaw, want, 1.0 - exp(-dt * 0.9))
