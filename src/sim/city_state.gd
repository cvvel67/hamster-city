class_name CityState
extends RefCounted
## Everything that is saved. No logic beyond (de)serialisation.

const VERSION := 2

var name := ""
var created := 0.0
var last_seen := 0.0
var debt := 0.0                     # seconds of absence already rewarded by a clock that ran ahead
var clock := 0.0                    # simulated seconds since founding
var seeds := 120.0
var acorns := 0
var ideas := 0.0
var xp := 0.0
var level := 1
var stock: PackedFloat64Array
var modes: PackedInt32Array         # market: 0 auto, 1 keep, 2 sell out
var buildings: Array[Building] = []
var residents: Array[Resident] = []
var next_id := 1
var regions := {"polana": true}
var cleared := {}                   # tile index -> true
var paving := {}                    # tile index -> style
var plans: Array = []                # notes on the board: {kind, what, pos, rot, told}
var decor: Array[Dictionary] = []   # {id, type, pos, rot}
var research := {}
var goal := 0                       # index into Defs.goals
var ahead := {}                     # goals handed in before the present one: id -> true
var dreams := {}                    # goals after the last written one: {n, last, at}, see Progress
var stats := {}
var orders: Array = []
var boat := {}
var caravan := {}
var finds: Array = []               # sparkles on the ground: {tile, kind}
var treasures := {}
var sets_done := {}
var heroes := {}
var achieved := {}
var daily := {}
var chronicle: Array = []
var boost_left := 0.0
var boost_charge := 1.0
var arrival := 6.0
var find_timer := 90.0
var wish_timer := 240.0
var festyns := 0
var ribbons := {}
var balloon := {}
var wear_map := PackedByteArray()   # worn footpaths, one byte per tile
var weather := {}                   # {kind, left, last}
var album := {}                     # photographed moments: id -> {n, day, season, who}
var guests := {}                    # {now, left, met, free, last}, see Guests
var bonds := {}                     # pair -> minutes spent together, see Bonds
var friends := {}                   # pair -> {day, how, p, best, kid}
var coats := {}                     # {seen, wait, gap}, see Coats
var wardrobe := {}                  # clothes bought for the town
var feasts := {}                    # season -> {step, left, look, n, day, prices, tried}, see Feasts
var districts := {}                 # region -> {theme, pos, rot, stage, best, day}, see Districts
var toys := {}                      # wind-up helpers: id -> {level, on, turns, job, seen, done, day}, see Toys
var works := {}                     # {ride, drawn, found, patron, until, cargo}, see Works
var flags := {}                     # one-off things already shown
var rng_state := 0


func _init() -> void:
	stock.resize(Defs.goods.size())
	modes.resize(Defs.goods.size())


const FIRST_CHAIN := ["wind", "home1", "field1", "twigs1", "market1", "home2", "sold1", "mill1", "field_up", "bakery1", "quarry1", "buns1", "decor1", "hall2", "sawmill1", "store1", "pop8", "boot1", "fluff1", "wheel1", "grzadka", "thread1", "order1", "tailor1", "wish1", "jam1", "library1", "mill5", "hall3", "toys1", "staw", "clay1", "pop25", "bricks1", "treasure1", "harbor1", "skalniak", "cable1", "hall4", "lamps1", "theatre1", "sad", "pop50", "cakes1", "hall5", "klosz", "pralines1", "balloon1", "festyn1"]
const PLAIN := ["name", "created", "last_seen", "debt", "clock", "seeds", "acorns", "ideas", "xp", "level", "next_id", "regions", "cleared", "paving", "decor", "research", "goal", "ahead", "dreams", "stats", "orders", "boat", "caravan", "finds", "treasures", "sets_done", "heroes", "achieved", "daily", "chronicle", "boost_left", "boost_charge", "arrival", "find_timer", "wish_timer", "festyns", "ribbons", "balloon", "wear_map", "weather", "album", "guests", "bonds", "friends", "coats", "wardrobe", "feasts", "works", "toys", "districts", "plans", "flags", "rng_state"]


func to_dict() -> Dictionary:
	var d := {version = VERSION}
	for k: String in PLAIN:
		d[k] = get(k)
	d.goal_id = Defs.goals[goal].id if goal < Defs.goals.size() else ""
	d.goal_last = Defs.goals[goal - 1].id if goal > 0 else ""
	var st := {}
	var md := {}
	for i in Defs.goods.size():
		st[Defs.goods[i].id] = stock[i]
		md[Defs.goods[i].id] = modes[i]
	d.stock = st
	d.modes = md
	d.buildings = buildings.map(func(b: Building) -> Dictionary: return b.to_dict())
	d.residents = residents.map(func(r: Resident) -> Dictionary: return r.to_dict())
	return d


static func from_dict(d: Dictionary) -> CityState:
	var s := CityState.new()
	for k: String in PLAIN:
		if d.has(k):
			if k == "decor":
				s.decor.assign(d[k])
			else:
				s.set(k, d[k])
	s._find_goal(d)
	for i in Defs.goods.size():
		var id: String = Defs.goods[i].id
		s.stock[i] = maxf(float(d.get("stock", {}).get(id, 0.0)), 0.0)
		s.modes[i] = int(d.get("modes", {}).get(id, 0))
	for b: Dictionary in d.get("buildings", []):
		if Defs.building.has(b.type):
			s.buildings.append(Building.from_dict(b))
	for r: Dictionary in d.get("residents", []):
		s.residents.append(Resident.from_dict(r))
	return s


## The chain of goals grows with the game, so a save remembers the goal by its name. The very first towns only
## knew its number.
func _find_goal(d: Dictionary) -> void:
	var id: String = d.get("goal_id", "")
	if int(d.get("version", 1)) < 2:
		id = FIRST_CHAIN[goal] if goal < FIRST_CHAIN.size() else ""
	if id == "mill5":
		id = "mill4"
	if id == "":                       # the end of the chain, which may have become longer since
		var last: String = d.get("goal_last", "festyn1")
		for i in Defs.goals.size():
			if Defs.goals[i].id == last:
				goal = i + 1
		return
	for i in Defs.goals.size():
		if Defs.goals[i].id == id:
			goal = i


func stat(k: String) -> float:
	return stats.get(k, 0.0)


func bump(k: String, n := 1.0) -> void:
	stats[k] = stats.get(k, 0.0) + n
