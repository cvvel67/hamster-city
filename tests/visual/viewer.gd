extends "res://tests/visual/stage.gd"
## Model contact sheet with the real game shader (no import step).
## tools/g.sh view out=shots/a.png models=acorn_house:t1,hamster size=1600x900 yaw=35 pitch=32 cols=4

func build() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/world.gdshader")
	var gap := float(opt.get("gap", "0.5"))
	var cols := int(opt.get("cols", "99"))
	var right := Basis.from_euler(Vector3(0, deg_to_rad(float(opt.yaw)), 0)).x
	var back := -Basis.from_euler(Vector3(0, deg_to_rad(float(opt.yaw)), 0)).z
	var x := 0.0
	var maxx := 0.0
	var row := 0
	var n := 0
	var cell := float(opt.get("cell", "0"))
	var rowd := float(opt.get("rowd", "4.6"))
	var toph := 0.0
	for m: String in opt.models.split(",", false):
		if m.contains("+"):                   # square+square:record+feasts:winter_1 stand on one spot, toys:duck_x@0/0.7/0.5 off it
			if n > 0 and n % cols == 0:
				row += 1
				x = 0.0
			var wide := cell
			for q in m.split("+"):
				var off := Vector3.ZERO
				if q.contains("@"):
					var xyz := q.get_slice("@", 1).split_floats("/")
					off = Vector3(xyz[0], xyz[1], xyz[2])
				var pair := q.get_slice("@", 0).split(":")
				for k: String in load_meshes("res://assets/models/%s.glb" % pair[0]):
					if k != (pair[1] if pair.size() > 1 else pair[0]):
						continue
					var one := MeshInstance3D.new()
					one.mesh = load_meshes("res://assets/models/%s.glb" % pair[0])[k]
					one.material_override = mat
					var b := one.mesh.get_aabb()
					if cell <= 0.0:
						wide = maxf(wide, maxf(b.size.x, b.size.z) * 1.12)
					toph = maxf(toph, b.end.y)
					one.position = right * (x + wide * 0.5) - back * float(row) * rowd + off
					vp.add_child(one)
			x += wide + gap
			maxx = maxf(maxx, x)
			n += 1
			continue
		var want := m.split(":")
		var ms := load_meshes("res://assets/models/%s.glb" % want[0])
		for k: String in ms:
			if want.size() > 1 and k != want[1]:
				continue
			if n > 0 and n % cols == 0:
				row += 1
				x = 0.0
			var mi := MeshInstance3D.new()
			mi.mesh = ms[k]
			mi.material_override = mat
			var bb := mi.mesh.get_aabb()
			var w := cell if cell > 0.0 else maxf(bb.size.x, bb.size.z) * 1.12
			mi.position = right * (x + w * 0.5) - back * float(row) * rowd
			vp.add_child(mi)
			x += w + gap
			maxx = maxf(maxx, x)
			toph = maxf(toph, bb.end.y)
			n += 1
	frame(right * (maxx - gap) * 0.5 - back * row * rowd * 0.5 + Vector3(0, toph * 0.42, 0), maxx + 0.4)
