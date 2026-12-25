class_name GateLayer
extends Node3D
## The gates of the districts: one per region, taller with every stage, each with a breath of its own air.

const NEAR := 30.0                    # farther away nobody would notice the little things around a gate

var view: CityView
var city: City
var hidden := ""                      # region whose gate is being moved
var _gates := {}                      # region -> [MeshInstance3D, theme, stage]
var _wait := 3.0


func setup(v: CityView) -> void:
	view = v
	city = v.city
	sync()


static func mesh(theme: String, stage: int) -> Mesh:
	return Models.meshes("gate_" + theme)["t%d" % clampi(stage, 1, 3)]


func place_of(d: Dictionary) -> Vector3:
	var c := Vector2(d.pos) + Vector2.ONE * Districts.SIZE * 0.5
	return Vector3(c.x, view.world.map.height_of(d.pos + Vector2i.ONE), c.y)


func center(region: String) -> Vector3:
	return place_of(city.districts.at(region))


func node(region: String) -> Node3D:
	return _gates[region][0] if _gates.has(region) else null


func sync() -> void:
	for r: String in _gates.keys():
		if not city.s.districts.has(r):
			_gates[r][0].queue_free()
			_gates.erase(r)
	for r: String in city.s.districts:
		var d: Dictionary = city.s.districts[r]
		if not _gates.has(r):
			var m := MeshInstance3D.new()
			m.material_override = Models.world_mat
			add_child(m)
			_gates[r] = [m, "", 0]
		var g: Array = _gates[r]
		var k := city.districts.stage(r)
		if g[1] != d.theme or g[2] != k:
			g[0].mesh = mesh(d.theme, k)
			g[1] = d.theme
			g[2] = k
		g[0].position = place_of(d)
		g[0].rotation.y = int(d.rot) * PI * 0.5
		g[0].visible = r != hidden


## Region whose gate is under the finger, "" if there is none.
func pick(cam: Camera3D, screen: Vector2) -> String:
	var best := ""
	var near := INF
	for r: String in _gates:
		var n: MeshInstance3D = _gates[r][0]
		if not n.visible:
			continue
		var hit := BuildingLayer.ray_box(n.global_transform, AABB(Vector3(-1.3, 0, -0.45), Vector3(2.6, 2.7, 0.9)), cam.project_ray_origin(screen), cam.project_ray_normal(screen))
		if hit < near:
			near = hit
			best = r
	return best


## A gate that has just been put up, changed or finished shows itself off.
func celebrate(region: String, big: bool) -> void:
	if not _gates.has(region):
		return
	var c := center(region)
	view.buildings.bounce(_gates[region][0], 1.0, 1.4 if not big else 0.0)
	view.fx.confetti(c + Vector3(0, 2.4, 0), 90 if big else 36)
	view.fx.dust(c, 1.4, 12)
	view.crowd.cheer(c, 13.0 if big else 7.0)


func _process(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or _gates.is_empty():
		return
	_wait = randf_range(1.6, 3.4)
	if view.rig.dist > 42.0:
		return
	var eye := view.rig.focus
	for r: String in _gates:
		var c := center(r)
		if c.distance_to(eye) < NEAR and _gates[r][0].visible:
			_breath(_gates[r][1], c, int(_gates[r][2]))


## Sparks, petals, seeds, confetti or glimmer, depending on who lives here.
func _breath(theme: String, c: Vector3, stage: int) -> void:
	var at := c + Vector3(randf_range(-1.2, 1.2), randf_range(1.6, 2.6), randf_range(-0.4, 0.4))
	match theme:
		"craft":
			view.fx.sparkle(at, 2 + stage, 0.3)
		"garden":
			view.fx.leaves(at, 1 + stage)
		"trade":
			view.fx.seeds(at, 1)
		"play":
			view.fx.confetti(at, 2 + stage * 2, 0.5)
		"quiet":
			if view.world.atmosphere.is_night():
				view.fx.sparkle(at, 2 + stage, 1.1)
			else:
				view.fx.notes(at, 1)
