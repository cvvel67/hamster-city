class_name CityGrid
extends RefCounted
## Occupancy of the diorama: who stands where, what may be built, how paws get around.

var map: WorldMap
var s: CityState
const GATE := 1 << 28               # ids of district gates start here

var net: PathNet                    # knows whether a spot stands in everybody's way
var used := {}                      # tile index -> building id, or -decor id
var lanes := {}                     # tiles that lead through a gate
var harbor_pos := Vector2i(-1, -1)


func _init(state: CityState) -> void:
	map = WorldMap.get_map()
	s = state
	rebuild()


func rebuild() -> void:
	used.clear()
	for b in s.buildings:
		mark(b.rect(), b.id)
	for d in s.decor:
		mark(decor_rect(d), -int(d.id))
	lanes.clear()
	for r: String in s.districts:
		# posts stand in the way like walls, the lane between them is open to everybody
		var id := gate_id(self, r)
		mark(Districts.plot(s.districts[r]), id)
		for t in Districts.lane(s.districts[r]):
			used[map.idx(t)] = -id
			lanes[map.idx(t)] = r


static func gate_id(g: CityGrid, region: String) -> int:
	for i in g.map.regions.size():
		if g.map.regions[i].id == region:
			return GATE + i
	return GATE + g.map.regions.size()


static func decor_rect(d: Dictionary) -> Rect2i:
	var n := int(Defs.decor_of[d.type].size)
	return Rect2i(d.pos, Vector2i(n, n))


func mark(r: Rect2i, id: int) -> void:
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			used[z * map.size + x] = id


func unmark(r: Rect2i) -> void:
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			used.erase(z * map.size + x)


func at(t: Vector2i) -> int:
	return used.get(map.idx(t), 0) if map.inside(t) else 0


func region_id(t: Vector2i) -> String:
	var r := map.region_at(t)
	return "" if r == 255 else map.regions[r].id


## Empty string when allowed, otherwise the reason key.
func check(r: Rect2i, region := "", ignore := 0) -> String:
	var lv := -1
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var t := Vector2i(x, z)
			if not map.inside(t) or not s.regions.has(region_id(t)):
				return "locked"
			var u := at(t)
			if u != 0 and absi(u) != absi(ignore):
				return "taken"
			if not map.has_flag(t, WorldMap.BUILD):
				return "terrain"
			if lv >= 0 and map.level_at(t) != lv:
				return "slope"
			lv = map.level_at(t)
	if region != "" and region_id(r.position + r.size / 2) != region:
		return "region"
	return ""


## The same for a house, which also has to leave a way for everybody.
func check_house(r: Rect2i, region := "", ignore := 0) -> String:
	var why := check(r, region, ignore)
	return "way" if why == "" and net and net.severs(net.tiles_of(r), self, ignore) else why


## Nearest valid spot around a tile, spiralling outwards.
func find_spot(size: int, around: Vector2i, region := "", margin := 1, max_r := 26) -> Vector2i:
	for r in max_r:
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var p := around + Vector2i(dx, dz)
				if check(Rect2i(p, Vector2i(size, size)), region) != "":
					continue
				if margin > 0 and not roomy(Rect2i(p, Vector2i(size, size)).grow(margin)):
					continue
				if check_house(Rect2i(p, Vector2i(size, size)), region) != "":
					continue
				return p
	return find_spot(size, around, region, 0, max_r) if margin > 0 else Vector2i(-1, -1)


func roomy(r: Rect2i) -> bool:
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if at(Vector2i(x, z)) != 0:
				return false
	return true


## Gap between two footprints in tiles.
static func gap(a: Rect2i, b: Rect2i) -> int:
	var dx := maxi(maxi(a.position.x - b.end.x, b.position.x - a.end.x), 0)
	var dz := maxi(maxi(a.position.y - b.end.y, b.position.y - a.end.y), 0)
	return maxi(dx, dz)
