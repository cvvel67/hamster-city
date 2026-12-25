class_name GameUi
extends CanvasLayer
## Conductor of the interface: opens sheets, queues cards in the middle, turns city events into
## notes, sounds and flying rewards. Knows the town only through Game.city and CityView.

const SHEETS := {
	"build": "build_sheet", "building": "building_sheet", "decor": "decor_sheet", "statue": "statue_sheet", "people": "people_sheet", "resident": "resident_sheet",
	"tasks": "tasks_sheet", "map": "map_sheet", "town": "town_sheet", "storage": "storage_sheet", "research": "research_sheet",
	"album": "album_sheet", "chronicle": "chronicle_sheet", "orders": "orders_sheet", "harbor": "harbor_sheet", "caravan": "caravan_sheet",
	"works": "works_sheet", "sky": "sky_sheet", "feast": "feast_sheet", "plans": "plans_sheet", "mood": "mood_sheet", "settings": "settings_sheet", "level": "level_sheet", "acorns": "acorns_sheet",
	"spec": "spec_sheet", "paint": "paint_sheet", "almanac": "almanac_sheet", "moments": "moments_sheet", "licenses": "licenses_sheet",
	"district": "district_sheet", "guest": "guest_sheet", "guests": "guests_sheet", "wardrobe": "wardrobe_sheet", "toys": "toys_sheet",
}
const SEASON_PIC := {"spring": "blossom", "summer": "sun", "autumn": "mapleleaf", "winter": "flake"}

var view: CityView
var city: City
var placer: Placer
var overlay: Overlay
var hud: Hud
var place_bar: PlaceBar
var toasts: Toasts
var guide: Guide
var sheet: Sheet
var kind := ""
var root: Control
var safe_top := 0.0
var safe_bottom := 0.0
var wide := false                     # a computer or a tablet on its side: sheets stand at the right
var modal: Control
var curtain := false                  # a feast is on: the town has the whole screen, cards wait
var _card: PanelContainer
var _modals: Array = []
var _fly: Control
var _home_view := []                  # camera before the map opened
var _map_part := -1.0
var _earned := 0.0
var _earn_wait := 4.0
var _rent_wait := 9.0
var _feast_wait := 9.0


func setup(v: CityView, p: Placer) -> void:
	view = v
	city = v.city
	placer = p
	layer = 2
	root = Control.new()
	root.theme = Ui.theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	add_child(Portraits.new())
	_safe_area()
	overlay = Overlay.new()
	root.add_child(overlay)
	overlay.setup(v)
	placer.setup(v, overlay)
	hud = Hud.new()
	root.add_child(hud)
	hud.setup(self)
	place_bar = PlaceBar.new()
	root.add_child(place_bar)
	place_bar.setup(self, placer)
	guide = Guide.new()
	root.add_child(guide)
	guide.setup(self)
	toasts = Toasts.new()
	toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toasts.offset_top = safe_top + 226
	root.add_child(toasts)
	_fly = Control.new()
	_fly.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fly)
	placer.finished.connect(_placed)
	city.happened.connect(_on_event)
	view.crowd.delivered.connect(_delivered)
	view.moments.note.connect(_moment_note)
	view.feasts.over.connect(_feast_over)
	overlay.moment_hint.connect(func() -> void: toast(Loc.t("toast.snap_hint"), "i_photo"))
	root.resized.connect(_arrange)
	_arrange()


func _arrange() -> void:
	wide = root.size.x > root.size.y * 1.15
	if OS.has_feature("web"):
		_page_room()
	hud.arrange()
	place_bar.arrange()
	if sheet:
		sheet.arrange()
	_fit_card()


func _safe_area() -> void:
	if not OS.has_feature("mobile"):
		safe_top = 26.0
		safe_bottom = 10.0
		return
	var a := DisplayServer.get_display_safe_area()
	var w := DisplayServer.window_get_size()
	var k := root.get_viewport_rect().size.y / maxf(w.y, 1.0)
	safe_top = clampf(a.position.y * k, 24.0, 160.0)
	safe_bottom = clampf((w.y - a.end.y) * k, 8.0, 120.0)


## In a browser the page knows what the phone or the surrounding site puts over the edges of the picture.
func _page_room() -> void:
	var page := JavaScriptBridge.get_interface("window")
	if page.townEdges == null:
		return
	var k := root.size.y / maxf(page.innerHeight, 1.0)
	safe_top = maxf(26.0, float(page.townEdges(0)) * k)
	safe_bottom = maxf(10.0, float(page.townEdges(1)) * k)
	if toasts:
		toasts.offset_top = safe_top + 226


# --- sheets ---------------------------------------------------------------------------------------

func open(k: String, a: Variant = null) -> void:
	if modal or placer.active() or not _there(k, a):
		return
	if kind == k and sheet and typeof(a) == typeof(sheet.arg) and a == sheet.arg:
		close()
		return
	var was_map := kind == "map"
	if sheet:
		sheet.shut()
		sheet = null
	if was_map and k != "map":
		_leave_map()
	kind = k
	Audio.play("open", -9.0)
	hud.tuck(true, k == "map")
	if k == "map":
		_enter_map()
	sheet = load("res://src/ui/sheets/%s.gd" % SHEETS[k]).new()
	root.add_child(sheet)
	root.move_child(sheet, guide.get_index())
	sheet.start(self, a)


## What a sheet is about may be gone by the time a finger or an old note asks for it.
func _there(k: String, a: Variant) -> bool:
	match k:
		"building", "spec":
			return city.by_id.has(a)
		"paint":
			return a is String or city.by_id.has(a)
		"decor", "statue":
			return not city.decor_by_id(int(a)).is_empty()
		"resident":
			return city.pop.by_id(int(a)) != null
	return true


## Something on its way out takes no more taps, and lets none through to the town.
static func numb(c: Control) -> void:
	for x in c.get_children():
		if x is Control:
			(x as Control).mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED


func close() -> void:
	if sheet == null:
		return
	if kind == "map":
		_leave_map()
	sheet.shut()
	sheet = null
	kind = ""
	view.rig.view_shift = 0.0
	view.rig.side_shift = 0.0
	view.rig.follow = Callable()
	toasts.offset_right = 0.0
	hud.tuck(false)
	hud.refresh()
	_next_card.call_deferred()


## Sheets report how much of the screen they hide, the camera recentres on the rest.
func covered(part: float) -> void:
	view.rig.view_shift = 0.0 if wide else clampf(part - 0.06, 0.0, 0.62)
	view.rig.side_shift = (Sheet.WIDTH + 28.0) / maxf(root.size.x, 1.0) if wide else 0.0
	toasts.offset_right = -(Sheet.WIDTH + 28.0) if wide else 0.0      # never over the panel beside the town
	if kind == "map" and _map_part < part - 0.02:
		_map_part = part
		_frame_map()


func _enter_map() -> void:
	overlay.plates = true
	_home_view = [view.rig.t_focus, view.rig.t_dist]
	_map_part = -1.0
	view.rig.bounds = []
	view.rig.steep = 1.0


## All name plates on the part of the screen that the sheet leaves free.
func _frame_map() -> void:
	var pts: Array[Vector3] = []
	for r in view.world.map.regions:
		pts.append(Vector3(r.cx, view.world.map.height_of(Vector2i(int(r.cx), int(r.cz))) + 2.0, r.cz))
	var edge := Vector2(330.0 / root.size.x, (safe_top + 190.0) / root.size.y)
	var f: Array = view.rig.frame(pts, edge, view.rig.view_shift, view.rig.side_shift)
	view.rig.t_focus = f[0]
	view.rig.t_dist = f[1]


func _leave_map() -> void:
	overlay.plates = false
	view.rig.steep = 0.0
	view.rig.bounds = view.world.camera_bounds() + view.works.bounds()
	if _home_view.size() == 2:
		view.rig.fly_to(_home_view[0], _home_view[1])
	_home_view = []


func look_at_building(b: Building, d := 24.0) -> void:
	_home_view = []
	view.rig.fly_to(view.buildings.center_of(b), minf(view.rig.t_dist, d) if view.rig.t_dist > 14.0 else 20.0)


func show_building(b: Building) -> void:
	look_at_building(b)
	open("building", b.id)


func show_resident(r: Resident) -> void:
	open("resident", r.id)


# --- placement --------------------------------------------------------------------------------------

func place(f: Callable) -> void:
	if modal:
		return
	if placer.active():
		placer.cancel()
	if sheet:
		close()
	hud.tuck(true)
	f.call()
	place_bar.open()


func _placed(_done: bool) -> void:
	place_bar.shut()
	hud.tuck(false)
	hud.refresh()


# --- quick buttons and shared actions -------------------------------------------------------------------

func quick(id: String) -> void:
	match id:
		"wheel":
			if city.s.boost_left <= 0.0:
				city.start_boost()
			else:
				show_building(city.first("wheel"))
		"post":
			look_at_building(city.first("post"))
			open("orders")
		"harbor":
			look_at_building(city.first("harbor"), 34.0)
			open("harbor")
		"carousel", "observatory", "railway", "balloon":
			if city.first(id):
				show_building(city.first(id))
		"caravan":
			var p := view.traffic.caravan_pos()
			if p != Vector3.INF:
				view.rig.fly_to(p, 22.0)
			open("caravan")
		"guest":
			if city.guests.here():
				open("guest")
		"wish":
			for r in city.stories.wishes():
				if city.stories.wish_ready(r):
					show_resident(r)
					return


func can_open_region() -> bool:
	for r: Dictionary in Defs.regions:
		if city.can_unlock(r.id) == "":
			return true
	return false


## Things waiting behind the town button.
func town_news() -> int:
	var k := 0
	if city.first("library"):
		for r: Dictionary in Defs.research:
			if city.progress.research_open(r) and city.has(city.progress.research_cost(r)):
				k += 1
				break
	if city.progress.spare_treasures() >= 3 and city.s.treasures.size() < Defs.treasure_ids.size():
		k += 1
	if city.feasts.why_not() in ["", "ready"]:
		k += 1
	if city.works.news():
		k += 1
	if city.toys.news():
		k += 1
	return k


## Great moments that nobody has seen, because they happened while the player was away.
func catch_up(journal: Array) -> void:
	var up := {}
	for e: Array in journal:
		var d: Dictionary = e[1]
		match String(e[0]):
			"level":
				if up.is_empty():
					up = {seeds = 0.0, acorns = 0, unlocks = []}
				up.level = d.level
				up.seeds += float(d.seeds)
				up.acorns += int(d.acorns)
				up.unlocks.append_array(d.unlocks)
			"rare":
				if city.pop.by_id(d.id):
					card(func(v: VBoxContainer) -> void: Cards.rare(self, v, city.pop.by_id(d.id), d.coat), 900.0, "level")
			"set":
				card(func(v: VBoxContainer) -> void: Cards.set_done(self, v, d.id), 900.0, "level")
	if not up.is_empty():
		card(func(v: VBoxContainer) -> void: Cards.level_up(self, v, up), 920.0, "level")


func claim_goal(from: Vector2) -> void:
	var g := city.progress.claim_goal()
	if g.is_empty():
		return
	Audio.play("goal")
	Audio.buzz(30)
	fly("seeds", 9, from)
	if int(g.acorns) > 0:
		fly("acorns", int(g.acorns), from, 0.15)
	hud.refresh()
	guide.next_goal()


## Little stream of coins from anywhere on screen into the purse.
func fly(id: String, count: int, from: Vector2, delay := 0.0) -> void:
	for i in mini(count, 14):
		var t := Ui.icon(id, 62)
		t.size = Vector2(62, 62)
		_fly.add_child(t)
		t.position = from - Vector2(31, 31)
		t.scale = Vector2.ZERO
		t.pivot_offset = Vector2(31, 31)
		var burst := from + Vector2.from_angle(randf() * TAU) * randf_range(40, 130) - Vector2(31, 31)
		var tw := t.create_tween()
		tw.tween_interval(delay + i * 0.03)
		tw.tween_property(t, "scale", Vector2.ONE, 0.12)
		tw.parallel().tween_property(t, "position", burst, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(t, "position", hud.purse_pos(id) - Vector2(31, 31), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(t, "scale", Vector2.ONE * 0.7, 0.42)
		tw.tween_callback(func() -> void:
			hud.bump(id)
			if i % 3 == 0:
				Audio.play("coin", -9.0, 1.0 + i * 0.02)
			t.queue_free())


func toast(text: String, pic := "", who: Resident = null, tap := Callable()) -> void:
	toasts.note(text, pic, who, tap)


## Click of the camera: a white flash, then the scene is asked to hold still.
func snap(sc: StreetScene) -> void:
	if sc == null or sc.snapped:
		return
	Audio.play("shutter", -3.0)
	Audio.buzz(20)
	var f := ColorRect.new()
	f.color = Color(1, 1, 0.97, 0.0)
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.75, 0.05)
	tw.tween_property(f, "color:a", 0.0, 0.35)
	tw.tween_callback(f.queue_free)
	city.s.flags["snap_hint"] = true
	overlay.refresh()
	view.moments.shoot(sc)


## A repeated picture drops out of the camera and flies into the album.
func _keepsake(id: String) -> void:
	var p := Polaroid.make(Polaroid.texture(city, id), Loc.t("m." + id), 330.0, 32)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_fly.add_child(p)
	p.reset_size()
	p.pivot_offset = p.size * 0.5
	var mid := root.size * Vector2(0.5, 0.45) - p.size * 0.5
	p.position = mid + Vector2(0, 60)
	p.scale = Vector2.ONE * 0.3
	p.rotation = 0.25
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "position", mid, 0.28)
	tw.parallel().tween_property(p, "rotation", -0.05, 0.28)
	tw.tween_interval(1.25)
	var b: Control = hud.nav.town
	tw.tween_property(p, "position", b.global_position + b.size * 0.5 - p.size * 0.5, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "scale", Vector2.ONE * 0.12, 0.42)
	tw.parallel().tween_property(p, "rotation", 0.5, 0.42)
	tw.tween_callback(func() -> void:
		Ui.pop(b, 0.85, 0.2)
		p.queue_free())


func _moment_note(k: String, r: Resident) -> void:
	if k == "birthday" and r:
		toast(Loc.t("toast.birthday", [Ui_name(r)]), "", r, show_resident.bind(r))


# --- cards in the middle ------------------------------------------------------------------------------------

## Queues a card. `make` builds the content column, the card closes through `dismiss`.
func card(make: Callable, wide := 900.0, sound := "open") -> void:
	_modals.append([make, wide, sound])
	_next_card()


func _next_card() -> void:
	# nobody interrupts a conversation
	if modal or curtain or _modals.is_empty() or placer.active() or (kind == "guest" and sheet):
		return
	var m: Array = _modals.pop_front()
	if sheet:
		close()
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.09, 0.05, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(dim)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(mid)
	var p := PanelContainer.new()
	_card = p
	p.resized.connect(_fit_card)
	var b := StitchBox.make(Ui.PAPER, Ui.PAPER_EDGE, Ui.THREAD, 72, 18)
	b.pad(54, 52)
	b.shadow = 40
	p.add_theme_stylebox_override("panel", b)
	p.custom_minimum_size.x = m[1]
	mid.add_child(p)
	var v := Ui.col(24)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	root.add_child(modal)
	(m[0] as Callable).call(v)
	_fit_card()
	modal.create_tween().tween_property(dim, "color:a", 0.45, 0.25)
	Ui.pop(p, 0.72, 0.42)
	modal.set_meta("paper", p)
	Audio.play(m[2], -3.0)


func dismiss() -> void:
	if modal == null:
		return
	var m := modal
	modal = null
	numb(m)
	Audio.play("close", -8.0)
	var tw := m.create_tween()
	tw.tween_property(m, "modulate:a", 0.0, 0.18)
	tw.tween_callback(m.queue_free)
	tw.tween_callback(_next_card)


## A card taller than the window shrinks until its button is in reach.
func _fit_card() -> void:
	if modal == null or not is_instance_valid(_card):
		return
	var need := _card.size.max(_card.get_combined_minimum_size()) + Vector2(40, 40)
	var k := minf(1.0, minf(root.size.x / need.x, root.size.y / need.y))
	var mid: Control = _card.get_parent()
	mid.scale = Vector2(k, k)
	mid.position = Vector2.ZERO
	mid.size = root.size / k


## Yes/no question for things that cannot be taken back.
func ask(text: String, sub: String, yes: String, then: Callable, pic := "", tone := Ui.RED) -> void:
	card(func(v: VBoxContainer) -> void:
		if pic != "":
			v.add_child(Ui.icon(pic, 200))
		var t := Ui.title(text, 50)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		if sub != "":
			var s := Ui.para(sub, 36)
			s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(s)
		var h := Ui.row(20)
		var n := Btn.make(Loc.t("ui.no"), Ui.CREAM, 42)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.pressed.connect(dismiss)
		var y := Btn.make(yes, tone, 42)
		y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		y.pressed.connect(func() -> void:
			dismiss()
			then.call())
		h.add_child(n)
		h.add_child(y)
		v.add_child(h))


# --- the town reports ------------------------------------------------------------------------------------------

func _on_event(k: String, d: Dictionary) -> void:
	var b: Building = city.by_id.get(d.get("id", 0)) if d.has("id") and d.id is int else null
	match k:
		"built":
			Audio.play("built", -2.0)
		"upgraded":
			Audio.play("upgrade", -2.0)
		"upgrading":
			Audio.play("hammer", -2.0)
		"spec":
			Audio.play("goal", -2.0)
			Audio.buzz(24)
			if b:
				toast(Loc.t("toast.spec", [Loc.t("b." + b.type), Loc.t("spec." + d.spec)]), "spec_" + d.spec)
		"painted":
			Audio.play("ribbon", -4.0, 1.15)
		"weather":
			if d.kind != "":
				Audio.play("wish", -12.0, 0.9)
				toast(Loc.t("weather.%s.t" % d.kind), "w_" + d.kind, null, open.bind("almanac"))
		"snap":
			var id: String = d.id
			if d.get("quiet", false):
				pass                       # it is shown when the dance is over
			elif d.first:
				var got := d.duplicate()
				card(func(v: VBoxContainer) -> void: Cards.moment(self, v, id, true, got), 900.0, "treasure")
			else:
				_keepsake(id)
				if d.has("seeds"):
					fly("seeds", 5, root.size * Vector2(0.5, 0.45), 0.9)
		"removed", "decor_removed":
			Audio.play("remove", -4.0)
		"ribbon":
			Audio.play("ribbon")
			if b:
				overlay.floater(overlay.roof(b), "+" + Loc.num(d.seeds), "seeds", 54)
		"resident":
			var r := city.pop.by_id(d.id)
			if r and r.hero == "" and city.s.residents.size() > 1:
				Audio.play("squeak", -5.0)
				toast(Loc.t("toast.resident", [Ui_name(r)]), "", r, show_resident.bind(r))
		"friends", "best":
			var one := city.pop.by_id(d.a)
			Audio.play("wish", -6.0 if k == "best" else -11.0, 1.0 if k == "best" else 1.15)
			toast(Loc.t("toast." + k, [Ui_name(one), Ui_name(city.pop.by_id(d.b))]), "i_friends", null, show_resident.bind(one))
		"kid":
			var small := city.pop.by_id(d.id)
			card(func(v: VBoxContainer) -> void: Cards.kid(self, v, small), 900.0, "level")
		"grown":
			var big := city.pop.by_id(d.id)
			Audio.play("goal", -2.0)
			Audio.buzz(24)
			toast(Loc.t("toast.grown", [Ui_name(big)]), "", big, show_resident.bind(big))
			if city.s.stat("raised") == 1.0:
				fly("acorns", 2, root.size * Vector2(0.5, 0.45))
		"rare":
			var guest := city.pop.by_id(d.id)
			var coat: String = d.coat
			Audio.play("treasure", -4.0)
			toast(Loc.t("toast.rare"), "i_rare")
			card(func(v: VBoxContainer) -> void: Cards.rare(self, v, guest, coat), 900.0, "level")
		"clothes":
			Audio.play("coin", -4.0)
		"dressed":
			Audio.play("ribbon", -9.0, 1.25)
		"level":
			var info := d.duplicate()
			card(func(v: VBoxContainer) -> void: Cards.level_up(self, v, info), 920.0, "level")
		"skilled":
			var r := city.pop.by_id(d.id)
			if r:
				Audio.play("goal", -7.0, 1.2)
				toast(Loc.t("toast.skilled", [Ui_name(r), d.level]), "", r, show_resident.bind(r))
		"order":
			if d.get("i", -1) >= 0 and city.s.orders[d.i].get("wait", 0.0) <= 0.0:
				Audio.play("paper", -8.0)
		"order_done":
			Audio.play("coin")
			Audio.play("paper", -4.0)
		"boat":
			Audio.play("boat", -4.0)
			toast(Loc.t("toast.boat"), "v_boat", null, quick.bind("harbor"))
		"crate":
			Audio.play("coin")
			Audio.play("place", -8.0, 1.3)
		"sail":
			Audio.play("boat", -3.0, 1.1)
			if d.full:
				toast(Loc.t("toast.sail"), "acorns")
		"caravan":
			if d.here:
				Audio.play("bell", -4.0)
				toast(Loc.t("toast.caravan"), "v_caravan", null, quick.bind("caravan"))
		"caravan_sale":
			Audio.play("coin")
		"wish":
			Audio.play("wish", -7.0)
		"granted":
			Audio.play("wish")
			var a: Agent = view.crowd.by_rid.get(d.id)
			if a:
				view.fx.hearts(a.pos + Vector3(0, 1.0, 0), 7)
				view.crowd.react(a, Agent.CHEER, 2.4)
				overlay.floater(a.pos + Vector3(0, 1.0, 0), "+" + Loc.num(d.seeds), "seeds", 50)
		"found":
			Audio.play("find")
			Audio.buzz(18)
			var t := Vector2i(int(d.tile) % view.world.map.size, int(d.tile) / view.world.map.size)
			var p := Vector3(t.x + 0.5, view.world.map.height_of(t) + 0.6, t.y + 0.5)
			view.fx.sparkle(p, 14, 0.7)
			for id: String in ["seeds", "ideas", "acorns"]:
				if d.has(id):
					overlay.floater(p, "+" + Loc.num(d[id]), id, 56)
			if d.has("thread"):
				overlay.floater(p, "+" + Loc.num(d.thread), "thread", 56)
				toast(Loc.t("toast.yarn", [Loc.num(d.thread)]), "thread")
		"treasure":
			var id: String = d.id
			var fresh: bool = d.fresh
			if fresh and city.toys.paw != "":
				# the player is busy with something else and may look at it later
				Audio.play("treasure", -9.0)
				toast(Loc.t("toast.brought", [Loc.t("toy." + city.toys.paw), Loc.t("t." + id)]), id, null, open.bind("album"))
			elif fresh:
				card(func(v: VBoxContainer) -> void: Cards.treasure(self, v, id), 820.0, "treasure")
			else:
				toast(Loc.t("toast.spare", [Loc.t("t." + id)]), id)
		"set":
			var sid: String = d.id
			card(func(v: VBoxContainer) -> void: Cards.set_done(self, v, sid), 900.0, "level")
		"boost":
			if d.on:
				Audio.play("wheel")
				Audio.buzz(40)
				toast(Loc.t("toast.boost", [Loc.pct(city.boost_mult() - 1.0)]), Ui.G_BOOST)
				view.crowd.cheer(view.buildings.center_of(city.first("wheel")), 12.0)
			else:
				toast(Loc.t("toast.boost_off"), Ui.G_BOOST)
		"region":
			_reveal(d.id)
		"research":
			Audio.play("research")
			toast(Loc.t("toast.research", [Loc.t("r." + d.id)]), "ideas")
		"hero":
			var hid: String = d.id
			card(func(v: VBoxContainer) -> void: Cards.hero(self, v, hid), 900.0, "level")
		"achievement":
			Audio.play("goal")
		"daily_done":
			Audio.play("goal")
			if d.all:
				toast(Loc.t("toast.daily_all"), "acorns")
		"plan":
			if d.on:
				Audio.play("place", -4.0, 1.5)
				Audio.buzz(12)
				if not city.s.flags.has("plan_hint"):
					city.s.flags["plan_hint"] = true
					toast(Loc.t("toast.plan"), Note.picture(d.plan), null, open.bind("plans"))
		"plan_go":
			var words := Note.words(d.plan)
			var p: Dictionary = d.plan
			toast(Loc.t("toast.plan_go", [words]), Note.picture(p), null, func() -> void:
				if p.kind == "up" and city.by_id.has(int(p.what)):
					look_at_building(city.by_id[int(p.what)]))
		"gate":
			var name_ := Loc.t("reg." + d.region)
			var theme_ := city.districts.theme(d.region)
			if d.how == "moved":
				return
			Audio.play("region" if d.how == "new" else "ribbon", -4.0)
			toast(Loc.t("toast.gate", [name_, Loc.t("gate." + theme_).to_lower() if Loc.lang == "pl" else Loc.t("gate." + theme_)]), "sign_" + theme_, null, open.bind("district", d.region))
		"gate_grows":
			var sign_ := "sign_" + city.districts.theme(d.region)
			var where := Loc.t("reg." + d.region)
			if not d.up:
				toast(Loc.t("toast.gate_down", [where]), sign_, null, open.bind("district", d.region))
				return
			Audio.play("goal" if d.stage == 3 else "built", -3.0)
			toast(Loc.t("toast.gate%d" % d.stage, [where]), sign_, null, open.bind("district", d.region))
			if d.acorns > 0:
				fly("acorns", d.acorns, root.size * 0.5, 0.3)
		"toy":
			Audio.play("wind", -3.0, 1.2)
			Audio.buzz(30)
			toast(Loc.t("toast.toy" if d.level == 1 else "toast.toy_up", [Loc.t("toy." + d.id)]), "tin_" + d.id, null, open.bind("toys", d.id))
		"decor":
			if city.decor_by_id(d.id).get("type", "") == Statues.TYPE:
				open.call_deferred("statue", int(d.id))
		"statue":
			Audio.play({"silver": "goal", "gold": "treasure", "cast": "hammer"}.get(d.how, "turn"), -4.0)
			if d.how in ["silver", "gold"]:
				Audio.buzz(30)
		"toy_rest":
			Audio.play("turn", -5.0, 0.9 if d.on else 0.7)
		"toy_done":
			if d.seeds > 0.0 and d.id != "mouse":
				overlay.floater(view.toys.where(d.id) + Vector3(0, 1.3, 0), "+" + Loc.num(d.seeds), "seeds", 48)
		"plan_ready":
			Audio.play("wish", -4.0)
			toast(Loc.t("toast.plan_ready", [Note.words(d.plan)]), Note.picture(d.plan), null, open.bind("map", d.plan.what))
		"feast_work":
			Audio.play("hammer", -2.0)
		"feast_step":
			Audio.play("built", -3.0)
			var left := Feasts.STEPS - int(d.step)
			toast(Loc.t("toast.feast_ready") if left == 0 else Loc.t("toast.feast_step", [Loc.t("feast.%s.%d" % [d.season, d.step])]), "b_square_1", null, open.bind("feast"))
		"feast", "festyn":
			Audio.play("wind")
			Audio.buzz(40)
			_raise_curtain()
		"guest":
			var who: String = d.id
			Audio.play("v_" + who, -3.0)
			toast(Loc.t("guest.%s.come" % who) if int(d.ch) >= 0 else Loc.t("guests.visit", [Loc.t("guest." + who)]), "guest_" + who, null, quick.bind("guest"))
		"guest_talk":
			Audio.play("goal", -3.0)
			Audio.buzz(24)
			if d.get("whole", false):
				card(func(v: VBoxContainer) -> void: Cards.postcard(self, v), 960.0, "level")
		"balloon":
			if d.get("back", false):
				Audio.play("bell", -3.0)
				toast(Loc.t("toast.balloon"), "v_balloon", null, quick.bind("balloon"))
		"ride_ready":
			Audio.play("musicbox", -14.0)
			toast(Loc.t("toast.ride_ready"), Ui.building_icon("carousel", city.works.stage("carousel")), null, quick.bind("carousel"))
		"ride":
			Audio.play("wind", -3.0)
			Audio.buzz(30)
		"ride_over":
			Audio.play("goal", -5.0)
			for p: Array in d.pairs:
				if city.pop.by_id(p[0]) and city.pop.by_id(p[1]) and float(p[3]) < 0.999:
					toast(Loc.t("toast.ride", [Ui_name(city.pop.by_id(p[0])), Ui_name(city.pop.by_id(p[1]))]), "i_friends", null, show_resident.bind(city.pop.by_id(p[0])))
			if curtain and view.feasts.party == null and not view.works.rail.riding:
				get_tree().create_timer(4.0).timeout.connect(func() -> void:
					if curtain and view.feasts.party == null and not view.works.rail.riding:
						lower_curtain())
		"wound":
			Audio.play("wind")
			view.crowd.cheer(view.buildings.center_of(city.first("town_hall")), 20.0)
	hud.refresh()
	if sheet:
		sheet.on_event(k, d)
		if k == "day" and sheet and not sheet._shut:
			sheet.rebuild()                # other tasks, another feast, another night


## Nothing but the town while it dances; the first touch brings the controls back.
func _raise_curtain(show := false) -> void:
	if view.feasts.party == null and not show:
		return
	curtain = true
	overlay.hush = true
	hud.tuck(true, true)


func lower_curtain() -> void:
	if not curtain:
		return
	curtain = false
	view.works.rail.leave()
	overlay.hush = false
	if sheet == null and not placer.active():
		hud.tuck(false)
	_next_card()


## The invited pairs have the carousel and the player's whole attention for half a minute.
func watch_ride() -> void:
	if sheet:
		close()
	view.rig.fly_to(view.works.ride.center() + Vector3(0, 1.1, 0), 15.5)
	_raise_curtain(true)


## Waves goodbye to the balloon until it is a dot in the sky.
func watch_balloon() -> void:
	if sheet:
		close()
	var air := view.works.air
	view.rig.follow = func() -> Variant: return air.eye() + Vector3(0, 1.4, 0) if curtain and air.leaving() else null
	view.rig.t_dist = 26.0
	_raise_curtain(true)
	await get_tree().create_timer(BalloonFlight.AWAY * 0.72).timeout
	if curtain and air.leaving():
		var home := air.center()
		lower_curtain()
		view.rig.fly_to(home, 30.0)


func ride_train() -> void:
	if view.works.rail.stage == 0:
		return
	if sheet:
		close()
	Audio.play("whistle", -4.0)
	view.works.rail.board()
	_raise_curtain(true)
	if not city.s.flags.has("train_hint"):
		city.s.flags["train_hint"] = true
		toast(Loc.t("rail.leave"), "v_train")


func _feast_over(got: Dictionary) -> void:
	_modals.push_front([func(v: VBoxContainer) -> void: Cards.feast(self, v, got), 900.0, "level"])
	lower_curtain()
	_next_card()


## The clouds part: camera swings over, the new land introduces itself.
func _reveal(id: String) -> void:
	_home_view = []
	if sheet:
		close()
	Audio.play("region")
	hud.tuck(true, true)
	for r in view.world.map.regions:
		if r.id == id:
			var p := Vector3(r.cx, view.world.map.height_of(Vector2i(int(r.cx), int(r.cz))), r.cz)
			view.rig.bounds = view.world.camera_bounds() + view.works.bounds()
			view.rig.fly_to(p, 58.0)
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				view.rig.fly_to(p, 34.0)
				view.fx.confetti(p + Vector3(0, 4, 0), 60, 1.4))
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		hud.tuck(false)
		card(func(v: VBoxContainer) -> void: Cards.region(self, v, id), 920.0, "level"))


static func Ui_name(r: Resident) -> String:
	return Loc.t("h." + r.hero) if r.hero != "" else r.name


# --- honest little numbers over the roofs ---------------------------------------------------------------------

func _process(dt: float) -> void:
	if city == null or not Game.running:
		return
	var e := city.eco
	_earned += (e.income - e.rent) * dt / 60.0
	_earn_wait -= dt
	_rent_wait -= dt
	var calm := not placer.active() and modal == null and view.rig.dist < 60.0
	_feast_wait -= dt
	if _feast_wait <= 0.0:
		_feast_wait = 3.0
		_announce()
	if _earn_wait <= 0.0:
		_earn_wait = 4.0
		var stalls := city.s.buildings.filter(func(b: Building) -> bool: return b.type == "market" and b.active())
		if stalls.size() > 0 and _earned >= 1.0:
			if calm:
				var b: Building = stalls[randi() % stalls.size()]
				overlay.floater(overlay.roof(b) - Vector3(0, 0.8, 0), "+" + Loc.num(_earned / stalls.size()), "seeds", 38)
			_earned = 0.0
	if _rent_wait <= 0.0:
		_rent_wait = 12.0
		var homes := city.s.buildings.filter(func(b: Building) -> bool: return b.def.has("homes") and b.active())
		if homes.size() > 0 and calm and e.rent * 0.2 / homes.size() >= 0.5:
			var b: Building = homes[randi() % homes.size()]
			overlay.floater(overlay.roof(b) - Vector3(0, 0.8, 0), "+" + Loc.num(ceilf(e.rent * 0.2 / homes.size())), "seeds", 32)


## Once a day the town remembers which feast it is.
func _announce() -> void:
	if modal or sheet or curtain or placer.active() or int(city.s.flags.get("feast_day", -1)) == city.day or city.s.level < Feasts.FROM:
		return
	city.s.flags["feast_day"] = city.day
	if city.feasts.held() or city.feasts.ready():
		return
	var there := city.feasts.square() != null
	toast(Loc.t("toast.feast_day" if there else "toast.feast_none", [Loc.t("feast." + city.season)]), "feast_%s_a" % city.season, null, open.bind("feast"))


func _delivered(at: Vector3, good: String) -> void:
	if not placer.active() and view.rig.dist < 42.0:
		overlay.floater(at + Vector3(0, 0.9, 0), "", good, 40)


# --- names used by goals ---------------------------------------------------------------------------------------

static func goal_text(g: Dictionary) -> String:
	if Loc.has("goal." + String(g.get("id", ""))):
		return Loc.t("goal." + g.id)
	return task_text(g)


static func task_text(g: Dictionary) -> String:
	var n := Loc.num(g.n)
	match String(g.kind):
		"have":
			return Loc.t("task.have", [Loc.t("b." + g.of)])
		"level":
			return Loc.t("task.level", [Loc.t("b." + g.of), n])
		"made":
			return Loc.t("task.made", [Loc.t("g." + g.of), n]) if g.has("of") else Loc.t("task.made_any", [n])
		"region":
			return Loc.t("task.region", [Loc.t("reg." + g.of)])
	return Loc.t("task." + g.kind, [n])


static func goal_icon(g: Dictionary) -> String:
	match String(g.kind):
		"have", "level":
			return Ui.building_icon(g.of, int(g.n) if g.kind == "level" else 1)
		"made":
			return g.of if g.has("of") else "gear_c_crate"
		"region":
			return "r_" + g.of
	return {"wind": "clock", "residents": "gear_acorn", "decor": "decor_flowerbed", "sold": "seeds", "boost": "b_wheel_1", "orders": "mail", "wishes": "heart", "research": "ideas", "treasures": "gift", "boats": "v_boat", "balloon": "v_balloon", "festyn": "trophy", "upgrades": "hammer", "finds": "gift", "built": "hammer", "earned": "seeds", "days": "sun", "regions": "map", "friends": "i_friends", "kids": "i_kid", "coats": "i_rare", "dressed": "wear_top", "feasts": "b_square_1", "looks": "feast_autumn_c", "gates": "gate_craft", "district": "gate_garden", "plans": "hammer", "album": "i_photo", "stars": "b_observatory_1", "works": "b_carousel_1", "toys": "tin_mouse", "rides": "b_carousel_1"}.get(g.kind, "star")
