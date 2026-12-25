extends Node
## Autoload `Defs`: immutable game data from data/*.json plus the cost, time and capacity formulas.

const MAX_AWAY := 8.0 * 3600.0          # the town clock's mainspring runs eight hours
const DEFAULT_GROW := 1.8
# seeds for reaching a level: a shared curve so early workshops stay worth improving late in the game
const UP_BASE := [0.0, 0.0, 65.0, 300.0, 1500.0, 10000.0, 80000.0, 550000.0, 3000000.0, 13000000.0, 48000000.0]
const COPY_GROW := 4.0
# bloom points for leaving a level, tuned with tests/bot.gd against the calendar in ECONOMY_DESIGN.md
const XP_NEED := [0, 36, 58, 84, 110, 145, 190, 250, 330, 440, 600, 850, 1300, 2300, 3300, 4300, 5600, 8500, 10000, 12000, 14000, 19000, 22000, 25000, 28000, 36000, 39000, 42000, 45000, 50000]
const DEFAULT_TGROW := 1.85
const SEASON_ORDER := ["spring", "summer", "autumn", "winter"]
const TALENTS := ["rolnik", "zbieracz", "kamieniarz", "rzemieslnik", "kucharz", "handlarz", "uczony"]
# materials per weight unit for reaching a level (index = target level)
const UP_MATS := [{}, {}, {twigs = 10}, {twigs = 18, pebbles = 8}, {planks = 9, pebbles = 14}, {planks = 15, pebbles = 24}, {planks = 25, thread = 5}, {planks = 36, bricks = 12}, {planks = 50, bricks = 22}, {bricks = 38, glass = 12}, {planks = 75, bricks = 55, glass = 24}]

var goods: Array = []
var good_index := {}
var buildings: Array = []
var maker := {}                       # good id -> the building that makes it
var building := {}
var decor: Array = []
var decor_of := {}
var regions: Array = []
var region_of := {}
var research: Array = []
var research_of := {}
var goals: Array = []
var sets: Array = []
var heroes: Array = []
var hero_of := {}
var achievements: Array = []
var traits: Array = []
var trait_of := {}
var spots := {}
var specs: Array = []                  # what a grown building can specialise in
var spec_of := {}
var paints: Array = []
var paint_of := {}
var treasure_ids: Array = []
var moments: Array = []                # street scenes, the pages of the album
var moment_of := {}
var guests: Array = []                 # travellers with a story
var guest_of := {}
var guest_look := {}
var coats: Array                    # sorted by the number the shader knows
var coat_of := {}
var wear: Array                     # clothes
var wear_of := {}
var feasts: Array = []                 # one for every season
var feast_of := {}
var stars: Array
var star_of := {}
var districts: Array = []              # characters a region can be given
var toys: Array = []                   # wind-up helpers, in the order they turn up
var toy_of := {}
var district_of := {}


func _enter_tree() -> void:
	load_all()


func load_all() -> void:
	if goods.size() > 0:
		return
	goods = _json("goods")
	for i in goods.size():
		good_index[goods[i].id] = i
	buildings = _json("buildings")
	building = _index(buildings)
	for d: Dictionary in buildings:
		for g: String in d.get("out", {}):
			maker[g] = d
	decor = _json("decor")
	decor_of = _index(decor)
	regions = _json("regions")
	region_of = _index(regions)
	research = _json("research")
	research_of = _index(research)
	goals = _json("goals")
	sets = _json("collections")
	for st: Dictionary in sets:
		treasure_ids.append_array(st.items)
	heroes = _json("heroes")
	hero_of = _index(heroes)
	achievements = _json("achievements")
	traits = _json("traits")
	trait_of = _index(traits)
	spots = _json("spots")
	specs = _json("specs")
	spec_of = _index(specs)
	paints = _json("paints")
	paint_of = _index(paints)
	moments = _json("moments")
	moment_of = _index(moments)
	coats = _json("coats")
	coat_of = _index(coats)
	wear = _json("wear")
	wear_of = _index(wear)
	feasts = _json("feasts")
	feast_of = _index(feasts)
	stars = _json("stars")
	star_of = _index(stars)
	districts = _json("districts")
	district_of = _index(districts)
	toys = _json("toys")
	toy_of = _index(toys)
	var g: Dictionary = _json("guests")
	guests = g.people
	guest_of = _index(guests)
	guest_look = g.look


func _json(n: String) -> Variant:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))
	assert(v != null, "Broken data file " + n)
	return v


func _index(a: Array) -> Dictionary:
	var d := {}
	for e: Dictionary in a:
		d[e.id] = e
	return d


func gi(id: String) -> int:
	return good_index.get(id, -1)


func max_level(type: String) -> int:
	return int(building[type].get("maxlevel", 10))


## Highest level the town hall currently permits for a building type.
func level_cap(type: String, hall: int) -> int:
	if type == "town_hall":
		return 5
	var m := max_level(type)
	if building[type].has("steps"):
		return m
	return mini(m, hall if m <= 5 else hall * 2)


## Goods and seeds needed to reach `level` (1 = construction).
func cost(type: String, level: int) -> Dictionary:
	var d: Dictionary = building[type]
	if d.has("steps"):
		return d.steps[clampi(level, 1, d.steps.size()) - 1].duplicate()
	if level <= 1:
		return d.cost.duplicate()
	var out := {}
	if d.has("ups"):
		out.seeds = float(d.ups[level - 2])
	elif d.has("grow"):
		out.seeds = nice(float(d.up) * pow(float(d.grow), level - 2))
	else:
		out.seeds = nice(maxf(float(d.up) * pow(DEFAULT_GROW, level - 2), UP_BASE[level] * (0.5 + 0.5 * float(d.mat))))
	var ml := clampi(level * 2 - 1 if max_level(type) <= 5 else level, 2, 10)
	var m: Dictionary = UP_MATS[ml]
	for k: String in m:
		out[k] = maxf(roundf(float(m[k]) * float(d.mat)), 1.0)
	return out


## Construction price of the n-th copy (0 = first).
func copy_cost(type: String, copies: int) -> Dictionary:
	var d: Dictionary = building[type]
	var out: Dictionary = d.cost.duplicate()
	if d.has("copies"):
		out.seeds = float(d.copies[mini(copies, d.copies.size() - 1)])
	else:
		out.seeds = nice(float(out.seeds) * pow(COPY_GROW, copies))
	for k: String in out:
		if k != "seeds":
			out[k] = roundf(float(out[k]) * pow(1.4, copies))
	return out


func build_time(type: String, level: int) -> float:
	var d: Dictionary = building[type]
	if d.has("times"):
		return float(d.times[clampi(level, 1, d.times.size()) - 1])
	if level <= 1:
		return float(d.time)
	return minf(float(d.time) * 1.4 * pow(float(d.get("tgrow", DEFAULT_TGROW)), level - 2), 8.0 * 3600.0)


func slots(type: String, level: int) -> int:
	var d: Dictionary = building[type]
	if not (d.has("out") or d.has("sell") or d.has("idea")):
		return 0
	return 1 + level / 3


func level_mult(level: int) -> float:
	return 1.0 + 0.25 * (level - 1)


## Specialisations a building type can choose from.
func specs_for(type: String) -> Array:
	var d: Dictionary = building[type]
	if d.cat == "work":
		return []                          # there is only one of each, they are special enough
	var kinds := [type, d.cat]
	if d.has("homes"):
		kinds.append("home")
	if d.has("fun"):
		kinds.append("fun")
	if d.has("out") and goods[good_index[d.out.keys()[0]]].cat == "product":
		kinds.append("product")
	return specs.filter(func(sp: Dictionary) -> bool: return sp["for"].any(func(k: String) -> bool: return kinds.has(k)))


## Level at which the choice opens, and the one that makes a master of it.
func spec_level(type: String) -> int:
	return 3 if max_level(type) <= 5 else 5


func spec_master(type: String) -> int:
	return 5 if max_level(type) <= 5 else 9


func beds(type: String, level: int) -> int:
	var d: Dictionary = building[type]
	return int(d.homes[clampi(level, 1, d.homes.size()) - 1]) if d.has("homes") else 0


## Bloom level of the town that a stage of a great work waits for, 0 for everything else.
func stage_level(type: String, stage: int) -> int:
	var at: Array = building[type].get("at", [])
	return int(at[stage - 1]) if stage >= 1 and stage <= at.size() else 0


## Plot of a building that has only one place in the world: [x, z, quarter turns], empty for all others.
func spot(type: String) -> Array:
	return building[type].get("spot", [])


func tier(type: String, level: int) -> int:
	if building[type].has("steps"):
		return clampi(level, 1, 3)
	if max_level(type) <= 5:
		return 1 if level <= 1 else (2 if level <= 3 else 3)
	return 1 if level < 4 else (2 if level < 8 else 3)


func limit(type: String, city_level: int) -> int:
	var n := 0
	for l: Array in building[type].limits:
		if city_level >= int(l[0]):
			n = int(l[1])
	return n


func unlock_level(type: String) -> int:
	return int(building[type].limits[0][0])


func next_limit_level(type: String, city_level: int) -> int:
	for l: Array in building[type].limits:
		if city_level < int(l[0]):
			return int(l[0])
	return -1


## Seeds-equivalent of a price list.
func worth(c: Dictionary) -> float:
	var v := 0.0
	for k: String in c:
		if k == "seeds":
			v += c[k]
		elif good_index.has(k):
			v += float(goods[good_index[k]].value) * c[k]
	return v


func nice(v: float) -> float:
	if v < 100.0:
		return roundf(v / 5.0) * 5.0
	var m := pow(10.0, floorf(log(v) / log(10.0)) - 1.0)
	return roundf(v / m) * m


func xp_need(level: int) -> float:
	return float(XP_NEED[level]) if level < XP_NEED.size() else nice(50000.0 * pow(1.08, level - XP_NEED.size() + 1))
