extends Node
## Interface screenshots from the real main scene.
## tools/g.sh ui stage=mid out=shots/ui.png shots="hud build build:decor building:mill people" size=1080x2280 cols=5 scale=0.4
var opt := {"stage": "mid", "out": "shots/ui.png", "shots": "hud", "size": "1080x2280", "cols": "5", "scale": "0.42", "lang": "pl", "time": "0.42", "wait": "0.9"}
var vp: SubViewport
var main: Node


func _ready() -> void:
	# a script error inside the coroutine must end the run at once, not at the time limit
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if main == null:
			printerr("SHOT FAILED: the main scene never started")
			get_tree().quit(1))
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Game.autosave = false
	Moments.folder = "user://album_test"
	Prefs.path = "user://prefs_test.cfg"
	Prefs.data.quality = 2
	Prefs.data.lang = opt.lang
	Loc.set_lang(opt.lang)
	Audio.muted = true
	if opt.stage == "new":
		Game.adopt(City.found("Chomikowo", Time.get_unix_time_from_system()))
	elif String(opt.stage).begins_with("file:"):
		var st := CityState.from_dict(SaveFile.new(ProjectSettings.globalize_path("res://" + String(opt.stage).trim_prefix("file:"))).read())
		var now := Time.get_unix_time_from_system()
		for r: Resident in st.residents:
			if r.kid > 0.0:
				r.kid += now - st.last_seen
		st.created += now - st.last_seen
		st.last_seen = now
		var c := City.new(st)
		c.set_now(now)
		Game.adopt(c)
	else:
		var c := DemoCity.make(opt.stage)
		c.s.flags["wound"] = true
		Game.adopt(c)
	var sz: PackedStringArray = opt.size.split("x")
	vp = SubViewport.new()
	vp.size = Vector2i(int(sz[0]), int(sz[1]))
	vp.own_world_3d = true
	vp.handle_input_locally = true
	vp.gui_embed_subwindows = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	main = load("res://src/main/main.tscn").instantiate()
	vp.add_child(main)
	await _pause(0.4)
	var at: Atmosphere = main.view.world.atmosphere
	at.running = false
	at.time_of_day = float(opt.time)
	for i in 300:
		main.view.crowd._process(0.1)
		main.view.traffic._process(0.1)
	await _pause(0.9)
	var pics: Array[Image] = []
	for spec: String in opt.shots.split(" ", false):
		await _do(spec)
		await _pause(float(opt.wait))
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(int(im.get_width() * float(opt.scale)), int(im.get_height() * float(opt.scale)), Image.INTERPOLATE_LANCZOS)
		pics.append(im)
	var cols := mini(int(opt.cols), pics.size())
	var rows := ceili(pics.size() / float(cols))
	var w := pics[0].get_width()
	var h := pics[0].get_height()
	var sheet := Image.create_empty(cols * (w + 12) - 12, rows * (h + 12) - 12, false, Image.FORMAT_RGB8)
	sheet.fill(Color("33302c"))
	for i in pics.size():
		sheet.blit_rect(pics[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * (w + 12), (i / cols) * (h + 12)))
	sheet.save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out, " ", sheet.get_width(), "x", sheet.get_height())
	get_tree().quit()


## ride:12 = the invited pairs after 12 seconds, train:8, fly:6, star[:2] = the constellation as soon as it is sewn (after 2 others)
func _work(p: PackedStringArray) -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var t := float(p[1]) if p.size() > 1 else 9.0
	match p[0]:
		"ride":
			c.s.works.ride = 0.0
			c.works.ride()
			ui.watch_ride()
			await _pause(t)
		"train":
			ui.ride_train()
			await _pause(t)
		"fly":
			ui.look_at_building(c.first("balloon"), 30.0)
			await _pause(1.0)
			c.stories.launch(0)
			ui.watch_balloon()
			await _pause(t)
		"star":
			for i in int(p[1]) if p.size() > 1 else 0:
				c.s.works.drawn = -1
				c.works.draw(c.works.next_star())
			c.s.works.drawn = -1
			ui.open("sky")
			await _pause(0.6)
			ui.sheet.map.finish()
			await _pause(3.4)


func _pause(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _do(spec: String) -> void:
	var p := spec.split(":", true)
	var ui: GameUi = main.ui
	var c := Game.city
	match p[0]:
		"hud":
			ui.close()
		"building":
			var b: Building = null
			for x in c.s.buildings:
				if x.type == p[1] and (b == null or x.level > b.level):
					b = x
			ui.show_building(b)
		"spec", "paint":
			for x in c.s.buildings:
				if x.type == p[1]:
					if p.size() > 2:
						x.spec = "" if p[2] == "none" else p[2]
						main.view.buildings.sync()
					ui.look_at_building(x)
					ui.open(p[0], x.id)
					break
		"resident":
			ui.show_resident(c.s.residents[int(p[1]) if p.size() > 1 else 0])
		"wardrobe":
			# wardrobe:3 dresses the fourth resident, wardrobe:3:crown begins with a piece tried on
			ui.open("wardrobe", c.s.residents[int(p[1])].id if p.size() < 3 else [c.s.residents[int(p[1])].id, p[2]])
			await _pause(1.6)
		"tab":
			ui.sheet.tab = p[1]
			ui.sheet._build_tabs()
			ui.sheet.rebuild()
		"coat":
			ui.sheet._coat = p[1]
			ui.sheet.rebuild()
		"kid":
			# kid shows the sheet of a little one, kid:card the welcome, kid:grow the choice, kid:due a bubble
			var small := c.bonds.kids()[0]
			if p.size() > 1 and p[1] in ["grow", "due"]:
				small.kid = c.now - Bonds.GROW - 5.0
			if p.size() > 1 and p[1] == "card":
				ui.card(func(v: VBoxContainer) -> void: Cards.kid(ui, v, small), 900.0)
			elif p.size() > 1 and p[1] == "grow":
				ui.card(func(v: VBoxContainer) -> void: Cards.grow(ui, v, small), 940.0)
			elif p.size() > 1 and p[1] == "due":
				ui.close()
				main.view.rig.fly_to(main.view.crowd.by_rid[small.id].pos, 15.0, -1.0)
				ui.overlay.refresh()
			else:
				ui.show_resident(small)
		"rename":
			ui.card(func(v: VBoxContainer) -> void: Cards.rename(ui, v, c.s.residents[2]), 860.0)
		"toy":                            # toy:duck, toy:duck:0 without it, toy:duck:rest
			if p.size() > 2 and p[2] == "rest":
				c.toys.let_run(p[1], false)
			elif p.size() > 2:
				c.s.toys.erase(p[1])
			ui.open("toys", p[1])
		"statue":                         # statue:1, statue:1:<pose>
			var st: Dictionary = c.statues.all()[int(p[1])]
			if p.size() > 2:
				c.statues.pose(int(st.id), p[2])
			ui.open("statue", int(st.id))
		"level_at":
			c.s.level = int(p[1])
			c.touch()
		"rare":
			c.s.coats.seen.erase(p[1])
			c.coats.come(p[1])
		"friend":
			# somebody with friends of both kinds
			for r in c.s.residents:
				if c.bonds.soulmate(r.id) and c.bonds.friends(r.id).size() > 1 and r.hero == "":
					ui.show_resident(r)
					break
		"wish":
			# wish:kid, wish:friend or wish:wear for the first who can have it
			for r in c.s.residents:
				var pals := c.bonds.friends(r.id)
				if r.hero == "" and r.kid == 0.0 and pals.size() > 0:
					r.wish = {kind = p[1], of = pals[0] if p[1] != "wear" else "cape", n = 1.0}
					ui.show_resident(r)
					break
		"decorx":
			ui.open("decor", c.s.decor[0].id)
		"place":
			# place:theatre with full stores, place:theatre:poor without
			if p.size() < 3:
				c.s.seeds += 1e7
				for g in c.s.stock.size():
					c.s.stock[g] = c.eco.cap
			ui.place(main.placer.build.bind(p[1]))
		"deco":
			ui.place(main.placer.decorate.bind(p[1]))
		"pave":
			ui.place(main.placer.pave.bind(1))
		"move":
			for x in c.s.buildings:
				if x.type == p[1]:
					ui.place(main.placer.move.bind(x))
					break
		"back":
			c.s.last_seen = c.now - float(p[1]) * 3600.0
			main._on_returned(c.catch_up(c.now))
		"levelup":
			var l := c.s.level + 1
			c.happened.emit("level", {level = l, seeds = 1200.0, acorns = 1, unlocks = c.progress.unlocks_at(l)})
		"treasure":
			c.happened.emit("treasure", {id = Defs.treasure_ids[int(p[1])], fresh = true})
		"region":
			ui.card(func(v: VBoxContainer) -> void: Cards.region(ui, v, p[1]), 920.0)
		"hero":
			c.s.heroes[p[1]] = true
			c.pop.arrive(p[1])
			ui.card(func(v: VBoxContainer) -> void: Cards.hero(ui, v, p[1]), 900.0)
		"ask":
			ui.ask(Loc.t("bld.remove.ask", [Loc.t("b.mill")]), Loc.t("bld.remove.back", ["120 pestek"]), Loc.t("bld.remove"), func() -> void: pass, "b_mill_1")
		"dismiss":
			ui.dismiss()
		"goal":
			c.s.goal = int(p[1])
			ui.hud.refresh()
		"paw":
			ui.guide.show_goal(true)
		"cam":
			main.view.rig.fly_to(Vector3(float(p[1]), 0, float(p[2])), float(p[3]))
		"tap":
			main._on_tap(Vector2(float(p[1]), float(p[2])))
		"ride", "train", "fly", "star":
			await _work(p)
		"wound":
			c.wind_clock()
		"scene":
			# scene:band plays it in front of the camera, scene:band:snap photographs it as well
			main.view.world.atmosphere.time_of_day = {"day": 0.46, "any": 0.44, "dusk": 0.79, "night": 0.95}[Defs.moment_of[p[1]].when]
			main.view.world.atmosphere.apply()
			main.view.moments.clear()
			var sc: StreetScene = main.view.moments.start(p[1])
			if sc == null:
				print("NO PLACE for ", p[1])
				return
			main.view.rig.fly_to(sc.at, 24.0, -1.0)
			for i in 260:
				main.view.crowd._process(0.066)
				sc._process(0.066)
			ui.overlay.refresh()
			if p.size() > 2:
				ui.snap(sc)
		"poor":
			# empty stores and purse
			c.s.seeds = 900.0
			for i in c.s.stock.size():
				c.s.stock[i] = minf(c.s.stock[i], 12.0)
			c.update_rates()
			ui.hud.refresh()
		"pin":
			# pin:up:mill, pin:region:sad, pin:build:theatre hang a note on the board, pin:none clears it
			ui.close()
			if p[1] == "none":
				while c.s.plans.size() > 0:
					c.shelf.take_down(0)
			elif p[1] == "up":
				c.shelf.pin("up", c.first(p[2]).id)
			elif p[1] == "region":
				c.shelf.pin("region", p[2])
			else:
				c.shelf.pin("build", p[2], c.grid.find_spot(int(Defs.building[p[2]].size), Vector2i(52, 70), Defs.building[p[2]].region, 0), 0)
				main.view.rig.fly_to(Vector3(c.s.plans[-1].pos.x + 1.5, 0, c.s.plans[-1].pos.y + 1.5), 18.0, -1.0)
			ui.hud.refresh()
		"dyes":
			ui.open("paint", p[1])
		"gate":
			# gate:<region>:<theme> while it is being placed
			ui.close()
			c.s.districts.erase(p[1])
			c.s.seeds = maxf(c.s.seeds, 4e6)
			c.touch()
			c.refresh()
			main.view.gates.sync()
			ui.place(ui.placer.gate.bind(p[1], p[2]))
		"district":
			# district:<region>[:<theme, or none to take the gate away>[:change]]
			ui.close()
			var reg := p[1] if p.size() > 1 else "polana"
			if p.size() > 2 and p[2] == "none":
				c.s.districts.erase(reg)
			elif p.size() > 2 and p[2] != "":
				c.s.districts[reg] = {theme = p[2], pos = c.s.districts[reg].pos if c.s.districts.has(reg) else c.grid.find_spot(3, Vector2i(48, 70), reg, 0), rot = 0, best = 3, stage = 3, day = c.day}
			c.touch()
			c.refresh()
			main.view.gates.sync()
			ui.open("district", reg)
			if p.size() > 3:
				ui.sheet.changing = true
				ui.sheet.rebuild()
		"feast":
			# feast:winter:1:work[:years] sets the stage and opens the panel; the third word may be work, held,
			# bare (no sheet, bubble only), none (no square), year, festyn, party (runs for some seconds) or card
			var how := p[3] if p.size() > 3 else ""
			ui.close()
			c.s.created = floorf(c.now / 86400.0) * 86400.0 - 86400.0 * Defs.SEASON_ORDER.find(p[1])
			c.season = p[1]
			main.view.world.atmosphere.set_season(p[1], true)
			var e: Dictionary = c.s.feasts[p[1]]
			e.merge({step = int(p[2]), left = 0.0, look = 0, n = int(p[4]) if p.size() > 4 else 0, day = c.day if how == "held" else -1, prices = [], tried = {"0": true} if p.size() > 4 else {}}, true)
			for g in c.eco.n:
				c.s.stock[g] = c.eco.cap * 0.6
			if how == "work":
				e.left = float(c.feasts.plan().steps[int(p[2])].time) * 0.4
			if how == "none":
				c.remove(c.feasts.square())
			main.view.feasts.sync()
			main.view.crowd.sync()
			main.view.rig.fly_to(main.view.feasts.center() if how != "none" else Vector3(48, 0, 62), 20.0, -1.0)
			ui.overlay.refresh()
			if how == "party":
				c.feasts.party()
				await _pause(float(p[5]) if p.size() > 5 else 12.0)
			elif how == "card":
				ui._feast_over({season = p[1], look = 0, n = e.n + 1, acorns = 3, decor = c.feasts.plan().decor[mini(e.n, 2)]} if e.n < 3 else {season = p[1], look = 0, n = e.n + 1, acorns = 5, ideas = 140.0})
			elif how == "festyn_card":
				ui._feast_over({ribbon = "joy", festyn = true})
			elif how != "bare":
				if how == "sheet":
					main.view.rig.fly_to(Vector3(30, 0, 40), 44.0, -1.0)      # the sheet finds its square by itself
				elif how != "none":
					ui.look_at_building(c.feasts.square())
				ui.open("feast", how if how in ["year", "festyn"] else null)
		"guest":
			# guest:jez stands at the camp, guest:jez:come:1.5 is seen on the way in, guest:jez:talk opens the
			# conversation, guest:jez:pick:1 answers; a number at the end of the id is the chapter (jez2)
			var who := p[1].rstrip("0123")
			var part := int(p[1].trim_prefix(who)) if p[1] != who else 0
			ui.close()
			if c.guests.here():
				c.guests._leave()
				main.view.visitors._drop()
			c.s.guests.met.erase(who)
			if part > 0:
				c.s.guests.met[who] = {picks = [0, 1, 0].slice(0, part), visits = part}
			c.guests.come(who)
			var vis: Visitors = main.view.visitors
			if p.size() > 2 and p[2] == "come":
				for i in int(float(p[3]) * 30.0):
					vis._process(1.0 / 30.0)
				main.view.rig.fly_to(vis.subject(), float(opt.get("near", "13")), -1.0)
				main.view.rig.follow = func() -> Variant: return vis.subject()
			elif p.size() > 2:
				ui.quick("guest")
				if p[2] == "pick":
					await _pause(0.6)
					ui.sheet._choose(int(p[3]), ui.sheet.spots["answer:" + p[3]])
				await _pause(3.6)
			else:
				vis.settle()
				main.view.rig.fly_to(vis.subject(), float(opt.get("near", "15")), -1.0)
				for i in 40:
					main.view.crowd._process(0.1)
			ui.overlay.refresh()
		"postcard":
			ui.close()
			for g: Dictionary in Defs.guests.slice(0, int(p[1])):
				c.s.guests.met[g.id] = {picks = [0, 1, 0], visits = 3}
			if int(p[1]) >= 8 and p.size() > 2:
				ui.card(func(v: VBoxContainer) -> void: Cards.postcard(ui, v), 960.0)
			else:
				ui.open("guests")
		"weather":
			c.weather.begin(p[1])
			main.view.sky.show_kind(p[1], true)
		"toast":
			ui.toast(Loc.t("toast.resident", ["Pyza"]), "", c.s.residents[0])
			ui.toast(Loc.t("toast.boost", ["100%"]), Ui.G_BOOST)
		"scroll":
			ui.sheet.scroll.scroll_vertical = int(p[1])
		"clean":
			# the bare town without the interface
			ui.root.modulate.a = 0.0
			ui.overlay.visible = p.size() > 1
		"none":
			pass
		"way":
			# a house on the only way somewhere: way:mill
			c.s.seeds += 1e7
			for g in c.s.stock.size():
				c.s.stock[g] = c.eco.cap
			ui.place(main.placer.build.bind(p[1]))
			var n: int = main.placer.size
			for i in 96 * 96:
				var at := Vector2i(i % 96, i / 96)
				if c.grid.check_house(Rect2i(at, Vector2i(n, n))) == "way":
					main.placer._put(at, 0)
					main.view.rig.fly_to(Vector3(at.x + n * 0.5, 1.0, at.y + n * 0.5), 20.0, -1.0)
					break
		"cut":
			# a house with no way to the clock, as a town from an older version may have one: cut:mill
			var shut := c.first(p[1])
			for i in c.net.rim(c.net.star, c.net.tiles_of(shut.rect())):
				c.net.star.set_point_disabled(i, true)
			ui.show_building(shut)
		_:
			if main.placer.active():
				main.placer.cancel()
			var arg: Variant = p[1] if p.size() > 1 else null
			ui.open(p[0], arg)
