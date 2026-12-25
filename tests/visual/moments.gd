extends Node3D
## Contact sheet of the street scenes, photographed by the town photographer himself.
## tools/g.sh moments out=shots/m.png ids="band football" t=12 cols=6 stage=late
var opt := {"out": "shots/m.png", "stage": "late", "ids": "", "t": "", "cols": "6", "size": "300"}
const WHEN := {"tag": 5, "nap": 9, "picnic": 9, "football": 7, "plane": 4, "band": 12, "bubbles": 14, "story": 9, "campfire": 12, "birthday": 4, "ants": 13, "lanterns": 12, "cat": 6, "leafpile": 5, "snowman": 20, "snowballs": 8, "skating": 9, "duck": 11, "puddles": 7, "dance": 5, "kite": 12, "hat": 6, "sunbath": 9, "stargaze": 9}
var vp: SubViewport
var view: CityView


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Audio.muted = true
	vp = SubViewport.new()
	vp.size = Vector2i(540, 1140)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := DemoCity.make(opt.stage)
	view = CityView.new()
	vp.add_child(view)
	view.setup(c, 1.0)
	view.moments.held = true
	view.world.atmosphere.running = false
	view.rig.fly_to(Vector3(48, 0, 62), 26.0, -1.0)
	for i in 5:
		await get_tree().process_frame
	var ids: PackedStringArray = opt.ids.split(" ", false)
	if ids.is_empty():
		for d: Dictionary in Defs.moments:
			if not d.has("feast"):              # those are danced in tests/visual/feast.gd
				ids.append(d.id)
	var pics: Array[Image] = []
	for id in ids:
		var im := await _one(c, id)
		im.convert(Image.FORMAT_RGB8)
		im.resize(int(opt.size), int(opt.size), Image.INTERPOLATE_LANCZOS)
		pics.append(im)
	var cell := int(opt.size) + 4
	var cols := mini(int(opt.cols), pics.size())
	var out := Image.create_empty(cols * cell, ceili(pics.size() / float(cols)) * cell, false, Image.FORMAT_RGB8)
	for i in pics.size():
		out.blit_rect(pics[i], Rect2i(0, 0, cell - 4, cell - 4), Vector2i(i % cols, i / cols) * cell)
	out.save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out)
	get_tree().quit()


func _one(c: City, id: String) -> Image:
	var d: Dictionary = Defs.moment_of[id]
	var at := view.world.atmosphere
	var season: String = d.season[-1] if d.has("season") else "summer"
	c.season = season
	at.set_season(season, true)
	at.time_of_day = {"day": 0.46, "any": 0.44, "dusk": 0.79, "night": 0.95}[d.when]
	at.apply()
	c.s.weather.kind = d.sky[0] if d.has("sky") else ""
	view.sky.show_kind(c.s.weather.kind, true)
	for a in view.crowd.agents:
		if a.hidden:
			a.hidden = false
	view.moments.clear()
	_steps(12)
	var sc: StreetScene = null
	for k in 6:
		sc = view.moments.start(id)
		if sc:
			break
	if sc == null:
		print("NO PLACE for ", id)
		return Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	var want := float(opt.t) if opt.t != "" else float(WHEN[id])
	var n := 0
	while sc.t < want and not sc.over and n < 900:
		_steps(1)
		n += 1
	if sc.over:
		print("ENDED EARLY ", id, " after ", sc.t)
	print("%-10s cast %d  place %s  ready after %.1f s  pretty %s" % [id, sc.cast.size(), sc.at, sc.age - sc.t, sc.pretty()])
	# hamsters outside the player's view are not drawn, so look at the scene first
	view.rig.fly_to(sc.subject(), 24.0, -1.0)
	view.rig._process(0.016)
	_steps(2)
	if opt.has("game"):
		# what the player sees
		view.rig.fly_to(sc.subject(), float(opt.game), -1.0)
		view.rig._process(0.016)
		_steps(2)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		return im.get_region(Rect2i(0, 200, 540, 740)) if opt.has("tall") else im.get_region(Rect2i(0, 300, 540, 540))
	return await view.moments.photo(sc)


func _steps(n: int) -> void:
	for i in n:
		view.crowd._process(0.066)
		view.fx._process(0.066)
		view.sky._process(0.066)
		view.world.atmosphere.city_time += 0.066
		RenderingServer.global_shader_parameter_set("city_time", view.world.atmosphere.city_time)
		for sc in view.moments.live.duplicate():
			sc._process(0.066)
		for tw in get_tree().get_processed_tweens():
			tw.custom_step(0.066)
