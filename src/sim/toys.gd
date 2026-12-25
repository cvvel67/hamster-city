class_name Toys
extends RefCounted
## Tin helpers from the toy workshop. Each takes over one small chore, as often as its spring allows: a full
## spring lasts as long as the one in the clock. The player always comes first, so toys wait for a while
## before they set off. The same rules hold while nobody is watching.

const SPRING := 28800.0               # seconds in which an empty spring fills up again
const POLITE := 40.0                  # how long a chore lies about before a toy goes for it
const NEXT := 4.0                     # and how soon it goes on once it is at work
const WALK := 13.0                    # seconds on the way, long enough to be watched
const STEP := 1200.0                  # hours of absence are cut into pieces of this length for the toys
const MOST := 3
const FARM := ["field", "berry_patch", "apiary", "cocoa_grove"]
const WATER := [0.06, 0.12, 0.18]
const CLAP := 0.5                     # what the frog's audience adds to a ribbon gift, per level

var c: City
var s: CityState
var brought := 0.0                    # seeds earned by toys during an absence, for the report
var paw := ""                         # the toy that is just doing something, "" when it was the player


func _init(city: City) -> void:
	c = city
	s = city.s


# --- getting and winding them ----------------------------------------------------------------------------

func open() -> bool:
	return s.level >= int(Defs.toys[0].level)


func at(id: String) -> Dictionary:
	return s.toys.get(id, {})


func level(id: String) -> int:
	return int(at(id).get("level", 0))


func owned() -> int:
	return s.toys.size()


## All winding levels together, for goals and achievements.
func levels() -> int:
	var k := 0
	for id: String in s.toys:
		k += int(s.toys[id].level)
	return k


func on(id: String) -> bool:
	return at(id).get("on", false)


func price(id: String) -> Dictionary:
	var k := level(id)
	var out := {}
	for g: String in Defs.toy_of[id].cost:
		var base := float(Defs.toy_of[id].cost[g])
		match g:
			"ideas":
				out[g] = Defs.nice(base * pow(5.0, k))
			"seeds":
				out[g] = Defs.nice(base * pow(8.0, k))
			_:
				out[g] = minf(Defs.nice(base * pow(2.2, k)), floorf(c.eco.cap * 0.9))
	return out


## "" when it can be had right now, else what is in the way: level shop max cost
func why_not(id: String) -> String:
	if level(id) >= MOST:
		return "max"
	if s.level < int(Defs.toy_of[id].level):
		return "level"
	if level(id) == 0 and c.first("toy_shop") == null:
		return "shop"
	return "" if c.has(price(id)) else "cost"


## Price of the spring the town may already save up for, once most of the ideas and seeds are there.
func wanted() -> Dictionary:
	var best := ""
	for d: Dictionary in Defs.toys:
		if why_not(d.id) != "cost" or (best != "" and level(d.id) >= level(best)):
			continue
		var p := price(d.id)
		if s.ideas >= float(p.ideas) * 0.6 and s.seeds >= float(p.seeds) * 0.5:
			best = d.id
	return price(best) if best != "" else {}


func wind_up(id: String) -> bool:
	if why_not(id) != "" or not c.pay(price(id)):
		return false
	var k := level(id) + 1
	if k == 1:
		s.toys[id] = {level = 1, on = true, turns = 0.0, job = {}, seen = ["", 0.0], done = 0, day = int(s.stat("days"))}
		c.stories.note("toy", [id])
	s.toys[id].level = k
	s.toys[id].turns = float(most(id))
	c.touch()
	c.emit_event("toy", {id = id, level = k})
	c.progress.add_xp(60.0 * k)
	return true


## A toy that rests keeps its spring wound.
func let_run(id: String, run: bool) -> void:
	if level(id) == 0 or on(id) == run:
		return
	s.toys[id].on = run
	s.toys[id].job = {}
	s.toys[id].seen = ["", 0.0]
	c.touch()
	c.emit_event("toy_rest", {id = id, on = run})


func news() -> bool:
	return Defs.toys.any(func(d: Dictionary) -> bool: return why_not(d.id) == "")


func collect(bonus: Dictionary) -> void:
	for d: Dictionary in Defs.toys:
		if d.does == "water" and on(d.id):
			bonus["water"] = bonus.get("water", 0.0) + WATER[level(d.id) - 1]


# --- springs ----------------------------------------------------------------------------------------------

## Chores in a full spring; 0 for toys that never stop.
func most(id: String, k := -1) -> int:
	k = level(id) if k < 0 else k
	return int(Defs.toy_of[id].turns[clampi(k, 1, MOST) - 1])


func turns(id: String) -> float:
	return float(at(id).get("turns", 0.0))


## Seconds until the next chore can be done, 0 if the spring still has a turn.
func wait(id: String) -> float:
	return 0.0 if most(id) == 0 or turns(id) >= 1.0 else (1.0 - turns(id)) / most(id) * SPRING


func busy(id: String) -> bool:
	return not at(id).get("job", {}).is_empty()


## Somebody has to look around while the player is away.
func awake() -> bool:
	for id: String in s.toys:
		if s.toys[id].on and most(id) > 0:
			return true
	return false


# --- chores -----------------------------------------------------------------------------------------------

## The next thing this toy could do: [name of the chore, where it is], [] if there is nothing.
func chore(id: String) -> Array:
	match String(Defs.toy_of[id].does):
		"finds":
			if s.finds.size() > 0:
				var t: int = s.finds[0].tile
				return ["f%d" % s.finds[0].id, Vector2(t % c.grid.map.size + 0.5, t / c.grid.map.size + 0.5)]
		"ribbons":
			# the last one is always left for the player
			var tied := s.buildings.filter(func(b: Building) -> bool: return b.ribbon)
			if tied.size() > 1:
				return ["b%d" % tied[0].id, tied[0].center()]
		"orders":
			var p := c.trade.post_office()
			for i in s.orders.size() if p else 0:
				if c.trade.order_ready(i):
					return ["o%d" % s.orders[i].id, p.center()]
		"boat":
			var h := c.trade.harbor()
			if h == null or s.boat.get("left", 1.0) > 0.0:
				return []
			if c.trade.boat_full():
				return ["s%d" % s.boat.n, h.center()]
			for i in s.boat.crates.size():
				var k: Dictionary = s.boat.crates[i]
				if not k.done and s.stock[Defs.gi(k.of)] >= float(k.n):
					return ["k%d" % i, h.center()]
		"wheel":
			if s.boost_charge > 2.99 and s.boost_left <= 0.0 and c.first("wheel"):
				return ["w", c.first("wheel").center()]
	return []


## Does it and says what came of it; {} when somebody else was faster.
func _do(id: String, key: String) -> Dictionary:
	var n := key.substr(1).to_int()
	match key[0]:
		"f":
			return c.stories.pick_find(n)
		"b":
			var b: Building = c.by_id.get(n)
			if b and b.ribbon:
				var extra := Defs.nice(c.ribbon_gift(b) * CLAP * level(id))
				s.seeds += extra
				return {seeds = extra, more = c.cut_ribbon(b)}
		"o":
			for i in s.orders.size():
				if int(s.orders[i].get("id", -1)) == n:
					return c.trade.fill_order(i)
		"s":
			return c.trade.sail() if c.trade.boat_full() else {}
		"k":
			var v := c.trade.load_crate(n) if n < s.boat.get("crates", []).size() else 0.0
			return {seeds = v} if v > 0.0 else {}
		"w":
			return {boost = true} if c.start_boost() else {}
	return {}


func _finish(id: String, key: String) -> bool:
	paw = id
	var got := _do(id, key)
	paw = ""
	if got.is_empty():
		return false
	var t: Dictionary = s.toys[id]
	if key[0] != "k":                    # a whole voyage is one turn of the spring
		t.turns = float(t.turns) - 1.0
		t.done = int(t.done) + 1
	s.bump("toy_chores")
	if c.away:
		brought += float(got.get("seeds", 0.0)) + float(got.get("more", 0.0))
	c.emit_event("toy_done", {id = id, seeds = got.get("seeds", 0.0), key = key})
	return true


func tick(sec: float) -> void:
	for id: String in s.toys:
		var t: Dictionary = s.toys[id]
		var k := most(id)
		if k == 0:
			continue
		t.turns = minf(float(t.turns) + sec / SPRING * k, k)
		if not t.on:
			continue
		if c.away:
			t.job = {}
			for i in 30:
				var x := chore(id) if t.turns >= 1.0 else []
				if x.is_empty() or not _finish(id, x[0]):
					break
		else:
			_live(id, t, sec)


func _live(id: String, t: Dictionary, sec: float) -> void:
	if not t.job.is_empty():
		t.job.left = float(t.job.left) - sec
		if t.job.left <= 0.0:
			var key: String = t.job.key
			t.job = {}
			if not _finish(id, key):
				c.emit_event("toy_miss", {id = id})
			t.seen = ["", -1.0]
		return
	var x := chore(id) if t.turns >= 1.0 else []
	if x.is_empty():
		t.seen = ["", 0.0]
		return
	# [chore, seconds it has been waiting for the player]; after a finished one the next comes at once
	var e: Array = t.get("seen", ["", 0.0])
	if e[0] != x[0]:
		e = [x[0], POLITE - NEXT if e[1] < 0.0 else 0.0]
	e[1] += sec
	t.seen = e
	if e[1] >= POLITE:
		t.job = {key = x[0], left = WALK}
		c.emit_event("toy_go", {id = id, key = x[0], at = x[1]})
