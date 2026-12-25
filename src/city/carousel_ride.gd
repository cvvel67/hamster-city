class_name CarouselRide
extends Node3D
## The turning platform of the carousel and whoever sits on it. Passers-by hop on while it stands;
## when the music box is wound up for an invitation, the invited pairs have it for themselves.

enum Act {BOARD, TURN, STOP}

const R := 1.16
const DECK := 0.47
const OUT := 2.28                      # where people stand and wait
const SEATS := 6
const MOUNT := [[0.35, -0.17], [0.36, -0.14], [0.22, -0.02], [0.35, -0.17], [0.36, -0.10], [0.39, -0.14]]     # saddle height, forward
const HOP := 0.55
const BOARDING := 7.0
const TURN := 30.0
const FAST := 0.78

class Rider:
	var a: Agent
	var k := 0
	var how := "wait"                  # wait, up, sit, down
	var t := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var date := 0                      # number of the pair, 0 for passers-by

var layer: WorksLayer
var view: CityView
var city: City
var deck: MeshInstance3D
var riders: Array[Rider] = []
var act := Act.BOARD
var angle := 0.0
var speed := 0.0
var fast := FAST
var _t := 0.0
var _stage := 0
var _guests := false                   # an invitation is on
var _whirl := 0.0
var _note := 0.0
var _call := 1.0
var _heart := 0.0


func setup(l: WorksLayer) -> void:
	layer = l
	view = l.view
	city = l.city


func sync(first := false) -> void:
	var b := layer.find("carousel")
	if b == null:
		for r in riders.duplicate():
			_free(r)
		if is_instance_valid(deck):
			deck.queue_free()
		deck = null
		_stage = 0
		return
	var root := layer.body(b)
	if not is_instance_valid(deck) or deck.get_parent() != root:
		deck = MeshInstance3D.new()
		deck.material_override = Models.world_mat
		root.add_child(deck)
		_stage = 0
	if _stage != b.level:
		_stage = b.level
		deck.mesh = WorksLayer.parts("carousel", b.level)[0]
	deck.rotation.y = angle
	if first:
		_open_day()


func center() -> Vector3:
	return deck.global_position if is_instance_valid(deck) else Vector3.ZERO


## A town that has just been loaded finds the carousel turning.
func _open_day() -> void:
	if not city.works.riding().is_empty():
		invite(city.works.riding())
		return
	if view.world.atmosphere.is_night() or view.sky.rain > 0.3:
		return
	for a in view.crowd.agents:
		if riders.size() >= 4:
			break
		if a.rid > 0 and not a.hidden and a.scene == null and not (a.plan in ["work", "haul"]):
			var r := _take(a, _seat())
			r.how = "sit"
	if riders.size() > 0:
		act = Act.TURN
		speed = FAST
		_t = 4.0


# --- getting on ------------------------------------------------------------------------------------------

func _seat() -> int:
	var best := -1
	var top := -INF
	for k in SEATS:
		if riders.any(func(r: Rider) -> bool: return r.k == k and r.how != "down"):
			continue
		var v := randf()
		if best < 0 or v > top:
			best = k
			top = v
	return best


## Somebody passing by would like to have a go. False when all seats are taken.
func ask(a: Agent) -> bool:
	if not is_instance_valid(deck) or _guests or act == Act.TURN and TURN - _t > 14.0:
		return false
	var k := _seat()
	if k < 0:
		return false
	_take(a, k)
	return true


## An empty carousel by day looks sad: somebody nearby with nothing to do is called over.
func _barker() -> void:
	if riders.size() >= 4 or view.world.atmosphere.is_night() or view.sky.rain > 0.3:
		return
	var c := center()
	var best: Agent = null
	var near := 16.0
	for a in view.crowd.agents:
		if a.rid > 0 and not a.hidden and a.scene == null and a.mate == null and not a.pose and not a.carried.is_valid() and not (a.plan in ["work", "haul", "fun", "wish"]):
			var d := a.pos.distance_to(c)
			if d < near:
				near = d
				best = a
	if best:
		best.clear_plan()
		view.crowd.brain.to_carousel(best, layer.find("carousel"))


func _take(a: Agent, k: int, date := 0) -> Rider:
	if a.scene:
		a.scene.stop()
	a.clear_plan()
	a.hidden = false
	a.tool = -1
	a.cargo = -1
	a.cheek = 0
	a.plan = "fun"
	var r := Rider.new()
	r.a = a
	r.k = k
	r.date = date
	r.t = randf() * 0.4
	riders.append(r)
	a.carried = _carry.bind(r)
	return r


## The invited pairs: everybody else gets off, they come running and take their seats.
func invite(pairs: Array) -> void:
	if not is_instance_valid(deck):
		return
	for r in riders.duplicate():
		if r.how == "sit" or r.how == "up":
			_down(r)
		elif r.how == "wait":
			_free(r)
	_guests = true
	act = Act.BOARD
	_t = 0.0
	var n := 0
	for i in pairs.size():
		for j in 2:
			var a: Agent = view.crowd.by_rid.get(int(pairs[i][j]))
			if a == null:
				continue
			for r in riders.duplicate():
				if r.a == a:
					_free(r)
			var k := (i * 2 + j) % SEATS
			var r := _take(a, k, i + 1)
			var p := _ground(k)
			if a.pos.distance_to(p) > 2.5:
				a.pos = p
				view.fx.dust(p, 0.25, 5)
			r.t = -0.25 * n
			n += 1


## The ride of the pairs is over: a last sigh, then everybody hops down.
func over(pairs: Array) -> void:
	_guests = false
	if act != Act.STOP:
		act = Act.STOP
	for p: Array in pairs:
		for r in riders:
			if r.date > 0 and r.a.rid in [p[0], p[1]]:
				r.a.play(Agent.CHEER)
				r.a.fidget = 3.0


## The invited pairs have the platform for themselves.
func special() -> bool:
	return _guests


func whirl() -> void:
	_whirl = 5.0
	view.crowd.cheer(center(), 6.0, Agent.CHEER, 2.4)
	if act == Act.BOARD and not _guests and riders.size() > 0:
		_t = maxf(_t, BOARDING - 1.0)


# --- positions ----------------------------------------------------------------------------------------------

func _bob(k: int) -> float:
	if _stage < 2:
		return 0.0
	var p := deck.global_position
	return sin(view.world.atmosphere.city_time * 1.4 + fmod(k * 0.37, 1.0) * TAU + p.x * 0.7 + p.z * 0.4) * 0.085


## Place and direction of a seat in the world.
func _place(k: int) -> Array:
	var turn := deck.global_rotation.y + k * TAU / SEATS
	var way := Vector3(sin(turn), 0, cos(turn))
	var ahead := Vector3(cos(turn), 0, -sin(turn))
	var h := DECK + 0.09
	var z := 0.0
	if _stage >= 2:
		h = DECK + 0.18 + MOUNT[k][0] + _bob(k)
		z = MOUNT[k][1]
	return [deck.global_position + way * R + ahead * z + Vector3(0, h, 0), turn + PI * 0.5]


## Free spot on the ground outside of a seat, as far as the neighbours allow.
func _ground(k: int) -> Vector3:
	var c := deck.global_position
	var turn := deck.global_rotation.y + k * TAU / SEATS
	for d: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var p := c + Vector3(sin(turn + d), 0, cos(turn + d)) * OUT
		var t := Vector2i(int(floorf(p.x)), int(floorf(p.z)))
		var i := view.world.map.idx(t)
		if city.net.vacant(i) and absf(view.world.map.height_of(t) - c.y) < 0.2:
			return Vector3(p.x, c.y, p.z)
	var n := city.net.near(Vector2(c.x + 2.4, c.z + 2.4))
	return view.crowd.brain.at(city.net.star.get_point_position(n))


func _carry(a: Agent, dt: float, r: Rider) -> void:
	if not is_instance_valid(deck):
		_free(r)
		return
	r.t += dt
	a.fidget -= dt
	match r.how:
		"wait":
			var c := deck.global_position
			a.want_yaw = atan2(c.x - a.pos.x, c.z - a.pos.z)
			a.play(Agent.WAVE if fmod(r.t + r.k, 5.0) < 1.6 else (Agent.CHEER if r.k % 2 else Agent.IDLE))
			if act == Act.BOARD and speed < 0.02 and r.t > 0.3 + r.k * 0.12:
				r.how = "up"
				r.t = 0.0
				r.from = a.pos
				a.play(Agent.JUMP)
				a.phase = 0.12
		"up":
			var s := _place(r.k)
			var k := clampf(r.t / HOP, 0.0, 1.0)
			a.pos = r.from.lerp(s[0], k) + Vector3(0, sin(k * PI) * 0.75, 0)
			a.want_yaw = s[1] if k > 0.5 else atan2(s[0].x - r.from.x, s[0].z - r.from.z)
			if k >= 1.0:
				r.how = "sit"
				r.t = 0.0
				a.play(Agent.SIT)
		"sit":
			var s := _place(r.k)
			a.pos = s[0]
			a.yaw = s[1]
			a.want_yaw = s[1]
			if a.fidget <= 0.0:
				var joy := randf() < 0.45 and speed > 0.2
				a.play([Agent.CHEER, Agent.WAVE, Agent.CHEER][randi() % 3] if joy else Agent.SIT)
				a.fidget = randf_range(1.6, 2.6) if joy else randf_range(2.5, 6.0)
			return
		"down":
			var k := clampf(r.t / HOP, 0.0, 1.0)
			a.pos = r.from.lerp(r.to, k) + Vector3(0, sin(k * PI) * 0.55, 0)
			a.want_yaw = atan2(r.to.x - r.from.x, r.to.z - r.from.z)
			if k >= 1.0:
				_free(r)
	a.yaw = lerp_angle(a.yaw, a.want_yaw, 1.0 - exp(-dt * 9.0))


func _down(r: Rider) -> void:
	r.how = "down"
	r.t = 0.0
	r.from = r.a.pos
	r.to = _ground(r.k)
	r.a.play(Agent.JUMP)
	r.a.phase = 0.12


func _free(r: Rider) -> void:
	riders.erase(r)
	var a := r.a
	if not a.carried.is_valid():
		return
	a.clear_plan()
	a.pos = view.crowd.brain.at(Vector2(a.pos.x, a.pos.z))
	a.plan = "fun"
	if r.date > 0:
		var o: Agent = null
		for q in riders:
			if q.date == r.date and q != r:
				o = q.a
		a.steps = [["do", Agent.CHEER, 1.6], ["do", Agent.TALK if o else Agent.WAVE, 3.0]]
	else:
		a.steps = [["do", [Agent.CHEER, Agent.WAVE, Agent.WOW][randi() % 3], 1.6]]


# --- every frame ------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if not is_instance_valid(deck):
		return
	dt = minf(dt, 0.1)
	for r in riders.duplicate():
		# a street scene, the wardrobe or a feast may have called somebody away
		if not r.a.carried.is_valid():
			riders.erase(r)
	_t += dt
	_whirl = maxf(_whirl - dt, 0.0)
	var on := 0
	for r in riders:
		on += int(r.how == "sit")
	match act:
		Act.BOARD:
			var ready := riders.size() > 0 and riders.all(func(r: Rider) -> bool: return r.how == "sit")
			if speed < 0.01 and ready and (_guests or _t > BOARDING or on == SEATS):
				act = Act.TURN
				_t = 0.0
				if view.rig.dist < 40.0:
					Audio.play("musicbox", -8.0 - view.rig.focus.distance_to(center()) * 0.6)
			elif riders.is_empty():
				_t = 0.0
			_call -= dt
			if _call <= 0.0 and not _guests and speed < 0.01:
				_call = 1.6
				_barker()
		Act.TURN:
			if on == 0 or (not _guests and _t > TURN):
				act = Act.STOP
		Act.STOP:
			if speed < 0.02:
				for r in riders.duplicate():
					if r.how == "sit":
						_down(r)
				if riders.all(func(r: Rider) -> bool: return r.how == "wait"):
					act = Act.BOARD            # those who came too late have waited for this
					_t = 0.0
	var want := (fast * (2.1 if _whirl > 0.0 else 1.0)) if act == Act.TURN or _whirl > 0.0 and act != Act.STOP and on == riders.size() else 0.0
	speed = move_toward(speed, want, dt * (0.55 if want > speed else 0.42))
	if speed > 0.0:
		angle = fposmod(angle + speed * dt, TAU)
		deck.rotation.y = angle
	if speed > 0.3 and view.rig.dist < 46.0:
		_note -= dt
		if _note <= 0.0:
			_note = 0.8 if _guests or _whirl > 0.0 else 2.6
			view.fx.notes(center() + Vector3(-1.5, 1.0, 1.7), 1)
		if _guests:
			_heart -= dt
			if _heart <= 0.0:
				_heart = 1.4
				var r: Rider = riders[randi() % riders.size()]
				view.fx.hearts(r.a.pos + Vector3(0, 0.9, 0), 1)
