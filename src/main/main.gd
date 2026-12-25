extends Node3D
## Entry scene: opening picture, building the visible town, first touch and everyday taps.

const LONG_PRESS := 0.42

var view: CityView
var ui: GameUi
var placer: Placer
var scape: Soundscape
var _press := -1.0
var _press_at := Vector2.ZERO
var _splash: CanvasLayer
var _tune := [0, 0.0, 0]                # frames, seconds, slow stretches in a row


func _ready() -> void:
	# The engine leaves this off wherever there is a touch screen, and the town listens to touches only:
	# on a laptop with both, the mouse would reach the buttons but not the streets.
	Input.emulate_touch_from_mouse = true
	Ui.setup()
	get_window().size_changed.connect(_fit_window)
	_fit_window()
	_splash = Splash.new()
	add_child(_splash)
	Prefs.changed.connect(_on_pref)
	Engine.max_fps = int(Prefs.at("fps"))
	# let the opening picture reach the screen before the heavy work starts
	await get_tree().process_frame
	await get_tree().process_frame
	var report := {}
	if Game.city == null:
		report = Game.start()
	_build()
	if Models.compat and DisplayServer.get_name() != "headless":
		await Warmup.new().run(view.rig.cam, view.world.atmosphere.sun, _tell_page)
	await get_tree().process_frame
	await get_tree().process_frame
	_tell_page(2.0)
	(_splash as Splash).leave()
	_welcome(report)


## The start page of the browser version shows how far the opening has come (2 = the town is there).
func _tell_page(k: float) -> void:
	if OS.has_feature("web"):
		var page := JavaScriptBridge.get_interface("window")      # no eval: strict pages forbid it
		if page.townWakes != null:
			page.townWakes(k)


## Interface units: 1080 across a phone. Lower windows get fewer units from top to bottom, so that
## buttons and words stay large enough on a computer screen or a tablet.
func _fit_window() -> void:
	var w := get_window()
	var s := Vector2(w.size)
	if s.x < 1.0 or s.y < 1.0:
		return
	var points := s.y / maxf(DisplayServer.screen_get_scale(), 1.0)
	var least := lerpf(900.0, 1620.0, clampf(inverse_lerp(375.0, 1080.0, points), 0.0, 1.0))
	w.content_scale_size = Vector2i(1080, int(clampf(1080.0 * s.y / s.x, least, 2280.0)))


func _build() -> void:
	var q := Prefs.quality()
	view = CityView.new()
	view.quality = [0.45, 0.75, 1.0][q]
	add_child(view)
	view.setup(Game.city, [0.45, 0.75, 1.0][q])
	placer = Placer.new()
	add_child(placer)
	ui = GameUi.new()
	add_child(ui)
	ui.setup(view, placer)
	scape = Soundscape.new()
	add_child(scape)
	scape.setup(view)
	_apply_quality()
	_apply_clock()
	var hall := view.buildings.center_of(Game.city.first("town_hall"))
	view.rig.fly_to(hall + Vector3(0, 0, 2.0), 40.0, -1.0)
	view.rig.tapped.connect(_on_tap)
	view.rig.pressed.connect(_on_press)
	view.rig.released.connect(func(_p: Vector2) -> void: _press = -1.0)
	view.rig.dragged.connect(_on_drag)
	Game.returned.connect(_on_returned)


## New towns open with a word about the clock, old ones with a report, short breaks with nothing.
func _welcome(report: Dictionary) -> void:
	if not Game.city.s.flags.has("named") and not Game.city.s.flags.has("wound"):
		var hall := view.buildings.center_of(Game.city.first("town_hall"))
		view.rig.fly_to(hall + Vector3(0, 0.8, 0), 13.0, -1.0)
		view.rig.fly_to(hall + Vector3(0, 0.8, 0.5), 22.0)
		ui.hud.tuck(true, true)
		ui.card(func(v: VBoxContainer) -> void: Cards.intro(ui, v), 900.0)
	elif not report.is_empty():
		_on_returned(report)


func _on_returned(report: Dictionary) -> void:
	view.crowd.sync(true)
	view.buildings.sync()
	view.visitors.settle()
	ui.card(func(v: VBoxContainer) -> void: Cards.welcome(ui, v, report), 940.0)
	ui.catch_up(report.journal)


# --- touching the town --------------------------------------------------------------------------------

func _on_press(p: Vector2) -> void:
	_press = 0.0
	_press_at = p
	ui.guide.touched()


func _on_drag(p: Vector2, _rel: Vector2) -> void:
	if p.distance_to(_press_at) > 22.0:
		_press = -1.0


func _process(dt: float) -> void:
	if ui and not is_instance_valid(_splash):
		_keep_pace(dt)
	if view and view.rig.fingers > 1:
		_press = -1.0                   # zooming with two fingers is not holding one
	if _press >= 0.0 and ui:
		_press += minf(dt, 0.05)        # nor is one long frame
		if _press > LONG_PRESS:
			_press = -1.0
			_hold(_press_at)


## Holding a finger on something picks it up.
func _hold(p: Vector2) -> void:
	if placer.active() or ui.modal or ui.curtain or ui.kind == "map":
		return
	var cam := view.rig.cam
	var on := _standing(p)
	var b: Building = on[0]
	var d: int = on[1]
	if b and b.phase == Building.Phase.READY and Defs.spot(b.type).is_empty():
		Audio.play("lift", -4.0)
		Audio.buzz(30)
		ui.place(placer.move.bind(b))
	elif d > 0:
		Audio.play("lift", -4.0)
		Audio.buzz(30)
		ui.place(placer.move_decor.bind(d))
	elif view.gates.pick(cam, p) != "":
		Audio.play("lift", -4.0)
		Audio.buzz(30)
		ui.place(placer.move_gate.bind(view.gates.pick(cam, p)))


## House and decoration under the finger, only one of them counts. Houses come first, but nobody walks through a
## monument to ring at the door behind it.
func _standing(p: Vector2) -> Array:
	var b: Building = Game.city.by_id.get(view.buildings.pick(view.rig.cam, p))
	var d := view.decor.pick(view.rig.cam, p)
	if b == null or (d > 0 and view.decor.items[d][0] == Statues.TYPE and view.decor.hit < view.buildings.hit):
		return [null, d]
	return [b, 0]


## One tap, one meaning: whatever is nearest to the player's attention answers first.
func _on_tap(p: Vector2) -> void:
	_press = -1.0
	if ui.modal:
		return
	if ui.curtain:
		var cam_ := ui.overlay.pick(p)
		if cam_:
			_bubble(cam_)
		else:
			ui.lower_curtain()
		return
	if placer.active():
		placer.tap(p)
		return
	if ui.kind == "map":
		var id := ui.overlay.plate_at(p)
		if id != "":
			ui.sheet.choose(id)
		return
	var bub := ui.overlay.pick(p)
	if bub:
		_bubble(bub)
		return
	var find := view.pick_find(p)
	if find > 0:
		Game.city.stories.pick_find(find)
		return
	var sc := view.moments.pick(p, 74.0)
	if sc and not sc.snapped:
		ui.snap(sc)
		return
	if Game.city.guests.here() and view.visitors.pick(p):
		Audio.tap()
		ui.quick("guest")
		return
	var cam := view.rig.cam
	var toy := view.toys.pick(p) if view.rig.dist < 40.0 else ""
	if toy != "":
		Audio.play("turn", -6.0, 1.3)
		Audio.buzz(8)
		view.toys.greet(toy)
		ui.open("toys", toy)
		return
	if view.rig.dist < 36.0:
		var a := view.crowd.pick(p, 62.0)
		if a:
			Audio.play("squeak", -3.0)
			Audio.buzz(8)
			view.crowd.react(a, Agent.WAVE, 1.6, cam.global_position)
			ui.show_resident(Game.city.pop.by_id(a.rid))
			return
	var c := view.traffic.caravan_pos()
	if c != Vector3.INF and cam.unproject_position(c + Vector3(0, 0.6, 0)).distance_to(p) < 90.0:
		ui.quick("caravan")
		return
	if view.works.rail.pick(p):
		ui.quick("railway")
		return
	var s := view.traffic.boat_pos()
	if s != Vector3.INF and cam.unproject_position(s + Vector3(0, 0.5, 0)).distance_to(p) < 90.0:
		ui.quick("harbor")
		return
	var on := _standing(p)
	if on[0]:
		_building(on[0])
		return
	var d: int = on[1]
	if d > 0:
		Audio.tap()
		ui.open("statue" if Game.city.decor_by_id(d).type == Statues.TYPE else "decor", d)
		return
	var gate := view.gates.pick(cam, p)
	if gate != "":
		Audio.tap()
		view.buildings.bounce(view.gates.node(gate), 0.35)
		ui.open("district", gate)
		return
	if view.plans.pick(cam, p) != "":
		Audio.tap()
		ui.open("plans")
		return
	if ui.sheet:
		Audio.play("close", -8.0)
		ui.close()
		return
	var far := _closed_region(p)
	if far != "":
		Audio.tap()
		ui.open("map", far)


func _building(b: Building) -> void:
	if b.type == "town_hall" and not Game.city.s.flags.has("wound"):
		_wind(b)
		return
	if b.ribbon:
		Game.city.cut_ribbon(b)
		return
	Audio.tap()
	view.buildings.bounce(view.buildings.views[b.id].root, 0.35)
	if b.type == "carousel" and b.active():
		view.works.ride.whirl()
	if b.type == "square" and b.phase == Building.Phase.READY:
		ui.open("feast")
	else:
		ui.open("building", b.id)


func _bubble(x: Overlay.Bub) -> void:
	var b: Building = Game.city.by_id.get(x.id)
	match x.kind:
		"wind":
			_wind(b)
		"ribbon":
			Game.city.cut_ribbon(b)
		"post":
			Audio.tap()
			ui.quick("post")
		"harbor", "caravan", "wheel", "guest":
			Audio.tap()
			ui.quick(x.kind)
		"spec":
			Audio.tap()
			ui.look_at_building(b)
			ui.open("spec", b.id)
		"feast":
			Audio.tap()
			ui.look_at_building(b)
			ui.open("feast")
		"moment":
			ui.snap(x.scene)
		"wish", "kid":
			Audio.play("squeak", -4.0, 1.0 if x.kind == "wish" else 1.35)
			ui.show_resident(Game.city.pop.by_id(x.id))
		_:
			Audio.tap()
			ui.open("building", x.id)


func _wind(b: Building) -> void:
	if Game.city.wind_clock():
		view.buildings.bounce(view.buildings.views[b.id].root, 1.0)
		view.fx.sparkle(view.buildings.center_of(b) + Vector3(0, 2.4, 0), 24, 1.6)
		Audio.buzz(60)
		view.rig.fly_to(view.buildings.center_of(b) + Vector3(0, 0, 2.0), 34.0)


func _closed_region(p: Vector2) -> String:
	var t := placer.tile_at(p)
	var id := Game.city.grid.region_id(t)
	return id if id != "" and not Game.city.s.regions.has(id) else ""


# --- settings ---------------------------------------------------------------------------------------------

func _on_pref(k: String) -> void:
	match k:
		"fps":
			Engine.max_fps = int(Prefs.at("fps"))
		"quality", "drop":
			if view:
				_apply_quality()
		"clock_mode":
			if view:
				_apply_clock()


func _apply_quality() -> void:
	var q := Prefs.quality()
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.scaling_3d_scale = [0.72, 0.88, 1.0][q]
	# simpler shapes as soon as the difference is about this many pixels
	vp.mesh_lod_threshold = [4.5, 3.0, 2.0][q]
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	view.set_quality(q)
	view.world.atmosphere.sun.shadow_enabled = true
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], q == 0)


## With automatic quality the game takes one step back when it stays slow for about ten seconds.
func _keep_pace(dt: float) -> void:
	if int(Prefs.at("quality")) >= 0 or Prefs.quality() == 0 or dt > 0.5:
		return
	_tune[0] += 1
	_tune[1] += dt
	if _tune[1] < 3.0:
		return
	var fps: float = _tune[0] / _tune[1]
	_tune = [0, 0.0, _tune[2] + 1 if fps < minf(27.0, int(Prefs.at("fps")) * 0.9) else 0]
	if _tune[2] >= 3:
		_tune[2] = 0
		Prefs.put("drop", int(Prefs.at("drop")) + 1)


func _apply_clock() -> void:
	view.world.atmosphere.real_clock = int(Prefs.at("clock_mode")) == 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and ui and not _back():
		Game.save()
		get_tree().quit()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and ui:
		_back()


## Leaves whatever is open. False when there was nothing to leave.
func _back() -> bool:
	if placer.active():
		placer.cancel()
	elif ui.modal:
		ui.dismiss()
	elif ui.sheet:
		ui.close()
	else:
		return false
	return true


# --- opening picture ------------------------------------------------------------------------------------------

class Splash extends CanvasLayer:
	var pic: Control

	func _init() -> void:
		layer = 20

	func _ready() -> void:
		pic = Face_.new()
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.theme = Ui.theme
		add_child(pic)

	func leave() -> void:
		pic.set("closing", true)
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(pic, "modulate:a", 0.0, 0.45)
		tw.tween_callback(queue_free)

	## Alarm clock drawn with the interface pen, the key turns while the garden is being laid out.
	class Face_ extends Control:
		var closing := false
		var t := 0.0

		func _process(dt: float) -> void:
			t += dt
			queue_redraw()

		func _draw() -> void:
			draw_rect(Rect2(Vector2.ZERO, size), Color("f5e3bd"))
			var c := size * Vector2(0.5, 0.43)
			var s := minf(size.x, size.y) / 1080.0
			for i in 7:
				draw_circle(Vector2(size.x * (0.08 + i * 0.145), size.y + 60.0 * s), 170.0 * s, Color("c9dc97"), true, -1, true)
			var i := Ui.tex("clock")
			var d := 420.0 * s
			var tilt := sin(t * 22.0) * 0.05 * maxf(0.0, sin(t * 2.4))
			draw_set_transform(c, tilt, Vector2.ONE)
			draw_texture_rect(i, Rect2(Vector2(-d, -d) * 0.5, Vector2(d, d)), false)
			draw_set_transform(Vector2.ZERO)
			_word("Hamster City", c + Vector2(0, 330.0 * s), int(118 * s), Ui.INK, Ui.WHITE)

		func _word(w: String, p: Vector2, fs: int, ink: Color, rim: Color) -> void:
			var wd := Ui.bold.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(Ui.bold, p - Vector2(wd * 0.5, 0), w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.24), rim)
			draw_string(Ui.bold, p - Vector2(wd * 0.5, 0), w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
