class_name Sight
extends RefCounted
## Tells how freely a spot on the ground can be seen from the camera side. Rays walk over the tiles
## towards the player and are stopped by the real height of houses, decorations, plants and slopes.

const STEP := 0.6
const FEET := [[-0.8, 0.35], [0.0, 0.35], [0.8, 0.35], [-0.7, 1.0], [0.0, 1.05], [0.7, 1.0]]

var view: CityView
var _tops := {}


func _init(v: CityView) -> void:
	view = v


## Height of whatever stands on a tile, 0 on open ground.
func top(t: Vector2i) -> float:
	var m := view.world.map
	var owner := view.city.grid.at(t)
	if owner > 0 and view.city.by_id.has(owner):
		var b: Building = view.city.by_id[owner]
		if b.phase != Building.Phase.READY and b.level == 0:
			return 2.4
		return _of("b|%s|%d" % [b.type, Defs.tier(b.type, b.level)], func() -> Mesh: return BuildingLayer.tier_mesh(b.type, Defs.tier(b.type, b.level)))
	if owner < 0:
		var d := view.city.decor_by_id(-owner)
		if not d.is_empty():
			var mesh := Models.mesh("decor", d.type)
			var box := mesh.get_aabb().size
			# posts and poles hide next to nothing
			return box.y if minf(box.x, box.z) > 0.55 else 0.0
	var i := m.idx(t)
	if m.reserved.has(i):
		return 2.4
	if view.city.net.solid.has(i) and not view.city.s.cleared.has(i):
		var pr: Dictionary = view.city.net.solid[i]
		if String(pr.key).get_slice(":", 0) == "tallgrass":
			return 0.0
		return _of("p|" + pr.key, func() -> Mesh: return Models.mesh(String(pr.key).get_slice(":", 0), String(pr.key).get_slice(":", 1) if ":" in String(pr.key) else "")) * float(pr.scale)
	return 0.0


func _of(key: String, get_mesh: Callable) -> float:
	if not _tops.has(key):
		var mesh: Mesh = get_mesh.call()
		_tops[key] = mesh.get_aabb().end.y if mesh else 0.0
	return _tops[key]


## 0 = everything can be seen, 1 = nothing.
func hidden(p: Vector3, yaw: float, pitch: float, reach := 9.0) -> float:
	var m := view.world.map
	var way := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(way.y, -way.x)
	var rise := tan(pitch)
	var bad := 0
	for f: Array in FEET:
		var o := Vector2(p.x, p.z) + side * float(f[0])
		var k := 0.9
		while k < reach:
			var t := Vector2i(o + way * k)
			if m.inside(t) and m.height_of(t) + top(t) > p.y + float(f[1]) + k * rise:
				bad += 1
				break
			k += STEP
	return bad / float(FEET.size())


## The turn of the camera (relative to the present one) from which a spot is seen best.
func turn(p: Vector3, yaw: float, pitch: float, reach := 8.0) -> float:
	var best := 0.0
	var score := INF
	for deg: float in [0.0, -18.0, 18.0, -36.0, 36.0, -54.0, 54.0, -75.0, 75.0, -100.0, 100.0]:
		var v := hidden(p, yaw + deg_to_rad(deg), pitch, reach) * 3.0 + absf(deg) / 90.0
		if v < score:
			score = v
			best = deg_to_rad(deg)
	return best
