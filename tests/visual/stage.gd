extends SceneTree
## Shared offline render stage (light, sky, ground) for contact sheets.
var opt := {"out": "shots/view.png", "size": "1600x900", "yaw": "35", "pitch": "32", "night": "0", "zoom": "1.0", "t": "3.0", "snow": "0"}
var vp: SubViewport
var cam: Camera3D
var frames := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var sz: PackedStringArray = opt.size.split("x")
	vp = SubViewport.new()
	vp.size = Vector2i(int(sz[0]), int(sz[1]))
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var n := float(opt.night)
	RenderingServer.global_shader_parameter_set("night", n)
	RenderingServer.global_shader_parameter_set("snow", float(opt.snow))
	RenderingServer.global_shader_parameter_set("city_time", float(opt.t))
	RenderingServer.global_shader_parameter_set("amb_sky", Vector3(0.46, 0.53, 0.66).lerp(Vector3(0.10, 0.13, 0.27), n))
	RenderingServer.global_shader_parameter_set("amb_ground", Vector3(0.40, 0.36, 0.30).lerp(Vector3(0.07, 0.07, 0.14), n))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("a9c98a").lerp(Color("1e2a44"), n)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95).lerp(Color(0.2, 0.25, 0.45), n)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff0d2").lerp(Color("8fa8e8"), n)
	sun.light_energy = lerpf(0.86, 0.22, n)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.rotation_degrees = Vector3(-52, 72, 0)
	vp.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("8fbb55")
	gm.roughness = 1.0
	ground.material_override = gm
	vp.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 26
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	vp.add_child(cam)
	build()

func build() -> void:
	pass

func frame(center: Vector3, width: float) -> void:
	var b := Basis.from_euler(Vector3(-deg_to_rad(float(opt.pitch)), deg_to_rad(float(opt.yaw)), 0))
	var dist := width * 0.5 / tan(deg_to_rad(13.0)) / float(opt.zoom)
	cam.transform = Transform3D(b, center + b.z * dist)
	cam.current = true

## Phase and look sit in two idle cells of the matrix, see Agent.placed.
static func placed(t: Transform3D, phase: float, look: int) -> Transform3D:
	t.basis.y = Vector3(phase, t.basis.y.y, look)
	return t

static func load_meshes(path: String) -> Dictionary:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var r := {}
	if doc.append_from_file(ProjectSettings.globalize_path(path), st) != OK:
		push_error("cannot load " + path)
		return r
	var sc := doc.generate_scene(st)
	for c in sc.find_children("*", "ImporterMeshInstance3D", true, false) + sc.find_children("*", "MeshInstance3D", true, false):
		r[String(c.name)] = (c.mesh as ImporterMesh).get_mesh() if c is ImporterMeshInstance3D else c.mesh
	sc.free()
	return r

func _process(_d: float) -> bool:
	frames += 1
	if frames == 6:
		vp.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + opt.out))
		print("SHOT ", opt.out)
		vp.free()
		return true
	return false
