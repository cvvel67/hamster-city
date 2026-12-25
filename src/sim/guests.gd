class_name Guests
extends RefCounted
## Travellers who hear the clock. One at a time they set up camp by the square, wait until somebody talks
## to them, ask for a decision and leave something behind. Nobody can be missed and nothing runs out:
## time only counts while the town is being watched, and a waiting guest simply goes on waiting.

const FROM := 3                       # bloom level of the first visit
const FIRST := 150.0
const PAUSE := [1200.0, 2100.0]       # watched seconds between two guests
const FRIENDS := [2400.0, 4200.0]     # the same once all stories have been told
const STAY := 150.0                   # how long a guest lingers after the talk
const ABSENCE := 3.0 * 3600.0         # after a longer break somebody is already waiting
const A_DAY := 2                      # new chapters a day, so that the story lasts for weeks
const WEAVE := 3.4                    # bloom levels between two chapters of the same guest

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s
	if s.guests.is_empty():
		s.guests = {now = {}, left = FIRST, met = {}, free = {}}
	if here() and not Defs.guest_of.has(who()):
		s.guests.now = {}


# --- who is here ----------------------------------------------------------------------

func here() -> bool:
	return not s.guests.now.is_empty()


## A guest who still wants to say something.
func waiting() -> bool:
	return here() and int(s.guests.now.said) < 0


func who() -> String:
	return s.guests.now.get("id", "")


## Chapter of the present talk, -1 when an old friend drops by.
func chapter() -> int:
	return int(s.guests.now.get("ch", -1))


func picks(id: String) -> Array:
	return s.guests.met.get(id, {}).get("picks", [])


func finished(id: String) -> bool:
	return picks(id).size() >= Defs.guest_of[id].chapters.size()


func pieces() -> Array:
	return Defs.guests.filter(func(g: Dictionary) -> bool: return finished(g.id)).map(func(g: Dictionary) -> int: return int(g.piece))


func _day() -> int:
	return int(floorf(c.now / 86400.0))


## May the story go on today?
func _fresh() -> bool:
	return int(s.guests.get("day", -1)) != _day() or int(s.guests.get("told", 0)) < A_DAY


## The next traveller. Stories are woven together, so that every few visits one of them ends; on days
## with enough news only old friends drop by.
func _next() -> Dictionary:
	var best := {}
	var top := INF
	for g: Dictionary in Defs.guests:
		var turn := int(g.level) + picks(g.id).size() * WEAVE
		if int(g.level) <= s.level and not finished(g.id) and turn < top:
			top = turn
			best = g
	if not best.is_empty() and _fresh():
		return best
	var old := Defs.guests.filter(func(g: Dictionary) -> bool: return finished(g.id) and g.id != s.guests.get("last", ""))
	return old[c.rng.randi() % old.size()] if old.size() > 0 else {}


# --- time -----------------------------------------------------------------------------

func tick(sec: float) -> void:
	if s.level < FROM:
		return
	if here():
		if int(s.guests.now.said) >= 0:
			s.guests.now.left -= sec
			if s.guests.now.left <= 0.0:
				_leave()
		return
	s.guests.left -= sec
	if s.guests.left <= 0.0:
		come()


## Settles an absence. Returns whoever stands at the square and waits.
func returned(sec: float) -> String:
	if s.level < FROM:
		return ""
	if here() and int(s.guests.now.said) >= 0 and sec > 600.0:
		_leave()
	if not here() and sec >= ABSENCE:
		come()
	return who() if waiting() else ""


func come(id := "") -> void:
	var g: Dictionary = Defs.guest_of[id] if id != "" else _next()
	if g.is_empty() or here():
		s.guests.left = PAUSE[0]
		return
	var ch := -1 if finished(g.id) else picks(g.id).size()
	var n := {id = g.id, ch = ch, line = int(s.guests.met.get(g.id, {}).get("visits", 0)) % 2, said = -1, left = STAY, prices = []}
	s.guests.now = n
	for o: Dictionary in options():
		n.prices.append(_price(o))
	c.dirty_rates = true
	c.emit_event("guest", {id = g.id, ch = ch})


func _leave() -> void:
	var id := who()
	var told := Defs.guests.all(func(g: Dictionary) -> bool: return finished(g.id) or int(g.level) > s.level)
	var span: Array = FRIENDS if told or not _fresh() else PAUSE
	s.guests.now = {}
	s.guests.last = id
	s.guests.left = c.rng.randf_range(span[0], span[1])
	c.emit_event("guest_gone", {id = id})


# --- the talk -------------------------------------------------------------------------

func options() -> Array:
	if not here():
		return []
	var g: Dictionary = Defs.guest_of[who()]
	return g.favours if chapter() < 0 else g.chapters[chapter()]


func price(i: int) -> Dictionary:
	return s.guests.now.prices[i]


## Goods for a guest are chosen among what the town makes at the moment of the visit.
func _price(o: Dictionary) -> Dictionary:
	var w: Dictionary = o.get("cost", {})
	if w.has("minutes"):
		return {seeds = Defs.nice(maxf(c.eco.income * float(w.minutes), 200.0))}
	if w.has("of"):
		return {_made(w.of)[0]: maxf(roundf(c.eco.cap * float(w.share) / 5.0) * 5.0, 5.0)}
	return {}


func _made(list: Array) -> Array:
	var can := c.trade.producible()
	var out := list.filter(func(g: String) -> bool: return can.has(Defs.gi(g)))
	return out if out.size() > 0 else [list[-1]]


## Goods that a waiting guest could be given, so the market leaves them on the shelf.
func wanted() -> Dictionary:
	var out := {}
	if waiting():
		for p: Dictionary in s.guests.now.prices:
			for k: String in p:
				if Defs.good_index.has(k):
					out[k] = maxf(out.get(k, 0.0), float(p[k]))
	return out


## "", "said", "bed", "wound", "full" or "cost"
func why_not(i: int) -> String:
	if not waiting() or i < 0 or i >= options().size():
		return "said"
	var o: Dictionary = options()[i]
	if o.has("kin") and c.pop.free_beds() <= 0:
		return "bed"
	if o.has("charge") and s.boost_charge > 2.5:
		return "wound"
	if o.has("goods") and worth(o).goods.values().all(func(n: float) -> bool: return n < 1.0):
		return "full"
	return "" if c.has(price(i)) else "cost"


func choose(i: int) -> Dictionary:
	if why_not(i) != "" or not c.pay(price(i)):
		return {}
	var id := who()
	var ch := chapter()
	var g: Dictionary = Defs.guest_of[id]
	var o: Dictionary = options()[i]
	s.guests.now.said = i
	s.guests.now.left = STAY
	var met: Dictionary = s.guests.met.get(id, {picks = [], visits = 0})
	s.guests.met[id] = met
	met.visits = int(met.visits) + 1
	s.bump("guests")
	var got := _give(o)
	got.merge({id = id, ch = ch, pick = i})
	if ch >= 0:
		if int(s.guests.get("day", -1)) != _day():
			s.guests.day = _day()
			s.guests.told = 0
		s.guests.told += 1
		met.picks.append(i)
		c.stories.note("guest", [id, ch])
		if finished(id):
			s.guests.free[g.decor] = int(s.guests.free.get(g.decor, 0)) + 1
			s.acorns += 2
			got.acorns = int(got.get("acorns", 0)) + 2
			got.decor = g.decor
			got.piece = int(g.piece)
			if pieces().size() == Defs.guests.size():
				s.flags["postcard"] = true
				s.acorns += 8
				got.acorns += 8
				got.whole = true
				c.stories.note("postcard", [])
	elif int(met.visits) % 5 == 0:
		c.stories.note("friend", [id])
	c.touch()
	c.emit_event("guest_talk", got)
	c.progress.add_xp(15.0 + s.level * 4.0)
	return got


## What an option means in plain numbers, before and after it is chosen.
func worth(o: Dictionary) -> Dictionary:
	var v := {}
	if o.has("seeds"):
		v.seeds = Defs.nice(maxf(c.eco.income * float(o.seeds), 60.0))
	if o.has("ideas"):
		v.ideas = roundf((3.0 + s.level * 0.8) * float(o.ideas))
	for k: String in ["acorns", "treasures", "finds", "hearts", "charge", "kin"]:
		if o.has(k):
			v[k] = int(o[k])
	if v.has("hearts"):
		v.hearts = mini(v.hearts, s.residents.size())
	if o.has("goods"):
		v.goods = {}
		for g: String in _made(o.goods.of).slice(0, 2):
			v.goods[g] = floorf(clampf(c.eco.cap - s.stock[Defs.gi(g)], 0.0, c.eco.cap * float(o.goods.share)))
	return v


func _give(o: Dictionary) -> Dictionary:
	var v := worth(o)
	s.seeds += float(v.get("seeds", 0.0))
	s.ideas += float(v.get("ideas", 0.0))
	s.acorns += int(v.get("acorns", 0))
	for i in int(v.get("treasures", 0)):
		c.progress.give_treasure()
	if v.has("finds"):
		c.stories.scatter("gift", v.finds, Vector2i(-1, -1), 9)
	if v.has("hearts"):
		var pool := s.residents.duplicate()
		v.who = []
		for i in int(v.hearts):
			var r: Resident = pool.pop_at(c.rng.randi() % pool.size())
			r.hearts += 1
			v.who.append(r.id)
	if v.has("charge"):
		s.boost_charge = minf(s.boost_charge + v.charge, 3.0)
	for g: String in v.get("goods", {}):
		s.stock[Defs.gi(g)] += v.goods[g]
	if v.has("kin"):
		var r := c.pop.arrive()
		r.trait_id = "dreamer"
		v.kin = r.id
	return v


## Lasting effects of every decision so far.
func collect(into: Dictionary) -> void:
	for id: String in s.guests.met:
		if Defs.guest_of.has(id):
			var p := picks(id)
			for ch in mini(p.size(), Defs.guest_of[id].chapters.size()):
				var o: Dictionary = Defs.guest_of[id].chapters[ch][int(p[ch])]
				if o.has("perk"):
					into[o.perk] = into.get(o.perk, 0.0) + float(o.v)
