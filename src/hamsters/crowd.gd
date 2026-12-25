class_name Crowd
extends Node3D
## Every hamster on screen. Bodies and each piece of gear are one MultiMesh, posed in the shader;
## this class moves agents along paths, keeps their buffers fresh and lets `Brain` decide what is next.

signal tapped(rid: int)
signal delivered(at: Vector3, good: String)
signal splashed(at: Vector3)
signal loved(at: Vector3)

const CAP := 192
const PACE := 0.95
var far_from := 46.0                  # camera distance where the simple body takes over
const BROLLIES := ["u_leaf", "u_red", "u_shroom", "", "u_blue", "u_leaf", ""]

var city: City
var world: World
var rig: CameraRig
var brain: Brain
var agents: Array[Agent] = []
var by_rid := {}
var limit := 120
var gear_index := {}
var _gear_sets: Array[MultiMesh] = []
var _gear_nodes: Array[MultiMeshInstance3D] = []
var _body: MultiMesh
var _body_node: MultiMeshInstance3D
var _near: Mesh
var _far: Mesh
var _buf := PackedFloat32Array()
var _gbuf: Array[PackedFloat32Array] = []
var _frame := 0
var _worn := {}
var _worn_wait := 0.0
var visible_count := 0
var spotlight := Vector3.INF          # somebody the player looks at from close by: nobody walks through the picture
var rain := 0.0                       # told by the sky
var guest := Vector3.INF               # where a traveller has set up camp
var carousel := Callable()             # asks for a seat on the carousel: (agent) -> bool


func setup(c: City, w: World, r: CameraRig) -> void:
	city = c
	world = w
	rig = r
	brain = Brain.new(self)
	_near = Models.mesh("hamster", "near")
	_far = Models.mesh("hamster", "far")
	_body_node = _layer(_near, true)
	_body = _body_node.multimesh
	var gear := Models.meshes("hamster_gear")
	for k: String in gear:
		gear_index[k] = _gear_sets.size()
		var n := _layer(gear[k], false)
		_gear_nodes.append(n)
		_gear_sets.append(n.multimesh)
		_gbuf.append(PackedFloat32Array())
	if city.s.wear_map.size() != world.map.size * world.map.size:
		city.s.wear_map.resize(world.map.size * world.map.size)
	world.show_wear(city.s.wear_map)
	sync(true)


func _layer(m: Mesh, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	Models.custom(mm)
	mm.mesh = m
	mm.instance_count = 8
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Models.hamster_mat
	n.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(120, 30, 120))
	if not shadow:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Creates or retires agents so they mirror the residents and building crews.
func sync(settle := false) -> void:
	var alive := {}
	for r in city.s.residents:
		alive[r.id] = true
		if not by_rid.has(r.id):
			var a := _make(r)
			by_rid[r.id] = a
			agents.append(a)
			if settle:
				brain.settle(a, r)
			else:
				brain.arrive(a, r)
		dress(by_rid[r.id], r)
	for id: int in by_rid.keys():
		if not alive.has(id):
			agents.erase(by_rid[id])
			by_rid.erase(id)
	_sync_crews()


func _make(r: Resident) -> Agent:
	var a := Agent.new()
	a.rid = r.id
	a.seed = r.id * 7919
	a.phase = fposmod(r.id * 1.37, 7.0)
	a.brolly = gear(BROLLIES[(r.id * 13 + 5) % BROLLIES.size()])
	dress(a, r)
	return a


func gear(n: String) -> int:
	return gear_index.get(n, -1)


## Coat, size and clothes. Little ones grow a bit every hour.
func dress(a: Agent, r: Resident) -> void:
	a.kid = r.kid > 0.0
	a.look = r.look()
	a.size = 0.92 + 0.16 * fposmod(r.id * 0.618, 1.0)
	if a.kid:
		a.size *= lerpf(0.56, 0.74, clampf((city.now - r.kid) / Bonds.GROW, 0.0, 1.0))
	var hat := city.wardrobe.hat_of(r)
	a.hat = gear(hat) if hat != "" else -1
	a.extras.clear()
	for w in r.wear:
		if gear_index.has(w):
			a.extras.append(gear_index[w])


## Somebody has new clothes or has grown up.
func restyle(rid: int) -> void:
	var r := city.pop.by_id(rid)
	if r and by_rid.has(rid):
		dress(by_rid[rid], r)


func _sync_crews() -> void:
	var need := {}
	for b in city.s.buildings:
		if b.phase != Building.Phase.READY and not b.queued:
			need[b.id] = 2
	if city.feasts.working() and city.feasts.square():
		need[city.feasts.square().id] = 3
	var gone: Array[Agent] = []
	for a in agents:
		if a.crew != 0:
			if need.has(a.crew):
				need[a.crew] -= 1
			elif a.crew > 0:
				a.crew = -1
				a.clear_plan()
				brain.crew_home(a)
			if a.crew == -1 and a.steps.is_empty():
				gone.append(a)
	for a in gone:
		agents.erase(a)
	for id: int in need:
		for k in range(need[id]):
			var a := Agent.new()
			a.crew = id
			a.seed = id * 31 + k * 977
			a.look = Resident.code((id * 5 + k * 3) % 14, 1, k * 3)
			a.size = 0.98
			a.hat = gear("thimble")
			a.tool = gear("hammer" if k == 0 else "brush")
			brain.crew_start(a, k)
			agents.append(a)


func _process(dt: float) -> void:
	if city == null:
		return
	_frame += 1
	dt = minf(dt, 0.1)
	var cam := rig.cam
	var far_mode := rig.dist > far_from
	_body.mesh = _far if far_mode else _near
	_buf.resize(0)
	for g in _gbuf:
		g.resize(0)
	var shown := 0
	var planes := cam.get_frustum()
	var left := planes[2]
	var right := planes[4]
	var top := planes[3]
	var bottom := planes[5]
	var eye := cam.global_position
	var aim := spotlight + Vector3(0, 0.45, 0) - eye
	for i in agents.size():
		var a := agents[i]
		var p := a.pos + Vector3(0, 0.4, 0)
		var on := not a.hidden and left.distance_to(p) < 0.8 and right.distance_to(p) < 0.8 and top.distance_to(p) < 0.8 and bottom.distance_to(p) < 0.8
		if on or (i + _frame) % 8 == 0:
			var step := dt + a.nap
			a.nap = 0.0
			_advance(a, step)
		else:
			a.nap += dt
		if on and shown < limit and not (spotlight.is_finite() and _in_the_way(p - eye, aim)):
			shown += 1
			# umbrellas open one after another as the first drops fall
			a.umbrella = a.brolly if rain > 0.25 + fposmod(a.seed * 0.113, 0.5) else -1
			a.write()
			_buf.append_array(a.data)
			if a.hat >= 0:
				_gbuf[a.hat].append_array(a.data)
			if a.open:
				_gbuf[a.umbrella].append_array(a.data)
			for g in a.extras:
				if not far_mode:
					_gbuf[g].append_array(a.data)
			if a.tool >= 0:
				_gbuf[a.tool].append_array(a.data)
			if a.cargo >= 0:
				_gbuf[a.cargo].append_array(a.data)
	visible_count = shown
	_push(_body, _buf, shown)
	for g in _gear_sets.size():
		var n := _gbuf[g].size() / Agent.width
		_gear_nodes[g].visible = n > 0
		if n > 0:
			_push(_gear_sets[g], _gbuf[g], n)
	_worn_wait -= dt
	if _worn_wait <= 0.0:
		_worn_wait = 2.5
		_flush_trails()
	for i in range(agents.size() - 1, -1, -1):
		if agents[i].crew == -1 and agents[i].steps.is_empty():
			agents.remove_at(i)


## Between the camera and whoever stands in the spotlight.
static func _in_the_way(d: Vector3, aim: Vector3) -> bool:
	var k := d.dot(aim) / aim.length_squared()
	return k > 0.0 and k < 0.93 and (d - aim * k).length() < 0.95


static func _push(mm: MultiMesh, buf: PackedFloat32Array, n: int) -> void:
	if mm.instance_count < n:
		mm.instance_count = nearest_po2(n)
	buf.resize(mm.instance_count * Agent.width)
	mm.buffer = buf
	mm.visible_instance_count = n


func _advance(a: Agent, dt: float) -> void:
	a.phase += dt * a.rate
	if a.blend < 1.0:
		a.blend = minf(a.blend + dt * 5.5, 1.0)
	if a.perched and (a.mate == null or a.mode != Agent.RIDE):
		a.perched = false
		a.hop = 0.0
		a.pos = brain.at(Vector2(a.pos.x, a.pos.z))
	if a.carried.is_valid():
		a.carried.call(a, dt)
		return
	if a.mate:
		_tag_along(a, dt)
	elif a.path.size() > 0:
		_walk(a, dt)
	elif a.wait > 0.0:
		a.wait -= dt
	elif not a.steps.is_empty():
		_next(a)
	else:
		brain.think(a)
	a.yaw = lerp_angle(a.yaw, a.want_yaw, 1.0 - exp(-dt * 9.0))


func _next(a: Agent) -> void:
	var s: Array = a.steps.pop_front()
	match String(s[0]):
		"go":
			_go(a, s[1], s[2] if s.size() > 2 else 1.0)
		"to":
			# straight line, used for the last steps into a yard or a doorway
			var p: Vector3 = s[1]
			a.path = PackedVector3Array([a.pos, p])
			a.leg = 1
			a.speed = PACE * (s[2] if s.size() > 2 else 0.9)
			a.play(Agent.CARRY if a.cargo >= 0 else Agent.WALK, _legs(a, a.speed / 0.9))
		"do":
			a.play(int(s[1]), s[3] if s.size() > 3 else 1.0)
			a.wait = float(s[2])
		"face":
			a.want_yaw = float(s[1])
		"tool":
			a.tool = int(s[1])
		"cargo":
			a.cargo = int(s[1])
		"cheek":
			a.cheek = int(s[1])
		"hide":
			a.hidden = bool(s[1])
		"plan":
			a.plan = s[1]
		"call":
			(s[1] as Callable).call()


func _go(a: Agent, target: int, pace := 1.0) -> void:
	var net := city.net
	var from := net.near(Vector2(a.pos.x, a.pos.z))
	var pts := net.path(from, target)
	if pts.is_empty():
		a.wait = 0.4
		return
	# everybody keeps to a lane of their own, so a busy path is a stream and not a single file of ghosts
	var lane := Vector2(fposmod(a.seed * 0.6180, 1.0) - 0.5, fposmod(a.seed * 0.7549, 1.0) - 0.5) * 0.56
	var out := PackedVector3Array([a.pos])
	for i in range(1, pts.size()):
		var q := pts[i]
		out.append(Vector3(q.x + lane.x, world.map.ground(q), q.y + lane.y))
	a.path = out
	a.goal = target
	a.lane = lane
	a.leg = 1
	a.speed = PACE * pace * (0.92 + 0.16 * fposmod(a.seed * 0.37, 1.0))
	if out.size() < 2:
		a.path = PackedVector3Array()
		return
	a.play(Agent.CARRY if a.cargo >= 0 else (Agent.RUN if pace > 1.5 else Agent.WALK), _legs(a, a.speed / 0.9 if pace <= 1.5 else a.speed / 1.7))


## Short legs take more steps.
static func _legs(a: Agent, rate: float) -> float:
	return rate / a.size if a.kid else rate


# --- keeping up with somebody ------------------------------------------------------------------

func join(a: Agent, m: Agent, how: int, time: float) -> void:
	a.clear_plan()
	a.mate = m
	a.mode = how
	a.mate_time = time
	a.tool = -1
	a.cargo = -1
	a.goal = -1
	a.fidget = 0.0


func _free(p: Vector2, y: float) -> bool:
	var t := Vector2i(p)
	var m := world.map
	return m.inside(t) and m.has_flag(t, WorldMap.WALK) and city.grid.at(t) == 0 and not city.net.solid.has(m.idx(t)) and absf(m.height_of(t) - y) < 0.12


## Little ones toddle after a carer or ride on the head, friends walk side by side.
func _tag_along(a: Agent, dt: float) -> void:
	var m := a.mate
	a.mate_time -= dt
	if a.mate_time <= 0.0 or m.hidden or m.scene or m.carried.is_valid() or m.mate == a or by_rid.get(m.rid) != m or a.pos.distance_to(m.pos) > 9.0:
		a.mate = null
		a.trail.clear()
		a.play(Agent.IDLE)
		return
	var going := m.path.size() > 0 or m.mate != null
	var way := Vector2(sin(m.yaw), cos(m.yaw))
	var side := Vector2(way.y, -way.x)
	if a.mode == Agent.RIDE:
		# up there every step of the carer can be felt
		var sway := sin(m.phase * 13.0) * 0.066 * m.size if m.clip == Agent.WALK else 0.0
		var top := m.size * (0.86 + (absf(cos(m.phase * 13.0)) * 0.045 if m.clip == Agent.WALK else 0.0))
		a.perched = true
		a.pos = m.pos + Vector3(-side.x * sway - way.x * 0.03, top, -side.y * sway - way.y * 0.03)
		a.hop = m.hop
		a.yaw = m.yaw
		a.want_yaw = m.yaw
		a.play(Agent.SIT if going else Agent.WAVE)
		return
	if a.trail.is_empty() or a.trail[-1].distance_to(m.pos) > 0.16:
		a.trail.append(m.pos)
	var to := a.trail[0]
	var gap := 0.10
	var lag := a.trail.size() * 0.16
	if a.mode == Agent.SIDE:
		var q := Vector2(m.pos.x, m.pos.z) + side * (0.56 if a.seed % 2 else -0.56)
		if _free(q, m.pos.y):
			to = Vector3(q.x, m.pos.y, q.y)
			a.trail.clear()
			lag = Vector2(to.x - a.pos.x, to.z - a.pos.z).length()
		else:
			gap = 0.62
	else:
		gap = 0.60
	var d := Vector2(to.x - a.pos.x, to.z - a.pos.z)
	var l := d.length()
	if a.trail.size() > 1 and l < 0.14:
		a.trail.remove_at(0)
		to = a.trail[0]
		d = Vector2(to.x - a.pos.x, to.z - a.pos.z)
		l = d.length()
	var walking := a.clip == Agent.WALK or a.clip == Agent.RUN
	if (lag if a.trail.size() > 0 else l) > gap + (0.0 if walking else 0.28) and l > 0.01:
		var hurry := lag > gap + 0.75
		var v := maxf(m.speed if going else PACE, PACE * 0.8) * (1.75 if hurry else (1.12 if lag > gap + 0.2 else 0.98))
		var k := minf(v * dt, l) / l
		a.pos.x += d.x * k
		a.pos.z += d.y * k
		a.pos.y = lerpf(a.pos.y, to.y, minf(k * 1.6, 1.0))
		a.want_yaw = atan2(d.x, d.y) if l > 0.12 or not going else m.yaw
		a.play(Agent.RUN if hurry else Agent.WALK, _legs(a, v / (1.7 if hurry else 0.9)))
		a.fidget = 0.0
		return
	if going:
		a.want_yaw = m.yaw
		return
	# the mate stands still: watch, help or fool around
	a.fidget -= dt
	if a.fidget <= 0.0:
		a.fidget = randf_range(2.4, 5.0)
		a.want_yaw = atan2(m.pos.x - a.pos.x, m.pos.z - a.pos.z)
		if a.kid and m.clip in [Agent.HAMMER, Agent.DIG, Agent.STIR, Agent.PICK, Agent.READ, Agent.EAT, Agent.SITEAT, Agent.DANCE] and randf() < 0.6:
			a.play(m.clip, 1.15)
			a.want_yaw = m.want_yaw
		else:
			a.play([Agent.CHEER, Agent.JUMP, Agent.SIT, Agent.IDLE, Agent.WAVE, Agent.DANCE][randi() % 6] if a.kid else [Agent.TALK, Agent.TALK, Agent.IDLE][randi() % 3])
			if a.clip == Agent.JUMP:
				a.phase = 0.0
				a.fidget = 1.1


## True when somebody else already rests on this tile or is on the way there.
func taken(tile: int, me: Agent) -> bool:
	if guest != Vector3.INF and guest.distance_to(Vector3(tile % world.map.size + 0.5, guest.y, tile / world.map.size + 0.5)) < 1.5:
		return true
	for a in agents:
		if a != me and not a.hidden and a.goal == tile:
			return true
	return false


func _walk(a: Agent, dt: float) -> void:
	var left := a.speed * dt
	var n := a.path.size()
	while left > 0.0 and a.leg < n:
		var q := a.path[a.leg]
		var d := q - a.pos
		var l := Vector2(d.x, d.z).length()
		var from := a.path[a.leg - 1]
		var seg := Vector2(q.x - from.x, q.z - from.z).length()
		if l <= maxf(left, 0.22) and a.leg < n - 1:
			a.leg += 1            # cut corners a little for a soft curve
			continue
		if l <= left or l < 0.02:
			a.pos = q
			a.leg += 1
			left -= l
			continue
		var k := left / l
		a.pos.x += d.x * k
		a.pos.z += d.z * k
		if seg > 0.01:
			var f := clampf(1.0 - (l - left) / seg, 0.0, 1.0)
			a.pos.y = lerpf(from.y, q.y, f)
			a.hop = sin(f * PI) * 0.34 if seg > 2.6 and absf(q.y - from.y) < 0.2 else 0.0
		a.want_yaw = atan2(d.x, d.z)
		left = 0.0
	if a.leg >= n:
		a.path = PackedVector3Array()
		a.hop = 0.0
		a.play(Agent.IDLE)
	var t := int(a.pos.z - a.lane.y) * world.map.size + int(a.pos.x - a.lane.x)
	if t != a.last_tile:
		a.last_tile = t
		_tread(t)


## Paws wear the grass down; busy routes turn into real footpaths.
func _tread(t: int) -> void:
	var w := city.s.wear_map
	if t >= 0 and t < w.size() and w[t] < 250:
		city.s.wear_map[t] = mini(w[t] + 6, 250)
		_worn[t] = true


## Only so much grass may be trodden at a time: when the total grows too large, all of it recovers
## a little, so quiet shortcuts heal while the busiest routes stay.
func _flush_trails() -> void:
	if _worn.is_empty():
		return
	var sum := 0
	for v in city.s.wear_map:
		sum += v
	var limit := 4500 + 2300 * city.s.regions.size() + 60 * city.s.residents.size()
	if sum > limit:
		var cut := 3 if sum < limit * 1.3 else 10
		for t in city.s.wear_map.size():
			if city.s.wear_map[t] > 0:
				city.s.wear_map[t] = maxi(city.s.wear_map[t] - cut, 0)
	for t: int in _worn:
		if city.net.star.has_point(t):
			city.net.star.set_point_weight_scale(t, city.net.weight(city.grid, city.s.wear_map, t))
	world.show_wear(city.s.wear_map)
	_worn.clear()


# --- reactions ------------------------------------------------------------------------

func cheer(around: Vector3, radius := 9.0, clip := Agent.CHEER, time := 2.6) -> void:
	for a in agents:
		if not a.hidden and a.pos.distance_to(around) < radius:
			react(a, clip, time + randf() * 0.8, around)


func react(a: Agent, clip: int, time: float, at: Variant = null) -> void:
	if a.carried.is_valid():
		if clip in [Agent.CHEER, Agent.WAVE, Agent.WOW]:
			a.play(clip)
			a.fidget = time               # nobody jumps off a moving platform
		return
	var keep := a.steps.duplicate()
	var path := a.path
	var goal := Vector3.INF if path.is_empty() else path[-1]
	a.clear_plan()
	if at is Vector3:
		a.want_yaw = atan2(at.x - a.pos.x, at.z - a.pos.z)
	a.steps = [["do", clip, time]]
	if goal != Vector3.INF:
		a.steps.append(["go", city.net.near(Vector2(goal.x, goal.z))])
	a.steps.append_array(keep)
	a.play(Agent.IDLE)


func pick(screen: Vector2, reach := 60.0) -> Agent:
	var best: Agent = null
	var top := reach
	for a in agents:
		if a.hidden or a.rid == 0:
			continue
		var p := a.pos + Vector3(0, 0.42, 0)
		if rig.cam.is_position_behind(p):
			continue
		var d := rig.cam.unproject_position(p).distance_to(screen)
		if d < top:
			top = d
			best = a
	return best
