class_name WorksLayer
extends Node3D
## Everything that moves on the great works: the carousel and its riders, the globe that follows the
## stars, the clockwork train around the garden and the balloon above the roofs.

const GLOBE_Z := -0.05                 # axis of the globe in the model

var view: CityView
var city: City
var ride: CarouselRide
var rail: RailwayLine
var air: BalloonFlight
var _globe: Node3D
var _keeper: Agent                     # somebody has to look through the telescope
var _aim := 0.0
var _turn := 0.0
var _stare := 0.0
var _due := true


func setup(v: CityView) -> void:
	view = v
	city = v.city
	ride = CarouselRide.new()
	add_child(ride)
	ride.setup(self)
	view.crowd.carousel = ride.ask
	rail = RailwayLine.new()
	add_child(rail)
	rail.setup(self)
	air = BalloonFlight.new()
	add_child(air)
	air.setup(self)
	city.happened.connect(_on_event)
	sync(true)


func mark() -> void:
	_due = true


## Parts of a work that the building layer does not know: they turn, fly or roll.
static func parts(type: String, stage: int) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var ms := Models.meshes(type) if type in Works.ALL else {}
	for k: String in ["turn%d" % stage, "fly%d" % stage]:
		if ms.has(k):
			out.append(ms[k])
	return out


## Finished stage of a work together with its view, null while it is only a plan or a building site.
func find(type: String) -> Building:
	var b := city.first(type)
	return b if b and view.buildings.views.has(b.id) else null


func body(b: Building) -> Node3D:
	return (view.buildings.views[b.id] as BuildingLayer.View).root


## Height of the whole thing, for bubbles and for the camera.
static func height(b: Building) -> float:
	var top := 0.0
	for m in parts(b.type, Defs.tier(b.type, b.level)):
		top = maxf(top, m.get_aabb().end.y)
	return top


func sync(first := false) -> void:
	_due = false
	ride.sync(first)
	rail.sync(first)
	air.sync(first)
	_sync_globe()


func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"ride":
			ride.invite(d.pairs)
		"ride_over":
			ride.over(d.pairs)
		"region", "cargo", "balloon", "placed", "built", "upgrading", "upgraded", "moved", "removed":
			mark()
			if kind == "balloon" and d.get("left", false):
				air.leave()
			elif kind == "balloon" and d.get("back", false):
				air.come()
		"star", "patron":
			if _globe:
				view.fx.sparkle(_globe.global_position + Vector3(0, 3.6, 0), 24, 1.3)


func _process(dt: float) -> void:
	if city == null:
		return
	if _due:
		sync()
	_watch(minf(dt, 0.1))


# --- observatory --------------------------------------------------------------------------------------

func _sync_globe() -> void:
	var b := find("observatory")
	var ms := parts("observatory", b.level) if b else ([] as Array[Mesh])
	if ms.is_empty():
		if is_instance_valid(_globe):
			_globe.queue_free()
		_globe = null
	else:
		if not is_instance_valid(_globe) or _globe.get_parent() != body(b):
			_globe = Node3D.new()
			_globe.position.z = GLOBE_Z
			var m := MeshInstance3D.new()
			m.material_override = Models.world_mat
			m.position.z = -GLOBE_Z
			_globe.add_child(m)
			body(b).add_child(_globe)
		(_globe.get_child(0) as MeshInstance3D).mesh = ms[0]
		_globe.rotation.y = _turn
	if (_globe != null) != (_keeper != null):
		if _keeper:
			view.crowd.agents.erase(_keeper)
			_keeper = null
		else:
			_keeper = Agent.new()
			_keeper.guest = true
			_keeper.look = Resident.code(11, 4, 2)
			_keeper.hat = view.crowd.gear("wizard")
			_keeper.extras = PackedInt32Array([view.crowd.gear("glasses")])
			_keeper.size = 0.84
			_keeper.carried = _keep_watch
			view.crowd.agents.append(_keeper)


## By night the telescope wanders from star to star, by day the globe rests with its slit to the viewer.
func _watch(dt: float) -> void:
	if not is_instance_valid(_globe):
		return
	var h := view.world.atmosphere.hour()
	var dark := h > 20.0 or h < 5.0
	_stare -= dt
	if _stare <= 0.0:
		_stare = randf_range(6.0, 11.0)
		_aim = randf_range(-1.1, 1.5) if dark else 0.62
	var step := clampf(_aim - _turn, -dt * 0.30, dt * 0.30)
	_turn += step * smoothstep(0.0, 0.16, absf(_aim - _turn) + 0.02)
	_globe.rotation.y = _turn
	_keeper.hidden = not dark


func _keep_watch(a: Agent, _dt: float) -> void:
	if not is_instance_valid(_globe):
		return
	# behind the balustrade, next to the eyepiece
	var q := _turn + 0.62
	var t := _globe.global_transform
	var root_yaw: float = (_globe.get_parent() as Node3D).rotation.y
	a.pos = t.origin + Vector3(sin(q + root_yaw), 0, cos(q + root_yaw)) * 1.38 + Vector3(0, 1.86, 0)
	a.want_yaw = root_yaw + _turn + 0.25
	a.yaw = a.want_yaw
	a.play(Agent.WALK if absf(_aim - _turn) > 0.12 else (Agent.WOW if fposmod(_stare, 5.0) > 3.4 else Agent.READ))


# --- for everybody else -------------------------------------------------------------------------------------

## The camera may follow the railway a little beyond the edge of the garden.
func bounds() -> Array:
	if city.count("railway") == 0:
		return []
	var sp := Defs.spot("railway")
	return [[Vector2(float(sp[0]) + 2.0, float(sp[1]) + 2.0), 4.0]]
