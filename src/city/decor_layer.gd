class_name DecorLayer
extends Node3D
## Player decorations, one MultiMesh per type.

var city: City
var world: World
var items := {}                       # decor id -> [type, Transform3D]
var hidden := 0                       # item lifted for moving
var statues: StatueLayer
var _sets := {}
var _low := 0.0                       # lower things cast no shadow


func setup(c: City, w: World) -> void:
	city = c
	world = w
	statues = StatueLayer.new()
	add_child(statues)
	statues.setup(c, self)
	sync()


func set_quality(q: int) -> void:
	_low = [0.9, 0.4, 0.0][q]
	for t: String in _sets:
		_shade(_sets[t])


func _shade(mi: MultiMeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mi.multimesh.mesh.get_aabb().size.y > _low else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func xform(type: String, pos: Vector2i, rot: int) -> Transform3D:
	var n := int(Defs.decor_of[type].size)
	var c := Vector2(pos) + Vector2.ONE * n * 0.5
	return Transform3D(Basis(Vector3.UP, rot * PI * 0.5), Vector3(c.x, world.map.height_of(pos), c.y))


func sync() -> void:
	var by := {}
	items.clear()
	for d in city.s.decor:
		if int(d.id) == hidden:
			continue
		var x := xform(d.type, d.pos, int(d.rot))
		items[int(d.id)] = [d.type, x]
		by.get_or_add(d.type, []).append(x)
	for t: String in _sets:
		_sets[t].visible = by.has(t)
	for t: String in by:
		var list: Array = by[t]
		if not _sets.has(t):
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = MultiMesh.new()
			mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mi.multimesh.mesh = Models.mesh("decor", t)
			mi.material_override = Models.world_mat
			_shade(mi)
			add_child(mi)
			_sets[t] = mi
		var mm: MultiMesh = _sets[t].multimesh
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
	statues.sync()


## How far away the last pick was.
var hit := INF


func pick(cam: Camera3D, screen: Vector2) -> int:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var best := 0
	var near := INF
	for id: int in items:
		var box := Models.mesh("decor", items[id][0]).get_aabb().grow(0.1)
		if items[id][0] == Statues.TYPE:
			box.size.y += 1.3             # somebody stands on it
		var far := BuildingLayer.ray_box(items[id][1], box, o, d)
		if far < near:
			near = far
			best = id
	hit = near
	return best
