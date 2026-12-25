class_name World
extends Node3D
## Owns the diorama: terrain chunks per region, water, scenery, plants, ground paint and atmosphere.

signal region_shown(id: String)

var _dark := PackedByteArray()         # light map without any lamp, only the ground levels
var _lamps := PackedByteArray()        # the same with every lamp of the town
var _fires := []
var map: WorldMap
var paint: GroundPaint
var atmosphere: Atmosphere
var nature: Nature
var cover: Cover
var region_nodes := {}
var unlocked := {}
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var wall_mat: ShaderMaterial
var glass_mat: ShaderMaterial
var _walls := {}         # "a>b" -> MeshInstance3D
var _clouds := {}
var fall_mat: ShaderMaterial
var wear_tex: ImageTexture
var light_tex: ImageTexture
var _edge_fall: MeshInstance3D


func setup(open_regions: Array, cleared: Dictionary, blocked: Dictionary, density := 1.0) -> void:
	map = WorldMap.get_map()
	paint = GroundPaint.new(map.size)
	atmosphere = Atmosphere.new()
	add_child(atmosphere)
	_make_materials()
	_build_terrain()
	var keep_clear := blocked.duplicate()
	keep_clear.merge(map.reserved)
	var scen: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenery.json"))
	for s: Dictionary in scen:
		_place_scenery(s)
	for l in map.links:
		_place_link(l, keep_clear)
	_build_falls()
	nature = Nature.new()
	add_child(nature)
	nature.setup(map, keep_clear, cleared)
	cover = Cover.new()
	add_child(cover)
	cover.setup(map, density)
	for r in map.regions:
		unlocked[r.id] = open_regions.has(r.id)
	paint.freeze()
	refresh_regions()


func _make_materials() -> void:
	var noise: Texture2D = load("res://assets/textures/ground_noise.png")
	var stat: Texture2D = load("res://assets/world/map_static.png")
	var tint: Texture2D = load("res://assets/world/ground_tint.png")
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://assets/shaders/terrain.gdshader")
	terrain_mat.set_shader_parameter("noise_tex", noise)
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://assets/shaders/water.gdshader")
	water_mat.set_shader_parameter("noise_tex", noise)
	for m: ShaderMaterial in [terrain_mat, water_mat]:
		m.set_shader_parameter("static_map", stat)
	wall_mat = ShaderMaterial.new()
	wall_mat.shader = load("res://assets/shaders/world.gdshader")
	wall_mat.set_shader_parameter("mist", 1.0)
	wear_tex = ImageTexture.create_from_image(Image.create_empty(map.size, map.size, false, Image.FORMAT_R8))
	light_tex = ImageTexture.create_from_image(Image.create_empty(map.size * 2, map.size * 2, false, Image.FORMAT_RG8))
	for m: ShaderMaterial in [terrain_mat, Models.leaf_mat]:
		m.set_shader_parameter("tint_map", tint)
		m.set_shader_parameter("paint_map", paint.tex)
		m.set_shader_parameter("wear_map", wear_tex)
	for m: ShaderMaterial in [terrain_mat, Models.leaf_mat, Models.world_mat, Models.hamster_mat, Models.site_mat, wall_mat]:
		m.set_shader_parameter("light_map", light_tex)
	glass_mat = ShaderMaterial.new()
	glass_mat.shader = load("res://assets/shaders/glass.gdshader")


func _build_terrain() -> void:
	for r in map.regions:
		var n := Node3D.new()
		n.name = r.id
		add_child(n)
		region_nodes[r.id] = n
	var ms := Models.meshes("terrain")
	for k: String in ms:
		var parts := k.split("_")
		var mi := MeshInstance3D.new()
		mi.mesh = ms[k]
		region_nodes[parts[1]].add_child(mi)
		match parts[0]:
			"top":
				mi.material_override = terrain_mat
			"water":
				mi.material_override = water_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"cliff":
				mi.material_override = Models.world_mat
			"wall":
				mi.material_override = wall_mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_walls[parts[1] + ">" + parts[2]] = mi


func _place_scenery(s: Dictionary) -> void:
	var p := map.from_uv(s.u, s.v)
	var glass: bool = s.get("glass", false)
	var mi := Models.instance(s.m, s.get("n", ""), glass_mat if glass else null)
	var y: float = s.get("y", map.ground(p))
	mi.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(s.get("yaw", 0.0))).scaled(Vector3.ONE * float(s.get("s", 1.0))), Vector3(p.x, y, p.y))
	if glass:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region_nodes[s.region].add_child(mi)
	if float(s.get("clear", 0.0)) > 0.8:
		paint.dab(p.x, p.y, float(s.clear) * 0.95, 3, 0.75, 0.75)


func _place_link(l: Dictionary, keep_clear: Dictionary) -> void:
	var a := Vector2(l.a) + Vector2(0.5, 0.5)
	var b := Vector2(l.b) + Vector2(0.5, 0.5)
	var d := (b - a).normalized()
	var rid: String = map.regions[map.region_at(l.a)].id
	var mi: MeshInstance3D
	if l.kind == "stairs":
		mi = Models.instance("stairs")
		var y := map.height_of(l.a)
		var mid := a.lerp(b, 0.5) - d * 1.18
		mi.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(mid.x, y, mid.y))
	else:
		mi = Models.instance("bridge")
		var c := a.lerp(b, 0.5)
		mi.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)).scaled(Vector3(1.15, 1, clampf(a.distance_to(b) / 4.6, 0.8, 1.4))), Vector3(c.x, 0.02, c.y))
	region_nodes[rid].add_child(mi)
	for t: Vector2i in [l.a, l.b]:
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				keep_clear[map.idx(t + Vector2i(dx, dz))] = true
	# no boulder in front of the steps, neither for paws nor for the view
	for k in [1.0, 2.0, 3.0]:
		for side in [-1.0, 0.0, 1.0]:
			keep_clear[map.idx(Vector2i(a - d * k + Vector2(-d.y, d.x) * side))] = true
	paint.dab(a.x, a.y, 1.1, 0, 0.85)
	paint.dab(b.x, b.y, 1.1, 0, 0.85)


## Spring under the hose nozzle and the brook tumbling off the diorama while the pond is undiscovered.
func _build_falls() -> void:
	fall_mat = ShaderMaterial.new()
	fall_mat.shader = load("res://assets/shaders/fall.gdshader")
	fall_mat.set_shader_parameter("noise_tex", load("res://assets/textures/ground_noise.png"))
	var tip := map.from_uv(3.3, -10.35)
	var dir := Vector2(1, 1).normalized()
	region_nodes["polana"].add_child(_ribbon([Vector3(tip.x, 1.50, tip.y), Vector3(tip.x + dir.x * 0.45, 1.36, tip.y + dir.y * 0.45), Vector3(tip.x + dir.x * 0.85, 0.75, tip.y + dir.y * 0.85), Vector3(tip.x + dir.x * 1.05, -0.22, tip.y + dir.y * 1.05)], dir, 0.34, 0.55))
	for i in map.brook.size() - 1:
		var a := map.brook[i]
		var b := map.brook[i + 1]
		for k in 20:
			var p := a.lerp(b, k / 20.0)
			if map.region_at(Vector2i(p)) == map.region_index["staw"] or map.region_at(Vector2i(p)) == 255:
				var d := (b - a).normalized()
				_edge_fall = _ribbon([Vector3(p.x - d.x * 0.6, -0.19, p.y - d.y * 0.6), Vector3(p.x + d.x * 0.2, -0.2, p.y + d.y * 0.2), Vector3(p.x + d.x * 0.62, -0.55, p.y + d.y * 0.62), Vector3(p.x + d.x * 0.85, -2.2, p.y + d.y * 0.85), Vector3(p.x + d.x * 0.9, -5.0, p.y + d.y * 0.9)], d, 1.05, 1.5)
				region_nodes["polana"].add_child(_edge_fall)
				return


func _ribbon(pts: Array, dir: Vector2, w0: float, w1: float) -> MeshInstance3D:
	var side := Vector3(-dir.y, 0, dir.x)
	var c := Curve3D.new()
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
		c.add_point(pts[i], -t, t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var cols := 6
	var total := c.get_baked_length()
	for i in n + 1:
		var f := float(i) / n
		var p := c.sample_baked(f * total)
		var w := lerpf(w0, w1, f)
		for j in cols + 1:
			var u := float(j) / cols * 2.0 - 1.0
			st.set_uv(Vector2(u, f * total))
			st.set_uv2(Vector2(f, 0))
			st.set_normal((Vector3(dir.x, 0.6, dir.y) + side * u * 0.7).normalized())
			st.add_vertex(p + side * u * w * 0.5 + Vector3(dir.x, 0, dir.y) * (1.0 - u * u) * 0.12)
	for i in n:
		for j in cols:
			var a := i * (cols + 1) + j
			for q: int in [a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = fall_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Walls appear only where the neighbour is still hidden, clouds cover the unknown next door.
func refresh_regions() -> void:
	for r in map.regions:
		var on: bool = unlocked[r.id]
		region_nodes[r.id].visible = on
		nature.root_for(r.id).visible = on
		cover.root_for(r.id).visible = on
	for k: String in _walls:
		var p := k.split(">")
		_walls[k].visible = p[1] == "out" or not unlocked[p[1]]
	if _edge_fall:
		_edge_fall.visible = not unlocked["staw"]
	for r in map.regions:
		var want: bool = not unlocked[r.id]
		if want and not _clouds.has(r.id):
			_clouds[r.id] = _make_clouds(r)
		elif not want and _clouds.has(r.id):
			_clouds[r.id].queue_free()
			_clouds.erase(r.id)
	paint.flush()


func _make_clouds(r: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r.id)
	var by := {"a": [], "b": [], "c": []}
	var c := Vector2(r.cx, r.cz)
	for i in 22:
		var a := i * 2.39996
		var d := 13.5 * sqrt((i + 0.5) / 22.0)
		var p := c + Vector2(cos(a), sin(a)) * d
		if unlocked.get(map.regions[mini(map.region_at(Vector2i(p)), 5)].id if map.region_at(Vector2i(p)) != 255 else "", false):
			continue
		var s := rng.randf_range(1.15, 1.9)
		by[["a", "b", "c"][i % 3]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.72, s)), Vector3(p.x, -3.1 + rng.randf_range(-0.6, 0.5), p.y)))
	for k: String in by:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Models.mesh("cloud", k)
		mm.instance_count = by[k].size()
		for i in by[k].size():
			mm.set_instance_transform(i, by[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = wall_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


func show_wear(w: PackedByteArray) -> void:
	wear_tex.update(Image.create_from_data(map.size, map.size, false, Image.FORMAT_R8, w))


## Lamp list: [Vector2 centre, radius, strength, ground height]
func show_lights(lamps: Array) -> void:
	var n := map.size * 2
	if _dark.is_empty():
		_dark.resize(n * n * 2)
		for z in n:
			for x in n:
				_dark[(z * n + x) * 2 + 1] = int(map.level[(z >> 1) * map.size + (x >> 1)] * map.step / 4.6 * 255.0)
	_lamps = _dark.duplicate()
	_glow(_lamps, lamps)
	show_fires(_fires)


## Short-lived lights on top of the lamps: campfires and the like.
func show_fires(list: Array) -> void:
	_fires = list
	if _lamps.is_empty():
		return                                # the first repaint of the town will show them
	var px := _lamps.duplicate()
	_glow(px, list)
	light_tex.update(Image.create_from_data(map.size * 2, map.size * 2, false, Image.FORMAT_RG8, px))


func _glow(px: PackedByteArray, lamps: Array) -> void:
	var n := map.size * 2
	for l: Array in lamps:
		var c: Vector2 = l[0] * 2.0
		var r: float = l[1] * 2.0
		for z in range(maxi(int(c.y - r), 0), mini(int(c.y + r) + 2, n)):
			for x in range(maxi(int(c.x - r), 0), mini(int(c.x + r) + 2, n)):
				var d := Vector2(x + 0.5 - c.x, z + 0.5 - c.y).length() / r
				if d < 1.0:
					var i := (z * n + x) * 2
					var v := (1.0 - d) * float(l[2])
					var o := px[i] / 255.0
					px[i] = int((1.0 - (1.0 - o) * (1.0 - v * (1.0 - d * 0.3))) * 255.0)


func camera_bounds() -> Array:
	var b := []
	for r in map.regions:
		if unlocked[r.id]:
			b.append([Vector2(r.cx, r.cz), float(r.r) + 3.0])
	return b
