class_name Cover
extends Node3D
## Grass, clover and flowers in culled chunks. Density follows the graphics quality.

const CHUNK := 16
var map: WorldMap
var _roots := {}
var _sets: Array[MultiMesh] = []


func setup(m: WorldMap, density: float) -> void:
	map = m
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var buckets := {}
	for z in map.size:
		for x in map.size:
			var i := z * map.size + x
			var ri := map.region[i]
			if ri == 255 or (map.flags[i] & WorldMap.WATER):
				continue
			if not (map.flags[i] & WorldMap.WALK) and rng.randf() < 0.35:
				continue
			var rid: String = map.regions[ri].id
			var k := "%s|%d|%d|" % [rid, x / CHUNK, z / CHUNK]
			var sparse := 0.45 if rid == "skalniak" else 1.0
			if rng.randf() < sparse:
				_put(buckets, k + ("grass" if rng.randf() < 0.6 else "grass2"), x, z, rng)
			if rng.randf() < 0.30:
				_put(buckets, k + rid, x, z, rng)
	for k: String in buckets:
		var parts := k.split("|")
		var list: Array = buckets[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		Models.custom(mm)
		mm.mesh = Models.mesh("cover", parts[3])
		mm.instance_count = list.size()
		Models.whiten(mm)
		for i in list.size():
			mm.set_instance_transform(i, list[i])
			mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
		_sets.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Models.leaf_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 95.0
		root_for(parts[0]).add_child(mi)
	set_density(density)


func _put(b: Dictionary, k: String, x: int, z: int, rng: RandomNumberGenerator) -> void:
	if not b.has(k):
		b[k] = []
	var s := rng.randf_range(0.8, 1.25)
	b[k].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s)), Vector3(x + rng.randf(), map.height_of(Vector2i(x, z)), z + rng.randf())))


func set_density(d: float) -> void:
	for mm in _sets:
		mm.visible_instance_count = int(mm.instance_count * d)


func root_for(rid: String) -> Node3D:
	if not _roots.has(rid):
		var n := Node3D.new()
		n.name = rid
		add_child(n)
		_roots[rid] = n
	return _roots[rid]
