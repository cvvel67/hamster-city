extends "res://tests/visual/stage.gd"
## Gear sheet: one hamster per item. each=straw:0,hammer:4 cols=8 t0=2.0
func build() -> void:
	var items: PackedStringArray = opt.get("each", "straw:0").split(",")
	var cols := int(opt.get("cols", "8"))
	var hm: Mesh = load_meshes("res://assets/models/hamster.glb")["near"]
	var gear := load_meshes("res://assets/models/hamster_gear.glb")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/hamster.gdshader")
	var yaw := deg_to_rad(float(opt.yaw))
	var right := Basis.from_euler(Vector3(0, yaw, 0)).x
	for c in vp.get_children():
		if c is MeshInstance3D:
			c.visible = false
	var rows := ceili(items.size() / float(cols))
	for i in items.size():
		var kv := items[i].split(":")
		var clip := int(kv[1]) if kv.size() > 1 else 0
		var r := i / cols
		var c := i % cols
		var tr := Transform3D(Basis.from_euler(Vector3(0, yaw + deg_to_rad(float(opt.get("face", "18"))), 0)), right * (c - (cols - 1) * 0.5) * 1.05 + Vector3.UP * ((rows - 1) * 0.5 - r) * 1.35)
		var ms := [hm]
		for w in kv[0].split("+"):
			ms.append(gear[w])
		for m: Mesh in ms:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = m
			mm.instance_count = 1
			mm.set_instance_transform(0, placed(tr, float(opt.get("t0", "2.0")) + c * float(opt.get("dt", "0.07")), int(opt.get("fur", str(i % 14))) + 32 * (i * 5 % 12)))
			mm.set_instance_custom_data(0, Color(clip * 33, 0.0, 1.0, 0.0))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = mat
			mi.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 20, 100))
			vp.add_child(mi)
	frame(Vector3(0, 0.4, 0), cols * 1.05 + 0.4)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = cols * 1.05 + 0.1
