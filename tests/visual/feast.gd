extends Node3D
## Contact sheet of the feasts on the gramophone square.
## tools/g.sh feast out=shots/f/x.png seasons="spring summer" looks=abc t="3 9 19 30" cols=4 zoom=17 stage=mid
## calm=1: no dance, one picture per step of the preparations (steps="0 0.5 1 1.5 2 2.5 3").
var opt := {"out": "shots/f/feast.png", "stage": "mid", "seasons": "spring summer autumn winter", "looks": "a", "t": "4 12 20 32", "cols": "4", "size": "420", "zoom": "17", "steps": "0 1.5 2 3", "time": "0.62", "yaw": "45", "view": "game"}
var vp: SubViewport
var view: CityView
var pics: Array[Image] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Audio.muted = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + opt.out).get_base_dir())
	vp = SubViewport.new()
	vp.size = Vector2i(720, 720)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := DemoCity.make(opt.stage)
	view = CityView.new()
	vp.add_child(view)
	view.setup(c, 1.0)
	view.moments.held = true
	view.world.atmosphere.running = false
	view.rig.fly_to(view.feasts.center() + Vector3(0, 1.2, 0), float(opt.zoom), -1.0)
	view.rig.yaw = deg_to_rad(float(opt.yaw))
	view.rig.t_yaw = view.rig.yaw
	for i in 5:
		await get_tree().process_frame
	_steps(60)
	for s: String in opt.seasons.split(" ", false):
		for l: String in opt.looks.split("", false):
			if opt.has("doors"):
				await _doors(c, s)
			elif opt.has("calm"):
				await _calm(c, s, l)
			else:
				await _dance(c, s, l)
	var cell := int(opt.size) + 4
	var cols := mini(int(opt.cols), pics.size())
	var out := Image.create_empty(cols * cell, ceili(pics.size() / float(cols)) * cell, false, Image.FORMAT_RGB8)
	for i in pics.size():
		pics[i].convert(Image.FORMAT_RGB8)
		pics[i].resize(cell - 4, cell - 4, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(pics[i], Rect2i(0, 0, cell - 4, cell - 4), Vector2i(i % cols, i / cols) * cell)
	out.save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out)
	get_tree().quit()


func _put(c: City, season: String, look: String, step: int) -> void:
	c.season = season
	c.s.feasts[season] = {step = step, left = 0.0, look = "abc".find(look), n = int(opt.get("years", "0")), day = -1, prices = [], tried = {}}
	view.world.atmosphere.set_season(season, true)
	view.world.atmosphere.time_of_day = float(opt.time)
	view.world.atmosphere.apply()
	view.sky.show_kind("", true)
	view.feasts.sync()


func _calm(c: City, season: String, look: String) -> void:
	for x: String in opt.steps.split(" ", false):
		_put(c, season, look, int(float(x)))
		if fmod(float(x), 1.0) > 0.0:
			c.feasts.at().left = float(c.feasts.plan().steps[int(float(x))].time) * (1.0 - fmod(float(x), 1.0))
			c.emit_event("feast_work", {season = season, step = int(float(x))})
		_steps(90)
		await _shot()


## doors="acorn_house bakery": what hangs and stands beside the doors of these buildings.
func _doors(c: City, season: String) -> void:
	_put(c, season, "a", 3)
	_steps(90)
	for type: String in opt.doors.split(" ", false):
		var b: Building = null
		for o in c.s.buildings:
			if o.type == type:
				b = o
		view.rig.fly_to(view.buildings.center_of(b) + Vector3(0, 0.6, 0), float(opt.zoom), -1.0)
		for i in 20:
			view.rig._process(0.1)
		await _shot()


func _dance(c: City, season: String, look: String) -> void:
	if view.feasts.party:
		view.feasts.party.stop()
	_put(c, season, look, 3 if opt.get("what", "") != "ball" else 0)
	_steps(40)
	var sc := view.feasts.dance(opt.get("what", season), {})
	if sc == null:
		print("NO PARTY ", season)
		return
	var n := 0
	while not sc.started and n < 400:
		_steps(1)
		n += 1
	print("%s: cast %d, begins after %.1f s, there %d, neighbours %d" % [season, sc.cast.size(), sc.age, sc._there.size(), view.crowd.agents.filter(func(a: Agent) -> bool: return a.plan == "party").size()])
	if opt.has("late"):
		for a in sc.cast:
			print("  %s there %s dist %.1f path %d leg %d steps %d wait %.1f speed %.2f nap %.2f mate %s clip %d hidden %s" % [a.rid, sc._there.has(a), a.pos.distance_to(sc.at), a.path.size(), a.leg, a.steps.size(), a.wait, a.speed, a.nap, a.mate != null, a.clip, a.hidden])
	for x: String in opt.t.split(" ", false):
		while is_instance_valid(sc) and not sc.over and sc.t < float(x):
			_steps(1)
		if not is_instance_valid(sc) or sc.over:
			_steps(int((float(x) - 40.0) * 15.0))
		await _shot(sc if is_instance_valid(sc) and not sc.over else null)


func _shot(sc: StreetScene = null) -> void:
	if opt.view == "photo" and sc:
		pics.append(await view.moments.photo(sc))
		return
	view.rig.t_dist = float(opt.zoom)
	view.rig._process(1.0)
	_steps(1)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	pics.append(vp.get_texture().get_image())


func _steps(n: int) -> void:
	for i in n:
		view.crowd._process(0.066)
		view.fx._process(0.066)
		view.sky._process(0.066)
		view.feasts._process(0.066)
		view.world.atmosphere.city_time += 0.066
		if view.world.atmosphere._rush.x > 0.0:
			view.world.atmosphere._process(0.066)
		else:
			view.world.atmosphere.apply()
		for sc in view.moments.live.duplicate():
			sc._process(0.066)
		for tw in get_tree().get_processed_tweens():
			tw.custom_step(0.066)
