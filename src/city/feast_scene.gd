class_name FeastScene
extends StreetScene
## The dance on the turning record. Eight to eleven hamsters perform the custom of the season, the rest
## of the town comes running and dances around them, and the evening falls faster than usual so that
## every light is on in time.

const LAP := 6.5                       # nobody runs further than this, the rest of the way is cut short

var layer: FeastLayer
var got := {}
var turn := 0.0                        # how the square stands
var wants := 8
var ring := 1.30                       # radius of the dance
var gap := false                       # leaves a gap in the circle where the needle rests
var dusk := 0.86                       # hour the sky hurries to
var best := 22.0                       # the moment for the picture
var base: Array[float] = []
var angle := 0.0
var _yaw := 0.0
var _free := false                     # the player has taken over the camera
var _music := 0.0


static func make(what: String) -> FeastScene:
	var sc: FeastScene = {"spring": Maypole, "summer": Wreaths, "autumn": Pumpkins, "winter": Starlight}.get(what, Ball).new()
	sc.id = Defs.feast_of[what].moment if Defs.feast_of.has(what) else "festyn"
	return sc


## Parts of the square a scene replaces with its own.
func hides(_part: int) -> bool:
	return false


func prepare() -> void:
	tread = 0.0
	span = 42.0
	wide = 2.9
	eye = 1.9
	patience = 8.0
	stride = 2.2
	quiet = true
	for k in cast.size():
		var a := turn + (deg_to_rad(142.0) + deg_to_rad(282.0) * (k + 0.5) / cast.size() if gap else k * TAU / cast.size())
		base.append(a)
		mark(_on(a, ring) - at, a + PI)
	_seats()
	for k in cast.size():
		_closer(cast[k], _porch(cast[k], _marks[k][0]))
	_neighbours()
	view.world.atmosphere.hurry(dusk, 8.0)
	_yaw = view.rig.t_yaw
	view.rig.fly_to(at + Vector3(0, 1.25, 0), 17.5)
	view.rig.pressed.connect(func(_p: Vector2) -> void: _free = true)


## A place on the record.
func _on(a: float, r: float) -> Vector3:
	return at + way(a) * r + Vector3(0, FeastLayer.TOP, 0)


## Everybody takes the free place that is closest, so that nobody has to cross the whole square.
func _seats() -> void:
	var left := cast.duplicate()
	var out: Array[Agent] = []
	for k in _marks.size():
		var best_: Agent = left[0]
		for a: Agent in left:
			if a.pos.distance_squared_to(_marks[k][0]) < best_.pos.distance_squared_to(_marks[k][0]):
				best_ = a
		left.erase(best_)
		out.append(best_)
	cast = out


## The edge of the record is low: dancers step onto it from their own side instead of walking around the houses
## to the place where they will stand.
func _porch(a: Agent, goal: Vector3) -> int:
	var r := city.feasts.square().rect().grow(1)
	var from := Vector2(a.pos.x, a.pos.z)
	var doors := []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i := city.grid.map.idx(Vector2i(x, z))
			if (x == r.position.x or z == r.position.y or x == r.end.x - 1 or z == r.end.y - 1) and city.net.vacant(i):
				var p := Vector2(x + 0.5, z + 0.5)
				doors.append([p.distance_to(from) + p.distance_to(Vector2(goal.x, goal.z)), i])
	doors.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var best_ := city.net.near(Vector2(goal.x, goal.z))
	var least := INF
	for e: Array in doors.slice(0, 6):
		var way_ := city.net.path(city.net.near(from), e[1])
		var walk := 0.0 if way_.size() > 0 else INF
		for i in range(1, way_.size()):
			walk += way_[i].distance_to(way_[i - 1])
		if walk < least:
			least = walk
			best_ = e[1]
	return best_


func call_in(a: Agent, p: Vector3, yaw: float) -> void:
	super(a, p, yaw)
	a.steps[0][1] = _porch(a, p)


## Long ways are shortened outside of the picture, so that the dance can begin soon.
func _closer(a: Agent, tile: int) -> void:
	a.hidden = false
	var net := city.net
	var pts := net.path(net.near(Vector2(a.pos.x, a.pos.z)), tile)
	var left := 0.0
	for i in range(pts.size() - 1, 0, -1):
		left += pts[i].distance_to(pts[i - 1])
		if left > LAP:
			if a.pos.distance_to(at) > 7.0:
				a.pos = crowd.brain.at(pts[i - 1])
			return


## Everybody who has no part in it still comes to dance around the square.
func _neighbours() -> void:
	var level := view.world.map.level_at(Vector2i(int(at.x), int(at.z)))
	var spots: Array[Vector3] = []
	for i in 46:
		var p := at + way(i * 2.4) * (2.55 + (i % 6) * 0.42)
		if moments.open_tile(Vector2i(int(p.x), int(p.z)), level) and not spots.any(func(q: Vector3) -> bool: return q.distance_to(p) < 0.62):
			spots.append(Vector3(p.x, at.y, p.z))
	var pool := []
	for a in crowd.agents:
		if a.rid > 0 and a.scene == null and not a.pose and not cast.has(a):
			pool.append([a.pos.distance_to(at), a])
	pool.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in mini(pool.size(), spots.size()):
		var a: Agent = pool[i][1]
		a.clear_plan()
		_closer(a, city.net.near(Vector2(spots[i].x, spots[i].z)))
		a.tool = -1
		a.cargo = -1
		a.cheek = 0
		a.steps = [["plan", "party"], ["go", city.net.near(Vector2(spots[i].x, spots[i].z)), 1.6], ["to", spots[i], 1.1], ["face", look(spots[i], at)]]
		var time := 0.0
		while time < span - 6.0:
			var d := rng.randf_range(3.0, 6.5)
			a.steps.append(["do", [Agent.DANCE, Agent.DANCE, Agent.CHEER, Agent.WOW, Agent.EAT, Agent.WAVE][rng.randi() % 6] if not a.kid or rng.randf() < 0.4 else Agent.JUMP, d, rng.randf_range(0.9, 1.1)])
			time += d


func _process(dt: float) -> void:
	super(dt)
	if over or not started:
		return
	if not _free:
		view.rig.t_yaw = _yaw + 0.26 * sin(t * 0.13)
	if t > best and t - dt <= best:
		moments.shoot(self)


## Only neighbours in the circle get to know each other better.
func mingle() -> void:
	for k in cast.size():
		var o := cast[(k + 1) % cast.size()]
		if o != cast[k] and not o.kid and not cast[k].kid:
			city.bonds.meet(cast[k].rid, o.rid, Bonds.PLAY, "play")


func act(a: Agent, _k: int) -> void:
	a.wait = 0.2


func finish() -> void:
	if not _free:
		view.rig.t_yaw = _yaw
	layer.ended(self)


func pretty() -> bool:
	return started and not over and t > 5.0


## Carries one dancer along the circle.
func _move(k: int, a: float, r: float, clip: int, rate: float, face: float) -> void:
	if _there.has(cast[k]):
		drive(cast[k], _on(a, r), clip, rate)
		cast[k].want_yaw = face


## Eases a movement in and out between two moments.
static func _ease(x: float, a: float, b: float) -> float:
	return smoothstep(a, a + 1.4, x) * (1.0 - smoothstep(b - 1.4, b, x))


## Rounds of cheering at the end of a tune.
func _burst(n := 50) -> void:
	fx.confetti(at + Vector3(0, 3.2, 0), n, 1.15)
	sound("cheer", -6.0)
	crowd.cheer(at, 5.5, Agent.CHEER, 2.2)


# --- spring -------------------------------------------------------------------------------------------

## Half of the dancers go left, half go right; whoever passed on the outside passes on the inside next.
class Maypole extends FeastScene:
	const SWAY := 0.20
	var ribs: Array[MeshInstance3D] = []

	func prepare() -> void:
		if cast.size() % 2 == 1:
			cast.pop_back()
		ring = 1.10
		dusk = 0.79
		best = 19.0
		super()
		for k in 8:
			var m := Models.instance("feasts", "rib_%s%d" % ["abc"[layer.city.feasts.look()], k])
			m.position.y = FeastLayer.TOP - 0.10
			add_child(m)
			ribs.append(m)
			_hang(k, k * TAU / 8.0 + turn, 0.36)

	func hides(part: int) -> bool:
		return part == 1

	func _hang(k: int, a: float, r: float) -> void:
		ribs[k].rotation.y = a
		ribs[k].scale = Vector3(r / 1.10, 1.0, r / 1.10)

	func run(dt: float) -> void:
		# round, a cheer, and back again so that the ribbons come undone
		var go := _ease(t, 0.6, 17.0) - _ease(t, 21.0, 37.5)
		angle += go * 0.62 * dt
		var n := cast.size()
		var u := n * angle / TAU
		for k in 8:
			if k >= n or not _there.has(cast[k]):
				_hang(k, k * TAU / 8.0 + turn + sin(t * 0.8 + k) * 0.05, 0.36)
				continue
			var way_ := 1.0 if k % 2 == 0 else -1.0
			var a := base[k] + way_ * angle
			var r := ring + way_ * SWAY * cos(PI * (u - 0.5))
			var still := absf(go) < 0.12
			_move(k, a, r, Agent.CHEER if still and t > 2.0 else Agent.CARRY, 1.0 if still else 0.95, a + PI if still else a + PI * 0.5 * way_ * signf(go))
			_hang(k, a, r - 0.10)
		if t > 18.2 and t - dt <= 18.2 or t > 38.6 and t - dt <= 38.6:
			_burst()
			fx.leaves(at + Vector3(0, 3.4, 0), 14, Color("f7a5b8"))


# --- summer -------------------------------------------------------------------------------------------

## One after the other lays a wreath on the water and says a wish aloud.
class Wreaths extends FeastScene:
	const PAUSE := 1.5
	var held: Array[MeshInstance3D] = []
	var laid := 0

	func prepare() -> void:
		gap = true
		ring = 1.50
		best = 24.0
		super()

	func begin() -> void:
		for k in mini(cast.size(), 6):
			held.append(prop("wreath_" + "abc"[layer.city.feasts.look()], Vector3(0, -3, 0), 0.0, 0.78, "feasts"))

	func act(a: Agent, k: int) -> void:
		if k >= held.size() or laid > k:
			a.steps = [["face", look(a.pos, at)], ["do", [Agent.WOW, Agent.IDLE, Agent.CHEER][rng.randi() % 3], rng.randf_range(1.4, 2.6)]]
		else:
			a.want_yaw = look(a.pos, at)
			pose(a, Agent.CARRY, 0.0)

	func run(dt: float) -> void:
		var tune := 2.4 + held.size() * PAUSE + 1.5
		for k in range(laid, held.size()):
			var a := cast[k]
			held[k].visible = _there.has(a)
			held[k].position = a.pos - at + way(a.yaw) * 0.26 + Vector3(0, 0.36, 0)
		if laid < held.size() and t > 2.4 + laid * PAUSE:
			_lay(laid)
			laid += 1
		for k in laid:
			held[k].rotation.y += dt * 0.35
		if t < tune:
			return
		if t - dt < tune:
			_burst(34)
		# three steps to the left, three to the right around the saucer
		angle = 0.30 * sin((t - tune) * 0.9) * _ease(t, tune, span)
		for k in cast.size():
			var hop := absf(sin((t - tune) * 3.4)) * 0.07
			_move(k, base[k] + angle, ring, Agent.DANCE, 1.0, base[k] + PI + 0.5 * sin((t - tune) * 0.9))
			cast[k].hop = hop
		if fmod(t, 1.2) < dt:
			fx.sparkle(at + Vector3(rng.randf_range(-1.4, 1.4), 0.9, rng.randf_range(-1.4, 1.4)), 3, 0.5)

	func _lay(k: int) -> void:
		var a := cast[k]
		if not _there.has(a):
			held[k].visible = false
			return
		var q := k * TAU / 6.0 + 0.4
		var to := at + Vector3(sin(q) * 0.40, 0.30, cos(q) * 0.40)
		cue(a, Agent.THROW, 1.0)
		toss(held[k], a.pos + way(a.yaw) * 0.26 + Vector3(0, 0.42, 0), to, 0.75, 0.55, func() -> void:
			held[k].rotation.x = 0.0
			fx.splash(to, 5)
			fx.hearts(to + Vector3(0, 0.5, 0), 2)
			sound("splash", -20.0, 1.5)
			sound("coinlet", -14.0, [1.0, 1.122, 1.26, 1.335, 1.498, 1.682][k]))


# --- autumn -------------------------------------------------------------------------------------------

## A parade with lanterns; when it is dark enough the pumpkins open their eyes.
class Pumpkins extends FeastScene:
	const DARK := 12.0

	func _init() -> void:
		wants = 9

	func prepare() -> void:
		ring = 1.20
		best = 16.0
		super()

	func begin() -> void:
		for a in cast:
			a.cargo = crowd.gear("c_lamp")

	func run(dt: float) -> void:
		var walk := _ease(t, 0.4, DARK)
		var spin := _ease(t, DARK + 4.0, 39.0)
		angle += (walk * 0.52 - spin * 0.40) * dt
		for k in cast.size():
			var a := base[k] + angle
			if t < DARK:
				_move(k, a, ring, Agent.CARRY, 0.5 + 0.35 * walk, a + PI * 0.5)
			elif t < DARK + 4.0:
				_move(k, a, ring, Agent.WOW if t < DARK + 1.8 else Agent.CHEER, 1.0, a + PI)
			else:
				# a wave of little jumps runs around the tower
				_move(k, a, ring + 0.05, Agent.DANCE, 1.1, a + PI + PI * smoothstep(0.80, 1.0, fmod((t - DARK) / 6.0, 1.0)) * 2.0)
				cast[k].hop = maxf(sin(t * 3.2 - k * TAU / cast.size()), 0.0) * 0.20 * spin
		if t > DARK and t - dt <= DARK:
			for a in cast:
				a.cargo = -1
			sound("goal", -8.0)
			fx.embers(at + Vector3(0, 2.2, 0), 14)
		if t > DARK + 1.8 and t - dt <= DARK + 1.8:
			_burst()
		if fmod(t, 0.7) < dt:
			fx.leaves(at + Vector3(rng.randf_range(-2, 2), 3.8, rng.randf_range(-2, 2)), 1, [Color("e8743a"), Color("f2b23c"), Color("c9502f")][rng.randi() % 3])
		if t > 39.4 and t - dt <= 39.4:
			_burst()


# --- winter -------------------------------------------------------------------------------------------

## They count to three, jump each time, and the fir lights up.
class Starlight extends FeastScene:
	const ON := 7.4
	var _snow := ""

	func _init() -> void:
		wants = 10

	func prepare() -> void:
		gap = true
		ring = 1.56
		dusk = 0.835
		best = 11.0
		super()
		_snow = city.weather.kind()
		view.sky.show_kind("snowfall")

	func finish() -> void:
		view.sky.show_kind(city.weather.kind())
		super()

	func act(a: Agent, _k: int) -> void:
		a.want_yaw = look(a.pos, at)
		pose(a, Agent.IDLE)

	func run(dt: float) -> void:
		for k in 3:
			var beat := 3.0 + k * 1.3
			if t > beat and t - dt <= beat:
				for a in cast:
					if _there.has(a):
						cue(a, Agent.JUMP, 1.05)
				crowd.cheer(at, 5.5, Agent.JUMP, 1.0)
				sound("tick", -4.0, 0.9 + k * 0.12)
				sound("squeak", -10.0, 1.0 + k * 0.1)
		if t > ON and t - dt <= ON:
			view.world.atmosphere.hurry(0.90, 1.1)
			sound("wish", -3.0)
			fx.sparkle(at + Vector3(0, 4.6, 0), 34, 0.9)
			crowd.cheer(at, 5.5, Agent.WOW, 2.0)
			for a in cast:
				if _there.has(a):
					cue(a, Agent.WOW, 2.2)
		if t > ON + 2.4 and t - dt <= ON + 2.4:
			_burst(60)
		if t > ON + 4.6:
			# the ring sways, everybody turns once at the end of a line
			var x := t - ON - 4.6
			angle = 0.24 * sin(x * 0.8) * _ease(t, ON + 4.6, span)
			for k in cast.size():
				_move(k, base[k] + angle, ring, Agent.DANCE, 1.0, base[k] + PI + TAU * smoothstep(0.84, 1.0, fmod(x / 7.85, 1.0)))
				cast[k].hop = absf(sin(x * 3.2)) * 0.06
		if t > 20.0 and fmod(t, 1.5) < dt:
			fx.sparkle(at + Vector3(0, 4.6, 0), 3, 0.5)


# --- the great festival -----------------------------------------------------------------------------------

## No centrepiece needed: a band in the middle and as many dancers as the record can carry.
class Ball extends FeastScene:
	const PARTS := [["banjo", Agent.STRUM], ["flute", Agent.BLOW], ["drum", Agent.DRUM]]

	func _init() -> void:
		wants = 11

	func prepare() -> void:
		ring = 1.20
		span = 46.0
		super()
		var f := turn + PI * 0.25
		var n := cast.size() - 3
		for k in cast.size():
			if k < 3:
				base[k] = f + k * TAU / 3.0
				_marks[k] = [_on(base[k], 0.50), base[k]]
			else:
				base[k] = f + (k - 3) * TAU / maxi(n, 1)
				_marks[k] = [_on(base[k], ring), base[k] + PI]

	func begin() -> void:
		for k in mini(3, cast.size()):
			cast[k].tool = crowd.gear(PARTS[k][0])

	func run(dt: float) -> void:
		angle += _ease(t, 0.5, span) * 0.42 * dt * (1.0 if fmod(t, 22.0) < 11.0 else -1.0)
		for k in cast.size():
			if k < 3:
				_move(k, base[k], 0.50, PARTS[k][1], 1.0, base[k])
			else:
				var a := base[k] + angle
				_move(k, a, ring, Agent.DANCE, 1.1, a + PI + TAU * smoothstep(0.86, 1.0, fmod(t / 5.5, 1.0)))
				cast[k].hop = absf(sin(t * 3.4 + k)) * 0.07
		if fmod(t, 5.5) < dt:
			fx.confetti(at + Vector3(0, 2.4, 0), 34, 1.1)
		if fmod(t, 11.0) < dt and t > 5.0:
			_burst(40)
