class_name BalloonFlight
extends Node3D
## The balloon between its pad and the clouds: tugs at its ropes, leaves with two aviators, comes back
## from far away with a basket full of presents.

const AWAY := 17.0                     # seconds until it is out of sight
const HOME := 15.0
const TOP := 34.0
const DRIFT := Vector3(-13.0, 0, -9.0)

enum Act {REST, LEAVE, GONE, COME, BACK}

var layer: WorksLayer
var view: CityView
var city: City
var ship: MeshInstance3D
var act := Act.REST
var crew: Array[Agent] = []
var _gift: MeshInstance3D
var _t := 0.0
var _stage := 0


func setup(l: WorksLayer) -> void:
	layer = l
	view = l.view
	city = l.city


func sync(first := false) -> void:
	var b := layer.find("balloon")
	if b == null:
		if is_instance_valid(ship):
			ship.queue_free()
		ship = null
		_stage = 0
		_staff(0)
		return
	var root := layer.body(b)
	if not is_instance_valid(ship) or ship.get_parent() != root:
		ship = MeshInstance3D.new()
		ship.material_override = Models.world_mat
		root.add_child(ship)
		_gift = Models.instance("goods", "gift")
		_gift.position = Vector3(0.95, 0.09, 0.80)
		_gift.scale = Vector3.ONE * 0.62
		root.add_child(_gift)
		_stage = 0
		first = true
	if _stage != b.level:
		_stage = b.level
		ship.mesh = WorksLayer.parts("balloon", b.level)[0]
	if first:
		var x := city.s.balloon
		act = Act.BACK if x.get("back", false) else (Act.GONE if float(x.get("left", 0.0)) > 0.0 else Act.REST)
		_staff(0 if act == Act.REST else 2)
	elif act == Act.BACK and not city.s.balloon.get("back", false):
		act = Act.REST
		_staff(0)
	_gift.visible = act == Act.BACK
	_pose()


func _staff(n: int) -> void:
	while crew.size() > n:
		view.crowd.agents.erase(crew.pop_back())
	while crew.size() < mini(n, 1 if _stage == 1 else 2):
		var a := Agent.new()
		a.guest = true
		a.look = Resident.code(4 + crew.size() * 5, 2 + crew.size(), 1)
		a.hat = view.crowd.gear("captain" if crew.is_empty() else "propeller")
		a.extras = PackedInt32Array([view.crowd.gear("scarf")])
		a.size = 0.72
		a.carried = _aboard.bind(crew.size())
		crew.append(a)
		view.crowd.agents.append(a)


func leave() -> void:
	if not is_instance_valid(ship):
		return
	act = Act.LEAVE
	_t = 0.0
	_staff(2)
	view.fx.dust(center(), 1.2, 16)
	view.crowd.cheer(center(), 9.0, Agent.WAVE, 5.0)


func come() -> void:
	if not is_instance_valid(ship):
		return
	act = Act.COME
	_t = 0.0
	_staff(2)


func center() -> Vector3:
	return (ship.get_parent() as Node3D).global_position


func leaving() -> bool:
	return is_instance_valid(ship) and act == Act.LEAVE


## Where to look for the balloon right now.
func eye() -> Vector3:
	return ship.global_position


## 0 on the pad, 1 out of sight.
func _far() -> float:
	match act:
		Act.LEAVE:
			return clampf(_t / AWAY, 0.0, 1.0)
		Act.GONE:
			return 1.0
		Act.COME:
			return 1.0 - clampf(_t / HOME, 0.0, 1.0)
	return 0.0


func _pose() -> void:
	var k := _far()
	var t := view.world.atmosphere.city_time
	# slow at the ropes, then the wind takes it
	var up := pow(k, 2.0) * TOP + (0.12 * sin(t * 0.9) + 0.12) * (1.0 if _stage < 3 else 0.6) * (0.35 if k == 0.0 else 1.0)
	var root := ship.get_parent() as Node3D
	var drift := root.global_transform.basis.inverse() * (DRIFT * pow(k, 2.6))
	ship.position = Vector3(drift.x, up, drift.z)
	ship.rotation = Vector3(sin(t * 0.7) * 0.022, sin(t * 0.23) * 0.20 + k * 1.4, sin(t * 0.83 + 1.0) * 0.028)
	ship.visible = act != Act.GONE
	ship.set_instance_shader_parameter("fx", Vector4(1, 0, 2, 0) if k > 0.0 else Vector4(1, 0, 0, 0))
	for a in crew:
		a.hidden = act == Act.GONE


func _aboard(a: Agent, _dt: float, i: int) -> void:
	if not is_instance_valid(ship):
		return
	var side := (0.20 if i == 0 else -0.20) if _stage > 1 else 0.0
	a.pos = ship.global_transform * Vector3(side, 0.20 if _stage > 1 else 0.24, 0.06 - i * 0.12)
	a.want_yaw = view.rig.yaw + (0.5 if i == 0 else -0.6)
	a.yaw = a.want_yaw
	a.play(Agent.WAVE if fmod(_t + i * 2.0, 6.0) < 3.6 else Agent.WOW)


func _process(dt: float) -> void:
	if not is_instance_valid(ship):
		return
	_t += minf(dt, 0.1)
	if act == Act.LEAVE and _t >= AWAY:
		act = Act.GONE
	elif act == Act.COME and _t >= HOME:
		act = Act.BACK
		_gift.visible = true
		view.fx.dust(center(), 1.0, 12)
		view.fx.confetti(center() + Vector3(0, 2.0, 0), 34)
		view.crowd.cheer(center(), 8.0)
	_pose()
