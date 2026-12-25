class_name Visitors
extends Node3D
## The guest of the town as a little actor: comes in from the woods, unpacks next to the square, keeps
## busy in their own way, talks with hands and eyes and leaves again. There is only one guest at a
## time, so everything is moved by plain code instead of a skeleton.

enum Act {NONE, COME, STAY, LEAVE}

const SPEED := {"waddle": 1.05, "hop": 1.45, "slide": 0.85, "scurry": 1.5}
const BEAT := {"waddle": 8.0, "hop": 6.2, "slide": 4.2, "scurry": 15.0}
const FLY := 3.2                      # seconds in the air
const DIG := 2.6                      # seconds under the ground
const REACH := 18                     # tiles around the clock in which a camp may lie

var view: CityView
var city: City
var act := Act.NONE
var id := ""
var place := Vector3.INF              # middle of the camp
var stand := Vector3.ZERO             # where the guest spends the visit
var talking := false                  # the conversation is open: eyes to the player
var _way := Vector2(0.7, 0.7)         # towards the player when the camp was pitched
var _before := []                     # where the camera was before it leaned in
var root: Node3D
var _frame: Node3D
var _eyes: MeshInstance3D
var _arms: Array[MeshInstance3D] = []
var _camp: MeshInstance3D
var _gait := ""
var _top := 1.2
var _path := PackedVector3Array()
var _leg := 0
var _from := Vector3.ZERO
var _yaw := 0.0
var _want := 0.0
var _t := 0.0                         # seconds in the present act
var _beat := 0.0
var _moving := false
var _blink := 2.0
var _joy := 0.0
var _speak := 0.0
var _fuss := 0.0
var _open := 0.0                      # how far the camp is unpacked
var _y := 0.0
var _roll := 0.0
var _nod := 0.0
var _fat := 0.0                       # squash > 0, stretch < 0
var _hand := [Vector3.ZERO, Vector3.ZERO]
var _shown := [Vector3.ZERO, Vector3.ZERO]


func setup(v: CityView) -> void:
	view = v
	city = v.city
	city.happened.connect(_on_event)
	if city.guests.here():
		_enter(true)


func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"guest":
			_enter(false)
		"guest_talk":
			glad(d)
		"guest_gone":
			_leave()
		"placed", "moved", "decor", "decor_moved", "built":
			make_room()


func here() -> bool:
	return act == Act.STAY


## Straight to the square, for a player who comes back or does not want to wait.
func settle() -> void:
	if not city.guests.here():
		_drop()
	elif act == Act.NONE or act == Act.LEAVE or id != city.guests.who():
		_enter(true)
	elif act == Act.COME:
		_arrive()
		_open = 1.0


# --- place ----------------------------------------------------------------------------------------

func near(p: Vector3, d: float) -> bool:
	return act != Act.NONE and place != Vector3.INF and place.distance_to(p) < d


## Near the clock, on open grass and in plain sight: a guest stays for a while and wants to be found.
func _find_place() -> void:
	var hall := city.first("town_hall")
	var c := hall.center()
	var m := view.world.map
	var yaw := view.rig.t_yaw
	var way := Vector2(sin(yaw), cos(yaw))
	var door := city.net.door_of(hall.rect(), hall.rot)
	_way = way
	var list := []
	for z in range(int(c.y) - REACH, int(c.y) + REACH + 1):
		for x in range(int(c.x) - REACH, int(c.x) + REACH + 1):
			var t := Vector2i(x, z)
			var d := Vector2(x + 0.5, z + 0.5) - c
			if d.length() < REACH and roomy(t, way):
				list.append([d.length() * 0.6 - d.normalized().dot(way) * 1.5 + view.moments.plants(t) * 0.8 + city.s.wear_map[m.idx(t)] * 0.008, t])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	place = Vector3.INF
	var best := INF
	for e: Array in list:
		if e[0] >= best:
			break
		var t: Vector2i = e[1]
		var p := Vector3(t.x + 0.5, m.height_of(t), t.y + 0.5)
		if view.moments.live.any(func(s: StreetScene) -> bool: return s.at.distance_to(p) < 4.0):
			continue
		var v: float = e[0] + view.sight.hidden(p, yaw, 0.70) * 7.0
		if v < best:
			v += view.sight.hidden(p, yaw + view.sight.turn(p, yaw, 0.42), 0.42, 8.0) * 9.0
		if v < best and city.net.path(door, m.idx(t)).is_empty():
			v += 12.0
		if v < best:
			best = v
			place = p
	if place == Vector3.INF:
		var t := city.net.star.get_point_position(door)
		place = Vector3(t.x, m.ground(t), t.y)
	stand = place + _turned(Vector3(-0.62, 0, 0.30))


## The camp lies across the view: the corners in front and behind may be taken.
func roomy(t: Vector2i, way: Vector2) -> bool:
	var m := view.world.map
	if not m.inside(t) or not city.s.regions.has(city.grid.region_id(t)):
		return false
	var h := m.level_at(t)
	for z in range(-1, 2):
		for x in range(-1, 2):
			if absf(Vector2(x, z).dot(way)) < 1.2 and not view.moments.open_tile(t + Vector2i(x, z), h):
				return false
	return true


## Hamsters walk around the luggage instead of through it.
func _reserve(on: bool) -> void:
	if place == Vector3.INF:
		return
	var m := view.world.map
	for z in range(-1, 2):
		for x in range(-1, 2):
			var i := m.idx(Vector2i(int(place.x) + x, int(place.z) + z))
			if city.net.star.has_point(i):
				city.net.star.set_point_weight_scale(i, 9.0 if on else city.net.weight(city.grid, city.s.wear_map, i))


func _turned(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, view.rig.t_yaw)


## Somebody has built on the camping ground: the camp moves on.
func make_room() -> void:
	if act == Act.NONE or act == Act.LEAVE:
		return
	if roomy(Vector2i(int(place.x), int(place.z)), _way):
		_reserve(act == Act.STAY)
		return
	var before := act
	_find_place()
	if before == Act.COME and _path.size() > 0:
		_route(root.position, stand)
		return
	_arrive()


# --- coming and going --------------------------------------------------------------------------------

func _make() -> void:
	_drop()
	id = city.guests.who()
	var look: Dictionary = Defs.guest_look[id]
	_gait = look.gait
	root = Node3D.new()
	add_child(root)
	_frame = Node3D.new()
	root.add_child(_frame)
	var body := Models.instance("guests", id)
	_top = body.mesh.get_aabb().end.y
	_frame.add_child(body)
	_eyes = Models.instance("guests", id + "_e")
	_eyes.position.y = look.eyes
	_frame.add_child(_eyes)
	_arms.clear()
	if look.has("arm"):
		for k in 2:
			var a := Models.instance("guests", id + ["_l", "_r"][k])
			a.position = Vector3(look.arm[0] * (k * 2 - 1), look.arm[1], look.arm[2])
			_frame.add_child(a)
			_arms.append(a)
	_camp = Models.instance("guests", id + "_camp")
	_camp.visible = false
	add_child(_camp)
	_open = 0.0
	_moving = false
	_joy = 0.0
	_speak = 0.0


func _drop() -> void:
	for n: Node3D in [root, _camp]:
		if n and is_instance_valid(n):
			n.queue_free()
	root = null
	_camp = null
	_arms.clear()
	act = Act.NONE


func _enter(settled: bool) -> void:
	_make()
	_find_place()
	_t = 0.0
	act = Act.COME
	_path = PackedVector3Array()
	if settled:
		_arrive()
		_open = 1.0
		return
	match id:
		"wrobel":
			_from = place + _turned(Vector3(-9.0, 9.0, -13.0))
			root.position = _from
		"kret":
			_from = stand
			root.position = stand - Vector3(0, 1.6, 0)
		_:
			root.position = _woods()
			if not _route(root.position, stand):
				_arrive()


func _route(a: Vector3, b: Vector3) -> bool:
	_path = Traffic.soft(city, view.world, city.net.near(Vector2(a.x, a.z)), city.net.near(Vector2(b.x, b.z)))
	_leg = 1
	if _path.size() < 2:
		return false
	_path.append(b)
	return true


func _arrive() -> void:
	act = Act.STAY
	_t = 0.0
	_moving = false
	_path = PackedVector3Array()
	root.position = stand
	_camp.position = place + _turned(Vector3(0.55, 0, -0.15))
	_camp.rotation.y = view.rig.t_yaw - 0.12
	_camp.visible = true
	_fuss = 3.0
	if near_camera():
		view.fx.dust(_camp.position, 0.7, 12)
		Audio.play("pop", -10.0, 0.9)
	_reserve(true)
	view.crowd.guest = place
	view.crowd.cheer(place, 7.0, Agent.WAVE, 1.8)


func _leave() -> void:
	if act == Act.NONE:
		return
	if act == Act.COME:
		_drop()
		return
	act = Act.LEAVE
	_t = 0.0
	_reserve(false)
	view.crowd.guest = Vector3.INF
	view.crowd.cheer(place, 7.0, Agent.WAVE, 2.0)
	if near_camera():
		view.fx.dust(_camp.position, 0.7, 10)
	_path = PackedVector3Array()
	if id == "wrobel":
		_from = root.position + _turned(Vector3(11.0, 10.0, -11.0))
	elif id != "kret" and not _route(root.position, _woods()):
		_drop()


func _woods() -> Vector3:
	var edge := city.net.star.get_point_position(Traffic.gate(city, view.world, city.net.near(Vector2(stand.x, stand.z))))
	return Vector3(edge.x, view.world.map.ground(edge), edge.y)


func near_camera() -> bool:
	return view.rig.dist < 46.0 and root != null and root.position.distance_to(view.rig.focus) < view.rig.dist * 0.55


# --- conversation ---------------------------------------------------------------------------------------

## The camera leans in and walks around the guest until nothing stands between them.
func portrait() -> void:
	var rig := view.rig
	_before = [rig.t_dist, rig.t_yaw]
	talking = true
	rig.closest = 7.5
	rig.t_yaw = rig.yaw + view.sight.turn(stand, rig.yaw, 0.42)
	_before.append(rig.t_yaw)
	rig.fly_to(subject(), 8.4)
	view.crowd.spotlight = subject() - Vector3(0, 0.62, 0)


func farewell() -> void:
	talking = false
	view.crowd.spotlight = Vector3.INF
	var rig := view.rig
	rig.closest = CameraRig.MIN_DIST
	if _before.size() == 3:
		if is_equal_approx(rig.t_yaw, _before[2]):
			rig.t_yaw = _before[1]
		if rig.t_dist < 12.0:
			rig.t_dist = maxf(_before[0], 17.0)
	_before = []


## Hands start moving, as if words were coming out.
func speak(sec: float) -> void:
	_speak = sec


func glad(got: Dictionary) -> void:
	if act == Act.NONE:
		return
	_joy = 2.6
	var p := root.position + Vector3(0, _top * 0.8, 0)
	match String(Defs.guest_of[id].fx):
		"leaf":
			view.fx.leaves(p, 12)
		"heart":
			view.fx.hearts(p, 7)
		"note":
			view.fx.notes(p, 7)
		"seed":
			view.fx.seeds(p, 9)
		"dust":
			view.fx.dust(root.position, 0.8, 16, Color("a9825c"))
		_:
			view.fx.sparkle(p, 16, 0.8)
	view.crowd.cheer(place, 9.0, Agent.CHEER, 2.4)
	for r: int in got.get("who", []):
		var a: Agent = view.crowd.by_rid.get(r)
		if a and not a.hidden:
			view.fx.hearts(a.pos + Vector3(0, 1.0, 0), 5)
			view.crowd.react(a, Agent.CHEER, 2.0)


## Above the head, where the bubble hangs.
func head() -> Vector3:
	return root.position + Vector3(0, _y + _top + 0.30, 0) if root else Vector3.INF


## Between guest and camp: what the camera looks at.
func subject() -> Vector3:
	return root.position + _turned(Vector3(0.42 if act == Act.STAY else 0.0, 0, 0)) + Vector3(0, 0.62, 0)


func pick(screen: Vector2, reach := 96.0) -> bool:
	if act == Act.NONE or root == null:
		return false
	var cam := view.rig.cam
	for p: Vector3 in [root.position + Vector3(0, 0.6, 0), _camp.position + Vector3(0, 0.45, 0) if _camp.visible else root.position]:
		if not cam.is_position_behind(p) and cam.unproject_position(p).distance_to(screen) < reach:
			return true
	return false


# --- every frame ------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if act == Act.NONE or root == null:
		return
	dt = minf(dt, 0.1)
	_t += dt
	_y = 0.0
	_roll = 0.0
	_nod = 0.0
	_fat = sin(_t * 2.1) * 0.012
	_hand = [Vector3.ZERO, Vector3.ZERO]
	_moving = false
	match act:
		Act.COME:
			_come(dt)
		Act.STAY:
			_stay(dt)
		Act.LEAVE:
			_go(dt)
	if root:
		_pose(dt)


func _come(dt: float) -> void:
	if id == "wrobel":
		var k := clampf(_t / FLY, 0.0, 1.0)
		_fly(_from, stand, k, dt)
		if k >= 1.0:
			_arrive()
	elif id == "kret":
		_dig(_t / DIG, dt)
		if _t >= DIG:
			_arrive()
	elif _advance(dt):
		_arrive()


func _go(dt: float) -> void:
	_open = maxf(_open - dt * 3.0, 0.0)
	if _t < 0.7:
		_hand[1] = Vector3(0, 0, 2.3 + sin(_t * 16.0) * 0.4)
		return
	if id == "wrobel":
		var k := clampf((_t - 0.7) / FLY, 0.0, 1.0)
		_fly(_from, stand, 1.0 - k, dt)
		_want = atan2(_from.x - stand.x, _from.z - stand.z)
		if k >= 1.0:
			_drop()
	elif id == "kret":
		_dig(1.0 - (_t - 0.7) / DIG, dt)
		if _t >= DIG + 0.7:
			_drop()
	else:
		var out := _advance(dt)
		var gone := clampf((_t - 14.0) / 0.5, 0.0, 1.0)
		if out or gone >= 1.0:
			if near_camera():
				view.fx.leaves(root.position, 10)
			_drop()


## Gliding in on a bow, the last bit almost straight down.
func _fly(a: Vector3, b: Vector3, k: float, dt: float) -> void:
	var e := 1.0 - pow(1.0 - k, 1.7)
	var p := a.lerp(b, e)
	p.y = b.y + (a.y - b.y) * pow(1.0 - k, 1.35)
	root.position = p
	_want = atan2(b.x - a.x, b.z - a.z)
	if k > 0.8:
		_want = view.rig.t_yaw
	_beat += dt * lerpf(26.0, 15.0, k)
	var f := sin(_beat)
	_y = f * 0.05
	_nod = 0.35 * (1.0 - k)
	_hand = [Vector3(0, 0, -1.5 - f * 0.75), Vector3(0, 0, 1.5 + f * 0.75)]


## Earth moves, then a head comes up.
func _dig(k: float, dt: float) -> void:
	k = clampf(k, 0.0, 1.0)
	var up := smoothstep(0.55, 1.0, k)
	root.position = stand - Vector3(0, 1.6 * (1.0 - up), 0)
	_want = view.rig.t_yaw
	_roll = sin(_t * 23.0) * 0.06 * (1.0 - up)
	_hand = [Vector3(-1.6 + sin(_t * 14.0) * 0.6, 0, 0), Vector3(-1.6 - sin(_t * 14.0) * 0.6, 0, 0)]
	_fuss -= dt
	if _fuss <= 0.0 and near_camera():
		_fuss = 0.16
		view.fx.dust(stand + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 0.35, 5, Color("a9825c"))


## Follows the path in the guest's own way of walking. True at the end.
func _advance(dt: float) -> bool:
	_moving = true
	var was := _beat
	_beat += dt * float(BEAT[_gait])
	var h := absf(sin(_beat))
	var push := 1.0
	match _gait:
		"hop":
			# the ground is only touched for a moment
			push = 0.25 + 1.2 * h
			_y = h * 0.26
			_fat = pow(1.0 - h, 3.0) * 0.17 - h * 0.05
			_hand = [Vector3(-0.3, 0, -0.35 - h * 0.8), Vector3(-0.3, 0, 0.35 + h * 0.8)]
			if int(was / PI) != int(_beat / PI) and near_camera():
				view.fx.dust(root.position, 0.16, 3)
		"waddle":
			_y = h * 0.045
			_roll = sin(_beat) * 0.10
			_hand = [Vector3(sin(_beat) * 0.55, 0, -0.12), Vector3(-sin(_beat) * 0.55, 0, 0.12)]
		"scurry":
			_y = h * 0.06
			_roll = sin(_beat) * 0.05
			_nod = 0.10
			_hand = [Vector3(sin(_beat) * 0.7, 0, -0.1), Vector3(-sin(_beat) * 0.7, 0, 0.1)]
		"slide":
			push = 0.7 + 0.6 * h
			_fat = sin(_beat) * 0.045
	var left: float = float(SPEED[_gait]) * push * dt
	while left > 0.0 and _leg < _path.size():
		var d := _path[_leg] - root.position
		var l := d.length()
		if l <= left:
			root.position = _path[_leg]
			_leg += 1
			left -= l
		else:
			root.position += d / l * left
			left = 0.0
		if Vector2(d.x, d.z).length() > 0.02:
			_want = atan2(d.x, d.z)
	return _leg >= _path.size()


func _stay(dt: float) -> void:
	_open = minf(_open + dt * 2.4, 1.0)
	# the snail shows her house from the side, everybody else looks at the player
	_want = view.rig.t_yaw + (0.0 if talking and id != "slimaczyca" else (0.85 if id == "slimaczyca" else 0.28))
	if _joy > 0.0:
		_joy -= dt
		var h := absf(sin(_joy * 7.0))
		if id == "slimaczyca":
			_fat = -0.10 * h
		else:
			_y = h * 0.24
			_fat = pow(1.0 - h, 3.0) * 0.12
		_hand = [Vector3(0, 0, -2.4 - sin(_joy * 15.0) * 0.3), Vector3(0, 0, 2.4 + sin(_joy * 15.0) * 0.3)]
		return
	if _speak > 0.0:
		_speak -= dt
		_nod = sin(_t * 9.0) * 0.045
		_roll = sin(_t * 3.1) * 0.035
		_hand = [Vector3(-0.75 + sin(_t * 6.3) * 0.35, 0, -0.30), Vector3(-0.75 + sin(_t * 5.1 + 1.0) * 0.45, 0, 0.30)]
		return
	if talking:
		_nod = 0.05
		_roll = sin(_t * 1.3) * 0.02
		return
	_busy(dt)


## What each guest does while nobody talks to them.
func _busy(dt: float) -> void:
	_fuss -= dt
	var close := near_camera()
	var c := fposmod(_t, 8.0)
	match id:
		"wrobel":                     # ruffles the feathers, hops on the spot
			if c < 1.1:
				var f := sin(_t * 30.0)
				_hand = [Vector3(0, 0, -1.3 - f * 0.6), Vector3(0, 0, 1.3 + f * 0.6)]
				_y = absf(sin(c * PI * 2.0 / 1.1)) * 0.16
			elif c > 4.0 and c < 5.4:
				_nod = 0.38
		"jez":                        # cocks an ear and taps with a finger: tick, tick
			if c < 4.6:
				_roll = 0.20 * smoothstep(0.0, 0.4, c) * (1.0 - smoothstep(4.2, 4.6, c))
				_hand[1] = Vector3(-1.5 + 0.28 * float(int(_t * 2.0) % 2), 0, 0.1)
			else:
				_nod = sin(_t * 5.0) * 0.05
		"mysz":                       # paints, steps back, squints
			if c < 5.4:
				_hand[1] = Vector3(-1.25 + sin(_t * 4.2) * 0.35, 0, sin(_t * 2.6) * 0.35)
				_nod = 0.04
			else:
				_roll = 0.16
				_fat = -0.02
		"slimaczyca":
			_fat = -0.05 * smoothstep(0.0, 1.0, sin(_t * 0.8))
		"biedronka":                  # cannot stand still
			if c < 2.2:
				_y = absf(sin(_t * 8.0)) * 0.20
				_hand = [Vector3(0, 0, -1.4), Vector3(0, 0, 0.4)]
			elif c > 5.0 and c < 5.8:
				_want += TAU * smoothstep(5.0, 5.8, c)
				_yaw = _want
		"kret":                       # one more shovel
			if c < 5.0:
				var f := sin(_t * 6.0)
				_nod = 0.22 + f * 0.10
				_hand = [Vector3(-0.9 + f * 0.6, 0, 0), Vector3(-0.9 - f * 0.6, 0, 0)]
				if close and _fuss <= 0.0:
					_fuss = 0.52
					view.fx.dust(root.position + _turned(Vector3(0, 0, 0.42)), 0.2, 4, Color("a9825c"))
		"zaba":                       # sings with her whole body
			if c < 5.6:
				_fat = sin(_t * 5.0) * 0.06
				_roll = sin(_t * 2.5) * 0.09
				_hand = [Vector3(-0.6, 0, -0.9 - sin(_t * 2.5) * 0.4), Vector3(-0.6, 0, 0.9 - sin(_t * 2.5) * 0.4)]
				if close and _fuss <= 0.0:
					_fuss = 0.75
					view.fx.notes(head() - Vector3(0, 0.25, 0), 1)
		"wiewiorka":                  # hails everybody who passes
			if c < 3.4:
				_hand[1] = Vector3(0, 0, 2.3 + sin(_t * 9.0) * 0.45)
				_y = absf(sin(_t * 4.5)) * 0.05
			else:
				_roll = sin(_t * 2.0) * 0.03
	if _speak <= 0.0 and close and randf() < dt * 0.02:
		Audio.play("v_" + id, -16.0, randf_range(0.95, 1.05))


func _pose(dt: float) -> void:
	_yaw = lerp_angle(_yaw, _want, 1.0 - exp(-dt * 9.0))
	root.rotation.y = _yaw
	var k := 1.0 - exp(-dt * 16.0)
	var fast := act != Act.STAY or _joy > 0.0
	_frame.position.y = _y
	_frame.rotation = Vector3(_nod if fast else lerpf(_frame.rotation.x, _nod, k), 0, _roll if fast else lerpf(_frame.rotation.z, _roll, k))
	_frame.scale = Vector3(1.0 + _fat * 0.5, 1.0 - _fat, 1.0 + _fat * 0.5)
	for i in _arms.size():
		_shown[i] = (_shown[i] as Vector3).lerp(_hand[i], 1.0 if act == Act.COME and id == "wrobel" else k)
		_arms[i].rotation = _shown[i]
	_blink -= dt
	if _blink < 0.0:
		_eyes.scale.y = 0.12
		if _blink < -0.12:
			_blink = randf_range(1.6, 4.6) if randf() > 0.2 else 0.18
			_eyes.scale.y = 1.0
	if _camp and _camp.visible:
		var o := clampf(_open, 0.0, 1.0)
		var pop := o if act == Act.LEAVE else (1.0 - pow(1.0 - o, 3.0)) * (1.0 + 0.22 * sin(o * PI))
		_camp.scale = Vector3.ONE * maxf(pop, 0.001)
		if act == Act.LEAVE and o <= 0.0:
			_camp.visible = false
