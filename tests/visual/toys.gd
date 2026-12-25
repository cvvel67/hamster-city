extends Node3D
## Film strips of the wind-up toys: on the way, at work, afterwards.
## tools/g.sh toys out=shots/toys.png ids="mouse duck" size=300 season=winter
var opt := {"out": "shots/toys.png", "ids": "mouse frog duck crab elephant bear", "size": "260", "season": "summer", "dist": "7.5", "every": "0", "frames": "8"}
var vp: SubViewport
var view: CityView
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Audio.muted = true
	vp = SubViewport.new()
	vp.size = Vector2i(480, 480)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := DemoCity.make("early")
	for id: String in Defs.toy_of:
		c.s.toys[id] = {level = 2, on = true, turns = 1.0, job = {}, done = 7, day = 3}
	c.season = opt.season
	view = CityView.new()
	vp.add_child(view)
	view.setup(c, 1.0)
	view.moments.held = true
	view.world.atmosphere.running = false
	view.world.atmosphere.set_season(opt.season, true)
	view.world.atmosphere.time_of_day = 0.44
	view.world.atmosphere.apply()
	view.toys.set_process(false)
	for a in view.crowd.agents:
		a.hidden = true
	cam = Camera3D.new()
	cam.fov = 26.0
	view.add_child(cam)
	cam.make_current()
	var ids: PackedStringArray = opt.ids.split(" ", false)
	var rows := []
	for id in ids:
		rows.append(await _film(c, id))
	var cell := int(opt.size) + 4
	var out := Image.create_empty((rows[0] as Array).size() * cell, rows.size() * cell, false, Image.FORMAT_RGB8)
	for y in rows.size():
		for x in (rows[y] as Array).size():
			out.blit_rect(rows[y][x], Rect2i(0, 0, cell - 4, cell - 4), Vector2i(x, y) * cell)
	out.save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out)
	get_tree().quit()


func _film(c: City, id: String) -> Array:
	# an open lawn on Polana, with a building or a find as the goal
	var spot := c.grid.find_spot(6, Vector2i(52, 66), "polana", 0)
	view.clear_plants(Rect2i(spot - Vector2i(3, 3), Vector2i(12, 12)))
	for other: String in view.toys.tins:
		view.toys.tins[other].root.visible = other == id
	var from := c.net.near(Vector2(spot) + Vector2(0.5, 2.5))
	var to := Vector2(spot) + Vector2(4.5, 2.5)
	var x: ToyLayer.Tin = view.toys.tins[id]
	x.root.position = view.toys._ground(from)
	x.act = ToyLayer.Act.IDLE
	x.job = ""
	c.s.toys[id].on = true
	var key: String = {"mouse": "f1", "frog": "b1", "duck": "o1", "crab": "k0", "elephant": "", "bear": "w"}[id]
	if id == "crab":
		c.s.boat = {left = 0.0, n = 1, crates = [{of = "jam", n = 40.0, done = false, seeds = 900.0}]}
	if key != "":
		c.emit_event("toy_go", {id = id, key = key, at = to})
	else:
		view.toys._send(x, c.net.near(to))
	var pics := []
	var n := int(opt.frames)
	for i in n:
		var steps := 9 if i < n / 2 else 11
		if i == n / 2:
			for k in 400:
				if x.act != ToyLayer.Act.WALK:
					break
				_step(0.03)
			if key == "":
				x.act = ToyLayer.Act.WORK
				x.t = 0.0
				x.wait = 5.0
				for k in 30:
					_step(0.03)
		if i == n / 2 + 1 and key != "":
			c.emit_event("toy_done", {id = id, seeds = 50.0, key = key})
		if i == n - 1:
			c.toys.let_run(id, false)
			x.act = ToyLayer.Act.REST
			steps = 40
		for k in steps:
			_step(0.03)
		var look := x.root.position + Vector3(0, 0.55, 0)
		cam.position = look + Vector3(0.62, 0.62, 0.78).normalized() * float(opt.dist)
		cam.look_at(look)
		cam.make_current()
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(int(opt.size), int(opt.size), Image.INTERPOLATE_LANCZOS)
		pics.append(im)
	return pics


func _step(dt: float) -> void:
	view.toys._process(dt)
	view.fx._process(dt)
	view.world.atmosphere.city_time += dt
	RenderingServer.global_shader_parameter_set("city_time", view.world.atmosphere.city_time)
	for tw in get_tree().get_processed_tweens():
		tw.custom_step(dt)
