class_name Soundscape
extends Node
## What the town sounds like from where the camera is: beds of birds, crickets, water and murmur far
## out, hammers, machines and squeaks close up. Everything follows what is really on screen.

var view: CityView
var _wait := 0.0
var _bits := 1.0
var _music := ""


func setup(v: CityView) -> void:
	view = v


func _process(dt: float) -> void:
	if view == null or view.city == null:
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.5
		_beds()
		_mood()
	_bits -= dt
	if _bits <= 0.0:
		_bits = randf_range(0.35, 0.9)
		_detail()


## 1 close to the ground, 0 high above.
func closeness() -> float:
	return clampf(inverse_lerp(58.0, 14.0, view.rig.dist), 0.0, 1.0)


func _beds() -> void:
	var a := view.world.atmosphere
	var night := a.night_amount
	var near := closeness()
	var cold := view.city.season == "winter"
	Audio.bed("birds", (1.0 - night) * (0.10 if cold else 0.42) * (0.55 + 0.45 * near) * (1.0 - 0.8 * view.sky.rain))
	# grasshoppers sing in the heat as well
	Audio.bed("night", maxf(night * (0.08 if cold else 0.40), a.heat * 0.22) * (0.5 + 0.5 * near))
	Audio.bed("wind", 0.12 + (0.30 if cold else 0.05) + 0.18 * (1.0 - near) + clampf(a.wind - 1.0, 0.0, 1.0) * 0.30)
	Audio.bed("rain", view.sky.rain * (0.34 + 0.22 * near))
	Audio.bed("water", _water() * (0.15 + 0.6 * near))
	var folk := 0
	for g in view.crowd.agents:
		if not g.hidden and g.pos.distance_squared_to(view.rig.focus) < 90.0:
			folk += 1
	Audio.bed("murmur", clampf(folk / 26.0, 0.0, 1.0) * near * 0.42)


## Loudness of the brook, hose and pond around the camera focus.
func _water() -> float:
	var m := view.world.map
	var f := view.rig.focus
	var hit := 0
	for i in 12:
		var a := i * TAU / 12.0
		for r: float in [2.5, 5.5]:
			var t := Vector2i(int(f.x + cos(a) * r), int(f.z + sin(a) * r))
			if m.has_flag(t, WorldMap.WATER):
				hit += 1
	return clampf(hit / 9.0, 0.0, 1.0)


func _mood() -> void:
	var a := view.world.atmosphere
	var near := view.rig.dist < 34.0 and view.rig.focus.distance_to(view.works.ride.center()) < 9.0
	var want := "feast" if view.feasts and view.feasts.party else "ride" if view.works.ride.special() and near else "night" if a.night_amount > 0.6 else ("winter" if view.city.season == "winter" else "day")
	if want != _music:
		_music = want
		Audio.mood({"day": ["morning", "market"], "night": ["night"], "winter": ["winter", "market"], "feast": ["festyn"], "ride": ["carousel"]}[want])


## One small sound that belongs to something visible: a hammer on a site, a toaster, a squeak.
func _detail() -> void:
	var near := closeness()
	if near < 0.12 or get_tree().paused:
		return
	var f := view.rig.focus
	var reach := lerpf(16.0, 8.0, near)
	var pool := []
	for b in view.city.s.buildings:
		var d := view.buildings.center_of(b).distance_to(f)
		if d > reach:
			continue
		if b.phase != Building.Phase.READY and not b.queued:
			pool.append(["hammer", d, 2.0])
		elif b.use > 0.1 and WORKS.has(b.type) and b.phase == Building.Phase.READY and view.world.atmosphere.night_amount < 0.7:
			pool.append([WORKS[b.type], d, 1.0])
	for g in view.crowd.agents:
		if not g.hidden and g.rid > 0:
			var d := g.pos.distance_to(f)
			if d < reach * 0.8 and randf() < 0.12:
				pool.append(["squeak", d, 0.5])
	if pool.is_empty():
		return
	var e: Array = pool[randi() % pool.size()]
	if randf() > 0.75:
		return
	Audio.play(e[0], lerpf(-24.0, -13.0, near) - e[1] * 0.7, 1.0, 0.09)


const WORKS := {"mill": "grind", "sawmill": "saw", "bakery": "pop", "tailor": "stitch", "spinnery": "stitch", "quarry": "pick", "glass_dig": "pick", "twig_hut": "chop", "kiln": "crackle", "toy_shop": "hammer", "lantern_shop": "clink", "pottery": "grind", "jam_kitchen": "bubble", "praline_shop": "musicbox", "theatre": "musicbox", "patisserie": "bubble", "tea_house": "clink", "market": "coinlet", "field": "rustle", "berry_patch": "rustle", "fluff_farm": "rustle", "cocoa_grove": "rustle", "apiary": "buzzing", "clay_pit": "squish", "town_hall": "tick"}
