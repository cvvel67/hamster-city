class_name Bonds
extends RefCounted
## Who likes whom. Hamsters that work, live or play together grow close; inseparable friends may
## take in a little one, which grows up after a day and chooses a way of its own.

const MOST := 3                      # friends one hamster keeps up with
const SOON := 10.0                   # minutes together behind the first friendship of a town...
const LATE := 600.0                  # ...and behind each one once everybody knows somebody
const HOME := 0.35                   # an hour under one roof against an hour at one workplace
const PLAY := 6.0                    # a street scene together
const TOGETHER := 0.08               # friends at one workplace work faster
const INSEPARABLE := 0.12
const CAP := 0.20
const GROW := 72000.0                # a little one stays little for twenty hours
const REST := 259200.0               # one pair takes in a little one every three days at most
const KEEP := 500                    # acquaintances remembered

var c: City
var s: CityState
var _of := {}                        # resident id -> ids of friends
var _known := -1
var _wait := 0.0
var _queue: Array = []               # meetings of the last round, worked off a few at a time


func _init(city: City) -> void:
	c = city
	s = city.s


static func key(a: int, b: int) -> int:
	return mini(a, b) * 1048576 + maxi(a, b)


static func ends(k: int) -> Array[int]:
	return [k / 1048576, k % 1048576]


# --- friendship ----------------------------------------------------------------------------

func friends(id: int) -> Array:
	if _known != s.friends.size():
		_known = s.friends.size()
		_of.clear()
		for k: int in s.friends:
			var e := ends(k)
			_of.get_or_add(e[0], []).append(e[1])
			_of.get_or_add(e[1], []).append(e[0])
	return _of.get(id, [])


func are(a: int, b: int) -> bool:
	return s.friends.has(key(a, b))


func best(a: int, b: int) -> bool:
	return s.friends.get(key(a, b), {}).get("best", false)


## The inseparable friend, 0 for none.
func soulmate(id: int) -> int:
	for f: int in friends(id):
		if best(id, f):
			return f
	return 0


## Some get on at once, others need time. Stable for a pair, so a player can learn who fits.
func fit(a: Resident, b: Resident) -> float:
	var v := 0.55 + 0.9 * fposmod(sin(mini(a.id, b.id) * 12.9898 + maxi(a.id, b.id) * 78.233) * 43758.5453, 1.0)
	if a.favourite == b.favourite:
		v += 0.25
	for r in [a, b]:
		if r.trait_id in ["chatty", "caring", "charmer"]:
			v += 0.15
	return v


## Minutes together that the next friendship of the town asks for.
func need() -> float:
	var n := s.friends.size()
	return minf(SOON + 5.0 * n * n, LATE)


func best_need() -> float:
	return minf(180.0 + 300.0 * s.stat("best"), 6000.0)


## How far two strangers have come, 0..1.
func close(a: int, b: int) -> float:
	return clampf(float(s.bonds.get(key(a, b), 0.0)) / need(), 0.0, 1.0)


## The stranger this hamster likes the most so far.
func nearly(id: int) -> int:
	var top := 0.12
	var who := 0
	for k: int in s.bonds:
		var e := ends(k)
		if e[0] == id or e[1] == id:
			var v := close(e[0], e[1])
			if v > top:
				top = v
				who = e[0] if e[1] == id else e[1]
	return who


func tick(minutes: float) -> void:
	_wait += minutes
	if _wait >= (90.0 if c.away else 1.0):
		_round(_wait)
		_wait = 0.0
	for i in mini(_queue.size(), 100000 if c.away else 8):
		var e: Array = _queue.pop_back()
		meet(e[0], e[1], e[2], e[3])


## Everybody who works together or sleeps next to one another has spent some time together.
func _round(m: float) -> void:
	for b in s.buildings:
		if not b.paused:
			for i in b.workers.size():
				for j in range(i + 1, b.workers.size()):
					_queue.append([b.workers[i], b.workers[j], m, b.type])
	var homes := {}
	for r in s.residents:
		if r.kid == 0.0 and c.by_id.has(r.home):
			homes.get_or_add(r.home, []).append(r.id)
	for h: int in homes:
		var l: Array = homes[h]
		for i in l.size():
			for j in range(i + 1, mini(i + 4, l.size())):
				_queue.append([l[i], l[j], m * HOME, c.by_id[h].type])
	if s.bonds.size() > KEEP + 100:
		var all := s.bonds.keys()
		all.sort_custom(func(x: int, y: int) -> bool: return s.bonds[x] > s.bonds[y])
		for k: int in all.slice(KEEP):
			s.bonds.erase(k)


func meet(a: int, b: int, m: float, how: String) -> void:
	var k := key(a, b)
	m *= 1.0 + c.bon("friends")
	if s.friends.has(k):
		var f: Dictionary = s.friends[k]
		f.p += m
		if not f.best and f.p >= best_need() and soulmate(a) == 0 and soulmate(b) == 0:
			f.best = true
			s.bump("best")
			_tell("best", a, b, how)
		return
	if friends(a).size() >= MOST or friends(b).size() >= MOST:
		return
	var x := c.pop.by_id(a)
	var y := c.pop.by_id(b)
	if x == null or y == null or x.kid > 0.0 or y.kid > 0.0:
		return
	var p := float(s.bonds.get(k, 0.0)) + m * fit(x, y)
	if p < need():
		s.bonds[k] = p
		return
	s.bonds.erase(k)
	s.friends[k] = {day = int(s.stat("days")), how = how, p = 0.0, best = false}
	s.bump("friendships")
	c.progress.add_xp(6.0 + s.level * 1.5)
	_tell("friends", a, b, how)


func _tell(kind: String, a: int, b: int, how: String) -> void:
	c.dirty_rates = true
	# a big town makes friends every hour, the chronicle keeps the first ones and the closest
	if kind == "best" or s.friends.size() <= 5:
		c.stories.note(kind, [c.pop.by_id(a).name, c.pop.by_id(b).name])
	c.emit_event(kind, {a = a, b = b, how = how})


## Bonus for working next to friends.
func at_work(r: Resident, b: Building) -> float:
	var v := 0.0
	for id: int in friends(r.id):
		if b.workers.has(id):
			v += INSEPARABLE if best(r.id, id) else TOGETHER
	return minf(v, CAP)


## Share of the town that has at least one friend.
func warmth() -> float:
	var n := 0
	var all := 0
	for r in s.residents:
		if r.kid == 0.0:
			all += 1
			if not friends(r.id).is_empty():
				n += 1
	return float(n) / maxi(all, 1)


## Puts two friends to work side by side: where one of them works, else wherever there is room for two.
func pair_up(a: Resident, b: Resident) -> bool:
	var spot: Building = null
	var top := -1.0
	for x in s.buildings:
		if not x.active() or x.paused or x.slots() < 2:
			continue
		var t: String = x.def.get("talent", "")
		var v := a.efficiency(t) + b.efficiency(t) + (0.8 if x.id == a.job else 0.0) + (0.8 if x.id == b.job else 0.0)
		if v > top:
			top = v
			spot = x
	if spot == null:
		return false
	for r: Resident in [a, b]:
		if r.job != spot.id:
			c.pop.assign(r, spot)
		r.pinned = true
	return a.job == spot.id and b.job == spot.id


# --- little ones ------------------------------------------------------------------------------

func kids() -> Array[Resident]:
	return s.residents.filter(func(r: Resident) -> bool: return r.kid > 0.0)


func due(r: Resident) -> bool:
	return r.kid > 0.0 and c.now - r.kid >= GROW


## Beds that little ones about to grow up are waiting for.
func waiting() -> int:
	var n := 0
	for r in s.residents:
		if due(r):
			n += 1
	return n


func cradles() -> int:
	return 1 + s.residents.size() / 30


## Inseparable pairs that would like to look after somebody.
func longing() -> Array:
	var out := []
	if kids().size() >= cradles() or s.residents.any(func(r: Resident) -> bool: return r.wish.get("kind", "") == "kid"):
		return out
	for k: int in s.friends:
		var f: Dictionary = s.friends[k]
		if f.best and c.now - float(f.get("kid", -REST)) >= REST:
			var e := ends(k)
			var a := c.pop.by_id(e[0])
			var b := c.pop.by_id(e[1])
			if a and b and a.wish.is_empty() and b.wish.is_empty():
				out.append([a, b])
	return out


func welcome(a: Resident, b: Resident) -> Resident:
	var f: Dictionary = s.friends.get(key(a.id, b.id), {})
	if not f.is_empty():
		f["kid"] = c.now
	var r := c.pop.little(a, b)
	s.bump("kids_met")
	c.stories.note("kid", [r.name, a.name, b.name])
	c.touch()
	c.emit_event("kid", {id = r.id, a = a.id, b = b.id})
	return r


## Three ways to grow up: after either carer, or an own one with a rarer character.
func ways(r: Resident) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = r.id * 7919 + 17
	var out := []
	var known := []
	for id: int in r.carers:
		var p := c.pop.by_id(id)
		if p:
			var t := p.talent if p.talent != "" else String(Defs.TALENTS[rng.randi() % Defs.TALENTS.size()])
			out.append({like = id, talent = t, trait_id = p.trait_id, level = 4})
			known.append(t)
	var free := Defs.TALENTS.filter(func(t: String) -> bool: return not known.has(t))
	while out.size() < 3:
		var own := Defs.traits.filter(func(t: Dictionary) -> bool: return t.has("raised"))
		out.append({like = 0, talent = free[rng.randi() % free.size()], trait_id = own[rng.randi() % own.size()].id, level = 2})
	return out


## "" or why it has to wait: "young", "bed"
func why_not(r: Resident) -> String:
	if not due(r):
		return "young"
	return "bed" if c.pop.free_beds() <= 0 else ""


func grow_up(r: Resident, i: int) -> bool:
	if why_not(r) != "" or i < 0 or i >= ways(r).size():
		return false
	var w: Dictionary = ways(r)[i]
	r.kid = 0.0
	r.raised = true
	r.talent = w.talent
	r.trait_id = w.trait_id
	r.level = int(w.level)
	r.xp = 0.0
	s.bump("raised")
	if s.stat("raised") == 1.0:
		s.acorns += 2
	c.progress.add_xp(30.0 + s.level * 4.0)
	c.stories.note("grown_up", [r.name, r.talent])
	c.touch()
	c.refresh()
	c.emit_event("grown", {id = r.id})
	return true
