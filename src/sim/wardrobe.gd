class_name Wardrobe
extends RefCounted
## Clothes for everybody. A piece is bought once and then hangs ready for the whole town;
## work hats come with their workplace.

const SLOTS := ["hat", "side", "face", "neck", "back"]
const BARE := "-"                    # Resident.hat: no hat at all, "" means the one for work

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s


## "" (ours), "from" (needs a workplace), "level", "cost" or "buy"
func state(id: String) -> String:
	var w: Dictionary = Defs.wear_of[id]
	if s.wardrobe.has(id):
		return ""
	if w.has("from"):
		return "" if c.first(w.from) else "from"
	if not w.has("cost"):
		return ""
	if s.level < int(w.level):
		return "level"
	return "buy" if c.has(w.cost) else "cost"


func owned(id: String) -> bool:
	return state(id) == ""


func count() -> int:
	return Defs.wear.filter(func(w: Dictionary) -> bool: return owned(w.id)).size()


func buy(id: String) -> bool:
	if state(id) != "buy" or not c.pay(Defs.wear_of[id].cost):
		return false
	s.wardrobe[id] = true
	s.bump("clothes")
	c.progress.add_xp(5.0 + s.level)
	c.emit_event("clothes", {of = id})
	return true


## The hat a resident has on right now, "" for none: little ones have their sprout, the player's
## choice comes before the work hat, winter puts a bobble hat on everybody else.
func hat_of(r: Resident) -> String:
	if r.kid > 0.0:
		return "sprout"
	if r.hero != "" or r.hat == BARE:
		return ""
	if r.hat != "":
		return r.hat
	var b: Building = c.by_id.get(r.job)
	if b and b.def.get("hat", "") != "":
		return b.def.hat
	return "winter" if c.season == "winter" else ""


func wears(r: Resident, id: String) -> bool:
	return r.hat == id if Defs.wear_of[id].slot == "hat" else r.wear.has(id)


## What sits in a slot: an item, "" for nothing (or the work hat), BARE for a bare head.
func worn(r: Resident, slot: String) -> String:
	if slot == "hat":
		return r.hat
	for id in r.wear:
		if Defs.wear_of.has(id) and Defs.wear_of[id].slot == slot:
			return id
	return ""


func put_on(r: Resident, id: String) -> bool:
	if r.hero != "" or r.kid > 0.0 or not Defs.wear_of.has(id) or not owned(id):
		return false
	take_off(r, Defs.wear_of[id].slot, false)
	if Defs.wear_of[id].slot == "hat":
		r.hat = id
	else:
		r.wear.append(id)
	_changed(r)
	return true


func take_off(r: Resident, slot: String, tell := true) -> void:
	if slot == "hat":
		r.hat = ""
	else:
		var left := PackedStringArray()
		for id in r.wear:
			if not Defs.wear_of.has(id) or Defs.wear_of[id].slot != slot:
				left.append(id)
		r.wear = left
	if tell:
		_changed(r)


func bare(r: Resident) -> void:
	r.hat = BARE
	_changed(r)


func dye(r: Resident, colour: int) -> void:
	r.cloth = posmod(colour, 12)
	_changed(r)


func _changed(r: Resident) -> void:
	if not r.styled:
		r.styled = true
		s.bump("dressed")
	c.emit_event("dressed", {id = r.id})


## Pieces this hamster could wish for: in reach, but not on already.
func wishes(r: Resident) -> Array:
	return Defs.wear.filter(func(w: Dictionary) -> bool: return not wears(r, w.id) and (owned(w.id) or (w.has("cost") and s.level >= int(w.level))))
