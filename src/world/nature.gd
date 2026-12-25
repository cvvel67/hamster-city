class_name Nature
extends Node3D
## Wild plants and rocks standing on tiles. They block building until cleared and are drawn as MultiMeshes.

const SPECIES := {
	"polana": [["dandelion:flower", 9], ["dandelion:puff", 8], ["shrooms:fly", 5], ["shrooms:trio", 5], ["bushes:round", 9], ["bushes:small", 7], ["bushes:bloom", 6], ["bushes:berry", 5], ["rocks:group", 5], ["rocks:mossy", 3], ["litter:acorn", 4], ["litter:twig", 3], ["dandelion:sprout", 5], ["lavender", 5], ["fern:b", 5], ["tallgrass", 16]],
	"grzadka": [["crops:cabbage", 8], ["crops:pumpkin", 7], ["crops:carrot", 9], ["crops:strawberry", 8], ["sunflower", 6], ["tallgrass", 10], ["rocks:small", 4], ["bushes:small", 4], ["litter:twig", 3], ["bushes:bloom", 3]],
	"staw": [["reeds", 12], ["fern:a", 4], ["bushes:round", 5], ["rocks:group", 5], ["litter:shell", 5], ["dandelion:puff", 5], ["lavender", 4], ["tallgrass", 14], ["bushes:berry", 3]],
	"skalniak": [["rocks:boulder", 8], ["rocks:mossy", 8], ["rocks:group", 9], ["rocks:crystal", 6], ["succulents:rosette", 9], ["succulents:pink", 7], ["succulents:cactus", 6], ["tallgrass", 5], ["lavender", 4]],
	"sad": [["bushes:autumn", 10], ["litter:leaves", 14], ["litter:acorn", 8], ["shrooms:bolete", 8], ["shrooms:trio", 6], ["litter:twig", 6], ["fern:a", 3], ["tallgrass", 6], ["litter:shell", 3], ["rocks:mossy", 3]],
	"klosz": [["exotics:monstera", 11], ["exotics:orchid", 9], ["fern:a", 9], ["shrooms:blue", 9], ["bushes:bloom", 4], ["rocks:crystal", 2], ["rocks:mossy", 3]],
}

const HEART := Vector2(50, 64)       # where every town starts: no tall stems in front of the clock
const TALL := ["dandelion:flower", "dandelion:puff", "fern:b"]

var map: WorldMap
var props := {}      # tile index -> {key, region, slot, pos, yaw, scale}
var _mm := {}        # "region|key" -> MultiMesh
var _roots := {}     # region id -> Node3D
var _all: Array[MultiMeshInstance3D] = []


func setup(m: WorldMap, blocked: Dictionary, cleared: Dictionary) -> void:
	map = m
	var rng := RandomNumberGenerator.new()
	var lists := {}
	for ri in map.regions.size():
		var rid: String = map.regions[ri].id
		rng.seed = 1000 + ri * 77
		var table: Array = SPECIES[rid]
		var total := 0.0
		for e: Array in table:
			total += e[1]
		var taken := {}
		var tiles: Array[Vector2i] = []
		for z in map.size:
			for x in map.size:
				if map.region[z * map.size + x] == ri and (map.flags[z * map.size + x] & WorldMap.BUILD):
					tiles.append(Vector2i(x, z))
		for i in range(tiles.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t := tiles[i]
			tiles[i] = tiles[j]
			tiles[j] = t
		var target := int(tiles.size() * 0.17)
		for t in tiles:
			if target <= 0:
				break
			var c := Vector2(t) + Vector2(0.5, 0.5)
			var rim := 0.0
			for d: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				if not map.has_flag(t + d, WorldMap.BUILD):
					rim += 0.25
			var near_home := clampf(c.distance_to(Vector2(map.regions[0].cx, map.regions[0].cz)) / 11.0 - 0.35, 0.0, 1.0) if ri == 0 else 1.0
			if rng.randf() > (0.18 + rim * 0.9) * near_home:
				continue
			var bad := false
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if taken.has(t + Vector2i(dx, dz)):
						bad = true
			if bad or blocked.has(map.idx(t)):
				continue
			var r := rng.randf() * total
			var key: String = table[0][0]
			for e: Array in table:
				r -= e[1]
				if r <= 0.0:
					key = e[0]
					break
			if ri == 0 and c.distance_to(HEART) < 13.0 and key in TALL:
				key = "bushes:small" if key == "dandelion:puff" else "shrooms:trio"
			taken[t] = true
			target -= 1
			var s := rng.randf_range(0.82, 1.18)
			var p := Vector3(c.x + rng.randf_range(-0.2, 0.2), map.height_of(t), c.y + rng.randf_range(-0.2, 0.2))
			var yaw := rng.randf() * TAU
			var id := map.idx(t)
			if cleared.has(id):
				continue
			props[id] = {key = key, region = rid, pos = p, yaw = yaw, scale = s, slot = 0}
			var k := rid + "|" + key
			if not lists.has(k):
				lists[k] = []
			lists[k].append(id)
	for k: String in lists:
		var parts := k.split("|")
		var mk := parts[1].split(":")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Models.mesh(mk[0], mk[1] if mk.size() > 1 else "")
		mm.instance_count = lists[k].size()
		for i: int in lists[k].size():
			var pr: Dictionary = props[lists[k][i]]
			pr.slot = i
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, pr.yaw).scaled(Vector3.ONE * pr.scale), pr.pos))
		_mm[k] = mm
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Models.leaf_mat if mk[0] == "tallgrass" else Models.world_mat
		if mk[0] == "tallgrass":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_for(parts[0]).add_child(mi)
		_all.append(mi)


## Weaker phones leave out the shadows of low plants and, seen from high above, the smallest things on the ground.
func set_quality(q: int) -> void:
	for mi in _all:
		var high := mi.multimesh.mesh.get_aabb().size.y
		if mi.material_override != Models.leaf_mat:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if high > [1.1, 0.5, 0.0][q] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = [62.0, 84.0, 0.0][q] if high < 0.75 else 0.0
		mi.visibility_range_end_margin = 3.0


func root_for(rid: String) -> Node3D:
	if not _roots.has(rid):
		var n := Node3D.new()
		n.name = rid
		add_child(n)
		_roots[rid] = n
	return _roots[rid]


func has_prop(tile: Vector2i) -> bool:
	return props.has(map.idx(tile))


## Removes the plant on a tile and returns its record (empty when there was none).
func clear_tile(tile: Vector2i) -> Dictionary:
	var id := map.idx(tile)
	if not props.has(id):
		return {}
	var p: Dictionary = props[id]
	props.erase(id)
	(_mm[p.region + "|" + p.key] as MultiMesh).set_instance_transform(p.slot, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), p.pos))
	return p
