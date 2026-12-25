extends Node
## Renders every model that needs a picture in the interface. tools/g.sh icons  ->  build/icons_raw/*.png
const SIZE := 512
const REGION_ART := {"polana": ["hose", ""], "grzadka": ["flowerpot", ""], "staw": ["wateringcan", ""], "skalniak": ["gnome", ""], "sad": ["stump", ""], "klosz": ["cloche", "solid"]}
const GEAR := ["straw", "chef", "thimble", "beret", "post", "top", "captain", "crown", "axe", "pickaxe", "hammer", "ladle", "net", "needle", "glasses", "flower", "c_sack", "c_crate", "c_twigs", "acorn", "winter", "walnut", "broom", "shovel", "hoe", "brush"]
var vp: SubViewport
var cam: Camera3D
var holder: MeshInstance3D
var jobs: Array = []
var at := 0
var wait := 0
var yaw := 34.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/icons_raw"))
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var rd := RenderingServer
	rd.global_shader_parameter_set("amb_sky", Vector3(0.40, 0.45, 0.55))
	rd.global_shader_parameter_set("amb_ground", Vector3(0.36, 0.32, 0.28))
	rd.global_shader_parameter_set("night", 0.0)
	rd.global_shader_parameter_set("snow", 0.0)
	rd.global_shader_parameter_set("clock_angles", Vector2(TAU * 10.0 / 12.0, TAU * 0.15))
	rd.global_shader_parameter_set("city_time", 2.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 8, 0)
	sun.light_energy = 0.95
	sun.light_color = Color("fff2d8")
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	cam.make_current()
	holder = MeshInstance3D.new()
	vp.add_child(holder)
	for k: String in Models.meshes("goods"):
		jobs.append([k, Models.mesh("goods", k), 24.0, 22.0] if k != "map" else [k, Models.mesh("goods", k), 14.0, 68.0])
	for k: String in Models.meshes("treasure"):
		jobs.append([k, Models.mesh("treasure", k), 20.0, 18.0])
	for d: Dictionary in Defs.decor:
		jobs.append(["decor_" + d.id, Models.mesh("decor", d.id), 36.0, 24.0])
	for d: Dictionary in Defs.buildings:
		for t in [1, 2, 3]:
			jobs.append(["b_%s_%d" % [d.id, t], BuildingLayer.tier_mesh(d.id, t), 36.0, 27.0])
			for m in WorksLayer.parts(d.id, t):
				if jobs[-1].size() < 5:
					jobs[-1].append([])
				jobs[-1][4].append([m, Models.world_mat, 1.0])
			if d.id == "railway":
				jobs[-1][1] = _shorter(jobs[-1][1], -0.75)
				# the train stands at the platform, on a piece of its track
				var x := []
				for i in range(-5, 6):
					x.append([Models.mesh("train", "track"), Models.world_mat, 1.0, Vector3(i * 0.5, 0, 1.75), 90.0])
				var at_ := 0.0
				var line: Array = [["pump", 0.0]] if t == 1 else ([["pump", 0.95], ["people", -0.45]] if t == 2 else [["loco", 0.95], ["tender", -0.55], ["people", -1.80]])
				for e: Array in line:
					x.append([Models.mesh("train", e[0]), Models.world_mat, 1.0, Vector3(at_ + e[1], 0, 1.75), 90.0])
				jobs[-1].append(x)
			if d.id == "square":
				jobs[-1].append([[Models.mesh("square", "record"), Models.world_mat, 1.0], [Models.mesh("square", "arm"), Models.world_mat, 1.0, Vector3(1.36, 0, -1.10)]])
	for k: String in GEAR:
		jobs.append(["gear_" + k, Models.mesh("hamster_gear", k), 28.0, 16.0])
	# clothes for the wardrobe, tinted cloth in a colour that suits it
	for d: Dictionary in Defs.wear:
		var view_: Array = {"back": [200.0, 14.0], "side": [-24.0, 10.0], "face": [14.0, 4.0], "neck": [18.0, 8.0]}.get(d.slot, [26.0, 14.0])
		if d.id == "bag":
			view_ = [30.0, 8.0]
		jobs.append(["wear_" + d.id, Models.mesh("hamster_gear", d.id), view_[0], view_[1], [], Resident.code(0, int(d.get("tint", 0)))])
	# little groups: [name, mesh, yaw, pitch, extras, look, [[clip, phase, look, gear, position, turn, size]…], frame]
	var pals := [[Agent.HUG, 0.4, Resident.code(1, 0, 2), ["bow"], Vector3(-0.20, 0, 0), 78.0, 1.0], [Agent.HUG, 0.4 + PI * 0.5, Resident.code(4, 3, 5), ["scarf"], Vector3(0.20, 0, 0), -78.0, 1.0]]
	jobs.append(["i_friends", null, 0.0, 10.0, [], 0, pals, [Vector3(0, 0.50, 0), 1.16]])
	jobs.append(["i_kid", null, 0.0, 8.0, [], 0, [[Agent.WAVE, 0.55, Resident.code(5, 5, 1, 3, true), ["sprout"], Vector3.ZERO, 12.0, 1.0]], [Vector3(0, 0.62, 0), 1.36]])
	jobs.append(["i_dress", null, 0.0, 8.0, [], 0, [[Agent.POSE, 0.75, Resident.code(2, 0, 3), ["top", "bowtie", "shades"], Vector3.ZERO, 8.0, 1.0]], [Vector3(0, 0.56, 0), 1.28]])
	var odd := []
	for e: Array in [["tiger", -0.30, 0.0, 16.0], ["rainbow", 0.31, 0.02, -14.0], ["panda", 0.0, 0.30, 4.0]]:
		odd.append([Agent.IDLE, float(e[1]) + 1.0, Resident.code(int(Defs.coat_of[e[0]].fur), 1, 2), [], Vector3(e[1], 0, e[2]), e[3], 1.0])
	jobs.append(["i_rare", null, 0.0, 14.0, [], 0, odd, [Vector3(0, 0.44, 0), 1.22]])
	for d: Dictionary in Defs.specs:
		jobs.append(["spec_" + d.id, Models.mesh("specs", "i_" + d.id), 12.0, 6.0])
	for k: String in Models.meshes("skies"):
		jobs.append([k, Models.mesh("skies", k), 10.0, 4.0])
	for k: String in REGION_ART:
		jobs.append(["r_" + k, Models.mesh(REGION_ART[k][0], REGION_ART[k][1]), 30.0, 22.0])
	for k: String in ["snail_cart", "tincar", "caravan"]:
		jobs.append(["v_" + k, Models.mesh("vehicles", k), 52.0, 20.0])
	for j: Array in jobs:
		if j[0] == "r_klosz":
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.78, 0.93, 0.97, 0.42)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			j.append([[Models.mesh("exotics", "monstera"), Models.world_mat, 5.2], [Models.mesh("cloche", "glass"), glass, 1.0]])
	jobs.append(["v_boat", Models.mesh("boat", "white"), 20.0, 16.0])
	for d: Dictionary in Defs.guests:
		jobs.append(["guest_" + d.id, Models.mesh("guests", d.id), 40.0 if d.id == "slimaczyca" else 16.0, 8.0])
	for f: Dictionary in Defs.feasts:
		for l: String in ["a", "b", "c"]:
			jobs.append(["feast_%s_%s" % [f.id, l], Models.mesh("feasts", f.id + "_1"), 38.0, 14.0, [[Models.mesh("feasts", "%s_2%s" % [f.id, l]), Models.world_mat, 1.0]]])
	for l: String in ["a", "b", "c"]:
		jobs.append(["feast_wreath_" + l, Models.mesh("feasts", "wreath_" + l), 20.0, 48.0])
	jobs.append(["v_balloon", Models.mesh("balloon", "fly3"), 30.0, 10.0])
	for k: String in ["goods", "people", "mail"]:
		jobs.append(["v_" + k, Models.mesh("train", k), 52.0, 20.0])
	jobs.append(["v_train", Models.mesh("train", "loco"), 50.0, 18.0])
	jobs.append(["v_gondola", Models.mesh("gondola"), 30.0, 14.0])
	for d: Dictionary in Defs.districts:
		jobs.append(["sign_" + d.id, Models.mesh("emblems", d.id), 12.0, 4.0])
		jobs.append(["gate_" + d.id, GateLayer.mesh(d.id, 3), 26.0, 12.0])
	for d: Dictionary in Defs.toys:
		var more := []
		for k: String in ["a", "b"]:
			if d.look.has(k):
				more.append([Models.mesh("toys", "%s_%s" % [d.id, k]), Models.world_mat, 1.0, Vector3(d.look[k][0], d.look[k][1], d.look[k][2])])
		if Models.meshes("toys").has(d.id + "_base"):
			more.append([Models.mesh("toys", d.id + "_base"), Models.world_mat, 1.0])
		jobs.append(["tin_" + d.id, Models.mesh("toys", d.id), 32.0, 16.0, more])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			var want := a.trim_prefix("only=").split(",")
			jobs = jobs.filter(func(j: Array) -> bool: return want.has(j[0]))
	_show()


## The same mesh without anything below a certain height.
func _shorter(m: Mesh, low: float) -> Mesh:
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			if maxf(v[idx[i]].y, maxf(v[idx[i + 1]].y, v[idx[i + 2]].y)) > low:
				keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		for i in v.size():
			v[i].y = maxf(v[i].y, low)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.surface_get_format(s) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return out


func _show() -> void:
	var j: Array = jobs[at]
	var m: Mesh = j[1]
	holder.mesh = m
	holder.transform = Transform3D.IDENTITY
	holder.material_override = Models.world_mat
	for x in holder.get_children():
		x.queue_free()
	if j.size() > 5:
		holder.material_override = Models.hamster_mat
		holder.transform = Agent.placed(Transform3D.IDENTITY, 0.0, j[5])
		holder.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	if j.size() > 6:
		_group(j[6], j[7], j[2], j[3])
		return
	if j.size() > 4:
		for e: Array in j[4]:
			var x := MeshInstance3D.new()
			x.mesh = e[0]
			x.material_override = e[1]
			x.scale = Vector3.ONE * float(e[2])
			x.position = e[3] if e.size() > 3 else Vector3.ZERO
			x.rotation.y = deg_to_rad(e[4]) if e.size() > 4 else 0.0
			holder.add_child(x)
	if String(j[0]).begins_with("guest_"):
		_dress(String(j[0]).trim_prefix("guest_"))
	if j[0] == "decor_" + Statues.TYPE:
		_monument(j[2], j[3])
		return
	var b := Basis.from_euler(Vector3(deg_to_rad(-j[3]), deg_to_rad(j[2]), 0))
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var more: Array = j[4] if j.size() > 4 else []
	for e: Array in [[m]] + more:
		var mm: Mesh = e[0]
		if j[0] == "r_klosz" and mm == more[0][0]:
			continue                       # the plant may be cut off by its glass
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(e[4]) if e.size() > 4 else 0.0), e[3] if e.size() > 3 else Vector3.ZERO)
		for s in mm.get_surface_count():
			var v: PackedVector3Array = mm.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for p in v:
				var q := (place * p) * b
				lo = lo.min(q)
				hi = hi.max(q)
	var c := (lo + hi) * 0.5
	var span := maxf(hi.x - lo.x, hi.y - lo.y) * 1.03
	cam.size = span
	cam.transform = Transform3D(b, b * Vector3(c.x, c.y, hi.z + 5.0))
	cam.near = 0.1
	cam.far = hi.z - lo.z + 30.0
	wait = 3


func _process(_dt: float) -> void:
	wait -= 1
	if wait > 0:
		return
	vp.get_texture().get_image().save_png("res://build/icons_raw/%s.png" % jobs[at][0])
	at += 1
	if at >= jobs.size():
		print("ICONS ", jobs.size())
		get_tree().quit()
		return
	_show()


## Posed hamsters in their clothes, framed by hand.
func _group(who: Array, view_: Array, turn: float, tilt: float) -> void:
	for h: Array in who:
		var meshes := [Models.mesh("hamster", "near")]
		for g: String in h[3]:
			meshes.append(Models.mesh("hamster_gear", g))
		for m: Mesh in meshes:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = m
			mm.instance_count = 1
			mm.set_instance_transform(0, Agent.placed(Transform3D(Basis(Vector3.UP, deg_to_rad(h[5])).scaled(Vector3.ONE * float(h[6])), h[4]), h[1], h[2]))
			mm.set_instance_custom_data(0, Color(int(h[0]) * 33.0, 0.0, 0.999, 0.0))
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.material_override = Models.hamster_mat
			n.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
			holder.add_child(n)
	var b := Basis.from_euler(Vector3(deg_to_rad(-tilt), deg_to_rad(turn), 0))
	cam.size = view_[1]
	cam.transform = Transform3D(b, view_[0] + b.z * 6.0)
	cam.near = 0.1
	cam.far = 30.0
	wait = 3


## The plinth of the decoration is empty until somebody stands on it.
func _monument(turn: float, tilt: float) -> void:
	var d := {look = 0, pose = "proud", metal = 2, rot = 0}
	var a := StatueLayer.agent(d, Vector3.ZERO)
	var n := MultiMeshInstance3D.new()
	n.multimesh = MultiMesh.new()
	n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	Models.custom(n.multimesh)
	n.multimesh.mesh = Models.mesh("hamster", "near")
	n.multimesh.instance_count = 1
	n.multimesh.buffer = a.data
	n.material_override = Models.statue_mat
	n.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 6, 6))
	holder.add_child(n)
	var b := Basis.from_euler(Vector3(deg_to_rad(-tilt), deg_to_rad(turn), 0))
	cam.size = 2.42
	cam.transform = Transform3D(b, Vector3(0, 1.06, 0) + b.z * 6.0)
	cam.near = 0.1
	cam.far = 30.0
	wait = 3


## Eyes and arms of a traveller are separate pieces, one hand waves.
func _dress(id: String) -> void:
	var look: Dictionary = Defs.guest_look[id]
	var parts := [[id + "_e", Vector3(0, look.eyes, 0), Vector3.ZERO]]
	if look.has("arm"):
		var up: float = {"wrobel": 1.5, "biedronka": 0.25, "mysz": 0.3}.get(id, 2.35)
		parts.append([id + "_l", Vector3(-look.arm[0], look.arm[1], look.arm[2]), Vector3(-0.35, 0, -0.12)])
		parts.append([id + "_r", Vector3(look.arm[0], look.arm[1], look.arm[2]), Vector3(0, 0, up)])
	for p: Array in parts:
		var x := MeshInstance3D.new()
		x.mesh = Models.mesh("guests", p[0])
		x.material_override = Models.world_mat
		x.position = p[1]
		x.rotation = p[2]
		holder.add_child(x)
