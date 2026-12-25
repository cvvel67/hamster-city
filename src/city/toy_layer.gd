class_name ToyLayer
extends Node3D
## The wind-up toys on their way through the town. A toy strolls between the places it likes, runs to every
## chore it takes over and stands next to the workshop with a still key when it was sent to rest.

enum Act {IDLE, WALK, WORK, REST}

const CLOSE := 46.0                   # farther away arms, feet and luggage are left out
const ARRIVE := 11.2                  # seconds to a chore, a little less than Toys.WALK
const HURRY := 2.3                    # so many times faster than usual when there is something to do
const VOICE := {"mouse": "squeak3", "frog": "snip", "duck": "quack", "crab": "place", "elephant": "trumpet", "bear": "drum"}
const BEAT := {"dart": 7.0, "hop": 5.6, "waddle": 8.5, "side": 13.0, "roll": 4.0, "march": 7.0}


class Tin:
	var id := ""
	var look := {}
	var root := Node3D.new()
	var frame := Node3D.new()         # what bounces and leans
	var body: MeshInstance3D
	var foot: MeshInstance3D          # stays on the ground when the rest leaps
	var arms: Array[MeshInstance3D] = []
	var load := MeshInstance3D.new()
	var act := Act.IDLE
	var job := ""                     # chore it is running to
	var goal := Vector3.ZERO
	var path := PackedVector3Array()
	var leg := 0
	var pace := 1.0
	var t := 0.0
	var wait := 0.0
	var beat := randf() * 9.0
	var keep := 0.0                   # seconds the luggage stays visible
	var yaw := 0.0
	var want := 0.0
	var y := 0.0
	var foot_y := 0.0
	var roll := 0.0
	var nod := 0.0
	var fat := 0.0
	var hand := [Vector3.ZERO, Vector3.ZERO]
	var shown := [Vector3.ZERO, Vector3.ZERO]
	var gear := -1.0
	var fuss := 0.0


var view: CityView
var city: City
var tins := {}                        # id -> Tin
var _near := true


func setup(v: CityView) -> void:
	view = v
	city = v.city
	city.happened.connect(_on_event)
	sync()


func sync() -> void:
	for id: String in city.s.toys:
		if not tins.has(id):
			_make(id)


func _make(id: String) -> Tin:
	var x := Tin.new()
	x.id = id
	x.look = Defs.toy_of[id].look
	add_child(x.root)
	x.root.add_child(x.frame)
	x.body = Models.instance("toys", id)
	x.frame.add_child(x.body)
	if Models.meshes("toys").has(id + "_base"):
		x.foot = _part(id + "_base", x.root)
	for k: String in ["a", "b"]:
		if x.look.has(k):
			var a := _part("%s_%s" % [id, k], x.frame)
			a.position = Vector3(x.look[k][0], x.look[k][1], x.look[k][2])
			x.arms.append(a)
	x.load.material_override = Models.world_mat
	x.load.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	x.load.visible = false
	if x.look.has("load"):
		x.load.position = Vector3(x.look.load[0], x.look.load[1], x.look.load[2])
	x.frame.add_child(x.load)
	tins[id] = x
	x.root.position = _ground(_haunt(x))
	x.yaw = randf() * TAU
	x.want = x.yaw
	x.wait = randf_range(0.5, 4.0)
	if not city.toys.on(id):
		_go_to_bed(x, true)
	return x


func _part(what: String, parent: Node3D) -> MeshInstance3D:
	var m := Models.instance("toys", what)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


# --- places ----------------------------------------------------------------------------------------------

func _ground(tile: int) -> Vector3:
	var p := city.net.star.get_point_position(tile)
	return Vector3(p.x, view.world.map.ground(p), p.y)


func _door(b: Building) -> int:
	var t := city.net.door_of(b.rect(), b.rot)
	return t if t >= 0 else city.net.near(b.center())


## A tile next to one of the buildings this toy is fond of.
func _haunt(x: Tin) -> int:
	var likes: Array = x.look.likes
	var list := city.s.buildings.filter(func(b: Building) -> bool: return b.active() and (likes.is_empty() or likes.has(b.type)))
	var b: Building = list.pick_random() if list.size() > 0 else city.first("town_hall")
	var t := city.net.star.get_point_position(_door(b))
	return city.net.near(t + Vector2.from_angle(randf() * TAU) * randf_range(0.0, 1.8))


func _bed() -> int:
	var shop := city.first("toy_shop")
	return _door(shop if shop else city.first("town_hall"))


func where(id: String) -> Vector3:
	return tins[id].root.position if tins.has(id) else Vector3.INF


# --- what the town tells them ------------------------------------------------------------------------------

func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"toy":
			if tins.has(d.id):
				view.fx.sparkle(where(d.id) + Vector3(0, 0.6, 0), 24, 0.8)
				view.buildings.bounce(tins[d.id].root, 0.8)
			else:
				var x := _make(d.id)
				x.root.position = _ground(_bed())
				x.act = Act.IDLE
				x.wait = 3.5
				x.want = view.rig.t_yaw
				view.buildings.bounce(x.root, 1.0, 1.2)
				view.fx.confetti(x.root.position + Vector3(0, 1.2, 0), 50)
				view.crowd.cheer(x.root.position, 8.0)
		"toy_go":
			if tins.has(d.id):
				_run(tins[d.id], d.key, d.at)
		"toy_done":
			if tins.has(d.id):
				_done(tins[d.id], d)
		"toy_miss":
			if tins.has(d.id):
				tins[d.id].job = ""
				tins[d.id].t = minf(tins[d.id].t, 1.4)
		"toy_rest":
			if tins.has(d.id):
				if d.on:
					tins[d.id].act = Act.IDLE
					tins[d.id].wait = 0.4
				else:
					_go_to_bed(tins[d.id], false)
		"placed", "moved", "decor", "decor_moved", "gate":
			# nobody wants a house on the head
			for id: String in tins:
				var x: Tin = tins[id]
				if x.act != Act.WALK and city.grid.at(Vector2i(int(x.root.position.x), int(x.root.position.z))) != 0:
					x.root.position = _ground(city.net.near(Vector2(x.root.position.x, x.root.position.z)))
			for id: String in tins:
				if tins[id].act == Act.REST:
					_go_to_bed(tins[id], false)


func _run(x: Tin, key: String, at: Vector2) -> void:
	x.job = key
	x.goal = Vector3(at.x, 0, at.y)
	x.keep = 0.0
	match x.id:
		"duck":
			_carry(x, Models.mesh("toys", "duck_x"), 1.0, 60.0)
		"crab":
			if key[0] == "k":
				_carry(x, Models.mesh("goods", city.s.boat.crates[key.substr(1).to_int()].of), 0.62, 60.0)
	var tile := Vector2i(int(at.x), int(at.y))
	var b: Building = city.by_id.get(city.grid.at(tile))
	if not _send(x, _door(b) if b else city.net.near(at), ARRIVE):
		_arrived(x)


func _carry(x: Tin, mesh: Mesh, size: float, sec: float) -> void:
	x.load.mesh = mesh
	x.load.scale = Vector3.ONE * size
	x.keep = sec


## On foot to a tile, in the given time if there is a hurry. A way that is too long is cut short in a cloud of dust.
func _send(x: Tin, tile: int, sec := 0.0) -> bool:
	var from := city.net.near(Vector2(x.root.position.x, x.root.position.z))
	x.path = Traffic.soft(city, view.world, from, tile)
	x.leg = 1
	x.pace = 1.0
	x.act = Act.WALK
	if x.path.size() < 2:
		# walled in or already there; toys have their own ways
		if x.root.position.distance_to(_ground(tile)) > 0.9:
			_puff(x)
			x.root.position = _ground(tile)
			_puff(x)
		return false
	if sec > 0.0:
		var left := 0.0
		for i in range(1, x.path.size()):
			left += x.path[i].distance_to(x.path[i - 1])
		var reach := float(x.look.speed) * HURRY * sec
		x.pace = clampf(left / (float(x.look.speed) * sec), 1.0, HURRY)
		if left > reach:
			_puff(x)
			while x.leg < x.path.size() - 1 and left > reach:
				left -= x.path[x.leg].distance_to(x.path[x.leg - 1])
				x.leg += 1
			x.root.position = x.path[x.leg - 1]
			_puff(x)
	return true


func _puff(x: Tin) -> void:
	if _seen(x):
		view.fx.dust(x.root.position + Vector3(0, 0.3, 0), 0.5, 12)


func _seen(x: Tin) -> bool:
	return _near and x.root.position.distance_to(view.rig.focus) < view.rig.dist * 0.6


func _arrived(x: Tin) -> void:
	x.path = PackedVector3Array()
	x.t = 0.0
	if not city.toys.on(x.id):
		x.act = Act.REST
		x.want = view.rig.t_yaw + 0.3
	elif x.job != "":
		x.act = Act.WORK
		x.want = atan2(x.goal.x - x.root.position.x, x.goal.z - x.root.position.z)
	elif x.id == "elephant":
		_water(x)
	else:
		x.act = Act.IDLE
		x.wait = randf_range(3.0, 9.0)
		if randf() < 0.5:
			x.want = view.rig.t_yaw + randf_range(-0.7, 0.7)


func _go_to_bed(x: Tin, now: bool) -> void:
	x.job = ""
	x.keep = 0.0
	if now or not _send(x, _bed()):
		var row := 0
		for id: String in city.s.toys:
			if id == x.id:
				break
			row += 0 if city.toys.on(id) else 1
		x.root.position = _ground(city.net.near(city.net.star.get_point_position(_bed()) + Vector2(row % 3 - 1, row / 3) * 0.9))
		_arrived(x)


## The elephant waters whatever grows nearest.
func _water(x: Tin) -> void:
	var here := Vector2(x.root.position.x, x.root.position.z)
	var best: Building = null
	for b in city.s.buildings:
		if b.type in Toys.FARM and b.active() and b.center().distance_to(here) < 4.5 and (best == null or b.center().distance_to(here) < best.center().distance_to(here)):
			best = b
	x.act = Act.WORK if best else Act.IDLE
	x.wait = 5.0
	if best:
		x.want = atan2(best.center().x - here.x, best.center().y - here.y)
		if randf() < 0.4:
			_say(x, -15.0)


## The chore is done, and everybody may see it.
func _done(x: Tin, d: Dictionary) -> void:
	x.job = ""
	if x.act == Act.WALK:
		x.root.position = x.path[-1] if x.path.size() > 0 else x.root.position
		_arrived(x)
	x.act = Act.WORK
	x.t = 0.0
	var p := x.root.position + Vector3(0, float(x.look.top) + 0.1, 0)
	var ahead := x.root.position + Vector3(sin(x.want), 0.5, cos(x.want)) * 0.8
	match x.id:
		"mouse":
			_carry(x, Models.mesh("goods", "gift"), 0.40, 14.0)
			view.fx.sparkle(p, 10, 0.4)
		"frog":
			view.fx.confetti(ahead, 12, 0.6)
		"duck":
			x.keep = 0.0
			if float(d.get("seeds", 0.0)) > 0.0:
				view.fx.seeds(p, 6)
		"crab":
			x.keep = 0.0
			view.fx.splash(ahead, 10)
		"bear":
			view.fx.notes(p, 5)
	_say(x, -9.0)


func _say(x: Tin, db: float) -> void:
	if _seen(x):
		Audio.play(VOICE[x.id], db, randf_range(0.95, 1.1))


## Toy under the finger, "" if there is none.
func pick(screen: Vector2, reach := 70.0) -> String:
	var best := ""
	var cam := view.rig.cam
	for id: String in tins:
		var p := (tins[id] as Tin).root.position + Vector3(0, float(tins[id].look.top) * 0.5, 0)
		if not cam.is_position_behind(p):
			var d := cam.unproject_position(p).distance_to(screen)
			if d < reach:
				reach = d
				best = id
	return best


## A little jump for the player who has touched it.
func greet(id: String) -> void:
	var x: Tin = tins[id]
	view.buildings.bounce(x.root, 0.6)
	view.fx.sparkle(x.root.position + Vector3(0, float(x.look.top), 0), 5, 0.3)
	_say(x, -10.0)
	if x.act == Act.IDLE:
		x.want = view.rig.t_yaw
		x.wait = maxf(x.wait, 3.0)


# --- every frame ------------------------------------------------------------------------------------------------

func _process(dt: float) -> void:
	if tins.is_empty():
		return
	dt = minf(dt, 0.1)
	_near = view.rig.dist < CLOSE
	for id: String in tins:
		_live(tins[id], dt)


func _live(x: Tin, dt: float) -> void:
	x.t += dt
	x.beat += dt * float(BEAT[x.look.gait]) * (0.55 + 0.45 * x.pace)
	x.y = 0.0
	x.foot_y = 0.0
	x.roll = 0.0
	x.nod = 0.0
	x.fat = 0.0
	x.hand = [Vector3.ZERO, Vector3.ZERO]
	match x.act:
		Act.WALK:
			if _advance(x, dt):
				_arrived(x)
		Act.IDLE:
			x.wait -= dt
			_fidget(x)
			if x.wait <= 0.0:
				if not _send(x, _haunt(x)):
					_arrived(x)
		Act.WORK:
			_work(x, dt)
		Act.REST:
			x.nod = 0.10
			x.fat = 0.02
	_pose(x, dt)


func _advance(x: Tin, dt: float) -> bool:
	var h := absf(sin(x.beat))
	var s := sin(x.beat)
	var push := 1.0
	match String(x.look.gait):
		"dart":                       # in short dashes, nose to the ground
			push = 0.42 + 1.5 * smoothstep(-0.2, 0.9, sin(x.beat * 0.45))
			x.nod = 0.05 * push - 0.03
			x.hand[0] = Vector3(0.10 * sin(x.beat * 1.3), 0.45 * sin(x.beat * 0.9), 0)
		"hop":                        # the spring under the frog pushes off, the foot follows
			push = 0.15 + 1.35 * h
			x.y = h * 0.34
			x.foot_y = maxf(h * 0.34 - 0.10, 0.0)
			x.fat = pow(1.0 - h, 3.0) * 0.20 - h * 0.06
			x.nod = -0.12 * cos(x.beat) * signf(s)
			x.hand = [Vector3(0, 0, -0.10 - 0.18 * h), Vector3(0, 0, 0.10 + 0.18 * h)]
		"waddle":
			x.y = h * 0.04
			x.roll = s * 0.12
			x.hand = [Vector3(0, 0, 0.16 + 0.16 * h), Vector3(0, 0, -0.16 - 0.16 * h)]
		"side":
			x.y = absf(sin(x.beat * 1.7)) * 0.035
			x.roll = sin(x.beat * 0.85) * 0.05
			x.hand = [Vector3(-0.25 + 0.2 * s, 0, 0.1), Vector3(-0.25 - 0.2 * s, 0, -0.1)]
		"roll":
			x.nod = sin(x.beat * 0.5) * 0.025
			x.roll = sin(x.beat * 0.7) * 0.020
			x.hand[0] = Vector3(sin(x.beat * 0.8) * 0.10, sin(x.beat * 0.5) * 0.22, 0)
		"march":                      # one, two, one, two, with the drum
			x.y = h * 0.055
			x.roll = s * 0.075
			x.hand = [Vector3(0.10 + 0.55 * maxf(s, 0.0) - 0.55, 0, 0), Vector3(0.10 + 0.55 * maxf(-s, 0.0) - 0.55, 0, 0)]
			_drum(x, dt, 0.9)
	var left := float(x.look.speed) * push * x.pace * dt
	while left > 0.0 and x.leg < x.path.size():
		var d := x.path[x.leg] - x.root.position
		var l := d.length()
		if l <= left:
			x.root.position = x.path[x.leg]
			x.leg += 1
			left -= l
		else:
			x.root.position += d / l * left
			left = 0.0
		if Vector2(d.x, d.z).length() > 0.02:
			x.want = atan2(d.x, d.z) + (PI * 0.5 if x.look.gait == "side" else 0.0)
	return x.leg >= x.path.size()


## Notes now and then, a beat only when somebody is close enough to hear it.
func _drum(x: Tin, dt: float, gap: float) -> void:
	x.fuss -= dt
	if x.fuss <= 0.0:
		x.fuss = gap
		if _seen(x):
			if randf() < 0.45:
				view.fx.notes(x.root.position + Vector3(0, 1.5, 0), 1)
			if view.rig.dist < 24.0:
				Audio.play("drum", -21.0 if gap > 0.5 else -15.0, randf_range(0.96, 1.04))


func _fidget(x: Tin) -> void:
	var c := fposmod(x.t, 5.0)
	match x.id:
		"mouse":                      # sniffs left, sniffs right
			x.nod = 0.06 + 0.04 * sin(x.t * 9.0) * float(c < 2.4)
			x.hand[0] = Vector3(0, 0.35 * sin(x.t * 2.2), 0)
		"frog":                       # tries the scissors on the air
			x.fat = sin(x.t * 3.4) * 0.035
			var k := absf(sin(x.t * 7.0)) * 0.32 if c < 1.4 else 0.05
			x.hand = [Vector3(0, 0, -k), Vector3(0, 0, k)]
		"duck":
			var f := absf(sin(x.t * 9.0)) * 0.7 if c < 0.9 else 0.0
			x.hand = [Vector3(0, 0, f), Vector3(0, 0, -f)]
			x.nod = 0.10 * float(c > 3.0 and c < 3.6)
		"crab":                       # waves at the water
			x.hand = [Vector3(-0.30 + 0.35 * sin(x.t * 5.0), 0, 0), Vector3(-0.15, 0, 0)]
			x.y = 0.02 * absf(sin(x.t * 4.0))
		"elephant":
			x.hand[0] = Vector3(-0.25 * smoothstep(0.0, 0.5, c) * (1.0 - smoothstep(1.6, 2.2, c)), 0.12 * sin(x.t), 0)
		"bear":
			x.hand = [Vector3(-0.55 + 0.30 * absf(sin(x.t * 6.0)) * float(c < 1.6), 0, 0), Vector3(-0.55 + 0.30 * absf(cos(x.t * 6.0)) * float(c < 1.6), 0, 0)]
			x.roll = sin(x.t * 1.4) * 0.02


func _work(x: Tin, dt: float) -> void:
	var s := sin(x.t * 11.0)
	var done := x.job == "" and x.t > (4.2 if x.id == "bear" else (x.wait if x.id == "elephant" else 2.2))
	match x.id:
		"mouse":
			x.nod = 0.16 + 0.05 * s if x.job != "" else -0.12
			x.hand[0] = Vector3(0.2, 0.5 * s, 0)
		"frog":
			var k := 0.08 + 0.34 * absf(s)
			x.hand = [Vector3(0.35, 0, -k), Vector3(0.35, 0, k)]
			x.y = 0.10 * absf(sin(x.t * 6.0)) if x.job == "" else 0.0
			x.fat = 0.04 * s
		"duck":
			x.nod = 0.14 * absf(sin(x.t * 3.0))
			var f := 0.25 + 0.75 * absf(sin(x.t * 12.0)) if x.job == "" else 0.15
			x.hand = [Vector3(0, 0, f), Vector3(0, 0, -f)]
		"crab":
			x.hand = [Vector3(-0.75 + 0.30 * s, 0, 0.1), Vector3(-0.75 - 0.30 * s, 0, -0.1)]
			x.y = 0.03 * absf(s)
		"elephant":
			var up := smoothstep(0.0, 0.7, x.t) * (1.0 - smoothstep(x.wait - 0.8, x.wait, x.t))
			x.hand[0] = Vector3(-0.42 * up, 0.38 * sin(x.t * 1.7) * up, 0)
			x.nod = -0.05 * up
			x.fuss -= dt
			if up > 0.8 and x.fuss <= 0.0:
				x.fuss = 0.24
				if _seen(x):
					var a := x.yaw + 0.38 * sin(x.t * 1.7)
					view.fx.splash(x.root.position + Vector3(sin(a) * 1.35, 0.75, cos(a) * 1.35), 5)
		"bear":
			x.hand = [Vector3(-0.55 + 0.45 * absf(sin(x.t * 9.0)), 0, 0), Vector3(-0.55 + 0.45 * absf(cos(x.t * 9.0)), 0, 0)]
			x.y = 0.05 * absf(sin(x.t * 9.0))
			x.roll = 0.05 * sin(x.t * 4.5)
			_drum(x, dt, 0.35)
	if done:
		x.act = Act.IDLE
		x.wait = randf_range(1.0, 3.0)


func _pose(x: Tin, dt: float) -> void:
	x.yaw = lerp_angle(x.yaw, x.want, 1.0 - exp(-dt * 7.0))
	x.root.rotation.y = x.yaw
	var k := 1.0 - exp(-dt * 18.0)
	x.frame.position.y = x.y
	x.frame.rotation = Vector3(lerpf(x.frame.rotation.x, x.nod, k), 0, lerpf(x.frame.rotation.z, x.roll, k))
	x.frame.scale = Vector3(1.0 + x.fat * 0.5, 1.0 - x.fat, 1.0 + x.fat * 0.5)
	if x.foot:
		x.foot.position.y = x.foot_y
		x.foot.visible = _near
	for i in x.arms.size():
		x.shown[i] = (x.shown[i] as Vector3).lerp(x.hand[i], k)
		x.arms[i].rotation = x.shown[i]
		x.arms[i].visible = _near
	x.keep = maxf(x.keep - dt, 0.0)
	x.load.visible = x.keep > 0.0 and _near
	# 2 runs, 3 stands, 1 stands for so long that snow may settle
	var gear := 2.0 if x.act == Act.WALK or x.act == Act.WORK else (1.0 if x.act == Act.REST else 3.0)
	if gear != x.gear:
		x.gear = gear
		var fx := Vector4(1, 0, gear, x.id.length() / 9.0)
		x.body.set_instance_shader_parameter("fx", fx)
		if x.foot:
			x.foot.set_instance_shader_parameter("fx", fx)
		for a in x.arms:
			a.set_instance_shader_parameter("fx", fx)
		x.load.set_instance_shader_parameter("fx", fx)
