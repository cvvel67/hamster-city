extends Node3D
## World screenshot harness: tools/g.sh shot out=shots/w.png u=0 v=0 dist=45 regions=polana,staw time=0.45 season=summer size=1080x2280
var opt := {"out": "shots/w.png", "u": "0", "v": "0", "dist": "45", "regions": "polana", "time": "0.45", "season": "summer", "size": "1080x2280", "yaw": "45", "wait": "8", "density": "1.0"}
var vp: SubViewport
var world: World
var rig: CameraRig
var frames := 0

func _ready() -> void:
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
	add_child(vp)
	var t0 := Time.get_ticks_msec()
	world = World.new()
	vp.add_child(world)
	world.setup(Array(opt.regions.split(",")) if opt.regions != "all" else ["polana", "grzadka", "staw", "skalniak", "sad", "klosz"], {}, {}, float(opt.density))
	print("world setup ms ", Time.get_ticks_msec() - t0)
	world.atmosphere.running = false
	world.atmosphere.time_of_day = float(opt.time)
	world.atmosphere.set_season(opt.season, true)
	rig = CameraRig.new()
	vp.add_child(rig)
	var p := world.map.from_uv(float(opt.u), float(opt.v))
	rig.yaw = deg_to_rad(float(opt.yaw))
	rig.t_yaw = rig.yaw
	rig.fly_to(Vector3(p.x, world.map.ground(p), p.y), float(opt.dist), -1.0)

func _process(_d: float) -> void:
	frames += 1
	if frames == int(opt.wait):
		var rd := RenderingServer
		print("draw calls ", rd.viewport_get_render_info(vp.get_viewport_rid(), rd.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rd.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " tris ", rd.viewport_get_render_info(vp.get_viewport_rid(), rd.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rd.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		vp.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + opt.out))
		print("SHOT ", opt.out)
		get_tree().quit()
