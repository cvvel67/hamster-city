extends Node
## Plays the game headlessly like a relaxed player: a few five-minute sessions a day, breaks in between.
## args: days=30 seed=1 verbose=0 sessions=8,13,18,22 minutes=5
var opt := {"days": "30", "seed": "1", "verbose": "0", "sessions": "8,13,18,22", "minutes": "5", "first": "25"}
const SHEET := preload("res://src/ui/sheets/district_sheet.gd")

var c: City
var t0 := 1.7664e9 - fmod(1.7664e9, 86400.0) + 17.0 * 3600.0
var t := 0.0
var active := 0.0
var marks := {}
var rows: Array = []
var people: Array = []
var feasts: Array = []
var issues := {}
var goals: Array = []                  # goal, active minutes / day it was met
var waits := 0
var clicks := 0
var last_earned := 0.0
var paid := 0.0                        # seeds spent on feasts
var put_in := 0.0                      # and on the great works

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var wall := Time.get_ticks_msec()
	c = City.found("Botowo", t0)
	c.rng.seed = int(opt.seed)
	t = t0
	c.happened.connect(_on)
	c.wind_clock()
	if opt.has("trace"):
		c.happened.connect(func(k: String, d: Dictionary) -> void:
			if active < 1800.0 and k in ["placed", "built", "upgraded", "level", "goal", "resident", "region"]:
				var what: String = str(d.get("type", d.get("level", d.get("goal", {}).get("id", c.by_id[d.id].type if k == "placed" else ""))))
				print("%5.1f min  %-9s %-14s seeds %6.0f  income %5.0f  res %d lvl %d twigs %d" % [active / 60.0, k, what, c.s.seeds, c.eco.income, c.s.residents.size(), c.s.level, c.s.stock[1]]))
	var first := float(opt.first)
	session(first)
	var days := int(opt.days)
	var day0 := floorf(t0 / 86400.0) * 86400.0
	for d in days:
		for h: String in opt.sessions.split(","):
			var at := day0 + d * 86400.0 + float(h) * 3600.0 + c.rng.randf() * 1800.0
			if at <= t + 600.0:
				continue
			t = at
			c.catch_up(t)
			if opt.has("notes"):
				for p: Dictionary in c.s.plans:
					var k := c.shelf.cost(p)
					print("day %d.%s  %s %s  %s  missing %s  crews %d sites %d" % [d + 1, h, p.kind, c.by_id[p.what].type if p.kind == "up" and c.by_id.has(p.what) else str(p.what), c.shelf.state(p), ", ".join(k.keys().filter(func(g: String) -> bool: return c.amount(g) < float(k[g])).map(func(g: String) -> String: return "%s %s/%s hold %s net %.1f" % [g, Loc.num(c.amount(g)), Loc.num(k[g]), Loc.num(c.eco.hold[Defs.gi(g)]) if Defs.good_index.has(g) else "", c.eco.net(Defs.gi(g)) if Defs.good_index.has(g) else 0.0])), c.crews(), c.sites()])
			session(float(opt.minutes))
		row(d + 1)
		if Time.get_ticks_msec() - wall > 100000:
			print("STOP: time budget reached on day ", d + 1)
			break
	print("day  lvl  hall res  bld  decor  earned/day     seeds   acorn idea  mood goal cap reg orders")
	for r: String in rows:
		print(r)
	print("--- people")
	for r: String in people:
		print(r)
	print("--- feasts")
	for r: String in feasts:
		print(r)
	print("--- milestones (active minutes / day.hour)")
	for k: String in marks:
		print("%-22s %6.0f min   day %.1f" % [k, marks[k][0], marks[k][1]])
	_status()
	print("TOYS ", c.s.toys.keys().map(func(id: String) -> String: return "%s %d: %d chores" % [id, c.toys.level(id), int(c.s.toys[id].done)]), " dreams ", int(c.s.dreams.get("n", 0)))
	print("RESEARCH ", c.s.research, " treasures ", c.s.treasures.size(), " heroes ", c.s.heroes.keys())
	print("wall ms ", Time.get_ticks_msec() - wall, " solves ", c.eco.solves, " clicks/session ", clicks / maxf(rows.size() * 4.0, 1.0))
	print("issues ", issues)
	print("GOALS (active minutes / day) ", ", ".join(goals))
	get_tree().quit()

func mark(k: String) -> void:
	if not marks.has(k):
		marks[k] = [active / 60.0, (t - t0) / 86400.0 + 0.0]

func _on(kind: String, d: Dictionary) -> void:
	match kind:
		"region": mark("region " + d.id)
		"level":
			if int(d.level) in [2, 3, 5, 7, 9, 12, 15, 17, 20, 21, 25, 30]: mark("level %d" % d.level)
		"built": mark("built " + d.type)
		"upgraded":
			if d.type == "town_hall": mark("hall %d" % d.level)
		"festyn": mark("festyn %d" % c.s.festyns)
		"goal": goals.append("%s %.0f/%.1f" % [d.goal.id, active / 60.0, (t - t0) / 86400.0])
		"set": mark("set " + d.id)
		"hero": mark("hero " + d.id)
		"friends":
			if c.s.friends.size() in [1, 2, 5, 10, 25, 50, 100]: mark("friends %d" % c.s.friends.size())
		"best":
			if int(c.s.stat("best")) in [1, 2, 5, 10, 20]: mark("inseparable %d" % int(c.s.stat("best")))
		"kid": mark("kid %d" % int(c.s.stat("kids_met")))
		"rare": mark("coat %s" % d.coat)

func row(day: int) -> void:
	var s := c.s
	rows.append("%3d  %3d  %3d  %3d  %3d  %4d  %11.0f  %11.0f  %4d  %4d  %.2f %3d  %4d  %d  %d" % [day, s.level, c.hall_level(), s.residents.size(), s.buildings.size(), s.decor.size(), s.stat("earned") - last_earned, s.seeds, s.acorns, int(s.ideas), c.mood, s.goal + s.ahead.size() + int(s.dreams.get("n", 0)), int(c.eco.cap), s.regions.size(), int(s.stat("orders"))])
	people.append("%3d  friends %3d  best %2d  close %3d  kids %d  raised %2d  coats %2d  clothes %2d  dressed %2d  hearts %3d  feasts %2d (%s)  parts %s" % [day, s.friends.size(), int(s.stat("best")), s.bonds.size(), c.bonds.kids().size(), int(s.stat("raised")), c.coats.rare(), int(s.stat("clothes")), int(s.stat("dressed")), int(s.stat("wishes")), c.feasts.total(), Loc.num(paid), str(c.mood_parts.values().map(func(v: float) -> int: return roundi(v)))])
	last_earned = s.stat("earned")
	var f := c.feasts
	var miss := []
	var p := f.price() if f.square() else {}
	for g: String in p:
		miss.append("%s %s/%s" % [g, Loc.num(c.amount(g)), Loc.num(p[g])] + ("" if g == "seeds" else " +%.1f -%.1f" % [c.eco.made[Defs.gi(g)], c.eco.used[Defs.gi(g)]]))
	feasts.append("%3d  %s step %d %s  %s   goal %s  notes done %d" % [day, c.season, f.step(), f.why_not(), ", ".join(miss), c.progress.goal().get("id", ""), int(s.stat("plans"))])

func session(minutes: float) -> void:
	var left := minutes * 60.0
	# a street scene or two catches the eye
	for i in 2:
		if c.s.level > 2 and c.rng.randf() < 0.6:
			c.stories.snap(Defs.moments[c.rng.randi() % Defs.moments.size()].id, [])
	while left > 0.0:
		for i in 12:
			if not act():
				break
			clicks += 1
		t += 5.0
		active += 5.0
		if opt.has("pace") and active <= 3000.0 and fmod(active, 60.0) == 0.0:
			var idle := c.s.buildings.filter(func(b: Building) -> bool: return b.active() and b.slots() > 0 and b.workers.is_empty()).size()
			print("PACE %2d min  level %2d  seeds %7.0f  income %6.1f/min  earned %7.0f  residents %2d of %2d beds  buildings %2d, %d without anybody  goal %s" % [int(active / 60.0), c.s.level, c.s.seeds, c.eco.income, c.s.stat("earned"), c.s.residents.size(), c.pop.beds(), c.s.buildings.size(), idle, c.progress.goal().get("id", "")])
			var price := c.progress.goal_plan()
			var cost := c.shelf.cost(price) if price.size() > 0 else {}
			print("     goal costs ", " ".join(cost.keys().map(func(g: String) -> String: return "%s %d/%d" % [g, c.amount(g), cost[g]])), " | asked ", " ".join(c.shelf.asked.keys().map(func(g: int) -> String: return Defs.goods[g].id)), " | ", " ".join(c.s.buildings.filter(func(b: Building) -> bool: return b.phase != Building.Phase.READY).map(func(b: Building) -> String: return "%s %d %ds" % [b.type, b.level, b.left])))
			print("     stock ", " ".join(Defs.goods.filter(func(g: Dictionary) -> bool: return c.amount(g.id) > 0.5).map(func(g: Dictionary) -> String: return "%s %d%+.1f" % [g.id, c.amount(g.id), c.eco.net(Defs.gi(g.id))])), " | at work ", " ".join(c.s.residents.filter(func(r: Resident) -> bool: return r.job > 0).map(func(r: Resident) -> String: return c.by_id[r.job].type)))
		if opt.has("dump") and fmod(active, 60.0) == 0.0 and (String(opt.dump)).split(",").has(str(int(active / 60.0))):
			# the town as it is now, to look at it: tools/g.sh ui stage=file:build/towns/min_12.save
			c.s.last_seen = t
			SaveFile.new(ProjectSettings.globalize_path("res://build/towns/min_%02d.save" % int(active / 60.0))).write(c.s.to_dict())
		left -= 5.0
		c.tick(5.0)
		c.s.last_seen = t
	c.set_now(t)
	if opt.get("plans", "1") == "1":
		_leave_notes()

## Before the player leaves: what the town may buy by itself in the meantime.
func _leave_notes() -> void:
	while c.s.plans.size() > 0:
		c.shelf.take_down(0)
	var list := []
	for b in c.s.buildings:
		if c.shelf.state({kind = "up", what = b.id}) in ["", "cost", "queue"]:
			list.append([value_of(b.def, b.level + 1, b) / maxf(Defs.worth(c.cost_of(b.type, b.level + 1)), 1.0), b.id])
	list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e: Array in list:
		if not c.shelf.pin("up", e[1]):
			break

func act() -> bool:
	var s := c.s
	if c.progress.goal_done():
		c.progress.claim_goal()
		return true
	for b in s.buildings:
		if b.ribbon:
			c.cut_ribbon(b)
			return true
	for i in s.daily.get("tasks", []).size():
		if not c.progress.claim_daily(i).is_empty():
			return true
	for a: Dictionary in Defs.achievements:
		if c.progress.claim_achievement(a) > 0:
			return true
	if s.finds.size() > 0:
		c.stories.pick_find(s.finds[0].id)
		return true
	for r in c.bonds.kids():
		if c.bonds.why_not(r) == "":
			c.bonds.grow_up(r, c.rng.randi() % 3)
			mark("raised %d" % int(s.stat("raised")))
			return true
	for r in c.stories.wishes():
		var w := r.wish
		if not c.stories.wish_ready(r):
			if w.kind == "friend" and not c.bonds.pair_up(r, c.pop.by_id(int(w.of))):
				continue
			if w.kind == "wear" and (c.wardrobe.owned(w.of) or c.wardrobe.buy(w.of)):
				c.wardrobe.put_on(r, w.of)
		if c.stories.wish_ready(r):
			c.stories.grant(r)
			return true
	if c.guests.waiting() and opt.get("guests", "1") == "1":
		# lasting effects first, then whatever can be paid
		for lasting: bool in [true, false]:
			for i in c.guests.options().size():
				if c.guests.options()[i].has("perk") == lasting and c.guests.why_not(i) == "":
					var got := c.guests.choose(i)
					if got.has("piece"):
						mark("postcard %d" % c.guests.pieces().size())
					return true
	for b in s.buildings:
		if b.spec == "" and c.can_spec(b) and c.choose_spec(b, c.spec_hint(b)):
			return true
	for i in s.orders.size():
		if c.trade.order_ready(i):
			c.trade.fill_order(i)
			return true
	for i in s.boat.get("crates", []).size():
		if c.trade.load_crate(i) > 0.0:
			return true
	if c.trade.boat_full():
		c.trade.sail()
		return true
	if c.trade.sell_to_caravan() > 0.0:
		return true
	if c.start_boost():
		return true
	for h: Dictionary in Defs.heroes:
		if c.invite_hero(h.id):
			return true
	if opt.get("statues", "1") == "1" and s.level >= int(Defs.decor_of.statue.level):
		if s.acorns >= int(c.decor_cost("statue").acorns) + 12 and c.statues.all().size() < 4:
			var at := c.grid.find_spot(2, Vector2i(48, 66), "", 0)
			if at.x >= 0 and not c.place_decor("statue", at, 0).is_empty():
				mark("statue %d" % c.statues.all().size())
				return true
		for d in c.statues.all():
			var m := int(d.metal) + 1
			if m < 3 and s.acorns >= c.statues.price(d, m) + 12 and c.statues.gild(int(d.id), m):
				mark("statue in " + Statues.METALS[m])
				return true
	if s.treasures.size() < Defs.treasure_ids.size() and c.progress.swap_spares() != "":
		return true
	for r: Dictionary in Defs.research:
		if c.progress.goal().get("kind", "") == "toys" and c.toys.owned() == 0:
			break                          # ideas are being saved for the first toy
		if c.progress.research_open(r) and c.progress.research_cost(r).seeds < s.seeds * 0.5 and c.progress.do_research(r.id):
			return true
	if c.progress.festyn_open() and s.regions.size() == 6 and c.has(c.progress.festyn_cost()) and s.seeds > c.progress.festyn_cost().seeds * 3.0:
		return c.progress.hold_festyn(Progress.RIBBONS[s.festyns % 4])
	if opt.get("feasts", "1") == "1":
		match c.feasts.why_not():
			"":
				if c.feasts.price().seeds < s.seeds * 0.6 and c.feasts.prepare(c.rng.randi() % Feasts.LOOKS):
					paid += c.feasts.at().prices[c.feasts.step()].seeds
					return true
			"ready":
				c.feasts.party()
				mark("feast %d" % c.feasts.total())
				return true
	for id: String in s.guests.free:
		if int(s.guests.free[id]) > 0:
			var p := c.grid.find_spot(int(Defs.decor_of[id].size), Vector2i(48, 66), "", 0)
			if p.x >= 0 and not c.place_decor(id, p, 0).is_empty():
				return true
	if s.balloon.get("back", false):
		c.stories.unload_balloon()
		return true
	if c.stories.balloon_stage() > 0 and s.balloon.get("left", 0.0) <= 0.0 and c.stories.launch(c.stories.balloon_stage() - 1):
		return true
	if opt.get("toys", "1") == "1":
		for d: Dictionary in Defs.toys:
			if c.toys.why_not(d.id) == "" and float(c.toys.price(d.id).seeds) < s.seeds * 0.4 and spare(c.toys.price(d.id), reserve()) and c.toys.wind_up(d.id):
				mark("toy %s %d" % [d.id, c.toys.level(d.id)])
				return true
	if opt.get("works", "1") == "1" and great():
		return true
	if opt.get("gates", "1") == "1" and gates():
		return true
	return grow()

## Everything the great works offer, and their next stages once they are affordable without starving the town.
func great() -> bool:
	var w: Works = c.works
	if w.can_ride() and not w.ride().is_empty():
		return true
	if w.tonight() != "" and not w.draw(w.tonight()).is_empty():
		mark("star %d" % w.found().size())
		return true
	if w.stage("railway") > 0 and w.cargo() == "goods" and w.rail_value("people") > 0.0 and c.eco.income > 0.0 and c.rng.randf() < 0.02:
		w.set_cargo("people")
	for t: String in Works.ALL:
		var b: Building = null
		for x in c.s.buildings:
			if x.type == t:
				b = x
		if b == null and c.can_build(t) == "" and float(c.cost_of(t, 1).seeds) < c.s.seeds * 0.8:
			var n := int(Defs.building[t].size)
			var only := Defs.spot(t)
			var p := c.grid.find_spot(n, Vector2i(50, 68), "", 1, 60) if only.is_empty() else Vector2i(int(only[0]), int(only[1]))
			if p.x >= 0 and c.build(t, p, 0):
				put_in += float(Defs.cost(t, 1).seeds)
				mark("%s 1" % t)
				return true
		elif b and b.level < 3 and c.can_upgrade(b) == "" and float(c.cost_of(t, b.level + 1).seeds) < c.s.seeds * 0.8:
			var price := float(c.cost_of(t, b.level + 1).seeds)
			if c.upgrade(b):
				put_in += price
				mark("%s %d" % [t, b.level + 1])
				return true
	return false


## A character for every region, then whatever is missing to finish it: things that are cheap, copies that can move.
func gates() -> bool:
	var d := c.districts
	if not d.open():
		return false
	for r: String in c.s.regions:
		var id := d.theme(r)
		if id == "":
			id = _promise(r)
			if id != "" and d.why_not(r, id) == "" and float(d.price().seeds) < c.s.seeds * 0.6 and spare(d.price(), reserve()):
				var at := c.grid.find_spot(3, region_center(r), r, 0)
				if at.x >= 0 and d.put(r, id, at, 0):
					mark("gate %d" % c.s.districts.size())
					return true
			continue
		if d.score(r) >= Districts.MOST:
			mark("district %d" % d.complete())
			continue
		var t: Dictionary = Defs.district_of[id]
		for k: String in t.decor:
			if not d.have[r].has(k) and c.decor_open(Defs.decor_of[k]) and Defs.decor_of[k].cost.has("seeds") and float(c.decor_cost(k).seeds) < c.s.seeds * 0.1:
				var at := c.grid.find_spot(int(Defs.decor_of[k].size), region_center(r), r, 0)
				if at.x >= 0 and not c.place_decor(k, at, 0).is_empty():
					c.refresh()
					return true
		for k: String in t.fits:
			if d.have[r].has(k):
				continue
			var b: Building = SHEET.spare(c, k, r)
			if b == null or (d.theme(d.region_of(b)) != "" and k in Defs.district_of[d.theme(d.region_of(b))].fits):
				continue
			var at := c.grid.find_spot(b.size(), region_center(r), r, 0)
			if at.x >= 0 and c.move(b, at, 0):
				c.refresh()
				return true
	return false


## Character with the best prospects: what stands there, what is for sale, what could move in.
func _promise(r: String) -> String:
	var top := 7.0
	var id := ""
	for t: Dictionary in Defs.districts:
		var n := float(c.districts.points(r, t.id))
		var here: Dictionary = c.districts.have[r]
		for k: String in t.decor:
			n += 1.0 if not here.has(k) and c.decor_open(Defs.decor_of[k]) else 0.0
		for k: String in t.fits:
			n += 1.0 if not here.has(k) and SHEET.spare(c, k, r) != null else (0.5 if here.get(k, 0) == 1 else 0.0)
		if c.s.districts.values().any(func(x: Dictionary) -> bool: return x.theme == t.id):
			n -= 3.0
		if n > top:
			top = n
			id = t.id
	return id


func region_center(id: String) -> Vector2i:
	for r in c.grid.map.regions:
		if r.id == id:
			return Vector2i(int(r.cx), int(r.cz) + (4 if id == "polana" else 0))
	return Vector2i(48, 64)

## Goods set aside for the next big thing, the way a player saves up.
func reserve() -> Dictionary:
	for r: Dictionary in Defs.regions:
		if not c.s.regions.has(r.id) and c.s.level >= int(r.level):
			return r.cost
	return {}

func spare(cost: Dictionary, keep: Dictionary) -> bool:
	for k: String in cost:
		if keep.has(k) and c.amount(k) - float(cost[k]) < float(keep[k]) * (0.5 if k == "seeds" else 1.0):
			return false
	return true

func grow() -> bool:
	var s := c.s
	var keep := reserve()
	var best := {}
	var top := 0.0
	var g := c.progress.goal()
	var need := c.progress.goal_building()
	for id: String in Defs.region_of:
		if c.can_unlock(id) == "":
			return c.unlock_region(id)
		elif c.can_unlock(id) == "cost" and s.seeds > float(Defs.region_of[id].cost.seeds) * 0.35 and s.regions.size() > 0:
			waits += 1
			_note_missing(Defs.region_of[id].cost)
	for d: Dictionary in Defs.buildings:
		var why := c.can_build(d.id)
		if why == "" and not spare(c.cost_of(d.id, 1), keep) and need != d.id and s.goal > 14:
			continue
		if why != "":
			if why == "cost":
				_note_missing(c.cost_of(d.id, 1))
			continue
		var v := value_of(d, 1) / maxf(maxf(Defs.worth(c.cost_of(d.id, 1)), 1.0), s.seeds * 0.06)
		if need == d.id:
			v *= 10.0
		elif c.count(d.id) == 0 and s.level > 3:
			v *= 12.0
		if v > top:
			top = v
			best = {build = d.id}
	for b in s.buildings:
		if c.can_upgrade(b) != "" or (not spare(c.cost_of(b.type, b.level + 1), keep) and s.goal > 14 and need != b.type):
			continue
		var v := value_of(b.def, b.level + 1, b) / maxf(maxf(Defs.worth(c.cost_of(b.type, b.level + 1)), 1.0), s.seeds * 0.06)
		if need == b.type:
			v *= 6.0
		if v > top:
			top = v
			best = {up = b}
	if g.get("kind", "") == "decor" or (s.decor.size() < s.level * 2 and s.level > 3):
		for d: Dictionary in Defs.decor:
			if c.decor_open(d) and d.cost.has("seeds") and c.decor_cost(d.id).seeds < s.seeds * 0.05 + 20.0 and s.decor.filter(func(x: Dictionary) -> bool: return x.type == d.id).size() < 3:
				var p := c.grid.find_spot(int(d.size), Vector2i(48, 66), "", 0)
				if p.x >= 0 and not c.place_decor(d.id, p, 0).is_empty():
					return true
	if best.has("build"):
		var d: Dictionary = Defs.building[best.build]
		var reg: String = d.region if d.region != "" else ["polana", "polana", "grzadka", "staw", "skalniak", "sad"][c.rng.randi() % mini(s.regions.size() + 1, 6)]
		if not s.regions.has(reg):
			reg = "polana"
		var p := c.grid.find_spot(int(d.size), region_center(reg), d.region)
		if p.x < 0:
			issues["no spot " + best.build] = issues.get("no spot " + best.build, 0) + 1
			return false
		return c.build(best.build, p, 0) != null
	if best.has("up"):
		return c.upgrade(best.up)
	return false

func _status() -> void:
	var by := {}
	for b in c.s.buildings:
		by[b.type] = by.get(b.type, "") + "%d%s%d " % [b.level, {"": "", "workers": "w", "input": "i", "full": "f", "paused": "p"}[b.block], b.workers.size()]
	print("BUILDINGS ", by)
	var st := {}
	for g in c.eco.n:
		st[Defs.goods[g].id] = "%d (+%.0f -%.0f s%.0f)" % [c.s.stock[g], c.eco.made[g], c.eco.used[g], c.eco.sold[g]]
	print("STOCK cap ", c.eco.cap, " ", st)
	print("MOOD ", c.mood_parts, " market ", c.eco.market_rate, " use ", c.eco.market_use, " rent ", c.eco.rent, " ideas/min ", c.eco.idea_rate)

func _note_missing(cost: Dictionary) -> void:
	for k: String in cost:
		if c.amount(k) < float(cost[k]):
			issues["lack " + k] = issues.get("lack " + k, 0) + 1
			if float(cost[k]) > c.eco.cap and k != "seeds":
				issues["over cap " + k] = issues.get("over cap " + k, 0) + 1

## Rough worth of an action in seeds per minute.
func value_of(d: Dictionary, level: int, b: Building = null) -> float:
	var per_head := maxf(c.eco.income / maxf(c.s.residents.size(), 1.0), 4.0)
	var jobs := 0
	for o in c.s.buildings:
		jobs += o.slots() + (1 if o.phase == Building.Phase.BUILDING and o.type not in ["acorn_house", "boot_house", "mug_house", "pumpkin_villa"] else 0)
	var idle := c.s.residents.size() - jobs
	if d.has("homes"):
		var add := Defs.beds(d.id, level) - (Defs.beds(d.id, level - 1) if level > 1 else 0)
		return add * per_head * (1.6 if idle < 2 else 0.5) + per_head * 0.1
	if d.id == "town_hall":
		return c.eco.income * 0.8 + 20.0
	if d.has("store"):
		return c.eco.income * 0.10 + 6.0
	if d.has("out"):
		var o := Defs.gi(d.out.keys()[0])
		var va := c.eco.price[o]
		for k: String in d.get("in", {}):
			va -= c.eco.price[Defs.gi(k)] * float(d["in"][k])
		va = maxf(va, 0.4) * float(d.rate)
		var gain := va * (Defs.level_mult(level) * Defs.slots(d.id, level) - (Defs.level_mult(level - 1) * Defs.slots(d.id, level - 1) if level > 1 else 0.0))
		var k := 1.0
		if b:
			k = 1.5 if b.use > 0.9 and c.eco.used[o] + c.eco.sold[o] > 0.0 else 0.4
			if b.workers.is_empty():
				k = 0.15
		elif idle <= 0:
			k = 0.6
		if c.s.stock[o] < c.eco.cap * 0.05 and c.eco.used[o] > 0.0:
			k *= 2.0
		return gain * k * (1.0 + 0.5 * c.mood)
	if d.has("sell"):
		return c.eco.income * (0.35 if c.eco.market_use > 0.9 else 0.05) + 5.0
	if d.has("idea"):
		return c.eco.income * 0.12 + 8.0
	if d.has("fun"):
		return c.eco.income * 0.05 + 4.0
	return c.eco.income * 0.10 + 6.0
