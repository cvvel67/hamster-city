class_name Progress
extends RefCounted
## Bloom level, goal chain, daily tasks, achievements, research, collections and the festival.

const DAILY_KINDS := ["made", "upgrades", "orders", "boost", "finds", "decor", "sold"]
const RIBBONS := ["prod", "trade", "craft", "joy"]
const LEARN := 6                       # the first goals teach and come strictly one after another
const AHEAD := 6                       # so many further goals may be handed in before the present one is done
const DREAMS := ["made", "orders", "upgrades", "wishes", "sold", "research", "boats", "feasts", "festyn", "plans"]

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s


func add_xp(v: float) -> void:
	s.xp += v
	while s.xp >= Defs.xp_need(s.level):
		s.xp -= Defs.xp_need(s.level)
		s.level += 1
		var gift := Defs.nice(maxf(40.0 * s.level, c.eco.income * 6.0))
		s.seeds += gift
		if s.level % 3 == 0:
			s.acorns += 1
		c.touch()
		c.emit_event("level", {level = s.level, seeds = gift, acorns = 1 if s.level % 3 == 0 else 0, unlocks = unlocks_at(s.level)})
		if s.level % 5 == 0:
			c.stories.note("bloom", [s.level])


func unlocks_at(level: int) -> Array:
	var out := []
	for d: Dictionary in Defs.buildings:
		if d.id == "town_hall":
			continue
		for l: Array in d.limits:
			if int(l[0]) == level:
				out.append({kind = "building", id = d.id, more = int(l[1]) > 1})
	for d: Dictionary in Defs.decor:
		if int(d.level) == level:
			out.append({kind = "decor", id = d.id})
	for d: Dictionary in Defs.regions:
		if int(d.level) == level and level > 1:
			out.append({kind = "region", id = d.id})
	if level == Districts.FROM:
		out.append({kind = "district", id = ""})
	for d: Dictionary in Defs.toys:
		if int(d.level) == level:
			out.append({kind = "toy", id = d.id})
	for d: Dictionary in Defs.buildings:
		for k in range(1, d.get("at", []).size()):
			if int(d.at[k]) == level:
				out.append({kind = "stage", id = d.id, n = k + 1})
	return out


# --- goals -------------------------------------------------------------------

## First the written chain, then one dream of a resident after another. While the present goal takes
## its time, one that has been met further down the list may be handed in before it.
func goal() -> Dictionary:
	if s.goal < Defs.goals.size():
		var now: Dictionary = Defs.goals[s.goal]
		if s.goal >= LEARN and not _met(now):
			for g: Dictionary in coming(AHEAD):
				if _met(g):
					return g
		return now
	if not s.dreams.has("at"):
		var g := _dream()
		if g.is_empty():
			return g
		s.dreams.at = g
	return s.dreams.at


## The goals behind the present one that have not been handed in yet.
func coming(n: int) -> Array:
	var out := []
	var i := s.goal + 1
	while i < Defs.goals.size() and out.size() < n:
		if not s.ahead.has(Defs.goals[i].id):
			out.append(Defs.goals[i])
		i += 1
	return out


func _met(g: Dictionary) -> bool:
	return goal_have(g) >= float(g.n) - 0.01        # sold and made goods are sums of many small parts


## Something a town of this size does in about a day. Every kind comes once before any comes again.
func _dream() -> Dictionary:
	var k := int(s.dreams.get("n", 0))
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(s.created), k / DREAMS.size()])
	var order := DREAMS.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x: String = order[i]
		order[i] = order[j]
		order[j] = x
	for i in order.size():
		var kind: String = order[(k + i) % order.size()]
		var g := {id = "dream_%d" % k, kind = kind, n = _dream_size(kind)}
		if g.n <= 0.0 or (kind == s.dreams.get("last", "") and i < order.size() - 1):
			continue
		if kind == "made":
			var best := _best_products()
			g.of = best[k % best.size()][0]
			g.n = Defs.nice(maxf(float(best[k % best.size()][1]) * 720.0, 50.0))
		g.base = count_for(g)
		g.seeds = Defs.nice(maxf(c.eco.income * 30.0, 5000.0))
		g.acorns = 5 if k % 5 == 4 else 2
		g.xp = Defs.nice(Defs.xp_need(s.level) * 0.06)
		if s.residents.size() > 0:
			g.who = s.residents[hash([int(s.created), k]) % s.residents.size()].id
		return g
	return {}


func _dream_size(kind: String) -> float:
	match kind:
		"made":
			return 1.0 if _best_products().size() > 0 else 0.0
		"sold":
			return Defs.nice(c.eco.market_rate * 720.0) if c.first("market") else 0.0
		"orders":
			return 10.0 if c.trade.post_office() else 0.0
		"boats":
			return 2.0 if c.trade.harbor() else 0.0
		"upgrades":
			return 6.0 if s.buildings.any(func(b: Building) -> bool: return c.can_upgrade(b) in ["", "cost", "busy", "queue"]) else 0.0
		"research":
			return 1.0 if c.first("library") and Defs.research.any(func(r: Dictionary) -> bool: return research_open(r)) else 0.0
		"feasts":
			return 1.0 if c.feasts.square() else 0.0
		"festyn":
			return 1.0 if festyn_open() else 0.0
	return 4.0


## The three goods that bring most, as [id, pieces per minute].
func _best_products() -> Array:
	var can := c.trade.producible()
	var out := []
	for g: int in can:
		if can[g] > 0.0:
			out.append([Defs.goods[g].id, can[g], can[g] * c.eco.price[g]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return out.slice(0, 3)


## How far the present goal has come, from 0 to g.n.
func goal_have(g: Dictionary) -> float:
	return clampf(count_for(g) - float(g.get("base", 0.0)), 0.0, float(g.n))


func count_for(g: Dictionary) -> float:
	match String(g.kind):
		"have":
			return s.buildings.filter(func(b: Building) -> bool: return b.type == g.of and b.active()).size()
		"level":
			var m := 0
			for b in s.buildings:
				if b.type == g.of and b.active():
					m = maxi(m, b.level)
			return m
		"made":
			return s.stat("made_" + g.of) if g.has("of") else s.stat("made")
		"residents":
			return s.residents.size()
		"region":
			return 1.0 if s.regions.has(g.of) else 0.0
		"regions":
			return s.regions.size()
		"treasures":
			return s.treasures.size()
		"research":
			var k := 0
			for id: String in s.research:
				k += int(s.research[id])
			return k
		"decor":
			return s.decor.size()
		"festyn":
			return s.festyns
		"days":
			return s.stat("days")
		"friends":
			return s.friends.size()
		"kids":
			return s.stat("raised")
		"coats":
			return c.coats.rare()
		"looks":
			return c.feasts.looks()
		"gates":
			return s.districts.size()
		"district":
			return c.districts.complete()
		"toys":
			return c.toys.levels()
		"works":
			return c.works.stages()
	return s.stat(g.kind)


func goal_done() -> bool:
	var g := goal()
	return not g.is_empty() and _met(g)


## The building that the present goal cannot do without, "" if there is none.
func goal_building() -> String:
	var g := goal()
	match String(g.get("kind", "")):
		"have", "level":
			return g.of
		"made":
			return Defs.maker.get(g.get("of", ""), {}).get("id", "")
		"sold":
			return "market"
		"boost":
			return "wheel"
		"orders":
			return "post"
		"boats":
			return "harbor"
		"research":
			return "library"
		"feasts", "looks", "festyn":
			return "square"
		"stars":
			return "observatory"
		"toys":
			return "toy_shop"
	return ""


## What has to be bought next for the present goal, in the words of the board: {kind, what}
func goal_plan() -> Dictionary:
	var g := goal()
	if g.is_empty() or goal_done():
		return {}
	if g.kind == "region":
		return {kind = "region", what = g.of} if c.can_unlock(g.of) in ["", "cost"] else {}
	var type := goal_building()
	if type == "":
		return {}
	var best: Building = null
	var n := 0
	for b in s.buildings:
		if b.type == type:
			n += 1
			if best == null or b.level > best.level:
				best = b
	if g.kind == "level" and best:
		return {kind = "up", what = best.id} if c.can_upgrade(best) in ["", "cost"] else {}
	if n < (int(g.n) if g.kind == "have" else 1) and c.can_build(type) in ["", "cost"]:
		return {kind = "build", what = type}
	return {}


func claim_goal() -> Dictionary:
	if not goal_done():
		return {}
	var g := goal()
	if s.goal < Defs.goals.size():
		s.ahead[g.id] = true
		while s.goal < Defs.goals.size() and s.ahead.erase(Defs.goals[s.goal].id):
			s.goal += 1
	else:
		s.dreams = {n = int(s.dreams.get("n", 0)) + 1, last = g.kind}
	s.seeds += float(g.seeds)
	s.acorns += int(g.acorns)
	c.emit_event("goal", {goal = g})
	add_xp(float(g.xp))
	return g


# --- achievements --------------------------------------------------------------

func achievement_step(a: Dictionary) -> int:
	return int(s.achieved.get(a.id, 0))


func achievement_ready(a: Dictionary) -> bool:
	var k := achievement_step(a)
	return k < a.steps.size() and count_for({kind = a.stat}) >= float(a.steps[k])


func claim_achievement(a: Dictionary) -> int:
	if not achievement_ready(a):
		return 0
	var k := achievement_step(a)
	s.achieved[a.id] = k + 1
	s.acorns += k + 1
	c.emit_event("achievement", {id = a.id, step = k + 1})
	return k + 1


func ready_count() -> int:
	var k := 0
	for a: Dictionary in Defs.achievements:
		if achievement_ready(a):
			k += 1
	for d: Dictionary in s.daily.get("tasks", []):
		if not d.done and daily_progress(d) >= d.n:
			k += 1
	return k


# --- daily tasks: three offers a day, nothing lost when ignored ------------------

func refresh_daily(day: int) -> void:
	if s.level < 4 or int(s.daily.get("day", -1)) == day:
		return
	var r := RandomNumberGenerator.new()
	r.seed = day * 7919 + int(s.created) % 1000
	var pool := DAILY_KINDS.duplicate()
	if s.level < 7:
		pool.erase("orders")
	if s.level < 7:
		pool.erase("boost")
	var tasks := []
	for i in 3:
		var k: String = pool[r.randi() % pool.size()]
		pool.erase(k)
		var t := {kind = k, n = 1.0, done = false, base = 0.0}
		match k:
			"made":
				var best := ""
				var rate := 0.0
				for p in c.eco.pipes:
					if Defs.goods[p.out].cat == "product" or best == "":
						if p.full > rate * 0.6 or r.randf() < 0.3:
							best = Defs.goods[p.out].id
							rate = maxf(p.full, 1.0)
				if best == "":
					best = "grain"
				t.of = best
				t.n = Defs.nice(maxf(rate * 45.0, 20.0))
			"sold":
				t.n = Defs.nice(maxf(c.eco.market_rate * 50.0, 60.0))
			"upgrades":
				t.n = 2.0
			"orders", "finds", "decor":
				t.n = 2.0
		t.base = _raw(t)
		tasks.append(t)
	s.daily = {day = day, tasks = tasks, bonus = false}
	c.emit_event("daily", {})


func _raw(t: Dictionary) -> float:
	return s.stat("decor_built") if t.kind == "decor" else count_for(t)


func daily_progress(t: Dictionary) -> float:
	return clampf(_raw(t) - float(t.base), 0.0, float(t.n))


func daily_reward() -> float:
	return Defs.nice(maxf(c.eco.income * 10.0, 80.0))


func claim_daily(i: int) -> Dictionary:
	var t: Dictionary = s.daily.tasks[i]
	if t.done or daily_progress(t) < float(t.n):
		return {}
	t.done = true
	var gain := daily_reward()
	s.seeds += gain
	var all := true
	for o: Dictionary in s.daily.tasks:
		all = all and o.done
	if all and not s.daily.bonus:
		s.daily.bonus = true
		s.acorns += 2
	add_xp(12.0 + s.level * 2.0)
	c.emit_event("daily_done", {seeds = gain, all = all})
	return {seeds = gain, acorns = 2 if all else 0}


# --- research --------------------------------------------------------------------

func research_level(id: String) -> int:
	return int(s.research.get(id, 0))


## The last page of every branch has no end, each step is a little dearer than the one before.
func research_cost(r: Dictionary) -> Dictionary:
	var k := research_level(r.id)
	if r.has("grow"):
		return {ideas = Defs.nice(float(r.ideas) * pow(r.grow[0], k)), seeds = Defs.nice(float(r.seeds) * pow(r.grow[1], k))}
	return {ideas = Defs.nice(float(r.ideas) * pow(3.0, k)), seeds = Defs.nice(float(r.ideas) * 90.0 * pow(4.0, k))}


func research_open(r: Dictionary) -> bool:
	if research_level(r.id) >= int(r.max):
		return false
	var prev := ""
	for o: Dictionary in Defs.research:
		if o.branch == r.branch:
			if o.id == r.id:
				break
			prev = o.id
	return prev == "" or research_level(prev) > 0


func do_research(id: String) -> bool:
	var r: Dictionary = Defs.research_of[id]
	var k := research_cost(r)
	if not research_open(r) or s.ideas < k.ideas or s.seeds < k.seeds:
		return false
	s.ideas -= k.ideas
	s.seeds -= k.seeds
	s.research[id] = research_level(id) + 1
	add_xp(14.0 + float(r.ideas) * 0.35)
	c.touch()
	c.emit_event("research", {id = id})
	return true


# --- collections ------------------------------------------------------------------

func give_treasure(id := "") -> String:
	if id == "":
		var missing := Defs.treasure_ids.filter(func(t: String) -> bool: return not s.treasures.has(t))
		if missing.size() > 0 and c.rng.randf() < 0.72:
			id = missing[c.rng.randi() % missing.size()]
		else:
			id = Defs.treasure_ids[c.rng.randi() % Defs.treasure_ids.size()]
	var fresh := not s.treasures.has(id)
	s.treasures[id] = int(s.treasures.get(id, 0)) + 1
	c.emit_event("treasure", {id = id, fresh = fresh})
	if fresh:
		for st: Dictionary in Defs.sets:
			if st.items.has(id) and not s.sets_done.has(st.id) and st.items.all(func(t: String) -> bool: return s.treasures.has(t)):
				s.sets_done[st.id] = true
				s.acorns += 3
				c.touch()
				c.emit_event("set", {id = st.id})
				c.stories.note("set", [st.id])
	return id


func spare_treasures() -> int:
	var k := 0
	for id: String in s.treasures:
		k += int(s.treasures[id]) - 1
	return k


## Three duplicates buy one missing piece.
func swap_spares() -> String:
	if spare_treasures() < 3 or s.treasures.size() >= Defs.treasure_ids.size():
		return ""
	var left := 3
	for id: String in s.treasures:
		while left > 0 and int(s.treasures[id]) > 1:
			s.treasures[id] -= 1
			left -= 1
	var missing := Defs.treasure_ids.filter(func(t: String) -> bool: return not s.treasures.has(t))
	return give_treasure(missing[c.rng.randi() % missing.size()])


# --- festival: a cosy, never destructive prestige ------------------------------------

func festyn_open() -> bool:
	return s.level >= 20 and c.feasts.square() != null


func festyn_cost() -> Dictionary:
	var k := pow(1.7, s.festyns)
	var cost := {seeds = Defs.nice(600000.0 * k)}
	for g: Array in [["buns", 220], ["jam", 160], ["scarves", 160], ["lanterns", 110], ["cakes", 60]]:
		cost[g[0]] = minf(Defs.nice(g[1] * pow(1.25, s.festyns)), floorf(c.eco.cap * 0.95))
	return cost


func hold_festyn(ribbon: String) -> bool:
	if not festyn_open() or not c.pay(festyn_cost()):
		return false
	s.festyns += 1
	s.ribbons[ribbon] = int(s.ribbons.get(ribbon, 0)) + 1
	s.acorns += 5
	c.touch()
	add_xp(300.0)
	c.emit_event("festyn", {ribbon = ribbon})
	c.stories.note("festyn", [s.festyns])
	return true
