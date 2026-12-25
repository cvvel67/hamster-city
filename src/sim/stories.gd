class_name Stories
extends RefCounted
## Wishes, sparkling finds, the balloon expedition and the town chronicle.

const MAX_FINDS := 3
const MAX_WISHES := 3
const TRIPS := [{id = "meadow", hours = 2.0, treasures = 1, acorns = 1, ideas = 20}, {id = "river", hours = 4.0, treasures = 2, acorns = 2, ideas = 50}, {id = "moon", hours = 8.0, treasures = 3, acorns = 4, ideas = 120}]

var c: City
var s: CityState


func _init(city: City) -> void:
	c = city
	s = city.s


func note(key: String, args: Array = []) -> void:
	s.chronicle.append({t = c.now, day = int(s.stat("days")), k = key, a = args})
	if s.chronicle.size() > 150:
		s.chronicle.pop_front()


func tick(sec: float) -> void:
	s.find_timer -= sec
	if s.find_timer <= 0.0:
		s.find_timer = c.rng.randf_range(150.0, 330.0) / (1.0 + c.bon("luck") + _trait_luck() + c.weather.value("luck"))
		if s.finds.size() < MAX_FINDS and s.level >= 2:
			_new_find()
	s.wish_timer -= sec
	if s.wish_timer <= 0.0:
		s.wish_timer = c.rng.randf_range(260.0, 480.0)
		if wishes().size() < MAX_WISHES and s.level >= 5 and s.residents.size() >= 4:
			_new_wish()
	if s.balloon.get("left", 0.0) > 0.0:
		s.balloon.left -= sec
		if s.balloon.left <= 0.0:
			s.balloon.left = 0.0
			s.balloon.back = true
			c.emit_event("balloon", {back = true})


func _trait_luck() -> float:
	var v := 0.0
	for r in s.residents:
		var tr: Dictionary = Defs.trait_of.get(r.trait_id, {})
		if tr.get("effect", "") == "luck":
			v += float(tr.value) * 0.25
	return minf(v, 0.8)


## Several finds of one kind at once: mushrooms after rain, a fallen star.
func scatter(kind: String, n: int, tile := Vector2i(-1, -1), most := MAX_FINDS + 2) -> void:
	for i in n:
		if s.finds.size() < most:
			_new_find(kind, tile)


func _new_find(kind := "gift", tile := Vector2i(-1, -1)) -> void:
	var m := c.grid.map
	if tile.x >= 0 and m.has_flag(tile, WorldMap.WALK) and c.grid.at(tile) == 0:
		s.finds.append({id = s.next_id, tile = m.idx(tile), kind = kind})
		s.next_id += 1
		c.emit_event("find", {id = s.finds[-1].id})
		return
	var open := []
	for r in m.regions:
		if s.regions.has(r.id):
			open.append(r)
	for i in 40:
		var r: Dictionary = open[c.rng.randi() % open.size()]
		var a := c.rng.randf() * TAU
		var d := sqrt(c.rng.randf()) * (float(r.r) - 2.0)
		var t := Vector2i(int(r.cx + cos(a) * d), int(r.cz + sin(a) * d))
		if m.has_flag(t, WorldMap.WALK) and c.grid.at(t) == 0 and s.regions.has(c.grid.region_id(t)):
			s.finds.append({id = s.next_id, tile = m.idx(t), kind = kind})
			s.next_id += 1
			c.emit_event("find", {id = s.finds[-1].id})
			return


func pick_find(id: int) -> Dictionary:
	for f: Dictionary in s.finds:
		if f.id == id:
			s.finds.erase(f)
			s.bump("finds")
			var x := c.rng.randf()
			var got := {}
			if f.get("kind", "") == "mushroom":
				got = {seeds = Defs.nice(maxf(c.eco.income * c.rng.randf_range(1.0, 2.0), 20.0)), hearty = true}
				s.seeds += got.seeds
			elif f.get("kind", "") == "yarn":
				# the cat's toy unwinds into a good armful of thread
				var g := Defs.gi("thread")
				got = {thread = minf(roundf(10.0 + s.level * 2.0 + c.eco.cap * 0.06), maxf(c.eco.cap - s.stock[g], 0.0))}
				s.stock[g] += got.thread
				s.bump("made_thread", got.thread)
			elif f.get("kind", "") == "star":
				got = {ideas = roundf(4.0 + s.level * 1.2)}
				s.ideas += got.ideas
			elif x < 0.12 or s.stat("finds") == 1.0:
				got = {treasure = c.progress.give_treasure()}
			elif x < 0.24 and s.level >= 8:
				got = {ideas = roundf(2.0 + s.level * 0.6)}
				s.ideas += got.ideas
			elif x < 0.28:
				got = {acorns = 1}
				s.acorns += 1
			else:
				got = {seeds = Defs.nice(maxf(c.eco.income * c.rng.randf_range(1.5, 3.5), 25.0))}
				s.seeds += got.seeds
			got.tile = f.tile
			got.kind = f.get("kind", "gift")
			c.emit_event("found", got)
			c.progress.add_xp(3.0 + s.level * 0.5)
			return got
	return {}


# --- the photo album ------------------------------------------------------------------

const SNAPS_A_DAY := 12

## A street scene has been photographed. The first picture of a kind is a discovery, later ones
## bring a little pocket money a few times a day and refresh the page.
func snap(id: String, who: Array, quiet := false) -> Dictionary:
	var e: Dictionary = s.album.get(id, {n = 0})
	var got := {id = id, first = int(e.n) == 0}
	e.n = int(e.n) + 1
	e.day = int(s.stat("days"))
	e.season = c.season
	e.who = who
	s.album[id] = e
	s.bump("snaps")
	if got.first:
		s.bump("album")
		got.acorns = 1
		got.ideas = roundf(3.0 + s.level * 0.8)
		s.acorns += 1
		s.ideas += got.ideas
		c.progress.add_xp(12.0 + s.level * 3.0)
		note("moment", [id])
	else:
		if int(s.flags.get("snap_day", -1)) != c.day:
			s.flags["snap_day"] = c.day
			s.flags["snaps"] = 0
		if int(s.flags.snaps) < SNAPS_A_DAY:
			s.flags["snaps"] = int(s.flags.snaps) + 1
			got.seeds = Defs.nice(maxf(c.eco.income * 0.5, 15.0))
			s.seeds += got.seeds
	got.quiet = quiet
	c.emit_event("snap", got)
	return got


# --- wishes --------------------------------------------------------------------------

func wishes() -> Array[Resident]:
	return s.residents.filter(func(r: Resident) -> bool: return not r.wish.is_empty())


func _new_wish() -> void:
	var pairs := c.bonds.longing()
	if not pairs.is_empty() and (c.rng.randf() < 0.4 or s.stat("kids_met") == 0.0):
		var p: Array = pairs[c.rng.randi() % pairs.size()]
		p[0].wish = {kind = "kid", of = p[1].id, n = 1.0}
		c.emit_event("wish", {id = p[0].id})
		return
	var free := s.residents.filter(func(r: Resident) -> bool: return r.wish.is_empty() and r.kid == 0.0)
	if free.is_empty():
		return
	var r: Resident = free[c.rng.randi() % free.size()]
	var options := []
	for g: int in c.trade.producible():
		if Defs.goods[g].cat == "product":
			options.append({kind = "good", of = Defs.goods[g].id, n = float(c.rng.randi_range(2, 5))})
	for d: Dictionary in Defs.decor:
		if c.decor_open(d) and d.cost.has("seeds") and not s.decor.any(func(x: Dictionary) -> bool: return x.type == d.id):
			options.append({kind = "decor", of = d.id, n = 1.0})
			break
	if r.talent != "" and r.job != 0 and c.by_id.has(r.job) and (c.by_id[r.job] as Building).def.get("talent", "") != r.talent:
		if s.buildings.any(func(b: Building) -> bool: return b.active() and b.def.get("talent", "") == r.talent):
			options.append({kind = "job", of = r.talent, n = 1.0})
	var pals := c.bonds.friends(r.id).filter(func(id: int) -> bool: return c.pop.by_id(id).job != r.job and c.pop.by_id(id).hero == "")
	if r.hero == "" and not pals.is_empty() and s.buildings.any(func(b: Building) -> bool: return b.active() and b.slots() > 1):
		options.append({kind = "friend", of = pals[c.rng.randi() % pals.size()], n = 1.0})
	if r.hero == "" and s.level >= 6:
		var dreams := c.wardrobe.wishes(r)
		if not dreams.is_empty():
			options.append({kind = "wear", of = dreams[c.rng.randi() % dreams.size()].id, n = 1.0})
	if options.is_empty():
		return
	r.wish = options[c.rng.randi() % options.size()]
	c.emit_event("wish", {id = r.id})


func wish_ready(r: Resident) -> bool:
	match r.wish.get("kind", ""):
		"good":
			return s.stock[Defs.gi(r.wish.of)] >= float(r.wish.n)
		"decor":
			return s.decor.any(func(x: Dictionary) -> bool: return x.type == r.wish.of)
		"job":
			return c.by_id.has(r.job) and (c.by_id[r.job] as Building).def.get("talent", "") == r.talent
		"friend":
			var f := c.pop.by_id(int(r.wish.of))
			return f != null and f.job != 0 and f.job == r.job
		"wear":
			return c.wardrobe.wears(r, r.wish.of)
		"kid":
			return c.pop.by_id(int(r.wish.of)) != null
	return false


func grant(r: Resident) -> Dictionary:
	if r.wish.is_empty() or not wish_ready(r):
		return {}
	var w := r.wish
	if w.kind == "good":
		s.stock[Defs.gi(w.of)] -= float(w.n)
	r.wish = {}
	r.hearts += 1
	r.xp += 15.0
	s.bump("wishes")
	var got := {id = r.id, seeds = Defs.nice(maxf(c.eco.income * 2.5, 40.0)), treasure = ""}
	s.seeds += got.seeds
	if c.rng.randf() < 0.12:
		got.treasure = c.progress.give_treasure()
	c.dirty_rates = true
	c.emit_event("granted", got)
	match String(w.kind):
		"kid":
			got.kid = c.bonds.welcome(r, c.pop.by_id(int(w.of))).id
		"friend":
			c.bonds.meet(r.id, int(w.of), 60.0, "")
	if r.hearts in [1, 5, 10] and w.kind != "kid":
		note("wish_" + w.kind, [r.name, c.pop.by_id(int(w.of)).name if w.kind == "friend" else w.of])
	c.progress.add_xp(10.0 + s.level * 1.2)
	return got


# --- balloon ----------------------------------------------------------------------------

func balloon_stage() -> int:
	return c.works.stage("balloon")


func launch(i: int) -> bool:
	if balloon_stage() <= i or s.balloon.get("left", 0.0) > 0.0 or s.balloon.get("back", false):
		return false
	s.balloon.left = float(TRIPS[i].hours) * 3600.0
	s.balloon.trip = i
	c.emit_event("balloon", {left = true})
	return true


func unload_balloon() -> Dictionary:
	if not s.balloon.get("back", false):
		return {}
	var t: Dictionary = TRIPS[int(s.balloon.trip)]
	s.balloon.back = false
	s.bump("balloon")
	s.acorns += int(t.acorns)
	s.ideas += float(t.ideas)
	var got := []
	for i in int(t.treasures):
		got.append(c.progress.give_treasure())
	c.progress.add_xp(60.0 * t.hours)
	c.emit_event("balloon", {unloaded = true})
	return {acorns = t.acorns, ideas = t.ideas, treasures = got}
