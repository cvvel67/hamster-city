extends Node
## Plays the game through the glass: real touch events on the real main scene, no shortcuts.
## tools/g.sh play part=start|hands|menus|guest|family|feast|plans|works|district|toys|statue [shots=1] [size=1280x720]     every part founds its own town and prints PASS / FAIL lines
var opt := {"part": "start", "shots": "0", "pace": "3", "size": "540x1140"}
var main: Node
var bad := 0
var good := 0
var taps := 0
var pics: Array[Image] = []
var _done := false
var trap := ErrorTrap.set_up()
var _beat := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Game.autosave = false
	Moments.folder = "user://album_test"
	Prefs.path = "user://prefs_test.cfg"
	Prefs.data.lang = "pl"
	Prefs.data.quality = 0 if opt.shots == "0" else 1
	Loc.set_lang("pl")
	Audio.muted = true
	var sz: PackedStringArray = opt.size.split("x")
	get_window().size = Vector2i(int(sz[0]), int(sz[1]))
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _run() -> void:
	# this node stays outside the current scene, so language changes may reload the game
	reparent(get_tree().root)
	get_tree().current_scene = null
	if opt.part == "start":
		Game.adopt(City.found("Chomikowo", Time.get_unix_time_from_system()))
	else:
		var c := DemoCity.make("late" if opt.part.begins_with("buttons") and opt.size == "540x1140" else "mid")
		c.s.flags["wound"] = true
		c.s.flags["named"] = true
		Game.adopt(c)
	Input.emulate_touch_from_mouse = false      # as the engine leaves it on a laptop with a touch screen
	get_tree().change_scene_to_file("res://src/main/main.tscn")
	await _wait(0.2)
	await _until(func() -> bool:
		main = get_tree().current_scene
		return main != null and main.get("ui") != null and main.ui != null and main.ui.guide != null, 12.0)
	await _until(func() -> bool: return not is_instance_valid(main._splash), 8.0)
	await _wait(0.2)
	Engine.time_scale = 9.0 if opt.part.begins_with("buttons") else float(opt.pace)
	await call("_part_" + opt.part)
	_finish()


## A script error silently ends a coroutine, so a test without progress has to end itself.
func _process(_dt: float) -> void:
	if not _done and Time.get_ticks_msec() - _beat > 13000:
		check(false, "the test got stuck")
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	Engine.time_scale = 1.0
	var said := trap.take()
	check(said.is_empty(), "the engine complained %d times: %s" % [said.size(), said.slice(0, 4)])
	if pics.size() > 0:
		var w := pics[0].get_width()
		var h := pics[0].get_height()
		var sheet := Image.create_empty(pics.size() * (w + 8) - 8, h, false, Image.FORMAT_RGB8)
		for i in pics.size():
			sheet.blit_rect(pics[i], Rect2i(0, 0, w, h), Vector2i(i * (w + 8), 0))
		sheet.save_png(ProjectSettings.globalize_path("res://shots/play_%s.png" % opt.part))
	print("PLAY %s %s: %d passed, %d failed, %d taps" % [opt.part, opt.size, good, bad, taps])
	get_tree().quit(1 if bad > 0 else 0)


# --- hands ------------------------------------------------------------------------------------------

func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _until(f: Callable, limit := 6.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await get_tree().process_frame
	return false


func _k() -> Vector2:
	return Vector2(get_window().size) / get_viewport().get_visible_rect().size


func _touch(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p * _k()
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _move(from: Vector2, to: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to * _k()
	e.relative = (to - from) * _k()
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _mouse(a: Vector2, b: Vector2) -> void:
	_beat = Time.get_ticks_msec()
	for step in 8:
		var move := step > 0 and step < 7
		var e: InputEventMouse = InputEventMouseMotion.new() if move else InputEventMouseButton.new()
		e.position = a.lerp(b, minf(step / 6.0, 1.0)) * _k()
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if step < 7 else 0
		if move:
			e.relative = (b - a) / 6.0 * _k()
		else:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = step == 0
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame


func tap(p: Vector2) -> void:
	taps += 1
	_beat = Time.get_ticks_msec()
	_touch(p, true)
	await _wait(0.04)
	_touch(p, false)
	await _wait(0.12)


func hold(p: Vector2, t: float) -> void:
	_touch(p, true)
	await _wait(t)


func drag(a: Vector2, b: Vector2, steps := 10, release := true) -> void:
	_touch(a, true)
	await _wait(0.03)
	var last := a
	for i in steps:
		var p := a.lerp(b, (i + 1.0) / steps)
		_move(last, p)
		last = p
		await get_tree().process_frame
	await _wait(0.08)
	if release:
		_touch(b, false)
		await _wait(0.08)


func tap_node(c: Control) -> void:
	await tap(c.get_global_rect().get_center())


func button(text: String) -> Btn:
	return _find(get_tree().root, text)


func _find(n: Node, text: String) -> Btn:
	if n is Btn and n.is_visible_in_tree():
		for l in n.find_children("*", "Label", true, false):
			if l.text == text:
				return n
	for c in n.get_children():
		var r := _find(c, text)
		if r:
			return r
	return null


func check(ok: bool, what: String) -> bool:
	_beat = Time.get_ticks_msec()
	if ok:
		good += 1
		print("PASS ", what)
	else:
		bad += 1
		print("FAIL ", what)
	return ok


func snap() -> void:
	if opt.shots == "0" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(330, int(330.0 * im.get_height() / im.get_width()), Image.INTERPOLATE_LANCZOS)
	pics.append(im)


# --- part 1: a newcomer who only follows the paw -----------------------------------------------------------

## Interface elements that would swallow a tap.
func _under(p: Vector2) -> Array:
	var out := []
	for x: Control in main.ui.root.find_children("*", "Control", true, false):
		if x.is_visible_in_tree() and x.mouse_filter == Control.MOUSE_FILTER_STOP and x.get_global_rect().has_point(p):
			out.append(String(main.ui.root.get_path_to(x)))
	return out


func _part_start() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	check(await _until(func() -> bool: return ui.modal != null), "the first card opens")
	await _wait(0.5)
	await snap()
	var go := button("Zaczynamy")
	check(go != null, "start button is there")
	if go == null:
		return
	await tap_node(go)
	check(await _until(func() -> bool: return ui.modal == null), "the first card closes")
	var began := c.now
	var seen := {}
	var t0 := Time.get_ticks_msec()
	var lately := [-1, 0]
	while c.s.goal < Guide.TEACH and Time.get_ticks_msec() - t0 < 36000:
		await _wait(0.1)
		if ui.modal:
			await _wait(0.35)
			await snap()
			var b: Btn = null
			for x in ui.modal.find_children("*", "", true, false):
				if x is Btn:
					b = x
			if b:
				await tap_node(b)
			continue
		var p: Vector2 = ui.guide._target()
		if p != Vector2.INF:
			if not seen.has(c.s.goal):
				seen[c.s.goal] = true
				await _wait(0.25)
				await snap()
			await tap(p)
			if c.s.goal != lately[0]:
				lately = [c.s.goal, 0]
			lately[1] += 1
			if OS.has_environment("PAW"):
				print("PAW goal %d at %s sheet %s placing %s under %s" % [c.s.goal, p.round(), ui.kind, main.placer.active(), _under(p)])
			if lately[1] == 14:
				print("INFO the paw keeps pointing at %s (screen %s, sheet '%s', goal %s, under it: %s)" % [p, ui.root.size, ui.kind, c.progress.goal().get("kind", ""), _under(p)])
	check(c.s.goal >= Guide.TEACH, "following the paw finishes the first %d goals (reached %d)" % [Guide.TEACH, c.s.goal])
	print("INFO town clock %.0f s, %d taps, level %d, %d buildings, %d residents, %.0f seeds" % [c.now - began, taps, c.s.level, c.s.buildings.size(), c.s.residents.size(), c.s.seeds])
	check(c.s.residents.size() >= 1, "hamsters moved in")
	check(taps < 60, "no more than 60 taps were needed (%d)" % taps)
	await snap()


# --- part 2: gestures in the town ------------------------------------------------------------------------

## A spot on the screen with free ground under it and to the right of it.
func _clear_ground() -> Vector2:
	var c := Game.city
	for y in range(500, 1500, 50):
		for x in range(80, 760, 50):
			var free := 0
			for i in 5:
				var t: Vector2i = main.placer.tile_at(Vector2(x + i * 40.0, y + i * 10.0))
				if c.grid.at(t) == 0 and main.view.world.map.has_flag(t, WorldMap.BUILD) and c.s.regions.has(c.grid.region_id(t)):
					free += 1
			if free == 5:
				return Vector2(x, y)
	print("INFO no clear ground on screen")
	return Vector2(540, 1100)


func _part_hands() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var rig: CameraRig = main.view.rig
	await _until(func() -> bool: return ui.modal == null)
	# a mouse is a finger, also where there is a touch screen
	var mouse_from := rig.t_focus
	await _mouse(Vector2(560, 900), Vector2(760, 740))
	check(rig.t_focus.distance_to(mouse_from) > 1.0, "the mouse pans the town")
	check(ui.sheet == null, "and opens nothing on the way")
	await _wait(0.4)
	rig.fly_to(main.view.buildings.center_of(c.first("town_hall")), 30.0, -1.0)
	await _wait(0.1)
	var mouse_hall := rig.cam.unproject_position(main.view.buildings.center_of(c.first("town_hall")) + Vector3(0, 0.5, 0))
	await _mouse(mouse_hall, mouse_hall)
	check(await _until(func() -> bool: return ui.kind == "building", 2.0), "a click opens the town hall")
	ui.close()
	await _wait(0.4)
	# pan
	var f := rig.t_focus
	check(_under(Vector2(560, 900)).is_empty(), "the middle of the town is free")
	await drag(Vector2(560, 900), Vector2(900, 620))
	check(rig.t_focus.distance_to(f) > 2.0, "one finger pans")
	check(ui.sheet == null and not main.placer.active(), "panning opens nothing")
	await _wait(0.4)
	# pinch and twist
	var d := rig.t_dist
	var y := rig.t_yaw
	var a := Vector2(440, 1000)
	var b := Vector2(640, 1000)
	_touch(a, true, 0)
	_touch(b, true, 1)
	await _wait(0.03)
	for i in 10:
		var na := a + Vector2(-14, -10)
		var nb := b + Vector2(14, 10)
		_move(a, na, 0)
		_move(b, nb, 1)
		a = na
		b = nb
		await get_tree().process_frame
	_touch(a, false, 0)
	_touch(b, false, 1)
	await _wait(0.2)
	check(rig.t_dist < d * 0.8, "pinch zooms in (%.1f -> %.1f)" % [d, rig.t_dist])
	check(absf(angle_difference(rig.t_yaw, y)) > 0.1, "two fingers turn the view")
	check(ui.sheet == null and not main.placer.active(), "pinching opens nothing and lifts nothing")
	# the same with the first finger on a building, held for a while
	rig.fly_to(main.view.buildings.center_of(c.first("town_hall")), 30.0, -1.0)
	await _wait(0.1)
	a = rig.cam.unproject_position(main.view.buildings.center_of(c.first("market")) + Vector3(0, 0.4, 0))
	b = a + Vector2(160, 40)
	_touch(a, true, 0)
	await _wait(0.03)
	_touch(b, true, 1)
	await _wait(0.6)
	check(not main.placer.active(), "two resting fingers do not lift the market")
	_touch(b, false, 1)
	_touch(a, false, 0)
	await _wait(0.2)
	check(ui.sheet == null and not main.placer.active(), "and letting go opens nothing")
	# tap on a building opens its sheet, dragging inside does not leak into the town
	rig.t_yaw = deg_to_rad(45.0)
	var mill: Building = null
	var at := Vector2.ZERO
	for x in c.s.buildings:
		# any workshop that is not hidden behind a neighbour
		if x.phase != Building.Phase.READY or not x.def.has("out") or x.size() > 3:
			continue
		rig.fly_to(main.view.buildings.center_of(x), 24.0, -1.0)
		await _wait(0.05)
		at = rig.cam.unproject_position(main.view.buildings.center_of(x) + Vector3(0, 0.5, 0))
		if main.view.buildings.pick(rig.cam, at) == x.id and main.view.decor.pick(rig.cam, at) <= 0 and not ui.overlay.pick(at) and main.view.pick_find(at) <= 0:
			mill = x
			break
	await _wait(0.4)
	at = rig.cam.unproject_position(main.view.buildings.center_of(mill) + Vector3(0, 0.5, 0))
	for i in 60:
		# somebody walking past in front of the door would be tapped instead
		if main.view.crowd.pick(at, 80.0) == null:
			break
		await _wait(0.1)
	await tap(at)
	check(ui.kind == "building" and ui.sheet and ui.sheet.arg == mill.id, "tapping the %s opens it (%s, bubble %s, find %d, scene %s, modal %s)" % [mill.type, ui.kind, ui.overlay.pick(at), main.view.pick_find(at), main.view.moments.pick(at, 74.0), ui.modal])
	await _wait(0.5)
	f = rig.t_focus
	await drag(ui.sheet.panel.get_global_rect().get_center(), ui.sheet.panel.get_global_rect().get_center() + Vector2(0, -200))
	check(rig.t_focus.distance_to(f) < 0.5, "dragging a sheet does not move the town")
	# back button closes it
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.3)
	check(ui.sheet == null, "the back button closes the sheet")
	# long press lifts the building, dragging moves the ghost, buttons turn and confirm
	await _wait(0.4)
	at = rig.cam.unproject_position(main.view.buildings.center_of(mill) + Vector3(0, 0.5, 0))
	var from := mill.pos
	await hold(at, 0.62 / Engine.time_scale + 0.1)
	check(main.placer.active() and main.placer.job == Placer.Job.MOVE, "long press lifts the building")
	_touch(at, false)
	await _wait(0.5)
	at = rig.cam.unproject_position(main.view.buildings.center_of(mill) + Vector3(0, 0.6, 0))
	var goal := c.grid.find_spot(mill.size(), mill.pos + Vector2i(3, 5), "", 0)
	var c3 := Vector3(goal.x + mill.size() * 0.5, main.view.world.map.height_of(goal), goal.y + mill.size() * 0.5)
	var tc: Vector2 = rig.cam.unproject_position(c3)
	var here: Vector2 = rig.cam.unproject_position(main.view.buildings.center_of(mill))
	await drag(here, here + (tc - here), 14)
	check(main.placer.tile != from, "dragging moves the ghost (%s -> %s)" % [from, main.placer.tile])
	var rot: int = main.placer.rot
	var turn := _round_with(ui.place_bar, Ui.G_TURN)
	check(turn != null, "turn button is there")
	if turn:
		await tap_node(turn)
		check(main.placer.rot != rot, "the turn button turns")
	if main.placer.why != "":
		main.placer._put(goal, main.placer.rot)
	var want: Vector2i = main.placer.tile
	await snap()
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.3)
	check(not main.placer.active() and mill.pos == want, "confirm puts it down (%s, wanted %s, reason '%s')" % [mill.pos, want, main.placer.why])
	# decoration, twice in a row
	var n := c.s.decor.size()
	await tap_node(ui.hud.nav.build)
	await _wait(0.4)
	check(ui.kind == "build", "the hammer opens the building menu")
	await tap_node(ui.sheet.spots["tab:decor"])
	await _wait(0.3)
	check(ui.sheet.tab == "decor", "tabs switch by touch")
	var before: int = ui.sheet.scroll.scroll_vertical
	var view: Rect2 = ui.sheet.scroll.get_global_rect()
	await drag(view.position + view.size * Vector2(0.4, 0.8), view.position + view.size * Vector2(0.4, 0.1), 12)
	await _wait(0.2)
	check(ui.sheet.scroll.scroll_vertical > before, "lists scroll with a finger")
	check(ui.sheet != null and not main.placer.active(), "scrolling does not press a card")
	for i in 2:
		await drag(view.position + view.size * Vector2(0.4, 0.1), view.position + view.size * Vector2(0.4, 0.95), 12)
		await _wait(0.4)
	await tap_node(ui.sheet.spots["card:flowerbed"])
	await _wait(0.4)
	check(main.placer.active() and main.placer.job == Placer.Job.DECOR, "a card starts decorating")
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.3)
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.3)
	check(c.s.decor.size() == n + 2, "two decorations were placed in a row (%d -> %d)" % [n, c.s.decor.size()])
	var stop := _round_with(ui.place_bar, Ui.G_CLOSE)
	await tap_node(stop)
	await _wait(0.4)
	check(not main.placer.active() and not ui.hud.tucked, "closing returns to the town")
	# paving with a stroke of a finger
	n = c.s.paving.size()
	var free := c.grid.find_spot(4, Vector2i(int(rig.focus.x), int(rig.focus.z)), "", 0)
	rig.fly_to(Vector3(free.x + 2.0, main.view.world.map.height_of(free), free.y + 2.0), 26.0)
	await _wait(0.5)
	ui.place(main.placer.pave.bind(1))
	await _wait(0.4)
	var g := _clear_ground()
	await drag(g, g + Vector2(160, 40), 12)
	check(c.s.paving.size() > n, "a stroke lays paving (%d tiles)" % (c.s.paving.size() - n))
	await snap()
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.3)
	# tapping a hamster opens the person
	var ag: Agent = null
	for x: Agent in main.view.crowd.agents:
		if not x.hidden and x.rid > 0 and (ag == null or x.pos.distance_to(rig.focus) < ag.pos.distance_to(rig.focus)):
			ag = x
	if check(ag != null, "somebody is in the street"):
		rig.follow = func() -> Vector3: return ag.pos
		rig.t_dist = 18.0
		await _wait(0.8)
		await tap(rig.cam.unproject_position(ag.pos + Vector3(0, 0.35, 0)))
		check(ui.kind == "resident", "tapping a hamster opens the person (%s)" % ui.kind)
		await _wait(0.3)
		await snap()
	if ui.sheet:
		main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# a street scene shows a camera, a tap on it fills a page of the album
	main.view.world.atmosphere.time_of_day = 0.46
	main.view.moments.clear()
	var sc: StreetScene = main.view.moments.start("bubbles")
	if sc == null:
		sc = main.view.moments.start("tag")
	if check(sc != null, "a scene starts in the street"):
		rig.follow = Callable()
		rig.fly_to(sc.at, 24.0)
		for i in 400:
			if sc.pretty():
				break
			main.view.crowd._process(0.066)
			sc._process(0.066)
		await _wait(0.8)
		ui.overlay.refresh()
		await _wait(0.4)
		var cam: Overlay.Bub = null
		for x in ui.overlay.bubbles():
			if x.kind == "moment" and x.seen:
				cam = x
		if check(cam != null, "a camera floats above it"):
			await tap(cam.at)
			await _wait(0.5)
			check(c.s.album.has(sc.id) and ui.modal, "a tap keeps the moment and shows the picture")
			await snap()
			main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await _wait(0.5)
			check(not ui.modal, "the picture closes")


# --- a traveller at the square -------------------------------------------------------------------------------

func _part_guest() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var rig: CameraRig = main.view.rig
	var v: Visitors = main.view.visitors
	await _until(func() -> bool: return ui.modal == null)
	c.s.guests = {now = {}, left = 1e9, met = {}, free = {}}
	c.guests.come("jez")
	check(await _until(func() -> bool: return ui.hud._side.has("guest") and ui.hud._side.guest.is_visible_in_tree(), 2.0), "a button with a portrait appears")
	check(await _until(func() -> bool: return v.here(), 20.0), "the guest walks to the square")
	# the figure itself
	rig.fly_to(v.subject(), 22.0)
	await _wait(0.7)
	await tap(rig.cam.unproject_position(v.root.position + Vector3(0, 0.6, 0)))
	await _wait(0.6)
	check(ui.kind == "guest", "tapping the guest starts the talk (%s)" % ui.kind)
	check(v.talking and rig.t_dist < CameraRig.MIN_DIST, "the camera leans in")
	await snap()
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	check(ui.sheet == null and not v.talking and c.guests.waiting(), "a talk can be left without an answer")
	check(rig.t_dist >= CameraRig.MIN_DIST, "the camera goes back")
	# the bubble above the head
	await _wait(0.5)
	ui.overlay.refresh()
	await _wait(0.3)
	var hit := false
	for x in ui.overlay.bubbles():
		if x.kind == "guest" and x.seen:
			hit = true
			await tap(x.at)
			break
	check(hit, "a bubble hangs above the guest")
	await _wait(0.6)
	check(ui.kind == "guest", "tapping the bubble starts the talk (%s)" % ui.kind)
	var talks := 0
	for part in 3:
		var pick := -1
		for i in c.guests.options().size():
			if pick < 0 and c.guests.why_not(i) == "" and ui.sheet.spots.has("answer:%d" % i):
				pick = i
		if not check(pick >= 0, "talk %d offers an answer" % (part + 1)):
			return
		await tap_node(ui.sheet.spots["answer:%d" % pick])
		await _wait(0.5)
		talks += 1
		check(c.guests.picks("jez").size() == talks and not c.guests.waiting(), "answer %d counts" % talks)
		var bye: Btn = ui.sheet.spots.get("bye")
		check(bye != null, "the guest replies")
		await snap()
		if bye:
			await tap_node(bye)
		await _wait(0.5)
		check(ui.sheet == null, "saying goodbye closes the talk")
		c.guests._leave()
		check(await _until(func() -> bool: return v.act == Visitors.Act.NONE, 8.0), "the guest walks away")
		await _wait(0.1)
		check(not ui.hud._side.has("guest") or not ui.hud._side.guest.is_visible_in_tree(), "the button leaves with the guest")
		if part < 2:
			c.guests.come("jez")
			ui.quick("guest")
			await _wait(0.6)
			check(ui.kind == "guest" and v.here(), "the next visit starts at once from the button")
	# the keepsake waits among the decorations and costs nothing
	check(c.decor_open(Defs.decor_of.cuckoo) and float(c.decor_cost("cuckoo").get("seeds", 1.0)) == 0.0, "the keepsake is free")
	await tap_node(ui.hud.nav.town)
	await _wait(0.4)
	await tap_node(ui.sheet.spots["door:guests"])
	await _wait(0.5)
	check(ui.kind == "guests", "the town sheet leads to the guest book (%s)" % ui.kind)
	var row: Btn = ui.sheet.spots["guest:jez"]
	ui.sheet.scroll.ensure_control_visible(row)
	await _wait(0.2)
	var high := row.size.y
	await tap_node(row)
	await _wait(0.4)
	check(ui.sheet.spots["guest:jez"].size.y > high + 100.0, "an entry unfolds all talks")
	await snap()


# --- part 5: friends, a little one, clothes, names -----------------------------------------------------------

func _part_family() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var rig: CameraRig = main.view.rig
	await _until(func() -> bool: return ui.modal == null)
	main.view.world.atmosphere.time_of_day = 0.42
	c.s.guests.left = 1e9
	# somebody with a friend, found through the list of residents
	var r: Resident = null
	for x in c.s.residents:
		if x.hero == "" and x.kid == 0.0 and x.wish.is_empty() and c.bonds.soulmate(x.id) and x.wear.is_empty():
			r = x
			break
	ui.show_resident(r)
	await _wait(0.6)
	check(_find(ui.sheet, Loc.t("bond.best")) != null, "the sheet shows an inseparable friend")
	await snap()
	# into the wardrobe
	await tap_node(ui.sheet.spots.dress)
	await _wait(0.8)
	var a: Agent = main.view.crowd.by_rid[r.id]
	check(ui.kind == "wardrobe" and a.pose, "the wardrobe opens and the hamster stands model")
	check(rig.t_dist < CameraRig.MIN_DIST, "the camera leans in")
	# something the town does not own yet: tried on, then bought
	c.s.wardrobe.erase("paper")
	c.s.seeds += 1e6
	ui.sheet.rebuild()
	await _wait(0.2)
	var t: Btn = ui.sheet.spots["wear:paper"]
	ui.sheet.scroll.ensure_control_visible(t)
	await _wait(0.2)
	await tap_node(t)
	await _wait(0.3)
	check(a.hat == main.view.crowd.gear("paper") and r.hat != "paper", "a hat can be tried on before it is bought")
	await snap()
	check(ui.sheet.spots.has("wear.buy"), "a price button appears")
	var bought := c.s.stat("clothes")
	await tap_node(ui.sheet.spots["wear.buy"])
	await _wait(0.3)
	check(r.hat == "paper" and c.s.wardrobe.has("paper") and c.s.stat("clothes") == bought + 1.0, "the hat is bought once and put on")
	# a colour and a surprise outfit
	await tap_node(ui.sheet.spots["tab:dye"])
	await _wait(0.3)
	var blobs := ui.sheet.find_children("*", "BaseButton", true, false).filter(func(n: Node) -> bool: return n.get("tone") is Color and n.get("on") != null)
	check(blobs.size() == 12, "twelve colours (%d)" % blobs.size())
	var was := r.cloth
	await tap_node(blobs[(was + 5) % 12])
	await _wait(0.3)
	check(r.cloth == (was + 5) % 12, "the cloth changes its colour")
	await tap_node(_find(ui.sheet, Loc.t("people.dice")))
	await _wait(0.3)
	await snap()
	await tap_node(_find(ui.sheet, Loc.t("wear.done")))
	await _wait(0.6)
	check(ui.kind == "resident" and not a.pose and rig.closest == CameraRig.MIN_DIST and rig.t_dist >= CameraRig.MIN_DIST, "done: back to the sheet, the hamster is free again")
	# a new name
	await tap_node(_find(ui.sheet, Loc.t("people.name")))
	await _wait(0.5)
	check(ui.modal != null, "the name card opens")
	var line: LineEdit = ui.modal.find_children("*", "LineEdit", true, false)[0]
	line.text = "  Kuleczka  "
	await tap_node(_find(ui.modal, Loc.t("wear.done")))
	await _wait(0.6)
	check(r.name == "Kuleczka" and ui.sheet.title == "Kuleczka", "the new name is everywhere (%s)" % r.name)
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# a little one is ready: bubble, sheet, choice
	var kid: Resident = c.bonds.kids()[0]
	kid.kid = c.now - Bonds.GROW - 1.0
	c.bonus["beds"] = 9
	var small: Agent = main.view.crowd.by_rid[kid.id]
	small.hidden = false
	rig.fly_to(small.pos, 16.0)
	rig.follow = func() -> Variant: return small.pos
	await _wait(0.8)
	var hit := false
	for i in 6:
		ui.overlay.refresh()
		await _wait(0.15)
		for x in ui.overlay.bubbles():
			if x.kind == "kid" and x.seen and not hit:
				hit = true
				await tap(x.at)
		if hit:
			break
	check(hit, "a sprout hangs above a little one who is ready")
	await _wait(0.6)
	check(ui.kind == "resident" and ui.sheet.r == kid, "tapping it opens the sheet (%s)" % ui.kind)
	c.bonus["beds"] = 9
	await _wait(0.2)
	await snap()
	await tap_node(ui.sheet.spots.grow)
	await _wait(0.5)
	var ways := ui.modal.find_children("*", "BaseButton", true, false).filter(func(n: Node) -> bool: return n is Btn) if ui.modal else []
	check(ways.size() == 4, "three ways and a later (%d)" % ways.size())
	await snap()
	if ways.size() == 4:
		c.bonus["beds"] = 9
		await tap_node(ways[2])
		await _wait(0.7)
		check(kid.kid == 0.0 and kid.raised and kid.talent != "", "the little one has grown up")
	# the collection of coats
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	await tap_node(ui.hud.nav.people)
	await _wait(0.4)
	await tap_node(ui.sheet.spots["tab:coats"])
	await _wait(0.4)
	var far: Btn = ui.sheet.spots["coat:gold"]
	ui.sheet.scroll.ensure_control_visible(far)
	await _wait(0.2)
	await tap_node(far)
	await _wait(0.3)
	check(ui.sheet._coat == "gold", "a silhouette tells its riddle")
	await snap()


# --- part 6: a feast from the first tap on the square to the prize ----------------------------------------------

func _bub(kind: String, id := 0) -> Vector2:
	main.ui.overlay.refresh()
	await _wait(0.15)
	for x in main.ui.overlay.bubbles():
		if x.kind == kind and x.seen and (id == 0 or x.id == id):
			return x.at
	return Vector2.INF


## Notes on the board: pinned with a finger, carried out by the town.
func _part_plans() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var view: CityView = main.view
	await _until(func() -> bool: return ui.modal == null)
	c.s.guests.left = 1e9
	c.s.flags["feast_day"] = c.day
	c.s.goal = 49                          # a quiet goal, nothing the shelf would save for
	var empty := func() -> void:
		c.s.seeds = 0.0
		for g in c.eco.n:
			c.s.stock[g] = 0.0
		c.update_rates()
	empty.call()
	var mill := c.first("mill")
	var level := mill.level
	ui.show_building(mill)
	await _wait(0.6)
	check(ui.sheet.spots.has("pin") and not ui.sheet.spots.has("upgrade"), "too poor to upgrade: the button offers a pin")
	await snap()
	await tap_node(ui.sheet.spots.pin)
	await _wait(0.3)
	check(c.s.plans.size() == 1 and c.shelf.find("up", mill.id) == 0, "one tap pins the note")
	check(ui.kind == "building" and ui.sheet.spots.has("pin"), "the panel stays, the note can be taken down here")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.5)
	var note: Note = ui.hud._notes.get_child(1) if ui.hud._notes.get_child_count() > 1 else null
	if not check(note != null and note.get_global_rect().size.x > 80.0, "a slip of paper hangs under the weather"):
		return
	check(ui.root.get_global_rect().encloses(note.get_global_rect()), "completely on the screen")
	await snap()
	await tap_node(note)
	await _wait(0.6)
	check(ui.kind == "plans" and ui.sheet.spots.has("plan:0"), "a tap on it opens the board")
	await snap()
	await tap_node(ui.sheet.spots["down:0"])
	await _wait(0.4)
	check(c.s.plans.is_empty() and ui.hud._notes.get_child_count() == 1, "taken down again")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# a plot for something that is too expensive
	var left := Defs.buildings.filter(func(d: Dictionary) -> bool: return c.can_build(d.id) == "cost" and not d.get("fixed", false))
	if not check(left.size() > 0, "something is left to build"):
		return
	var type: String = left[0].id
	ui.place(main.placer.build.bind(type))
	await _wait(0.6)
	check(main.placer.later() and not ui.place_bar.ok_button().disabled, "%s can be marked out" % type)
	await snap()
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.4)
	check(not main.placer.active() and c.s.plans.size() == 1 and c.count(type) == 0 or c.s.plans.size() == 1, "a plot instead of a building site")
	var p: Dictionary = c.s.plans[0]
	var n := int(Defs.building[type].size)
	view.rig.fly_to(Vector3(p.pos.x + n * 0.5, view.world.map.height_of(p.pos), p.pos.y + n * 0.5), 18.0, -1.0)
	await _wait(0.5)
	await snap()
	var at := view.rig.cam.unproject_position(Vector3(p.pos.x + n * 0.5, view.world.map.height_of(p.pos) + 0.3, p.pos.y + n * 0.5))
	check(view.plans.pick(view.rig.cam, at) == type, "the pegs stand in the grass")
	for i in 60:
		if view.crowd.pick(at, 80.0) == null and view.decor.pick(view.rig.cam, at) <= 0:
			break
		await _wait(0.1)
	await tap(at)
	await _wait(0.6)
	check(ui.kind == "plans", "tapping the plot opens the board (%s)" % ui.kind)
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# the goods arrive
	var before := c.s.buildings.size()
	c.s.seeds = 1e9
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	c.tick(1.0)
	await _wait(0.5)
	check(c.s.plans.is_empty() and c.s.buildings.size() == before + 1 and c.s.buildings[-1].pos == p.pos, "the building starts by itself on its plot")
	check(ui.hud._notes.get_child_count() == 1 and view.plans._plots.is_empty(), "note and pegs are gone")
	await snap()
	# the same goes for new land, but the player opens it
	empty.call()
	var far := ""
	for r: Dictionary in Defs.regions:
		if c.can_unlock(r.id) == "cost":
			far = r.id
			break
	if check(far != "", "there is land behind the clouds"):
		ui.open("map", far)
		await _wait(0.7)
		check(ui.sheet.spots.has("pin"), "the map offers a pin")
		await tap_node(ui.sheet.spots.pin)
		await _wait(0.3)
		check(c.shelf.find("region", far) == 0, "saving up for " + far)
		await snap()
		c.s.seeds = 1e9
		for g in c.eco.n:
			c.s.stock[g] = c.eco.cap
		c.tick(1.0)
		await _wait(0.4)
		check(not c.s.regions.has(far) and c.s.plans.size() == 1, "the clouds wait for the player")
		await tap_node(ui.sheet.spots.unlock)
		await _wait(0.5)
		check(c.s.regions.has(far) and c.s.plans.is_empty(), "opened, the note is gone")
	check(mill.level == level, "nobody touched the mill")


## A gate for the clearing: found on the map, chosen, carried, painted around, changed.
func _part_district() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var view: CityView = main.view
	await _until(func() -> bool: return ui.modal == null)
	c.s.guests.left = 1e9
	c.s.flags["feast_day"] = c.day
	c.s.flags["snap_hint"] = true
	c.s.goal = 49
	view.moments.held = true
	view.world.atmosphere.real_clock = false
	view.world.atmosphere.time_of_day = 0.42
	c.s.seeds = 1e9
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	c.s.districts.clear()
	for b in c.s.buildings:
		if b.type in Defs.district_of["craft"].fits:
			b.level = maxi(b.level, 5)
	c.grid.rebuild()
	c.touch()
	c.tick(0.5)
	view.gates.sync()
	await _wait(0.3)
	# --- the map: a name plate, then the district
	await tap_node(ui.hud.nav.map)
	await _wait(1.6)
	check(ui.kind == "map", "the map")
	for e: Dictionary in ui.overlay._plates(view.rig.cam):
		if e.id == "grzadka":
			await tap(e.rect.get_center())
	await _wait(0.3)
	check(ui.sheet.region == "grzadka", "a name plate can be tapped")
	for e: Dictionary in ui.overlay._plates(view.rig.cam):
		if e.id == "polana":
			await tap(e.rect.get_center())
	await _wait(0.3)
	if not check(ui.sheet.region == "polana" and ui.sheet.spots.has("district"), "the clearing has no character yet"):
		return
	await snap()
	await tap_node(ui.sheet.spots.district)
	await _wait(0.8)
	if not check(ui.kind == "district" and ui.sheet.spots.has("pick:play") and ui.sheet.pick == c.districts.best("polana"), "five characters, the best one is suggested"):
		return
	check(ui.root.get_global_rect().encloses(ui.sheet.get_global_rect()), "the sheet is on the screen")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["pick:play"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["pick:play"])
	await _wait(0.2)
	check(ui.sheet.pick == "play", "another one can be chosen")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["pick:craft"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["pick:craft"])
	await _wait(0.2)
	await snap()
	# --- the gate looks for a place by itself
	var seeds := c.s.seeds
	await tap_node(ui.sheet.spots.go)
	await _wait(0.6)
	if not check(main.placer.job == Placer.Job.GATE and main.placer.why == "" and not ui.place_bar.ok_button().disabled, "the ghost stands somewhere good (%s)" % main.placer.why):
		return
	await snap()
	var was: int = main.placer.rot
	await tap_node(ui.place_bar._turn)
	check(main.placer.rot != was, "it turns")
	await tap_node(ui.place_bar._turn)
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.5)
	check(not main.placer.active() and c.districts.theme("polana") == "craft" and c.s.seeds < seeds, "a gate for the craftsmen")
	await _until(func() -> bool: return c.districts.stage("polana") == 3, 2.0)
	check(c.districts.stage("polana") == 3 and view.gates.node("polana") != null, "with everything a finished district wears")
	await _wait(1.0)
	await snap()
	# --- the gate itself opens the sheet
	if ui.modal:
		ui.dismiss()
	ui.close()
	var find := func() -> Vector2:
		view.rig.fly_to(view.gates.center("polana"), 15.0, -1.0)
		await _wait(0.5)
		# somewhere on the gate that nobody is walking in front of
		for i in 80:
			for h: float in [2.9, 2.5, 2.1, 1.7, 1.3]:
				var p := view.rig.cam.unproject_position(view.gates.center("polana") + Vector3(0, h, 0))
				if view.gates.pick(view.rig.cam, p) == "polana" and view.crowd.pick(p, 80.0) == null and _under(p).is_empty():
					return p
			await _wait(0.05)
		return Vector2.INF
	var at: Vector2 = await find.call()
	if not check(at != Vector2.INF, "the gate can be reached with a finger"):
		return
	await tap(at)
	await _wait(0.7)
	if not check(ui.kind == "district" and ui.sheet.region == "polana" and ui.sheet.spots.has("gate.paint"), "tapping the gate shows its district (%s)" % ui.kind):
		return
	await snap()
	# --- something that is missing here comes over
	var kind := ""
	for t: String in Defs.district_of["craft"].fits:
		if not c.districts.have["polana"].has(t) and c.s.level >= Defs.unlock_level(t) and (c.can_build(t) == "" or ui.sheet.spare(c, t, "polana") != null):
			kind = t
	if check(kind != "", "something could still move in"):
		ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["kind:" + kind])
		await _wait(0.2)
		await tap_node(ui.sheet.spots["kind:" + kind])
		await _wait(0.6)
		check(main.placer.job in [Placer.Job.BUILD, Placer.Job.MOVE] and main.placer.type == kind and c.grid.region_id(main.placer.tile + Vector2i.ONE) == "polana", "%s is offered a place in this very district" % kind)
		check(main.placer.why == "", "a place where it can stand (%s)" % main.placer.why)
		await snap()
		await tap_node(ui.place_bar.ok_button())
		await _wait(0.5)
		check(not main.placer.active() and c.s.buildings.any(func(b: Building) -> bool: return b.type == kind and c.districts.region_of(b) == "polana"), "%s stands in the clearing" % kind)
	# --- one colour for all
	if ui.kind != "district":
		ui.open("district", "polana")
		await _wait(0.6)
	await tap_node(ui.sheet.spots["gate.paint"])
	await _wait(0.6)
	if check(ui.kind == "paint" and ui.sheet.spots.has("paint:mint" if Defs.paint_of.has("mint") else "paint:" + Defs.paints[1].id), "brushes and paint"):
		var col: String = "mint" if Defs.paint_of.has("mint") else Defs.paints[1].id
		await tap_node(ui.sheet.spots["paint:" + col])
		await _wait(0.3)
		await snap()
		await tap_node(ui.sheet.spots.go)
		await _wait(0.5)
		check(c.districts.painted("polana").all(func(b: Building) -> bool: return b.paint == col), "the whole clearing in one colour")
		check(ui.sheet == null, "and nothing covers the view")
	# --- another character
	ui.open("district", "polana")
	await _wait(0.6)
	await tap_node(ui.sheet.spots["gate.swap"])
	await _wait(0.3)
	check(ui.sheet.changing and ui.sheet.spots.go.disabled, "nothing to pay for what is already there")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["pick:garden"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["pick:garden"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots.go)
	await _wait(0.6)
	check(c.districts.theme("polana") == "garden" and ui.sheet.spots.has("gate.swap"), "now it is a garden quarter")
	await snap()
	# --- carried with a long press
	ui.close()
	await _wait(0.3)
	at = await find.call()
	if check(at != Vector2.INF, "the garden gate can be reached"):
		await hold(at, 0.9)
		_touch(at, false)
		await _wait(0.4)
		if check(main.placer.job == Placer.Job.MOVE_GATE, "a long press lifts it"):
			var pos: Vector2i = c.districts.at("polana").pos
			var tile: Vector2i = c.grid.find_spot(3, pos + Vector2i(4, 2), "polana", 0)
			main.placer._put(tile, 1)
			await _wait(0.2)
			await tap_node(ui.place_bar.ok_button())
			await _wait(0.5)
			check(c.districts.at("polana").pos == tile and view.gates.hidden == "" and view.gates.node("polana").visible, "and puts it down elsewhere")
	await snap()


## The great works: tickets for the carousel, a constellation sewn by hand, the station, a ride and a flight.
## A quiet town with full stores, nothing comes in between.
func _calm() -> void:
	var c := Game.city
	await _until(func() -> bool: return main.ui.modal == null)
	c.s.guests.left = 1e9
	c.s.flags["feast_day"] = c.day
	c.s.flags["snap_hint"] = true
	c.s.goal = 49
	main.view.moments.held = true
	main.view.world.atmosphere.real_clock = false
	main.view.world.atmosphere.time_of_day = 0.42
	c.s.seeds = 1e9
	c.s.ideas = 1e6
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap


## Something in the town that a finger can reach; `what` gives the point, `mine` tells whether it would be hit.
## When a house is in the way the camera goes around it.
func _reach(what: Callable, mine: Callable, dist := 14.0) -> Vector2:
	for i in 40:
		var at: Vector3 = what.call()
		main.view.rig.fly_to(at, dist, -1.0)
		if i % 6 == 5:
			main.view.rig.t_yaw += 0.9
		await _wait(0.12 if i > 0 else 0.6)
		_beat = Time.get_ticks_msec()
		for h: float in [0.3, 0.6, 0.0, 0.9, 1.3]:
			var p: Vector2 = main.view.rig.cam.unproject_position(what.call() + Vector3(0, h, 0))
			if mine.call(p) and not main.ui.overlay.pick(p) and main.view.pick_find(p) <= 0 and _under(p).is_empty():
				return p
	return Vector2.INF


# --- wind-up toys from the first purchase to a finished chore -------------------------------------------------

func _part_toys() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var view: CityView = main.view
	await _calm()
	for b in c.s.buildings:
		if b.type == "toy_shop":
			b.phase = Building.Phase.READY
			b.left = 0.0
	c.s.toys = {}
	c.s.finds.clear()
	c.s.find_timer = 1e9
	view.toys.sync()
	view.buildings.sync()
	c.touch()
	c.tick(0.5)
	await _wait(0.3)
	# --- a door in the town panel
	await tap_node(ui.hud.nav.town)
	await _wait(0.5)
	if not check(ui.kind == "town" and ui.sheet.spots.has("door:toys"), "the toys have a door in the town panel"):
		return
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["door:toys"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["door:toys"])
	await _wait(0.5)
	if not check(ui.kind == "toys" and ui.sheet.chosen == "mouse" and ui.sheet.spots.has("buy"), "the mouse is the first one to be had"):
		return
	check(ui.root.get_global_rect().encloses(ui.sheet.get_global_rect()), "the sheet is on the screen")
	await snap()
	await tap_node(ui.sheet.spots["toy:bear"])
	await _wait(0.2)
	check(ui.sheet.chosen == "bear" and c.toys.why_not("bear") == "level", "the others introduce themselves too")
	await tap_node(ui.sheet.spots["toy:mouse"])
	await _wait(0.2)
	var ideas := c.s.ideas
	await tap_node(ui.sheet.spots.buy)
	await _wait(0.8)
	check(c.toys.level("mouse") == 1 and c.s.ideas < ideas and view.toys.tins.has("mouse"), "a tin mouse is wound up")
	check(ui.sheet == null, "and may be admired")
	await snap()
	# --- it does its chore, the player only watches
	var kept := c.s.treasures.size()
	c.s.treasures.erase(c.s.treasures.keys()[0] if kept > 0 else "")
	kept = c.s.treasures.size()
	c.s.stats.finds = 0.0             # the first find of a town is always a treasure
	while c.s.finds.is_empty():
		c.stories._new_find()
	Engine.time_scale = 8.0
	var done := await _until(func() -> bool:
		_beat = Time.get_ticks_msec()
		return c.s.finds.is_empty(), 16.0)
	Engine.time_scale = 3.0
	check(done and int(c.toys.at("mouse").done) == 1, "the mouse brings the find home")
	await _wait(0.3)
	check(ui.modal == null and c.s.treasures.size() > kept, "a new treasure in its paws does not interrupt anybody")
	await snap()
	# --- met in the street
	var where := func() -> Vector3: return view.toys.where("mouse")
	var p := await _reach(where, func(q: Vector2) -> bool: return view.toys.pick(q) == "mouse")
	if not check(p != Vector2.INF, "the mouse can be reached with a finger"):
		return
	await tap(p)
	await _wait(0.6)
	if not check(ui.kind == "toys" and ui.sheet.chosen == "mouse" and ui.sheet.spots.has("rest"), "a touch opens its card (%s)" % ui.kind):
		return
	await snap()
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots.rest)
	await _wait(0.2)
	await tap_node(ui.sheet.spots.rest)
	await _wait(0.3)
	check(not c.toys.on("mouse") and ui.sheet.spots.has("rest"), "it may rest")
	c.stories._new_find()
	c.tick(Toys.POLITE + Toys.WALK + 3.0)
	check(c.s.finds.size() == 1, "and leaves everything lying about")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots.rest)
	await _wait(0.2)
	await tap_node(ui.sheet.spots.rest)
	await _wait(0.3)
	check(c.toys.on("mouse"), "and it may be woken up")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots.show)
	await _wait(0.2)
	await tap_node(ui.sheet.spots.show)
	await _wait(0.8)
	check(ui.sheet == null and view.rig.focus.distance_to(view.toys.where("mouse")) < 4.0, "the camera walks along")
	# --- a stronger spring
	ui.open("toys", "mouse")
	await _wait(0.5)
	c.s.seeds = 1e9
	await tap_node(ui.sheet.spots.buy)
	await _wait(0.4)
	check(c.toys.level("mouse") == 2 and ui.kind == "toys", "a stronger spring, the shelf stays open")
	await snap()


# --- a monument from the shop card to silver ----------------------------------------------------------------

func _part_statue() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var view: CityView = main.view
	await _calm()
	for d: Dictionary in c.statues.all().duplicate():
		c.remove_decor(d.id)
	c.s.acorns = 200
	view.rig.fly_to(view.buildings.center_of(c.first("town_hall")), 26.0, -1.0)
	await _wait(0.5)
	await tap_node(ui.hud.nav.build)
	await _wait(0.4)
	await tap_node(ui.sheet.spots["tab:decor"])
	await _wait(0.4)
	if not check(ui.sheet.spots.has("card:statue"), "the monument is among the decorations (%s %s)" % [ui.sheet.tab, ui.sheet.spots.keys()]):
		return
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["card:statue"])
	await _wait(0.3)
	await tap_node(ui.sheet.spots["card:statue"])
	await _wait(0.5)
	if not check(main.placer.job == Placer.Job.DECOR and main.placer.why == "", "it finds a place by itself (%s)" % main.placer.why):
		return
	check(main.placer._in_sight(main.placer.tile), "where no house hides it")
	await snap()
	var acorns := c.s.acorns
	await tap_node(ui.place_bar.ok_button())
	await _wait(1.0)
	if not check(c.statues.all().size() == 1 and c.s.acorns < acorns and ui.kind == "statue" and not main.placer.active(), "it stands and asks for its model (%s)" % ui.kind):
		return
	check(ui.root.get_global_rect().encloses(ui.sheet.get_global_rect()), "the sheet is on the screen")
	var d: Dictionary = c.statues.all()[0]
	var id := int(d.id)
	await snap()
	# somebody else
	var faces := ui.sheet.spots.keys().filter(func(k: String) -> bool: return k.begins_with("who:"))
	check(faces.size() > 3, "a row of faces")
	await tap_node(ui.sheet.spots[faces[2]])
	await _wait(0.3)
	check(int(d.who) == int(String(faces[2]).get_slice(":", 1)) and c.pop.by_id(int(d.who)).name == d.name, "%s takes the place" % d.name)
	# another pose, another line
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["pose:flag"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["pose:flag"])
	await _wait(0.3)
	check(d.pose == "flag", "a pose with a flag")
	if ui.sheet.spots.has("words"):
		var words := c.statues.line(d)
		ui.sheet.scroll.ensure_control_visible(ui.sheet.spots.words)
		await _wait(0.2)
		await tap_node(ui.sheet.spots.words)
		await _wait(0.3)
		check(c.statues.line(d) != words, "another line for the plaque")
	# silver
	acorns = c.s.acorns
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["metal:1"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["metal:1"])
	await _wait(0.4)
	check(int(d.metal) == 1 and c.s.acorns < acorns, "silver costs acorns")
	check(is_equal_approx(c.pop.by_id(int(d.who)).pride, Statues.PRIDE[1]), "and makes its model proud")
	await snap()
	ui.close()
	await _wait(0.4)
	# --- touched in the town
	var where := func() -> Vector3: return view.decor.items[id][1].origin
	var p := await _reach(where, func(q: Vector2) -> bool: return main._standing(q) == [null, id] and view.crowd.pick(q, 80.0) == null and view.toys.pick(q) == "")
	if not check(p != Vector2.INF, "the monument can be reached with a finger"):
		return
	await tap(p)
	await _wait(0.6)
	if not check(ui.kind == "statue" and int(ui.sheet.arg) == id, "a touch opens it (%s)" % ui.kind):
		return
	# --- moved and stowed
	var move := button(Loc.t("bld.move"))
	if not check(move != null, "it can be moved"):
		return
	await tap_node(move)
	await _wait(0.5)
	check(main.placer.job == Placer.Job.MOVE_DECOR, "it is lifted")
	var from: Vector2i = d.pos
	var tile: Vector2i = c.grid.find_spot(2, from + Vector2i(5, 3), "", 0)
	main.placer._put(tile, 0)
	await _wait(0.2)
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.6)
	check(Vector2i(d.pos) == tile and int(d.metal) == 1 and d.pose == "flag", "and stands elsewhere unchanged")
	ui.open("statue", id)
	await _wait(0.5)
	acorns = c.s.acorns
	await tap_node(button(Loc.t("bld.stow")))
	await _wait(0.4)
	check(c.statues.all().is_empty() and c.s.acorns > acorns and ui.sheet == null, "stowed away, half of the acorns come back")
	await snap()


func _part_works() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var view: CityView = main.view
	await _until(func() -> bool: return ui.modal == null)
	c.s.guests.left = 1e9
	c.s.flags["feast_day"] = c.day
	c.s.flags["snap_hint"] = true
	c.s.level = 24
	c.s.seeds = 1e10
	c.s.goal = 49
	view.moments.held = true
	view.world.atmosphere.real_clock = false
	view.world.atmosphere.time_of_day = 0.42
	var full := func() -> void:
		for g in c.eco.n:
			c.s.stock[g] = 3000.0
	full.call()
	var back := func() -> void: main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	# --- carousel, from its bubble
	var b := c.first("carousel")
	view.rig.fly_to(view.buildings.center_of(b), 24.0, -1.0)
	await _wait(0.6)
	var p := await _bub("work", b.id)
	check(p != Vector2.INF, "a heart hangs above the carousel")
	await tap(p)
	await _wait(0.6)
	if not check(ui.kind == "building" and ui.sheet.spots.has("ride") and ui.sheet.spots.has("mix"), "tickets for the carousel (%s)" % ui.kind):
		return
	await snap()
	var pairs := c.works.pairs()
	var other := false
	for i in 5:
		await tap_node(ui.sheet.spots.mix)
		await _wait(0.1)
		other = other or c.works.pairs() != pairs
	check(other, "somebody else may ride too")
	await tap_node(ui.sheet.spots.ride)
	await _wait(1.2)
	check(ui.sheet == null and ui.curtain and view.works.ride.special() and ui.hud.tucked, "the invited pairs have the whole screen")
	check(view.rig.focus.distance_to(view.works.ride.center()) < 3.0, "the camera looks at them")
	Engine.time_scale = 5.0
	check(await _until(func() -> bool: return view.works.ride.act == CarouselRide.Act.TURN and view.works.ride.speed > 0.6, 6.0), "it turns")
	await snap()
	check(await _until(func() -> bool: return c.works.riding().is_empty(), 9.0), "and comes to its end")
	check(await _until(func() -> bool: return not ui.curtain, 5.0), "the controls come back by themselves")
	Engine.time_scale = 3.0
	await _wait(0.4)                    # they slide in, and a finger can only touch what is there
	check(not c.works.can_ride() and c.s.stat("rides") == 1.0, "one ride")
	# --- the sky, from the panel of the town
	await tap_node(ui.hud.nav.town)
	await _wait(0.5)
	check(ui.kind == "town" and ui.sheet.spots.has("door:works"), "the great works have a door in the town panel")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots["door:works"])
	await _wait(0.2)
	await tap_node(ui.sheet.spots["door:works"])
	await _wait(0.5)
	check(ui.kind == "works" and ui.sheet.spots.size() >= 4, "four works")
	await snap()
	await tap_node(ui.sheet.spots["work:observatory"])
	await _wait(0.6)
	check(ui.kind == "building" and ui.sheet.spots.has("sky"), "the observatory")
	await tap_node(ui.sheet.spots.sky)
	await _wait(0.6)
	if not check(ui.kind == "sky" and ui.sheet.map != null, "the map of the sky"):
		return
	var map: StarMap.Cloth = ui.sheet.map
	check(ui.root.get_global_rect().encloses(map.get_global_rect()), "the whole cloth is on the screen %s" % map.get_global_rect())
	await snap()
	var star: Dictionary = map.star
	var at := func(i: int) -> Vector2: return map.get_global_rect().position + map._place(i)
	for l: Array in star.lines:
		if not is_instance_valid(map) or ui.sheet.map != map:
			break
		await drag(at.call(int(l[0])), at.call(int(l[1])), 5)
		_beat = Time.get_ticks_msec()
	await _wait(0.9)
	check(c.works.found().has(star.id) and c.s.stat("stars") == 1.0, "sewn by hand: %s" % star.id)
	check(ui.kind == "sky" and ui.sheet.spots.has("star:" + star.id) and c.works.patron() == star.id, "it watches over the town at once")
	await snap()
	back.call()
	await _wait(0.4)
	# --- the station has only one place
	for r: Dictionary in Defs.regions:
		if not c.s.regions.has(r.id) and r.id in ["grzadka", "staw", "skalniak"]:
			c.s.regions[r.id] = true
	c.touch()
	c.tick(0.5)
	ui.open("works")
	await _wait(0.5)
	var row: Btn = ui.sheet.spots["work:railway"]
	ui.sheet.scroll.ensure_control_visible(row)
	await _wait(0.2)
	await tap_node(row)
	await _wait(1.0)
	check(main.placer.active() and main.placer.why == "", "the plot of the station (%s)" % main.placer.why)
	await snap()
	var ok: Btn = ui.place_bar.ok_button()
	check(ui.root.get_global_rect().encloses(ok.get_global_rect()), "the price fits on the screen")
	await tap_node(ok)
	await _wait(0.6)
	check(c.count("railway") == 1 and not main.placer.active(), "the crews start")
	var x: Building = c.s.buildings.filter(func(q: Building) -> bool: return q.type == "railway")[0]
	_ready_now(c, x)
	c.tick(0.5)
	c.cut_ribbon(x)
	await _wait(0.4)
	view.rig.fly_to(view.works.rail.spot(), 20.0, -1.0)
	await _wait(0.4)
	var car := view.works.rail.cars[0]
	await tap(view.rig.cam.unproject_position(car.node.position + Vector3(0, 0.4, 0)))
	await _wait(0.7)
	check(ui.kind == "building" and ui.sheet.spots.has("board"), "a tap on the train opens the timetable (%s)" % ui.kind)
	if ui.sheet == null or not ui.sheet.spots.has("board"):
		return
	await snap()
	var k: Btn = ui.sheet.spots["cargo:people"]
	ui.sheet.scroll.ensure_control_visible(k)
	await _wait(0.2)
	await tap_node(k)
	await _wait(0.4)
	check(c.works.cargo() == "people" and view.works.rail.cars.any(func(q: RailwayLine.Car) -> bool: return q.kind == "people"), "an excursion")
	ui.sheet.scroll.ensure_control_visible(ui.sheet.spots.board)
	await _wait(0.2)
	await tap_node(ui.sheet.spots.board)
	await _wait(0.8)
	check(view.works.rail.riding and ui.curtain and ui.sheet == null, "on board")
	check(await _until(func() -> bool: return view.works.rail.speed > 0.8, 8.0), "the train leaves")
	var yaw := view.rig.t_yaw
	await drag(ui.root.size * Vector2(0.7, 0.5), ui.root.size * Vector2(0.25, 0.5), 8)
	await _wait(0.4)
	check(view.works.rail.riding and absf(view.rig.glance) > 0.2 and absf(view.rig.t_yaw - yaw) > 0.05, "a finger turns the head, nobody falls off")
	check(view.rig.focus.distance_to(view.works.rail.spot()) < 5.0, "the train takes the player along")
	await snap()
	await tap(ui.root.size * Vector2(0.5, 0.75))
	await _wait(0.8)
	check(not view.works.rail.riding and not ui.curtain and not view.rig.seated, "one tap and the player gets off")
	# --- the balloon
	full.call()
	ui.open("works")
	await _wait(0.5)
	row = ui.sheet.spots["work:balloon"]
	ui.sheet.scroll.ensure_control_visible(row)
	await _wait(0.2)
	await tap_node(row)
	await _wait(1.0)
	check(main.placer.active() and main.placer.why == "", "a place for the balloon (%s)" % main.placer.why)
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.6)
	check(c.count("balloon") == 1, "the walnut shell is delivered")
	x = c.s.buildings.filter(func(q: Building) -> bool: return q.type == "balloon")[0]
	_ready_now(c, x)
	c.tick(0.5)
	c.cut_ribbon(x)
	await _wait(0.3)
	ui.show_building(x)
	await _wait(0.6)
	check(ui.sheet.spots.has("trip:0"), "three trips to choose from")
	await snap()
	await tap_node(ui.sheet.spots["trip:1"])
	await _wait(0.3)
	check(float(c.s.balloon.get("left", 0.0)) == 0.0, "too far for four little balloons")
	await tap_node(ui.sheet.spots["trip:0"])
	await _wait(0.8)
	check(view.works.air.leaving() and ui.curtain and ui.sheet == null, "up it goes")
	await snap()
	Engine.time_scale = 5.0
	check(await _until(func() -> bool: return not ui.curtain, 8.0), "when it is a dot, the controls come back")
	Engine.time_scale = 3.0
	c.advance(7300.0, 1.0)
	c.cut_ribbon(x)
	Engine.time_scale = 6.0
	await _until(func() -> bool: return view.works.air.act == BalloonFlight.Act.BACK, 6.0)
	Engine.time_scale = 3.0
	view.rig.fly_to(view.buildings.center_of(x), 26.0, -1.0)
	await _wait(0.5)
	p = await _bub("work", x.id)
	check(p != Vector2.INF, "a parcel hangs above the pad")
	await tap(p)
	await _wait(0.6)
	check(ui.kind == "building" and ui.sheet.spots.has("unload"), "the basket is full")
	if ui.sheet == null or not ui.sheet.spots.has("unload"):
		return
	await snap()
	var acorns := c.s.acorns
	await tap_node(ui.sheet.spots.unload)
	await _wait(0.5)
	check(c.s.acorns > acorns and c.s.stat("balloon") == 1.0, "presents from the meadow")


func _ready_now(c: City, b: Building) -> void:
	b.queued = false
	b.left = 0.0
	c._complete(b)


func _part_feast() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	var view: CityView = main.view
	await _until(func() -> bool: return ui.modal == null)
	c.s.guests.left = 1e9
	c.s.created = floorf(c.now / 86400.0) * 86400.0 - 86400.0 * 3.0       # it is winter
	c.set_now(c.now)
	view.world.atmosphere.real_clock = false
	view.world.atmosphere.time_of_day = 0.42
	c.s.flags["snap_hint"] = true
	c.s.seeds = 5e7
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	check(c.season == "winter" and c.feasts.why_not() == "", "the square waits for the fir")
	check(await _until(func() -> bool: return c.s.flags.get("feast_day", -1) == c.day, 5.0), "the town remembers which feast it is")
	await snap()
	var sq := c.feasts.square()
	view.rig.fly_to(view.buildings.center_of(sq), 24.0, -1.0)
	await _wait(0.5)
	# by its bubble, later by the square itself
	var p := await _bub("feast")
	check(p != Vector2.INF, "a snowflake hangs above the square")
	await tap(p)
	await _wait(0.7)
	check(ui.kind == "feast" and ui.sheet.spots.has("work"), "the panel of the feast opens")
	await snap()
	await tap_node(ui.sheet.spots.work)
	await _wait(0.3)
	check(c.feasts.working() and not ui.sheet.spots.has("work"), "work begins")
	c.tick(60.0)
	await _wait(0.4)
	check(c.feasts.step() == 1 and ui.sheet.spots.has("look:2"), "the fir stands, three looks to choose from")
	var t: Btn = ui.sheet.spots["look:2"]
	ui.sheet.scroll.ensure_control_visible(t)
	await _wait(0.2)
	await tap_node(t)
	await _wait(0.3)
	check(ui.sheet.pick == 2, "sweets it is")
	await snap()
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	await tap_node(ui.sheet.spots.work)
	await _wait(0.2)
	check(c.feasts.at().look == 2 and c.feasts.working(), "somebody fetches the ladder")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	c.tick(70.0)
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	await _wait(0.4)
	view.rig.fly_to(view.buildings.center_of(sq), 24.0, -1.0)
	await _wait(0.3)
	await tap(view.rig.cam.unproject_position(view.buildings.center_of(sq) + Vector3(0, 0.15, 1.5)))
	await _wait(0.6)
	check(ui.kind == "feast" and ui.sheet and ui.sheet.spots.has("work"), "tapping the square opens the panel too (%s)" % ui.kind)
	if ui.sheet == null or not ui.sheet.spots.has("work"):
		return
	await tap_node(ui.sheet.spots.work)
	await _wait(0.2)
	c.tick(90.0)
	await _wait(0.4)
	check(c.feasts.ready() and ui.sheet.spots.has("play"), "everything is ready")
	await snap()
	# the dance
	var acorns := c.s.acorns
	await tap_node(ui.sheet.spots.play)
	await _wait(0.5)
	check(view.feasts.party != null and ui.sheet == null and ui.curtain and ui.overlay.hush, "the gramophone plays and the town has the whole screen")
	check(c.s.acorns == acorns + 3, "the reward is safe at once")
	Engine.time_scale = 5.0
	check(await _until(func() -> bool: return view.feasts.party and view.feasts.party.pretty(), 8.0), "the ring closes")
	check(ui.hud.tucked, "the controls are out of the way")
	await snap()
	Engine.time_scale = 3.0
	p = await _bub("moment")
	check(p != Vector2.INF, "a camera hangs above the fir")
	if p != Vector2.INF:
		await tap(p)
		await _wait(0.6)
		check(c.s.album.has("starlight") and ui.modal == null and ui.curtain, "a picture without a card")
	await tap(ui.root.size * Vector2(0.5, 0.86))
	await _wait(0.3)
	check(not ui.curtain and not ui.hud.tucked and view.feasts.party != null, "one touch brings the controls back while they dance on")
	Engine.time_scale = 6.0
	check(await _until(func() -> bool: return view.feasts.party == null, 11.0), "the record comes to its end")
	Engine.time_scale = 3.0
	check(await _until(func() -> bool: return ui.modal != null, 4.0), "the card of the feast opens")
	await _wait(0.6)
	await snap()
	# the prize goes straight into the town
	var place := _find(ui.modal, Loc.t("feast.place"))
	check(place != null, "the prize can be placed at once")
	if place == null:
		return
	var seeds := c.s.seeds
	var before := c.s.decor.size()
	await tap_node(place)
	await _wait(0.8)
	check(main.placer.active(), "a sleigh is waiting for its place")
	await snap()
	check(main.placer.why == "", "the first proposal is a good place (%s)" % main.placer.why)
	check(ui.place_bar.ok_button().find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(Loc.t("ui.free"))), "the button says it costs nothing")
	await tap_node(ui.place_bar.ok_button())
	await _wait(0.6)
	check(c.s.decor.size() == before + 1 and c.s.seeds >= seeds, "the first sleigh is free")
	if main.placer.active():
		main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await _wait(0.4)
	# the panel now tells what comes next, the year shows all four
	ui.open("feast")
	await _wait(0.5)
	check(c.feasts.why_not() == "held" and not ui.sheet.spots.has("work"), "no second dance on the same day")
	await snap()
	await tap_node(ui.sheet.spots["tab:year"])
	await _wait(0.4)
	check(ui.sheet.tab == "year", "four feasts a year")
	await snap()


func _round_with(n: Node, glyph: String) -> Btn:
	return _find(n, glyph)


# --- part 3: every panel by touch ---------------------------------------------------------------------------

## Every button of every sheet, up to three times in a row, and the numbers get their time to move after each.
func _part_buttons1() -> void:
	await _press_all(0)


func _part_buttons2() -> void:
	await _press_all(1)


func _part_buttons3() -> void:
	await _press_all(2)


func _part_buttons4() -> void:
	await _press_all(3)


func _part_buttons5() -> void:
	await _press_all(4)


func _part_buttons6() -> void:
	await _press_all(5)


func _rich(c: City) -> void:
	c.s.seeds = 1e12
	c.s.acorns = 5000
	c.s.ideas = 1e6
	for g in c.s.stock.size():
		c.s.stock[g] = c.eco.cap


func _press_all(share: int) -> void:
	var c := Game.city
	var ui: GameUi = main.ui
	var rooms := []
	for k: String in GameUi.SHEETS:
		match k:
			"building", "spec", "paint":
				var types := {}
				for b in c.s.buildings:
					if not types.has(b.type) and (k != "paint" or types.size() < 3) and (k != "spec" or not Defs.specs_for(b.type).is_empty()):
						types[b.type] = true
						rooms.append([k, b.id])
			"resident", "wardrobe":
				for r in c.s.residents.slice(0, 5 if k == "resident" else 2):
					rooms.append([k, r.id])
			"decor":
				for d: Dictionary in c.s.decor.slice(0, 3):
					rooms.append([k, d.id])
			"statue":
				for d: Dictionary in c.s.decor:
					if String(d.type).contains("statue"):
						rooms.append([k, d.id])
						break
			"district", "map":
				for r: String in c.s.regions:
					rooms.append([k, r])
			"works":
				rooms.append([k, "carousel"])
			"guest":
				pass                       # its own part plays the conversations
			_:
				rooms.append([k, null])
	var pressed := 0
	var seen := {}
	for n in rooms.size():
		if n % 6 != share:
			continue
		var room: Array = rooms[n]
		var tabs := [""]
		if not await _enter(room, ""):
			continue
		if ui.sheet.tabs.size() > 0:
			tabs = ui.sheet.tabs.map(func(t: Array) -> String: return t[0])
		for tab: String in tabs:
			if not await _enter(room, tab):
				break
			var all := _pressable(ui.sheet).size()
			var picks := {}
			for i in mini(all, 12):
				picks[i if all <= 12 or i < 7 else 7 + (all - 7) * (i - 7) / 5] = true
			for i: int in picks:
				if not await _enter(room, tab):
					break
				for again in 3:
					var list := _pressable(ui.sheet) if ui.sheet else []
					if i >= list.size() or ui.kind != room[0]:
						break
					_rich(c)
					_beat = Time.get_ticks_msec()
					seen[room[0]] = true
					pressed += 1
					_press(list[i])
					await _wait(0.04)
					if ui.modal and room[0] != "settings":
						var yes := _pressable(ui.modal)
						if yes.size() > 0:
							await _wait(0.04)      # the sheet that asked is gone by now
							yes = yes.filter(func(x: Variant) -> bool: return is_instance_valid(x))
							if yes.size() > 0:
								_press(yes[-1 - again % yes.size()])
								await _wait(0.04)
					var said := trap.take()
					check(said.is_empty(), "%s %s, button %d, press %d: %s" % [room, tab, i, again + 1, said.slice(0, 3)])
	print("INFO %d presses in %s" % [pressed, seen.keys()])
	check(pressed > 60, "%d buttons were pressed" % pressed)


func _enter(room: Array, tab: String) -> bool:
	var ui: GameUi = main.ui
	_beat = Time.get_ticks_msec()
	if main.placer.active():
		main.placer.cancel()
	for k in 8:
		if ui.modal == null and not ui.curtain:
			break
		if ui.modal:
			ui.dismiss()
		await _wait(0.03)
	ui.close()
	await _wait(0.02)
	ui._modals.clear()
	ui.open(room[0], room[1])
	await _wait(0.03)
	var said := trap.take()
	check(said.is_empty(), "opening %s: %s" % [room, said.slice(0, 3)])
	if ui.sheet == null or ui.kind != room[0]:
		return false
	if tab != "" and ui.sheet.tab != tab:
		ui.sheet.tab = tab
		ui.sheet.rebuild()
		await _wait(0.03)
	return ui.sheet != null


func _pressable(n: Node) -> Array:
	var out := []
	for x: Control in n.find_children("*", "Control", true, false):
		if x.is_queued_for_deletion() or not x.is_visible_in_tree():
			continue
		if x is BaseButton:
			var words := x.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
			# those two leave this town behind; they have tests of their own
			if not x.disabled and not (Loc.t("opt.restart") in words or "Polski" in words or "English" in words):
				out.append(x)
		elif x.gui_input.get_connections().size() > 0:
			out.append(x)
	return out


func _press(x: Control) -> void:
	if x is BaseButton:
		x.button_down.emit()
		x.button_up.emit()
		x.pressed.emit()
		return
	for down: bool in [true, false]:
		if is_instance_valid(x):
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = x.size * 0.5
			x.gui_input.emit(e)


func _part_menus() -> void:
	var ui: GameUi = main.ui
	var c := Game.city
	for id: String in ["people", "tasks", "build", "map", "town"]:
		await tap_node(ui.hud.nav[id])
		await _wait(0.3)
		check(ui.kind == id, "button %s opens its sheet (%s)" % [id, ui.kind])
		var x := _find(ui.sheet, Ui.G_CLOSE)
		if x:
			await tap_node(x)
		await _wait(0.4)
		check(ui.sheet == null, "%s closes by its cross" % id)
	await tap_node(ui.hud.bloom)
	await _wait(0.3)
	check(ui.kind == "level", "the flower opens the level sheet")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	for id: String in ["seeds", "acorns", "ideas"]:
		await tap_node(ui.hud.purse[id][0])
		await _wait(0.3)
		check(ui.sheet != null, "purse %s opens %s" % [id, ui.kind])
		main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await _wait(0.4)
	# a letter goes out and pays
	var seeds := c.s.seeds
	ui.quick("post")
	await _wait(0.5)
	var send := button(Loc.t("orders.send"))
	check(send != null, "a ready letter can be sent")
	if send:
		var done: float = c.s.stats.get("orders", 0.0)
		await tap_node(send)
		await _wait(0.3)
		check(c.s.stats.get("orders", 0.0) == done + 1.0 and c.s.seeds > seeds, "the letter pays")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# buy one upgrade
	var b := c.first("mill")
	ui.show_building(b)
	await _wait(0.6)
	var up: Btn = ui.sheet.spots.get("upgrade")
	check(up != null and not up.disabled, "upgrade is offered")
	if up:
		await tap_node(up)
		await _wait(0.2)
		check(b.phase == Building.Phase.UPGRADING or b.level == 6, "upgrade starts")
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# what to do with a good: the numbers of the row go on after every change
	c.s.stock[Defs.gi("twigs")] = 5.0
	ui.open("storage")
	await _wait(0.5)
	var last: ScrollContainer = ui.sheet.scroll
	last.scroll_vertical = 100000
	await _wait(0.1)
	var deep := last.scroll_vertical
	for k in 3:
		var modes := c.s.modes.duplicate()
		var knobs := _pressable(ui.sheet.body)
		await tap_node(knobs[-1])
		await _wait(0.4)
		check(c.s.modes != modes, "tap %d changes what happens to the last good" % (k + 1))
		var empty := 0
		for x in ui.sheet.body.find_children("*", "Bar", true, false):
			empty += int(x.caption == "")
		check(empty == 0, "every good shows its amount after tap %d (%d empty)" % [k + 1, empty])
		check(absi(last.scroll_vertical - deep) < 60, "the list stays where it was (%d, %d)" % [last.scroll_vertical, deep])
	main.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.4)
	# a house goes: the answer comes long after the sheet with the question has closed
	var house := c.first("acorn_house")
	ui.show_building(house)
	await _wait(0.6)
	var away := button(Loc.t("bld.remove"))
	check(away != null, "a house can be taken down")
	if away:
		ui.sheet.scroll.scroll_vertical += int(maxf(0.0, away.get_global_rect().end.y + 20.0 - ui.sheet.scroll.get_global_rect().end.y))
		await _wait(0.1)
		await tap_node(away)
		await _wait(1.0)
		var yes := _find(ui.modal, Loc.t("bld.remove")) if ui.modal else null
		check(yes != null, "the game asks first")
		if yes:
			await tap_node(yes)
			await _wait(0.4)
			check(not c.by_id.has(house.id), "the house is gone after the yes")
	# starting over
	Game.file = SaveFile.new("user://test_again.save")
	ui.open("settings")
	await _wait(0.4)
	var over := button(Loc.t("opt.restart"))
	ui.sheet.scroll.ensure_control_visible(over)
	await _wait(0.1)
	await tap_node(over)
	await _wait(1.0)
	var sure := _find(ui.modal, Loc.t("opt.restart.yes")) if ui.modal else null
	check(sure != null, "starting over asks first")
	if sure:
		await tap_node(sure)
		main = null
		await _wait(0.3)
		var fresh := await _until(func() -> bool:
			main = get_tree().current_scene
			return main != null and main.get("ui") != null and main.ui != null and main.ui.guide != null, 12.0)
		check(fresh and Game.city != c and Game.city.s.level == 1, "a new town stands there")
		await _wait(0.5)
		c.happened.disconnect(Game._on_event)
		Game.adopt(c)
		main = null
		get_tree().reload_current_scene()
		await _wait(0.3)
		await _until(func() -> bool:
			main = get_tree().current_scene
			return main != null and main.get("ui") != null and main.ui != null and main.ui.guide != null, 12.0)
		await _until(func() -> bool: return not is_instance_valid(main._splash), 8.0)
		await _wait(0.4)
		ui = main.ui
	# language switch rebuilds the interface around the same town
	ui.open("settings")
	await _wait(0.4)
	var en := button("English")
	check(en != null, "language button is there")
	if en:
		await tap_node(en)
		await _wait(0.5)
		main = null
		var ok := await _until(func() -> bool:
			main = get_tree().current_scene
			return main != null and main.get("ui") != null and main.ui != null and main.ui.guide != null, 12.0)
		await _wait(0.6)
		check(ok and Loc.lang == "en" and Game.city == c, "English town is the same town")
		await tap_node(main.ui.hud.nav.town)
		await _wait(0.4)
		check(button("Storage") != null, "the town sheet speaks English")
		await snap()
