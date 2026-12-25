extends Node
## Launcher artwork: a hamster in front of the alarm clock, transparent background.
## tools/g.sh appicon -> build/app_fg.png, composed by tools/python/make_app_icon.py
var vp: SubViewport
var frames := 0


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var rd := RenderingServer
	rd.global_shader_parameter_set("amb_sky", Vector3(0.46, 0.50, 0.58))
	rd.global_shader_parameter_set("amb_ground", Vector3(0.44, 0.36, 0.28))
	rd.global_shader_parameter_set("night", 0.0)
	rd.global_shader_parameter_set("snow", 0.0)
	rd.global_shader_parameter_set("clock_angles", Vector2(TAU * 10.0 / 12.0, TAU * 0.15))
	rd.global_shader_parameter_set("city_time", 2.0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 24, 0)
	sun.light_energy = 1.0
	sun.light_color = Color("fff0d4")
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	vp.add_child(sun)
	var clock := MeshInstance3D.new()
	clock.mesh = Models.mesh("town_hall", "t1")
	clock.material_override = Models.world_mat
	clock.transform = Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(-14), 0)), Vector3(0.62, 0.0, 0.0))
	vp.add_child(clock)
	for part: Array in [["hamster", "near"]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Models.mesh(part[0], part[1])
		mm.instance_count = 1
		mm.set_instance_transform(0, Agent.placed(Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(4), 0)).scaled(Vector3.ONE * 3.05), Vector3(-0.62, 0.15, 2.0)), 1.28, 32))
		# waving, both cheeks full, golden fur, red scarf colour
		mm.set_instance_custom_data(0, Color(Agent.WAVE * 33, 0, 0.999 + 2.0 * 8, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Models.hamster_mat
		mi.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10))
		vp.add_child(mi)
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 2.75, 11.4), Vector3(0.0, 2.32, 0))
	cam.make_current()


func _process(_dt: float) -> void:
	frames += 1
	if frames == 6:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
		vp.get_texture().get_image().save_png("res://build/app_fg.png")
		print("APPICON")
		get_tree().quit()
