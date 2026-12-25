class_name Trade
extends RefCounted
## Letters with orders, the harbour boat and the wandering beetle merchant.

const REFILL := 260.0               # seconds until a new letter replaces a finished one
const SWAP_WAIT := 420.0
const CARAVAN_STAY := 1500.0

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s


func post_office() -> Building:
	return c.first("post")


func harbor() -> Building:
	return c.first("harbor")


func order_slots() -> int:
	var b := post_office()
	return int(b.def.orders[b.level - 1]) if b else 0


## Goods the town can actually produce, with their full rate per minute.
func producible() -> Dictionary:
	var out := {}
	for p in c.eco.pipes:
		out[p.out] = out.get(p.out, 0.0) + p.full
	return out


func _make_order() -> Dictionary:
	var can := producible()
	var pool := []
	for g: int in can:
		var cat: String = Defs.goods[g].cat
		pool.append([g, 3.0 if cat == "product" else (1.4 if cat == "mid" else 0.8)])
	if pool.is_empty():
		return {}
	var kinds := 1 + (1 if s.level > 7 and c.rng.randf() < 0.65 else 0) + (1 if s.level > 13 and c.rng.randf() < 0.4 else 0)
	var wants := []
	var value := 0.0
	for i in mini(kinds, pool.size()):
		var sum := 0.0
		for e: Array in pool:
			sum += e[1]
		var x := c.rng.randf() * sum
		for e: Array in pool:
			x -= e[1]
			if x <= 0.0:
				var g: int = e[0]
				var n := clampf(can[g] * c.rng.randf_range(7.0, 16.0) / kinds, 3.0, c.eco.cap * 0.6)
				n = roundf(n) if n < 20 else roundf(n / 5.0) * 5.0
				wants.append([Defs.goods[g].id, n, 0.0])
				value += n * c.eco.price[g]
				pool.erase(e)
				break
	var mult := 1.7 * (1.0 + c.bon("orders") + 0.1 * (post_office().level - 1))
	return {id = s.next_id, fur = c.rng.randi() % 14, cloth = c.rng.randi() % 12, who = c.rng.randi() % 12, wants = wants, seeds = Defs.nice(maxf(value * mult, 30.0)), xp = roundf(8.0 + s.level * 2.2), treasure = c.rng.randf() < 0.08, wait = 0.0}


func tick(sec: float) -> void:
	var n := order_slots()
	while s.orders.size() < n:
		s.orders.append({wait = 1.0 if s.orders.size() < 2 else c.rng.randf_range(20.0, REFILL)})
	for i in mini(s.orders.size(), n):      # without a post office nobody writes
		var o: Dictionary = s.orders[i]
		if o.get("wait", 0.0) > 0.0:
			o.wait -= sec
			if o.wait <= 0.0:
				var fresh := _make_order()
				if fresh.is_empty():
					o.wait = 60.0
				else:
					s.next_id += 1
					s.orders[i] = fresh
					c.dirty_rates = true
					c.emit_event("order", {i = i})
	_boat(sec)
	_caravan(sec)


func order_ready(i: int) -> bool:
	var o: Dictionary = s.orders[i]
	if o.get("wait", 0.0) > 0.0:
		return false
	for w: Array in o.wants:
		if s.stock[Defs.gi(w[0])] < float(w[1]):
			return false
	return true


func ready_orders() -> int:
	var k := 0
	for i in s.orders.size():
		if order_ready(i):
			k += 1
	return k


func fill_order(i: int) -> Dictionary:
	if not order_ready(i):
		return {}
	var o: Dictionary = s.orders[i]
	for w: Array in o.wants:
		s.stock[Defs.gi(w[0])] -= float(w[1])
	s.seeds += float(o.seeds)
	s.bump("orders")
	s.bump("earned", o.seeds)
	var got := {seeds = o.seeds, xp = o.xp, treasure = ""}
	if o.treasure:
		got.treasure = c.progress.give_treasure()
	s.orders[i] = {wait = REFILL * c.rng.randf_range(0.7, 1.3)}
	c.dirty_rates = true
	c.emit_event("order_done", got)
	c.progress.add_xp(float(o.xp))
	return got


func skip_order(i: int) -> void:
	s.orders[i] = {wait = SWAP_WAIT}
	c.dirty_rates = true
	c.emit_event("order", {i = i})


# --- boat ---------------------------------------------------------------------

func _boat(sec: float) -> void:
	var h := harbor()
	if h == null or not h.active():
		return
	if s.boat.is_empty():
		s.boat = {left = 20.0, crates = [], n = 0}
	if s.boat.left > 0.0:
		s.boat.left -= sec
		if s.boat.left <= 0.0:
			_dock(h)


func _dock(h: Building) -> void:
	var can := producible()
	var pool := can.keys().filter(func(g: int) -> bool: return Defs.goods[g].cat != "raw")
	if pool.is_empty():
		pool = can.keys()
	var crates := []
	for i in 3 + h.level / 2:
		if pool.is_empty():
			break
		var g: int = pool[c.rng.randi() % pool.size()]
		pool.erase(g)
		var n := clampf(can[g] * c.rng.randf_range(18.0, 34.0), 6.0, c.eco.cap * 0.8)
		n = roundf(n / 5.0) * 5.0 if n > 20 else roundf(n)
		crates.append({of = Defs.goods[g].id, n = n, done = false, seeds = Defs.nice(n * c.eco.price[g] * 2.0 * (1.0 + 0.1 * (h.level - 1)))})
	s.boat = {left = 0.0, crates = crates, n = int(s.boat.get("n", 0)) + 1}
	c.dirty_rates = true
	c.emit_event("boat", {})


func load_crate(i: int) -> float:
	var k: Dictionary = s.boat.crates[i]
	var g := Defs.gi(k.of)
	if k.done or s.stock[g] < float(k.n):
		return 0.0
	s.stock[g] -= float(k.n)
	k.done = true
	s.seeds += float(k.seeds)
	s.bump("earned", k.seeds)
	c.progress.add_xp(10.0 + s.level)
	c.emit_event("crate", {i = i, seeds = k.seeds})
	return k.seeds


func boat_full() -> bool:
	return s.boat.get("crates", []).size() > 0 and s.boat.left <= 0.0 and s.boat.crates.all(func(k: Dictionary) -> bool: return k.done)


## The boat may leave half empty; only a full one brings acorns and a treasure back.
func sail() -> Dictionary:
	if s.boat.left > 0.0 or s.boat.crates.is_empty():
		return {}
	var full := boat_full()
	var got := {full = full, acorns = 0, treasure = ""}
	if full:
		s.bump("boats")
		got.acorns = 1
		s.acorns += 1
		if c.rng.randf() < 0.5:
			got.treasure = c.progress.give_treasure()
		c.progress.add_xp(30.0 + s.level * 4.0)
	s.boat = {left = 3.0 * 3600.0 if full else 3600.0, crates = [], n = s.boat.n}
	c.emit_event("sail", got)
	return got


# --- caravan --------------------------------------------------------------------

func _caravan(sec: float) -> void:
	if s.level < 7:
		return
	if s.caravan.is_empty():
		s.caravan = {left = 900.0, here = false}
	s.caravan.left -= sec
	if s.caravan.left > 0.0:
		return
	if s.caravan.here:
		s.caravan = {left = c.rng.randf_range(5400.0, 9000.0) / (1.0 + c.bon("caravan")), here = false}
		c.emit_event("caravan", {here = false})
	else:
		var can := producible()
		var pool := can.keys().filter(func(g: int) -> bool: return Defs.goods[g].cat == "product")
		if pool.is_empty():
			s.caravan.left = 600.0
			return
		var g: int = pool[c.rng.randi() % pool.size()]
		s.caravan = {left = CARAVAN_STAY, here = true, of = Defs.goods[g].id, price = c.eco.price[g] * 2.4, room = roundf(clampf(can[g] * 30.0, 10.0, c.eco.cap * 1.2))}
		c.emit_event("caravan", {here = true})


func sell_to_caravan() -> float:
	if not s.caravan.get("here", false):
		return 0.0
	var g := Defs.gi(s.caravan.of)
	var n := floorf(minf(s.stock[g], s.caravan.room))
	if n < 1.0:
		return 0.0
	var gain := n * float(s.caravan.price)
	s.stock[g] -= n
	s.caravan.room -= n
	s.seeds += gain
	s.bump("earned", gain)
	if s.caravan.room < 1.0:
		s.caravan.left = minf(s.caravan.left, 20.0)
	c.emit_event("caravan_sale", {seeds = gain})
	return gain
