class_name CityView
extends Node3D
## The visible town: puts world, buildings, decorations and hamsters together and mirrors City events.

var city: City
var world: World
var rig: CameraRig
var buildings: BuildingLayer
var decor: DecorLayer
var crowd: Crowd
var life: Life
var fx: Fx
var traffic: Traffic
var sky: SkyShow
var sight: Sight
var moments: Moments
var visitors: Visitors
var feasts: FeastLayer
var plans: PlanLayer
var works: WorksLayer
var gates: GateLayer
var toys: ToyLayer
var quality := 1.0
var _find_nodes := {}
var _dust := 0.0


## 0 simple, 1 medium, 2 beautiful. The renderer's own settings are up to Main.
func set_quality(q: int) -> void:
	crowd.limit = [40, 80, 140][q]
	crowd.far_from = [24.0, 34.0, 46.0][q]
	world.cover.set_density([0.45, 0.75, 1.0][q])
	world.nature.set_quality(q)
	decor.set_quality(q)


func setup(c: City, density := 1.0) -> void:
	city = c
	world = World.new()
	add_child(world)
	world.setup(c.s.regions.keys(), c.s.cleared, {}, density)
	world.atmosphere.set_season(c.season, true)
	c.net.solid = world.nature.props
	c.net.sync(c.grid, c.s.wear_map)
	rig = CameraRig.new()
	add_child(rig)
	rig.bounds = world.camera_bounds()
	buildings = BuildingLayer.new()
	add_child(buildings)
	buildings.setup(c, world)
	decor = DecorLayer.new()
	add_child(decor)
	decor.setup(c, world)
	crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(c, world, rig)
	fx = Fx.new()
	add_child(fx)
	life = Life.new()
	add_child(life)
	life.setup(world, rig, quality)
	sky = SkyShow.new()
	add_child(sky)
	sky.setup(world, rig, life, fx, quality)
	sky.show_kind(c.weather.kind(), true)
	sky.star_landed.connect(func(_at: Vector3) -> void: city.stories.scatter("star", 1))
	traffic = Traffic.new()
	add_child(traffic)
	traffic.setup(c, world, crowd, fx)
	works = WorksLayer.new()
	works.process_priority = -1          # seats move before those who sit on them
	add_child(works)
	works.setup(self)
	rig.bounds += works.bounds()
	sight = Sight.new(self)
	moments = Moments.new()
	add_child(moments)
	moments.setup(self)
	visitors = Visitors.new()
	add_child(visitors)
	visitors.setup(self)
	feasts = FeastLayer.new()
	add_child(feasts)
	feasts.setup(self)
	plans = PlanLayer.new()
	add_child(plans)
	plans.setup(self)
	gates = GateLayer.new()
	add_child(gates)
	gates.setup(self)
	toys = ToyLayer.new()
	add_child(toys)
	toys.setup(self)
	crowd.splashed.connect(func(at: Vector3) -> void: fx.splash(at + Vector3(0, 0.05, 0), 9))
	crowd.loved.connect(func(at: Vector3) -> void: fx.hearts(at + Vector3(0, 1.0, 0), 4))
	_sync_finds()
	c.happened.connect(_on_event)


func _process(dt: float) -> void:
	if city == null:
		return
	if world.atmosphere.season != city.season and world.atmosphere.running:
		world.atmosphere.set_season(city.season)
	city.weather.night = world.atmosphere.is_night()
	crowd.rain = sky.rain
	# little clouds of dust around every building site
	_dust -= dt
	if _dust <= 0.0:
		_dust = 0.55
		for b in city.s.buildings:
			if b.phase != Building.Phase.READY and not b.queued:
				var a := randf() * TAU
				var c := buildings.center_of(b)
				fx.dust(c + Vector3(cos(a), 0, sin(a)) * b.size() * 0.42 + Vector3(0, randf() * 0.8, 0), 0.12, 3)
	var t := world.atmosphere.city_time
	for id: int in _find_nodes:
		var n: Node3D = _find_nodes[id]
		if not n.get_meta("rooted"):
			n.rotation.y = t * 1.6
			n.position.y = n.get_meta("y") + 0.34 + sin(t * 2.4 + id) * 0.08
		if randf() < dt * 1.6:
			fx.sparkle(n.position, 1, 0.35)


func _sync_finds() -> void:
	var seen := {}
	for f: Dictionary in city.s.finds:
		seen[f.id] = true
		if not _find_nodes.has(f.id):
			var what: Array = {"mushroom": ["street", "shroom", 0.9], "star": ["street", "fallen", 1.0], "yarn": ["street", "yarn", 0.72]}.get(f.get("kind", "gift"), ["goods", "gift", 0.62])
			var n := Models.instance(what[0], what[1])
			var t := Vector2i(int(f.tile) % world.map.size, int(f.tile) / world.map.size)
			n.position = Vector3(t.x + 0.5, world.map.height_of(t), t.y + 0.5)
			n.set_meta("y", n.position.y)
			n.scale = Vector3.ONE * float(what[2])
			n.set_meta("rooted", f.get("kind", "") in ["mushroom", "yarn"])
			add_child(n)
			_find_nodes[f.id] = n
	for id: int in _find_nodes.keys():
		if not seen.has(id):
			_find_nodes[id].queue_free()
			_find_nodes.erase(id)


func pick_find(screen: Vector2, reach := 80.0) -> int:
	var best := 0
	for id: int in _find_nodes:
		var d := rig.cam.unproject_position(_find_nodes[id].position).distance_to(screen)
		if d < reach:
			reach = d
			best = id
	return best


func _on_event(kind: String, d: Dictionary) -> void:
	match kind:
		"placed", "built", "upgrading", "upgraded", "moved", "removed", "ribbon":
			var tier_before := 0
			var b: Building = city.by_id.get(d.id)
			if buildings.views.has(d.id):
				tier_before = buildings.views[d.id].tier
			buildings.sync()
			crowd.sync()
			traffic.sync()
			moments.make_room()
			feasts.mark()
			works.sync()
			rig.bounds = world.camera_bounds() + works.bounds()
			if b:
				_celebrate(kind, b, tier_before)
		"decor", "decor_moved", "decor_removed":
			decor.sync()
			buildings.mark_paint()
			moments.make_room()
			if city.decor_by_id(d.id).size() > 0:
				_uproot(CityGrid.decor_rect(city.decor_by_id(d.id)))
				var x: Transform3D = decor.items[int(d.id)][1]
				fx.dust(x.origin, 0.35, 7)
		"statue":
			decor.statues.sync()
			var x: Transform3D = decor.items[int(d.id)][1]
			if d.how in ["silver", "gold"]:
				fx.confetti(x.origin + Vector3(0, 2.6, 0), 40)
				fx.sparkle(x.origin + Vector3(0, 1.8, 0), 24)
				crowd.cheer(x.origin, 9.0, Agent.CHEER, 3.0)
			elif d.how == "cast":
				fx.dust(x.origin + Vector3(0, 1.1, 0), 0.4, 8)
		"gate", "gate_grows":
			gates.sync()
			buildings.mark_paint()
			moments.make_room()
			if kind == "gate":
				_uproot(Districts.plot(city.districts.at(d.region)))
				gates.celebrate(d.region, false)
			elif d.up:
				gates.celebrate(d.region, d.stage == 3)
		"plan", "plan_go":
			plans.sync()
			if d.plan.kind == "build" and d.get("on", false):
				fx.dust(Vector3(d.plan.pos.x + 1.0, world.map.height_of(d.plan.pos), d.plan.pos.y + 1.0), 1.0, 9)
		"spec", "painted":
			var b: Building = city.by_id.get(d.id)
			if b:
				buildings.sync()
				buildings.bounce(buildings.views[b.id].root, 0.45)
				fx.confetti(buildings.center_of(b) + Vector3(0, b.size() * 0.6, 0), 22 if kind == "spec" else 12, 0.8)
				if kind == "spec":
					crowd.cheer(buildings.center_of(b), 5.0)
		"paved":
			buildings.mark_paint()
			_uproot(Rect2i(int(d.tile) % world.map.size, int(d.tile) / world.map.size, 1, 1))
		"resident", "jobs", "hero":
			crowd.sync()
		"friends", "best":
			for id: int in [d.a, d.b]:
				var a: Agent = crowd.by_rid.get(id)
				if a and not a.hidden:
					fx.hearts(a.pos + Vector3(0, 1.0, 0), 3 if kind == "friends" else 7)
		"kid":
			crowd.sync()
			for id: int in [d.a, d.b, d.id]:
				var a: Agent = crowd.by_rid.get(id)
				if a and not a.hidden:
					if id != d.id:
						crowd.react(a, Agent.CHEER, 3.0)
					fx.hearts(a.pos + Vector3(0, 1.0, 0), 5)
		"rare":
			crowd.sync()
			var a: Agent = crowd.by_rid.get(d.id)
			if a:
				fx.sparkle(a.pos + Vector3(0, 0.6, 0), 26, 0.9)
		"grown":
			crowd.sync()
			crowd.restyle(d.id)
			var a: Agent = crowd.by_rid.get(d.id)
			if a and not a.hidden:
				crowd.react(a, Agent.CHEER, 3.0)
				fx.confetti(a.pos + Vector3(0, 0.8, 0), 30, 0.9)
		"dressed":
			crowd.restyle(d.id)
			var a: Agent = crowd.by_rid.get(d.id)
			if a and not a.hidden:
				fx.sparkle(a.pos + Vector3(0, 0.7, 0), 6, 0.4)
		"feast_work":
			feasts.mark()
			crowd.sync()
			fx.dust(feasts.center(), 1.6, 14)
		"feast_step":
			feasts.mark()
			crowd.sync()
			if city.feasts.square():
				var c := feasts.center()
				buildings.bounce(buildings.views[city.feasts.square().id].root, 0.8)
				fx.confetti(c + Vector3(0, 2.6, 0), 46)
				fx.dust(c, 1.6, 10)
				crowd.cheer(c, 7.0)
		"feast":
			feasts.dance(d.season, d)
		"festyn":
			feasts.dance(city.season if city.feasts.step() >= 2 else "ball", d.merged({festyn = true}))
		"weather":
			if not (feasts.party and city.season == "winter"):
				sky.show_kind(d.kind)
		"find", "found":
			_sync_finds()
		"level":
			traffic.sync()
			crowd.cheer(buildings.center_of(city.first("town_hall")), 14.0)
		"region":
			world.unlocked[d.id] = true
			world.refresh_regions()
			rig.bounds = world.camera_bounds() + works.bounds()


## Landing, finishing and growing each get their own little show.
func _celebrate(kind: String, b: Building, tier_before: int) -> void:
	var v: BuildingLayer.View = buildings.views[b.id]
	var c := buildings.center_of(b)
	match kind:
		"placed", "moved":
			_uproot(b.rect())
			buildings.bounce(v.root, 0.8, 1.6)
			get_tree().create_timer(0.2).timeout.connect(func() -> void: fx.dust(c, b.size() * 0.5, 14))
		"built", "upgraded":
			buildings.bounce(v.root, 1.0)
			fx.confetti(c + Vector3(0, b.size() * 0.7, 0), 110 if b.def.cat == "work" else (26 if v.tier == tier_before else 60))
			fx.dust(c, b.size() * 0.5, 10)
			crowd.cheer(c, 14.0 if b.def.cat == "work" else 6.5)
		"ribbon":
			buildings.bounce(v.root, 0.5)
			fx.confetti(c + Vector3(0, 1.0, b.size() * 0.5), 18, 0.8)
			fx.seeds(c + Vector3(0, 1.0, 0), 8)


func _uproot(r: Rect2i) -> void:
	for p: Dictionary in clear_plants(r):
		fx.leaves(p.pos, 7)


func clear_plants(r: Rect2i) -> Array:
	var gone := []
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := world.nature.clear_tile(Vector2i(x, z))
			if not p.is_empty():
				gone.append(p)
	return gone
