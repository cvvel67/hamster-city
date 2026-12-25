class_name Traffic
extends Node3D
## Everything on wheels, shells, ropes and water: snail carts, tin cars, the beetle merchant, the boat, gondolas.

class Ride:
	var node: Node3D
	var kind := ""
	var path := PackedVector3Array()
	var leg := 0
	var speed := 0.6
	var wait := 0.0
	var yaw := 0.0
	var driver: Agent
	var seat := Vector3.ZERO
	var target := 0              # building id
	var stage := ""

var city: City
var world: World
var crowd: Crowd
var fx: Fx
var rides: Array[Ride] = []
var caravan: Ride
var boat: Node3D
var _boat_t := 0.0
var _boat_mode := ""
var _ropes: Array = []           # [a, b, gondola, phase]
var _rope_mesh: MeshInstance3D
var _rope_key := ""
var _check := 0.0
var rng := RandomNumberGenerator.new()

const BOAT_SEA := Vector3(66.0, -0.22, 50.5)


func setup(c: City, w: World, cr: Crowd, f: Fx) -> void:
	city = c
	world = w
	crowd = cr
	fx = f
	_rope_mesh = MeshInstance3D.new()
	_rope_mesh.material_override = Models.world_mat
	_rope_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rope_mesh)
	sync()


func sync() -> void:
	var shops := 0
	for b in city.s.buildings:
		if b.active() and (b.def.has("out") or b.def.has("sell")):
			shops += 1
	var want := 0 if city.s.level < 4 or city.first("market") == null else clampi(shops / 6, 1, 4)
	var cars := 0 if city.s.level < 12 else (1 if city.s.level < 20 else 2)
	_keep("snail_cart", want)
	_keep("tincar", cars)
	_sync_ropes()


func _keep(kind: String, n: int) -> void:
	var have := rides.filter(func(r: Ride) -> bool: return r.kind == kind)
	while have.size() < n:
		have.append(_spawn(kind))
	while have.size() > n:
		var r: Ride = have.pop_back()
		_drop(r)


func _spawn(kind: String) -> Ride:
	var r := Ride.new()
	r.kind = kind
	r.node = Models.instance("vehicles", kind)
	add_child(r.node)
	r.speed = {"snail_cart": 0.62, "tincar": 1.55, "caravan": 0.75}[kind]
	r.seat = {"snail_cart": Vector3(0, 0.30, 0.02), "tincar": Vector3(-0.02, 0.22, -0.05), "caravan": Vector3(0, 0.62, 0.46)}[kind]
	r.driver = Agent.new()
	r.driver.guest = true
	r.driver.look = Resident.code(rng.randi() % 14, rng.randi() % 12, rng.randi() % 8)
	r.driver.size = 0.80
	r.driver.hat = crowd.gear({"snail_cart": "straw", "tincar": "captain", "caravan": "top"}[kind])
	r.driver.play(Agent.ROW if kind == "tincar" else Agent.SIT)
	crowd.agents.append(r.driver)
	var hall := city.first("town_hall")
	var t := city.net.door_of(hall.rect(), hall.rot)
	r.node.position = _at(t)
	rides.append(r)
	r.wait = rng.randf_range(0.0, 4.0)
	return r


func _drop(r: Ride) -> void:
	rides.erase(r)
	crowd.agents.erase(r.driver)
	r.node.queue_free()


func _at(tile: int) -> Vector3:
	if tile < 0:
		return Vector3(48, 0, 65)
	var p := city.net.star.get_point_position(tile)
	return Vector3(p.x, world.map.ground(p), p.y)


func _route(r: Ride, to: int) -> bool:
	var way := soft(city, world, city.net.near(Vector2(r.node.position.x, r.node.position.z)), to)
	if way.size() < 2:
		return false
	r.path = way
	r.leg = 1
	return true


## The way between two tiles with the grid corners rounded into soft bends.
static func soft(town: City, land: World, from: int, to: int) -> PackedVector3Array:
	var pts := town.net.path(from, to)
	if pts.size() < 2:
		return PackedVector3Array()
	var c := Curve3D.new()
	for i in pts.size():
		var p := Vector3(pts[i].x, land.map.ground(pts[i]), pts[i].y)
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 1, pts.size() - 1)]
		var tan := Vector3(b.x - a.x, 0, b.y - a.y) * 0.22
		c.add_point(p, -tan, tan)
	return c.tessellate_even_length(3, 0.3)


## Where strangers step into the town. The usual lane may be walled in by houses and fields, then the
## farthest corner is taken from which the way is open.
static func gate(town: City, land: World, to: int) -> int:
	var usual := town.net.near(land.map.from_uv(-4.0, 12.8))
	if town.net.path(usual, to).size() > 1:
		return usual
	var c := town.net.star.get_point_position(to)
	for r: float in [27.0, 22.0, 17.0, 12.0, 8.0]:
		for k in 14:
			var p := c + Vector2.from_angle(0.7 + k * TAU / 14.0) * r
			var i := town.net.near(p)
			if i >= 0 and town.net.star.get_point_position(i).distance_to(p) < 1.6 and town.net.path(i, to).size() > 1:
				return i
	return usual


func _process(dt: float) -> void:
	if city == null:
		return
	dt = minf(dt, 0.1)
	for r in rides:
		_drive(r, dt)
	_check -= dt
	if _check <= 0.0:
		_check = 1.0
		_caravan_check()
	_boat(dt)
	_gondolas(dt)


func _drive(r: Ride, dt: float) -> void:
	if r.path.size() > 0:
		var left := r.speed * dt
		while left > 0.0 and r.leg < r.path.size():
			var d := r.path[r.leg] - r.node.position
			var l := d.length()
			if l <= left:
				r.node.position = r.path[r.leg]
				r.leg += 1
				left -= l
			else:
				r.node.position += d / l * left
				r.yaw = lerp_angle(r.yaw, atan2(d.x, d.z), 1.0 - exp(-dt * 4.0 * maxf(r.speed, 0.8)))
				left = 0.0
		if r.leg >= r.path.size():
			r.path = PackedVector3Array()
			r.wait = rng.randf_range(3.0, 7.0)
			if r.kind == "tincar":
				fx.dust(r.node.position, 0.3, 5)
	elif r.wait > 0.0:
		r.wait -= dt
	elif r.kind == "caravan":
		pass
	else:
		_next_stop(r)
	r.node.rotation.y = r.yaw
	r.node.set_instance_shader_parameter("fx", Vector4(1, 0, 0.0 if r.path.size() > 0 else 1.0, 0.0))
	var a := r.driver
	a.yaw = r.yaw
	a.want_yaw = r.yaw
	a.pos = r.node.position + Basis(Vector3.UP, r.yaw) * r.seat
	if r.path.is_empty() and r.wait > 2.0:
		a.play(Agent.WAVE)
	else:
		a.play(Agent.ROW if r.kind == "tincar" else Agent.SIT)


## Carts alternate between a workshop and the nearest stall.
func _next_stop(r: Ride) -> void:
	var from := city.by_id.get(r.target) as Building
	var pool: Array[Building] = []
	for b in city.s.buildings:
		if not b.active() or b == from:
			continue
		var hub: bool = b.type in City.FIND_HUB
		if (from == null or from.type in City.FIND_HUB) != hub and (hub or b.def.has("out")):
			pool.append(b)
	if pool.is_empty():
		r.wait = 5.0
		return
	# nobody parks among a guest's luggage
	var open := pool.filter(func(x: Building) -> bool: return crowd.guest == Vector3.INF or _at(city.net.door_of(x.rect(), x.rot)).distance_to(crowd.guest) > 2.2)
	if open.size() > 0:
		pool = open
	pool.sort_custom(func(x: Building, y: Building) -> bool: return x.center().distance_to(Vector2(r.node.position.x, r.node.position.z)) < y.center().distance_to(Vector2(r.node.position.x, r.node.position.z)))
	var b := pool[rng.randi() % mini(pool.size(), 5)]
	r.target = b.id
	if not _route(r, city.net.door_of(b.rect(), b.rot)):
		r.wait = 3.0


# --- beetle merchant --------------------------------------------------------------------

func _caravan_check() -> void:
	var here: bool = city.s.caravan.get("here", false)
	if here and caravan == null:
		caravan = _spawn("caravan")
		var hall := city.first("town_hall")
		var stop := city.net.near(hall.center() + Vector2(-3.4, 3.2))
		caravan.node.position = _at(gate(city, world, stop))
		caravan.wait = 0.0
		if not _route(caravan, stop):
			caravan.node.position = _at(stop)
	elif not here and caravan != null and caravan.path.is_empty():
		if caravan.stage == "leaving":
			_drop(caravan)
			caravan = null
		else:
			caravan.stage = "leaving"
			caravan.wait = 0.0
			if not _route(caravan, gate(city, world, city.net.near(Vector2(caravan.node.position.x, caravan.node.position.z)))):
				_drop(caravan)
				caravan = null


func caravan_pos() -> Vector3:
	return caravan.node.position if caravan and caravan.stage == "" else Vector3.INF


# --- paper boat ----------------------------------------------------------------------------

func _pier(b: Building) -> Vector3:
	return Vector3(b.center().x + 2.1, -0.24, b.center().y + 2.3)


func _boat(dt: float) -> void:
	var h := city.first("harbor")
	if h == null:
		return
	if boat == null:
		boat = Models.instance("boat", ["white", "blue", "news"][int(city.s.boat.get("n", 0)) % 3])
		add_child(boat)
		boat.visible = false
		_boat_mode = "away"
	var docked: bool = city.s.boat.get("left", 1.0) <= 0.0 and not city.s.boat.is_empty()
	if docked and _boat_mode == "away":
		_boat_mode = "in"
		_boat_t = 0.0
		(boat as MeshInstance3D).mesh = Models.mesh("boat", ["white", "blue", "news"][int(city.s.boat.get("n", 0)) % 3])
	elif not docked and _boat_mode in ["dock", "in"]:
		_boat_mode = "out"
		_boat_t = 0.0
	var p := _pier(h)
	var far := BOAT_SEA
	var t := world.atmosphere.city_time
	match _boat_mode:
		"in", "out":
			_boat_t = minf(_boat_t + dt / 9.0, 1.0)
			var k := smoothstep(0.0, 1.0, _boat_t if _boat_mode == "in" else 1.0 - _boat_t)
			var mid := far.lerp(p, 0.5) + Vector3(-3.0, 0, 1.5)
			var q := far.lerp(mid, k).lerp(mid.lerp(p, k), k)
			var ahead := far.lerp(mid, minf(k + 0.04, 1.0)).lerp(mid.lerp(p, minf(k + 0.04, 1.0)), minf(k + 0.04, 1.0))
			var d := ahead - q
			boat.visible = true
			boat.position = q
			if d.length() > 0.01:
				boat.rotation.y = lerp_angle(boat.rotation.y, atan2(d.x, d.z) - PI * 0.5, 1.0 - exp(-dt * 3.0))
			boat.scale = Vector3.ONE * smoothstep(0.0, 0.12, k)
			if _boat_t >= 1.0:
				_boat_mode = "dock" if _boat_mode == "in" else "away"
		"dock":
			boat.visible = true
			boat.scale = Vector3.ONE
			boat.position = p
			boat.rotation.y = lerp_angle(boat.rotation.y, -PI * 0.5, 1.0 - exp(-dt * 2.0))
		"away":
			boat.visible = false
	boat.position.y = -0.24 + sin(t * 1.3 + 1.0) * 0.035
	boat.rotation.x = sin(t * 1.1) * 0.05
	boat.rotation.z = sin(t * 0.9 + 2.0) * 0.04


func boat_pos() -> Vector3:
	return boat.position if boat and _boat_mode == "dock" else Vector3.INF


# --- cableway -------------------------------------------------------------------------------

func _sync_ropes() -> void:
	var tw: Array[Building] = []
	for b in city.s.buildings:
		if b.type == "cable_tower" and b.active():
			tw.append(b)
	var key := ""
	for b in tw:
		key += "%d:%d:%d|" % [b.id, b.pos.x, b.pos.y]
	if key == _rope_key:
		return
	_rope_key = key
	for r: Array in _ropes:
		r[2].queue_free()
	_ropes.clear()
	var joined: Array[Building] = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in tw:
		var best: Building = null
		for o in joined:
			if best == null or o.center().distance_to(b.center()) < best.center().distance_to(b.center()):
				best = o
		if best:
			var a := _top(best)
			var c := _top(b)
			_rope(st, a, c)
			var g := Models.instance("gondola")
			add_child(g)
			_ropes.append([a, c, g, rng.randf()])
		joined.append(b)
	_rope_mesh.visible = _ropes.size() > 0
	if _ropes.size() > 0:
		_rope_mesh.mesh = st.commit()


func _top(b: Building) -> Vector3:
	return Vector3(b.center().x, world.map.height_of(b.pos) + 5.2, b.center().y)


static func _sag(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) - Vector3(0, 4.0 * t * (1.0 - t) * minf(a.distance_to(b) * 0.035, 0.9), 0)


func _rope(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var side := (b - a).cross(Vector3.UP).normalized()
	var n := 14
	for i in n:
		var p := _sag(a, b, float(i) / n)
		var q := _sag(a, b, float(i + 1) / n)
		for e: Array in [[side * 0.028, Vector3.UP], [Vector3.UP * 0.028, side]]:
			for v: Vector3 in [p - e[0], p + e[0], q + e[0], p - e[0], q + e[0], q - e[0]]:
				st.set_normal(e[1])
				st.set_color(Color("6b4a36"))
				st.add_vertex(v)


func _gondolas(dt: float) -> void:
	for r: Array in _ropes:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		r[3] = fposmod(r[3] + dt * 1.6 / (2.0 * a.distance_to(b)), 1.0)
		var t := smoothstep(0.04, 0.46, r[3]) - smoothstep(0.54, 0.96, r[3])
		var p := _sag(a, b, t)
		var g: Node3D = r[2]
		g.position = p
		g.rotation.y = atan2(b.x - a.x, b.z - a.z) + PI * 0.5
		g.rotation.z = sin(world.atmosphere.city_time * 1.4 + a.x) * 0.06
