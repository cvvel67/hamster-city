class_name Works
extends RefCounted
## The great works everybody builds together: a carousel that brings two hamsters closer, an old globe
## that watches the stars, a clockwork railway around the garden and the balloon. Each of them is an
## ordinary building with three stages; what a stage changes for the town is decided here.

const ALL := ["carousel", "observatory", "railway", "balloon"]
const REST := [21600.0, 14400.0, 10800.0]          # seconds between two invitations to the carousel
const TURN := 26.0                                 # seconds a ride takes
const NEAR := 0.5                                  # share of a friendship that one ride is worth
const CLOSER := 0.35                               # the same for friends on their way to being inseparable
const SKY := [4, 8, 12]                            # constellations a telescope of this stage can see
const SHINE := [0.6, 1.0, 1.5]                     # strength of the patron
const RING := ["polana", "staw", "skalniak", "klosz", "sad", "grzadka"]     # order of the stops along the line
const CARGO := {"goods": ["raw", [0.02, 0.03, 0.05]], "people": ["price", [0.01, 0.015, 0.025]], "mail": ["orders", [0.05, 0.08, 0.12]]}

var c: City
var s: CityState
static var _line := {}


func _init(city: City) -> void:
	c = city
	s = city.s


## Finished stages of a work, 0 while it does not stand yet.
func stage(type: String) -> int:
	var b := c.first(type)
	return b.level if b else 0


func built() -> int:
	return ALL.filter(func(t: String) -> bool: return stage(t) > 0).size()


func stages() -> int:
	var k := 0
	for t: String in ALL:
		k += stage(t)
	return k


## What the next stage is waiting for besides goods: "" nothing, "level" the bloom of the town or
## "letter" the answer to a torn postcard.
func why_not(type: String, next: int) -> String:
	if s.level < Defs.stage_level(type, next):
		return "level"
	if int(Defs.building[type].get("letter", 0)) == next and not s.flags.has("postcard"):
		return "letter"
	return ""


func collect(bonus: Dictionary) -> void:
	for t: String in ALL:
		var k := stage(t)
		if k > 0:
			var gives: Dictionary = Defs.building[t].get("gives", {})
			for e: String in gives:
				bonus[e] = bonus.get(e, 0.0) + float(gives[e][k - 1])
	if patron() != "" and stage("observatory") > 0:
		var x: Dictionary = Defs.star_of[patron()]
		bonus[x.effect] = bonus.get(x.effect, 0.0) + strength(patron())
	if stage("railway") > 0:
		var e: String = CARGO[cargo()][0]
		bonus[e] = bonus.get(e, 0.0) + rail_value(cargo())


func tick(sec: float) -> void:
	if not riding().is_empty():
		s.works.left = float(s.works.left) - sec
		if s.works.left <= 0.0:
			_get_off()
	if stage("carousel") > 0 and wait() > 0.0:
		s.works.ride = maxf(wait() - sec, 0.0)
		if s.works.ride <= 0.0:
			c.emit_event("ride_ready", {})


## Something here waits for the player.
func news() -> bool:
	return can_ride() or tonight() != "" or s.balloon.get("back", false)


# --- carousel ---------------------------------------------------------------------------------------

## Seconds until the music box is wound up for the next ride.
func wait() -> float:
	return float(s.works.get("ride", 0.0))


func can_ride() -> bool:
	return stage("carousel") > 0 and wait() <= 0.0 and riding().is_empty() and s.residents.size() >= 2 and not pairs().is_empty()


## Who sits next to whom on the next ride: pairs [a, b, how close they are now, how close afterwards, friends].
## Those who have come the farthest are asked first, "mix" stirs the order.
func pairs() -> Array:
	var room := stage("carousel")
	var out := []
	if room == 0:
		return out
	var mix := int(s.works.get("mix", 0))
	var list := []
	var busy := {}
	for k: int in s.bonds:
		var e := Bonds.ends(k)
		if _free(e[0]) and _free(e[1]) and c.bonds.friends(e[0]).size() < Bonds.MOST and c.bonds.friends(e[1]).size() < Bonds.MOST:
			list.append([c.bonds.close(e[0], e[1]) + _chance(k, mix) * 0.6 * minf(mix, 1.0), e[0], e[1], false])
	for k: int in s.friends:
		var e := Bonds.ends(k)
		if not s.friends[k].best and _free(e[0]) and _free(e[1]) and c.bonds.soulmate(e[0]) == 0 and c.bonds.soulmate(e[1]) == 0:
			list.append([clampf(float(s.friends[k].p) / c.bonds.best_need(), 0.0, 1.0) * 0.8 + _chance(k, mix) * 0.6 * minf(mix, 1.0), e[0], e[1], true])
	list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e: Array in list:
		if out.size() < room and not busy.has(e[1]) and not busy.has(e[2]):
			busy[e[1]] = true
			busy[e[2]] = true
			out.append(_seat(e[1], e[2], e[3]))
	if out.size() < room:
		# a young town: strangers get to know each other
		var rest := s.residents.filter(func(r: Resident) -> bool: return _free(r.id) and not busy.has(r.id) and c.bonds.friends(r.id).size() < Bonds.MOST)
		rest.sort_custom(func(x: Resident, y: Resident) -> bool: return _chance(x.id, mix) < _chance(y.id, mix))
		while out.size() < room and rest.size() >= 2:
			var a: Resident = rest.pop_back()
			for r: Resident in rest:
				if not c.bonds.are(a.id, r.id):
					rest.erase(r)
					out.append(_seat(a.id, r.id, false))
					break
	return out


func _free(id: int) -> bool:
	var r := c.pop.by_id(id)
	return r != null and r.kid <= 0.0


static func _chance(k: int, mix: int) -> float:
	return fposmod(sin(k * 0.731 + mix * 37.719) * 43758.5453, 1.0)


func _seat(a: int, b: int, friends: bool) -> Array:
	if friends:
		var p := float(s.friends[Bonds.key(a, b)].p) / c.bonds.best_need()
		return [a, b, clampf(p, 0.0, 1.0), clampf(p + CLOSER, 0.0, 1.0), true]
	var p := c.bonds.close(a, b)
	return [a, b, p, clampf(p + NEAR * c.bonds.fit(c.pop.by_id(a), c.pop.by_id(b)), 0.0, 1.0), false]


func shuffle() -> void:
	s.works.mix = int(s.works.get("mix", 0)) + 1


## Winds up the music box. Returns the pairs that take their seats, empty if it is not time yet.
func ride() -> Array:
	if stage("carousel") == 0 or wait() > 0.0 or not riding().is_empty():
		return []
	var on := pairs()
	if on.is_empty():
		return []
	s.works.ride = REST[stage("carousel") - 1]
	s.works.mix = 0
	s.works.on = on
	s.works.left = TURN
	c.emit_event("ride", {pairs = on})
	return on


## Pairs on the platform right now.
func riding() -> Array:
	return s.works.get("on", [])


func _get_off() -> void:
	var on := riding()
	s.works.on = []
	s.bump("rides")
	var warm := 1.0 + c.bon("friends")
	var need := c.bonds.need()
	var closer := c.bonds.best_need()
	for p: Array in on:
		if c.pop.by_id(p[0]) and c.pop.by_id(p[1]):
			# the gain shown on the ticket is what they get, whatever else makes friendships grow
			c.bonds.meet(p[0], p[1], (closer * CLOSER if p[4] else need * NEAR) / warm, "carousel")
	c.progress.add_xp(8.0 + s.level * 1.5)
	c.dirty_rates = true
	c.emit_event("ride_over", {pairs = on})


# --- the map of the sky ----------------------------------------------------------------------------------

func found() -> Dictionary:
	return s.works.get("found", {})


func visible() -> int:
	return SKY[stage("observatory") - 1] if stage("observatory") > 0 else 0


## The constellation that can be sewn on the map today, "" if the sky keeps its secret until tomorrow.
func tonight() -> String:
	if stage("observatory") == 0 or int(s.works.get("drawn", -1)) == c.day:
		return ""
	return next_star()


func next_star() -> String:
	for i in visible():
		if not found().has(Defs.stars[i].id):
			return Defs.stars[i].id
	return ""


func star_gift() -> Dictionary:
	return {ideas = 15.0 + 10.0 * found().size(), acorns = 1 if found().size() % 3 == 2 else 0}


func draw(id: String) -> Dictionary:
	if id == "" or id != tonight():
		return {}
	var got := star_gift()
	s.ideas += got.ideas
	s.acorns += got.acorns
	if not s.works.has("found"):
		s.works.found = {}
	s.works.found[id] = int(s.stat("days"))
	s.works.drawn = c.day
	s.bump("stars")
	c.stories.note("star", [id])
	c.progress.add_xp(20.0 + s.level * 2.0)
	if patron() == "":
		choose(id)
	c.emit_event("star", {id = id, got = got})
	return got


func patron() -> String:
	var id: String = s.works.get("patron", "")
	return id if Defs.star_of.has(id) else ""


## The patron stays until another one is chosen, that can be done once a day.
func can_choose() -> bool:
	return patron() == "" or int(s.works.get("chosen", -1)) != c.day


func choose(id: String) -> bool:
	if not found().has(id) or id == patron() or not can_choose():
		return false
	s.works.chosen = c.day if patron() != "" else -1
	s.works.patron = id
	c.touch()
	c.emit_event("patron", {id = id})
	return true


func strength(id: String) -> float:
	return float(Defs.star_of[id].value) * float(SHINE[maxi(stage("observatory"), 1) - 1])


# --- railway -------------------------------------------------------------------------------------------------

static func line() -> Dictionary:
	if _line.is_empty():
		_line = JSON.parse_string(FileAccess.get_file_as_string("res://data/railway.json"))
	return _line


## Regions the line has got to, in the order of the track. The rails grow from the main station in both
## directions as long as the neighbour is open; with all of them the ring is closed.
func reach() -> Array:
	var out := ["polana"]
	if stage("railway") == 0:
		return []
	for i in range(1, RING.size()):
		if not s.regions.has(RING[i]):
			break
		out.append(RING[i])
	for i in range(RING.size() - 1, 0, -1):
		if not s.regions.has(RING[i]) or out.has(RING[i]):
			break
		out.push_front(RING[i])
	return out


func closed() -> bool:
	return reach().size() == RING.size()


func cargo() -> String:
	var k: String = s.works.get("cargo", "goods")
	return k if CARGO.has(k) else "goods"


func rail_value(kind: String) -> float:
	return float(CARGO[kind][1][maxi(stage("railway"), 1) - 1]) * maxi(reach().size() - 1, 0)


func set_cargo(kind: String) -> void:
	if CARGO.has(kind) and kind != cargo():
		s.works.cargo = kind
		c.touch()
		c.emit_event("cargo", {kind = kind})


## Tile in front of the stop of a region, -1 if nobody can get there.
func halt(region: String) -> int:
	var p: Array = line().points[int(line().stops[region])]
	var i := c.net.near(Vector2(p[0], p[2]))
	return i if i >= 0 and c.net.star.get_point_position(i).distance_to(Vector2(p[0], p[2])) < 6.0 else -1


## Every stop takes in goods like a small store: [centre, door tile, head start].
func hubs() -> Array:
	var out := []
	for r: String in reach():
		var t := halt(r)
		if t >= 0:
			out.append([c.net.star.get_point_position(t), t, 0.0])
	return out


# --- old saves -----------------------------------------------------------------------------------------------

## The balloon used to live in a panel only. Whatever had been sewn then stands in the town now.
func bring_balloon() -> void:
	var k := int(s.balloon.get("stage", 0))
	if k == 0:
		return
	s.balloon.erase("stage")
	if c.count("balloon") > 0:
		return
	var hall := c.first("town_hall")
	var p := c.grid.find_spot(3, Vector2i(hall.center()) if hall else Vector2i(48, 64), "", 1, 60)
	if p.x < 0:
		s.seeds += float(Defs.cost("balloon", 1).seeds)
		return
	var b := c._add_building("balloon", p, 0)
	b.phase = Building.Phase.READY
	b.level = clampi(k, 1, 3)
	c.clear_under(b.rect())
