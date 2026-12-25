class_name BuildingLayer
extends Node3D
## Shows buildings, sites, ribbons and decorations of a City standing on a World.

class View:
	var root: Node3D
	var body: MeshInstance3D
	var scaffold: MeshInstance3D
	var ribbon: MeshInstance3D
	var tier := 0
	var idle := 0.0
	var tween: Tween

const PLAZA := ["town_hall", "market", "library", "theatre", "tea_house", "post", "square", "carousel", "observatory"]
# where warm light falls: [distance in front of the centre, radius, strength]
const LIGHTS := {"lamp": [0.25, 3.0, 1.0], "stringlights": [0.0, 2.6, 0.8], "fountain": [0.0, 1.8, 0.35], "town_hall": [2.2, 5.6, 0.9], "market": [1.0, 3.6, 0.85], "tea_house": [1.4, 3.4, 0.9], "theatre": [1.6, 4.0, 0.9], "post": [1.0, 2.2, 0.7], "bakery": [1.4, 3.0, 0.8], "lantern_shop": [1.2, 4.0, 1.0], "acorn_house": [1.1, 1.9, 0.7], "boot_house": [1.4, 2.4, 0.7], "mug_house": [1.4, 2.6, 0.7], "pumpkin_villa": [1.9, 3.2, 0.8], "library": [1.4, 3.0, 0.8], "kiln": [1.2, 2.6, 0.9], "harbor": [-0.2, 3.0, 0.8], "tin_store": [1.0, 1.9, 0.6], "mill": [1.3, 2.0, 0.55], "sawmill": [1.2, 2.0, 0.5], "spinnery": [1.3, 2.0, 0.55], "tailor": [1.3, 2.2, 0.6], "toy_shop": [1.3, 2.6, 0.75], "jam_kitchen": [1.3, 2.2, 0.65], "pottery": [1.3, 2.2, 0.65], "patisserie": [1.4, 3.0, 0.85], "praline_shop": [1.4, 2.8, 0.8], "wheel": [1.6, 2.2, 0.5], "cable_tower": [0.5, 2.0, 0.6], "carousel": [0.8, 4.6, 1.0], "observatory": [1.0, 3.2, 0.7], "balloon": [0.5, 3.0, 0.7]}

var fires := {}                       # short-lived lights of street scenes
var patches := {}                     # grass trodden down by street scenes: id -> [x, z, radius]
var city: City
var world: World
var views := {}
var _paint_due := false
var _signs := {}                      # specialisation -> MultiMeshInstance3D


func setup(c: City, w: World) -> void:
	city = c
	world = w
	sync()


func place(root: Node3D, pos: Vector2i, size: int, rot: int) -> void:
	var c := Vector2(pos) + Vector2.ONE * size * 0.5
	root.position = Vector3(c.x, world.map.height_of(pos + Vector2i(size / 2, size / 2)), c.y)
	root.rotation.y = rot * PI * 0.5


func sync() -> void:
	var seen := {}
	for b in city.s.buildings:
		seen[b.id] = true
		update(b)
	for id: int in views.keys():
		if not seen.has(id):
			(views[id] as View).root.queue_free()
			views.erase(id)
	_paint_due = true
	_sync_signs()


func update(b: Building) -> View:
	var v: View = views.get(b.id)
	if v == null:
		v = View.new()
		v.root = Node3D.new()
		add_child(v.root)
		v.body = MeshInstance3D.new()
		v.root.add_child(v.body)
		views[b.id] = v
	place(v.root, b.pos, b.size(), b.rot)
	var t := Defs.tier(b.type, b.level)
	if v.tier != t:
		v.tier = t
		v.body.mesh = tier_mesh(b.type, t)
		v.body.set_instance_shader_parameter("site_top", v.body.mesh.get_aabb().end.y)
	var site := b.phase == Building.Phase.BUILDING
	v.body.material_override = Models.site_mat if site else Models.world_mat
	v.body.visible = not (site and b.queued)
	var need := b.phase != Building.Phase.READY and not (b.queued and b.phase == Building.Phase.UPGRADING)
	if b.type == "railway":
		need = false                      # its scaffold would hang in the air
	if need and v.scaffold == null:
		v.scaffold = Models.instance("scaffold", "s%d" % b.size())
		v.root.add_child(v.scaffold)
	elif not need and v.scaffold:
		v.scaffold.queue_free()
		v.scaffold = null
	if b.ribbon and v.ribbon == null:
		v.ribbon = Models.instance("scaffold", "ribbon")
		v.ribbon.position = Vector3(0, 0, b.size() * 0.5 + 0.12) if b.type != "railway" else Vector3(0, 0.05, 0.92)
		v.ribbon.scale = Vector3.ONE * (0.8 + b.size() * 0.1)
		v.root.add_child(v.ribbon)
	elif not b.ribbon and v.ribbon:
		v.ribbon.queue_free()
		v.ribbon = null
	dress(v.body, b.paint)
	_fx(b, v, 0.0)
	return v


## House paint: two colours handed to the shader, nothing for the original look.
static func dress(body: MeshInstance3D, paint: String) -> void:
	var p: Dictionary = Defs.paint_of.get(paint, {})
	if p.get("a", "") == "":
		body.set_instance_shader_parameter("accent", Vector4(1, 1, 1, 0))
		return
	var a := Color(p.a)
	var b := Color(p.b)
	body.set_instance_shader_parameter("accent", Vector4(a.r, a.g, a.b, 1))
	body.set_instance_shader_parameter("accent_b", Vector4(b.r, b.g, b.b, 1))


## Shop signs of specialised buildings, one MultiMesh per kind.
func _sync_signs() -> void:
	var by := {}
	for b in city.s.buildings:
		if b.spec != "" and Defs.spec_of.has(b.spec):
			by.get_or_add(b.spec, []).append(sign_spot(b))
	for id: String in _signs:
		_signs[id].visible = by.has(id)
	for id: String in by:
		if not _signs.has(id):
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = MultiMesh.new()
			mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			mi.multimesh.mesh = Models.mesh("specs", "s_" + id)
			mi.material_override = Models.world_mat
			add_child(mi)
			_signs[id] = mi
		var mm: MultiMesh = _signs[id].multimesh
		mm.instance_count = by[id].size()
		for i in by[id].size():
			mm.set_instance_transform(i, by[id][i])


## Corner of the plot nearest to the viewer that keeps clear of the door and of the workers.
func sign_spot(b: Building) -> Transform3D:
	var h := b.size() * 0.5 - 0.14
	var busy: Array[Vector2] = [Vector2(0, h + 0.3).rotated(-b.rot * PI * 0.5)]
	var turns: Array = Defs.spots.get(b.type, [])
	if turns.size() == 4:
		for k in mini(turns[b.rot % 4].size(), 4):
			busy.append(Vector2(turns[b.rot % 4][k][0], turns[b.rot % 4][k][1]).rotated(-b.rot * PI * 0.5))
	var best := Vector2(h, h)
	var top := -INF
	for o: Vector2 in [Vector2(h, h), Vector2(h, -h), Vector2(-h, h), Vector2(h, h * 0.35), Vector2(h * 0.35, h), Vector2(h, -h * 0.4), Vector2(-h * 0.4, h)]:
		var v := (o.x + o.y) * 0.22
		for p in busy:
			v -= maxf(0.75 - p.distance_to(o), 0.0) * 3.0
		if v > top:
			top = v
			best = o
	var c := b.center() + best
	return Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(c.x, world.map.height_of(b.pos), c.y))


static func tier_mesh(type: String, t: int) -> Mesh:
	var ms := Models.meshes(type)
	return ms.get("t%d" % t, ms.get(type, ms.values()[0]))


func _fx(b: Building, v: View, dt: float) -> void:
	var progress := 1.0
	if b.phase == Building.Phase.BUILDING:
		progress = 1.0 - b.left / maxf(b.total, 0.01)
	var stopped := 1.0 if b.block != "" and b.slots() > 0 else 0.0
	v.idle = move_toward(v.idle, stopped, dt * 0.7) if dt > 0.0 else stopped
	v.body.set_instance_shader_parameter("fx", Vector4(progress, 0.0, v.idle, (b.id * 13 % 17) / 17.0))


func _process(dt: float) -> void:
	if city == null:
		return
	for b in city.s.buildings:
		var v: View = views.get(b.id)
		if v and (b.phase == Building.Phase.BUILDING or absf(v.idle - (1.0 if b.block != "" and b.slots() > 0 else 0.0)) > 0.01):
			_fx(b, v, dt)
	if _paint_due:
		_paint_due = false
		repaint()


func center_of(b: Building) -> Vector3:
	return Vector3(b.center().x, world.map.height_of(b.pos), b.center().y)


func mark_paint() -> void:
	_paint_due = true


func highlight(id: int, amount: float) -> void:
	var v: View = views.get(id)
	if v:
		v.body.set_instance_shader_parameter("fx", Vector4(1.0, amount, v.idle, (id * 13 % 17) / 17.0))


## Squash and stretch when something lands, grows or gets tapped.
func bounce(node: Node3D, power := 1.0, drop := 0.0) -> void:
	var tw := create_tween()
	var y := node.position.y
	if drop > 0.0:
		node.position.y = y + drop
		node.scale = Vector3(0.9, 1.15, 0.9)
		tw.tween_property(node, "position:y", y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "scale", Vector3(1.0 + 0.16 * power, 1.0 - 0.22 * power, 1.0 + 0.16 * power), 0.09)
	tw.tween_property(node, "scale", Vector3(1.0 - 0.06 * power, 1.0 + 0.11 * power, 1.0 - 0.06 * power), 0.12)
	tw.tween_property(node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Ground under buildings: packed yards, soil, paving, soft contact shade, and the light map.
func repaint() -> void:
	var p := world.paint
	p.reset()
	var lamps := []
	for b in city.s.buildings:
		_paint_plot(p, b)
		if b.phase != Building.Phase.BUILDING and LIGHTS.has(b.type):
			_lamp(lamps, LIGHTS[b.type], b.center(), b.rot, b.pos)
	for d in city.s.decor:
		var n := int(Defs.decor_of[d.type].size)
		var c := Vector2(d.pos) + Vector2.ONE * n * 0.5
		p.dab(c.x, c.y, n * 0.52, 3, 0.55, 0.8)
		if LIGHTS.has(d.type):
			_lamp(lamps, LIGHTS[d.type], c, int(d.rot), d.pos)
	for r: String in city.s.districts:
		var g: Dictionary = city.s.districts[r]
		_paint_gate(p, g)
		if city.districts.stage(r) == 3:
			_lamp(lamps, [0.0, 3.4, 0.85], Vector2(g.pos) + Vector2.ONE * 1.5, int(g.rot), g.pos)
	for t: int in city.s.paving:
		var x := t % world.map.size
		var z := t / world.map.size
		p.rect(x, z, x + 1, z + 1, 1, 1.0, 0.45, 0.25)
	for k: String in patches:
		p.dab(patches[k][0], patches[k][1], patches[k][2], 0, 0.62, 0.7)
	p.flush()
	world.show_lights(lamps)


func show_fire(k: String, light: Array) -> void:
	fires[k] = light
	world.show_fires(fires.values())


func hide_fire(k: String) -> void:
	fires.erase(k)
	world.show_fires(fires.values())


## Treads a patch of grass down for a scene, or lets it stand up again (radius 0). Repaints only the
## few tiles around it, so nothing stutters.
func patch(k: String, x: float, z: float, r: float) -> void:
	if r > 0.0:
		patches[k] = [x, z, r]
		world.paint.dab(x, z, r, 0, 0.62, 0.7)
	elif patches.has(k):
		var e: Array = patches[k]
		patches.erase(k)
		var n := ceili(e[2]) + 1
		_touch_up(Rect2i(int(e[0]) - n, int(e[1]) - n, n * 2 + 1, n * 2 + 1))
	world.paint.flush()


func _touch_up(area: Rect2i) -> void:
	var p := world.paint
	p.reset(area)
	for b in city.s.buildings:
		if b.rect().grow(2).intersects(area):
			_paint_plot(p, b)
	for d in city.s.decor:
		var n := int(Defs.decor_of[d.type].size)
		var c := Vector2(d.pos) + Vector2.ONE * n * 0.5
		if area.grow(2).has_point(Vector2i(c)):
			p.dab(c.x, c.y, n * 0.52, 3, 0.55, 0.8)
	for r: String in city.s.districts:
		if Districts.plot(city.s.districts[r]).grow(1).intersects(area):
			_paint_gate(p, city.s.districts[r])
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if city.s.paving.has(z * world.map.size + x):
				p.rect(x, z, x + 1, z + 1, 1, 1.0, 0.45, 0.25)
	for k: String in patches:
		if area.has_point(Vector2i(int(patches[k][0]), int(patches[k][1]))):
			p.dab(patches[k][0], patches[k][1], patches[k][2], 0, 0.62, 0.7)


func _lamp(out: Array, l: Array, c: Vector2, rot: int, tile: Vector2i) -> void:
	out.append([c + Vector2(0, l[0]).rotated(-rot * PI * 0.5), float(l[1]), float(l[2]), world.map.height_of(tile)])


## A trodden lane between two posts.
func _paint_gate(p: GroundPaint, d: Dictionary) -> void:
	for t in Districts.lane(d):
		p.dab(t.x + 0.5, t.y + 0.5, 0.72, 0, 0.6, 0.8)
	var c := Vector2(d.pos) + Vector2.ONE * Districts.SIZE * 0.5
	for side: float in [-1.0, 1.0]:
		var q := c + Vector2(side, 0).rotated(-int(d.rot) * PI * 0.5)
		p.dab(q.x, q.y, 0.55, 3, 0.7, 0.7)


func _paint_plot(p: GroundPaint, b: Building) -> void:
	var r := b.rect()
	var x0 := float(r.position.x)
	var z0 := float(r.position.y)
	var x1 := float(r.end.x)
	var z1 := float(r.end.y)
	var cat: String = b.def.cat
	if b.type in PLAZA:
		p.rect(x0 - 0.2, z0 - 0.2, x1 + 0.2, z1 + 0.2, 1, 0.95, 0.35, 0.9)
	elif cat == "raw":
		p.rect(x0 + 0.1, z0 + 0.1, x1 - 0.1, z1 - 0.1, 2, 0.75, 0.5, 0.6)
	elif cat == "craft" or cat == "city":
		p.rect(x0 + 0.1, z0 + 0.1, x1 - 0.1, z1 - 0.1, 0, 0.62, 0.6, 0.8)
	else:
		p.rect(x0 + 0.4, z0 + 0.4, x1 - 0.4, z1 - 0.4, 0, 0.45, 0.6, 0.6)
	p.rect(x0 + 0.35, z0 + 0.35, x1 - 0.35, z1 - 0.35, 3, 0.8, 0.55, 0.6)
	var f := Vector2(0, b.size() * 0.5 + 0.1).rotated(-b.rot * PI * 0.5) + b.center()
	p.dab(f.x, f.y, 0.75, 0, 0.6, 0.8)


## How far away the last pick was.
var hit := INF


## Building under a world ray, picked by its footprint and rough height.
func pick(cam: Camera3D, screen: Vector2) -> int:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	var best := 0
	var near := INF
	for id: int in views:
		var v: View = views[id]
		if v.body.mesh == null:
			continue
		var far := ray_box(v.body.global_transform, v.body.mesh.get_aabb(), o, d)
		if far < near:
			near = far
			best = id
	hit = near
	return best


## Whether a house stands between a point and somebody who looks at it from the direction `back`.
func hides(at: Vector3, back: Vector3) -> bool:
	for id: int in views:
		var v: View = views[id]
		if v.body.mesh and ray_box(v.body.global_transform, v.body.mesh.get_aabb(), at + back * 40.0, -back) < 39.9:
			return true
	return false


## Distance from o to a box on the way d, INF when it is missed.
static func ray_box(xf: Transform3D, box: AABB, o: Vector3, d: Vector3) -> float:
	var inv := xf.affine_inverse()
	var lo := inv * o
	var thin := minf(box.size.x, minf(box.size.y, box.size.z))
	var hit: Variant = box.grow(-minf(0.08, thin * 0.3)).intersects_ray(lo, inv.basis * d)
	return (xf * (hit as Vector3)).distance_to(o) if hit is Vector3 else INF
