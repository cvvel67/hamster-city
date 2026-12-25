class_name StreetScene
extends Node3D
## One small situation in the street: a few hamsters, some props and something going on.
## `Moments` finds the place and the cast; a scene in `Scenes` says who stands where and what happens.

class Toss:
	var node: Node3D
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var t := 0.0
	var life := 1.0
	var high := 0.7
	var spin := 6.0
	var then: Callable

var id := ""
var moments: Moments
var view: CityView
var city: City
var crowd: Crowd
var fx: Fx
var rng := RandomNumberGenerator.new()
var at := Vector3.ZERO
var cast: Array[Agent] = []
var t := 0.0                          # running time since everybody is in place
var age := 0.0
var span := 44.0
var started := false
var snapped := false
var over := false
var eye := 0.5                        # height the photographer aims at
var wide := 2.0                       # half of the width that has to fit into the picture
var room := 1                         # tiles around the middle that have to stay free
var tread := 1.7                      # radius of grass trodden down, 0 for none
var patience := 18.0                  # seconds until it begins without the latecomers
var stride := 1.55                    # how fast the actors come running
var quiet := false                    # its picture is filed without a card of its own
var _there := {}
var _marks: Array = []
var _tosses: Array[Toss] = []
var _later := []


# --- for the subclasses ----------------------------------------------------------------------

## Props and one mark for each actor.
func prepare() -> void:
	pass


## Everybody is in place.
func begin() -> void:
	pass


func run(_dt: float) -> void:
	pass


## Called whenever an actor has finished its steps.
func act(a: Agent, _k: int) -> void:
	a.wait = 0.3


func finish() -> void:
	pass


## Middle of the picture.
func subject() -> Vector3:
	return at


## Something worth a picture is going on right now.
func pretty() -> bool:
	return started and not over and t > 0.8


## A tap on the scene does more than taking a picture.
func touched() -> void:
	pass


# --- life of a scene ----------------------------------------------------------------------------

func open() -> void:
	rng.randomize()
	position = at
	prepare()
	if city.season == "winter":
		tread = 0.0                    # snow keeps its own footprints
	if tread > 0.0:
		view.buildings.patch(id, at.x, at.z, tread)
	for i in cast.size():
		call_in(cast[i], _marks[i][0], _marks[i][1])


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	age += dt
	for x: Toss in _tosses.duplicate():
		x.t += dt / x.life
		var f := minf(x.t, 1.0)
		x.node.position = x.from.lerp(x.to, f) + Vector3(0, 4.0 * f * (1.0 - f) * x.high, 0)
		x.node.rotation.x += x.spin * dt
		if f >= 1.0:
			_tosses.erase(x)
			if x.then.is_valid():
				x.then.call()
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var f: Callable = _later[i][1]
			_later.remove_at(i)
			f.call()
	if over:
		return
	for a in cast:
		if crowd.by_rid.get(a.rid) != a:
			stop()
			return
	if not started:
		if _there.size() >= cast.size() or age > patience:
			if _there.size() < mini(cast.size(), 2):
				stop()
				return
			started = true
			begin()
		return
	t += dt
	run(dt)
	if t > span:
		stop()


func stop() -> void:
	if over:
		return
	over = true
	finish()
	if started and t > 8.0:
		mingle()
	if tread > 0.0:
		view.buildings.patch(id, at.x, at.z, 0.0)
	for a in cast:
		let_go(a)
	for c in get_children():
		if c is Node3D:
			var tw := create_tween()
			tw.tween_property(c, "scale", Vector3.ONE * 0.001, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	get_tree().create_timer(0.55).timeout.connect(queue_free)
	moments.closed(self)


## Playing together brings hamsters closer.
func mingle() -> void:
	for i in cast.size():
		for j in range(i + 1, cast.size()):
			if not cast[i].kid and not cast[j].kid:
				city.bonds.meet(cast[i].rid, cast[j].rid, Bonds.PLAY, "play")


func let_go(a: Agent) -> void:
	if a.scene != self:
		return
	a.scene = null
	a.tool = -1
	a.cargo = -1
	a.hop = 0.0
	a.clear_plan()
	a.pos.y = view.world.map.ground(Vector2(a.pos.x, a.pos.z)) if not view.world.map.has_flag(Vector2i(int(a.pos.x), int(a.pos.z)), WorldMap.WATER) else a.pos.y
	a.steps = [["do", Agent.WAVE if rng.randf() < 0.6 else Agent.CHEER, 1.4]]
	crowd.restyle(a.rid)


func call_in(a: Agent, p: Vector3, yaw: float) -> void:
	a.clear_plan()
	a.scene = self
	a.tool = -1
	a.cargo = -1
	a.cheek = 0
	a.hidden = false
	a.plan = "play"
	a.steps = [["go", city.net.near(Vector2(p.x, p.z)), stride], ["to", p, stride - 0.25], ["face", yaw]]


## Called by the brain instead of thinking.
func actor(a: Agent) -> void:
	if not _there.has(a):
		_there[a] = true
		a.play(Agent.IDLE)
	if started and not over:
		act(a, cast.find(a))
	else:
		a.wait = 0.3


func names() -> Array:
	var out := []
	for a in cast:
		var r := city.pop.by_id(a.rid)
		if r and out.size() < 3:
			out.append(r.name)
	return out


# --- tools -----------------------------------------------------------------------------------------

## A mark that would end up in a wall or a bush moves closer to the middle.
func mark(offset: Vector3, yaw: float) -> void:
	var p := at + offset
	if room >= 0:
		for k: float in [0.8, 0.62, 0.5]:
			if moments.open_tile(Vector2i(int(p.x), int(p.z)), view.world.map.level_at(Vector2i(int(at.x), int(at.z)))):
				break
			p = at + Vector3(offset.x * k, offset.y, offset.z * k)
	_marks.append([p, yaw])


static func way(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


static func look(from: Vector3, to: Vector3) -> float:
	return atan2(to.x - from.x, to.z - from.z)


func to_viewer() -> float:
	return look(at, view.rig.cam.global_position)


func prop(node: String, offset := Vector3.ZERO, yaw := 0.0, size := 1.0, file := "street") -> MeshInstance3D:
	var n := Models.instance(file, node)
	n.position = offset
	n.rotation.y = yaw
	n.scale = Vector3.ONE * 0.001
	add_child(n)
	create_tween().tween_property(n, "scale", Vector3.ONE * size, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return n


func swap(n: MeshInstance3D, node: String) -> void:
	n.mesh = Models.mesh("street", node)
	n.scale = Vector3.ONE * 0.9
	create_tween().tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Holds a pose until told otherwise.
func pose(a: Agent, clip: int, rate := 1.0) -> void:
	if a.path.size() > 0:
		return
	a.play(clip, rate)
	a.steps.clear()
	a.wait = 0.6


## Restarts a clip from its first frame, for movements that must meet something on time.
func cue(a: Agent, clip: int, time: float) -> void:
	a.steps.clear()
	a.path = PackedVector3Array()
	a.play(clip)
	a.phase = 0.0
	a.wait = time


## Moves an actor by hand, for paths the walkers' net knows nothing about.
func drive(a: Agent, p: Vector3, clip: int, rate := 1.0) -> void:
	var d := p - a.pos
	if Vector2(d.x, d.z).length() > 0.002:
		a.want_yaw = atan2(d.x, d.z)
	a.pos = p
	a.steps.clear()
	a.path = PackedVector3Array()
	a.play(clip, rate)
	a.wait = 0.6


func toss(node: Node3D, from: Vector3, to: Vector3, life: float, high: float, then := Callable()) -> void:
	var x := Toss.new()
	x.node = node
	x.from = from - at
	x.to = to - at
	x.life = life
	x.high = high
	x.then = then
	_tosses.append(x)


## Runs something a little later in the time of the scene.
func after(sec: float, what: Callable) -> void:
	_later.append([sec, what])


func sound(n: String, db := -10.0, pitch := 1.0) -> void:
	var d := view.rig.focus.distance_to(subject())
	if view.rig.dist < 46.0 and d < 16.0:
		Audio.play(n, db - d * 0.7 - maxf(view.rig.dist - 16.0, 0.0) * 0.25, pitch, 0.06)


## Hamsters passing by that have nothing to do with the scene stop and look.
func notice(radius: float, clip: int, time: float) -> void:
	for a in crowd.agents:
		if a.scene == null and a.rid > 0 and not a.hidden and a.pos.distance_to(subject()) < radius and not _there.has(a):
			_there[a] = true
			crowd.react(a, clip, time, subject())
