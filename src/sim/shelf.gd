class_name Shelf
extends RefCounted
## What the town is saving up for. Letters, crates, wishes, guests, the feast, the next wind-up toy, the next
## gate, the present goal and the notes on the board all ask for goods. Until those lie on the shelf, workshops have to manage with a part
## of what is made and the stalls leave them alone. A note on the board is a purchase that the town makes by
## itself as soon as it can afford it, even while nobody is watching.

const SAVE := 0.4                     # share of fresh goods that goes to the shelf first
const PILE := 0.10                    # building materials always keep a small pile
const MOST := 0.92                    # no more of the store than this is ever set aside
const SOON := 5.0                     # minutes a wish may take without anybody else lending a hand
const KINDS := ["up", "build", "region"]
const FROM := 4                       # bloom level at which the board is hung up

var c: City
var s: CityState
var want := {}                        # good id -> units asked for
var why := {}                         # good id -> {reason: units}
var asked := {}                       # good index -> true: somebody ought to be working on this
var _big := {}                        # good id -> the biggest single wish that the store can hold
var _own := false                     # the board itself is buying right now


func _init(city: City) -> void:
	c = city
	s = city.s


# --- saving up ---------------------------------------------------------------------------------------

## Adds up who is waiting for what.
func sort_out() -> void:
	want.clear()
	why.clear()
	asked.clear()
	_big.clear()
	for o: Dictionary in s.orders:
		for w: Array in o.get("wants", []):
			_ask(w[0], float(w[1]), "order")
	for k: Dictionary in s.boat.get("crates", []):
		if not k.done:
			_ask(k.of, float(k.n), "boat")
	for r in s.residents:
		if r.wish.get("kind", "") == "good":
			_ask(r.wish.of, float(r.wish.n), "wish")
	_ask_all(c.guests.wanted(), "guest")
	_ask_all(c.feasts.wanted(), "feast")
	_ask_all(c.toys.wanted(), "toy")
	_ask_all(c.districts.wanted(), "gate")
	_ask_all(_goal(), "goal")
	for p: Dictionary in s.plans:
		_ask_all(cost(p), "plan")
	for id: String in want:
		if short(Defs.gi(id)):
			_call(Defs.gi(id))
	var goal := c.progress.goal()
	if goal.get("kind", "") == "made" and goal.has("of") and not c.progress.goal_done():
		_call(Defs.gi(goal.of))


## A good somebody waits for needs a hand, and so does everything it is made of.
func _call(g: int) -> void:
	if asked.has(g):
		return
	asked[g] = true
	for id: String in Defs.maker.get(Defs.goods[g].id, {}).get("in", {}):
		var i := Defs.gi(id)
		if s.stock[i] < maxf(c.eco.hold[i], c.eco.cap * 0.03):
			_call(i)


## Is it worth sending more hands? Not for something that will be there in a few minutes anyway.
func urgent(g: int, per_min: float) -> bool:
	return float(want.get(Defs.goods[g].id, 0.0)) - s.stock[g] > maxf(per_min, 0.0) * SOON


## Tells the workshops and the stalls what to leave alone.
func apply() -> void:
	var cap := c.eco.cap
	var slack := _slack()
	for g in c.eco.n:
		var id: String = Defs.goods[g].id
		var x: float = want.get(id, 0.0)
		var big := minf(_big.get(id, 0.0) + slack, cap)
		if x > 0.0:
			c.eco.keep[g] = minf(c.eco.keep[g] + (x + slack) / cap, maxf(0.97, big / cap))
		var pile := PILE * cap if City.MATERIALS.has(id) else 0.0
		c.eco.hold[g] = 0.0 if s.modes[g] == 2 else minf(maxf(x + slack if x > 0.0 else 0.0, pile), maxf(MOST * cap, big))


## The economy calls a mark reached a little below it, so the marks stand a little above the wish.
func _slack() -> float:
	return c.eco.cap * Economy.BAND * 2.0 + 0.5


func _ask(id: String, n: float, reason: String) -> void:
	if n <= 0.0 or not Defs.good_index.has(id):
		return
	want[id] = want.get(id, 0.0) + n
	if n <= c.eco.cap - _slack():
		_big[id] = maxf(_big.get(id, 0.0), n)
	if not why.has(id):
		why[id] = {}
	why[id][reason] = why[id].get(reason, 0.0) + n


func _ask_all(goods: Dictionary, reason: String) -> void:
	for id: String in goods:
		_ask(id, float(goods[id]), reason)


## The purchase the present goal is waiting for, unless it hangs on the board anyway.
func _goal() -> Dictionary:
	if c.progress.goal().get("kind", "") == "festyn" and not c.progress.goal_done():
		return c.progress.festyn_cost()
	var p := c.progress.goal_plan()
	return cost(p) if not p.is_empty() and find(p.kind, p.what) < 0 else {}


## Is somebody waiting for more of this than there is?
func short(g: int) -> bool:
	return s.stock[g] < float(want.get(Defs.goods[g].id, 0.0))


## The most important reason a good is being kept back, "" if it is not.
func reason(id: String) -> String:
	var best := ""
	var top := 0.0
	for k: String in why.get(id, {}):
		if why[id][k] > top:
			top = why[id][k]
			best = k
	return best


# --- the notes on the board ----------------------------------------------------------------------------

## How many notes fit on the board: the clock gives more room as it grows.
func room() -> int:
	return 1 + int(c.hall_level() >= 3) + int(c.hall_level() >= 5) + int(c.bon("plans"))


func open() -> bool:
	return s.level >= FROM


## `what` is a building id for "up", a type for "build" and a region for "region".
func find(kind: String, what: Variant) -> int:
	for i in s.plans.size():
		if s.plans[i].kind == kind and str(s.plans[i].what) == str(what):
			return i
	return -1


func pin(kind: String, what: Variant, pos := Vector2i(-1, -1), rot := 0) -> bool:
	if not KINDS.has(kind) or find(kind, what) >= 0 or s.plans.size() >= room():
		return false
	var p := {kind = kind, what = what, pos = pos, rot = rot, told = false}
	if state(p) == "gone":
		return false
	s.plans.append(p)
	c.dirty_rates = true
	c.emit_event("plan", {plan = p, on = true})
	return true


func take_down(i: int) -> void:
	if i < 0 or i >= s.plans.size():
		return
	var p: Dictionary = s.plans[i]
	s.plans.remove_at(i)
	c.dirty_rates = true
	c.emit_event("plan", {plan = p, on = false})


## The player has bought it without waiting for the board, so the note has done its job. A plot stays marked
## out when another building of the same kind goes up somewhere else.
func bought(kind: String, what: Variant, r := Rect2i()) -> void:
	var i := find(kind, what)
	if i < 0 or _own:
		return
	if kind == "build" and s.plans[i].pos.x >= 0 and not r.intersects(Rect2i(s.plans[i].pos, r.size)):
		return
	take_down(i)


func cost(p: Dictionary) -> Dictionary:
	match String(p.kind):
		"up":
			var b: Building = c.by_id.get(int(p.what))
			return c.cost_of(b.type, b.level + (2 if b.phase == Building.Phase.UPGRADING else 1)) if b and b.level < Defs.max_level(b.type) else {}
		"build":
			return c.cost_of(p.what, 1)
	return Defs.region_of[p.what].cost if Defs.region_of.has(p.what) else {}


## "" can be done now · "cost" · "store" too small a store · "gone" makes no sense any more · or what else
## it has to wait for: "hall", "busy", "queue", "level", "limit", "region", "far"
func state(p: Dictionary) -> String:
	var x := ""
	match String(p.kind):
		"up":
			var b: Building = c.by_id.get(int(p.what))
			if b == null or b.level >= Defs.max_level(b.type):
				return "gone"
			x = c.can_upgrade(b)
		"build":
			if not Defs.building.has(p.what):
				return "gone"
			x = c.can_build(p.what)
		"region":
			if not Defs.region_of.has(p.what) or s.regions.has(p.what):
				return "gone"
			x = c.can_unlock(p.what)
	if x == "max" or x == "open":
		return "gone"
	if x == "cost":
		var k := cost(p)
		for id: String in k:
			if Defs.good_index.has(id) and float(k[id]) > c.eco.cap - _slack():
				return "store"
	return x


## How much of it is there already, 0 to 1.
func share(p: Dictionary) -> float:
	var k := cost(p)
	var sum := 0.0
	for id: String in k:
		sum += clampf(c.amount(id) / maxf(float(k[id]), 0.001), 0.0, 1.0)
	return sum / maxf(k.size(), 1.0)


## Seconds until everything is there if the town goes on like this, INF if it never will be.
func wait(p: Dictionary, pace := 1.0) -> float:
	var t := 0.0
	var k := cost(p)
	for id: String in k:
		var left := float(k[id]) - c.amount(id)
		if left <= 0.0:
			continue
		var flow := c.eco.income if id == "seeds" else (c.eco.idea_rate if id == "ideas" else (c.eco.net(Defs.gi(id)) if Defs.good_index.has(id) else 0.0))
		if flow <= 0.0001:
			return INF
		t = maxf(t, left / flow * 60.0 / maxf(pace, 0.01))
	return t


## When to look at the board again: soon after the next note can be paid, every ten minutes at the latest.
func next(pace: float) -> float:
	var t := 1e9
	for p: Dictionary in s.plans:
		if state(p) == "cost":
			t = minf(t, clampf(wait(p, pace) + 0.5, 5.0, 600.0))
	return t


## Does everything on the board that can be done. New regions are opened by the player, they are worth it.
func tick() -> void:
	for p: Dictionary in s.plans.duplicate():
		match state(p):
			"gone":
				s.plans.erase(p)
				c.dirty_rates = true
				c.emit_event("plan", {plan = p, on = false})
			"":
				if p.kind == "region":
					if not p.told:
						p.told = true
						c.emit_event("plan_ready", {plan = p})
				elif _do(p):
					s.plans.erase(p)
					s.bump("plans")
					c.dirty_rates = true
					c.emit_event("plan_go", {plan = p})
			"cost":
				p.told = false


func _do(p: Dictionary) -> bool:
	_own = true
	var done := c.upgrade(c.by_id[int(p.what)]) if p.kind == "up" else _put_up(p)
	_own = false
	return done


func _put_up(p: Dictionary) -> bool:
	var d: Dictionary = Defs.building[p.what]
	var pos: Vector2i = p.pos
	if not d.get("fixed", false) and (pos.x < 0 or c.grid.check_house(Rect2i(pos, Vector2i.ONE * int(d.size)), d.region) != ""):
		# somebody has put a bench there in the meantime: the nearest free spot will do
		var near := pos if pos.x >= 0 else Vector2i(c.first("town_hall").center())
		pos = c.grid.find_spot(int(d.size), near, d.region)
		if pos.x < 0:
			return false
	return c.build(p.what, pos, int(p.rot)) != null
