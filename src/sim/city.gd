class_name City
extends RefCounted
## The living simulation: owns the saved state and every rule module, knows nothing about nodes.
## Live play calls `tick`, coming back after a break calls `catch_up`; both share `advance`.

signal happened(kind: String, data: Dictionary)

const REFUND := 0.5
const RESERVE := [10.0, 4.0]          # so many units and minutes of work a workshop's input stays away from the stalls
const SAMPLES := 4.0                  # finished goods that stay in the store, for whoever asks next
const MATERIALS := ["twigs", "pebbles", "planks", "bricks", "thread", "glass"]
const REASSIGN := 90.0
const FIND_HUB := ["town_hall", "market", "tin_store"]
const BOOST_TIME := 600.0
const MOOD_CURVE := 65.0
const CHARGE_TIME := 7200.0

var s: CityState
var grid: CityGrid
var net: PathNet
var eco: Economy
var pop: Population
var progress: Progress
var trade: Trade
var stories: Stories
var weather: Weather
var guests: Guests
var bonds: Bonds
var coats: Coats
var wardrobe: Wardrobe
var feasts: Feasts
var shelf: Shelf
var works: Works
var toys: Toys
var statues: Statues
var districts: Districts
var rng := RandomNumberGenerator.new()
var by_id := {}
var bonus := {}
var mood := 0.4
var mood_parts := {}
var now := 0.0                       # unix time of the current step
var day := 0                         # real calendar day
var season := "spring"
var away := false
var journal: Array = []              # what happened while away
var dirty_rates := true
var _dirty := true
var _shift_left := 2700.0            # while away the foreman reshuffles jobs every 45 minutes
var _mood_wait := 0.0
var _assign_wait := REASSIGN
var _from_tower := {}                # cableway stop -> road cost to its nearest hub


func _init(state: CityState) -> void:
	s = state
	if s.rng_state != 0:
		rng.state = s.rng_state
	else:
		rng.randomize()
	grid = CityGrid.new(s)
	net = PathNet.new()
	grid.net = net
	eco = Economy.new(s)
	eco.set_prices(eco.price)
	pop = Population.new(self)
	progress = Progress.new(self)
	trade = Trade.new(self)
	stories = Stories.new(self)
	weather = Weather.new(self)
	guests = Guests.new(self)
	bonds = Bonds.new(self)
	coats = Coats.new(self)
	wardrobe = Wardrobe.new(self)
	feasts = Feasts.new(self)
	shelf = Shelf.new(self)
	works = Works.new(self)
	toys = Toys.new(self)
	statues = Statues.new(self)
	districts = Districts.new(self)
	set_now(s.last_seen if s.last_seen > 0.0 else Time.get_unix_time_from_system())
	works.bring_balloon()
	refresh()
	update_mood()                        # who eats what is only known after the first round of rates
	update_rates()


## A brand-new town: the alarm clock already stands in the clearing.
static func found(town_name: String, unix: float) -> City:
	var st := CityState.new()
	st.name = town_name
	st.created = unix
	st.last_seen = unix
	st.stock[Defs.gi("twigs")] = 30.0
	var c := City.new(st)
	c.now = unix
	c.set_now(unix)
	var hall := c._add_building("town_hall", Vector2i(46, 60), 0)
	hall.phase = Building.Phase.READY
	c.stories.note("founded", [town_name])
	c.touch()
	c.refresh()
	return c


func emit_event(kind: String, data: Dictionary = {}) -> void:
	if away:
		journal.append([kind, data])
	else:
		happened.emit(kind, data)


func touch() -> void:
	_dirty = true


func set_now(unix: float) -> void:
	now = unix
	var d := int(floorf(unix / 86400.0))
	var born := int(floorf(s.created / 86400.0))
	if d != day:
		day = d
		s.stats["days"] = float(maxi(d - born, 0) + 1)
		progress.refresh_daily(d)
		feasts.turn()
		dirty_rates = true
	season = Defs.SEASON_ORDER[posmod(d - born, 4)]


func first(type: String) -> Building:
	for b in s.buildings:
		if b.type == type and b.active():
			return b
	return null


func hall_level() -> int:
	for b in s.buildings:
		if b.type == "town_hall":
			return b.level
	return 1


func count(type: String) -> int:
	var k := 0
	for b in s.buildings:
		if b.type == type:
			k += 1
	return k


func crews() -> int:
	return 1 + (1 if s.goal >= 9 or s.level >= 4 else 0) + (1 if hall_level() >= 3 else 0) + int(bon("crew"))


# --- derived numbers -------------------------------------------------------------

## Rebuilds everything that depends on what stands where.
func refresh() -> void:
	_dirty = false
	by_id.clear()
	for b in s.buildings:
		by_id[b.id] = b
	districts.count()
	statues.refresh()
	_collect_bonus()
	eco.cap = 120.0
	for b in s.buildings:
		if b.def.has("store") and b.active():
			eco.cap += float(b.def.store) * Defs.level_mult(b.level) * (1.0 + b.spec_value("store"))
	eco.cap = roundf(eco.cap * (1.0 + bon("store")))
	grid.rebuild()
	net.sync(grid, s.wear_map)
	_logistics()
	_neighbours()
	pop.house_all()
	pop.auto_assign()
	update_mood()
	update_rates()
	districts.grow()


func bon(k: String) -> float:
	return bonus.get(k, 0.0)


func _collect_bonus() -> void:
	bonus = {}
	for id: String in s.research:
		var r: Dictionary = Defs.research_of.get(id, {})
		if not r.is_empty():
			for k: String in (["raw", "mid", "product"] if r.effect == "make" else [r.effect]):
				bonus[k] = bon(k) + float(r.value) * int(s.research[id])
	for st: Dictionary in Defs.sets:
		if s.sets_done.has(st.id):
			bonus[st.effect] = bon(st.effect) + float(st.value)
	for b in s.buildings:
		if b.spec != "" and b.active():
			bonus["price"] = bon("price") + b.spec_value("price")
			bonus["learn"] = bon("learn") + b.spec_value("school")
	guests.collect(bonus)
	coats.collect(bonus)
	works.collect(bonus)
	districts.collect(bonus)
	toys.collect(bonus)


## Road cost from every workshop to its nearest hub. With cableways the ride from tower to hub is
## worked out once per tower, so a big town needs a handful of searches per building, not dozens.
func _logistics() -> void:
	var towers: Array[int] = []
	for b in s.buildings:
		if b.type == "cable_tower" and b.active():
			var t := net.door_of(b.rect(), b.rot)
			if t >= 0:
				towers.append(t)
	net.set_towers(towers)
	var hubs := hub_doors()
	_from_tower.clear()
	for t in towers:
		_from_tower[t] = _to_hub(t, Vector2(t % grid.map.size, t / grid.map.size), hubs)
	for b in s.buildings:
		b.logistics = 1.0 if b.slots() == 0 or b.spec_value("near") > 0.0 else logistic_factor(route_cost(b.rect(), b.rot, hubs))


## [centre, door tile, head start] of every place goods are carried to.
func hub_doors(skip := 0) -> Array:
	var out := []
	for b in s.buildings:
		if b.type in FIND_HUB and b.active() and b.id != skip:
			var t := net.door_of(b.rect(), b.rot)
			if t >= 0:
				out.append([b.center(), t, b.spec_value("depot")])
	return out + works.hubs()


func _to_hub(door: int, c: Vector2, hubs: Array) -> float:
	var near := hubs.duplicate()
	near.sort_custom(func(x: Array, y: Array) -> bool: return c.distance_squared_to(x[0]) < c.distance_squared_to(y[0]))
	var best := INF
	for h: Array in near.slice(0, 2):
		# even a straight paved road could not beat what is already found
		if c.distance_to(h[0]) * PathNet.PAVED - 4.0 - h[2] < best:
			best = minf(best, maxf(net.cost(door, h[1]) - h[2], 0.0))
	return best


## Cheapest way from a front door to a hub, on foot or by cableway.
func route_cost(r: Rect2i, rot: int, hubs: Array) -> float:
	var door := net.door_of(r, rot)
	if door < 0:
		return INF
	var c := Vector2(r.position) + Vector2(r.size) * 0.5
	var best := _to_hub(door, c, hubs)
	if _from_tower.size() >= 2 and best > PathNet.HOP + 3.0:
		var near := _from_tower.keys()
		near.sort_custom(func(x: int, y: int) -> bool: return c.distance_squared_to(Vector2(x % grid.map.size, x / grid.map.size)) < c.distance_squared_to(Vector2(y % grid.map.size, y / grid.map.size)))
		for t: int in near.slice(0, 2):
			var out := INF
			for u: int in _from_tower:
				if u != t:
					out = minf(out, _from_tower[u])
			if out + PathNet.HOP < best:
				best = minf(best, net.cost(door, t) + PathNet.HOP + out)
	return best


## Towns from before the rule about passages may have walled something in.
func cut_off(b: Building) -> bool:
	var hall := first("town_hall")
	return b != hall and net.cost(net.door_of(b.rect(), b.rot), net.door_of(hall.rect(), hall.rot)) == INF


func logistic_factor(cost: float) -> float:
	if cost == INF:
		return 0.6
	var loss := clampf((cost - 7.0) * 0.018, 0.0, 0.40)
	return 1.0 - loss * (1.0 - bon("logistics"))


func _neighbours() -> void:
	for b in s.buildings:
		b.neighbours = neighbour_bonus(b.type, b.rect(), b.id)


func neighbour_bonus(type: String, r: Rect2i, skip := 0) -> float:
	var d: Dictionary = Defs.building[type]
	var v := 0.0
	for want: String in d.get("adj", {}):
		var n := 0
		for o in s.buildings:
			if o.type == want and o.id != skip and o.active() and CityGrid.gap(r, o.rect()) <= 4:
				n += 1
		v += float(d.adj[want]) * mini(n, 2)
	return minf(v, 0.4)


func update_mood() -> void:
	var p := {base = 30.0}
	var food := 0.0
	var each := eco.food_want / maxf(eco.foods.size(), 1.0)
	for g in eco.foods:
		if each > 0.0:
			food += 7.0 * clampf(eco.eaten[g] / each, 0.0, 1.0)
	p.food = food
	var home := 0.0
	for r in s.residents:
		if by_id.has(r.home):
			var b: Building = by_id[r.home]
			home += float(b.def.comfort) * (1.0 + 0.12 * (b.level - 1)) * (1.0 + b.spec_value("comfort") + districts.help(b))
	p.home = home / maxf(s.residents.size(), 1.0) * 1.1
	var fun := 0.0
	for b in s.buildings:
		if b.def.has("fun") and b.active():
			fun += fun_of(b)
	p.fun = minf(fun, 40.0)
	p.beauty = 16.0 * (1.0 - exp(-beauty() / 22.0))
	var hearts := 0.0
	var tr := 0.0
	for r in s.residents:
		hearts += minf(r.hearts, 3)
		var t: Dictionary = Defs.trait_of.get(r.trait_id, {})
		if t.get("effect", "") == "mood":
			tr += float(t.value)
	p.friends = 8.0 * bonds.warmth()
	p.wishes = minf(hearts * 0.7, 10.0)
	p.people = minf(tr + bonds.kids().size(), 8.0) + bon("mood") + 4.0 * int(s.ribbons.get("joy", 0))
	p.feast = feasts.mood()
	mood_parts = p
	var sum := 0.0
	for k: String in p:
		sum += p[k]
	# every point still helps, only a little less than the one before
	mood = clampf(1.0 - exp(-sum / MOOD_CURVE) + weather.value("mood"), 0.0, 1.0)


func fun_of(b: Building) -> float:
	return float(b.def.fun) * (0.7 + 0.3 * b.level) * (1.0 + b.spec_value("fun") + districts.help(b))


func beauty() -> float:
	var v := 0.0
	var seen := {}
	var gardens := 0
	for b in s.buildings:
		if b.spec_value("beauty") > 0.0 and b.active():
			v += b.spec_value("beauty") / (1.0 + gardens * 0.35)
			gardens += 1
	for d in s.decor:
		var k := int(seen.get(d.type, 0))
		v += (float(Defs.decor_of[d.type].beauty) if d.type != Statues.TYPE else statues.beauty(d)) / (1.0 + k * 0.35)
		seen[d.type] = k + 1
	return v * (1.0 + bon("beauty"))


## The gift of the season; it counts twice on the day of the feast.
func season_bonus(good: String) -> float:
	var liked: Array = {"spring": ["fluff", "berries"], "summer": ["grain", "honey"], "autumn": ["twigs", "cocoa"]}.get(season, [])
	return 0.15 * feasts.glow() if good in liked else 0.0


func boost_mult() -> float:
	if s.boost_left <= 0.0:
		return 1.0
	var w := first("wheel")
	return 1.0 + (float(w.def.boost[w.level - 1]) if w else 1.0)


## Full-speed output of one staffed building in units per minute.
func full_rate(b: Building) -> float:
	var staff := 0.0
	for id in b.workers:
		var r := pop.by_id(id)
		if r:
			staff += r.efficiency(b.def.get("talent", "")) + bonds.at_work(r, b)
	var v := staff * Defs.level_mult(b.level) * (1.0 + 0.5 * mood)
	if b.def.has("out"):
		var o: String = b.def.out.keys()[0]
		var cat: String = Defs.goods[Defs.good_index[o]].cat
		v *= float(b.def.rate) * b.logistics * (1.0 + b.neighbours) * (1.0 + bon(cat)) * (1.0 + season_bonus(o) + weather.rate(o)) * boost_mult()
		v *= 1.0 + b.spec_value("rate") + b.spec_value("near")
		v *= 1.0 + 0.05 * int(s.ribbons.get("prod" if cat == "raw" else "craft", 0))
		v *= 1.0 + districts.help(b)
		if b.type in Toys.FARM:
			v *= 1.0 + bon("water")
	elif b.def.has("sell"):
		v *= float(b.def.sell) * (1.0 + bon("throughput") + b.spec_value("throughput") + weather.value("throughput") + districts.help(b)) * boost_mult()
	elif b.def.has("idea"):
		v *= float(b.def.idea) * (1.0 + b.spec_value("idea") + weather.value("idea") + bon("idea") + districts.help(b))
	return v


func update_rates() -> void:
	dirty_rates = false
	eco.pipes.clear()
	eco.market_rate = 0.0
	eco.idea_rate = 0.0
	eco.rent = 0.0
	eco.food_want = s.residents.size() * 0.12
	for b in s.buildings:
		b.rate = full_rate(b) if b.active() and not b.paused and b.workers.size() > 0 else 0.0
	var fine := _fine_goods()
	var p := PackedFloat64Array()
	for g: Dictionary in Defs.goods:
		var v: float = float(g.value) * (1.0 + bon("price") + 0.05 * int(s.ribbons.get("trade", 0))) * (1.0 + fine.get(g.id, 0.0)) * (1.0 + weather.price(g.id))
		if season == "winter" and g.id in ["scarves", "lanterns"]:
			v *= 1.0 + 0.2 * feasts.glow()
		p.append(v)
	eco.set_prices(p)
	_market_floor()
	for b in s.buildings:
		if not b.active():
			continue
		if b.def.has("self") and not b.paused:
			eco.market_rate += float(b.def.self) * Defs.level_mult(b.level) * (1.0 + bon("throughput") + b.spec_value("throughput") + districts.help(b))
		if b.paused or b.workers.is_empty():
			b.use = 0.0
			continue
		if b.def.has("out"):
			var pipe := Economy.Pipe.new()
			pipe.b = b
			pipe.out = Defs.good_index[b.def.out.keys()[0]]
			pipe.full = b.rate
			for g: String in b.def.get("in", {}):
				pipe.ins.append(Defs.good_index[g])
				pipe.qty.append(b.needs(g))
			eco.pipes.append(pipe)
		elif b.def.has("sell"):
			eco.market_rate += b.rate
		elif b.def.has("idea"):
			eco.idea_rate += b.rate
	for r in s.residents:
		if by_id.has(r.home):
			var h: Building = by_id[r.home]
			eco.rent += float(h.def.rent) * (1.0 + 0.15 * (h.level - 1))
		var tr: Dictionary = Defs.trait_of.get(r.trait_id, {})
		if tr.get("effect", "") == "ideas" and eco.idea_rate > 0.0:
			eco.idea_rate *= 1.0 + float(tr.value) * 0.3
	eco.solve()
	_blocks()


## Extra price of goods made in quality workshops, by their share of the whole output.
func _fine_goods() -> Dictionary:
	var all := {}
	var fine := {}
	for b in s.buildings:
		if b.def.has("out") and b.rate > 0.0:
			var g: String = b.def.out.keys()[0]
			all[g] = all.get(g, 0.0) + b.rate
			fine[g] = fine.get(g, 0.0) + b.rate * b.spec_value("quality")
	for g: String in fine:
		fine[g] /= all[g]
	return fine


## The stalls leave enough for workshops and building sites, and sell the rest. A workshop's reserve lasts for
## some minutes of its work, however big the stores are: otherwise a new store would stop the sales for an hour.
func _market_floor() -> void:
	var use := {}
	for g in eco.n:
		var d: Dictionary = Defs.goods[g]
		eco.keep[g] = minf(float(d.keep), SAMPLES / eco.cap) if d.cat == "product" else (0.5 if d.id in MATERIALS else 0.06)
	for b in s.buildings:
		if b.active() and not b.paused:
			for k: String in b.def.get("in", {}):
				eco.keep[Defs.good_index[k]] = float(Defs.goods[Defs.good_index[k]].keep)
				use[k] = use.get(k, 0.0) + b.rate * b.needs(k)
	for k: String in use:
		if not (k in MATERIALS):
			var g: int = Defs.good_index[k]
			eco.keep[g] = minf(eco.keep[g], (use[k] * RESERVE[1] + RESERVE[0]) / eco.cap)
	shelf.sort_out()
	shelf.apply()


## Why a workshop is not running at full speed, for the bubbles above the roofs.
func _blocks() -> void:
	for b in s.buildings:
		b.block = ""
		if not b.active() or b.slots() == 0:
			continue
		if b.paused:
			b.block = "paused"
		elif b.workers.is_empty() and not b.def.has("self"):
			b.block = "workers"
	for p in eco.pipes:
		p.b.use = p.use
		if p.use < 0.35:
			p.b.block = "full" if s.stock[p.out] >= eco.cap * 0.99 else "input"
	for b in s.buildings:
		if b.def.has("sell") and b.block == "":
			b.use = eco.market_use


# --- time --------------------------------------------------------------------------

func tick(sec: float) -> void:
	var d := day
	set_now(now + sec)
	if day != d:
		emit_event("day", {})
	advance(sec, 1.0)
	weather.tick(sec)
	guests.tick(sec)
	coats.tick(sec)
	_mood_wait -= sec
	if _mood_wait <= 0.0:
		_mood_wait = 4.0
		update_mood()
		dirty_rates = true
		if shelf.asked.hash() != pop.asked_then:
			_assign_wait = minf(_assign_wait, 3.0)     # something else is wanted now
	_assign_wait -= sec
	if _assign_wait <= 0.0:
		_assign_wait = REASSIGN
		pop.auto_assign()
		dirty_rates = true
	if _dirty:
		refresh()
	elif dirty_rates:
		update_rates()
	else:
		_blocks()


func advance(sec: float, efficiency: float, sink: Dictionary = {}) -> void:
	var left := sec
	var guard := 0
	while left > 0.0005 and guard < 3000:
		guard += 1
		if _dirty:
			refresh()
		elif dirty_rates:
			update_rates()
		var step := minf(left, _next_event(efficiency))
		if sink.is_empty():
			sink = Economy.new_sink()
		var before := s.seeds
		var made: PackedFloat64Array = sink.made.duplicate()
		var sold: PackedFloat64Array = sink.sold.duplicate()
		eco.advance(step / 60.0 * efficiency, sink)
		s.bump("earned", s.seeds - before)
		for g in made.size():
			var dm: float = sink.made[g] - made[g]
			if dm > 0.0:
				s.bump("made", dm)
				s.bump("made_" + Defs.goods[g].id, dm)
			s.bump("sold", sink.sold[g] - sold[g])
		pop.work(step / 60.0 * efficiency)
		bonds.tick(step / 60.0)
		s.clock += step
		_timers(step)
		left -= step


func _next_event(pace := 1.0) -> float:
	var t := 1e9 if s.plans.is_empty() else shelf.next(pace)
	for b in s.buildings:
		if b.phase != Building.Phase.READY and not b.queued:
			t = minf(t, b.left)
	if pop.vacant() > 0:
		t = minf(t, s.arrival)
	if s.boost_left > 0.0:
		t = minf(t, s.boost_left)
	if away:
		t = minf(t, _shift_left)
		if toys.awake():
			t = minf(t, Toys.STEP)
	return maxf(t, 0.05)


func _timers(sec: float) -> void:
	if away:
		_shift_left -= sec
		if _shift_left <= 0.01:
			_shift_left = 2700.0
			update_mood()
			pop.auto_assign()
			dirty_rates = true
	var done: Array[Building] = []
	for b in s.buildings:
		if b.phase != Building.Phase.READY and not b.queued:
			b.left -= sec
			if b.left <= 0.001:
				done.append(b)
	for b in done:
		_complete(b)
	if pop.vacant() > 0:
		s.arrival -= sec
		if s.arrival <= 0.001:
			var k := s.residents.size()
			s.arrival = (4.0 if k < 3 else minf(18.0 + k * 3.0, 150.0)) / (1.0 + bon("arrival"))
			pop.arrive()
	if s.boost_left > 0.0:
		s.boost_left -= sec
		if s.boost_left <= 0.001:
			s.boost_left = 0.0
			dirty_rates = true
			emit_event("boost", {on = false})
	if first("wheel"):
		s.boost_charge = minf(s.boost_charge + sec / CHARGE_TIME, 3.0)
	trade.tick(sec)
	stories.tick(sec)
	feasts.tick(sec)
	works.tick(sec)
	toys.tick(sec)
	if s.plans.size() > 0:
		shelf.tick()


func _complete(b: Building) -> void:
	var fresh := b.phase == Building.Phase.BUILDING
	if not fresh:
		b.level += 1
	b.phase = Building.Phase.READY
	b.left = 0.0
	b.paid = {}
	b.ribbon = true
	s.bump("built" if fresh else "upgrades")
	s.bump("built_or_up")
	_send_crews()
	touch()
	refresh()
	emit_event("built" if fresh else "upgraded", {id = b.id, type = b.type, level = b.level})
	if _record("lv_" + b.type, _levels(b.type)):
		progress.add_xp(roundf(float(b.def.xp) * (1.0 if fresh else 0.8 * pow(b.level - 1, 1.25))))
	if fresh and count(b.type) == 1 and not s.flags.has("first_" + b.type):
		s.flags["first_" + b.type] = true
		stories.note("first", [b.type])
	elif not fresh and b.def.cat == "work":
		stories.note("stage", [b.type, b.level])
	elif not fresh and (b.type == "town_hall" or b.level == 10):
		stories.note("grown", [b.type, b.level])


## Bloom points are paid for growth, not for tearing down and building again.
func _record(key: String, v: float) -> bool:
	if v <= s.stat(key):
		return false
	s.stats[key] = v
	return true


func _levels(type: String) -> float:
	var k := 0
	for b in s.buildings:
		if b.type == type and b.active():
			k += b.level
	return k


func ribbon_gift(b: Building) -> float:
	return Defs.nice(maxf(Defs.cost(b.type, b.level).get("seeds", 0.0) * 0.06, 8.0))


func cut_ribbon(b: Building) -> float:
	if not b.ribbon:
		return 0.0
	b.ribbon = false
	var gift := ribbon_gift(b)
	s.seeds += gift
	emit_event("ribbon", {id = b.id, seeds = gift})
	return gift


# --- coming back ----------------------------------------------------------------------

func offline_efficiency() -> float:
	return minf(0.55 + 0.10 * (hall_level() - 1) + bon("offline"), 1.0)


## Catches up with real time. Returns the welcome-back report, empty for short breaks or broken clocks.
func catch_up(unix: float) -> Dictionary:
	var gap := unix - s.last_seen
	s.last_seen = unix
	if gap < 1.0:
		# The clock moved backwards. Nothing is taken away, but hours already paid out by a clock
		# running ahead are remembered (at most one full spring) and settled before new ones count.
		if gap < -60.0:
			s.debt = minf(s.debt - gap, Defs.MAX_AWAY)
		set_now(unix)
		return {}
	var paid := minf(s.debt, gap)
	s.debt -= paid
	var counted := minf(gap - paid, Defs.MAX_AWAY)
	if counted < 1.0:
		set_now(unix)
		return {}
	var d := day
	var eff := offline_efficiency()
	var sink := Economy.new_sink()
	var people := s.residents.size()
	var before := s.stock.duplicate()
	away = true
	journal.clear()
	toys.brought = 0.0
	# hours before and after midnight belong to different days, seasons and feasts
	var from := unix - counted
	set_now(from)
	var midnight := (floorf(from / 86400.0) + 1.0) * 86400.0
	if midnight < unix:
		advance(midnight - from, eff, sink)
		set_now(midnight)
	advance(unix - now, eff, sink)
	away = false
	sink.seeds += toys.brought
	if counted > 600.0:
		weather.reset()
	set_now(unix)
	update_mood()
	update_rates()
	var visitor := guests.returned(counted)
	if day != d:
		emit_event("day", {})
	var use := {}
	for id: int in sink.busy:
		if by_id.has(id):
			use[id] = clampf(sink.busy[id] / maxf(sink.minutes, 0.001), 0.0, 1.0)
	return {gap = gap, counted = counted, capped = gap - paid > Defs.MAX_AWAY, efficiency = eff, seeds = sink.seeds, ideas = sink.ideas, made = sink.made, sold = sink.sold, eaten = sink.eaten, before = before, use = use, market = sink.market / maxf(sink.minutes, 0.001), arrived = s.residents.size() - people, journal = journal.duplicate(), full = _full_goods(), guest = visitor}


func _full_goods() -> Array:
	var out := []
	for g in eco.n:
		if s.stock[g] >= eco.cap * 0.985:
			out.append(Defs.goods[g].id)
	return out


# --- commands ---------------------------------------------------------------------------

func has(cost: Dictionary) -> bool:
	for k: String in cost:
		if amount(k) + 0.001 < float(cost[k]):
			return false
	return true


func amount(k: String) -> float:
	match k:
		"seeds":
			return s.seeds
		"acorns":
			return s.acorns
		"ideas":
			return s.ideas
	return s.stock[Defs.gi(k)]


func pay(cost: Dictionary) -> bool:
	if not has(cost):
		return false
	for k: String in cost:
		var v := float(cost[k])
		match k:
			"seeds":
				s.seeds -= v
			"acorns":
				s.acorns -= int(v)
			"ideas":
				s.ideas -= v
			_:
				s.stock[Defs.gi(k)] -= v
	return true


func cost_of(type: String, level: int) -> Dictionary:
	var c := Defs.copy_cost(type, count(type)) if level <= 1 else Defs.cost(type, level)
	var cut := bon("cost")
	if cut > 0.0:
		c.seeds = Defs.nice(c.seeds * (1.0 - cut))
	return c


func time_of(type: String, level: int) -> float:
	return Defs.build_time(type, level) * (1.0 - bon("build"))


## "", "level", "limit", "region", "queue" or "cost"
func can_build(type: String) -> String:
	if s.level < Defs.unlock_level(type):
		return "level"
	if count(type) >= Defs.limit(type, s.level):
		return "limit"
	var reg: String = Defs.building[type].region
	if reg != "" and not s.regions.has(reg):
		return "region"
	if sites() >= crews() + 3:
		return "queue"
	return "" if has(cost_of(type, 1)) else "cost"


func sites() -> int:
	var k := 0
	for b in s.buildings:
		if b.phase != Building.Phase.READY:
			k += 1
	return k


func _add_building(type: String, pos: Vector2i, rot: int) -> Building:
	var b := Building.new()
	b.id = s.next_id
	s.next_id += 1
	b.type = type
	b.def = Defs.building[type]
	b.pos = pos
	b.rot = rot
	s.buildings.append(b)
	by_id[b.id] = b
	grid.mark(b.rect(), b.id)
	return b


func build(type: String, pos: Vector2i, rot: int) -> Building:
	var d: Dictionary = Defs.building[type]
	if can_build(type) != "":
		return null
	var only := Defs.spot(type)
	if not only.is_empty():
		pos = Vector2i(int(only[0]), int(only[1]))
		rot = int(only[2])
	elif grid.check_house(Rect2i(pos, Vector2i.ONE * int(d.size)), d.region) != "":
		return null
	var price := cost_of(type, 1)
	if not pay(price):
		return null
	var b := _add_building(type, pos, rot)
	b.paid = price
	b.phase = Building.Phase.BUILDING
	b.total = time_of(type, 1)
	b.left = b.total
	b.queued = true
	clear_under(b.rect())
	_send_crews()
	touch()
	emit_event("placed", {id = b.id})
	shelf.bought("build", type, b.rect())
	return b


func clear_under(r: Rect2i) -> void:
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i := z * grid.map.size + x
			s.cleared[i] = true
			s.paving.erase(i)


func _send_crews() -> void:
	var free := crews()
	for b in s.buildings:
		if b.phase != Building.Phase.READY and not b.queued:
			free -= 1
	for b in s.buildings:
		if free <= 0:
			break
		if b.phase != Building.Phase.READY and b.queued:
			b.queued = false
			free -= 1


func can_upgrade(b: Building) -> String:
	if b.phase != Building.Phase.READY:
		return "busy"
	if b.level >= Defs.max_level(b.type):
		return "max"
	if b.level >= Defs.level_cap(b.type, hall_level()):
		return "hall"
	var more := works.why_not(b.type, b.level + 1)
	if more != "":
		return more
	if sites() >= crews() + 3:
		return "queue"
	return "" if has(cost_of(b.type, b.level + 1)) else "cost"


func upgrade(b: Building) -> bool:
	if can_upgrade(b) != "":
		return false
	var price := cost_of(b.type, b.level + 1)
	if not pay(price):
		return false
	b.paid = price
	b.phase = Building.Phase.UPGRADING
	b.total = time_of(b.type, b.level + 1)
	b.left = b.total
	b.queued = true
	b.ribbon = false
	_send_crews()
	touch()
	emit_event("upgrading", {id = b.id})
	shelf.bought("up", b.id)
	return true


func rush_cost(b: Building) -> int:
	return 0 if b.left <= 45.0 else ceili(pow(b.left / 60.0, 0.62) * 0.55)


func rush(b: Building) -> bool:
	if b.phase == Building.Phase.READY or not pay({acorns = rush_cost(b)}):
		return false
	b.queued = false
	b.left = 0.0
	_complete(b)
	return true


func move(b: Building, pos: Vector2i, rot: int) -> bool:
	if not Defs.spot(b.type).is_empty() or grid.check_house(Rect2i(pos, Vector2i.ONE * b.size()), b.def.region, b.id) != "":
		return false
	grid.unmark(b.rect())
	b.pos = pos
	b.rot = rot
	grid.mark(b.rect(), b.id)
	clear_under(b.rect())
	touch()
	emit_event("moved", {id = b.id})
	return true


## Half of everything finished, all of what is still being built.
func refund_of(b: Building) -> Dictionary:
	var c := {}
	for l in range(1, b.level + 1 if b.phase != Building.Phase.BUILDING else 1):
		var part := Defs.cost(b.type, l)
		for k: String in part:
			c[k] = c.get(k, 0.0) + float(part[k]) * REFUND
	for k: String in b.paid:
		c[k] = c.get(k, 0.0) + float(b.paid[k])
	for k: String in c:
		c[k] = floorf(c[k])
	return c


func remove(b: Building) -> bool:
	if b.def.get("fixed", false):
		return false
	var back := refund_of(b)
	for k: String in back:
		var v := float(back[k])
		match k:
			"seeds":
				s.seeds += v
			"acorns":
				s.acorns += int(v)
			"ideas":
				s.ideas += v
			_:
				s.stock[Defs.gi(k)] = maxf(s.stock[Defs.gi(k)], minf(s.stock[Defs.gi(k)] + v, eco.cap))
	s.buildings.erase(b)
	by_id.erase(b.id)
	grid.unmark(b.rect())
	for r in s.residents:
		if r.home == b.id:
			r.home = 0
		if r.job == b.id:
			r.job = 0
			r.pinned = false
	_send_crews()
	touch()
	emit_event("removed", {id = b.id})
	return true


## Keepsakes can be placed once their guest has told the whole story, seasonal ones once they are won.
func decor_open(d: Dictionary) -> bool:
	if d.has("feast"):
		return feasts.won(d)
	return guests.finished(d.guest) if d.has("guest") else s.level >= int(d.level)


func decor_cost(type: String) -> Dictionary:
	if int(s.guests.free.get(type, 0)) > 0:
		return {seeds = 0.0}
	var c: Dictionary = Defs.decor_of[type].cost.duplicate()
	if c.has("seeds"):
		var k := s.decor.filter(func(d: Dictionary) -> bool: return d.type == type).size()
		c.seeds = Defs.nice(float(c.seeds) * pow(1.12, k))
	elif type == Statues.TYPE:
		c.acorns = float(c.acorns) + Statues.MORE * statues.all().size()
	return c


func place_decor(type: String, pos: Vector2i, rot: int) -> Dictionary:
	var d: Dictionary = Defs.decor_of[type]
	var r := Rect2i(pos, Vector2i.ONE * int(d.size))
	var price := decor_cost(type)
	if not decor_open(d) or grid.check(r) != "" or not pay(price):
		return {}
	var e := {id = s.next_id, type = type, pos = pos, rot = rot}
	if type == Statues.TYPE:
		e.paid = price.acorns
		statues.unveil(e)
	if int(s.guests.free.get(type, 0)) > 0:
		s.guests.free[type] -= 1
		e.free = true
	s.next_id += 1
	s.decor.append(e)
	s.bump("decor_built")
	grid.mark(r, -int(e.id))
	clear_under(r)
	touch()
	emit_event("decor", {id = e.id})
	if _record("dec_" + type, s.decor.filter(func(x: Dictionary) -> bool: return x.type == type).size()):
		progress.add_xp(3.0 + float(d.beauty) * 2.0)
	return e


func decor_by_id(id: int) -> Dictionary:
	for d in s.decor:
		if int(d.id) == id:
			return d
	return {}


func move_decor(id: int, pos: Vector2i, rot: int) -> bool:
	var d := decor_by_id(id)
	var n := int(Defs.decor_of[d.type].size)
	if grid.check(Rect2i(pos, Vector2i(n, n)), "", -id) != "":
		return false
	grid.unmark(CityGrid.decor_rect(d))
	d.pos = pos
	d.rot = rot
	grid.mark(CityGrid.decor_rect(d), -id)
	clear_under(CityGrid.decor_rect(d))
	touch()
	emit_event("decor_moved", {id = id})
	return true


func remove_decor(id: int) -> void:
	var d := decor_by_id(id)
	if d.is_empty():
		return
	grid.unmark(CityGrid.decor_rect(d))
	s.decor.erase(d)
	var c: Dictionary = Defs.decor_of[d.type].cost
	if d.get("free", false):
		s.guests.free[d.type] = int(s.guests.free.get(d.type, 0)) + 1
	elif c.has("seeds"):
		s.seeds += floorf(float(c.seeds) * REFUND)
	else:
		s.acorns += int(float(d.get("paid", c.acorns)) * REFUND)
	touch()
	emit_event("decor_removed", {id = id})


func pave(tile: int, style: int) -> bool:
	var t := Vector2i(tile % grid.map.size, tile / grid.map.size)
	if style == 0:
		s.paving.erase(tile)
	else:
		if grid.at(t) > 0 or not grid.map.has_flag(t, WorldMap.WALK) or not s.regions.has(grid.region_id(t)) or s.paving.get(tile, 0) == style:
			return false
		if not pay({seeds = 4.0 + s.level}):
			return false
		s.paving[tile] = style
		s.cleared[tile] = true
	touch()
	emit_event("paved", {tile = tile})
	return true


func can_unlock(id: String) -> String:
	var r: Dictionary = Defs.region_of[id]
	if s.regions.has(id):
		return "open"
	if s.level < int(r.level):
		return "level"
	var near := false
	for m in grid.map.regions:
		if m.id == id:
			for nb: String in m.neighbours:
				near = near or s.regions.has(nb)
	if not near:
		return "far"
	return "" if has(r.cost) else "cost"


func unlock_region(id: String) -> bool:
	if can_unlock(id) != "" or not pay(Defs.region_of[id].cost):
		return false
	s.regions[id] = true
	touch()
	refresh()
	stories.note("region", [id])
	emit_event("region", {id = id})
	shelf.bought("region", id)
	progress.add_xp(60.0 + float(Defs.region_of[id].level) * 12.0)
	return true


func start_boost() -> bool:
	if s.boost_charge < 1.0 or first("wheel") == null or s.boost_left > 0.0:
		return false
	s.boost_charge -= 1.0
	s.boost_left = BOOST_TIME + bon("boost")
	s.bump("boost")
	dirty_rates = true
	emit_event("boost", {on = true})
	return true


func wind_clock() -> bool:
	if s.flags.has("wound"):
		return false
	s.flags["wound"] = true
	s.bump("wind")
	emit_event("wound", {})
	return true


func invite_hero(id: String) -> bool:
	var h: Dictionary = Defs.hero_of[id]
	if s.heroes.has(id) or not pop.hero_ready(h) or not pay({acorns = int(h.acorns)}):
		return false
	s.heroes[id] = true
	pop.arrive(id)
	emit_event("hero", {id = id})
	return true


func set_mode(good: int, mode: int) -> void:
	s.modes[good] = mode
	dirty_rates = true


func can_spec(b: Building) -> bool:
	return b.active() and b.level >= Defs.spec_level(b.type) and Defs.specs_for(b.type).size() > 0


## The first choice is free, changing one's mind costs a tenth of what the building is worth.
func spec_cost(b: Building) -> Dictionary:
	if b.spec == "":
		return {}
	var v := 0.0
	for l in range(1, b.level + 1):
		v += float(Defs.cost(b.type, l).get("seeds", 0.0))
	return {seeds = Defs.nice(maxf(v * 0.1, 50.0))}


func choose_spec(b: Building, id: String) -> bool:
	if not can_spec(b) or b.spec == id or not Defs.specs_for(b.type).any(func(sp: Dictionary) -> bool: return sp.id == id):
		return false
	if not pay(spec_cost(b)):
		return false
	var fresh := b.spec == ""
	b.spec = id
	touch()
	if fresh:
		s.bump("specs")
		progress.add_xp(20.0 + s.level * 2.0)
	emit_event("spec", {id = b.id, spec = id})
	return true


## The specialisation that eases what holds a building back at the moment.
func spec_hint(b: Building) -> String:
	var ids := Defs.specs_for(b.type).map(func(sp: Dictionary) -> String: return sp.id)
	if b.def.cat == "raw":
		return "near" if b.logistics < 0.82 else "volume"
	if b.def.has("in"):
		if b.block == "input" or b.use < 0.7 and b.block != "full":
			return "thrift"
		return "quality" if eco.market_use > 0.9 and ids.has("quality") else "volume"
	if b.def.has("homes"):
		var open := 0
		for o in s.buildings:
			open += maxi(o.slots() - o.workers.size(), 0)
		return "crowd" if open > 0 else "attic"
	match b.type:
		"market":
			return "bulk" if eco.market_use > 0.9 else "deli"
		"tin_store":
			return "shelves" if s.buildings.any(func(o: Building) -> bool: return o.block == "full") else "depot"
		"library":
			return "reading"
	return "fame" if mood < 0.9 else "tips"


func paint_cost(b: Building) -> Dictionary:
	return {seeds = Defs.nice(20.0 + 12.0 * s.level * b.size() * (1.0 + s.level * 0.2))}


func paint(b: Building, id: String) -> bool:
	if b.paint == id or not Defs.paint_of.has(id) or s.level < int(Defs.paint_of[id].level) or not pay(paint_cost(b)):
		return false
	b.paint = id
	s.bump("painted")
	emit_event("painted", {id = b.id})
	return true


func set_prio(b: Building, v: int) -> void:
	b.prio = clampi(v, -1, 1)
	pop.auto_assign()
	dirty_rates = true
	emit_event("jobs", {})


func set_paused(b: Building, v: bool) -> void:
	b.paused = v
	pop.auto_assign()
	dirty_rates = true
	emit_event("jobs", {})
