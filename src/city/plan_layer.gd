class_name PlanLayer
extends Node3D
## Plots marked out for buildings that hang on the board: four pegs, a red thread and the drawing of a house.

var view: CityView
var city: City
var _plots: Array = []               # [Node3D, Rect2i, type]


func setup(v: CityView) -> void:
	view = v
	city = v.city
	sync()


func sync() -> void:
	for e: Array in _plots:
		e[0].queue_free()
	_plots.clear()
	for p: Dictionary in city.s.plans:
		if p.kind != "build" or p.pos.x < 0:
			continue
		var n := int(Defs.building[p.what].size)
		var c := Vector2(p.pos) + Vector2.ONE * n * 0.5
		var o := Node3D.new()
		o.position = Vector3(c.x, view.world.map.height_of(p.pos + Vector2i.ONE * (n / 2)), c.y)
		o.add_child(Models.instance("scaffold", "plan%d" % n))
		var d := Models.instance("scaffold", "drawing")
		d.rotation.y = PI * 0.25           # towards the viewer, whichever way the house will face
		o.add_child(d)
		add_child(o)
		_plots.append([o, Rect2i(p.pos, Vector2i.ONE * n), p.what])


## Type of the marked-out building under the finger, "" if there is none.
func pick(cam: Camera3D, screen: Vector2) -> String:
	for e: Array in _plots:
		var n: float = e[1].size.x
		if BuildingLayer.ray_box(e[0].global_transform, AABB(Vector3(-n * 0.5, 0, -n * 0.5), Vector3(n, 0.9, n)), cam.project_ray_origin(screen), cam.project_ray_normal(screen)) < INF:
			return e[2]
	return ""
