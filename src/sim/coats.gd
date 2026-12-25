class_name Coats
extends RefCounted
## Rare coats: hamsters that nobody can buy or roll for. Each comes when the town offers what it
## likes, brings a hammock of its own and a small lasting gift.

const GAP := 50400.0                 # fourteen hours after the first such arrival...
const MORE := 14400.0                # ...four more after each further one...
const MOST := 151200.0               # ...but never more than a day and three quarters

var c: City
var s: CityState
var _wait := 0.0


func _init(city: City) -> void:
	c = city
	s = city.s
	if s.coats.is_empty():
		s.coats = {seen = {}, wait = {}, gap = 0.0}
	for r in s.residents:
		_mark(r)


func seen(id: String) -> bool:
	return s.coats.seen.has(id)


## Rare coats that live in town.
func rare() -> int:
	var n := 0
	for id: String in s.coats.seen:
		if Defs.coat_of.get(id, {}).has("when"):
			n += 1
	return n


func common() -> int:
	return s.coats.seen.size() - rare()


func _mark(r: Resident) -> void:
	var id: String = Defs.coats[r.fur].id
	if not s.coats.seen.has(id):
		s.coats.seen[id] = {day = int(s.stat("days")), who = r.id}


## Told by the population whenever somebody moves in.
func met(r: Resident) -> void:
	_mark(r)


func holds(w: Dictionary) -> bool:
	match String(w.kind):
		"weather":
			return c.weather.kind() == w.of
		"season":
			return c.season == w.of
	return amount(w) >= float(w.n)


func amount(w: Dictionary) -> float:
	match String(w.kind):
		"mood":
			return c.mood
		"beauty":
			return c.beauty()
	return c.progress.count_for(w)


func ready(d: Dictionary) -> bool:
	return s.level >= int(d.level) and d.when.all(holds)


func tick(sec: float) -> void:
	if c.away or c.now < float(s.coats.gap):
		return                             # such an arrival wants to be seen
	_wait += sec
	if _wait < 1.0:
		return
	var t := _wait
	_wait = 0.0
	for d: Dictionary in Defs.coats:
		if not d.has("when") or seen(d.id) or not ready(d):
			continue
		var w: float = s.coats["wait"].get(d.id, float(d.wait)) - t
		s.coats["wait"][d.id] = w
		if w <= 0.0:
			come(d.id)
			return


func come(id: String) -> Resident:
	if seen(id):
		return null
	s.coats["wait"].erase(id)
	s.coats.gap = c.now + minf(GAP + MORE * rare(), MOST)
	var r := c.pop.arrive("", id)
	c.progress.add_xp(20.0 + s.level * 5.0)
	c.stories.note("rare", [r.name, id])
	c.emit_event("rare", {id = r.id, coat = id})
	return r


func collect(into: Dictionary) -> void:
	for id: String in s.coats.seen:
		var d: Dictionary = Defs.coat_of.get(id, {})
		if d.has("gift"):
			into[d.gift] = into.get(d.gift, 0.0) + float(d.v)
