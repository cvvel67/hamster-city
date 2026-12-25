class_name Statues
extends RefCounted
## Monuments: a resident of the player's choice cast in bronze, silver or gold, in its own clothes and with
## a line on the plaque that fits. Whoever stands on a plinth works with more pride.
## Everything is kept in the decoration itself: {who, name, look, wear, pose, metal, words, paid}

const TYPE := "statue"
const METALS := ["bronze", "silver", "gold"]
const PRICE := [0, 45, 135]           # acorns on top of the plain bronze
const BEAUTY := [6.0, 10.0, 16.0]
const PRIDE := [0.10, 0.20, 0.35]     # how much faster the honoured one works
const POSES := ["wave", "proud", "work", "music", "flag", "read"]
const MORE := 15.0                    # every further monument costs that much more

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s


func all() -> Array[Dictionary]:
	return s.decor.filter(func(d: Dictionary) -> bool: return d.type == TYPE)


func of(r: Resident) -> Dictionary:
	for d in all():
		if int(d.get("who", 0)) == r.id:
			return d
	return {}


## Everybody who may be asked to stand still for a moment, the best known first.
func models() -> Array:
	var out := s.residents.filter(func(r: Resident) -> bool: return r.kid == 0.0)
	var rank := {}
	for r: Resident in out:
		rank[r.id] = (100 if r.hero != "" else 0) + r.level * 10 + (5 if c.bonds.soulmate(r.id) > 0 else 0)
	out.sort_custom(func(a: Resident, b: Resident) -> bool: return rank[a.id] > rank[b.id] if rank[a.id] != rank[b.id] else a.id < b.id)
	return out


## A fresh plinth is never empty: somebody without a monument steps up first.
func unveil(d: Dictionary) -> void:
	d.pose = POSES[int(d.id) % POSES.size()]
	d.metal = 0
	d.words = 0
	var list := models()
	for r: Resident in list:
		if of(r).is_empty():
			_cast(d, r)
			return
	if list.size() > 0:
		_cast(d, list[0])


func _cast(d: Dictionary, r: Resident) -> void:
	d.who = r.id
	d.name = r.name
	d.look = r.look()
	d.wear = Array(r.wear)
	var hat := c.wardrobe.hat_of(r)
	if hat != "":
		d.wear.push_front(hat)
	d.words = 0


## Another model, or the same one in new clothes. Free, as often as anybody likes.
func cast(id: int, who: int) -> bool:
	var d := c.decor_by_id(id)
	var r := c.pop.by_id(who)
	if d.get("type", "") != TYPE or r == null or r.kid > 0.0:
		return false
	_cast(d, r)
	c.touch()
	c.emit_event("statue", {id = id, how = "cast"})
	return true


func pose(id: int, p: String) -> bool:
	var d := c.decor_by_id(id)
	if d.get("type", "") != TYPE or not POSES.has(p):
		return false
	d.pose = p
	c.emit_event("statue", {id = id, how = "pose"})
	return true


## Acorns for changing the metal, 0 for one it has already been.
func price(d: Dictionary, metal: int) -> int:
	return maxi(PRICE[metal] - PRICE[int(d.get("metal", 0))], 0)


func gild(id: int, metal: int) -> bool:
	var d := c.decor_by_id(id)
	if d.get("type", "") != TYPE or metal <= int(d.metal) or metal >= METALS.size() or s.acorns < price(d, metal):
		return false
	var p := price(d, metal)
	s.acorns -= p
	d.paid = float(d.get("paid", 0.0)) + p
	d.metal = metal
	c.progress.add_xp(40.0 * metal * metal)
	c.touch()
	c.emit_event("statue", {id = id, how = METALS[metal]})
	c.stories.note("statue", [d.name, METALS[metal]])
	return true


## What may be written on the plaque, as [key, arguments].
func lines(d: Dictionary) -> Array:
	var out := []
	var r := c.pop.by_id(int(d.get("who", 0)))
	if r == null:
		return [["plaque.any", []]]
	if r.hero != "":
		out.append(["plaque.hero", []])
	if r.trait_id != "":
		out.append(["plaque." + r.trait_id, []])
	var mate := c.pop.by_id(c.bonds.soulmate(r.id))
	if mate:
		out.append(["plaque.friend", [r.name, mate.name]])
	if r.raised:
		out.append(["plaque.raised", []])
	if r.joined < 3600.0:
		out.append(["plaque.founder", []])
	if r.talent != "":
		out.append(["plaque.talent", ["talent." + r.talent]])
	out.append(["plaque.any", []])
	return out


func line(d: Dictionary) -> Array:
	var l := lines(d)
	return l[int(d.get("words", 0)) % l.size()]


func next_line(id: int) -> void:
	var d := c.decor_by_id(id)
	d.words = (int(d.get("words", 0)) + 1) % lines(d).size()


func beauty(d: Dictionary) -> float:
	return BEAUTY[int(d.get("metal", 0))]


## Called with every refresh: old plinths get a model, and everybody up there gets the pride.
func refresh() -> void:
	for r in s.residents:
		r.pride = 0.0
	for d in all():
		if not d.has("who"):
			unveil(d)
		var r := c.pop.by_id(int(d.get("who", 0)))
		if r:
			r.pride = maxf(r.pride, PRIDE[int(d.metal)])
