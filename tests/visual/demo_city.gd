class_name DemoCity
extends RefCounted
## Hand-laid towns for screenshots and performance checks. Not part of the game.

const EARLY := [["market", 51, 61, 0, 2], ["acorn_house", 43, 61, 0, 3], ["acorn_house", 40, 62, 1, 2], ["acorn_house", 41, 65, 0, 1], ["field", 51, 67, 0, 3], ["field", 55, 66, 0, 2], ["twig_hut", 43, 56, 0, 2], ["mill", 47, 68, 0, 2], ["bakery", 43, 68, 1, 1]]
const MID := [["market", 51, 61, 0, 5], ["acorn_house", 43, 61, 0, 6], ["acorn_house", 43, 64, 0, 5], ["acorn_house", 40, 61, 1, 4], ["acorn_house", 40, 64, 1, 8], ["field", 51, 68, 0, 5], ["field", 55, 67, 0, 6], ["field", 55, 71, 0, 4], ["twig_hut", 43, 56, 0, 5], ["mill", 47, 68, 0, 5], ["bakery", 43, 68, 0, 5], ["quarry", 38, 56, 0, 4], ["sawmill", 46, 55, 0, 4], ["tin_store", 55, 63, 0, 4], ["fluff_farm", 51, 72, 0, 4], ["boot_house", 47, 72, 0, 5], ["boot_house", 43, 72, 1, 3], ["post", 55, 60, 0, 3], ["wheel", 36, 63, 1, 2], ["spinnery", 39, 68, 0, 4], ["tailor", 39, 72, 0, 3], ["library", 51, 57, 0, 4], ["playground", 58, 60, 0, 2],
	["berry_patch", 30, 78, 0, 4], ["berry_patch", 34, 78, 0, 3], ["jam_kitchen", 30, 74, 0, 4], ["toy_shop", 34, 74, 1, 4], ["mug_house", 26, 80, 1, 3], ["tea_house", 30, 83, 0, 3], ["clay_pit", 62, 57, 0, 3], ["kiln", 58, 56, 0, 4], ["pottery", 72, 53, 0, 4], ["harbor", 0, 0, 0, 3], ["mug_house", 70, 56, 0, 5], ["square", 47, 76, 0, 1], ["carousel", 52, 72, 0, 2], ["observatory", 58, 48, 0, 1]]
const LATE := [["glass_dig", 46, 38, 0, 5], ["lantern_shop", 42, 38, 0, 5], ["theatre", 46, 33, 0, 4], ["cable_tower", 50, 35, 0, 1], ["cable_tower", 38, 63, 0, 1], ["boot_house", 38, 40, 0, 6], ["mug_house", 50, 39, 0, 8], ["apiary", 24, 62, 0, 5], ["patisserie", 28, 58, 0, 6], ["pumpkin_villa", 28, 52, 0, 5], ["mug_house", 20, 63, 0, 8], ["cocoa_grove", 17, 34, 0, 5], ["praline_shop", 21, 33, 0, 5], ["cable_tower", 20, 29, 0, 1], ["pumpkin_villa", 13, 34, 0, 10], ["tin_store", 24, 57, 0, 8], ["market", 34, 82, 0, 7], ["post", 20, 37, 0, 5], ["railway", 0, 0, 0, 3], ["balloon", 28, 86, 0, 3]]
const DECOR_EARLY := [["flowerbed", 45, 64, 0], ["flowerbed", 50, 64, 0], ["bench", 44, 66, 0], ["lamp", 50, 65, 0], ["lamp", 45, 65, 0]]
const DECOR_MID := [["flowerbed", 45, 64, 0], ["flowerbed", 50, 64, 0], ["fountain", 47, 65, 0], ["lamp", 45, 66, 0], ["lamp", 50, 66, 0], ["bench", 46, 67, 2], ["bench", 49, 67, 2], ["stringlights", 50, 65, 1], ["topiary", 45, 59, 0], ["topiary", 50, 59, 0], ["table", 54, 65, 0], ["tulips", 51, 65, 0], ["tulips", 45, 67, 0], ["signpost", 41, 59, 0], ["pinwheel", 50, 70, 0], ["arch", 47, 71, 0], ["pondlet", 58, 64, 0], ["mailbox", 57, 62, 0], ["knight", 46, 59, 0], ["balloons", 54, 60, 0], ["cactus", 42, 67, 0], ["fence", 58, 67, 1], ["fence", 58, 68, 1], ["fence", 58, 69, 1], ["lamp", 41, 67, 0], ["lamp", 33, 77, 0], ["lamp", 37, 69, 0], ["bench", 62, 55, 0], ["lamp", 66, 55, 0], ["snail", 29, 86, 0]]


const GATES_MID := [["polana", "craft", 45, 69, 0], ["grzadka", "garden", 32, 81, 1]]
const GATES_LATE := [["staw", "trade", 65, 57, 1], ["skalniak", "play", 44, 42, 0], ["sad", "quiet", 25, 59, 1], ["klosz", "quiet", 19, 36, 0]]


static func make(stage: String) -> City:
	var c := City.found("Orzechowo", 1.7664e9)
	c.rng.seed = 11
	var hall := c.first("town_hall")
	var plan := EARLY.duplicate()
	var deco := DECOR_EARLY.duplicate()
	c.s.level = 5
	if stage != "early":
		plan = MID.duplicate()
		deco = DECOR_MID.duplicate()
		c.s.regions.merge({"grzadka": true, "staw": true})
		c.s.level = 15
		hall.level = 3
	if stage == "late":
		plan.append_array(LATE)
		c.s.regions.merge({"skalniak": true, "sad": true, "klosz": true})
		c.s.level = 26
		hall.level = 5
	if stage == "late":
		plan = plan.map(func(e: Array) -> Array: return [e[0], e[1], e[2], e[3], 3] if e[0] in Works.ALL else e)
	for e: Array in plan:
		var d: Dictionary = Defs.building[e[0]]
		var only := Defs.spot(e[0])
		var p := c.grid.find_spot(int(d.size), Vector2i(e[1], e[2]), d.region, 0) if only.is_empty() else Vector2i(int(only[0]), int(only[1]))
		if p.x < 0:
			push_warning("no room for " + e[0])
			continue
		var b := c._add_building(e[0], p, e[3])
		b.level = e[4]
		c.clear_under(b.rect())
	for e: Array in deco:
		var n := int(Defs.decor_of[e[0]].size)
		var p := c.grid.find_spot(n, Vector2i(e[1], e[2]), "", 0)
		c.s.decor.append({id = c.s.next_id, type = e[0], pos = p, rot = e[3]})
		c.grid.mark(Rect2i(p, Vector2i(n, n)), -c.s.next_id)
		c.clear_under(Rect2i(p, Vector2i(n, n)))
		c.s.next_id += 1
	for e: Array in ([] if stage == "early" else (GATES_MID if stage == "mid" else GATES_MID + GATES_LATE)):
		var p := c.grid.find_spot(3, Vector2i(e[2], e[3]), e[0], 0)
		c.s.districts[e[0]] = {theme = e[1], pos = p, rot = e[4], best = 3, stage = 1, day = c.day}
		c.grid.rebuild()
		c.clear_under(Rect2i(p, Vector2i(3, 3)))
	c.touch()
	c.refresh()
	while c.pop.free_beds() > 0:
		c.pop.arrive()
		c.refresh()
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap * 0.5
	if stage != "early":
		c.s.caravan = {left = 900.0, here = true, of = "toys", price = 150.0, room = 40.0}
		c.s.boat = {left = 0.0, crates = [{of = "jam", n = 40.0, done = false, seeds = 900.0}], n = 1}
		for p: Vector2i in [Vector2i(58, 72), Vector2i(59, 65)]:
			c.s.finds.append({id = c.s.next_id, tile = c.grid.map.idx(p)})
			c.s.next_id += 1
		var at := c.grid.find_spot(3, Vector2i(60, 66), "", 0)
		var site := c._add_building("toy_shop", at, 0)
		site.phase = Building.Phase.BUILDING
		site.total = 1000.0
		site.left = 420.0
		c.clear_under(site.rect())
	if stage != "early":
		var i := 0
		for b in c.s.buildings:
			if c.can_spec(b):
				var list := Defs.specs_for(b.type)
				b.spec = list[i % list.size()].id
			if b.def.cat != "raw" and i % 3 == 0:
				b.paint = Defs.paints[1 + (i / 3) % (Defs.paints.size() - 1)].id
			i += 1
	if stage != "early":
		_company(c, stage == "late")
	for id: String in {"early": [], "mid": ["mouse", "frog", "duck"], "late": Defs.toy_of.keys()}[stage]:
		c.s.toys[id] = {level = 1 if stage == "mid" else 2, on = true, turns = 1.0, job = {}, done = 7, day = 3}
	# monuments: one of plain bronze, later one of every metal
	for m: int in {"early": [], "mid": [0], "late": [0, 1, 2]}[stage]:
		c.s.acorns = 500
		var at := c.grid.find_spot(2, Vector2i(50, 68), "", 0)
		var st := c.place_decor("statue", at, 0)
		if not st.is_empty():
			c.statues.pose(st.id, ["music", "wave", "proud"][m])
			c.statues.gild(st.id, m)
	c.s.goal = {"early": 9, "mid": 29, "late": 48}[stage]
	c.s.seeds = {"early": 640.0, "mid": 86000.0, "late": 6.4e6}[stage]
	c.s.acorns = {"early": 1, "mid": 7, "late": 23}[stage]
	c.s.ideas = {"early": 0, "mid": 64, "late": 410}[stage]
	c.touch()
	c.refresh()
	return c


## Friendships, little ones, rare coats and a few favourite clothes.
static func _company(c: City, late: bool) -> void:
	var l := c.s.residents.duplicate()
	for i in l.size():
		var a: Resident = l[i]
		var b: Resident = l[(i * 5 + 3) % l.size()]
		if a.id != b.id and c.bonds.friends(a.id).size() < Bonds.MOST and c.bonds.friends(b.id).size() < Bonds.MOST:
			var k := Bonds.key(a.id, b.id)
			if not c.s.friends.has(k):
				var close := i % 3 == 0 and c.bonds.soulmate(a.id) == 0 and c.bonds.soulmate(b.id) == 0
				c.s.friends[k] = {day = 1 + i % 9, how = ["bakery", "mill", "acorn_house", "play"][i % 4], p = 40.0, best = close}
				c.s.stats["best"] = c.s.stat("best") + (1.0 if close else 0.0)
				c.s.stats["friendships"] = c.s.stat("friendships") + 1.0
	for id: String in (["fog", "berry", "tiger", "bee", "china", "star", "snow", "melon", "rainbow"] if late else ["fog", "berry", "tiger"]):
		c.coats.come(id)
	var pairs := []
	for k: int in c.s.friends:
		if c.s.friends[k].best:
			pairs.append(Bonds.ends(k))
	for p: Array in pairs.slice(0, 3 if late else 1):
		var kid := c.bonds.welcome(c.pop.by_id(p[0]), c.pop.by_id(p[1]))
		kid.kid -= 36000.0
	var n := 0
	for w: Dictionary in Defs.wear:
		if w.has("cost") and int(w.level) <= c.s.level and not (w.id in ["crown", "wings"]):
			c.s.wardrobe[w.id] = true
			var r: Resident = l[(n * 3 + 1) % l.size()]
			c.wardrobe.put_on(r, w.id)
			n += 1
	c.touch()
	c.refresh()
