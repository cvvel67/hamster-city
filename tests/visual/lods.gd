extends SceneTree
## Lists triangle counts and automatic detail levels of all models: tools/g.sh lods [name …]
func _init() -> void:
	var rows := []
	var names := OS.get_cmdline_user_args()
	for f in DirAccess.get_files_at("res://assets/models"):
		if not f.ends_with(".glb") or (names.size() > 0 and not names.has(f.get_basename())):
			continue
		var sc: Node = (load("res://assets/models/" + f) as PackedScene).instantiate()
		for mi: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
			var m := mi.mesh as ArrayMesh
			for s in m.get_surface_count():
				var d := RenderingServer.mesh_get_surface(m.get_rid(), s)
				var lods := []
				for l: Dictionary in d.get("lods", []):
					var w := 2 if d.vertex_count <= 65535 else 4
					lods.append("%.3f:%d" % [l.edge_length, l.index_data.size() / w / 3])
				rows.append([d.get("index_count", 0) / 3, "%-26s v %6d  t %6d  lods %s" % [f.get_basename() + ":" + String(mi.name), d.vertex_count, d.get("index_count", 0) / 3, " ".join(lods)]])
		sc.free()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in rows:
		print(r[1])
	quit()
