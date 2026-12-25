class_name Districts
extends RefCounted
## Districts: every open region may get a gate that gives it a character. Each kind of building and
## decoration that suits the character and stands there earns points; the points help whatever of that
## kind works in the district, and the whole town a little. Copies of the same thing count once, a building
## that has grown counts double: it pays to gather different neighbours and to look after them.

const FROM := 11                      # bloom level at which gates can be put up
const SIZE := 3                       # plot of a gate; the middle row stays free to walk through
const HOUSE := 1                      # points for a kind of building
const GROWN := 2                      # for one that has reached GROWN_AT, or its last level before that
const GROWN_AT := 5
const THING := 1                      # points for a kind of decoration
const STAGES := [0, 6, 12]            # points at which the gate gets bunting, then lights
const MOST := 12
const MOVE_IN := 0.5                  # share of the last price for changing the character
const PRICES := [
	{seeds = 60000, planks = 60, thread = 20},
	{seeds = 240000, planks = 120, bricks = 60},
	{seeds = 900000, planks = 200, glass = 60},
	{seeds = 3600000, bricks = 260, glass = 120},
	{seeds = 14000000, bricks = 380, lanterns = 90},
	{seeds = 50000000, glass = 400, lanterns = 220},
]
const GIFTS := [0, 2, 5]              # acorns for every stage reached for the first time

var c: City
var s: CityState
var have := {}                        # region -> {building or decoration type: points it is worth}
var _points := {}                     # region -> points of the present character


func _init(city: City) -> void:
	c = city
	s = city.s


# --- what counts --------------------------------------------------------------------------------------

func at(region: String) -> Dictionary:
	return s.districts.get(region, {})


func theme(region: String) -> String:
	return at(region).get("theme", "")


func region_of(b: Building) -> String:
	return c.grid.region_id(Vector2i(b.center()))


## Walks through the town once and notes which kinds stand where.
func count() -> void:
	have.clear()
	_points.clear()
	for r: String in s.regions:
		have[r] = {}
	for b in s.buildings:
		var r := region_of(b)
		if b.active() and have.has(r):
			have[r][b.type] = maxi(have[r].get(b.type, 0), GROWN if b.level >= grown_at(b.type) else HOUSE)
	for d in s.decor:
		var r := c.grid.region_id(d.pos)
		if have.has(r):
			have[r][d.type] = THING
	for r: String in s.districts:
		_points[r] = points(r, theme(r))


## Points a region would have with a given character.
func points(region: String, id: String) -> int:
	var t: Dictionary = Defs.district_of.get(id, {})
	if t.is_empty():
		return 0
	var here: Dictionary = have.get(region, {})
	var n := 0
	for k: String in t.fits:
		n += here.get(k, 0)
	for k: String in t.decor:
		n += here.get(k, 0)
	return mini(n, MOST)


## Level from which a building counts double.
static func grown_at(type: String) -> int:
	return mini(GROWN_AT, Defs.max_level(type))


## Character that suits a region best the way it is now.
func best(region: String) -> String:
	var top := -1
	var id := ""
	for t: Dictionary in Defs.districts:
		var n := points(region, t.id)
		if n > top:
			top = n
			id = t.id
	return id


static func stage_for(n: int) -> int:
	var k := 1
	while k < STAGES.size() and n >= STAGES[k]:
		k += 1
	return k


func score(region: String) -> int:
	return _points.get(region, 0)


func stage(region: String) -> int:
	return stage_for(score(region)) if s.districts.has(region) else 0


## Number of districts that have been completed.
func complete() -> int:
	var n := 0
	for r: String in s.districts:
		n += 1 if int(s.districts[r].best) >= STAGES.size() else 0
	return n


# --- what it gives --------------------------------------------------------------------------------------

## Extra speed, joy or comfort of a building that suits its district.
func help(b: Building) -> float:
	if s.districts.is_empty():
		return 0.0
	var r := region_of(b)
	var t: Dictionary = Defs.district_of.get(theme(r), {})
	return float(t.each) * score(r) if not t.is_empty() and b.type in t.fits else 0.0


## Extra beds in every home of a quiet district.
func beds(b: Building) -> int:
	if s.districts.is_empty() or not b.def.has("homes"):
		return 0
	var r := region_of(b)
	var t: Dictionary = Defs.district_of.get(theme(r), {})
	return int(t.beds[stage(r) - 1]) if t.has("beds") else 0


func collect(bonus: Dictionary) -> void:
	for r: String in s.districts:
		var t: Dictionary = Defs.district_of[theme(r)]
		bonus[t.effect] = bonus.get(t.effect, 0.0) + float(t.value) * score(r)


# --- putting up gates --------------------------------------------------------------------------------------

func open() -> bool:
	return s.level >= FROM


## Price of the next gate, or of another character for one that stands.
func price(region := "") -> Dictionary:
	if s.districts.has(region):
		return {seeds = Defs.nice(float(PRICES[s.districts.size() - 1].seeds) * MOVE_IN)}
	return PRICES[mini(s.districts.size(), PRICES.size() - 1)].duplicate()


## Price of the next gate, once there is a place for it and half of the seeds.
func wanted() -> Dictionary:
	if not open() or s.districts.size() >= s.regions.size() or s.seeds < float(price().seeds) * 0.5:
		return {}
	return price()


static func plot(d: Dictionary) -> Rect2i:
	return Rect2i(d.pos, Vector2i(SIZE, SIZE))


## Tiles under the gate that stay free: the row that leads through it.
static func lane(d: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in SIZE:
		out.append(d.pos + (Vector2i(1, k) if int(d.rot) % 2 == 0 else Vector2i(k, 1)))
	return out


## "" when a gate may stand there, otherwise the reason key.
func check(region: String, pos: Vector2i, rot := 0) -> String:
	var r := Rect2i(pos, Vector2i(SIZE, SIZE))
	var id := CityGrid.gate_id(c.grid, region)
	var why := c.grid.check(r, region, id)
	if why != "":
		return why
	var posts := c.net.tiles_of(r)
	for t in lane({pos = pos, rot = rot}):
		posts.erase(c.grid.map.idx(t))
	return "way" if c.net.severs(posts, c.grid, id, false) else ""


## "" can be put up, level, closed, same, cost
func why_not(region: String, id: String) -> String:
	if not open():
		return "level"
	if not s.regions.has(region):
		return "closed"
	if theme(region) == id:
		return "same"
	return "" if c.has(price(region)) else "cost"


func put(region: String, id: String, pos: Vector2i, rot: int) -> bool:
	if s.districts.has(region) or why_not(region, id) != "" or check(region, pos, rot) != "" or not c.pay(price(region)):
		return false
	s.districts[region] = {theme = id, pos = pos, rot = rot, best = 1, stage = 1, day = c.day}
	s.bump("gates")
	_settle(region)
	c.progress.add_xp(Defs.xp_need(s.level) * 0.04)
	c.emit_event("gate", {region = region, how = "new"})
	c.stories.note("gate", [region, id])
	return true


## Another character for a gate that stands. What was reached before is not rewarded again.
func turn_into(region: String, id: String) -> bool:
	if not s.districts.has(region) or why_not(region, id) != "" or not c.pay(price(region)):
		return false
	s.districts[region].theme = id
	_settle(region)
	c.emit_event("gate", {region = region, how = "theme"})
	return true


func carry(region: String, pos: Vector2i, rot: int) -> bool:
	if not s.districts.has(region) or check(region, pos, rot) != "":
		return false
	s.districts[region].pos = pos
	s.districts[region].rot = rot
	_settle(region)
	c.emit_event("gate", {region = region, how = "moved"})
	return true


func _settle(region: String) -> void:
	c.grid.rebuild()
	c.clear_under(plot(at(region)))
	c.touch()


## After every recount: gates that have grown celebrate, the first time with a gift.
func grow() -> void:
	for r: String in s.districts:
		var d: Dictionary = s.districts[r]
		var now := stage(r)
		if now == int(d.stage):
			continue
		var up := now > int(d.stage)
		d.stage = now
		var first := now > int(d.best)
		var acorns := 0
		if first:
			for k in range(int(d.best), now):
				acorns += GIFTS[k]
			d.best = now
			s.acorns += acorns
			c.progress.add_xp(Defs.xp_need(s.level) * (0.05 if now == 2 else 0.08))
			if now == STAGES.size():
				c.stories.note("district", [r, d.theme])
		c.emit_event("gate_grows", {region = r, stage = now, up = up, first = first, acorns = acorns})


# --- paint --------------------------------------------------------------------------------------

func painted(region: String) -> Array[Building]:
	var out: Array[Building] = []
	for b in s.buildings:
		if region_of(b) == region and b.phase != Building.Phase.BUILDING:
			out.append(b)
	return out


## Price of one colour for every building of the region that does not wear it yet.
func paint_cost(region: String, id: String) -> Dictionary:
	var sum := 0.0
	for b in painted(region):
		if (b.paint if b.paint != "" else "cherry") != id:
			sum += float(c.paint_cost(b).seeds)
	return {seeds = sum}


func paint(region: String, id: String) -> bool:
	if not Defs.paint_of.has(id) or s.level < int(Defs.paint_of[id].level) or not c.has(paint_cost(region, id)):
		return false
	var n := 0
	for b in painted(region):
		if (b.paint if b.paint != "" else "cherry") != id and c.paint(b, id):
			n += 1
	return n > 0
