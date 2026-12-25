class_name PathNet
extends RefCounted
## Walkable graph of the diorama. Worn and paved tiles are cheaper, so busy routes attract more paws.

const PAVED := 0.55
const GATEWAY := 0.4                # everybody likes to walk through a gate
const HOP := 5.0                    # cost of a cableway ride
const THICKET := 20.0               # everybody walks around a bush, and squeezes past it only where houses leave no other way
const POCKET := 10                  # a corner of so many tiles may be lost between houses, more may not
const BIG := ["bushes", "rocks", "succulents", "exotics", "crops", "sunflower", "reeds", "shrooms"]   # what stands in the way

var map: WorldMap
var star := AStar2D.new()
var later := AStar2D.new()          # the same ground once every land is open and every kept plot is taken
var solid := {}                     # tile -> wild plant record; the small ones hardly bother anybody
var thick := {}                     # tiles with a bush or a boulder
var _cables: Array[Vector2i] = []   # rides between towers: they carry goods but do not replace a path
var _pockets: Array[int] = []       # corners nobody can reach
var _later_pockets: Array[int] = []
var _plots: Array[Rect2i] = []      # where the harbour and the station will stand one day
var _kept := {}                     # tile -> number of its plot
var _seen := 0                      # what stood where when the ways were last worked out


func _init() -> void:
	map = WorldMap.get_map()
	_lay(star)
	_lay(later)
	for d: Dictionary in Defs.buildings:
		if d.has("spot"):
			_plots.append(Rect2i(int(d.spot[0]), int(d.spot[1]), int(d.size), int(d.size)))
			for i in tiles_of(_plots.back()):
				_kept[i] = _plots.size() - 1


func _lay(st: AStar2D) -> void:
	var n := map.size
	st.reserve_space(6000)
	for z in n:
		for x in n:
			var i := z * n + x
			if map.flags[i] & (WorldMap.WALK | WorldMap.BUILD):
				st.add_point(i, Vector2(x + 0.5, z + 0.5), 1.0)
	for z in n - 1:
		for x in range(1, n - 1):
			var i := z * n + x
			if not st.has_point(i):
				continue
			var lv := map.level[i]
			var e := st.has_point(i + 1) and map.level[i + 1] == lv
			var d := st.has_point(i + n) and map.level[i + n] == lv
			var w := st.has_point(i - 1) and map.level[i - 1] == lv
			if e:
				st.connect_points(i, i + 1)
			if d:
				st.connect_points(i, i + n)
			if e and d and st.has_point(i + n + 1) and map.level[i + n + 1] == lv:
				st.connect_points(i, i + n + 1)
			if w and d and st.has_point(i + n - 1) and map.level[i + n - 1] == lv:
				st.connect_points(i, i + n - 1)
	for l in map.links:
		var a := map.idx(l.a)
		var b := map.idx(l.b)
		for t: Vector2i in [l.a, l.b]:
			if not st.has_point(map.idx(t)):
				st.add_point(map.idx(t), Vector2(t) + Vector2(0.5, 0.5))
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
					var j := map.idx(t + o)
					if st.has_point(j) and map.level[j] == map.level_at(t):
						st.connect_points(map.idx(t), j)
		st.connect_points(a, b)


## Applies occupancy, closed regions and trail weights.
func sync(grid: CityGrid, wear: PackedByteArray) -> void:
	thick.clear()
	for i in star.get_point_ids():
		var r := map.region[i]
		star.set_point_disabled(i, r == 255 or not grid.s.regions.has(map.regions[r].id) or int(grid.used.get(i, 0)) > 0)
		if solid.has(i) and not grid.s.cleared.has(i) and String(solid[i].key).get_slice(":", 0) in BIG:
			thick[i] = true
		star.set_point_weight_scale(i, weight(grid, wear, i))
	var now := _sign(grid)
	if now != _seen:
		_seen = now
		_pockets = _corners(star)
		for i in later.get_point_ids():
			later.set_point_disabled(i, map.region[i] == 255 or int(grid.used.get(i, 0)) > 0 or _kept.has(i))
		_later_pockets = _corners(later)
		for i in _later_pockets:
			later.set_point_disabled(i, true)
	for i in _pockets:
		star.set_point_disabled(i, true)     # no door opens there and nobody is sent there


func _sign(grid: CityGrid) -> int:
	return hash([grid.used.hash(), grid.s.regions.hash()])


func _corners(st: AStar2D) -> Array[int]:
	var out: Array[int] = []
	var big := {}
	for i in st.get_point_ids():
		if not st.is_point_disabled(i) and not big.has(i):
			out.append_array(_pocket(st, i, big))
	return out


## All tiles that hang together with `i` when they are but a few, otherwise nothing. `big` remembers what is part of the town.
func _pocket(st: AStar2D, i: int, big: Dictionary) -> Array[int]:
	var list: Array[int] = [i]
	var seen := {i: true}
	var wide := big.has(i)
	var k := 0
	while k < list.size() and not wide:
		for j in st.get_point_connections(list[k]):
			if st.is_point_disabled(j) or seen.has(j):
				continue
			seen[j] = true
			list.append(j)
			wide = wide or big.has(j) or list.size() > POCKET
		k += 1
	if not wide:
		return list
	big.merge(seen)
	return []


## Free tiles around the given ones.
func rim(st: AStar2D, tiles: Array[int]) -> Array[int]:
	var out: Array[int] = []
	var n := map.size
	for i in tiles:
		for j: int in [i - n - 1, i - n, i - n + 1, i - 1, i + 1, i + n - 1, i + n, i + n + 1]:
			if st.has_point(j) and not st.is_point_disabled(j) and not tiles.has(j) and not out.has(j):
				out.append(j)
	return out


func tiles_of(r: Rect2i) -> Array[int]:
	var out: Array[int] = []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			out.append(z * map.size + x)
	return out


## Would walls on these tiles close the only way to a part of the town, to a land still under clouds, or to somebody's door?
## `skip` is what the player is carrying: its old place counts as free. `door` is false for walls without one.
func severs(tiles: Array[int], grid: CityGrid, skip := 0, door := true) -> bool:
	if _sign(grid) != _seen:
		sync(grid, grid.s.wear_map)
	if _cuts(later, _later_pockets, tiles, grid, skip, door):
		return true
	if grid.s.regions.size() >= map.regions.size():
		return false
	for c in _cables:
		star.disconnect_points(c.x, c.y)
	var bad := _cuts(star, _pockets, tiles, grid, skip, door)
	for c in _cables:
		star.connect_points(c.x, c.y)
	return bad


func _cuts(st: AStar2D, pockets: Array[int], tiles: Array[int], grid: CityGrid, skip: int, door: bool) -> bool:
	var lifted: Array[int] = []
	if skip > 0:
		for i: int in grid.used:
			if grid.used[i] == skip and st.has_point(i) and st.is_point_disabled(i):
				lifted.append(i)
	for i in lifted + pockets:
		st.set_point_disabled(i, false)
	var under: Array[int] = []
	for i in tiles:
		if st.has_point(i) and not st.is_point_disabled(i):
			under.append(i)
	var bad := _parts(st, tiles, under, grid, skip, door)
	for i in under:
		st.set_point_disabled(i, false)
	for i in lifted + pockets:
		st.set_point_disabled(i, true)
	return bad


func _parts(st: AStar2D, tiles: Array[int], under: Array[int], grid: CityGrid, skip: int, door: bool) -> bool:
	for i in under:
		st.set_point_disabled(i, true)
	var big := {}
	var lost := {}                      # tiles in corners that would be closed off
	var ends: Array[int] = []           # one tile of everything larger that touches the walls
	for i in rim(st, tiles):
		if not big.has(i) and _leads_out(st, i, big, lost):
			ends.append(i)
	if ends.is_empty():
		return door
	var apart: Array[int] = [ends[0]]
	for i in ends.slice(1):
		if apart.any(func(o: int) -> bool: return not st.get_id_path(o, i).is_empty()):
			continue
		for j in under:
			st.set_point_disabled(j, false)
		var before := apart.any(func(o: int) -> bool: return not st.get_id_path(o, i).is_empty())
		for j in under:
			st.set_point_disabled(j, true)
		if before:
			return true
		apart.append(i)
	# whoever lives next to the new walls or to a lost corner still needs a way in, and so will the harbour
	var beside := {}
	var plots := {}
	var n := map.size
	for i: int in tiles + lost.keys():
		for j: int in [i - n - 1, i - n, i - n + 1, i - 1, i + 1, i + n - 1, i + n, i + n + 1]:
			var id := int(grid.used.get(j, 0))
			if id > 0 and id != skip and id < CityGrid.GATE:
				beside[id] = true
			elif _kept.has(j) and not tiles.has(j):
				plots[_kept[j]] = true
	var homes: Array[Rect2i] = []
	for b in grid.s.buildings:
		if beside.has(b.id):
			homes.append(b.rect())
	for k: int in plots:
		homes.append(_plots[k])
	for r in homes:
		var own := tiles_of(r)
		if rim(st, own).any(func(i: int) -> bool: return _leads_out(st, i, big, lost)):
			continue
		# nobody is to blame for a door that was shut already
		var big_ := {}
		var lost_ := {}
		for j in under:
			st.set_point_disabled(j, false)
		var had := rim(st, own).any(func(i: int) -> bool: return _leads_out(st, i, big_, lost_))
		for j in under:
			st.set_point_disabled(j, true)
		if had:
			return true
	return false


func _leads_out(st: AStar2D, i: int, big: Dictionary, lost: Dictionary) -> bool:
	if lost.has(i):
		return false
	for j in _pocket(st, i, big):
		lost[j] = true
	return not lost.has(i)


## Open ground where somebody can stand: no house, no bush, no lost corner.
func vacant(i: int) -> bool:
	return star.has_point(i) and not star.is_point_disabled(i) and not thick.has(i)


func weight(grid: CityGrid, wear: PackedByteArray, i: int) -> float:
	if grid.s.paving.has(i):
		return PAVED
	if grid.lanes.has(i):
		return GATEWAY
	if int(grid.used.get(i, 0)) < 0:
		return 2.5
	if thick.has(i):
		return THICKET
	if solid.has(i) and not grid.s.cleared.has(i):
		return 3.0
	return 1.0 - 0.28 * wear[i] / 255.0 if wear.size() > i else 1.0


func set_towers(tiles: Array[int]) -> void:
	for c in _cables:
		star.disconnect_points(c.x, c.y)
	_cables.clear()
	for i in tiles.size():
		for j in range(i + 1, tiles.size()):
			if tiles[i] != tiles[j] and not star.are_points_connected(tiles[i], tiles[j]):
				star.connect_points(tiles[i], tiles[j])
				_cables.append(Vector2i(tiles[i], tiles[j]))


## Free tile next to a footprint, preferring its front.
func door_of(r: Rect2i, rot: int) -> int:
	var c := Vector2(r.position) + Vector2(r.size) * 0.5
	var f := Vector2(0, 1).rotated(-rot * PI * 0.5)
	var best := -1
	var score := INF
	var g := r.grow(1)
	for z in range(g.position.y, g.end.y):
		for x in range(g.position.x, g.end.x):
			if r.has_point(Vector2i(x, z)):
				continue
			var i := z * map.size + x
			if not star.has_point(i) or star.is_point_disabled(i):
				continue
			var p := Vector2(x + 0.5, z + 0.5) - c
			var sc := p.length() * 0.3 - p.normalized().dot(f) * 3.0 + (9.0 if thick.has(i) else 0.0)
			if sc < score:
				score = sc
				best = i
	return best


func near(p: Vector2) -> int:
	var i := star.get_closest_point(p)
	if not thick.has(i):
		return i
	var best := i
	var far := INF
	for j in star.get_point_connections(i):
		var d := star.get_point_position(j).distance_squared_to(p)
		if d < far and vacant(j):
			far = d
			best = j
	return best


func path(a: int, b: int) -> PackedVector2Array:
	if a < 0 or b < 0:
		return PackedVector2Array()
	return star.get_point_path(a, b)


## Travel cost between two tiles, INF when unreachable.
func cost(a: int, b: int) -> float:
	if a < 0 or b < 0:
		return INF
	if a == b:
		return 0.0
	var ids := star.get_id_path(a, b)
	if ids.is_empty():
		return INF
	var c := 0.0
	for k in range(1, ids.size()):
		c += star.get_point_position(ids[k - 1]).distance_to(star.get_point_position(ids[k])) * (1.0 if solid.has(ids[k]) else star.get_point_weight_scale(ids[k]))
	return c
