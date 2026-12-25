extends Node3D
## Town screenshot harness: tools/g.sh town out=shots/t.png stage=mid u=0 v=3 dist=36 time=0.45 season=summer warm=200
var opt := {"out": "shots/t.png", "stage": "mid", "u": "0", "v": "3", "dist": "36", "time": "0.45", "season": "summer", "size": "1080x2280", "yaw": "45", "wait": "8", "density": "1.0", "warm": "240"}
var vp: SubViewport
var view: CityView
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
	vp.mesh_lod_threshold = float(opt.get("lod", "1.0"))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c := DemoCity.make(opt.stage)
	print("residents ", c.s.residents.size(), " buildings ", c.s.buildings.size(), " mood ", snappedf(c.mood, 0.01), " income ", int(c.eco.income))
	var t0 := Time.get_ticks_msec()
	view = CityView.new()
	vp.add_child(view)
	view.setup(c, float(opt.density))
	print("view setup ms ", Time.get_ticks_msec() - t0)
	var at := view.world.atmosphere
	at.running = false
	at.time_of_day = float(opt.time)
	at.apply()
	at.set_season(opt.season, true)
	var p := view.world.map.from_uv(float(opt.u), float(opt.v))
	if opt.has("x"):
		p = Vector2(float(opt.x), float(opt.z))      # tiles instead of screen directions
	view.rig.yaw = deg_to_rad(float(opt.yaw))
	view.rig.t_yaw = view.rig.yaw
	view.rig.bounds = []
	view.rig.fly_to(Vector3(p.x, view.world.map.ground(p), p.y), float(opt.dist), -1.0)
	t0 = Time.get_ticks_msec()
	var n := int(float(opt.warm) * 10.0)
	for i in n:
		view.works.ride._process(0.1)
		view.works.rail._process(0.1)
		view.crowd._process(0.1)
		view.traffic._process(0.1)
		view.toys._process(0.1)
		view.world.atmosphere.city_time += 0.1
	view.fx.clear()
	if opt.has("hide"):
		# what does a layer cost? The numbers without it tell
		for part in String(opt.hide).split(","):
			(view.get(part) as Node3D).visible = false
	if opt.has("bias"):
		for x in view.buildings.find_children("*", "GeometryInstance3D", true, false):
			x.lod_bias = float(opt.bias)
	if opt.has("q"):
		view.set_quality(int(opt.q))
		vp.mesh_lod_threshold = [4.5, 3.0, 2.0][int(opt.q)]
	if opt.has("at"):
		var at_ := String(opt.at)
		if at_.begins_with("statue:"):
			var st := c.statues.all()[int(at_.trim_prefix("statue:"))]
			view.rig.fly_to(view.decor.items[int(st.id)][1].origin + Vector3(0, float(opt.get("up", "1.2")), 0), float(opt.dist), -1.0)
		var spot := view.rig.focus if at_.begins_with("statue:") else view.toys.where(at_.trim_prefix("toy:")) if at_.begins_with("toy:") else view.works.rail.spot() if at_ == "train" else (view.gates.center(at_.trim_prefix("gate:")) if at_.begins_with("gate:") else view.buildings.center_of(c.first(at_)))
		if not at_.begins_with("statue:"):
			view.rig.fly_to(spot + Vector3(0, float(opt.get("up", "0.8")), 0), float(opt.dist), -1.0)
	view.rig._process(0.016)
	if opt.has("sun"):
		# 0 shows what the painted ambient light does on its own
		view.world.atmosphere.sun.visible = float(opt.sun) > 0.0
		view.world.atmosphere.sun.shadow_enabled = float(opt.sun) > 1.0
	if opt.has("glow"):
		view.world.atmosphere.env.glow_enabled = opt.glow == "1"
	if opt.has("bg"):
		view.world.atmosphere.env.background_mode = int(opt.bg)
	if opt.has("weather"):
		c.weather.s.weather.kind = opt.weather
		view.sky.show_kind(opt.weather, true)
		for i in 120:
			view.crowd._process(0.1)
			view.sky._process(0.05)
		view.sky._star_wait = 0.0
	print("crowd us/frame ", (Time.get_ticks_msec() - t0) * 1000 / maxi(n, 1), " agents ", view.crowd.agents.size())

func _process(_d: float) -> void:
	frames += 1
	if opt.has("pals"):
		if frames == 3:
			_pals()
		return
	if opt.has("close"):
		if frames == 3:
			_closeups()
		return
	if frames == int(opt.wait):
		var rd := RenderingServer
		var r := vp.get_viewport_rid()
		print("draw calls ", rd.viewport_get_render_info(r, rd.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rd.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " + shadow ", rd.viewport_get_render_info(r, rd.VIEWPORT_RENDER_INFO_TYPE_SHADOW, rd.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " tris ", rd.viewport_get_render_info(r, rd.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rd.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " visible hamsters ", view.crowd.visible_count)
		vp.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + opt.out))
		print("SHOT ", opt.out)
		if opt.has("cost"):
			await _costs()
		get_tree().quit()


## Hides one layer after another and prints what each of them costs.
func _costs() -> void:
	var w := view.world
	var groups := {"terrain": w.region_nodes.values(), "nature": [w.nature], "cover": [w.cover], "buildings": [view.buildings], "decor": [view.decor], "crowd": [view.crowd], "traffic": [view.traffic], "life": [view.life], "fx": [view.fx], "clouds": w._clouds.values()}
	var all := await _count()
	print("ALL      ", all)
	for g: String in groups:
		var was := []
		for n: Node3D in groups[g]:
			was.append(n.visible)
			n.visible = false
		var c := await _count()
		var i := 0
		for n: Node3D in groups[g]:
			n.visible = was[i]
			i += 1
		print("%-9s draws %4d  shadow %4d  tris %7d  shadow tris %7d" % [g, all[0] - c[0], all[1] - c[1], all[2] - c[2], all[3] - c[3]])


func _count() -> Array:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var rd := RenderingServer
	var r := vp.get_viewport_rid()
	var out := []
	for info: int in [rd.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, rd.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
		for t: int in [rd.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, rd.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			out.append(rd.viewport_get_render_info(r, t, info))
	return out


## close="field market bakery" zoom=13 cols=6: one small picture per place, workers put to work first.
func _closeups() -> void:
	var c := view.city
	var pics: Array[Image] = []
	for t: String in opt.close.split(" ", false):
		var b: Building = null
		for o in c.s.buildings:
			if o.type == t and (b == null or o.workers.size() > b.workers.size()):
				b = o
		if b == null:
			print("no ", t)
			continue
		for i in b.workers.size():
			var a: Agent = view.crowd.by_rid[b.workers[i]]
			a.clear_plan()
			a.hidden = false
			var s := view.crowd.brain.spot(b, i)
			a.pos = s[0]
			a.yaw = s[1]
			a.want_yaw = s[1]
			a.tool = view.crowd.gear(b.def.get("tool", ""))
			a.steps = [["do", Agent.CLIP.get(b.def.get("clip", "idle"), 0), 60.0]]
		view.rig.fly_to(view.buildings.center_of(b) + Vector3(0, 0.6, 0), float(opt.get("zoom", "13")), -1.0)
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var w := im.get_width()
		im = im.get_region(Rect2i(0, (im.get_height() - w) / 2, w, w))
		im.resize(420, 420, Image.INTERPOLATE_LANCZOS)
		pics.append(im)
	var cols := mini(int(opt.get("cols", "6")), pics.size())
	var out := Image.create_empty(cols * 424, ceili(pics.size() / float(cols)) * 424, false, Image.FORMAT_RGB8)
	for i in pics.size():
		out.blit_rect(pics[i], Rect2i(0, 0, 420, 420), Vector2i(i % cols, i / cols) * 424)
	out.save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out)
	get_tree().quit()


## pals="ride tail side hug pose help bench nap" zoom=9 cols=4: friends and little ones, one picture each.
func _pals() -> void:
	var c := view.city
	var crowd := view.crowd
	var brain := crowd.brain
	var pics: Array[Image] = []
	var kid: Agent = null
	for r in c.s.residents:
		if r.kid > 0.0:
			kid = crowd.by_rid[r.id]
	var carer: Agent = crowd.by_rid[c.pop.by_id(kid.rid).carers[0]]
	var pal: Agent = crowd.by_rid[c.pop.by_id(kid.rid).carers[1]]
	var bare: String = opt.get("bare", "")
	for what: String in opt.pals.split(" ", false):
		var hall := view.buildings.center_of(c.first("town_hall"))
		var at := view.moments.clearing(2, hall, 16.0)
		if at == Vector3.INF:
			at = view.moments.clearing(1, hall, 24.0)
		for a: Agent in [kid, carer, pal]:
			a.clear_plan()
			a.pose = false
			a.hidden = false
			a.tool = -1
			a.cargo = -1
			a.plan = ""
			crowd.dress(a, c.pop.by_id(a.rid))
			if bare != "" or what == "ride":
				a.hat = -1 if not a.kid else a.hat
			a.play(Agent.IDLE)
		carer.pos = at
		pal.pos = at + Vector3(1.4, 0, 0.6)
		kid.pos = at + Vector3(-0.8, 0, 0.5)
		var time := 2.6
		var who := carer
		match what:
			"ride", "tail":
				carer.steps = [["go", brain._near_tile(carer, 9.0)], ["go", brain._near_tile(carer, 9.0)], ["do", Agent.TALK, 9.0]]
				crowd.join(kid, carer, Agent.RIDE if what == "ride" else Agent.TAIL, 60.0)
				pal.steps = [["do", Agent.WAVE, 30.0]]
			"side":
				brain._promenade(carer, pal)
				crowd.join(kid, carer, Agent.TAIL, 60.0)
				time = 3.4
			"hug":
				kid.steps = [["do", Agent.CHEER, 30.0]]
				brain._talk(carer, pal, true)
				time = 0.0
				for i in 400:
					crowd._process(0.03)
					if carer.clip == Agent.HUG and carer.blend >= 1.0:
						break
				for i in 30:
					crowd._process(0.03)
			"pose":
				brain.model(carer, true)
				kid.steps = [["do", Agent.WOW, 30.0]]
				pal.steps = [["face", atan2(-1.4, -0.6)], ["do", Agent.CHEER, 30.0]]
			"help":
				carer.steps = [["face", view.rig.yaw + 0.5], ["tool", crowd.gear("hammer")], ["do", Agent.HAMMER, 40.0]]
				pal.steps = [["do", Agent.IDLE, 40.0]]
				crowd.join(kid, carer, Agent.TAIL, 60.0)
				for i in 300:
					crowd._process(0.05)
					if kid.clip == Agent.HAMMER:
						break
				time = 0.4
			"bench":
				brain._bench(carer, pal)
				kid.steps = [["do", Agent.SIT, 60.0]]
				time = 14.0
			"nap":
				kid.steps = [["face", view.rig.yaw], ["do", Agent.SLEEP, 60.0]]
				who = kid
		for i in int(time / 0.03):
			crowd._process(0.03)
			view.world.atmosphere.city_time += 0.03
		view.rig.closest = 5.0
		view.rig.fly_to(who.pos, float(opt.get("zoom", "8")), -1.0)
		view.rig._process(0.001)
		crowd._process(0.001)
		crowd.set_process(false)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		pics.append(vp.get_texture().get_image())
		crowd.set_process(true)
	var cols := int(opt.get("cols", "4"))
	var n := pics[0].get_size()
	var sheet := Image.create(n.x * cols, n.y * ceili(pics.size() / float(cols)), false, pics[0].get_format())
	for i in pics.size():
		sheet.blit_rect(pics[i], Rect2i(Vector2i.ZERO, n), Vector2i(i % cols * n.x, i / cols * n.y))
	sheet.save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out)
	get_tree().quit()
