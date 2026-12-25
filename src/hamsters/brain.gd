class_name Brain
extends RefCounted
## Turns a resident's job, home, character and the hour into little plans made of steps.

const HAUL := {"grain": "c_sack", "flour": "c_sack", "twigs": "c_twigs", "planks": "c_twigs", "pebbles": "c_stone", "clay": "c_stone", "bricks": "c_stone", "fluff": "c_fluff", "thread": "c_box", "berries": "c_crate", "cocoa": "c_crate", "glass": "c_glass", "honey": "c_jar", "jam": "c_jar", "buns": "c_bread", "scarves": "c_box", "toys": "c_box", "pots": "c_box", "lanterns": "c_lamp", "cakes": "c_cake", "pralines": "c_box"}

var crowd: Crowd
var city: City
var rng := RandomNumberGenerator.new()
var _waiting: Agent = null            # hamster looking for a chat


func _init(c: Crowd) -> void:
	crowd = c
	city = c.city
	rng.randomize()


func hour() -> float:
	return crowd.world.atmosphere.hour()


func sleeping(a: Agent) -> bool:
	var h := hour()
	var r := city.pop.by_id(a.rid)
	var owl := r != null and r.trait_id == "nightowl"
	var late := 21.0 + fposmod(a.seed * 0.0137, 1.0) * 2.6 + (2.6 if owl else 0.0) - (1.5 if a.kid else 0.0)
	var early := 4.9 + fposmod(a.seed * 0.0271, 1.0) * 1.6
	return h > late or h < early


func at(p: Vector2) -> Vector3:
	return Vector3(p.x, crowd.world.map.ground(p), p.y)


## World position and facing of the k-th work spot of a building.
func spot(b: Building, k: int) -> Array:
	var turns: Array = Defs.spots.get(b.type, [])
	var list: Array = turns[b.rot % 4] if turns.size() == 4 else []
	if list.is_empty():
		var f := Vector2(0, b.size() * 0.5 + 0.35).rotated(-b.rot * PI * 0.5) + b.center()
		return [at(f), PI + b.rot * PI * 0.5]
	var s: Array = list[k % list.size()]
	var p := Vector2(s[0], s[1]).rotated(-b.rot * PI * 0.5) + b.center()
	return [Vector3(p.x, crowd.world.map.height_of(b.pos), p.y), deg_to_rad(float(s[2])) + b.rot * PI * 0.5]


func door(b: Building) -> int:
	return city.net.door_of(b.rect(), b.rot)


func center3(b: Building) -> Vector3:
	return Vector3(b.center().x, crowd.world.map.height_of(b.pos), b.center().y)


## First placement when a city is loaded: everybody is already somewhere sensible.
func settle(a: Agent, r: Resident) -> void:
	var b: Building = city.by_id.get(r.job)
	var h: Building = city.by_id.get(r.home)
	var with := _carer(a, r) if a.kid else null
	if with and not with.hidden and not sleeping(a):
		a.pos = with.pos
		a.yaw = with.yaw
		return
	if sleeping(a) and h:
		a.pos = at(crowd.city.net.star.get_point_position(door(h))) if door(h) >= 0 else center3(h)
		a.hidden = true
		a.plan = "sleep"
		return
	if b and b.active() and rng.randf() < 0.75:
		var k := b.workers.find(r.id)
		var s := spot(b, maxi(k, 0))
		a.pos = s[0]
		a.want_yaw = s[1]
		a.yaw = s[1]
		_work_steps(a, b, maxi(k, 0), rng.randf_range(4.0, 16.0))
	else:
		var hall := city.first("town_hall")
		var p := Vector2(hall.center()) + Vector2(rng.randf_range(-4, 4), rng.randf_range(2.6, 6.0))
		var t := city.net.near(p)
		if t >= 0:
			a.pos = at(city.net.star.get_point_position(t))
	a.phase = rng.randf() * 6.0


## A newcomer walks in from the edge of the clearing with a bundle, a little one is simply there.
func arrive(a: Agent, r: Resident) -> void:
	if a.kid:
		var c := _carer(a, r)
		var home: Building = city.by_id.get(r.home)
		if c:
			a.pos = c.pos + Vector3(0.4, 0, 0.4)
		elif home and door(home) >= 0:
			a.pos = at(city.net.star.get_point_position(door(home)))
		a.steps = [["plan", "play"], ["do", Agent.JUMP, 1.1], ["do", Agent.CHEER, 2.0], ["do", Agent.WOW, 1.6]]
		return
	var m := crowd.world.map
	var edge := city.net.near(m.from_uv(rng.randf_range(-7.0, 7.0), 12.5))
	var hall := city.first("town_hall")
	a.pos = at(city.net.star.get_point_position(edge))
	a.cargo = crowd.gear("c_box") if not r.nest else -1
	a.steps = [["plan", "arrive"], ["go", door(hall)], ["cargo", -1], ["do", Agent.WAVE, 1.8], ["do", Agent.CHEER, 1.6]]
	var h: Building = city.by_id.get(r.home)
	if h:
		a.steps.append_array([["go", door(h)], ["do", Agent.WOW, 1.4]])


func crew_start(a: Agent, k: int) -> void:
	var b: Building = city.by_id.get(a.crew)
	var hall := city.first("town_hall")
	a.pos = at(city.net.star.get_point_position(door(hall))) + Vector3(k * 0.5, 0, 0.2)
	a.steps = [["go", door(b), 1.7]]


func crew_home(a: Agent) -> void:
	var hall := city.first("town_hall")
	a.tool = -1
	a.steps = [["do", Agent.CHEER, 2.2], ["go", door(hall), 1.2], ["do", Agent.IDLE, 0.2]]


func think(a: Agent) -> void:
	if a.scene:
		a.scene.actor(a)
		return
	if a.crew > 0:
		_crew_work(a)
		return
	if a.rid == 0:
		return
	var r := city.pop.by_id(a.rid)
	if r == null:
		return
	if a.pose:
		_model(a)
		return
	if sleeping(a):
		_sleep(a, r)
		return
	if a.hidden:
		a.hidden = false
		a.steps = [["do", Agent.GROOM if rng.randf() < 0.5 else Agent.IDLE, rng.randf_range(0.8, 2.2)]]
		return
	if a.kid:
		_childhood(a, r)
		return
	var b: Building = city.by_id.get(r.job)
	if b and b.active() and not b.paused and rng.randf() < 0.80:
		_work(a, r, b)
	else:
		_leisure(a, r)


func _sleep(a: Agent, r: Resident) -> void:
	var h: Building = city.by_id.get(r.home)
	a.tool = -1
	a.cargo = -1
	if a.hidden:
		a.wait = rng.randf_range(2.0, 5.0)
		return
	if h == null:
		a.steps = [["plan", "sleep"], ["do", Agent.SLEEP, 14.0]]
		return
	var c := center3(h)
	a.steps = [["plan", "home"], ["go", door(h)], ["to", c.lerp(at(city.net.star.get_point_position(door(h))) if door(h) >= 0 else c, 0.45)], ["hide", true], ["plan", "sleep"], ["do", Agent.IDLE, 3.0]]


func _work(a: Agent, r: Resident, b: Building) -> void:
	var k := maxi(b.workers.find(r.id), 0)
	var s := spot(b, k)
	var p: Vector3 = s[0]
	a.steps = [["plan", "work"]]
	if a.pos.distance_to(p) > 0.4:
		a.steps.append_array([["tool", -1], ["go", door(b)], ["to", p]])
	a.steps.append(["face", s[1]])
	_work_steps(a, b, k, rng.randf_range(12.0, 24.0))


func _work_steps(a: Agent, b: Building, k: int, time: float) -> void:
	var clip: int = Agent.CLIP.get(b.def.get("clip", "idle"), 0)
	if b.block != "" and b.block != "paused":
		# nothing to do: wait, look around, take a nap by the wall
		a.steps.append_array([["tool", -1], ["do", [Agent.IDLE, Agent.SIT, Agent.SLEEP, Agent.GROOM][rng.randi() % 4], rng.randf_range(5.0, 9.0)]])
		return
	a.steps.append_array([["tool", crowd.gear(b.def.get("tool", ""))], ["do", clip, time, rng.randf_range(0.9, 1.1)]])
	if b.def.has("sell"):
		a.steps.append_array([["do", Agent.TALK, rng.randf_range(4.0, 8.0)], ["do", Agent.WAVE, 1.6]])
		return
	if b.def.has("out"):
		var good: String = b.def.out.keys()[0]
		if rng.randf() < 0.62:
			_haul(a, b, good)
		elif b.def.has("in") and rng.randf() < 0.7:
			_fetch(a, b, b.def["in"].keys()[rng.randi() % b.def["in"].size()])
	elif b.def.has("idea") and rng.randf() < 0.4:
		a.steps.append_array([["do", Agent.WOW, 1.6], ["do", Agent.READ, 6.0]])


## Carries finished goods to the closest store or, for treats, straight to the market.
func _haul(a: Agent, b: Building, good: String) -> void:
	var hub := _hub(b, Defs.goods[Defs.gi(good)].cat == "product")
	if hub == null:
		return
	var h := door(hub)
	var pouch: bool = good in ["grain", "berries", "cocoa"] and rng.randf() < 0.5
	a.steps.append_array([["tool", -1], ["plan", "haul"]])
	if pouch:
		a.steps.append_array([["do", Agent.EAT, 1.4], ["cheek", 8]])
	else:
		a.steps.append(["cargo", crowd.gear(HAUL.get(good, "c_box"))])
	a.steps.append_array([["go", h], ["do", Agent.IDLE, 0.7], ["cargo", -1], ["cheek", 0], ["call", crowd.delivered.emit.bind(at(city.net.star.get_point_position(h)) if h >= 0 else a.pos, good)], ["do", Agent.WAVE if rng.randf() < 0.3 else Agent.IDLE, 0.9]])


func _fetch(a: Agent, b: Building, good: String) -> void:
	var hub := _hub(b, false)
	if hub == null:
		return
	a.steps.append_array([["tool", -1], ["plan", "haul"], ["go", door(hub)], ["do", Agent.IDLE, 0.6], ["cargo", crowd.gear(HAUL.get(good, "c_box"))], ["go", door(b)], ["do", Agent.IDLE, 0.5], ["cargo", -1]])


func _hub(b: Building, sell: bool) -> Building:
	var best: Building = null
	var top := INF
	for o in city.s.buildings:
		if not o.active() or not (o.type in City.FIND_HUB):
			continue
		var d := o.center().distance_to(b.center()) * (0.4 if sell and o.type == "market" else 1.0)
		if d < top:
			top = d
			best = o
	return best


func _crew_work(a: Agent) -> void:
	var b: Building = city.by_id.get(a.crew)
	if b and b.type == "square" and city.feasts.working():
		_decorate(a, b)
		return
	if b == null or b.phase == Building.Phase.READY:
		return
	if b.type == "railway":
		# on the platform, there is nothing but air around it
		var q0 := b.center() + Vector2(rng.randf_range(-1.1, 1.1), rng.randf_range(-0.6, 0.9))
		a.steps = [["to", Vector3(q0.x, 0.05, q0.y), 1.2], ["face", rng.randf_range(-0.4, 1.6)], ["do", Agent.HAMMER if rng.randf() < 0.8 else Agent.IDLE, rng.randf_range(3.5, 7.0)]]
		return
	var n := b.size() * 0.5 + 0.38
	var side := rng.randi() % 3
	var q := rng.randf_range(-0.7, 0.7) * b.size() * 0.5
	var o: Vector2 = [Vector2(q, n), Vector2(n, q), Vector2(q * 0.6, n)][side]
	var p := b.center() + o.rotated(-b.rot * PI * 0.5)
	var c := b.center()
	a.steps = [["to", Vector3(p.x, crowd.world.map.height_of(b.pos), p.y), 1.2], ["face", atan2(c.x - p.x, c.y - p.y)], ["do", Agent.HAMMER if rng.randf() < 0.8 else Agent.IDLE, rng.randf_range(3.5, 7.0)]]


## One of eight places on the record that keep clear of the needle.
func _groove(b: Building, k: int, r: float) -> Vector3:
	var q := b.rot * PI * 0.5 + deg_to_rad(150.0 + k * 38.0)
	return center3(b) + Vector3(sin(q) * r, FeastLayer.TOP, cos(q) * r)


## A little dance on the gramophone square, wherever there is room.
func _waltz(a: Agent, b: Building) -> bool:
	if city.feasts.working():
		return false
	var from := rng.randi() % 8
	for i in 8:
		var p := _groove(b, (from + i) % 8, 1.46)
		if crowd.agents.any(func(o: Agent) -> bool: return o != a and not o.hidden and o.pos.distance_to(p) < 0.6):
			continue
		var c := center3(b)
		var turn := atan2(c.x - p.x, c.z - p.z) + (PI if rng.randf() < 0.4 else 0.0)
		a.steps = [["plan", "waltz"], ["go", city.net.near(Vector2(p.x, p.z))], ["to", p], ["face", turn], ["do", Agent.DANCE, rng.randf_range(5.0, 9.0)], ["face", turn + PI], ["do", Agent.DANCE, rng.randf_range(4.0, 7.0)], ["do", Agent.CHEER if rng.randf() < 0.5 else Agent.TALK, 2.0]]
		return true
	return false


## Preparations for a feast: hammering, tying and carrying around the middle of the record.
func _decorate(a: Agent, b: Building) -> void:
	var c := center3(b)
	var p := _groove(b, rng.randi() % 8, 1.42)
	a.steps = [["tool", -1], ["to", p, 1.2], ["face", atan2(c.x - p.x, c.z - p.z)], ["tool", crowd.gear(["hammer", "brush", ""][rng.randi() % 3])], ["do", [Agent.HAMMER, Agent.STIR, Agent.HAMMER, Agent.PICK][rng.randi() % 4], rng.randf_range(2.5, 5.0)]]


# --- free time ----------------------------------------------------------------------------

func _leisure(a: Agent, r: Resident) -> void:
	a.tool = -1
	a.cargo = -1
	var x := rng.randf()
	if crowd.rain > 0.4:
		_wet_walk(a, x)
		return
	if crowd.guest != Vector3.INF and rng.randf() < 0.22 and _meet(a):
		return
	if rng.randf() < 0.55 and _friend_time(a, r):
		return
	if x < 0.30 and _chat(a):
		return
	if x < 0.62 and _visit(a):
		return
	if x < 0.80:
		_picnic(a)
		return
	_stroll(a, r)


## In the rain: splash about, stand under the umbrella or hurry to a roof.
func _wet_walk(a: Agent, x: float) -> void:
	if x < 0.30:
		var t := _near_tile(a, 4.0)
		a.steps = [["plan", "walk"], ["go", t, 1.4], ["do", Agent.JUMP, 1.05], ["call", _splash.bind(a)], ["do", Agent.CHEER if rng.randf() < 0.5 else Agent.IDLE, 1.0]]
	elif x < 0.62 and _visit(a):
		return
	elif a.brolly < 0:
		var b: Building = city.s.buildings[rng.randi() % city.s.buildings.size()]
		a.steps = [["plan", "walk"], ["go", door(b), 1.8], ["do", Agent.GROOM, rng.randf_range(2.0, 4.0)]]
	else:
		var t := _near_tile(a, 9.0)
		a.steps = [["plan", "walk"], ["go", t, 0.9], ["do", Agent.IDLE, rng.randf_range(2.0, 5.0)]]


func _splash(a: Agent) -> void:
	crowd.splashed.emit(a.pos)


## Two free hamsters meet half-way and gossip.
func _chat(a: Agent) -> bool:
	if _waiting != null and _waiting != a and not _waiting.hidden and _waiting.steps.size() <= 1 and _waiting.path.is_empty() and _waiting.pos.distance_to(a.pos) < 14.0 and absf(_waiting.pos.y - a.pos.y) < 0.2:
		var b := _waiting
		_waiting = null
		_talk(a, b, false)
		return true
	_waiting = a
	a.steps = [["plan", "rest"], ["do", [Agent.IDLE, Agent.GROOM, Agent.SITEAT][rng.randi() % 3], rng.randf_range(5.0, 8.0)]]
	return true


## a walks over to b, both talk face to face; good friends end it with a hug.
func _talk(a: Agent, b: Agent, warm: bool, then := Callable()) -> void:
	var t := city.net.near(Vector2(b.pos.x, b.pos.z))
	var d := (a.pos - b.pos)
	d.y = 0.0
	d = d.normalized() if d.length() > 0.1 else Vector3(1, 0, 0)
	var time := rng.randf_range(4.0, 7.0)
	var far := a.pos.distance_to(b.pos)
	var travel := far / Crowd.PACE * 1.25 + 0.5
	var fa := atan2(-d.x, -d.z)
	var hug := (a.size + b.size) * 0.215
	a.steps = [["plan", "chat"], ["go", t, 1.7 if warm and far > 5.0 else 1.0], ["to", b.pos + d * 0.72], ["face", fa]]
	if far < 2.0:
		a.steps.remove_at(1)
	elif warm and far > 5.0:
		travel *= 0.62
	b.clear_plan()
	b.steps = [["plan", "chat"], ["do", Agent.WAVE, minf(travel, 2.0)], ["do", Agent.IDLE, maxf(travel - 2.0, 0.1)], ["face", atan2(d.x, d.z)]]
	if warm:
		a.steps.append_array([["to", b.pos + d * hug, 0.7], ["face", fa], ["call", _in_step.bind(a, b)], ["do", Agent.HUG, 3.0], ["to", b.pos + d * 0.72, 0.6], ["face", fa]])
		b.steps.append_array([["do", Agent.CHEER, 0.7], ["do", Agent.HUG, 3.0], ["do", Agent.IDLE, 0.7]])
	a.steps.append_array([["do", Agent.TALK, time], ["do", Agent.EAT if rng.randf() < 0.3 else Agent.WAVE, 1.6], ["call", _met.bind(a, b, then)]])
	b.steps.append_array([["do", Agent.TALK, time], ["do", Agent.WAVE, 2.2]])


## Two in a hug sway together.
func _in_step(a: Agent, b: Agent) -> void:
	a.phase = 0.0
	b.phase = PI * 0.5
	crowd.loved.emit((a.pos + b.pos) * 0.5)


func _met(a: Agent, b: Agent, then: Callable) -> void:
	if a.rid and b.rid and not a.kid and not b.kid:
		city.bonds.meet(a.rid, b.rid, Bonds.PLAY, "play")
	if then.is_valid():
		then.call()


# --- friends -------------------------------------------------------------------------------

func _idle(b: Agent) -> bool:
	return b != null and not b.hidden and b.scene == null and not b.carried.is_valid() and b.mate == null and not b.pose and b.crew == 0 and not (b.plan in ["work", "haul", "sleep", "home", "arrive", "chat", "guest"]) and not crowd.agents.any(func(o: Agent) -> bool: return o.mate == b and not o.kid)


## A friend who is around and has nothing important to do.
func _pal(a: Agent, r: Resident) -> Agent:
	var best: Agent = null
	var top := 15.0
	for id: int in city.bonds.friends(r.id):
		var b: Agent = crowd.by_rid.get(id)
		if _idle(b):
			var d := a.pos.distance_to(b.pos) - (4.0 if city.bonds.best(r.id, id) else 0.0)
			if d < top:
				top = d
				best = b
	return best


func _friend_time(a: Agent, r: Resident) -> bool:
	var b := _pal(a, r)
	if b == null or absf(a.pos.y - b.pos.y) > 0.3:
		return false
	var close := city.bonds.best(a.rid, b.rid)
	var x := rng.randf()
	if x < 0.45:
		_talk(a, b, close or rng.randf() < 0.5, _promenade.bind(a, b))
	elif x < 0.70 and _bench(a, b):
		pass
	elif x < 0.85:
		_talk(a, b, close or rng.randf() < 0.35)
	else:
		# a little dance, just because
		_talk(a, b, false, func() -> void:
			for q: Agent in [a, b]:
				q.steps = [["plan", "fun"], ["do", Agent.DANCE, 6.0], ["do", Agent.CHEER, 1.4]]
			a.phase = 0.0
			b.phase = 0.0)
	return true


## Side by side through the town, with a stop on the way.
func _promenade(a: Agent, b: Agent) -> void:
	if a.scene or b.scene or a.hidden or b.hidden or a.pose or b.pose:
		return
	a.steps = [["plan", "pair"], ["go", _near_tile(a, 10.0), 0.85], ["do", Agent.TALK, rng.randf_range(2.5, 4.0)], ["go", _near_tile(a, 13.0), 0.85], ["do", Agent.IDLE, 1.2]]
	crowd.join(b, a, Agent.SIDE, 34.0)
	b.plan = "pair"


## Two on one bench, sharing a snack.
func _bench(a: Agent, b: Agent) -> bool:
	for d in city.s.decor:
		if d.type != "bench":
			continue
		var c := Vector2(d.pos) + Vector2.ONE * 0.5
		if c.distance_to(Vector2(a.pos.x, a.pos.z)) > 14.0 or crowd.agents.any(func(o: Agent) -> bool: return o != a and o != b and o.plan == "rest" and Vector2(o.pos.x, o.pos.z).distance_to(c) < 0.8):
			continue
		var ang := int(d.rot) * PI * 0.5
		var y: float = crowd.world.map.height_of(d.pos)
		var tile := city.net.near(c + Vector2(0, 0.95).rotated(-ang))
		var time := rng.randf_range(12.0, 20.0)
		b.clear_plan()
		for k in 2:
			var q: Agent = [a, b][k]
			var seat := c + Vector2(-0.24 + 0.48 * k, 0.05).rotated(-ang)
			q.steps = [["plan", "rest"], ["go", tile], ["to", Vector3(seat.x, y + 0.24, seat.y), 0.7], ["face", ang + (0.35 if k == 0 else -0.35)], ["do", Agent.SITEAT if k == 0 else Agent.SIT, time], ["call", _met.bind(a, b, Callable())]]
		return true
	return false


# --- little ones -----------------------------------------------------------------------------

func _carer(a: Agent, r: Resident) -> Agent:
	var best: Agent = null
	var top := 20.0
	for id: int in r.carers:
		var c: Agent = crowd.by_rid.get(id)
		if c and not c.hidden and c.scene == null and not c.pose and not c.carried.is_valid():
			var d := a.pos.distance_to(c.pos) if a.pos != Vector3.ZERO else 0.0
			if d < top:
				top = d
				best = c
	return best


## Follow somebody big, ride along, play, get into puddles, fall asleep where one stands.
func _childhood(a: Agent, r: Resident) -> void:
	a.tool = -1
	a.cargo = -1
	var x := rng.randf()
	if crowd.rain > 0.4 and x < 0.6:
		_wet_walk(a, 0.0)
		return
	var c := _carer(a, r)
	if c and x < 0.62:
		if a.pos.distance_to(c.pos) > 3.0:
			a.steps = [["plan", "tail"], ["go", city.net.near(Vector2(c.pos.x, c.pos.z)), 1.8]]
			return
		var ride := c.hat < 0 and c.cargo < 0 and rng.randf() < 0.55
		crowd.join(a, c, Agent.RIDE if ride else Agent.TAIL, rng.randf_range(16.0, 34.0))
		a.plan = "tail"
		return
	var merry := city.first("carousel")
	if merry and x < 0.72 and merry.center().distance_to(Vector2(a.pos.x, a.pos.z)) < 30.0:
		to_carousel(a, merry)
		return
	var yard := city.first("playground")
	if yard and x < 0.76 and yard.center().distance_to(Vector2(a.pos.x, a.pos.z)) < 30.0:
		var s := spot(yard, rng.randi() % 6)
		a.steps = [["plan", "play"], ["go", door(yard), 1.8], ["to", s[0], 1.5], ["face", s[1]], ["do", [Agent.CHEER, Agent.DANCE, Agent.SIT][rng.randi() % 3], rng.randf_range(6.0, 12.0)]]
		return
	if x < 0.93:
		a.steps = [["plan", "play"]]
		for k in rng.randi_range(2, 4):
			a.steps.append_array([["go", _near_tile(a, 3.5), 1.8], ["do", [Agent.JUMP, Agent.JUMP, Agent.CHEER, Agent.WOW, Agent.DANCE][rng.randi() % 5], 1.1]])
		return
	a.steps = [["plan", "nap"], ["face", crowd.rig.yaw + rng.randf_range(-0.5, 0.5)], ["do", Agent.SLEEP, rng.randf_range(9.0, 15.0)], ["do", Agent.GROOM, 1.6]]


## In front of the wardrobe: a look at the player, a turn, another look.
func _model(a: Agent) -> void:
	var y := crowd.rig.t_yaw
	a.steps = [["plan", "pose"], ["face", y + 0.25], ["do", Agent.POSE, 4.6], ["face", y + 2.3], ["do", Agent.IDLE, 0.5], ["face", y + 3.6], ["do", Agent.WAVE, 1.6], ["face", y + 5.2], ["do", Agent.IDLE, 0.5]]


## Something new to wear: joy first, then a look over the shoulder.
func delight(a: Agent) -> void:
	if not a.pose:
		return
	var y := crowd.rig.t_yaw
	a.clear_plan()
	a.steps = [["plan", "pose"], ["face", y + rng.randf_range(-0.1, 0.35)], ["do", [Agent.CHEER, Agent.WOW, Agent.POSE, Agent.POSE][rng.randi() % 4], 1.5], ["do", Agent.POSE, 3.0]]


## Stops whatever a hamster does and stands it on open ground for a fitting.
func model(a: Agent, on: bool) -> void:
	if on == a.pose:
		return
	if on and a.scene:
		a.scene.stop()
	a.pose = on
	a.clear_plan()
	a.tool = -1
	a.cargo = -1
	a.cheek = 0
	if not on:
		return
	var here := Vector2(a.pos.x, a.pos.z)
	if a.hidden:
		a.hidden = false
	var t := city.net.near(here)
	if t >= 0:
		a.pos = at(city.net.star.get_point_position(t))
	a.want_yaw = crowd.rig.t_yaw + 0.25


## A traveller is in town: neighbours come to listen and to look at the strange luggage.
func _meet(a: Agent) -> bool:
	var g := crowd.guest
	if a.pos.distance_to(g) > 26.0 or crowd.agents.filter(func(o: Agent) -> bool: return o.plan == "guest").size() >= 4:
		return false
	var side: float = [-2.2, 1.9, -1.4, 2.7][a.rid % 4]
	var turn := crowd.rig.yaw + side + rng.randf_range(-0.2, 0.2)
	var p := g + Vector3(sin(turn), 0, cos(turn)) * rng.randf_range(1.1, 1.5)
	var t := city.net.near(Vector2(p.x, p.z))
	if city.net.star.get_point_position(t).distance_to(Vector2(p.x, p.z)) > 1.2:
		return false
	a.steps = [["plan", "guest"], ["go", t], ["to", p], ["face", atan2(g.x - p.x, g.z - p.z)], ["do", Agent.WAVE, 1.4], ["do", [Agent.TALK, Agent.WOW, Agent.SITEAT][rng.randi() % 3], rng.randf_range(5.0, 10.0)], ["do", Agent.TALK, 2.0]]
	return true


## Benches, fountains, the tea house, the stage: whatever the player has built for fun.
func _visit(a: Agent) -> bool:
	var options := []
	for d in city.s.decor:
		var n := int(Defs.decor_of[d.type].size)
		var c := Vector2(d.pos) + Vector2.ONE * n * 0.5
		if c.distance_to(Vector2(a.pos.x, a.pos.z)) < 22.0:
			options.append(d)
	for b in city.s.buildings:
		if b.def.has("fun") and b.active():
			options.append(b)
			options.append(b)
			if b.type == "square" and city.feasts.held():
				for k in 6:
					options.append(b)
			if b.type == "carousel":
				for k in 5:
					options.append(b)
	for r: String in city.s.districts:
		var g: Dictionary = city.s.districts[r]
		if (Vector2(g.pos) + Vector2.ONE * 1.5).distance_to(Vector2(a.pos.x, a.pos.z)) < 24.0:
			options.append(r)
			options.append(r)
	if options.is_empty():
		return false
	var o: Variant = options[rng.randi() % options.size()]
	if o is String:
		_at_gate(a, o)
		return true
	if o is Building:
		var b: Building = o
		if b.type == "square":
			return _waltz(a, b)
		if b.type == "carousel":
			to_carousel(a, b)
			return true
		var s := spot(b, rng.randi() % 6)
		var clip: int = {"tea_house": Agent.SITEAT, "playground": Agent.CHEER, "theatre": Agent.SIT}.get(b.type, Agent.SIT)
		a.steps = [["plan", "fun"], ["go", door(b)], ["to", s[0]], ["face", s[1]], ["do", clip, rng.randf_range(7.0, 13.0)], ["do", Agent.CHEER if rng.randf() < 0.5 else Agent.TALK, 2.0]]
		return true
	var dd: Dictionary = o
	var n := int(Defs.decor_of[dd.type].size)
	var c := Vector2(dd.pos) + Vector2.ONE * n * 0.5
	var ang := int(dd.rot) * PI * 0.5
	var y: float = crowd.world.map.height_of(dd.pos)
	var tile := city.net.near(c + Vector2(0, n * 0.5 + 0.45).rotated(-ang))
	if dd.type == "bench":
		var seat := c + Vector2(rng.randf_range(-0.2, 0.2), 0.05).rotated(-ang)
		a.steps = [["plan", "rest"], ["go", tile], ["to", Vector3(seat.x, y + 0.24, seat.y), 0.7], ["face", ang], ["do", [Agent.SIT, Agent.SITEAT, Agent.READ][rng.randi() % 3], rng.randf_range(9.0, 18.0)]]
		return true
	var turn := rng.randf() * TAU
	var stand := c + Vector2(cos(turn), sin(turn)) * (n * 0.5 + 0.38)
	var clip2: int = {"fountain": Agent.SIT, "pondlet": Agent.SITEAT, "flowerbed": Agent.GROOM, "statue": Agent.WOW, "stringlights": Agent.DANCE, "gumball": Agent.SITEAT, "table": Agent.SITEAT}.get(dd.type, [Agent.IDLE, Agent.WOW, Agent.SIT][rng.randi() % 3])
	if int(dd.get("who", 0)) == a.rid and dd.has("pose"):
		# next to its own monument, in the same pose: is it really me?
		var side := c + Vector2(n * 0.5 + 0.35, 0.55).rotated(-ang)
		var held: Array = StatueLayer.POSE[dd.pose]
		a.steps = [["plan", "rest"], ["go", tile], ["to", Vector3(side.x, y, side.y)], ["face", ang + PI], ["do", Agent.WOW, 2.5], ["face", ang], ["do", Agent.POSE if held[2].size() > 0 else held[0], rng.randf_range(7.0, 11.0)], ["do", Agent.CHEER, 1.6]]
		return true
	a.steps = [["plan", "rest"], ["go", tile], ["to", Vector3(stand.x, y, stand.y)], ["face", atan2(c.x - stand.x, c.y - stand.y)], ["do", clip2, rng.randf_range(6.0, 12.0)]]
	return true


## Every gate invites to something else: mending, nibbling peas, a chat, a lick of sugar, a nap.
func _at_gate(a: Agent, r: String) -> void:
	var g: Dictionary = city.s.districts[r]
	var c := Vector2(g.pos) + Vector2.ONE * 1.5
	var ang := int(g.rot) * PI * 0.5
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var stand := c + Vector2(0.36 * side, rng.randf_range(-0.35, 0.35)).rotated(-ang)
	var y: float = crowd.world.map.height_of(g.pos + Vector2i.ONE)
	var tile := crowd.world.map.idx(Districts.lane(g)[0 if rng.randf() < 0.5 else 2])
	var fun := []
	match String(g.theme):
		"craft":
			fun = [["do", Agent.WOW, 2.0], ["do", Agent.HAMMER, rng.randf_range(3.0, 6.0)], ["do", Agent.CHEER, 1.6]]
		"garden":
			fun = [["do", Agent.PICK, rng.randf_range(2.5, 4.0)], ["do", Agent.EAT, 3.0], ["do", Agent.GROOM, 2.0]]
		"trade":
			fun = [["do", Agent.TALK, rng.randf_range(4.0, 7.0)], ["do", Agent.WAVE, 1.6]]
		"play":
			fun = [["do", Agent.EAT, rng.randf_range(2.5, 4.5)], ["do", Agent.JUMP, 2.4]]
		_:
			fun = [["do", Agent.SIT, 2.0], ["do", Agent.SLEEP if rng.randf() < 0.5 else Agent.READ, rng.randf_range(6.0, 12.0)]]
	a.steps = [["plan", "gate"], ["go", tile], ["to", Vector3(stand.x, y, stand.y)], ["face", ang + PI * 0.5 * side]] + fun


## Off to the carousel; when all the seats are taken, watching is fun too.
func to_carousel(a: Agent, b: Building) -> void:
	var c := center3(b)
	a.steps = [["plan", "fun"], ["go", door(b)], ["call", func() -> void:
		if crowd.carousel.is_valid() and crowd.carousel.call(a):
			return
		a.steps = [["face", atan2(c.x - a.pos.x, c.z - a.pos.z)], ["do", Agent.WOW, 2.0], ["do", [Agent.CHEER, Agent.SITEAT, Agent.WAVE][rng.randi() % 3], rng.randf_range(4.0, 8.0)]]]]


func _picnic(a: Agent) -> void:
	var t := _near_tile(a, 5.0)
	a.steps = [["plan", "eat"], ["go", t], ["face", rng.randf_range(-0.6, 1.8)], ["do", Agent.SITEAT, rng.randf_range(6.0, 12.0)], ["do", Agent.GROOM, 2.4]]


func _stroll(a: Agent, r: Resident) -> void:
	var t := _near_tile(a, 11.0)
	a.steps = [["plan", "walk"], ["go", t], ["face", rng.randf_range(-0.6, 1.8)], ["do", Agent.DANCE if r.trait_id == "musical" and rng.randf() < 0.6 else Agent.IDLE, rng.randf_range(2.0, 5.0)]]


func _near_tile(a: Agent, r: float) -> int:
	for k in 8:
		var p := Vector2(a.pos.x, a.pos.z) + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r))
		var t := Vector2i(p)
		var i := crowd.world.map.idx(t)
		if city.net.vacant(i) and city.grid.at(t) == 0 and not city.net.solid.has(i) and not crowd.taken(i, a):
			return i
	return city.net.near(Vector2(a.pos.x, a.pos.z))
