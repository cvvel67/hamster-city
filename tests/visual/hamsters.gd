extends "res://tests/visual/stage.gd"
## Hamster animation sheet: rows = clips, columns = phases. clips=0,1,2 cols=6 look=0 wear=scarf,hat_straw
func build() -> void:
	var clips: PackedStringArray = opt.get("clips", "0,1,2,3").split(",")
	var cols := int(opt.get("cols", "6"))
	var ms := load_meshes("res://assets/models/hamster.glb")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/hamster.gdshader")
	var meshes := [ms[opt.get("lod", "near")]]
	for w: String in opt.get("wear", "").split(",", false):
		meshes.append(load_meshes("res://assets/models/hamster_gear.glb")[w])
	var yaw := deg_to_rad(float(opt.yaw))
	var right := Basis.from_euler(Vector3(0, yaw, 0)).x
	var back := -Basis.from_euler(Vector3(0, yaw, 0)).z
	var rowd := float(opt.get("rowd", "1.2"))
	for c in vp.get_children():
		if c is MeshInstance3D:
			c.visible = false
	for mesh: Mesh in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = clips.size() * cols
		for r in clips.size():
			for c in cols:
				var i := r * cols + c
				var face := float(opt.get("face", "10")) + (c * 60.0 if opt.has("spin") else 0.0)
				var tr := Transform3D(Basis.from_euler(Vector3(0, yaw + deg_to_rad(face), 0)).scaled(Vector3.ONE * float(opt.get("body", "1"))), right * (c - (cols - 1) * 0.5) * 1.0 + Vector3.UP * ((clips.size() - 1) * 0.5 - r) * rowd - back * r * 1.5)
				var look := int(opt.get("look", "0"))
				if look < 0:
					look = (r * cols + c) % 14 + 32 * ((r * 5 + c * 3) % 12)
				if opt.has("furs"):                # one coat per column, "14" or "14+3" for a child of two
					var f: PackedStringArray = opt.furs.split(",")[(r * cols + c) % opt.furs.split(",").size()].split("+")
					look = int(f[0]) + 32 * (c % 12) + (4096 * (int(f[1]) + 1) if f.size() > 1 else 0)
				if opt.has("kid"):
					look += 131072
				mm.set_instance_transform(i, placed(tr, float(opt.get("t0", "2.0")) + c * float(opt.get("dt", "0.08")), look))
				mm.set_instance_custom_data(i, Color(int(clips[r]) * 33, 0.0, 1.0 + 2.0 * int(opt.get("cheek", "0")), 0.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 20, 100))
		vp.add_child(mi)
	frame(Vector3(0, 0.4, 0), cols * 1.0 + 0.6)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = (cols * 1.0 + 0.2) / float(opt.zoom)
	cam.position += Vector3(0, 0, 0)
