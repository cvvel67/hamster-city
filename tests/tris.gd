extends Node3D
## What the picture of a late town is made of: triangles and draw calls by layer and by node, near and far.
## tools/g.sh test res://tests/tris.tscn -- dist=92 stage=late


func _ready() -> void:
	Game.autosave = false
	var opt := {"dist": "92", "stage": "late", "top": "28", "x": "48", "z": "62"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	get_window().size = Vector2i(1080, 2280)
	var c := DemoCity.make(opt.stage)
	c.set_now(1.8e9)
	var view := CityView.new()
	add_child(view)
	view.setup(c, 1.0)
	view.rig.fly_to(Vector3(float(opt.x), 0, float(opt.z)), float(opt.dist), -1.0)
	view.rig.cam.make_current()
	for i in 6:
		await get_tree().process_frame
	var by := {}
	var rows := []
	var planes := view.rig.cam.get_frustum()
	_walk(view, planes, rows, view.rig.cam.global_position)
	for r: Array in rows:
		var e: Array = by.get_or_add(r[0], [0, 0, 0])
		e[0] += r[2]
		e[1] += r[3]
		e[2] += 1
	var names := by.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return by[a][0] > by[b][0])
	print("LAYERS seen: triangles, surfaces, nodes")
	for n: String in names:
		print("  %-16s %7d %4d %4d" % [n, by[n][0], by[n][1], by[n][2]])
	if opt.has("only"):
		rows = rows.filter(func(a: Array) -> bool: return a[0] == opt.only)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	for r: Array in rows.slice(0, int(opt.top)):
		print("  %7d  %-12s %s" % [r[2], r[0], r[1]])
	get_tree().quit()


func _walk(n: Node, planes: Array[Plane], rows: Array, eye: Vector3) -> void:
	if n is Node3D and not n.visible:
		return
	if n is GeometryInstance3D:
		var g: GeometryInstance3D = n
		var box: AABB = g.global_transform * (g.custom_aabb if g.custom_aabb.has_volume() else g.get_aabb())
		var d := eye.distance_to(box.get_center())
		var seen := g.visibility_range_begin <= d and (g.visibility_range_end <= 0.0 or d <= g.visibility_range_end)
		for p in planes:
			var c := box.get_center()
			var e := box.size * 0.5
			if p.distance_to(c) > absf(p.normal.x) * e.x + absf(p.normal.y) * e.y + absf(p.normal.z) * e.z:
				seen = false
		var m: Mesh = null
		var k := 1
		if g is MeshInstance3D:
			m = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			m = g.multimesh.mesh
			k = g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count
		if seen and m and k > 0:
			var t: int = 0
			for s in m.get_surface_count():
				var l: int = m.surface_get_array_index_len(s) if m is ArrayMesh else 0
				var full: int = l if l > 0 else (m.surface_get_array_len(s) if m is ArrayMesh else m.get_faces().size())
				t += full / 3
			var top: Node = n
			while top.get_parent() and not (top.get_parent() is CityView):
				top = top.get_parent()
			var kind := str(top.get_script().get_global_name()) if top.get_script() else top.get_class()
			rows.append([kind, "%s x%d (%d each)  %s" % [m.resource_name if m.resource_name != "" else str(n.name), k, t, n.get_parent().name], t * k, m.get_surface_count()])
	for x in n.get_children():
		_walk(x, planes, rows, eye)
