extends "res://tests/visual/stage.gd"
## The travellers put together, next to a hamster for size. who=jez,kret camp=1 cols=4 face=10

func build() -> void:
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guests.json")).look
	var ms := load_meshes("res://assets/models/guests.glb")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/world.gdshader")
	var who: PackedStringArray = opt.get("who", ",".join(PackedStringArray(look.keys()))).split(",")
	var yaw := deg_to_rad(float(opt.yaw))
	var right := Basis.from_euler(Vector3(0, yaw, 0)).x
	var face := Basis.from_euler(Vector3(0, yaw + deg_to_rad(float(opt.get("face", "12"))), 0))
	var camp := opt.has("camp")
	var step := float(opt.get("step", "2.6" if camp else "1.35"))
	for i in who.size():
		var id := who[i]
		var d: Dictionary = look[id]
		var at := right * (i - (who.size() - 1) * 0.5) * step
		var add := func(node: String, p: Vector3) -> void:
			if not ms.has(node):
				return
			var mi := MeshInstance3D.new()
			mi.mesh = ms[node]
			mi.material_override = mat
			mi.transform = Transform3D(face, at + face * p)
			vp.add_child(mi)
		add.call(id, Vector3.ZERO)
		add.call(id + "_e", Vector3(0, d.eyes, 0))
		if d.has("arm"):
			add.call(id + "_l", Vector3(-d.arm[0], d.arm[1], d.arm[2]))
			add.call(id + "_r", Vector3(d.arm[0], d.arm[1], d.arm[2]))
		if camp:
			add.call(id + "_camp", Vector3(1.15, 0, -0.35))
	frame(Vector3(0, float(opt.get("up", "0.62")), 0), who.size() * step + 0.2)
