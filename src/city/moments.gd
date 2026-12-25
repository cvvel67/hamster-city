class_name Moments
extends Node3D
## Director of the street scenes and the town photographer. Now and then it looks for a free clearing
## near the camera, gathers a few hamsters and lets a scene play; a tap keeps it as a photograph.

signal note(kind: String, r: Resident)

const LIMIT := 2
const GROWN := ["band", "sunbath", "hat", "football", "campfire", "stargaze"]   # nothing for short legs
const PHOTO := 560
const RING: Array[Vector2i] = [Vector2i(-2, -1), Vector2i(-2, 0), Vector2i(-2, 1), Vector2i(2, -1), Vector2i(2, 0), Vector2i(2, 1), Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(0, 2), Vector2i(1, 2)]

static var folder := "user://album"

var view: CityView
var city: City
var live: Array[StreetScene] = []
var wait := 14.0
var held := false                     # nothing new begins while true
var rng := RandomNumberGenerator.new()
var _last := ""
var _busy := false
var _pools := {}


func setup(v: CityView) -> void:
	view = v
	city = v.city
	rng.randomize()


func _process(dt: float) -> void:
	if city == null or held:
		return
	wait -= dt
	if wait <= 0.0:
		wait = rng.randf_range(22.0, 42.0)
		if live.size() < LIMIT:
			start()


# --- casting ---------------------------------------------------------------------------------------

func possible(d: Dictionary) -> bool:
	if d.has("feast"):
		return false                   # danced on the square, when the player says so
	if city.s.level < int(d.level) or city.s.residents.size() < int(d.cast[1]) + 1:
		return false
	var hour := view.world.atmosphere.hour()
	var night := hour > 20.6 or hour < 4.6
	match String(d.when):
		"day":
			if hour < 6.2 or hour > 19.6:
				return false
		"night":
			if not night:
				return false
		"dusk":
			if hour < 17.5 or hour > 22.0:
				return false
	if d.has("season") and not (city.season in d.season):
		return false
	var sky := city.weather.kind()
	if d.has("sky"):
		return sky in d.sky
	return sky != "rain" or d.has("water")


## Picks a scene that fits the hour, the season and the sky; new ones come first.
func start(id := "", around := Vector3.INF) -> StreetScene:
	var pool := []
	for d: Dictionary in Defs.moments:
		if id == "" and possible(d) and not live.any(func(s: StreetScene) -> bool: return s.id == d.id):
			pool.append([d, float(d.weight) * (1.0 if city.s.album.has(d.id) else 2.5) * (0.15 if d.id == _last else 1.0)])
		elif d.id == id:
			pool.append([d, 1.0])
	for k in 4:
		if pool.is_empty():
			return null
		var sum := 0.0
		for e: Array in pool:
			sum += e[1]
		var x := rng.randf() * sum
		var hit: Array = pool[-1]
		for e: Array in pool:
			x -= e[1]
			if x <= 0.0:
				hit = e
				break
		pool.erase(hit)
		var sc := _open(hit[0], around)
		if sc:
			_last = sc.id
			return sc
	return null


## A scene that is not left to chance: the place and the cast are already known.
func stage(sc: StreetScene, spot: Vector3, cast: Array[Agent]) -> void:
	sc.moments = self
	sc.view = view
	sc.city = city
	sc.crowd = view.crowd
	sc.fx = view.fx
	sc.at = spot
	sc.room = -1
	sc.cast = cast
	add_child(sc)
	live.append(sc)
	sc.open()


func _open(d: Dictionary, around: Vector3) -> StreetScene:
	var focus := around if around != Vector3.INF else view.rig.focus
	if around == Vector3.INF and view.rig.dist > 62.0:
		focus = view.buildings.center_of(city.first("town_hall"))
	var room := int(d.get("r", 1))
	var spot := water(float(d.water), focus) if d.has("water") else clearing(room, focus, 14.0)
	if spot == Vector3.INF and not d.has("water"):
		spot = clearing(room, focus, 24.0)
	if spot == Vector3.INF:
		return null
	var sc := Scenes.make(d.id)
	sc.id = d.id
	sc.moments = self
	sc.view = view
	sc.city = city
	sc.crowd = view.crowd
	sc.fx = view.fx
	sc.at = spot
	sc.room = room if not d.has("water") else -1
	sc.cast = _cast(rng.randi_range(int(d.cast[0]), int(d.cast[1])), int(d.cast[0]), spot, String(d.when) != "day", not (d.id in GROWN))
	if sc.cast.size() < int(d.cast[0]):
		sc.free()
		return null
	add_child(sc)
	live.append(sc)
	sc.open()
	return sc


func _cast(n: int, least: int, at: Vector3, late: bool, small := true) -> Array[Agent]:
	var pool := []
	for a in view.crowd.agents:
		if a.rid == 0 or a.scene != null or (a.hidden and (not late or a.kid)) or a.pose or (a.kid and not small):
			continue
		var r := city.pop.by_id(a.rid)
		if r == null:
			continue
		var d := a.pos.distance_to(at)
		if d < 30.0:
			pool.append([d + (8.0 if a.plan in ["work", "haul"] else 0.0) + (5.0 if a.hidden else 0.0) + rng.randf() * 5.0, a])
	pool.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	# stairs and hedges make some neighbours far away: ask the paths, but only for the closest few
	var goal := city.net.near(Vector2(at.x, at.z))
	var near := []
	for e: Array in pool.slice(0, n * 2 + 4):
		var a: Agent = e[1]
		var way := city.net.cost(city.net.near(Vector2(a.pos.x, a.pos.z)), goal)
		if way < 24.0:
			near.append([way + float(e[0]) * 0.3, a])
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	# whoever comes first brings friends and little ones along
	if near.size() > 1:
		var lead: Agent = near[0][1]
		for e: Array in near.slice(1):
			var o: Agent = e[1]
			if city.bonds.are(lead.rid, o.rid) or (o.kid and city.pop.by_id(o.rid).carers.has(lead.rid)):
				e[0] -= 14.0
		near[0][0] = -100.0
		near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var out: Array[Agent] = []
	if near.size() >= least:
		for e: Array in near.slice(0, n):
			out.append(e[1])
	return out


func closed(sc: StreetScene) -> void:
	live.erase(sc)
	wait = maxf(wait, 8.0)


## The player has built something: scenes in the way make room.
func make_room() -> void:
	for sc: StreetScene in live.duplicate():
		if sc.room >= 0 and not open_ground(Vector2i(int(sc.at.x), int(sc.at.z)), sc.room):
			sc.stop()


func clear() -> void:
	for sc: StreetScene in live.duplicate():
		sc.stop()


# --- places ------------------------------------------------------------------------------------------

func open_tile(p: Vector2i, h: int) -> bool:
	var m := view.world.map
	return m.inside(p) and m.has_flag(p, WorldMap.WALK) and m.level_at(p) == h and city.grid.at(p) == 0 and not city.net.thick.has(m.idx(p))


## The inner nine tiles have to be free; a wide scene also wants most of the ring around them.
func open_ground(c: Vector2i, r: int) -> bool:
	var m := view.world.map
	if not m.inside(c) or not city.s.regions.has(city.grid.region_id(c)):
		return false
	var h := m.level_at(c)
	for z in range(-mini(r, 1), mini(r, 1) + 1):
		for x in range(-mini(r, 1), mini(r, 1) + 1):
			if not open_tile(c + Vector2i(x, z), h):
				return false
	if r > 1:
		var free := 0
		for k: Vector2i in RING:
			if open_tile(c + k, h):
				free += 1
		return free >= 7
	return true


## Flowers and tufts are no obstacle, but an open lawn looks better.
func plants(c: Vector2i) -> int:
	var n := 0
	for z in range(-1, 2):
		for x in range(-1, 2):
			var i := view.world.map.idx(c + Vector2i(x, z))
			if city.net.solid.has(i) and not city.s.cleared.has(i):
				n += 1
	return n


## A free patch of grass close to where the player is looking.
func clearing(r: int, focus: Vector3, reach: float) -> Vector3:
	var best := Vector3.INF
	var top := INF
	for i in 220:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * reach
		var c := Vector2i(int(focus.x + cos(a) * d), int(focus.z + sin(a) * d))
		if d > top or not open_ground(c, r):
			continue
		var p := Vector3(c.x + 0.5, view.world.map.height_of(c), c.y + 0.5)
		var crowded := live.any(func(s: StreetScene) -> bool: return s.at.distance_to(p) < 5.0) or (view.visitors and view.visitors.near(p, 4.0))
		var score := d + rng.randf() * 4.0 + city.s.wear_map[view.world.map.idx(c)] * 0.02 + plants(c) * 1.4
		if score >= top or crowded:
			continue
		score += view.sight.hidden(p, view.rig.yaw, 0.66) * 14.0
		if score < top:
			top = score
			best = p
	return best


## The middle of open water of at least the given radius, away from the pier.
func water(r: float, focus: Vector3) -> Vector3:
	var m := view.world.map
	var key := "%s|%d" % [r, city.s.regions.size()]
	if not _pools.has(key):
		var out := []
		for z in range(3, m.size - 3):
			for x in range(3, m.size - 3):
				if not m.has_flag(Vector2i(x, z), WorldMap.WATER) or Rect2i(WorldMap.HARBOR).grow(4).has_point(Vector2i(x, z)):
					continue
				var ok := true
				for k in 16:
					var q := Vector2(x + 0.5, z + 0.5) + Vector2.from_angle(k * TAU / 16.0) * r
					if not m.has_flag(Vector2i(q), WorldMap.WATER):
						ok = false
						break
				if ok:
					out.append(Vector3(x + 0.5, m.water_y, z + 0.5))
		_pools[key] = out
	var best := Vector3.INF
	var top := 24.0
	for p: Vector3 in _pools[key]:
		var d := p.distance_to(focus) + rng.randf() * 2.0
		if d < top and _shore(p) != Vector3.INF:
			top = d
			best = p
	return best


## Closest dry tile from which the water can be reached.
func _shore(p: Vector3) -> Vector3:
	var i := city.net.near(Vector2(p.x, p.z))
	if i < 0:
		return Vector3.INF
	var q := city.net.star.get_point_position(i)
	if q.distance_to(Vector2(p.x, p.z)) > 6.5 or not city.s.regions.has(city.grid.region_id(Vector2i(q))):
		return Vector3.INF
	return Vector3(q.x, view.world.map.ground(q), q.y)


# --- photographs ----------------------------------------------------------------------------------------

func pick(screen: Vector2, reach := 120.0) -> StreetScene:
	var best: StreetScene = null
	var cam := view.rig.cam
	for sc in live:
		if not sc.pretty() or cam.is_position_behind(sc.subject()):
			continue
		var d := cam.unproject_position(sc.subject() + Vector3(0, sc.eye, 0)).distance_to(screen)
		if d < reach:
			reach = d
			best = sc
	return best


static func file_of(c: City, id: String) -> String:
	return "%s/%d_%s.jpg" % [folder, int(c.s.created), id]


## Takes a real picture of the town from the best side and files it in the album.
func shoot(sc: StreetScene) -> void:
	if sc.snapped or _busy:
		return
	_busy = true
	sc.snapped = true
	sc.touched()
	# the scene may end while the picture is developing
	var id := sc.id
	var who := sc.names()
	var quiet := sc.quiet
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		img = await photo(sc)
	if img:
		DirAccess.make_dir_recursive_absolute(folder)
		img.save_jpg(file_of(city, id), 0.88)
	_busy = false
	city.stories.snap(id, who, quiet)


## After dark the photographer brings a lamp.
func photo(sc: StreetScene) -> Image:
	var dark := view.world.atmosphere.night_amount > 0.35
	if dark:
		var p := sc.subject()
		view.buildings.show_fire("flash", [Vector2(p.x, p.z), sc.wide * 2.0, 0.85, sc.at.y])
	var img := await _picture(sc)
	if dark:
		view.buildings.hide_fire("flash")
	return img


func _picture(sc: StreetScene) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(PHOTO, PHOTO)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.2
	cam.far = 160.0
	vp.add_child(cam)
	add_child(vp)
	var aim := sc.subject() + Vector3(0, sc.eye, 0)
	cam.look_at_from_position(aim + _angle(sc, aim), aim)
	cam.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img


## Looks for a side from which no roof hides the scene.
func _angle(sc: StreetScene, aim: Vector3) -> Vector3:
	var far := sc.wide * 0.94 / tan(deg_to_rad(17.0)) + 0.8
	var best := Vector3.ZERO
	var top := INF
	for pitch: float in [36.0, 45.0, 56.0]:
		for turn: float in [0.0, 24.0, -24.0, 48.0, -48.0, 75.0, -75.0]:
			var yaw := view.rig.yaw + deg_to_rad(turn)
			var p := deg_to_rad(pitch)
			var o := Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * far
			var bad := absf(turn) * 0.01 + (pitch - 36.0) * 0.03
			for k in range(1, 14):
				var q := aim + o * (k / 13.0)
				var tile := Vector2i(int(q.x), int(q.z))
				var owner := city.grid.at(tile)
				if owner != 0 and city.by_id.has(owner):
					var b: Building = city.by_id[owner]
					if q.y - view.world.map.height_of(tile) < b.size() * 1.25 + 0.3:
						bad += 1.0
				elif q.y < view.world.map.height_of(tile) + 0.1:
					bad += 2.0
				elif q.y - view.world.map.height_of(tile) < 1.5 and (view.world.map.reserved.has(view.world.map.idx(tile)) or city.net.thick.has(view.world.map.idx(tile))):
					bad += 1.0
			if bad < top:
				top = bad
				best = o
	return best
