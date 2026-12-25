extends Node
## Rules, saves, absence and texts, checked without any picture.
## tools/g.sh suite save|afk|rules|gone|ways|guests|people|feasts|shelf|works|rides|districts|toys|statues|goals|party|visitors|family|monkey|texts|scenes1|scenes2|scenes3      prints FAIL lines and one summary per suite
var ok := 0
var bad := 0


func _ready() -> void:
	Game.autosave = false
	Moments.folder = "user://album_test"
	var trap := ErrorTrap.set_up()
	for a in OS.get_cmdline_user_args():
		if has_method("_suite_" + a):
			var t := Time.get_ticks_msec()
			var before := bad
			trap.take()
			call("_suite_" + a)
			var said := trap.take()
			check(said.is_empty(), "the engine complained %d times: %s" % [said.size(), said.slice(0, 4)])
			print("SUITE %s: %d checks, %d failed, %d ms" % [a, ok, bad - before, Time.get_ticks_msec() - t])
	get_tree().quit(1 if bad else 0)


func check(v: bool, what: String) -> bool:
	ok += 1
	if not v:
		bad += 1
		print("FAIL ", what)
	return v


func near(a: float, b: float, part: float) -> bool:
	return absf(a - b) <= maxf(absf(a), absf(b)) * part + 0.001


const T0 := 1.8e9


func town(stage := "mid") -> City:
	var c := DemoCity.make(stage)
	c.s.last_seen = T0
	c.set_now(T0)
	return c


func copy(c: City) -> City:
	var st := CityState.from_dict(bytes_to_var(var_to_bytes(c.s.to_dict())))
	st.rng_state = c.rng.state
	return City.new(st)


# --- saves -------------------------------------------------------------------------------------------

func _wipe(p: String) -> void:
	for e: String in ["", ".tmp", ".bak", ".broken", ".old", ".bak.old", ".tmp.old"]:
		if FileAccess.file_exists(p + e):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p + e))


func _spoil(p: String, cut: bool) -> void:
	var b := FileAccess.get_file_as_bytes(p)
	if cut:
		b.resize(b.size() / 2)
	else:
		b[b.size() - 20] = b[b.size() - 20] ^ 0x5A
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func _suite_save() -> void:
	var p := "user://test_save.save"
	_wipe(p)
	var c := town("late")
	for i in 400:
		c.tick(0.5)
	c.set_mode(3, 2)
	c.s.wear_map.resize(96 * 96)
	c.s.wear_map[77] = 9
	var d := c.s.to_dict()
	var f := SaveFile.new(p)
	check(f.write(d), "a town can be written")
	var size := FileAccess.get_file_as_bytes(p).size()
	check(size < 120000, "a large town stays small on disk (%d bytes)" % size)
	var back := SaveFile.new(p).read()
	check(var_to_bytes(back) == var_to_bytes(d), "what is read equals what was written")
	var again := CityState.from_dict(back).to_dict()
	for k: String in d:
		check(var_to_bytes(again[k]) == var_to_bytes(d[k]), "field %s survives a round trip" % k)
	var c2 := City.new(CityState.from_dict(back))
	c.update_rates()                    # a letter may have been sent a moment ago
	check(near(c2.eco.income, c.eco.income, 0.02), "the loaded town earns the same (%.0f / %.0f)" % [c.eco.income, c2.eco.income])
	check(c2.s.residents.size() == c.s.residents.size() and c2.s.buildings.size() == c.s.buildings.size(), "nobody and nothing got lost")
	# damaged files
	d.name = "Drugie"
	f.write(d)
	check(SaveFile.new(p).read().name == "Drugie", "the newest copy wins")
	_spoil(p, false)
	check(SaveFile.new(p).read().get("name") == "Orzechowo", "a damaged file falls back to the previous one")
	check(FileAccess.file_exists(p + ".broken"), "the damaged file is kept for diagnosis")
	_wipe(p)
	f = SaveFile.new(p)
	d.name = "A"
	f.write(d)
	d.name = "B"
	f.write(d)
	_spoil(p, true)
	check(SaveFile.new(p).read().get("name") == "A", "a file cut in half falls back as well")
	# power cut in the middle of writing: old file and half a new one
	_wipe(p)
	f = SaveFile.new(p)
	d.name = "A"
	f.write(d)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p + ".tmp"))
	_spoil(p + ".tmp", true)
	check(SaveFile.new(p).read().get("name") == "A", "half a new file does not hurt the old one")
	check(SaveFile.new(p).write(d), "writing works after an interrupted write")
	# power cut between the two renames
	_wipe(p)
	f = SaveFile.new(p)
	d.name = "A"
	f.write(d)
	d.name = "B"
	f.write(d)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p + ".tmp"))
	check(SaveFile.new(p).read().get("name") == "B", "a cut between renames loses nothing")
	_spoil(p + ".tmp", false)
	_spoil(p + ".bak", false)
	check(SaveFile.new(p).read().is_empty(), "two damaged copies are reported as no save")
	_wipe(p)
	# the real session object: found, play, close, open
	Game.file = SaveFile.new(p)
	Game.autosave = true
	Game.start("Testowo")
	Game.running = false
	var g := Game.city
	g.wind_clock()
	g.s.seeds = 5000
	check(g.build("acorn_house", g.grid.find_spot(2, Vector2i(48, 67)), 1) != null, "a house can be built")
	for i in 60:
		g.tick(0.5)
	check(Game.save(), "the session saves")
	var seeds := g.s.seeds
	var people := g.s.residents.size()
	Game.city = null
	var rep := Game.start()
	Game.running = false
	check(Game.city != g and Game.city.s.name == "Testowo", "the session loads the same town")
	check(near(Game.city.s.seeds, seeds, 0.01) and Game.city.s.residents.size() == people, "money and hamsters are back")
	check(rep.is_empty(), "a short break shows no report")
	Game.city.s.last_seen -= 3 * 3600.0
	Game.file.write(Game.city.s.to_dict())
	Game.city = null
	rep = Game.start()
	Game.running = false
	check(rep.get("gap", 0.0) >= 3 * 3600.0, "a long break brings a report")
	# starting over keeps the old town aside
	Game.new_town("Nowe")
	Game.running = false
	check(Game.city.s.name == "Nowe" and FileAccess.file_exists(p + ".old"), "a new town keeps the old file")
	Game.autosave = false
	_wipe(p)
	var ms := INF                          # the best of five: other programs may be busy meanwhile
	for i in 5:
		var t := Time.get_ticks_usec()
		SaveFile.new(p).write(c.s.to_dict())
		ms = minf(ms, (Time.get_ticks_usec() - t) / 1000.0)
	check(ms < 60.0, "saving is quick (%.1f ms)" % ms)
	print("INFO save %d bytes, %.1f ms" % [size, ms])
	_wipe(p)


# --- absence -----------------------------------------------------------------------------------------

## Taking a store away never throws goods out: what no longer fits stays until it is used up.
## Everybody can get from the clock to every front door, and no larger piece of open ground is cut off.
func _ways(c: City, tag: String) -> void:
	c.refresh()
	var hall := c.first("town_hall")
	var from := c.net.door_of(hall.rect(), hall.rot)
	var shut := []
	for b in c.s.buildings:
		if c.net.cost(c.net.door_of(b.rect(), b.rot), from) == INF:
			shut.append("%s@%s" % [b.type, b.pos])
	check(shut.is_empty(), "%s: a way to every door %s" % [tag, shut.slice(0, 5)])
	var seen := {from: true}
	var list := [from]
	for i: int in list:
		for j in c.net.star.get_point_connections(i):
			if not seen.has(j) and not c.net.star.is_point_disabled(j):
				seen[j] = true
				list.append(j)
	var left := 0
	for i in c.net.star.get_point_ids():
		if not c.net.star.is_point_disabled(i) and not seen.has(i):
			left += 1
	check(left == 0, "%s: all open ground hangs together (%d tiles do not)" % [tag, left])


## Houses may stand wall to wall, but never across the only way.
func _passages(plants: Dictionary) -> void:
	for stage: String in ["early", "mid", "late"]:
		_ways(town(stage), stage + " town")
	# packed as tightly as the rules allow
	var rng := RandomNumberGenerator.new()
	for round_ in 3:
		rng.seed = 40 + round_
		var c := town("early")
		c.s.level = 30
		c.net.solid = plants
		if round_ == 0:
			_open_all(c)
		elif round_ == 1:
			c.s.regions.merge({"grzadka": true, "skalniak": true})
			c.touch()
			c.refresh()
		var no := 0
		var count := 0
		var t0 := Time.get_ticks_usec()
		for i in 5000:
			var n := 2 + rng.randi() % 3
			var r := Rect2i(rng.randi_range(8, 86), rng.randi_range(8, 90), n, n)
			if c.grid.check(r) != "":
				continue
			if c.grid.check_house(r) != "":
				no += 1
				continue
			var b := c._add_building(["acorn_house", "mill", "pumpkin_villa"][n - 2], r.position, rng.randi() % 4)
			b.phase = Building.Phase.READY
			count += 1
		var took := (Time.get_ticks_usec() - t0) / 1000.0
		check(count > 20 and no > 2, "a dense town: %d houses stand, %d would have been in the way" % [count, no])
		var tries := 0
		t0 = Time.get_ticks_usec()
		for i in 4000:
			var r := Rect2i(rng.randi_range(8, 86), rng.randi_range(8, 90), 2, 2)
			if c.grid.check(r) == "":
				c.grid.check_house(r)
				tries += 1
		if tries > 0:
			print("INFO dragging a ghost through it: %.2f ms per tile (%d)" % [(Time.get_ticks_usec() - t0) / 1000.0 / tries, tries])
		_ways(c, "a dense town of %d" % c.s.buildings.size())
		print("INFO %d houses, %d refused, %.2f ms each" % [count, no, took / (count + no)])
		# the ones that stand may be lifted and put back, or moved wherever the rules allow
		var moved := 0
		for i in 60:
			var b: Building = c.s.buildings[1 + rng.randi() % (c.s.buildings.size() - 1)]
			if i % 3 == 0:
				check(c.grid.check_house(b.rect(), "", b.id) == "", "%s may go back to where it was" % b.type)
			elif c.move(b, b.pos + Vector2i(rng.randi_range(-6, 6), rng.randi_range(-6, 6)), rng.randi() % 4):
				moved += 1
		_ways(c, "after %d moves" % moved)
		# whatever was built before the clouds left, the new lands can be reached
		_open_all(c)
		_ways(c, "every land open around %d houses" % c.s.buildings.size())
		# and the harbour and the station, which have but one place, find a way to theirs
		for t: String in ["harbor", "railway"]:
			var spot := Defs.spot(t)
			if c.first(t) == null:
				c._add_building(t, Vector2i(int(spot[0]), int(spot[1])), int(spot[2])).phase = Building.Phase.READY
		_ways(c, "with the harbour and the station")


func _open_all(c: City) -> void:
	for r: Dictionary in Defs.regions:
		c.s.regions[r.id] = true
	c.touch()
	c.refresh()


func _sane(c: City, tag: String) -> void:
	var room := c.eco.cap
	if c.has_meta("room"):
		room = maxf(room, c.get_meta("room"))
	c.set_meta("room", room)
	var fine := is_finite(c.s.seeds) and c.s.seeds >= -0.01 and c.s.ideas >= -0.01 and c.s.acorns >= 0
	for g in c.eco.n:
		var v := c.s.stock[g]
		if not is_finite(v) or v < -0.001 or v > room * 1.0001 + 0.01:
			fine = false
			print("  stock of %s is %f of %f" % [Defs.goods[g].id, v, c.eco.cap])
	check(fine, tag + ": stores and purse stay within limits")


## The welcome card has room for a few lines; the player's own plans must not drown in gifts.
func _report_order() -> void:
	Ui.setup()
	var was := Game.city
	var c := town("mid")
	Game.adopt(c)
	var mill := c.first("mill")
	var oven := c.first("bakery")
	var j := []
	for t: String in Defs.treasure_ids.slice(0, 4):
		j.append(["treasure", {id = t, fresh = true}])
	j.append(["treasure", {id = Defs.treasure_ids[5], fresh = false}])
	j.append(["boat", {}])
	j.append(["upgraded", {id = mill.id, type = "mill", level = 6}])
	j.append(["built", {id = 1, type = "toy_shop", level = 1}])
	var r := {journal = j, arrived = 2}
	var told := func() -> Array: return Cards._news(r).filter(func(e: Array) -> bool: return e[0] != "sprout")
	var rows: Array = told.call()
	check(rows.size() == 5 and rows[0][1] == Loc.t("back.built", [Loc.t("b.toy_shop")]) and rows[1][1] == Loc.t("back.upgraded", [Loc.t("b.mill"), 6]), "work comes first: %s" % [rows])
	check(rows[4][1].contains(Loc.t("t." + Defs.treasure_ids[0])) and rows[4][1].contains(Loc.t("t." + Defs.treasure_ids[3])) and not rows[4][1].contains(Loc.t("t." + Defs.treasure_ids[5])), "new treasures share a line")
	j.append(["upgraded", {id = oven.id, type = "bakery", level = 5}])
	j.append(["upgraded", {id = oven.id, type = "bakery", level = 6}])
	rows = told.call()
	check(rows.size() == 5 and rows[1][1].contains("%s (6)" % Loc.t("b.bakery")) and rows[1][1].contains("%s (6)" % Loc.t("b.mill")) and not rows[1][1].contains("(5)"), "so do upgrades, each with its last level: %s" % [rows[1]])
	for e: Array in rows:
		check(Ui.has_icon(e[0]) or String(e[0]).length() == 1, "a picture for %s" % e[1])
	check(Cards._news({journal = [], arrived = 0}).is_empty() or c.bonds.kids().any(func(x: Resident) -> bool: return c.bonds.due(x)), "a quiet night has nothing to tell")
	if was:
		Game.adopt(was)



func _suite_afk() -> void:
	_report_order()
	for stage: String in ["early", "mid", "late"]:
		var base := town(stage)
		var a := copy(base)
		var b := copy(base)
		var ra := a.catch_up(T0 + 8 * 3600.0)
		var rb := b.catch_up(T0 + 30 * 3600.0)
		check(near(ra.seeds, rb.seeds, 0.06), "%s: 30 h away pay like 8 h (%.0f / %.0f)" % [stage, ra.seeds, rb.seeds])
		check(rb.capped and not ra.capped, stage + ": only the longer absence is marked as capped")
		check(ra.seeds > 0.0 and near(a.s.seeds - base.s.seeds, ra.seeds, 0.02), "%s: the report matches the purse (%.0f / %.0f)" % [stage, a.s.seeds - base.s.seeds, ra.seeds])
		_sane(a, stage)
		_sane(b, stage)
		# the same moment twice pays once
		var before := a.s.seeds
		a.catch_up(T0 + 8 * 3600.0)
		check(a.s.seeds == before, stage + ": opening twice pays once")
		# many short breaks against a single long one
		var m := copy(base)
		for i in 32:
			m.catch_up(T0 + (i + 1) * 900.0)
		check(m.s.seeds <= a.s.seeds * 1.12 + 50.0, "%s: opening every 15 min is no trick (%.0f / %.0f)" % [stage, m.s.seeds, a.s.seeds])
		check(m.s.seeds >= a.s.seeds * 0.80, "%s: and no loss either" % stage)
		# offline runs on the same engine as live play
		var live := copy(base)
		var off := copy(base)
		for c2: City in [live, off]:
			c2.s.boost_left = 0.0
			c2.s.weather.left = 1e9          # live play meets weather, an absence does not
		for i in 1200:
			live.tick(1.5)
		off.away = false
		off.advance(1800.0, 1.0, Economy.new_sink())
		check(near(live.s.seeds, off.s.seeds, 0.05), "%s: half an hour live equals half an hour computed (%.0f / %.0f)" % [stage, live.s.seeds, off.s.seeds])
	# clock games
	var c := town("mid")
	c.catch_up(T0 + 3 * 3600.0)
	var had := c.s.seeds
	c.catch_up(T0 - 2 * 3600.0)
	check(c.s.seeds == had, "turning the clock back takes nothing away")
	c.catch_up(T0 + 3 * 3600.0)
	check(near(c.s.seeds, had, 0.0005), "hours already paid are not paid again (%.0f / %.0f)" % [had, c.s.seeds])
	c.catch_up(T0 + 4 * 3600.0)
	check(c.s.seeds > had, "new hours count again")
	c = town("mid")
	c.catch_up(T0 + 80 * 365 * 86400.0)
	_sane(c, "year 2107")
	check(c.s.debt == 0.0, "no debt from the future yet")
	c.catch_up(T0 + 3600.0)
	check(c.s.debt <= Defs.MAX_AWAY + 1.0, "coming back from the future costs one spring at most")
	had = c.s.seeds
	c.catch_up(T0 + 10 * 3600.0)
	c.catch_up(T0 + 11 * 3600.0)
	check(c.s.seeds > had, "after that the town earns as usual")
	c = town("early")
	c.catch_up(NAN)
	_sane(c, "broken clock")
	# work and arrivals go on while away
	c = town("mid")
	c.s.seeds = 1e6
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	var mill := c.first("mill")
	check(c.upgrade(mill), "an upgrade starts before leaving")
	var lv := mill.level
	var r := c.catch_up(T0 + 6 * 3600.0)
	check(mill.level == lv + 1 and mill.phase == Building.Phase.READY, "the upgrade is ready after coming back")
	check(r.journal.size() > 0, "the journal tells about it")
	var big := town("late")
	var t := Time.get_ticks_usec()
	big.catch_up(T0 + 8 * 3600.0)
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	check(ms < 700.0, "8 h of a large town are computed quickly (%.0f ms)" % ms)


# --- rules --------------------------------------------------------------------------------------------

func _grid_ok(c: City) -> bool:
	var now := c.grid.used.duplicate()
	var fresh := CityGrid.new(c.s).used
	if now.size() != fresh.size():
		return false
	for k: int in fresh:
		if now.get(k, 0) != fresh[k]:
			return false
	return true


func _suite_ways() -> void:
	_passages(_lands())


## In whatever order the lands are discovered, each of them can be walked to all by itself. Returns the wild plants.
func _lands() -> Dictionary:
	var m := WorldMap.get_map()
	var c := City.found("Chomikowo", T0)
	var orders := 0
	for bits in 32:
		var open := {"polana": true}
		for k in 5:
			if bits & (1 << k):
				open[m.regions[k + 1].id] = true
		var near := {"polana": true}
		for step in 6:
			for r in m.regions:
				if open.has(r.id) and r.neighbours.any(func(o: String) -> bool: return near.has(o)):
					near[r.id] = true
		if near.size() < open.size():
			continue                      # nobody can get to know a land without its neighbour
		orders += 1
		c.s.regions = open
		c.touch()
		_ways(c, "lands %s" % [open.keys()])
	check(orders >= 10, "%d ways to discover the garden" % orders)
	# the same with every bush and boulder in its place
	var plants := {}
	for stage: String in ["late", "empty"]:
		var t := City.found("Chomikowo", T0) if stage == "empty" else town(stage)
		var view := CityView.new()
		add_child(view)
		view.setup(t, 1.0)
		_open_all(t)
		_ways(t, "%s garden with its plants" % stage)
		plants = t.net.solid.duplicate()
		view.queue_free()
	check(plants.size() > 300, "%d bushes and boulders" % plants.size())
	return plants


## Every kind of building can be taken down, also the last of its kind, and the town goes on without it.
func _suite_gone() -> void:
	var trap := ErrorTrap.set_up()
	var kinds := {}
	var whole := town("late")
	for b in whole.s.buildings:
		kinds[b.type] = true
	for one: String in kinds.keys() + ["all"]:
		var c := copy(whole)
		var n := c.s.buildings.size()
		for b in c.s.buildings.duplicate():
			if (b.type == one or one == "all") and not b.def.get("fixed", false):
				c.remove(b)
		if c.s.buildings.size() == n:
			continue
		c.s.orders.assign([{wait = 2.0}, {wait = 400.0}])      # the next letter is due at once
		for i in 60:
			c.tick(5.0)
		c.catch_up(c.now + 8.0 * 3600.0)
		var twin := copy(c)
		twin.tick(1.0)
		var said := trap.take()
		check(said.is_empty(), "the town goes on without %s: %s" % [one, said.slice(0, 3)])
	OS.remove_logger(trap)


func _suite_rules() -> void:
	var c := town("mid")
	c.s.seeds = 1e9
	c.s.level = 30
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	var hall := c.first("town_hall")
	check(c.build("acorn_house", hall.pos, 0) == null, "nothing can be built on another building")
	check(c.build("acorn_house", Vector2i(-3, 5), 0) == null, "nothing can be built outside the map")
	var locked := Vector2i(int(c.grid.map.regions[3].cx), int(c.grid.map.regions[3].cz))
	check(c.build("acorn_house", locked, 0) == null, "nothing can be built under the clouds")
	var wet := Vector2i(-1, -1)
	for i in 96 * 96:
		if c.grid.map.has_flag(Vector2i(i % 96, i / 96), WorldMap.WATER) and c.s.regions.has(c.grid.region_id(Vector2i(i % 96, i / 96))):
			wet = Vector2i(i % 96, i / 96)
			break
	check(c.build("acorn_house", wet, 0) == null, "nothing can be built on water")
	var home := town("early")
	home.s.seeds = 1e9
	home.s.level = 30
	home.s.regions.grzadka = true
	for g in home.eco.n:
		home.s.stock[g] = 1e6
	check(home.build("berry_patch", home.grid.find_spot(3, Vector2i(48, 70)), 0) == null, "strawberries need their garden")
	check(home.build("berry_patch", home.grid.find_spot(3, Vector2i(30, 80), "grzadka"), 0) != null, "strawberries grow in their garden")
	# exact prices, refunds without profit
	for type: String in ["acorn_house", "field", "mill", "tailor", "market", "tea_house"]:
		var seeds := c.s.seeds
		var price := c.cost_of(type, 1)
		var spot := c.grid.find_spot(int(Defs.building[type].size), Vector2i(48, 70), Defs.building[type].region)
		if c.can_build(type) != "":
			continue
		var b := c.build(type, spot, 0)
		if not check(b != null, type + " can be built"):
			continue
		check(near(seeds - c.s.seeds, price.get("seeds", 0.0), 0.0001), type + " costs what the label says")
		check(c.remove(b), type + " can be called off")
		check(near(c.s.seeds, seeds, 0.0001), "calling off %s returns the whole price" % type)
		b = c.build(type, spot, 0)
		c.rush_free(b) if c.has_method("rush_free") else _finish(c, b)
		seeds = c.s.seeds
		var back := c.refund_of(b)
		c.remove(b)
		check(float(back.get("seeds", 0.0)) <= float(price.get("seeds", 0.0)) * 0.51, type + " returns half at most when finished")
		check(near(c.s.seeds - seeds, back.get("seeds", 0.0), 0.001), type + " returns what was promised")
	# building and tearing down in circles earns no bloom
	var spot2 := c.grid.find_spot(2, Vector2i(48, 70))
	var b2 := c.build("acorn_house", spot2, 0)
	if b2:
		_finish(c, b2)
		var xp := _total_xp(c)
		for i in 5:
			c.remove(b2)
			b2 = c.build("acorn_house", spot2, 0)
			_finish(c, b2)
		check(near(_total_xp(c), xp, 0.0001), "rebuilding the same house gives no bloom")
	var xp2 := _total_xp(c)
	for i in 12:
		var d := c.place_decor("fence", c.grid.find_spot(1, Vector2i(48, 72)), 0)
		if not d.is_empty():
			c.remove_decor(int(d.id))
	check(_total_xp(c) - xp2 < 12.0, "placing and removing one fence gives no bloom")
	# upgrades stop at the hall
	var mill := c.first("mill")
	mill.level = Defs.level_cap("mill", c.hall_level())
	check(c.can_upgrade(mill) == ("hall" if mill.level < Defs.max_level("mill") else "max"), "the town hall limits levels")
	# moving frees the old place
	var old := mill.pos
	var to := c.grid.find_spot(mill.size(), Vector2i(48, 70))
	check(c.move(mill, to, 2) and c.grid.at(old) == 0 and c.grid.at(to) == mill.id, "moving frees the old place")
	check(_grid_ok(c), "the map of occupied tiles is right")
	check(not c.remove(c.first("harbor")), "the harbour cannot be torn down")
	# paying needs money
	c.s.seeds = 0.0
	check(c.build("acorn_house", c.grid.find_spot(2, Vector2i(48, 70)), 0) == null, "no money, no house")
	check(not c.pave(c.grid.map.idx(c.grid.find_spot(1, Vector2i(48, 70))), 1), "no money, no paving")
	# every building can be reached: costs only use goods that can be made by then
	var made_at := {}
	for d: Dictionary in Defs.buildings:
		if d.has("out"):
			var g: String = d.out.keys()[0]
			made_at[g] = mini(made_at.get(g, 99), Defs.unlock_level(d.id))
	for d: Dictionary in Defs.buildings:
		for k: String in Defs.cost(d.id, 1):
			if k != "seeds" and k != "acorns" and k != "ideas":
				check(made_at.get(k, 99) <= Defs.unlock_level(d.id), "%s (level %d) needs %s made from level %d" % [d.id, Defs.unlock_level(d.id), k, made_at.get(k, 99)])
	for r: Dictionary in Defs.regions:
		for k: String in r.cost:
			if k != "seeds" and k != "acorns" and k != "ideas":
				check(made_at.get(k, 99) <= int(r.level), "region %s needs %s" % [r.id, k])


	_specs()
	_weather()
	_album()


## Every speciality does what its sign promises, the first choice is free, a change is not.
func _specs() -> void:
	var c := town("late")
	for b in c.s.buildings:
		b.spec = ""
	c.refresh()
	c.s.seeds = 1e9
	var bake := c.first("bakery")
	bake.level = 5
	c.refresh()
	var rate := c.full_rate(bake)
	var price := c.eco.price[Defs.gi("buns")]
	var young := c.first("mill")
	young.level = 4
	check(not c.can_spec(young) and not c.choose_spec(young, "volume"), "no speciality before level 5")
	var had := c.s.seeds
	check(c.choose_spec(bake, "volume") and c.s.seeds == had, "the first speciality is free")
	check(near(c.full_rate(bake), rate * 1.3, 0.001), "full steam works 30%% faster (%.2f / %.2f)" % [rate, c.full_rate(bake)])
	check(not c.choose_spec(bake, "near") and not c.choose_spec(bake, "volume"), "foreign and repeated choices are refused")
	had = c.s.seeds
	check(c.choose_spec(bake, "thrift") and c.s.seeds < had, "a change of mind costs seeds")
	check(near(bake.needs("flour"), 1.4, 0.001), "thrifty paws use 30% less flour")
	c.choose_spec(bake, "quality")
	c.refresh()
	check(c.eco.price[Defs.gi("buns")] > price * 1.02, "the seal of quality raises the price of buns")
	bake.level = 9
	check(near(bake.spec_value("quality"), 0.36, 0.001), "a master gets the stronger effect")
	var far: Building = null
	for b in c.s.buildings:
		if b.def.cat == "raw" and b.level >= 5 and (far == null or b.logistics < far.logistics):
			far = b
	c.choose_spec(far, "near")
	c.refresh()
	check(far.logistics == 1.0, "a gap in the fence makes distance harmless")
	var home := c.first("acorn_house")
	home.level = 5
	var beds := c.pop.beds()
	c.choose_spec(home, "crowd")
	check(c.pop.beds() == beds + 1, "snug together adds one bed")
	c.choose_spec(home, "attic")
	c.refresh()
	check(c.pop.beds() == beds, "and changing it takes the bed away again")
	var tin := c.first("tin_store")
	tin.level = 5
	c.refresh()
	var cap := c.eco.cap
	c.choose_spec(tin, "shelves")
	c.refresh()
	check(c.eco.cap > cap, "shelves to the ceiling hold more")
	var again := CityState.from_dict(c.s.to_dict())
	check(again.buildings[c.s.buildings.find(bake)].spec == "quality", "the speciality is saved")
	c.s.level = 1
	check(not c.paint(bake, "night"), "locked paint cannot be used")
	had = c.s.seeds
	check(c.paint(bake, "sea") and c.s.seeds < had and not c.paint(bake, "sea"), "paint costs seeds once")
	for d: Dictionary in Defs.buildings:
		for sp: Dictionary in Defs.specs_for(d.id):
			check(Loc.has("spec." + sp.id) and Loc.has("spec.%s.d" % sp.id), "speciality %s has its texts" % sp.id)


## Weather: helps somebody, harms nobody, and never counts while the player is away.
func _weather() -> void:
	var c := town("late")
	var w := c.weather
	w.begin("")
	c.s.weather.left = 1e9
	c.tick(0.1)
	var mood := c.mood
	for kind: String in Weather.SPELLS:
		w.begin(kind)
		check(c.s.weather.kind == kind and c.s.stat("w_" + kind) >= 1.0, "spell %s begins and is counted" % kind)
		var spell: Dictionary = Weather.SPELLS[kind]
		for k: String in ["rate", "price"]:
			for g: String in spell.get(k, {}):
				check(Defs.gi(g) >= 0, "%s of %s names a real good (%s)" % [k, kind, g])
				check((w.rate(g) if k == "rate" else w.price(g)) > 0.0, "%s lifts %s of %s" % [kind, k, g])
		c.away = true
		check(w.kind() == "" and w.value("mood") == 0.0 and w.rate("grain") == 0.0, "%s does nothing while away" % kind)
		c.away = false
	var grain := c.s.buildings.filter(func(b: Building) -> bool: return b.type == "field")
	if check(grain.size() > 0, "there is a field to rain on"):
		w.begin("")
		var dry := c.full_rate(grain[0])
		w.begin("rain")
		check(near(c.full_rate(grain[0]) / dry, 1.25, 0.05), "rain helps the grain (%.3f)" % (c.full_rate(grain[0]) / dry))
	var had := c.s.finds.size()
	c.s.weather.left = 0.05
	c.tick(0.2)
	check(c.s.weather.kind == "rainbow", "a rainbow follows the rain")
	var shrooms := c.s.finds.filter(func(f: Dictionary) -> bool: return f.get("kind", "gift") == "mushroom")
	check(c.s.finds.size() > had and shrooms.size() > 0, "mushrooms come up after the rain (%d)" % shrooms.size())
	if shrooms.size() > 0:
		var seeds := c.s.seeds
		c.stories.pick_find(shrooms[0].id)
		check(c.s.seeds > seeds, "a mushroom is worth something")
	c.tick(0.1)
	check(c.mood >= mood - 0.02, "a rainbow never spoils the mood")
	var again := copy(c)
	check(again.s.weather.kind == "rainbow" and again.weather.kind() == "rainbow", "weather survives saving")
	again.catch_up(again.s.last_seen + 3 * 3600.0)
	check(again.s.weather.kind == "" and again.s.weather.left > 0.0, "a clear sky welcomes the player back")
	# a whole day of watching: every season keeps changing its weather and never gets stuck
	var many := town("mid")
	var kinds := {}
	for i in 14400:
		many.weather.tick(1.0)
		kinds[many.s.weather.kind] = kinds.get(many.s.weather.kind, 0) + 1
	check(kinds.get("", 0) > 14400 * 0.35 and kinds.get("", 0) < 14400 * 0.75, "the sky is clear about half of the time (%.2f)" % (kinds.get("", 0) / 14400.0))
	check(kinds.size() >= 4, "weather changes (%s)" % str(kinds.keys()))
	var fresh := City.found("Nowe", T0)
	for i in 400:
		fresh.weather.tick(1.0)
	check(fresh.s.weather.kind == "", "the first minutes stay sunny")


## Photographs: the first one is a discovery, later ones bring pocket money a few times a day.
func _album() -> void:
	var c := town("mid")
	var acorns := c.s.acorns
	var ideas := c.s.ideas
	var got := c.stories.snap("band", ["Kluska", "Precel"])
	check(got.first and c.s.acorns == acorns + 1 and c.s.ideas > ideas, "a new moment brings an acorn and ideas")
	check(c.s.album.has("band") and c.s.album.band.who == ["Kluska", "Precel"] and c.s.album.band.season == c.season, "the page knows who and when")
	check(c.s.stat("album") == 1.0 and c.s.stat("snaps") == 1.0, "the album counts pages and pictures")
	var paid := 0
	for i in 40:
		var seeds := c.s.seeds
		got = c.stories.snap("band", ["Kluska"])
		if c.s.seeds > seeds:
			paid += 1
	check(not got.first and paid == Stories.SNAPS_A_DAY, "repeated pictures pay %d times a day (%d)" % [Stories.SNAPS_A_DAY, paid])
	check(c.s.acorns == acorns + 1 and c.s.stat("album") == 1.0, "repeating a moment is not a new discovery")
	c.set_now(c.now + 86400.0)
	var seeds2 := c.s.seeds
	c.stories.snap("band", [])
	check(c.s.seeds > seeds2, "tomorrow the pictures pay again")
	var again := copy(c)
	check(again.s.album.band.n == c.s.album.band.n and again.s.album.band.who == [], "the album survives saving")
	for d: Dictionary in Defs.moments:
		c.stories.snap(d.id, [])
	check(int(c.s.stat("album")) == Defs.moments.size(), "the album can be filled (%d)" % int(c.s.stat("album")))
	# the cat's ball of yarn
	var g := Defs.gi("thread")
	c.s.finds.clear()
	c.s.stock[g] = 0.0
	c.stories.scatter("yarn", 1)
	if check(c.s.finds.size() == 1 and c.s.finds[0].kind == "yarn", "a ball of yarn lies in the grass"):
		var r := c.stories.pick_find(c.s.finds[0].id)
		check(r.thread > 0.0 and near(c.s.stock[g], r.thread, 0.001), "it unwinds into thread (%s)" % r.thread)
	c.s.stock[g] = c.eco.cap
	c.stories.scatter("yarn", 1)
	c.stories.pick_find(c.s.finds[0].id)
	check(c.s.stock[g] <= c.eco.cap + 0.001, "a full store does not overflow")


## Travellers: every answer of every talk works, costs what it says and changes what it promises.
func _suite_guests() -> void:
	var c := town("late")
	c.s.level = 30
	c.s.seeds = 1e12
	c.s.guests.now = {}
	var pieces := {}
	var perks := 0
	for g: Dictionary in Defs.guests:
		pieces[int(g.piece)] = true
		check(Defs.decor_of.has(g.decor) and Defs.decor_of[g.decor].guest == g.id, "%s leaves a keepsake" % g.id)
		check(Defs.guest_look.has(g.id) and g.chapters.size() == 3 and g.favours.size() == 2, "%s has a look, three talks and two favours" % g.id)
		for ch in 3:
			for i in g.chapters[ch].size():
				var tag := "%s, talk %d, answer %d" % [g.id, ch + 1, i + 1]
				var o: Dictionary = g.chapters[ch][i]
				var v := copy(c)
				v.s.guests.met = {g.id: {picks = range(ch).map(func(_x: int) -> int: return 0), visits = ch}}
				v._collect_bonus()
				v.guests.come(g.id)
				check(v.guests.waiting() and v.guests.chapter() == ch and v.guests.options().size() == g.chapters[ch].size(), tag + ": the guest waits")
				for k in v.eco.n:
					v.s.stock[k] = v.eco.cap * 0.95
				while v.pop.free_beds() <= 0:
					v.s.residents.pop_back()
				v.s.finds.clear()
				var price := v.guests.price(i)
				check(price.is_empty() != o.has("cost"), tag + ": a price is shown only where there is one")
				var before := v.s.stock.duplicate()
				var old := {seeds = v.s.seeds, acorns = v.s.acorns, ideas = v.s.ideas, people = v.s.residents.size(), finds = v.s.finds.size(), treasures = _sum(v.s.treasures), perk = v.bon(o.get("perk", "-"))}
				check(v.guests.why_not(i) == "", tag + ": is possible (%s)" % v.guests.why_not(i))
				var got := v.guests.choose(i)
				v.refresh()
				check(not got.is_empty(), tag + ": is taken")
				for k: String in price:
					if k == "seeds":
						check(near(old.seeds - v.s.seeds, price.seeds, 0.02), tag + ": seeds are paid")
					else:
						check(near(before[Defs.gi(k)] - v.s.stock[Defs.gi(k)], price[k], 0.001), tag + ": goods are paid")
				if o.has("perk"):
					perks += 1
					check(near(v.bon(o.perk) - old.perk, o.v, 0.001), "%s: %s grows by %s (%s)" % [tag, o.perk, o.v, v.bon(o.perk) - old.perk])
				check(v.s.acorns - old.acorns == int(o.get("acorns", 0)) + (2 if ch == 2 else 0), tag + ": acorns")
				if o.has("ideas"):
					check(v.s.ideas > old.ideas, tag + ": ideas")
				if o.has("kin"):
					check(v.s.residents.size() == old.people + 1, tag + ": somebody moves in")
				if o.has("treasures"):
					check(_sum(v.s.treasures) == old.treasures + int(o.treasures), tag + ": treasures")
				if o.has("hearts"):
					check(got.who.size() == int(o.hearts), tag + ": hearts")
				var paid := [v.s.seeds, v.s.acorns, v.s.ideas, v.bonus.duplicate()]
				check(v.guests.choose(i).is_empty() and v.guests.choose(0).is_empty() and paid == [v.s.seeds, v.s.acorns, v.s.ideas, v.bonus], tag + ": nothing is given twice")
				check(v.guests.finished(g.id) == (ch == 2), tag + ": the story ends after the third talk")
				for l: String in ["", ".t", "." + "abc"[i], ".r" + "abc"[i]]:
					check(Loc.has("guest.%s.c%d%s" % [g.id, ch + 1, l]), "%s: text %s" % [tag, l])
				if ch < 2:
					check(Loc.has("guest.%s.c%d.m%s" % [g.id, ch + 2, "abc"[i]]), tag + ": is remembered next time")
				if o.has("perk"):
					check(Loc.has("eff." + o.perk), "words for " + o.perk)
				var again := copy(v)
				check(again.guests.picks(g.id) == v.guests.picks(g.id) and near(again.bon(o.get("perk", "-")), v.bon(o.get("perk", "-")), 0.001), tag + ": survives saving")
	check(pieces.size() == 8, "eight pieces of one postcard")
	print("INFO %d lasting answers" % perks)
	# too poor, no bed
	var p := copy(c)
	p.guests.come("wrobel")
	p.guests.choose(0)
	p.guests._leave()
	p.guests.come("wrobel")
	for k in p.eco.n:
		p.s.stock[k] = 0.0
	check(p.guests.chapter() == 1 and p.guests.why_not(0) == "cost" and p.guests.choose(0).is_empty() and p.guests.waiting(), "without the goods the guest simply waits")
	while p.pop.free_beds() > 0:
		p.pop.arrive()
	check(p.guests.why_not(1) == "bed" and p.guests.why_not(2) == "", "a sleeper needs a bed, a rest needs nothing")
	check(not p.guests.wanted().is_empty(), "goods for the guest are kept back from the market")
	# the whole story, one visit after another
	c.s.guests = {now = {}, left = 0.0, met = {}, free = {}}
	var order := []
	var ends := []
	var chapters := 0
	var acorns := c.s.acorns
	# not more than two new chapters on one day
	var e2 := copy(c)
	e2.s.level = 9
	e2.now = floorf(e2.now / 86400.0) * 86400.0 + 100.0
	var told := 0
	for i in 60:
		if e2.guests.waiting():
			for k in e2.eco.n:
				e2.s.stock[k] = e2.eco.cap
			e2.guests.choose(e2.guests.options().size() - 1)
			told += 1
		e2.guests.tick(1500.0)
	check(told == Guests.A_DAY, "two new chapters a day are enough (%d)" % told)
	e2.now += 86400.0
	e2.guests.tick(5000.0)
	check(e2.guests.waiting(), "the next day the story goes on")
	for i in 400:
		if c.guests.waiting():
			for k in c.eco.n:
				c.s.stock[k] = c.eco.cap
			while c.pop.free_beds() <= 0:
				c.s.residents.pop_back()
			order.append(c.guests.who())
			chapters += 1 if c.guests.chapter() >= 0 else 0
			var size := c.guests.options().size()
			for k in size:
				if c.guests.why_not((i + k) % size) == "":
					c.guests.choose((i + k) % size)
					break
			check(not c.guests.waiting(), "visit %d gets an answer" % order.size())
			if c.guests.pieces().size() > ends.size():
				ends.append(chapters)
		c.guests.tick(400.0)
		c.now += 2500.0
		if order.size() >= 44:
			break
	print("INFO new talks until each piece %s, %d visits in all" % [ends, order.size()])
	check(ends.size() == 8 and int(ends[0]) <= 7, "the first piece comes early (%s)" % str(ends))
	for i in range(1, ends.size()):
		check(int(ends[i]) - int(ends[i - 1]) <= 3, "pieces keep coming (%s)" % str(ends))
	check(c.guests.pieces().size() == 8 and c.s.flags.get("postcard", false), "in the end the postcard is whole")
	check(chapters == 24 and order.size() > 30 and c.s.chronicle.any(func(e: Dictionary) -> bool: return e.k == "postcard"), "old friends keep visiting")
	for i in range(1, order.size()):
		check(order[i] != order[i - 1], "never the same guest twice in a row")
	c.refresh()
	for k: String in ["price", "offline", "logistics", "orders"]:
		check(c.bon(k) < 0.75, "%s stays within reason (%.2f)" % [k, c.bon(k)])
	# keepsakes: one for free, never for profit
	var seeds := c.s.seeds
	var spot := c.grid.find_spot(1, Vector2i(48, 70))
	check(c.decor_cost("birdpost").seeds == 0.0, "the first keepsake is a present")
	var e := c.place_decor("birdpost", spot, 0)
	check(not e.is_empty() and c.s.seeds == seeds and c.decor_cost("birdpost").seeds > 0.0, "the second one has a price")
	c.remove_decor(e.id)
	check(c.s.seeds == seeds and c.decor_cost("birdpost").seeds == 0.0, "putting the present away gives it back, not seeds")
	check(town("mid").place_decor("goldnut", town("mid").grid.find_spot(1, Vector2i(48, 70)), 0).is_empty(), "no keepsake without its story")
	# timing
	var f := City.found("Nowe", T0)
	f.guests.tick(5000.0)
	check(not f.guests.here(), "nobody comes before the third bloom")
	f.s.level = 3
	f.guests.tick(Guests.FIRST + 1.0)
	check(f.guests.who() == "wrobel" and f.guests.waiting(), "the postman comes first")
	f.guests.tick(1e6)
	check(f.guests.waiting(), "and waits as long as it takes")
	var away := copy(f)
	check(away.catch_up(away.s.last_seen + 9 * 3600.0).guest == "wrobel", "also through a night")
	f.guests.choose(0)
	f.guests.tick(Guests.STAY + 1.0)
	check(not f.guests.here(), "after the talk the guest leaves")
	check(f.catch_up(f.s.last_seen + 1800.0).guest == "" and f.catch_up(f.s.last_seen + 4 * 3600.0).guest == "wrobel" and f.guests.chapter() == 1, "a longer absence brings the next visit")


# --- friends, little ones, rare coats, clothes ------------------------------------------------------------

## A town of eight in which two bakers share an oven.
func _pals() -> City:
	var c := town("early")
	c.s.level = 12
	c.s.friends.clear()
	c.s.bonds.clear()
	return c


func _suite_people() -> void:
	_friends()
	_little_ones()
	_coats()
	_clothes()
	# towns founded before all this
	var old := town("mid").s.to_dict()
	for k: String in ["bonds", "friends", "coats", "wardrobe"]:
		old.erase(k)
	for r: Dictionary in old.residents:
		for k: String in ["mix", "kid", "carers", "raised", "nest", "hat", "styled"]:
			r.erase(k)
	var c := City.new(CityState.from_dict(old))
	c.set_now(T0)
	for i in 200:
		c.tick(5.0)
	check(_healthy(c, "old save") and c.s.coats.has("seen") and c.coats.common() > 0, "a town from before the friendships opens and goes on")


func _friends() -> void:
	var c := _pals()
	var l := c.s.residents
	for i in l.size():
		for j in l.size():
			if i != j:
				check(near(c.bonds.fit(l[i], l[j]), c.bonds.fit(l[j], l[i]), 0.0001) and c.bonds.fit(l[i], l[j]) >= 0.5 and c.bonds.fit(l[i], l[j]) < 2.1, "liking goes both ways")
	check(Bonds.ends(Bonds.key(7, 3)) == [3, 7] and Bonds.key(3, 7) == Bonds.key(7, 3), "a pair has one key")
	var first := -1
	for i in 240:
		c.tick(15.0)
		if first < 0 and c.s.friends.size() > 0:
			first = i / 4
	check(first >= 4 and first <= 60, "the first friendship takes minutes, not days (%d min)" % first)
	print("INFO first friendship after %d min, %d after an hour" % [first, c.s.friends.size()])
	var a := l[0]
	var b := l[1]
	c.s.friends.clear()
	c.s.bonds.clear()
	c.bonds.meet(a.id, b.id, 500.0, "bakery")
	check(c.bonds.are(a.id, b.id) and c.bonds.are(b.id, a.id) and c.bonds.friends(a.id) == [b.id] and c.bonds.friends(b.id) == [a.id], "both know about it")
	check(c.s.bonds.is_empty() and c.bonds.soulmate(a.id) == 0, "friends are no longer strangers, and not yet inseparable")
	for i in range(2, 6):
		c.bonds.meet(a.id, l[i].id, 5000.0, "play")
	check(c.bonds.friends(a.id).size() == Bonds.MOST, "one hamster keeps up with three friends")
	c.s.stats["best"] = 0.0
	c.bonds.meet(a.id, b.id, 400.0, "")
	check(c.bonds.best(a.id, b.id) and c.bonds.soulmate(a.id) == b.id and c.bonds.soulmate(b.id) == a.id, "after more time together they are inseparable")
	c.bonds.meet(a.id, l[2].id, 1e6, "")
	check(not c.bonds.best(a.id, l[2].id), "there is only one inseparable friend")
	# work together
	var m := town("mid")
	var spot: Building = null
	for x in m.s.buildings:
		if x.slots() >= 2 and x.def.has("out") and x.workers.size() >= 2:
			spot = x
			break
	var r1 := m.pop.by_id(spot.workers[0])
	var r2 := m.pop.by_id(spot.workers[1])
	m.s.friends.clear()
	m.bonds._known = -1
	var plain := m.full_rate(spot)
	m.s.friends[Bonds.key(r1.id, r2.id)] = {day = 1, how = "", p = 0.0, best = false}
	m.bonds._known = -1
	var warm := m.full_rate(spot)
	m.s.friends[Bonds.key(r1.id, r2.id)].best = true
	var close := m.full_rate(spot)
	check(warm > plain * 1.02 and close > warm * 1.01 and close < plain * 1.25, "friends side by side work faster (%.3f %.3f %.3f)" % [plain, warm, close])
	m.pop.assign(r2, null)
	r2.pinned = false
	check(m.bonds.pair_up(r1, r2) and r1.job == r2.job and r1.job != 0, "two friends can be put to work together")
	_sane(m, "after pairing up")
	var again := copy(m)
	check(again.bonds.best(r1.id, r2.id) and again.bonds.friends(r1.id) == [r2.id], "friendships are saved")
	# a night
	var n := _pals()
	var rep := n.catch_up(n.s.last_seen + 8 * 3600.0)
	check(n.s.friends.size() >= 2 and n.s.friends.size() <= n.s.residents.size() * Bonds.MOST / 2, "friendships also grow overnight (%d)" % n.s.friends.size())
	check(rep.journal.any(func(e: Array) -> bool: return e[0] == "friends"), "and are told in the morning")
	for id in n.s.residents.map(func(r: Resident) -> int: return r.id):
		check(n.bonds.friends(id).size() <= Bonds.MOST, "never more than three")
	var late := town("late")
	for i in 900:
		late.s.bonds[Bonds.key(100000 + i, 200000)] = float(i % 50)
	late.bonds.tick(2.0)
	check(late.s.bonds.size() <= Bonds.KEEP + 100, "old acquaintances fade (%d)" % late.s.bonds.size())
	# mood
	var g := _pals()
	g.update_mood()
	var cold := g.mood
	for i in range(0, g.s.residents.size() - 1, 2):
		g.bonds.meet(g.s.residents[i].id, g.s.residents[i + 1].id, 2000.0, "")
	g.update_mood()
	check(g.mood > cold + 0.02 and g.mood_parts.friends > 6.0, "a town of friends is a happier town (%.2f, %.2f)" % [cold, g.mood])


func _little_ones() -> void:
	var c := _pals()
	c.s.seeds = 1e9
	while c.pop.free_beds() < 3:
		c.s.residents.pop_back()
	var a := c.s.residents[0]
	var b := c.s.residents[1]
	check(c.bonds.longing().is_empty(), "nobody asks for a little one before there are inseparable friends")
	c.s.friends[Bonds.key(a.id, b.id)] = {day = 1, how = "", p = 0.0, best = true}
	c.bonds._known = -1
	for r in c.s.residents:
		r.wish = {}
	c.stories._new_wish()
	check(a.wish.get("kind", "") == "kid" or b.wish.get("kind", "") == "kid", "the first inseparable pair soon asks for one")
	var who := a if not a.wish.is_empty() else b
	var beds := c.pop.free_beds()
	var got := c.stories.grant(who)
	check(got.has("kid"), "the wish brings a little one")
	var k := c.pop.by_id(got.kid)
	check(k.kid == c.now and k.carers.has(a.id) and k.carers.has(b.id) and c.pop.free_beds() == beds, "it needs no bed and has two carers")
	check([a.fur, b.fur].has(k.fur) and (k.mix == 0 or [a.fur + 1, b.fur + 1].has(k.mix)), "its coat comes from both")
	check(k.name != "" and c.s.residents.filter(func(r: Resident) -> bool: return r.name == k.name).size() == 1, "with a name of its own (%s)" % k.name)
	c.tick(1.0)
	check(k.home == a.home or k.home == b.home, "it lives with a carer")
	c.pop.assign(k, c.first("bakery"))
	check(k.job == 0 and not c.first("bakery").workers.has(k.id), "little ones do not work")
	check(c.bonds.longing().is_empty() and c.bonds.why_not(k) == "young" and not c.bonds.grow_up(k, 0), "one at a time in a small town, and growing takes time")
	var w := copy(c)
	check(w.pop.by_id(k.id).kid == k.kid and w.pop.by_id(k.id).carers == k.carers and w.pop.by_id(k.id).mix == k.mix, "little ones are saved")
	c.set_now(c.now + Bonds.GROW + 1.0)
	c.s.last_seen = c.now
	check(c.bonds.due(k) and c.bonds.waiting() == 1 and c.pop.vacant() == c.pop.free_beds() - 1, "grown enough after a day, a bed is kept free")
	var ways := c.bonds.ways(k)
	check(ways.size() == 3 and str(ways) == str(c.bonds.ways(k)), "three ways, always the same ones")
	check(int(ways[2].like) == 0 and Defs.trait_of[ways[2].trait_id].has("raised"), "the own way brings a rarer character")
	for i in 3:
		var v := copy(c)
		var x := v.pop.by_id(k.id)
		check(v.bonds.grow_up(x, i) and x.kid == 0.0 and x.raised and x.talent == ways[i].talent and x.trait_id == ways[i].trait_id and x.level == int(ways[i].level), "way %d works" % (i + 1))
		check(not v.bonds.grow_up(x, i) and v.s.stat("raised") == 1.0, "nobody grows up twice")
		check(x.home != 0 and v.pop.free_beds() == c.pop.free_beds() - 1, "and gets a bed")
		for j in 40:
			v.tick(5.0)
		_sane(v, "after growing up")
	while c.pop.free_beds() > 0:
		var q := Resident.new()
		q.id = c.s.next_id
		c.s.next_id += 1
		q.trait_id = "lucky"
		q.name = "Test"
		c.s.residents.append(q)
	check(c.bonds.why_not(k) == "bed" and not c.bonds.grow_up(k, 0), "without a bed the little one waits")
	c.s.residents.erase(b)
	c.pop._by.clear()
	check(c.bonds.ways(k).size() == 3, "also when a carer is gone")


func _coats() -> void:
	check(Defs.coats.size() == 30, "thirty coats")
	for i in Defs.coats.size():
		var d: Dictionary = Defs.coats[i]
		check(int(d.fur) == i and Loc.has("coat." + d.id), "coat %s is where the shader looks for it and has a name" % d.id)
		if d.has("when"):
			check(Loc.has("coat.%s.h" % d.id) and Loc.has("coat.%s.d" % d.id) and Loc.has("eff." + d.gift) and i >= 14, "coat %s has a riddle, a story and a gift" % d.id)
	var c := town("mid")
	c.s.level = 30
	c.s.coats = {seen = {}, wait = {}, gap = 0.0}
	for r in c.s.residents:
		r.fur = r.fur % 14
		c.coats.met(r)
	check(c.coats.rare() == 0 and c.coats.common() > 5, "everyday coats are counted as they come")
	var base := c.s.stats.duplicate()
	for d: Dictionary in Defs.coats:
		if not d.has("when") or d.id == "gold":
			continue
		var v := copy(c)
		for k: String in ["made_honey", "made_cakes", "made_pralines", "made_pots", "made_jam", "orders"]:
			v.s.stats[k] = 0.0
		v.s.friends.clear()
		v.s.decor.clear()
		v.season = "summer" if d.id != "melon" else "winter"
		v.s.weather = {kind = "", left = 1e6, last = "", next = ""}
		v.mood = 0.2
		if d.id == "pumpkin":
			v.s.buildings = v.s.buildings.filter(func(b: Building) -> bool: return b.type != "pumpkin_villa")
		check(not v.coats.ready(d), "coat %s does not come just so" % d.id)
		for w: Dictionary in d.when:
			match String(w.kind):
				"weather":
					v.s.weather.kind = w.of
				"season":
					v.season = w.of
				"made":
					v.s.stats["made_" + w.of] = float(w.n)
				"orders":
					v.s.stats["orders"] = float(w.n)
				"friends":
					for i in int(w.n):
						v.s.friends[Bonds.key(5000 + i, 9000)] = {day = 1, how = "", p = 0.0, best = false}
				"mood":
					v.mood = float(w.n) + 0.01
				"beauty":
					for i in 30:
						v.s.decor.append({id = 90000 + i, type = Defs.decor[i % Defs.decor.size()].id, pos = Vector2i.ZERO, rot = 0})
				"have":
					var at := v.grid.find_spot(int(Defs.building[w.of].size), Vector2i(48, 70))
					v._add_building(w.of, at, 0)
		check(v.coats.ready(d), "coat %s: the riddle can be solved" % d.id)
		v.s.level = int(d.level) - 1
		check(not v.coats.ready(d), "coat %s: but not too early" % d.id)
		v.s.level = 30
		v.districts.count()                    # what has just been put up may please a district as well
		v._collect_bonus()
		var people := v.s.residents.size()
		var beds := v.pop.free_beds()
		var before := v.bon(d.gift)
		v.coats.tick(float(d.wait) * 0.5)
		check(not v.coats.seen(d.id), "coat %s takes its time" % d.id)
		for i in 40:
			if v.coats.seen(d.id):
				break
			v.coats.tick(float(d.wait) * 0.05)
		check(v.coats.seen(d.id) and v.s.residents.size() == people + 1 and v.s.residents[-1].fur == int(d.fur) and v.pop.free_beds() == beds, "coat %s arrives with a hammock" % d.id)
		v.refresh()
		check(near(v.bon(d.gift) - before, float(d.v), 0.001), "coat %s brings its gift" % d.id)
		check(v.coats.come(d.id) == null, "coat %s comes once" % d.id)
		check(v.s.coats.gap >= v.now + Coats.GAP - 1.0, "then it is quiet for a while")
		var o := copy(v)
		check(o.coats.seen(d.id) and near(o.bon(d.gift), v.bon(d.gift), 0.001), "coat %s is saved" % d.id)
		_sane(v, "with coat " + d.id)
	var n := 0
	var golden: Dictionary = Defs.coat_of.gold
	for d: Dictionary in Defs.coats:
		if d.has("when") and d.id != "gold":
			check(not c.coats.ready(golden) or n >= 12, "the golden one waits for twelve others")
			c.coats.come(d.id)
			n += 1
	check(c.coats.ready(golden) and c.coats.come("gold") != null and c.coats.rare() == 16, "and comes last")
	var x := copy(c)
	x.s.coats.seen.erase("fog")
	x.s.coats.gap = 0.0
	x.s.weather = {kind = "fog", left = 1e6, last = "", next = ""}
	x.away = true
	x.coats.tick(4000.0)
	x.away = false
	check(not x.coats.seen("fog"), "nobody slips in unseen")
	x.s.coats.gap = x.now + 100.0
	x.coats.tick(4000.0)
	check(not x.coats.seen("fog"), "nor right after another one")


func _clothes() -> void:
	var c := town("mid")
	c.s.level = 1
	c.s.wardrobe.clear()
	var slots := {}
	for w: Dictionary in Defs.wear:
		slots[w.slot] = slots.get(w.slot, 0) + 1
		check(w.slot in Wardrobe.SLOTS and Loc.has("wear." + w.id), "%s has a place and a name" % w.id)
		if w.has("cost"):
			check(c.wardrobe.state(w.id) == "level" and not c.wardrobe.buy(w.id), "%s needs a bigger town" % w.id)
		if w.has("from"):
			check(Defs.building.has(w.from) and Defs.building[w.from].get("hat", w.id) == w.id, "%s belongs to its workplace" % w.id)
	check(slots.size() == 5, "five places to wear something (%s)" % slots)
	c.s.level = 30
	c.s.acorns = 100
	c.s.ideas = 1000.0
	c.s.seeds = 1e9
	for g in c.eco.n:
		c.s.stock[g] = 5000.0
	var r: Resident = c.s.residents.filter(func(x: Resident) -> bool: return x.hero == "" and x.kid == 0.0)[0]
	r.styled = false
	var dressed := c.s.stat("dressed")
	for w: Dictionary in Defs.wear:
		if w.has("cost"):
			var purse := [c.s.seeds, c.s.acorns, c.s.ideas, c.s.stock.duplicate()]
			check(c.wardrobe.state(w.id) == "buy" and not c.wardrobe.put_on(r, w.id) and c.wardrobe.buy(w.id), "%s can be bought" % w.id)
			check(purse != [c.s.seeds, c.s.acorns, c.s.ideas, c.s.stock], "%s has a price" % w.id)
			purse = [c.s.seeds, c.s.acorns, c.s.ideas, c.s.stock.duplicate()]
			check(not c.wardrobe.buy(w.id) and purse == [c.s.seeds, c.s.acorns, c.s.ideas, c.s.stock], "%s is paid once" % w.id)
		if c.wardrobe.owned(w.id):
			check(c.wardrobe.put_on(r, w.id) and c.wardrobe.wears(r, w.id) and c.wardrobe.worn(r, w.slot) == w.id, "%s can be worn" % w.id)
	check(r.wear.size() == 4 and r.hat != "", "one thing in each place (%s, %s)" % [r.hat, r.wear])
	check(c.s.stat("dressed") == dressed + 1.0, "a dressed hamster counts once")
	var o := copy(c)
	check(o.pop.by_id(r.id).hat == r.hat and o.pop.by_id(r.id).wear == r.wear and o.wardrobe.count() == c.wardrobe.count(), "clothes are saved")
	c.wardrobe.take_off(r, "face")
	check(c.wardrobe.worn(r, "face") == "" and r.wear.size() == 3, "things come off again")
	c.wardrobe.bare(r)
	check(r.hat == Wardrobe.BARE, "a bare head is a choice")
	c.wardrobe.dye(r, 14)
	check(r.cloth == 2, "twelve colours")
	r.wish = {kind = "wear", of = "frog", n = 1.0}
	check(not c.stories.wish_ready(r), "a wish for a frog hood")
	c.wardrobe.put_on(r, "frog")
	check(c.stories.wish_ready(r) and not c.stories.grant(r).is_empty(), "comes true when it is on")
	var h := c.pop.arrive("babcia")
	check(not c.wardrobe.put_on(h, "frog"), "heroes keep their style")
	check(c.pop.rename(r, "  Pan   Kapelusznik z daleka ") and r.name == "Pan Kapelusznik", "names are tidied and cut (%s)" % r.name)
	check(not c.pop.rename(r, "   ") and not c.pop.rename(h, "Ala"), "no empty names, heroes keep theirs")


# --- street scenes ------------------------------------------------------------------------------------

## Every scene plays from beginning to end in a real town, only without a picture.
# --- friends, little ones and clothes in the street ----------------------------------------------------

func _suite_family() -> void:
	for stage: String in ["mid", "late"]:
		var c := town(stage)
		c.s.guests.left = 1e9
		var view := CityView.new()
		add_child(view)
		view.setup(c, 1.0)
		view.moments.held = true
		view.world.atmosphere.running = false
		view.world.atmosphere.time_of_day = 0.45
		var crowd := view.crowd
		var brain := crowd.brain
		var kids := c.bonds.kids()
		check(kids.size() > 0, "%s: there are little ones" % stage)
		var r: Resident = kids[0]
		var kid: Agent = crowd.by_rid[r.id]
		var big: Agent = crowd.by_rid[r.carers[0]]
		var pal: Agent = crowd.by_rid[r.carers[1]]
		check(kid.kid and kid.size < big.size * 0.85 and kid.hat == crowd.gear("sprout"), "%s: a little one is small and has a sprout (%.2f)" % [stage, kid.size])
		var hall := view.buildings.center_of(c.first("town_hall"))
		var open := view.moments.clearing(1, hall, 20.0)
		if open == Vector3.INF:
			open = brain.at(c.net.star.get_point_position(brain.door(c.first("market"))))
		var reset := func() -> void:
			for a: Agent in [kid, big, pal]:
				if a.scene:
					a.scene.stop()
				a.clear_plan()
				a.hidden = false
				a.tool = -1
				a.cargo = -1
				a.pose = false
			big.pos = open
			pal.pos = open + Vector3(2.0, 0, 0)
			kid.pos = open + Vector3(-0.7, 0, 0.3)
		# --- toddling behind
		reset.call()
		big.steps = [["go", brain._near_tile(big, 9.0)], ["go", brain._near_tile(big, 9.0)], ["go", brain._near_tile(big, 9.0)], ["do", Agent.IDLE, 60.0]]
		crowd.join(kid, big, Agent.TAIL, 100.0)
		var far := 0.0
		var jump := 0.0
		var last := kid.pos
		for i in 700:
			crowd._advance(big, 0.033)
			crowd._advance(kid, 0.033)
			far = maxf(far, kid.pos.distance_to(big.pos))
			jump = maxf(jump, kid.pos.distance_to(last))
			last = kid.pos
		check(kid.mate == big and far < 3.0, "%s: a little one keeps up (%.1f)" % [stage, far])
		check(jump < 0.12, "%s: it walks and does not jump (%.2f)" % [stage, jump])
		check(kid.pos.distance_to(big.pos) < 1.3, "%s: it stops next to the carer (%.2f)" % [stage, kid.pos.distance_to(big.pos)])
		# --- a ride on the head
		reset.call()
		big.steps = [["go", brain._near_tile(big, 9.0)], ["do", Agent.IDLE, 60.0]]
		crowd.join(kid, big, Agent.RIDE, 6.0)
		for i in 60:
			crowd._advance(big, 0.033)
			crowd._advance(kid, 0.033)
		check(kid.perched and kid.pos.y > big.pos.y + 0.6 and Vector2(kid.pos.x - big.pos.x, kid.pos.z - big.pos.z).length() < 0.2, "%s: it sits on the head" % stage)
		for i in 200:
			crowd._advance(big, 0.033)
			crowd._advance(kid, 0.033)
		check(not kid.perched and absf(kid.pos.y - view.world.map.ground(Vector2(kid.pos.x, kid.pos.z))) < 0.05, "%s: and comes down again" % stage)
		# --- a hug
		reset.call()
		var k := Bonds.key(big.rid, pal.rid)
		var warm: float = c.s.friends[k].p if c.s.friends.has(k) else 0.0
		brain._talk(big, pal, true)
		var held := 0
		var gap := 0.0
		for i in 900:
			crowd._advance(big, 0.033)
			crowd._advance(pal, 0.033)
			if big.clip == Agent.HUG and pal.clip == Agent.HUG:
				held += 1
				gap = big.pos.distance_to(pal.pos)
		check(held > 50 and gap > 0.3 and gap < 0.55, "%s: friends hug (%d frames, %.2f apart)" % [stage, held, gap])
		check(not c.s.friends.has(k) or float(c.s.friends[k].p) > warm, "%s: a talk brings them closer" % stage)
		# --- side by side
		reset.call()
		brain._promenade(big, pal)
		var beside := 0
		var moving := 0
		for i in 600:
			crowd._advance(big, 0.033)
			crowd._advance(pal, 0.033)
			if big.path.size() > 0 and pal.mate == big:
				moving += 1
				if big.pos.distance_to(pal.pos) < 1.5:
					beside += 1
		check(moving > 60 and beside > moving * 0.7, "%s: friends walk together (%d of %d)" % [stage, beside, moving])
		# --- the wardrobe
		reset.call()
		brain.model(big, true)
		var at := big.pos
		for i in 400:
			crowd._advance(big, 0.033)
		check(big.pose and big.pos.distance_to(at) < 0.01 and not big.hidden, "%s: the model stands still" % stage)
		var who := c.pop.by_id(big.rid)
		var was := who.hat
		c.wardrobe.put_on(who, "scarf")
		c.s.wardrobe["party"] = true
		c.wardrobe.put_on(who, "party")
		check(big.hat == crowd.gear("party") and big.extras.has(crowd.gear("scarf")), "%s: new clothes are visible at once" % stage)
		c.wardrobe.bare(who)
		check(big.hat == -1, "%s: a bare head stays bare" % stage)
		c.wardrobe.take_off(who, "hat")
		check(big.hat == (crowd.gear(c.wardrobe.hat_of(who)) if c.wardrobe.hat_of(who) != "" else -1), "%s: the work hat comes back" % stage)
		who.hat = was
		brain.model(big, false)
		# --- half an hour of town life with all of them
		reset.call()
		var lost := 0
		var idle := 0
		var high := 0
		var seen := {}
		view.moments.held = false
		for i in 9000:
			crowd._process(0.1)
			view.moments._process(0.1)
			for sc in view.moments.live.duplicate():
				sc._process(0.1)
			if i % 10 == 0:
				for a in crowd.agents:
					if a.rid == 0 or a.hidden:
						continue
					seen[a.plan] = seen.get(a.plan, 0) + 1
					if a.mate and (a.mate.hidden or crowd.by_rid.get(a.mate.rid) != a.mate):
						lost += 1
					if a.perched and a.mode != Agent.RIDE:
						high += 1
					if a.kid and (a.tool >= 0 or a.cargo >= 0):
						idle += 1
		print("INFO %s: what they do %s" % [stage, seen])
		check(lost < 5, "%s: nobody follows a ghost (%d)" % [stage, lost])
		check(high == 0, "%s: nobody floats (%d)" % [stage, high])
		check(idle == 0, "%s: little ones carry nothing (%d)" % [stage, idle])
		for plan: String in ["tail", "play", "pair", "chat"]:
			check(seen.get(plan, 0) > 0, "%s: somebody is seen: %s (%d)" % [stage, plan, seen.get(plan, 0)])
		# --- growing up in the open street
		r.kid = c.now - Bonds.GROW - 1.0
		c.s.wardrobe["party"] = true
		if c.bonds.why_not(r) == "bed":
			c.bonus["beds"] = 8
		check(c.bonds.grow_up(r, 2), "%s: a little one grows up" % stage)
		check(not kid.kid and kid.size > 0.9 and kid.mate == null, "%s: and is as big as the others (%.2f)" % [stage, kid.size])
		view.queue_free()


func _suite_scenes1() -> void:
	_scenes(0)


func _suite_scenes2() -> void:
	_scenes(1)


func _suite_scenes3() -> void:
	_scenes(2)


func _scenes(part: int) -> void:
	var c := town("late")
	var view := CityView.new()
	add_child(view)
	view.setup(c, 1.0)
	view.moments.held = true
	view.world.atmosphere.running = false
	view.rig.fly_to(Vector3(48, 0, 62), 26.0, -1.0)
	view.buildings.repaint()
	var slow := []
	var plays := Defs.moments.filter(func(m: Dictionary) -> bool: return not m.has("feast"))
	for turn in range(part, plays.size(), 3):
		var d: Dictionary = plays[turn]
		for k: String in ["m.%s", "m.%s.d", "m.%s.h"]:
			check(Loc.has(k % d.id), "text %s" % (k % d.id))
		c.season = d.season[-1] if d.has("season") else "summer"
		view.world.atmosphere.set_season(c.season, true)
		view.world.atmosphere.time_of_day = {"day": 0.46, "any": 0.44, "dusk": 0.79, "night": 0.95}[d.when]
		view.world.atmosphere.apply()
		c.s.weather.kind = d.sky[0] if d.has("sky") else ""
		check(view.moments.possible(d), "%s is possible at its own hour" % d.id)
		_act(view, 40)
		var sc: StreetScene = null
		for k in 6:
			sc = view.moments.start(d.id)
			if sc:
				break
		if not check(sc != null, "%s finds a place" % d.id):
			continue
		var cast := sc.cast.duplicate()
		var pretty := 0
		var n := 0
		while is_instance_valid(sc) and not sc.over and n < 2100:
			_act(view, 1)
			n += 1
			if is_instance_valid(sc) and sc.pretty():
				pretty += 1
				if pretty == 60:
					view.moments.shoot(sc)
		check(pretty * 0.066 > 5.0, "%s can be photographed for %.0f s" % [d.id, pretty * 0.066])
		check(n < 2100, "%s comes to an end" % d.id)
		check(c.s.album.has(d.id), "%s is in the album" % d.id)
		_act(view, 90)
		for a: Agent in cast:
			check(a.scene == null and a.tool < 0 or a.scene == null and a.plan != "", "%s lets the actors go" % d.id)
		check(view.moments.live.is_empty(), "%s leaves the stage" % d.id)
		check(view.buildings.fires.is_empty() and view.buildings.patches.is_empty(), "%s leaves no light and no trodden grass (%s %s)" % [d.id, view.buildings.fires.keys(), view.buildings.patches.keys()])
		slow.append("%s %d" % [d.id, int(n * 0.066)])
	print("INFO seconds on stage: ", ", ".join(slow))
	view.free()


## Every traveller comes in, pitches a camp, talks, is glad and leaves; towns with little room included.
func _suite_visitors() -> void:
	for stage: String in ["early", "mid", "late"]:
		var c := town(stage)
		c.s.level = 20
		c.s.guests = {now = {}, left = 1e9, met = {}, free = {}}
		var view := CityView.new()
		add_child(view)
		view.setup(c, 1.0)
		view.moments.held = true
		var v := view.visitors
		var hall := c.first("town_hall").center()
		var times := []
		for g: Dictionary in Defs.guests:
			var who := "%s, %s" % [stage, g.id]
			c.guests.come(g.id)
			check(v.act == Visitors.Act.COME and v.id == g.id, "%s is on the way" % who)
			check(v.place != Vector3.INF and Vector2(v.place.x, v.place.z).distance_to(hall) < Visitors.REACH, "%s: the camp is near the clock" % who)
			check(view.sight.hidden(v.place, view.rig.yaw, 0.70) < 0.5, "%s: the camp can be seen" % who)
			var n := 0
			var far := 0.0
			var last := v.root.position
			while v.act == Visitors.Act.COME and n < 2400:
				v._process(0.05)
				view.crowd._process(0.05)
				if v.root:
					far = maxf(far, v.root.position.distance_to(last))
					last = v.root.position
				n += 1
			times.append(int(n * 0.05))
			check(v.here() and n * 0.05 < 75.0, "%s arrives after %.0f s" % [who, n * 0.05])
			check(far < 1.7, "%s does not jump (%.2f in a step)" % [who, far])
			check(v.root.position.distance_to(v.stand) < 0.05, "%s stands in the camp" % who)
			for i in 170:
				v._process(0.05)
				view.crowd._process(0.05)
			check(v._camp.visible and absf(v._camp.scale.x - 1.0) < 0.02, "%s has unpacked" % who)
			check(v.head().y > v.root.position.y + 0.8, "%s: the bubble hangs above the head" % who)
			var spots: Array = view.crowd.agents.filter(func(a: Agent) -> bool: return not a.hidden and a.steps.is_empty() == false and a.steps[0][0] == "do" and a.pos.distance_to(v.root.position) < 0.45)
			check(spots.size() <= 1, "%s: nobody sits on the luggage (%d)" % [who, spots.size()])
			var pick := -1
			for i in c.guests.options().size():
				if pick < 0 and c.guests.why_not(i) == "":
					pick = i
			check(pick >= 0, "%s: at least one answer is possible" % who)
			v.portrait()
			var t := view.rig.t_yaw
			check(view.sight.hidden(v.stand, t, 0.42, 8.0) < 0.55, "%s: the face is free in the talk (%.2f)" % [who, view.sight.hidden(v.stand, t, 0.42, 8.0)])
			c.guests.choose(maxi(pick, 0))
			check(v._joy > 0.0, "%s is glad" % who)
			v.farewell()
			check(view.rig.closest == CameraRig.MIN_DIST, "%s: the camera goes back" % who)
			for i in 60:
				v._process(0.05)
			c.guests._leave()
			n = 0
			while v.act != Visitors.Act.NONE and n < 1200:
				v._process(0.05)
				view.fx._process(0.05)
				n += 1
			check(v.act == Visitors.Act.NONE and v.root == null and n * 0.05 < 20.0, "%s is gone after %.0f s" % [who, n * 0.05])
			check(view.crowd.guest == Vector3.INF, "%s: hamsters forget the camp" % who)
		# a house is put on the camp while the guest is still there
		c.guests.come("jez")
		v.settle()
		var old := v.place
		var at := Vector2i(int(old.x), int(old.z))
		c.s.seeds = 1e9
		check(not c.place_decor("flowerbed", at, 0).is_empty(), "%s: something is built on the camp" % stage)
		check(v.place.distance_to(old) > 0.5 and v.here(), "%s: the camp makes room" % stage)
		# another town, another visitor: an absence ends with somebody already waiting
		c.guests._leave()
		v._drop()
		c.s.guests.told = 0                # the talks above used up what one day has to offer
		c.guests.returned(4.0 * 3600.0)
		v.settle()
		check(c.guests.waiting() and v.here() and v.id == c.guests.who(), "%s: after an absence somebody is waiting" % stage)
		print("INFO %s: seconds on the way %s" % [stage, times])
		view.free()


func _act(view: CityView, n: int) -> void:
	for i in n:
		view.crowd._process(0.066)
		view.fx._process(0.066)
		for sc in view.moments.live.duplicate():
			sc._process(0.066)
		for tw in get_tree().get_processed_tweens():
			tw.custom_step(0.066)


func _finish(c: City, b: Building) -> void:
	b.queued = false
	b.left = 0.0
	c._complete(b)


func _sum(d: Dictionary) -> int:
	var n := 0
	for k: String in d:
		n += int(d[k])
	return n


func _total_xp(c: City) -> float:
	var v := c.s.xp
	for l in range(1, c.s.level):
		v += Defs.xp_need(l)
	return v


# --- feasts --------------------------------------------------------------------------------------------------

## A town that can pay for everything, on the first day of the wanted season.
func _feast_town(season := "spring", stage := "mid") -> City:
	var c := town(stage)
	var d := floorf(T0 / 86400.0) + Defs.SEASON_ORDER.find(season)
	c.s.created = floorf(T0 / 86400.0) * 86400.0
	c.set_now(d * 86400.0 + 36000.0)
	c.s.last_seen = c.now
	c.s.seeds = 1e9
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap
	return c


func _fill(c: City) -> void:
	c.s.seeds = 1e9
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap


func _suite_feasts() -> void:
	# the data fits together
	check(Defs.feasts.map(func(f: Dictionary) -> String: return f.id) == Defs.SEASON_ORDER, "one feast for each season")
	for f: Dictionary in Defs.feasts:
		check(f.steps.size() == Feasts.STEPS and f.decor.size() == 3 and Defs.moment_of.has(f.moment), "%s is complete" % f.id)
		for id: String in f.decor:
			check(Defs.decor_of.has(id) and Defs.decor_of[id].feast == f.id and int(Defs.decor_of[id].level) == 0, "%s is won in %s" % [id, f.id])
			check(Models.meshes("decor").has(id), "a model for " + id)
		for st: Dictionary in f.steps:
			for w: Array in st.wants:
				check(w[0].all(func(g: String) -> bool: return Defs.good_index.has(g)), "real goods for " + f.id)
				check(w[0][-1] in ["twigs", "grain", "pebbles", "fluff"], "a simple good at the end of the list in " + f.id)
		for k: String in ["feast.%s", "feast.%s.d", "feast.%s.1", "feast.%s.2", "feast.%s.3", "look.%s.a", "look.%s.b", "look.%s.c"]:
			check(Loc.has(k % f.id), "a text for " + k % f.id)
		for n: String in ["%s_1", "%s_2a", "%s_2b", "%s_2c", "%s_3", "porch_%s"]:
			check(Models.meshes("feasts").has(n % f.id), "a model for " + n % f.id)
	# nothing happens without a square
	var e := _feast_town("spring", "early")
	check(e.feasts.why_not() == "square" and not e.feasts.prepare(0) and e.feasts.wanted().is_empty() and not e.feasts.ready(), "no square, no feast")
	check(e.can_build("square") == "level", "the square comes with bloom 7")
	e.s.level = 7
	check(e.can_build("square") == "", "a town of bloom 7 can build it")
	var sq := e.build("square", e.grid.find_spot(4, Vector2i(48, 72), "", 0), 0)
	check(sq != null and e.feasts.why_not() == "square", "a building site is no square yet")
	_finish(e, sq)
	e.tick(1.0)
	check(e.feasts.why_not() == "", "now the town can start")
	check(e.can_build("square") == "limit" and not Defs.building.square.has("fixed"), "one square is enough")
	# a price made of what the town makes, once and for all
	for season: String in Defs.SEASON_ORDER:
		var c := _feast_town(season)
		var f := c.feasts
		var can := c.trade.producible()
		var spent := 0.0
		for k in 3:
			c.tick(1.0)
			var p := f.price().duplicate()
			check(p.size() >= 2 and p.size() <= 3 and p.seeds > 0.0, "%s step %d has a price %s" % [season, k + 1, p])
			for g: String in p:
				if g != "seeds":
					check(can.has(Defs.gi(g)), "%s: the town makes %s" % [season, g])
					check(p[g] <= c.eco.cap * 0.9 and fmod(p[g], 5.0) == 0.0, "%s: %s fits into the stores" % [season, g])
					check(f.wanted().get(g, 0.0) == p[g], "%s: the market leaves %s alone" % [season, g])
					check(c.eco.keep[Defs.gi(g)] >= minf(p[g] / c.eco.cap, 0.97) - 0.001, "%s: enough %s stays on the shelf" % [season, g])
			spent += Defs.worth(p)
			for g in c.eco.n:
				c.s.stock[g] *= 0.99
			check(f.price() == p, "%s: the price stays" % season)
			_fill(c)
			var before := c.s.stock.duplicate()
			var mood := f.mood()
			check(f.why_not() == "" and f.prepare(k), "%s step %d is paid" % [season, k + 1])
			for g: String in p:
				if g != "seeds":
					check(near(before[Defs.gi(g)] - c.s.stock[Defs.gi(g)], p[g], 0.001), "%s costs %s" % [season, g])
			check(f.working() and f.why_not() == "busy" and not f.prepare(0) and not f.ready() and f.party().is_empty(), "%s: one thing at a time" % season)
			var left: float = f.at().left
			c.tick(left * 0.5)
			check(f.working(), "%s: still at work" % season)
			c.tick(left * 0.5 + 0.1)
			check(not f.working() and f.step() == k + 1 and f.mood() > mood, "%s step %d is done" % [season, k + 1])
		check(f.look() == 1 and int(f.at().look) == 1, "%s keeps the chosen look" % season)
		check(f.ready() and f.why_not() == "ready" and f.price().is_empty() and f.wanted().is_empty(), "%s is ready" % season)
		# the dance
		var good: String = {"spring": "fluff", "summer": "grain", "autumn": "twigs", "winter": ""}[season]
		c.tick(1.0)
		var rate := c.season_bonus(good)
		var scarf := c.eco.price[Defs.gi("scarves")]
		var acorns := c.s.acorns
		var mood := c.mood
		var got := f.party()
		check(got.acorns == Feasts.ACORNS and c.s.acorns >= acorns + Feasts.ACORNS and got.decor == Defs.feast_of[season].decor[0], "%s: the first reward %s" % [season, got])
		check(f.party().is_empty() and f.held() and not f.ready() and f.why_not() == "held" and c.s.stat("feasts") == 1.0, "%s is danced once a season" % season)
		c.tick(1.0)
		c.tick(1.0)
		check(c.mood > mood, "%s lifts the mood" % season)
		if season == "winter":
			check(near(c.eco.price[Defs.gi("scarves")], scarf * 1.4 / 1.2, 0.02), "winter: scarves sell even better")
		else:
			check(near(c.season_bonus(good), rate * 2.0, 0.001) and rate > 0.0, "%s: the gift of the season counts twice" % season)
		check(c.decor_open(Defs.decor_of[got.decor]) and not c.decor_open(Defs.decor_of[Defs.feast_of[season].decor[1]]), "%s: one decoration is won, two are not" % season)
		check(c.decor_cost(got.decor).seeds == 0.0, "%s: the first one is free" % season)
		var n := int(Defs.decor_of[got.decor].size)
		check(not c.place_decor(got.decor, c.grid.find_spot(n, Vector2i(48, 66), "", 0), 0).is_empty() and c.decor_cost(got.decor).seeds > 0.0, "%s: the next one costs" % season)
		check(c.s.chronicle.any(func(x: Dictionary) -> bool: return x.k == "feast" and x.a == [season, 1]), "%s is in the chronicle" % season)
		# the same season a few days later
		c.set_now(c.now + 86400.0)
		check(not c.feasts.held() and c.season != season, "%s is over" % season)
		c.set_now(c.now + 3.0 * 86400.0)
		check(c.season == season and f.step() == 0 and int(f.at().look) == -1 and f.years() == 1 and f.price().seeds > 0.0, "%s begins anew" % season)
	# an unfinished feast waits for its season
	var w := _feast_town("autumn")
	w.tick(1.0)
	w.feasts.prepare(0)
	w.tick(200.0)
	_fill(w)
	w.tick(1.0)
	w.feasts.prepare(2)
	var left: float = w.feasts.at().left
	w.set_now(w.now + 86400.0)
	w.tick(500.0)
	check(w.season == "winter" and w.feasts.step() == 0 and w.feasts.at("autumn").step == 1.0 and near(w.feasts.at("autumn").left, left, 0.001), "work on the pumpkins rests in winter")
	w.set_now(w.now + 3.0 * 86400.0)
	check(w.season == "autumn" and w.feasts.working() and int(w.feasts.at().look) == 2, "and goes on in the next autumn")
	w.tick(200.0)
	check(w.feasts.step() == 2, "until it is done")
	var v := copy(w)
	check(v.feasts.step() == 2 and v.feasts.look() == 2 and var_to_bytes(v.s.feasts) == var_to_bytes(w.s.feasts), "a save remembers the square")
	# preparations go on while the player is away, the dance waits
	var a := _feast_town("summer")
	a.tick(1.0)
	a.feasts.prepare(0)
	a.s.last_seen = a.now
	a.catch_up(a.now + 3600.0)
	check(a.feasts.step() == 1 and a.journal.any(func(x: Array) -> bool: return x[0] == "feast_step"), "the saucer is filled while the player is away")
	# years go by: prices grow gently, rewards change, all looks count
	var y := _feast_town("spring")
	var last := 0.0
	var seen := {}
	for year in 9:
		for season: String in Defs.SEASON_ORDER:
			check(y.season == season, "the year turns")
			var sum := 0.0
			for k in 3:
				_fill(y)
				y.tick(1.0)
				var p := y.feasts.price()
				for g: String in p:
					if g != "seeds":
						sum += p[g] / y.eco.cap
						check(p[g] <= y.eco.cap * 0.9, "year %d: %s still fits" % [year + 1, g])
				check(y.feasts.prepare(year % 3), "year %d: step %d of %s" % [year + 1, k + 1, season])
				y.tick(90.0)
			var got := y.feasts.party()
			check(int(got.n) == year + 1 and got.has("decor") == (year < 3) and got.has("ideas") == (year >= 3), "year %d: reward of %s" % [year + 1, season])
			if got.has("decor"):
				seen[got.decor] = true
			if season == "spring":
				check(sum >= last and sum < 2.0, "year %d asks for %.2f stores" % [year + 1, sum])
				last = sum
			y.set_now(floorf(y.now / 86400.0) * 86400.0 + 86400.0 + 36000.0)
	check(seen.size() == 12, "twelve decorations in three years")
	check(y.feasts.looks() == 12 and y.progress.count_for({kind = "looks"}) == 12.0 and y.feasts.total() == 36 and y.s.stat("feasts") == 36.0, "all looks tried, all feasts counted")
	# the small print
	var r := _feast_town("winter")
	r.tick(1.0)
	check(not r.feasts.prepare(-1) and not r.feasts.prepare(3) and r.feasts.step() == 0, "there are only three looks")
	r.s.seeds = 0.0
	check(r.feasts.why_not() == "cost" and not r.feasts.prepare(0), "nobody works for nothing")
	_fill(r)
	r.feasts.prepare(0)
	var old := r.feasts.square()
	r.remove(old)
	r.tick(300.0)
	check(r.feasts.why_not() == "square" and r.feasts.step() == 1, "the work is kept when the square goes away")
	# old saves know nothing of feasts and count goals differently
	var o := town("mid")
	var d := o.s.to_dict()
	d.erase("feasts")
	d.erase("goal_id")
	d.version = 1
	d.goal = 29
	var u := City.new(CityState.from_dict(d))
	check(Defs.goals[u.s.goal].id == "toys1" and u.feasts.step() == 0 and u.feasts.years() == 0, "an old save finds its goal and an empty square")
	d.goal = 5
	check(City.new(CityState.from_dict(d)).progress.goal().id == "home2", "early goals stay where they were")
	for i in CityState.FIRST_CHAIN.size():
		d.goal = i
		var id: String = CityState.FIRST_CHAIN[i]
		check(Defs.goals[CityState.from_dict(d).goal].id == ("mill4" if id == "mill5" else id), "goal %s of a very old town" % id)
	for g: Dictionary in Defs.goals:
		o.s.goal = Defs.goals.find(g)
		check(copy(o).s.goal == o.s.goal, "goal %s survives a save" % g.id)
	o.s.goal = Defs.goals.size()
	d = o.s.to_dict()
	d.goal_last = "balloon1"
	var next: int = CityState.from_dict(d).goal
	check(Defs.goals[next - 1].id == "balloon1" and next < o.s.goal and copy(o).s.goal == o.s.goal, "a finished chain goes on where it was extended")
	d.erase("goal_last")
	check(Defs.goals[CityState.from_dict(d).goal - 1].id == "festyn1", "even in saves from before")
	print("INFO goods for a feast in the first year: %.2f, in the ninth: %.2f stores" % [0.68, last])


## The four dances and the great festival from the first call to the last bow.
func _suite_party() -> void:
	var times := []
	for stage: String in ["mid", "late"]:
		for what: String in ["spring", "summer", "autumn", "winter", "ball"]:
			var who := "%s, %s" % [stage, what]
			var c := _feast_town(what if what != "ball" else "spring", stage)
			c.s.guests.left = 1e9
			c.s.level = 20
			var view := CityView.new()
			add_child(view)
			view.setup(c, 1.0)
			view.moments.held = true
			var air := view.world.atmosphere
			air.real_clock = false
			air.time_of_day = 0.40
			view.buildings.repaint()
			var said := []
			c.happened.connect(func(kind: String, d: Dictionary) -> void: said.append([kind, d]))
			var ended := []
			view.feasts.over.connect(func(got: Dictionary) -> void: ended.append(got))
			if what != "ball":
				for k in 3:
					_fill(c)
					c.tick(1.0)
					check(c.feasts.prepare(k % 3), "%s: step %d can be paid" % [who, k + 1])
					view.feasts._process(0.066)
					check(view.feasts.parts[k].visible and view.feasts.parts[k].material_override == Models.site_mat, "%s: step %d is being built" % [who, k + 1])
					c.tick(100.0)
					view.feasts._process(0.066)
					check(c.feasts.step() == k + 1 and view.feasts.parts[k].material_override == Models.world_mat, "%s: step %d stands" % [who, k + 1])
				check(view.feasts._doors.size() > 8, "%s: %d doors are dressed up" % [who, view.feasts._doors.size()])
				check(view.buildings.fires.has("feast"), "%s: the lights are on" % who)
			_act(view, 30)
			if what == "ball":
				c.progress.hold_festyn("joy")
			else:
				c.feasts.party()
			var sc: FeastScene = view.feasts.party
			if not check(sc != null and air.stay, "%s begins" % who):
				view.free()
				continue
			var cast := sc.cast.duplicate()
			check(cast.size() >= 8, "%s: %d dancers" % [who, cast.size()])
			var n := 0
			var began := -1.0
			var there := 0
			var close := 99.0
			var guests := 0
			var late := []
			while view.feasts.party and n < 1500:
				_act(view, 1)
				air._process(0.066)
				view.feasts._process(0.066)
				n += 1
				if is_instance_valid(sc) and sc.started and began < 0.0:
					began = n * 0.066
				if is_instance_valid(sc) and began > 0.0 and n * 0.066 > began + 9.0 and there == 0:
					there = sc._there.size()
					for a: Agent in cast:
						if not sc._there.has(a):
							late.append([a.pos.snapped(Vector3.ONE * 0.1), sc._marks[sc.cast.find(a)][0].snapped(Vector3.ONE * 0.1), a.steps.slice(0, 3), a.plan, a.hidden])
					for a: Agent in view.crowd.agents:
						if a.scene == null and not a.hidden and a.pos.distance_to(sc.at) < 6.0:
							guests += 1
				if is_instance_valid(sc) and began > 0.0:
					for i in cast.size():
						for k in i:
							if sc._there.has(cast[i]) and sc._there.has(cast[k]):
								close = minf(close, cast[i].pos.distance_to(cast[k].pos))
			check(n < 1500 and ended.size() == 1, "%s comes to an end after %.0f s" % [who, n * 0.066])
			check(began > 0.0 and began < 9.0, "%s: the dance starts after %.1f s" % [who, began])
			check(there >= cast.size() - 1, "%s: %d of %d dancers are there" % [who, there, cast.size()])
			if there < cast.size():
				print("INFO late for ", who, ": ", late)
			check(guests >= 8, "%s: %d neighbours came" % [who, guests])
			check(close > 0.25, "%s: nobody walks through anybody (%.2f)" % [who, close])
			var pics := said.filter(func(e: Array) -> bool: return e[0] == "snap")
			if what != "ball":
				check(pics.size() == 1 and pics[0][1].quiet and c.s.album.has(Defs.feast_of[what].moment), "%s: one picture, no card of its own" % who)
			check(not air.stay, "%s: the sun goes on" % who)
			_act(view, 60)
			for a: Agent in cast:
				check(a.scene == null and a.tool < 0 or a.scene == null and a.plan != "", "%s lets the dancers go" % who)
			check(view.moments.live.is_empty() and view.moments.held, "%s leaves the stage" % who)
			times.append("%s %d+%d" % [what, int(began), int(n * 0.066 - began)])
			view.free()
	print("INFO seconds to gather and to dance: ", ", ".join(times))


# --- a monkey at the controls ------------------------------------------------------------------------------

# --- the shelf and the notes on the board --------------------------------------------------------------

func _suite_shelf() -> void:
	var c := town("mid")
	var sh := c.shelf
	# who asks for what
	c.s.boat = {}
	c.s.orders = [{who = "a", wants = [["jam", 20], ["thread", 15]], pay = 10.0, xp = 1.0}]
	c.shelf.sort_out()
	check(sh.want.get("jam", 0.0) >= 20.0 and sh.why.jam.order == 20.0, "a letter asks for jam")
	c.s.residents[0].wish = {kind = "good", of = "jam", n = 5}
	sh.sort_out()
	check(sh.why.jam.get("wish", 0.0) == 5.0 and sh.reason("jam") == "order", "a wish asks for more jam, the letter counts most")
	for id: String in sh.want:
		var sum := 0.0
		for k: String in sh.why[id]:
			sum += sh.why[id][k]
		check(near(sum, sh.want[id], 0.0001), "the reasons for %s add up" % id)
	# the next toy and the next gate are saved for as soon as they are in sight
	var z := town("late")
	_rich(z)
	z.s.toys = {}
	z.s.stock[Defs.gi("toys")] = 0.0
	z.shelf.sort_out()
	check(z.shelf.why.get("toys", {}).get("toy", 0.0) == 60.0 and z.shelf.asked.has(Defs.gi("toys")), "somebody makes toys for the mouse")
	z.s.ideas = 10.0
	z.shelf.sort_out()
	check(not z.shelf.why.get("toys", {}).has("toy"), "not before there are ideas for it")
	z.s.districts = {}
	z.shelf.sort_out()
	check(z.shelf.why.get("planks", {}).get("gate", 0.0) == 60.0, "planks for the first gate")
	z.s.goal = Defs.goals.size() - 1
	z.s.festyns = 0
	z.shelf.sort_out()
	check(z.shelf.why.get("cakes", {}).get("goal", 0.0) == 60.0, "cakes for the festival")
	# a good that workshops devour piles up all the same, and flows freely afterwards
	for good: String in ["thread", "fluff", "flour", "grain"]:
		var q := town("mid")
		q.s.plans = []
		q.s.orders = []
		q.s.boat = {}
		var g := Defs.gi(good)
		q.s.stock[g] = 0.0
		var need := floorf(q.eco.cap * 0.25)
		q.s.orders = [{who = "a", wants = [[good, need]], pay = 10.0, xp = 1.0, left = 1e9}]
		q.pop.auto_assign()
		q.update_rates()
		check(q.eco.hold[g] >= need + q.eco.cap * Economy.BAND, "%s: %d units belong to the shelf" % [good, need])
		var t := 0.0
		while q.s.stock[g] < need and t < 7200.0:
			q.tick(5.0)
			t += 5.0
			if q.s.orders.is_empty():
				break
		check(q.s.stock[g] >= need, "%s: the shelf is full after %d s (%.1f of %d)" % [good, t, q.s.stock[g], need])
		for r in q.s.residents:
			r.wish = {}
		q.s.orders = []
		q.touch()
		var before: float = q.s.stock[g]
		q.tick(1.0)
		if q.shelf.want.has(good):
			print("INFO %s: already in demand again, %s" % [good, q.shelf.why.get(good)])
			continue
		check(q.eco.hold[g] <= (Shelf.PILE * q.eco.cap if good in City.MATERIALS else 0.0) + 0.001, "%s: nothing is held back any more" % good)
		check(q.s.stock[g] >= 0.0 and before >= 0.0, "%s: never below zero" % good)
	# one big wish is saved up for even if it nearly fills the store, a sum of wishes never takes all of it
	for part: float in [0.90, 0.95, 0.985]:
		var q := town("mid")
		q.s.boat = {}
		q.s.plans = []
		var g := Defs.gi("planks")
		var need := floorf(q.eco.cap * part)
		q.s.orders = [{who = "a", wants = [["planks", need]], pay = 10.0, xp = 1.0, left = 1e9}]
		q.s.stock[g] = need * 0.7
		q.pop.auto_assign()
		q.update_rates()
		var t := 0.0
		while q.s.stock[g] < need and t < 14400.0:
			q.tick(10.0)
			t += 10.0
		check(q.s.stock[g] >= need, "%d of %d planks can be saved up (%.1f after %d s)" % [need, q.eco.cap, q.s.stock[g], t])
	# a good nobody works on gets a pair of paws, with everything it is made of
	var w := town("late")
	w.s.plans = []
	for b in w.s.buildings:
		if b.type in ["spinnery", "fluff_farm"]:
			b.workers.clear()
	for r in w.s.residents:
		if w.by_id.has(r.job) and w.by_id[r.job].type in ["spinnery", "fluff_farm"]:
			r.job = 0
	w.s.stock[Defs.gi("thread")] = 0.0
	w.s.stock[Defs.gi("fluff")] = 0.0
	w.s.orders = [{who = "a", wants = [["thread", 30]], pay = 10.0, xp = 1.0, left = 1e9}]
	w.pop.auto_assign()
	check(w.shelf.asked.has(Defs.gi("thread")) and w.shelf.asked.has(Defs.gi("fluff")), "thread is asked for, and so is the fluff it is spun from")
	for t: String in ["spinnery", "fluff_farm"]:
		check(w.s.buildings.any(func(b: Building) -> bool: return b.type == t and b.workers.size() > 0), "somebody works in the " + t)
	# the player's word is above the shelf: "sell everything" sells everything
	var m := town("mid")
	m.s.orders = [{who = "a", wants = [["scarves", 30]], pay = 10.0, xp = 1.0, left = 1e9}]
	m.update_rates()
	check(m.eco.hold[Defs.gi("scarves")] >= 30.0 and m.eco.keep[Defs.gi("scarves")] * m.eco.cap >= 30.0, "scarves are kept for the letter")
	m.set_mode(Defs.gi("scarves"), 2)
	m.update_rates()
	check(m.eco.hold[Defs.gi("scarves")] == 0.0, "sell everything means everything")
	m.s.orders = []
	for i in 6:
		m.s.orders.append({who = "a", wants = [["planks", 90]], pay = 10.0, xp = 1.0, left = 1e9})
	m.update_rates()
	for g in m.eco.n:
		check(m.eco.hold[g] <= Shelf.MOST * m.eco.cap + 0.001, "the shelf never takes the whole store (%s)" % Defs.goods[g].id)
	_plans()
	_midnight()


func _plans() -> void:
	# room on the board
	var c := town("early")
	while c.s.plans.size() > 0:
		c.shelf.take_down(0)
	c.s.level = 3
	check(not c.shelf.open(), "no board in the first minutes")
	c.s.level = Shelf.FROM
	check(c.shelf.open(), "the board is hung up with bloom %d" % Shelf.FROM)
	for h in 5:
		c.first("town_hall").level = h + 1
		c.refresh()
		check(c.shelf.room() == [1, 1, 2, 2, 3][h], "room for notes with town hall %d" % (h + 1))
	c.first("town_hall").level = 1
	c.refresh()
	var a := c.first("field")
	var b := c.first("market")
	c.s.seeds = 0.0
	check(c.shelf.pin("up", a.id) and not c.shelf.pin("up", a.id), "one note for one thing")
	check(not c.shelf.pin("up", b.id), "a full board takes no more")
	check(not c.shelf.pin("cat", 1) and not c.shelf.pin("up", 99999), "nonsense is not pinned")
	c.shelf.take_down(0)
	c.shelf.take_down(7)
	check(c.s.plans.is_empty(), "a note can be taken down")
	# the work starts by itself, at home and away, and costs the same
	for stage: String in ["early", "mid", "late"]:
		for away: bool in [false, true]:
			var q := town(stage)
			q.s.plans = []
			q.first("town_hall").level = 5
			q.refresh()
			var pick: Building = null
			for x in q.s.buildings:
				if x.phase == Building.Phase.READY and x.def.has("out") and q.can_upgrade(x) in ["", "cost"]:
					# only things the town can make by itself
					var able := q.trade.producible()
					var price := q.cost_of(x.type, x.level + 1)
					if price.keys().all(func(k: String) -> bool: return k == "seeds" or able.has(Defs.gi(k)) and price[k] < q.eco.cap * 0.9):
						pick = x
						break
			if pick == null:
				check(false, "%s: something to upgrade" % stage)
				continue
			var cost := q.cost_of(pick.type, pick.level + 1)
			for g in q.eco.n:
				q.s.stock[g] = 0.0
			q.s.seeds = 0.0
			for k: String in cost:
				if Defs.good_index.has(k):
					q.s.stock[Defs.gi(k)] = 0.0
			var level := pick.level
			check(q.shelf.pin("up", pick.id), "%s: pinned %s" % [stage, pick.type])
			check(q.shelf.state(q.s.plans[0]) in ["cost", "store"] and q.shelf.share(q.s.plans[0]) < 0.01, "%s: nothing is there yet" % stage)
			q.pop.auto_assign()
			q.update_rates()
			var guess := q.shelf.wait(q.s.plans[0])
			if q.shelf.state(q.s.plans[0]) == "store":
				continue
			if away:
				var rep := q.catch_up(q.now + 8.0 * 3600.0)
				check(rep.journal.any(func(e: Array) -> bool: return e[0] == "plan_go"), "%s: the report tells about the note" % stage)
				check(q.s.plans.is_empty() and (pick.level > level or pick.phase == Building.Phase.UPGRADING), "%s away: the work on %s has begun (guess %d s)" % [stage, pick.type, guess])
				check(near(q.s.stat("plans"), 1.0, 0.001), "%s away: counted once" % stage)
			else:
				var heard := []
				q.happened.connect(func(kind: String, d: Dictionary) -> void:
					if kind in ["plan", "plan_go", "upgrading"]:
						heard.append(kind))
				var t := 0.0
				while q.s.plans.size() > 0 and t < 4.0 * 3600.0:
					q.tick(2.0)
					t += 2.0
				check(q.s.plans.is_empty() and pick.phase == Building.Phase.UPGRADING, "%s: %s started by itself after %d s (guess %d)" % [stage, pick.type, t, guess])
				check(heard.count("upgrading") == 1 and heard.count("plan_go") == 1 and heard.count("plan") == 0, "%s: one start, one message %s" % [stage, heard])
				if guess < INF and guess > 60.0:
					check(t < guess * 2.0 + 60.0, "%s: the promise of %d s was honest (%d s)" % [stage, guess, t])
	# bought by hand
	var h := town("mid")
	h.s.plans = []
	_fill(h)
	h.s.seeds = 0.0
	var x: Building = null
	for y in h.s.buildings:
		if h.can_upgrade(y) == "cost":
			x = y
			break
	h.shelf.pin("up", x.id)
	h.s.seeds = 1e9
	check(h.upgrade(x) and h.s.plans.is_empty(), "bought by hand, the note has done its job")
	h.tick(1.0)
	check(x.phase == Building.Phase.UPGRADING and h.s.stat("plans") == 0.0, "no second level behind the player's back")
	# a building that is gone
	x = h.first("bakery")
	h.s.seeds = 0.0
	h.shelf.pin("up", x.id)
	if h.s.plans.size() > 0:
		h.remove(x)
		h.tick(1.0)
		check(h.s.plans.is_empty(), "no building, no note")
	# a plot: the pinned spot, or the nearest free one when something stands there by now
	for blocked: bool in [false, true]:
		var p := town("early")
		p.s.plans = []
		p.s.level = 9
		p.refresh()
		p.s.seeds = 0.0
		var spot := p.grid.find_spot(3, Vector2i(48, 72), "", 0)
		check(p.shelf.pin("build", "tailor", spot, 2), "a plot for the tailor")
		if blocked:
			_put_decor(p, spot + Vector2i(1, 1))
		p.tick(1.0)
		check(p.first("tailor") == null and p.s.plans.size() == 1, "the plot waits")
		_fill(p)
		p.tick(1.0)
		var t: Building = null
		for b_ in p.s.buildings:
			if b_.type == "tailor":
				t = b_
		if check(t != null and p.s.plans.is_empty(), "the tailor is being built"):
			check(t.rot == 2 and (t.pos == spot) != blocked, "on the right spot (blocked %s, %s %s)" % [blocked, t.pos, spot])
			check(Vector2(t.pos).distance_to(Vector2(spot)) < 8.0, "and not far away")
		check(_grid_ok(p), "the ground belongs to one thing only")
	# a plot stays when the player builds the same thing elsewhere, and goes when it is built on it
	var e := town("early")
	e.s.plans = []
	e.s.level = 12
	e.refresh()
	e.s.seeds = 0.0
	var at := e.grid.find_spot(2, Vector2i(48, 72), "", 0)
	e.shelf.pin("build", "acorn_house", at)
	_fill(e)
	var other := e.grid.find_spot(2, Vector2i(40, 60), "", 0)
	if other != at and e.build("acorn_house", other, 0) != null:
		check(e.s.plans.size() == 1, "the marked plot stays")
	# regions are opened by the player, the town only says when
	var r := town("early")
	r.s.plans = []
	r.s.level = 30
	r.s.seeds = 0.0
	r.refresh()
	var news := []
	r.happened.connect(func(kind: String, _d: Dictionary) -> void: news.append(kind))
	check(r.can_unlock("grzadka") == "cost" and r.shelf.pin("region", "grzadka"), "saving up for new land")
	_fill(r)
	for i in 30:
		r.tick(1.0)
	check(news.count("plan_ready") == 1 and not r.s.regions.has("grzadka") and r.s.plans.size() == 1, "told once, opened by nobody but the player")
	check(r.unlock_region("grzadka") and r.s.plans.is_empty(), "opened: the note is gone")
	check(not r.shelf.pin("region", "grzadka"), "nothing to save for in an open region")
	# written down and read again
	var k := town("mid")
	k.s.plans = []
	k.s.seeds = 0.0
	k.first("town_hall").level = 5
	k.refresh()
	k.shelf.pin("up", k.first("mill").id)
	k.shelf.pin("build", "theatre", Vector2i(50, 71), 3)
	k.shelf.pin("region", "skalniak")
	var z := copy(k)
	check(z.s.plans.size() == k.s.plans.size() and str(z.s.plans) == str(k.s.plans), "notes survive a save: %s" % str(z.s.plans))
	for p: Dictionary in z.s.plans:
		check(z.shelf.state(p) == k.shelf.state(k.s.plans[k.shelf.find(p.kind, p.what)]) and z.shelf.cost(p).size() > 0, "%s means the same after loading" % p.kind)
	check(z.shelf.find("build", "theatre") < 0 or z.s.plans[z.shelf.find("build", "theatre")].pos is Vector2i, "the plot is still a place")
	# old saves know nothing about a board
	var old := k.s.to_dict()
	old.erase("plans")
	check(City.new(CityState.from_dict(old)).s.plans.is_empty(), "an old save starts with an empty board")


func _put_decor(c: City, at: Vector2i) -> void:
	var id: String = Defs.decor.filter(func(d: Dictionary) -> bool: return int(d.size) == 1 and not d.has("guest") and not d.has("feast"))[0].id
	c.s.decor.append({id = 90001, type = id, pos = at, rot = 0})
	c.grid.rebuild()


## Hours before midnight belong to yesterday, hours after it to today.
func _midnight() -> void:
	var day := floorf(T0 / 86400.0) * 86400.0
	var made := {}
	for order: int in 2:
		var c := _feast_town("spring")
		c.s.created = day
		var start := day + 86400.0 - 4.0 * 3600.0
		c.set_now(start)
		c.s.last_seen = start
		for g in c.eco.n:
			c.s.stock[g] = 0.0
		check(c.season == "spring", "it is spring in the evening")
		var rep := c.catch_up(start + (8.0 if order == 0 else 3.9) * 3600.0)
		check(c.season == ("summer" if order == 0 else "spring"), "summer begins at midnight only")
		check(near(rep.counted, (8.0 if order == 0 else 3.9) * 3600.0, 0.0001), "all hours count")
		made[order] = rep
	check(made[0].seeds > made[1].seeds * 1.6, "the hours after midnight earn as well")


# --- the great works --------------------------------------------------------------------------------------

## A rich town in which everything is open and none of the works stands yet.
func _works_town(level := 26) -> City:
	var c := town("late")
	c.s.level = level
	for t: String in Works.ALL:
		for b in c.s.buildings.duplicate():
			if b.type == t:
				c.s.buildings.erase(b)
				c.grid.unmark(b.rect())
	c.s.works = {}
	c.s.balloon = {}
	c.s.flags.erase("postcard")
	_rich(c)
	c.touch()
	c.tick(0.5)
	return c


func _rich(c: City) -> void:
	c.s.seeds = 1e10
	c.s.acorns = 500
	c.s.ideas = 9000.0
	for g in c.eco.n:
		c.s.stock[g] = 5000.0


## Puts the next stage of a work into the town, false if something stands in the way.
func _raise(c: City, type: String) -> bool:
	_rich(c)
	for b in c.s.buildings:
		if b.type == type:
			if not c.upgrade(b):
				print("INFO upgrade of %s refused: %s" % [type, c.can_upgrade(b)])
				return false
			_finish(c, b)
			c.tick(0.5)
			return true
	var n := int(Defs.building[type].size)
	var only := Defs.spot(type)
	var at := Vector2i(int(only[0]), int(only[1])) if not only.is_empty() else c.grid.find_spot(n, Vector2i(48, 70), "", 1, 60)
	var b := c.build(type, at, 0)
	if b == null:
		print("INFO %s refused: %s at %s" % [type, c.can_build(type), at])
		return false
	_finish(c, b)
	c.tick(0.5)
	return true


func _suite_works() -> void:
	_works_data()
	_works_growth()
	_carousel()
	_sky()
	_railway()
	_balloon()


func _works_data() -> void:
	var icons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	var text := func(k: String) -> void: check(Loc.has(k), "a text for " + k)
	for t: String in Works.ALL:
		var d: Dictionary = Defs.building[t]
		check(d.cat == "work" and Defs.max_level(t) == 3 and d.steps.size() == 3 and d.cost == d.steps[0] and d.times.size() == 3 and d.at.size() == 3 and int(d.limits[0][0]) == int(d.at[0]), "%s has three stages" % t)
		check(d.limits.size() == 1 and int(d.limits[0][1]) == 1 and Defs.specs_for(t).is_empty(), "there is one %s, without a shop sign" % t)
		check(int(d.at[0]) < int(d.at[1]) and int(d.at[1]) < int(d.at[2]) and float(d.times[0]) < float(d.times[1]) and float(d.times[1]) < float(d.times[2]) and float(d.times[2]) <= 8.0 * 3600.0, "%s: every stage takes longer, none longer than a night" % t)
		var last := 0.0
		for k in range(1, 4):
			var price := Defs.cost(t, k)
			for g: String in price:
				check(g in ["seeds", "acorns", "ideas"] or Defs.good_index.has(g), "%s %d is paid with real things (%s)" % [t, k, g])
			check(price.seeds > last * 1.5, "%s %d is a bigger step" % [t, k])
			last = price.seeds
			check(Models.meshes(t).has("t%d" % k) and icons.has("b_%s_%d" % [t, k]), "%s %d can be seen" % [t, k])
			check(Defs.build_time(t, k) == float(d.times[k - 1]) and Defs.tier(t, k) == k and Defs.stage_level(t, k) == int(d.at[k - 1]), "%s %d: numbers of the stage" % [t, k])
			text.call("works.%s.%d" % [t, k])
		for e: String in d.get("gives", {}):
			check(d.gives[e].size() == 3 and d.gives[e][0] < d.gives[e][1] and d.gives[e][1] < d.gives[e][2], "%s gives more and more" % t)
			text.call("fx." + e)
		text.call("b." + t)
		text.call("b.%s.d" % t)
	check(Defs.stars.size() == Works.SKY[2], "twelve constellations")
	for e: Dictionary in Defs.stars:
		text.call("star." + e.id)
		text.call("star.%s.d" % e.id)
		text.call("fx." + e.effect)
		check(e.lines.size() >= 4 and e.lines.all(func(l: Array) -> bool: return int(l[0]) < e.stars.size() and int(l[1]) < e.stars.size() and l[0] != l[1]), "%s can be sewn" % e.id)
		var used := {}
		for l: Array in e.lines:
			used[int(l[0])] = true
			used[int(l[1])] = true
		check(used.size() == e.stars.size(), "%s: no star is left over" % e.id)
		for i in e.stars.size():
			for j in i:
				var gap := Vector2(e.stars[i][0], e.stars[i][1]).distance_to(Vector2(e.stars[j][0], e.stars[j][1]))
				check(gap > 0.09, "%s: a finger can tell star %d from %d (%.2f)" % [e.id, i, j, gap])
	for k: String in Works.CARGO:
		text.call("rail." + k)
		text.call("fx." + Works.CARGO[k][0])
		check(icons.has("v_" + k), "a wagon for " + k)


## Stages open with the bloom of the town, not with the town hall; they pay back like any building.
func _works_growth() -> void:
	for t: String in Works.ALL:
		var d: Dictionary = Defs.building[t]
		var c := _works_town(int(d.at[0]) - 1)
		check(c.can_build(t) == "level", "%s waits for bloom %d" % [t, d.at[0]])
		c.s.level = int(d.at[0])
		check(c.can_build(t) == "", "%s can be begun at bloom %d (%s)" % [t, d.at[0], c.can_build(t)])
		var plain := _sum_bonus(c)
		if not check(_raise(c, t), "%s stands" % t):
			continue
		var b := c.first(t)
		check(c.works.stage(t) == 1 and c.works.built() == 1 and c.works.stages() == 1, "%s: one stage" % t)
		check(c.can_build(t) == "limit", "a second %s is not possible" % t)
		check(c.s.chronicle.any(func(x: Dictionary) -> bool: return x.k == "first" and x.a == [t]), "%s is in the chronicle" % t)
		if int(d.at[1]) > int(d.at[0]):
			c.s.level = int(d.at[1]) - 1
			check(c.can_upgrade(b) == "level" and not c.upgrade(b), "the next stage of %s waits for bloom %d" % [t, d.at[1]])
		c.s.level = int(d.at[2])
		c.s.flags["postcard"] = true
		var hall := c.first("town_hall")
		hall.level = 1
		check(_raise(c, t) and b.level == 2, "%s grows without a bigger town hall" % t)
		if t != "balloon" and t != "observatory":
			check(_sum_bonus(c) > plain, "%s changes something for the whole town" % t)
		check(_raise(c, t) and b.level == 3 and c.can_upgrade(b) == "max", "%s is finished" % t)
		check(c.s.chronicle.filter(func(x: Dictionary) -> bool: return x.k == "stage" and x.a[0] == t).size() == 2, "%s: both stages are in the chronicle" % t)
		check(c.can_spec(b) == false, "%s has no speciality" % t)
		var v := copy(c)
		check(v.works.stage(t) == 3 and near(_sum_bonus(v), _sum_bonus(c), 0.0001), "%s survives a save" % t)
		# taken down again: half of everything, acorns and ideas included
		var back := c.refund_of(b)
		var whole := {}
		for k in range(1, 4):
			var part := Defs.cost(t, k)
			for g: String in part:
				whole[g] = whole.get(g, 0.0) + float(part[g])
		for g: String in whole:
			check(absf(back.get(g, 0.0) - floorf(whole[g] * 0.5)) < 1.0, "%s gives back half of the %s" % [t, g])
		if d.get("fixed", false):
			check(not c.remove(b) and not c.move(b, Vector2i(48, 70), 0) and c.works.stage(t) == 3, "%s stays where it is" % t)
			continue
		for g in c.eco.n:
			c.s.stock[g] = 0.0
		var had := [c.s.seeds, float(c.s.acorns), c.s.ideas]
		check(c.remove(b), "%s can be taken down" % t)
		check(near(c.s.seeds - had[0], back.seeds, 0.001) and near(c.s.acorns - had[1], back.get("acorns", 0.0), 0.001) and near(c.s.ideas - had[2], back.get("ideas", 0.0), 0.001), "%s: the money comes back (%s)" % [t, back])
		for g: String in back:
			if Defs.good_index.has(g):
				check(near(c.s.stock[Defs.gi(g)], minf(back[g], c.eco.cap), 0.001), "%s: %s comes back" % [t, g])
		c.tick(1.0)
		check(c.works.stage(t) == 0 and near(_sum_bonus(c), plain, 0.0001), "%s leaves nothing behind" % t)
		# called off half way: everything comes back
		_rich(c)
		var s0 := c.s.seeds
		var again := c.build(t, c.grid.find_spot(int(d.size), Vector2i(48, 70), "", 1, 60), 0)
		check(again != null and c.s.seeds < s0 and c.works.stage(t) == 0, "%s: a building site is no work yet" % t)
		c.remove(again)
		check(near(c.s.seeds, s0, 0.0001), "%s: called off, nothing lost" % t)


func _sum_bonus(c: City) -> float:
	var v := 0.0
	for k: String in c.bonus:
		if k in ["friends", "idea", "raw", "price", "orders"]:
			v += float(c.bonus[k])
	return v


func _carousel() -> void:
	var c := _works_town()
	check(not c.works.can_ride() and c.works.ride().is_empty() and c.works.pairs().is_empty(), "no carousel, no tickets")
	for k in range(1, 4):
		check(_raise(c, "carousel"), "carousel %d" % k)
		var w := c.works
		c.s.works.ride = 0.0
		check(w.can_ride() and w.news(), "stage %d waits for guests" % k)
		var list := w.pairs()
		check(list.size() == k, "stage %d has room for %d pairs (%d)" % [k, k, list.size()])
		var seen := {}
		for p: Array in list:
			check(not seen.has(p[0]) and not seen.has(p[1]) and p[0] != p[1], "nobody sits on two horses")
			seen[p[0]] = true
			seen[p[1]] = true
			check(c.pop.by_id(p[0]) != null and c.pop.by_id(p[1]) != null and c.pop.by_id(p[0]).kid == 0.0 and c.pop.by_id(p[1]).kid == 0.0, "grown-ups of this town")
			check(p[3] > p[2] and p[3] <= 1.0, "a ride brings them closer (%.2f to %.2f)" % [p[2], p[3]])
			check(p[4] == c.bonds.are(p[0], p[1]), "the ticket knows who is friends already")
		check(w.pairs() == list, "the tickets stay the same")
		var other := false
		for i in 6:
			w.shuffle()
			other = other or w.pairs() != list
		check(other, "other pairs can be asked")
		c.s.works.mix = 0
		var rides := c.s.stat("rides")
		var xp := _total_xp(c)
		var on := w.ride()
		check(on.size() == k and w.riding() == on and not w.can_ride() and w.ride().is_empty(), "the music box is wound up once")
		check(near(w.wait(), Works.REST[k - 1], 0.001), "the next ride needs %d hours" % int(Works.REST[k - 1] / 3600.0))
		c.tick(Works.TURN * 0.5)
		check(w.riding().size() == k and c.s.stat("rides") == rides, "they are still turning")
		c.tick(Works.TURN * 0.6)
		check(w.riding().is_empty() and c.s.stat("rides") == rides + 1.0 and _total_xp(c) > xp, "and get off")
		for p: Array in on:
			var now := 1.0
			if p[4]:
				now = 1.0 if c.s.friends[Bonds.key(p[0], p[1])].best else float(c.s.friends[Bonds.key(p[0], p[1])].p) / c.bonds.best_need()
			elif not c.bonds.are(p[0], p[1]):
				now = c.bonds.close(p[0], p[1])
			check(near(now, p[3], 0.06) or now >= p[3], "the ticket kept its promise (%.2f, promised %.2f)" % [now, p[3]])
		c.advance(w.wait() - 1.0, 1.0)
		check(not w.can_ride(), "one second is missing")
		c.tick(1.5)
		check(w.can_ride(), "the music box is wound up again")
	# strangers in a young town
	var y := town("early")
	y.s.level = 10
	_rich(y)
	y.s.bonds = {}
	y.s.friends = {}
	y.touch()
	y.tick(0.5)
	check(_raise(y, "carousel") and y.works.pairs().size() == 1 and y.works.pairs()[0][2] == 0.0, "strangers may ride too")
	var p: Array = y.works.ride()[0]
	y.tick(30.0)
	check(y.bonds.close(p[0], p[1]) > 0.3, "and are no strangers any more")
	y.s.works.ride = 0.0
	check(Bonds.key(y.works.pairs()[0][0], y.works.pairs()[0][1]) == Bonds.key(p[0], p[1]), "those who know each other best come first")
	y.works.ride()
	y.tick(30.0)
	y.s.works.ride = 0.0
	y.works.ride()
	y.tick(30.0)
	check(y.bonds.are(p[0], p[1]), "after a few rides they are friends")
	# the whole night away: one ride waits, not three
	y.s.last_seen = y.now
	y.s.works.ride = 100.0
	var before := y.s.stat("rides")
	y.catch_up(y.now + 9.0 * 3600.0)
	check(y.works.can_ride() and y.s.stat("rides") == before, "a ride never happens without the player")
	# somebody leaves the town in the middle of a ride, the carousel is torn down in the middle of a ride
	y.works.ride()
	var v := copy(y)
	check(v.works.riding().size() == 1 and near(v.s.works.left, Works.TURN, 0.001), "a ride goes on after loading")
	v.remove(v.first("carousel"))
	v.tick(40.0)
	check(v.works.riding().is_empty() and not v.works.can_ride(), "no carousel, no riders")


func _sky() -> void:
	var c := _works_town()
	var w := c.works
	check(w.tonight() == "" and w.visible() == 0 and w.draw("wheel").is_empty(), "no telescope, no stars")
	_raise(c, "observatory")
	check(w.visible() == 4 and w.tonight() == Defs.stars[0].id and w.news(), "the first night shows the first constellation")
	check(w.draw(Defs.stars[1].id).is_empty(), "one after the other")
	var ideas := c.s.ideas
	var first: Dictionary = Defs.stars[0]
	var bare := c.bon(first.effect)
	var got := w.draw(w.tonight())
	check(got.ideas > 0.0 and near(c.s.ideas, ideas + got.ideas, 0.0001) and w.found().size() == 1, "sewn on, with a present")
	check(w.tonight() == "" and w.draw(Defs.stars[1].id).is_empty(), "one a day")
	c.tick(0.5)
	check(w.patron() == first.id and near(c.bon(first.effect) - bare, w.strength(first.id), 0.0001), "the first one becomes the patron")
	check(near(w.strength(first.id), float(first.value) * 0.6, 0.0001), "through a small telescope it is weaker")
	for day in range(1, 14):
		c.set_now(c.now + 86400.0)
		if w.tonight() != "":
			w.draw(w.tonight())
	check(w.found().size() == 4 and w.next_star() == "", "four can be seen without a globe")
	_raise(c, "observatory")
	check(w.visible() == 8 and w.next_star() == Defs.stars[4].id, "the globe sees farther")
	_raise(c, "observatory")
	var acorns := c.s.acorns
	for day in 20:
		c.set_now(c.now + 86400.0)
		if w.tonight() != "":
			w.draw(w.tonight())
	check(w.found().size() == 12 and w.tonight() == "" and w.next_star() == "", "all twelve")
	check(c.s.acorns > acorns and c.s.stat("stars") == 12.0, "every third one brings an acorn")
	# the patron changes once a day
	c.touch()
	c.tick(0.5)
	var plain := c.bon("raw")
	check(not w.choose("nobody") and not w.choose(w.patron()), "only known constellations")
	check(w.can_choose() and w.choose("kernel"), "another patron")
	c.tick(0.5)
	check(near(c.bon("raw") - plain, w.strength("kernel"), 0.001) and near(w.strength("kernel"), 0.15, 0.0001), "fields grow under the golden kernel")
	check(not w.can_choose() and not w.choose("cat") and w.patron() == "kernel", "tomorrow again")
	c.set_now(c.now + 86400.0)
	check(w.choose("cat"), "a day later")
	c.tick(0.5)
	c.update_mood()
	check(near(c.bon("raw"), plain, 0.0001) and c.bon("mood") >= 7.0, "the cat lifts the mood instead")
	for e: Dictionary in Defs.stars:
		if e.id != w.patron():
			c.set_now(c.now + 86400.0)
			var was := c.bon(e.effect)
			check(w.choose(e.id), "%s watches over the town" % e.id)
			c.tick(0.5)
			check(c.bon(e.effect) > was, "%s does something for %s" % [e.id, e.effect])
	var v := copy(c)
	check(v.works.patron() == w.patron() and v.works.found().size() == 12 and near(v.bon("mid"), c.bon("mid"), 0.0001), "a save remembers the sky")
	c.remove(c.first("observatory"))
	c.tick(0.5)
	check(w.patron() != "" and w.tonight() == "", "without a telescope the map stays, the patron sleeps")


func _railway() -> void:
	var c := _works_town()
	var w := c.works
	var all := c.s.regions.duplicate()
	check(all.size() == 6 and w.reach().is_empty() and w.hubs().is_empty(), "no line without a station")
	c.s.regions = {"polana": true}
	c.touch()
	c.tick(0.5)
	check(_raise(c, "railway"), "the station stands")
	check(c.first("railway").pos == Vector2i(50, 76) and w.reach() == ["polana"] and w.rail_value("goods") == 0.0, "a line to nowhere yet")
	for step: Array in [[["staw"], ["polana", "staw"]], [["staw", "grzadka"], ["grzadka", "polana", "staw"]], [["grzadka", "sad"], ["sad", "grzadka", "polana"]], [["grzadka", "staw", "klosz"], ["grzadka", "polana", "staw"]], [["staw", "skalniak", "klosz", "sad", "grzadka"], ["polana", "staw", "skalniak", "klosz", "sad", "grzadka"]]]:
		c.s.regions = {"polana": true}
		for r: String in step[0]:
			c.s.regions[r] = true
		c.touch()
		c.tick(0.5)
		check(w.reach() == step[1], "open %s: the line goes %s" % [step[0], w.reach()])
		check(near(w.rail_value("goods"), 0.02 * (step[1].size() - 1), 0.0001), "every stop counts")
		check(w.hubs().size() == w.reach().size(), "every stop takes in goods (%d of %d)" % [w.hubs().size(), w.reach().size()])
	check(w.closed(), "the ring is closed")
	for k: String in Works.CARGO:
		w.set_cargo(k)
		c.tick(0.5)
		check(w.cargo() == k and c.bon(Works.CARGO[k][0]) >= w.rail_value(k) and w.rail_value(k) > 0.0, "%s on the wagons" % k)
	w.set_cargo("coal")
	check(w.cargo() == "mail", "nobody here knows coal")
	var b := c.first("railway")
	check(_raise(c, "railway") and c.can_upgrade(b) == "letter" and not c.upgrade(b), "the locomotive waits for a letter")
	check(c.shelf.pin("up", b.id), "the wish can be pinned all the same")
	check(c.shelf.state(c.s.plans[0]) == "letter", "the note says what is missing")
	c.shelf.tick()
	check(b.level == 2 and b.phase == Building.Phase.READY and c.s.plans.size() == 1, "and waits")
	c.s.flags["postcard"] = true
	_rich(c)
	c.shelf.tick()
	check(b.phase == Building.Phase.UPGRADING and c.s.plans.is_empty(), "with the letter the crews start by themselves")
	_finish(c, b)
	c.tick(0.5)
	check(b.level == 3 and near(w.rail_value("mail"), 0.12 * 5.0, 0.0001), "full steam")
	# the way to the next hub gets shorter for somebody
	var far := 0.0
	var close := 0.0
	var hubs := c.hub_doors()
	var less := hubs.filter(func(h: Array) -> bool: return not w.hubs().any(func(x: Array) -> bool: return x[1] == h[1]))
	for x in c.s.buildings:
		if x.def.has("out"):
			far += c.route_cost(x.rect(), x.rot, less)
			close += c.route_cost(x.rect(), x.rot, hubs)
	check(hubs.size() > less.size() and close <= far, "goods reach a hub sooner (%.0f instead of %.0f)" % [close, far])
	# the plot of the station cannot be taken by anything else
	var d := _works_town(15)
	check(d.grid.check(Rect2i(51, 77, 2, 2)) != "" and d.place_decor("flowerbed", Vector2i(52, 78), 0).is_empty(), "nobody builds where the station will stand")
	# the line itself
	var line := Works.line()
	var pts: Array = line.points
	var gap := 0.0
	var bend := 0.0
	for i in pts.size():
		var a := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var e: Array = pts[(i + 1) % pts.size()]
		var q: Array = pts[(i + 2) % pts.size()]
		var f := Vector3(e[0], e[1], e[2])
		var g := Vector3(q[0], q[1], q[2])
		gap = maxf(gap, absf(a.distance_to(f) - float(line.step)))
		bend = maxf(bend, absf(Vector2(f.x - a.x, f.z - a.z).angle_to(Vector2(g.x - f.x, g.z - f.z))) / float(line.step))
	check(gap < 0.06 and bend < 0.40, "the rails are even (gap %.3f, tightest bend %.1f tiles)" % [gap, 1.0 / maxf(bend, 0.001)])


func _balloon() -> void:
	var c := _works_town()
	check(not c.stories.launch(0), "nobody flies without a balloon")
	for k in range(1, 4):
		_raise(c, "balloon")
		for i in 3:
			var ok := c.stories.launch(i)
			check(ok == (i < k), "stage %d, trip %d: %s" % [k, i, ok])
			if ok:
				check(not c.stories.launch(0), "one trip at a time")
				var trips := c.s.stat("balloon")
				c.advance(float(Stories.TRIPS[i].hours) * 3600.0 + 1.0, 1.0)
				check(c.s.balloon.back and c.works.news(), "back again")
				check(not c.stories.launch(0), "first the basket has to be emptied")
				var acorns := c.s.acorns
				var got := c.stories.unload_balloon()
				check(got.acorns == int(Stories.TRIPS[i].acorns) and c.s.acorns >= acorns + got.acorns and c.s.stat("balloon") == trips + 1.0, "with presents")
				check(c.stories.unload_balloon().is_empty(), "once")
	# towns from before the balloon had a pad of its own
	var o := _works_town(24)
	o.s.balloon = {stage = 2, left = 50.0, trip = 1}
	var v := copy(o)
	check(v.works.stage("balloon") == 2 and v.count("balloon") == 1 and not v.s.balloon.has("stage"), "an old balloon gets a place in the town")
	v.advance(60.0, 1.0)
	check(v.s.balloon.back, "and its trip goes on")
	var again := copy(v)
	check(again.count("balloon") == 1, "only once")


# --- what moves on them ---------------------------------------------------------------------------------------

func _roll(view: CityView, sec: float, dt := 0.066) -> void:
	for i in ceili(sec / dt):
		view.world.atmosphere.city_time += dt
		view.works._process(dt)
		view.works.ride._process(dt)
		view.works.rail._process(dt)
		view.works.air._process(dt)
		view.crowd._process(dt)


func _suite_rides() -> void:
	var c := town("late")
	var view := CityView.new()
	add_child(view)
	view.setup(c, 1.0)
	view.moments.held = true
	view.world.atmosphere.running = false
	view.world.atmosphere.time_of_day = 0.45
	view.world.atmosphere.apply()
	c.weather.reset()
	_on_the_carousel(c, view)
	_on_the_rails(c, view)
	_in_the_air(c, view)
	_at_the_globe(c, view)
	view.free()


func _on_the_carousel(c: City, view: CityView) -> void:
	var r := view.works.ride
	var b := c.first("carousel")
	check(is_instance_valid(r.deck) and r.riders.size() > 0 and r.act == CarouselRide.Act.TURN, "a town that is opened finds the carousel turning (%d on it)" % r.riders.size())
	view.rig.fly_to(r.center(), 16.0, -1.0)
	_roll(view, 1.0)
	var seen := {}
	var most := 0
	var sum := 0.0
	var off := 0.0
	var turned := 0.0
	var last := r.angle
	var steps := 0
	var stops := 0
	var was := r.act
	for i in 2700:                         # three minutes of an ordinary day
		_roll(view, 0.066)
		steps += 1
		sum += r.riders.size()
		most = maxi(most, r.riders.filter(func(x: CarouselRide.Rider) -> bool: return x.how == "sit").size())
		turned += fposmod(r.angle - last, TAU)
		last = r.angle
		if r.act != was:
			was = r.act
			stops += int(was == CarouselRide.Act.BOARD)
		var taken := {}
		for x in r.riders:
			seen[x.a.rid] = true
			if x.how == "sit":
				off = maxf(off, absf(Vector2(x.a.pos.x - r.center().x, x.a.pos.z - r.center().z).length() - CarouselRide.R))
				if taken.has(x.k):
					check(false, "two on one horse")
				taken[x.k] = true
	check(most <= CarouselRide.SEATS and off < 0.32, "everybody sits on a saddle (%.2f)" % off)
	check(stops >= 2 and turned > TAU * 6.0, "it turns and stops (%d rounds, %d stops)" % [int(turned / TAU), stops])
	check(sum / steps > 1.6 and seen.size() >= 6, "it is never lonely for long: %.1f on it, %d different ones in three minutes" % [sum / steps, seen.size()])
	print("INFO carousel: %.1f riders on average, %d different ones, %d stops" % [sum / steps, seen.size(), stops])
	# an invitation
	c.s.works.ride = 0.0
	var on := c.works.ride()
	check(on.size() == 3 and r.special(), "three pairs are invited")
	var ids := []
	for p: Array in on:
		ids.append(p[0])
		ids.append(p[1])
	for i in 9:
		c.tick(1.0)
		_roll(view, 1.0)
	var riding := r.riders.filter(func(x: CarouselRide.Rider) -> bool: return x.date > 0 and x.how == "sit").map(func(x: CarouselRide.Rider) -> int: return x.a.rid)
	check(riding.size() == 6 and riding.all(func(id: int) -> bool: return ids.has(id)) and r.riders.size() == 6, "all six sit on the horses after nine seconds (%d)" % riding.size())
	check(r.act == CarouselRide.Act.TURN and r.speed > 0.5, "and turn")
	for p: Array in on:
		var seat := func(id: int) -> int:
			for x in r.riders:
				if x.a.rid == id:
					return x.k
			return -9
		check(absi(seat.call(p[0]) - seat.call(p[1])) == 1, "pairs sit next to each other")
	check(not r.ask(view.crowd.agents[0]), "nobody else hops on")
	for i in 30:
		c.tick(1.0)
		_roll(view, 1.0)
	check(c.works.riding().is_empty() and not r.special() and not r.riders.any(func(x: CarouselRide.Rider) -> bool: return x.date > 0), "they are all off again")
	for id: int in ids:
		var a: Agent = view.crowd.by_rid.get(id)
		check(a != null and (not a.carried.is_valid() or r.riders.any(func(x: CarouselRide.Rider) -> bool: return x.a == a)), "%d walks on" % id)
	# it is moved while people sit on it, then taken away
	c.s.works.ride = 0.0
	c.works.ride()
	_roll(view, 6.0)
	var to := c.grid.find_spot(4, Vector2i(56, 66), "", 1, 60)
	check(to.x >= 0 and c.move(b, to, 1), "it can be moved during a ride")
	_roll(view, 1.0)
	check(r.center().distance_to(Vector3(to.x + 2.0, r.center().y, to.y + 2.0)) < 0.6 and r.riders.all(func(x: CarouselRide.Rider) -> bool: return x.how != "sit" or x.a.pos.distance_to(r.center()) < 3.0), "the riders come along")
	check(c.remove(b), "taken away")
	_roll(view, 1.0)
	check(r.riders.is_empty() and not is_instance_valid(r.deck) and view.crowd.agents.all(func(a: Agent) -> bool: return a.rid == 0 or not a.carried.is_valid()), "nobody hangs in the air")
	c.tick(40.0)
	_roll(view, 2.0)


func _on_the_rails(c: City, view: CityView) -> void:
	var r := view.works.rail
	var k := r._pts.size()
	check(r.stage == 3 and r.cars.size() == 5 and r._ring and r._track.multimesh.instance_count == k and not r._ends.visible and r._halts.multimesh.instance_count == 5, "loco, tender and three wagons on a closed ring")
	var calls := {}
	var pace := 0.0
	var gap := 0.0
	var jump := 0.0
	var before := r.spot()
	var rounds := 0.0
	var u := r.u
	for i in 3400:                         # once around the garden
		r._process(0.066)
		pace = maxf(pace, r.speed)
		jump = maxf(jump, r.spot().distance_to(before))
		before = r.spot()
		rounds += fposmod(r.u - u, k)
		u = r.u
		if r._hold > 0.0 and not r.moving():
			calls[r._names[r._next]] = true
		for j in range(1, r.cars.size()):
			var want: float = r.cars[j - 1].off - r.cars[j].off
			gap = maxf(gap, absf(r.cars[j - 1].node.position.distance_to(r.cars[j].node.position) - want))
		if not (r.along() >= 0.0 and r.along() < 6.0):
			check(false, "lost at %.1f" % r.u)
	check(calls.size() == 6, "it calls at every stop %s" % [calls.keys()])
	check(rounds > k and pace <= RailwayLine.PACE[3] + 0.001 and jump < 0.16, "once around without a jump (%.2f)" % jump)
	check(gap < 0.09, "the wagons stay coupled (%.3f)" % gap)
	# the player gets on and off
	view.rig.fly_to(Vector3(48, 0, 62), 30.0, -1.0)
	r.board()
	check(r.riding and view.rig.seated and view.rig.bounds.is_empty(), "all aboard")
	for i in 300:
		r._process(0.066)
		view.rig._process(0.066)
	check(view.rig.focus.distance_to(r.spot()) < 3.5, "the camera sits on the train (%.1f)" % view.rig.focus.distance_to(r.spot()))
	r.leave()
	check(not r.riding and not view.rig.seated and view.rig.bounds.size() > 0, "and gets off")
	for i in 200:
		view.rig._process(0.066)
	check(view.rig.focus.distance_to(Vector3(48, 0, 62)) < 2.0 and absf(view.rig.dist - 30.0) < 1.0, "back where it was (%s, %.1f)" % [view.rig.focus, view.rig.dist])
	# other goods, other wagons
	for kind: String in ["people", "mail", "goods"]:
		c.works.set_cargo(kind)
		_roll(view, 0.3)
		check(r.cars.size() == 5 and r.cars[2].kind == kind, "%s wagons" % kind)
	# a line that grows from both sides of the station
	var b := c.first("railway")
	for stage in [1, 2, 3]:
		b.level = stage
		for open: Array in [[], ["staw"], ["staw", "grzadka"], ["staw", "skalniak", "grzadka", "sad"]]:
			c.s.regions = {"polana": true}
			for id: String in open:
				c.s.regions[id] = true
			view.works.mark()
			view.works._process(0.066)
			var n := open.size() + 1
			check(r._stops.size() == n and r._halts.multimesh.instance_count == n - 1 and r._ends.multimesh.instance_count == 2 and not r._ring, "stage %d with %d regions: stops and buffers" % [stage, n])
			var low := INF
			var high := -INF
			var been := {}
			for i in 4200:
				r._process(0.066)
				low = minf(low, r.u - r._long * 0.5 / r._step)
				high = maxf(high, r.u + r._long * 0.5 / r._step)
				if not r.moving():
					been[r._next] = true
				if been.size() == n and i > 900:
					break
			check(low >= r._lo - 0.05 and high <= r._hi + 0.05, "stage %d with %d regions: the train stays on the rails (%.1f to %.1f of %.1f to %.1f)" % [stage, n, low, high, r._lo, r._hi])
			check(been.size() == n, "stage %d with %d regions: it calls everywhere (%d)" % [stage, n, been.size()])
	for id: String in Works.RING:
		c.s.regions[id] = true
	view.works.mark()
	view.works._process(0.066)
	check(r._ring, "and closes again")


func _in_the_air(c: City, view: CityView) -> void:
	var a := view.works.air
	var b := c.first("balloon")
	for stage in [1, 2, 3]:
		b.level = stage
		view.works.mark()
		_roll(view, 0.2)
		check(a.act == BalloonFlight.Act.REST and a.crew.is_empty() and a.ship.visible, "stage %d rests on its pad" % stage)
		check(c.stories.launch(stage - 1), "stage %d takes off" % stage)
		_roll(view, 4.0)
		check(a.leaving() and a.crew.size() == (1 if stage == 1 else 2) and a.eye().y > a.center().y + 0.8, "somebody waves from the basket (%.1f above the pad)" % (a.eye().y - a.center().y))
		_roll(view, BalloonFlight.AWAY - 3.0)
		check(a.act == BalloonFlight.Act.GONE and not a.ship.visible and a.crew.all(func(x: Agent) -> bool: return x.hidden), "out of sight")
		c.advance(float(Stories.TRIPS[stage - 1].hours) * 3600.0 + 1.0, 1.0)
		_roll(view, 1.0)
		check(a.act == BalloonFlight.Act.COME and a.ship.visible, "a dot in the sky")
		_roll(view, BalloonFlight.HOME)
		check(a.act == BalloonFlight.Act.BACK and a._gift.visible and a.eye().distance_to(a.center()) < 0.5, "back on the pad with a parcel")
		c.stories.unload_balloon()
		_roll(view, 0.2)
		check(a.act == BalloonFlight.Act.REST and not a._gift.visible and a.crew.is_empty(), "unloaded")
	# a town opened in the middle of a trip
	c.stories.launch(0)
	var v := CityView.new()
	var twin := copy(c)
	add_child(v)
	v.setup(twin, 1.0)
	check(v.works.air.act == BalloonFlight.Act.GONE and not v.works.air.ship.visible, "a balloon on its way is not on the pad")
	v.free()
	check(c.remove(b), "the pad is taken away")
	_roll(view, 0.2)
	check(not is_instance_valid(a.ship) and a.crew.is_empty(), "nobody is left behind")


func _at_the_globe(c: City, view: CityView) -> void:
	var w := view.works
	check(is_instance_valid(w._globe) and w._keeper != null and w._keeper.hidden, "by day nobody stands at the telescope")
	view.world.atmosphere.time_of_day = 0.95
	view.world.atmosphere.apply()
	var turned := 0.0
	var was := w._turn
	for i in 600:
		w._process(0.066)
		turned += absf(w._turn - was)
		was = w._turn
	view.crowd._process(0.066)
	check(not w._keeper.hidden and turned > 1.0, "by night the globe follows the stars (%.1f)" % turned)
	check(w._keeper.pos.distance_to(w._globe.global_position) < 2.6, "somebody looks through it")
	var b := c.first("observatory")
	b.level = 1
	w.mark()
	w._process(0.066)
	check(w._globe == null and w._keeper == null, "the first stage has no globe yet")
	b.level = 2
	w.mark()
	w._process(0.066)
	check(is_instance_valid(w._globe), "the second one has")
	c.remove(b)
	w._process(0.066)
	check(w._globe == null and w._keeper == null, "gone with the building")


# --- somebody presses every button --------------------------------------------------------------------------

# --- districts ------------------------------------------------------------------------------------------

func _suite_districts() -> void:
	_districts_data()
	_districts_points()
	_districts_gates()
	_districts_gain()
	_districts_view()


func _districts_data() -> void:
	Ui.setup()
	var where := {}
	for t: Dictionary in Defs.districts:
		for k: String in t.fits:
			check(Defs.building.has(k) and not where.has(k), "%s suits exactly one character" % k)
			where[k] = t.id
		for k: String in t.decor:
			check(Defs.decor_of.has(k) and not where.has(k), "%s suits exactly one character" % k)
			where[k] = t.id
		check(t.fits.size() * 2 + t.decor.size() >= 12, "%s can be finished" % t.id)
		check(Loc.has("gate." + t.id) and Loc.has("gate.%s.1" % t.id) and Loc.has("gate.%s.s" % t.id) and Loc.has("fx." + t.effect), "%s has its words" % t.id)
		check(Ui.has_icon("sign_" + t.id) and Ui.has_icon("gate_" + t.id), "%s has its pictures" % t.id)
		for k in [1, 2, 3]:
			var m := GateLayer.mesh(t.id, k)
			check(m != null and m.get_aabb().size.x > 2.2 and m.get_aabb().size.x < 3.1 and m.get_aabb().size.z < 3.0, "gate %s %d fits its plot (%s)" % [t.id, k, m.get_aabb().size if m else Vector3.ZERO])
	for d: Dictionary in Defs.buildings:
		check(where.has(d.id) or d.id == "town_hall", d.id + " belongs somewhere")
	for d: Dictionary in Defs.decor:
		check(where.has(d.id), d.id + " belongs somewhere")
	# finished without anything that only guests or feasts can give, inside any region
	for r: Dictionary in Defs.regions:
		for t: Dictionary in Defs.districts:
			var n := 0
			for k: String in t.fits:
				var home: String = Defs.building[k].region
				var spot := Defs.spot(k)
				var there: bool = home == "" or home == r.id
				if spot.size() > 0:
					there = {"harbor": "staw", "railway": "polana"}.get(k, "") == r.id
				n += 2 if there else 0
			for k: String in t.decor:
				n += 1 if not Defs.decor_of[k].has("guest") and not Defs.decor_of[k].has("feast") else 0
			check(n >= 12, "%s can be finished in %s without luck (%d)" % [t.id, r.id, n])
	for i in range(1, Districts.PRICES.size()):
		check(float(Districts.PRICES[i].seeds) > 3.0 * float(Districts.PRICES[i - 1].seeds), "gates get dearer")
	check(Districts.PRICES.size() == Defs.regions.size(), "a price for every region")
	check(Districts.stage_for(0) == 1 and Districts.stage_for(5) == 1 and Districts.stage_for(6) == 2 and Districts.stage_for(11) == 2 and Districts.stage_for(12) == 3, "stages")


## A town without gates, with full stores and with workshops that have grown.
func _bare(stage := "late") -> City:
	var c := town(stage)
	c.s.districts = {}
	for b in c.s.buildings:
		if stage == "late" and b.type in Defs.district_of["craft"].fits:
			b.level = maxi(b.level, 5)
	_rich(c)
	c.touch()
	c.tick(0.5)
	return c


func _districts_points() -> void:
	var c := _bare("mid")
	var d := c.districts
	for r: String in c.s.regions:
		var kinds := {}
		for b in c.s.buildings:
			if b.active() and d.region_of(b) == r:
				kinds[b.type] = maxi(kinds.get(b.type, 0), 2 if b.level >= mini(5, Defs.max_level(b.type)) else 1)
		for e in c.s.decor:
			if c.grid.region_id(e.pos) == r:
				kinds[e.type] = 1
		check(kinds.keys().all(func(k: String) -> bool: return d.have[r].get(k, 0) == kinds[k]) and kinds.size() == d.have[r].size(), "%s knows what stands there" % r)
	var n := d.points("staw", "garden")
	var at := c.grid.find_spot(3, Vector2i(64, 56), "staw", 0)
	check(c.build("field", at, 0) != null, "a field at the pond")
	c.tick(0.5)
	check(d.points("staw", "garden") == n, "a building site does not count yet")
	_finish(c, c.s.buildings[-1])
	c.tick(0.5)
	check(d.points("staw", "garden") == n + 1, "a new kind of building is worth one point")
	at = c.grid.find_spot(3, Vector2i(64, 56), "staw", 0)
	c.s.level = 26
	if c.build("field", at, 0) != null:
		_finish(c, c.s.buildings[-1])
		c.tick(0.5)
	check(d.points("staw", "garden") == n + 1, "a copy is worth nothing")
	c.s.buildings[-1].level = 4
	c.touch()
	c.tick(0.5)
	check(d.points("staw", "garden") == n + 1, "level four is not grown yet")
	c.s.buildings[-1].level = 5
	c.touch()
	c.tick(0.5)
	check(d.points("staw", "garden") == n + 2, "a grown one counts double")
	check(Districts.grown_at("square") == 1 and Districts.grown_at("carousel") == 3 and Districts.grown_at("mill") == 5, "whatever has fewer levels is grown at its last one")
	c.place_decor("tulips", c.grid.find_spot(1, Vector2i(64, 56), "staw", 0), 0)
	c.tick(0.5)
	check(d.points("staw", "garden") == n + 3, "a decoration is worth one")
	c.place_decor("tulips", c.grid.find_spot(1, Vector2i(64, 56), "staw", 0), 0)
	c.tick(0.5)
	check(d.points("staw", "garden") == n + 3, "a second bed of tulips is not")
	check(d.points("staw", "nonsense") == 0 and d.points("nowhere", "craft") == 0, "nonsense is worth nothing")
	for r: String in c.s.regions:
		for t: Dictionary in Defs.districts:
			check(d.points(r, t.id) <= Districts.MOST and d.points(r, t.id) <= d.points(r, d.best(r)), "the best is the best")


func _districts_gates() -> void:
	var c := _bare()
	var d := c.districts
	var spot := c.grid.find_spot(3, Vector2i(48, 70), "polana", 0)
	c.s.level = 10
	check(not d.open() and d.why_not("polana", "craft") == "level" and not d.put("polana", "craft", spot, 0), "too early for gates")
	c.s.level = 26
	c.s.regions.erase("klosz")
	check(d.why_not("klosz", "craft") == "closed" and not d.put("klosz", "craft", spot, 0), "no gate behind the clouds")
	c.s.regions["klosz"] = true
	check(not d.put("grzadka", "craft", spot, 0), "a gate belongs in its own region")
	check(not d.put("polana", "craft", c.first("town_hall").pos, 0) and c.s.districts.is_empty(), "nor on top of the town hall")
	c.s.seeds = 10.0
	check(d.why_not("polana", "craft") == "cost" and not d.put("polana", "craft", spot, 0), "nor for free")
	_rich(c)
	var xp := _total_xp(c)
	var seeds := c.s.seeds
	var price := d.price()
	var acorns := c.s.acorns
	check(d.put("polana", "craft", spot, 0), "the first gate")
	check(near(seeds - c.s.seeds, float(price.seeds), 0.0001) and _total_xp(c) > xp and c.s.stat("gates") == 1.0, "paid for and noticed")
	check(not d.put("polana", "trade", spot, 0), "one gate per region")
	# walking through
	c.tick(0.5)
	var m := c.grid.map
	var lane := Districts.lane(d.at("polana"))
	for z in range(spot.y, spot.y + 3):
		for x in range(spot.x, spot.x + 3):
			var i := m.idx(Vector2i(x, z))
			var free := lane.has(Vector2i(x, z))
			check(c.net.star.is_point_disabled(i) != free, "posts stand in the way, the lane does not")
			check(c.grid.check(Rect2i(x, z, 1, 1)) == "taken", "nothing is built under a gate")
	check(is_equal_approx(c.net.star.get_point_weight_scale(m.idx(lane[1])), PathNet.GATEWAY), "the lane is inviting")
	var walk := c.net.path(m.idx(lane[0]), m.idx(lane[2]))
	check(walk.size() == 3, "straight through the gate")
	check(_grid_ok(c), "the ground remembers the gate")
	check(d.stage("polana") == Districts.stage_for(d.points("polana", "craft")), "its height follows the points")
	if d.stage("polana") == 3:
		check(c.s.acorns == acorns + 7 and d.complete() == 1, "a finished district gives its acorns at once (%d)" % (c.s.acorns - acorns))
	# losing and finding a building again
	var had := c.s.acorns
	var gone := []
	for b in c.s.buildings.duplicate():
		if d.region_of(b) == "polana" and b.type in Defs.district_of["craft"].fits:
			gone.append(b)
			c.s.buildings.erase(b)
	c.touch()
	c.tick(0.5)
	check(d.stage("polana") == 1 and int(d.at("polana").best) == 3 and d.complete() == 1, "without workshops the gate is bare, the honour stays")
	for b: Building in gone:
		c.s.buildings.append(b)
	c.touch()
	c.tick(0.5)
	check(d.stage("polana") == 3 and c.s.acorns == had, "and they are not paid for twice")
	# another character
	seeds = c.s.seeds
	price = d.price("polana")
	check(float(price.seeds) == 30000.0 and d.why_not("polana", "craft") == "same" and not d.turn_into("polana", "craft"), "the same character is not sold again")
	check(d.turn_into("polana", "garden") and near(seeds - c.s.seeds, 30000.0, 0.0001) and d.theme("polana") == "garden", "another character")
	c.tick(0.5)
	check(c.s.acorns == had, "changing does not pay either")
	d.turn_into("polana", "craft")
	c.tick(0.5)
	# moving
	var other := c.grid.find_spot(3, spot + Vector2i(6, 3), "polana", 0)
	check(d.carry("polana", other, 1) and d.at("polana").pos == other and _grid_ok(c), "it can be carried")
	c.tick(0.5)
	check(c.grid.at(spot) == 0 and not c.net.star.is_point_disabled(m.idx(spot + Vector2i(0, 1))), "the old plot is free again")
	check(d.carry("polana", other, 0) and Districts.lane(d.at("polana"))[0] == other + Vector2i(1, 0), "and turned on the spot")
	check(not d.carry("polana", c.first("town_hall").pos, 0) and not d.carry("staw", other, 0), "not into a wall, and only if there is one")
	# saved and loaded
	var e := copy(c)
	e.tick(0.5)
	check(e.s.districts.polana.theme == "craft" and e.s.districts.polana.pos == other and e.districts.score("polana") == d.score("polana") and _grid_ok(e), "a save remembers the gate")
	check(var_to_bytes(CityState.from_dict(c.s.to_dict()).to_dict()) == var_to_bytes(c.s.to_dict()), "and nothing is lost on the way")
	var old := c.s.to_dict()
	old.erase("districts")
	var o := City.new(CityState.from_dict(old))
	o.tick(0.5)
	check(o.s.districts.is_empty() and _grid_ok(o), "saves from before the districts still open")
	# all six
	for r: Dictionary in Defs.regions:
		_rich(c)
		if not c.s.districts.has(r.id):
			var p := c.grid.find_spot(3, Vector2i(int(m.regions[0].cx), int(m.regions[0].cz)), r.id, 0, 60)
			for q in m.regions:
				if q.id == r.id:
					p = c.grid.find_spot(3, Vector2i(int(q.cx), int(q.cz)), r.id, 0)
			check(d.put(r.id, d.best(r.id), p, 0), "a gate in %s" % r.id)
			c.tick(0.5)
	for g in c.eco.n:
		c.s.stock[g] = c.eco.cap * 0.9
	check(c.s.districts.size() == 6 and _healthy(c, "six gates"), "six gates in a healthy town")
	check(c.progress.count_for({kind = "gates"}) == 6.0, "goals can count them")
	var report := c.catch_up(c.s.last_seen + 30000.0)
	check(not report.is_empty() and _healthy(c, "six gates, a night later"), "a night away changes nothing about that")


func _districts_gain() -> void:
	var c := _bare()
	var d := c.districts
	c.weather.reset()
	c.tick(0.5)
	var rate := {}
	for b in c.s.buildings:
		rate[b.id] = c.full_rate(b)
	var learn := c.bon("learn")
	var spot := c.grid.find_spot(3, Vector2i(48, 70), "polana", 0)
	d.put("polana", "craft", spot, 0)
	c.tick(0.01)
	var n := d.score("polana")
	check(n == 12 and near(c.bon("learn"), learn + 0.12, 0.001), "learning gets easier in the whole town")
	var inside := 0
	for b in c.s.buildings:
		var craft: bool = b.type in Defs.district_of["craft"].fits
		var here := d.region_of(b) == "polana"
		check(near(d.help(b), 0.24 if craft and here else 0.0, 0.0001), "%s in %s gets what it should" % [b.type, d.region_of(b)])
		inside += int(craft and here)
	check(inside >= 6, "there are workshops to test with")
	# the very same crew, with and without the gate
	for b in c.s.buildings:
		if b.def.has("out") and d.region_of(b) == "polana" and b.type in Defs.district_of["craft"].fits and b.workers.size() > 0:
			var with := c.full_rate(b)
			var keep := c.s.districts
			c.s.districts = {}
			var without := c.full_rate(b)
			c.s.districts = keep
			check(near(with / without, 1.24, 0.001), "%s works a quarter faster (%.3f)" % [b.type, with / without])
	# quiet places have more beds
	var q := _bare()
	var beds := q.pop.beds()
	var homes := 0
	for b in q.s.buildings:
		if b.def.has("homes") and b.active() and q.districts.region_of(b) == "sad":
			homes += 1
	check(q.districts.put("sad", "quiet", q.grid.find_spot(3, Vector2i(23, 56), "sad", 0), 0), "a quiet orchard")
	q.tick(0.01)
	var k := q.districts.stage("sad")
	check(q.pop.beds() == beds + homes * [0, 1, 2][k - 1], "beds for stage %d: %d homes, %d more" % [k, homes, q.pop.beds() - beds])
	for t: String in Defs.district_of["quiet"].decor:
		var p := q.grid.find_spot(int(Defs.decor_of[t].size), Vector2i(23, 56), "sad", 0)
		q.s.decor.append({id = q.s.next_id, type = t, pos = p, rot = 0})
		q.s.next_id += 1
		q.touch()
		q.tick(0.01)
	k = q.districts.stage("sad")
	check(k >= 2 and q.pop.beds() == beds + homes * [0, 1, 2][k - 1], "decorations bring the beds (stage %d, %d homes, %d more)" % [k, homes, q.pop.beds() - beds])
	# prices, fun and the wheel
	var t := _bare()
	var price := t.eco.price[0]
	t.districts.put("polana", "trade", spot, 0)
	t.tick(0.01)
	check(t.bon("price") > 0.0 and t.eco.price[0] > price, "a market quarter sells for more")
	var f := _bare()
	var joy := 0.0
	for b in f.s.buildings:
		joy += f.fun_of(b) if b.def.has("fun") and b.active() else 0.0
	var boost := f.bon("boost")
	f.districts.put("polana", "play", spot, 0)
	f.tick(0.01)
	var joy2 := 0.0
	for b in f.s.buildings:
		joy2 += f.fun_of(b) if b.def.has("fun") and b.active() else 0.0
	check(joy2 > joy and f.bon("boost") > boost, "a fun quarter is more fun")
	# paint
	var p2 := _bare()
	var cost := p2.districts.paint_cost("polana", "ocean" if Defs.paint_of.has("ocean") else Defs.paints[1].id)
	var id: String = "ocean" if Defs.paint_of.has("ocean") else Defs.paints[1].id
	var seeds := p2.s.seeds
	check(p2.districts.paint("polana", id) and near(seeds - p2.s.seeds, float(cost.seeds), 0.0001), "one colour for everybody, at the sum of the prices")
	check(p2.districts.painted("polana").all(func(b: Building) -> bool: return b.paint == id) and p2.districts.paint_cost("polana", id).seeds == 0.0 and not p2.districts.paint("polana", id), "and nothing more to pay")
	check(p2.s.buildings.any(func(b: Building) -> bool: return b.paint != id), "the neighbours keep their own")


func _districts_view() -> void:
	var c := town("late")
	var view := CityView.new()
	add_child(view)
	view.setup(c, 1.0)
	view.world.atmosphere.running = false
	view.world.atmosphere.time_of_day = 0.45
	view.world.atmosphere.apply()
	c.weather.reset()
	check(c.s.districts.size() == 6 and c.s.districts.keys().all(func(r: String) -> bool: return view.gates.node(r) != null), "every gate is seen")
	for r: String in c.s.districts:
		var g := view.gates.node(r) as MeshInstance3D
		check(g.mesh == GateLayer.mesh(c.districts.theme(r), c.districts.stage(r)), "the gate of %s looks like its stage" % r)
	view.rig.fly_to(view.gates.center("polana"), 16.0, -1.0)
	view.rig._process(0.016)
	var eye := view.rig.cam.unproject_position(view.gates.center("polana") + Vector3(0, 1.4, 0))
	check(view.gates.pick(view.rig.cam, eye) == "polana", "a finger finds it")
	# hamsters use it
	var through := {}
	var stopping := 0
	var lanes := {}
	for r: String in c.s.districts:
		for t in Districts.lane(c.s.districts[r]):
			lanes[c.grid.map.idx(t)] = r
	var posts: Array[Vector2] = []
	for r: String in c.s.districts:
		var g: Dictionary = c.s.districts[r]
		for k in [-1.0, 1.0]:
			posts.append(Vector2(g.pos) + Vector2.ONE * 1.5 + Vector2(k, 0).rotated(-int(g.rot) * PI * 0.5))
	var inside := 0
	var who := {}
	for i in 2400:
		view.world.atmosphere.city_time += 0.066
		view.crowd._process(0.066)
		if i % 3 == 0:
			for a in view.crowd.agents:
				if a.hidden:
					continue
				var tile := Vector2i(floori(a.pos.x), floori(a.pos.z))
				var idx := c.grid.map.idx(tile)
				if lanes.has(idx):
					through[a.rid] = true
				for q: Vector2 in posts:
					if q.distance_to(Vector2(a.pos.x, a.pos.z)) < 0.3:
						inside += 1
						who[a.plan] = who.get(a.plan, 0) + 1
				if a.plan == "gate":
					stopping += 1
	check(through.size() >= 3 and stopping > 0, "%d hamsters came through a gate in three minutes, %d glances at people under one" % [through.size(), stopping])
	print("INFO gates: %d different hamsters, %d moments under a gate, %d steps on posts %s" % [through.size(), stopping, inside, who])
	check(inside < 40, "nobody walks through the posts (%d)" % inside)
	view.free()


# --- the wind-up toys ---------------------------------------------------------------------------------------

func _suite_toys() -> void:
	Ui.setup()
	for part: Callable in [_toys_data, _toys_prices, _toys_chores, _toys_spring, _toys_away, _toys_view]:
		var t := Time.get_ticks_msec()
		part.call()
		print("INFO %s %d ms" % [part.get_method(), Time.get_ticks_msec() - t])


var _late: City                       # built once, copied for every test

func _toy_town(level := 2, only := "") -> City:
	if _late == null:
		_late = town("late")
	var c := copy(_late)
	c.set_now(T0)
	c.s.last_seen = T0
	c.s.finds.clear()
	c.s.orders = []
	for i in 9:
		c.s.orders.append({wait = 1e6})
	c.s.boat = {left = 1e6, crates = [], n = 1}
	c.s.boost_charge = 0.0
	c.s.boost_left = 0.0
	c.s.caravan = {left = 1e6, here = false}
	for b in c.s.buildings:
		if b.type == "toy_shop" and b.phase != Building.Phase.READY:
			_finish(c, b)
		b.ribbon = false
	c.s.toys = {}
	for id: String in Defs.toy_of:
		if only == "" or only == id:
			c.s.toys[id] = {level = level, on = true, turns = float(c.toys.most(id, level)), job = {}, done = 0, day = 1}
	_rich(c)
	c.touch()
	c.tick(0.5)
	return c


func _toys_data() -> void:
	var last := 0
	check(Defs.toys.size() == 6, "six toys")
	for d: Dictionary in Defs.toys:
		check(int(d.level) > last, "%s comes after the one before" % d.id)
		last = int(d.level)
		for k: String in ["", ".d", ".j"]:
			check(Loc.has("toy." + d.id + k), "text toy.%s%s" % [d.id, k])
		check(Ui.has_icon("tin_" + d.id), "a picture of " + d.id)
		check(Models.meshes("toys").has(d.id) and ToyLayer.BEAT.has(d.look.gait) and d.turns.size() == Toys.MOST, "%s has a body and a way of walking" % d.id)
		for k: String in ["a", "b"]:
			check(d.look.has(k) == Models.meshes("toys").has("%s_%s" % [d.id, k]), "%s: joint %s fits the model" % [d.id, k])
		for t: String in d.look.likes:
			check(Defs.building.has(t), "%s likes something that exists: %s" % [d.id, t])
		for g: String in d.cost:
			check(g in ["seeds", "ideas"] or Defs.good_index.has(g), "%s is paid with %s" % [d.id, g])
		for i in range(1, 3):
			check(int(d.turns[i]) >= int(d.turns[i - 1]), d.id + " gets stronger")
	for level: int in [11, 12, 18]:
		var n := Progress.new(town("early")).unlocks_at(level).filter(func(u: Dictionary) -> bool: return u.kind == "toy").size()
		check(n == (0 if level == 11 else 1), "toys are announced at Bloom %d" % level)


func _toys_prices() -> void:
	var c := _toy_town()
	c.s.toys = {}
	var t := c.toys
	c.s.level = 11
	check(not t.open() and t.why_not("mouse") == "level", "nothing before Bloom 12")
	c.s.level = 12
	check(t.open() and t.why_not("mouse") == "" and t.why_not("frog") == "level", "one after another")
	for phase: int in [Building.Phase.BUILDING, Building.Phase.READY]:
		for b in c.s.buildings:
			if b.type == "toy_shop":
				b.phase = phase
		check(t.why_not("mouse") == ("shop" if phase == Building.Phase.BUILDING else ""), "no workshop, no toy")
	c.s.level = 26
	for id: String in Defs.toy_of:
		var last := {}
		for k in 3:
			_rich(c)
			c.s.ideas = 1e6
			var p := t.price(id)
			for g: String in p:
				check(float(p[g]) <= (1e12 if g in ["seeds", "ideas"] else c.eco.cap), "%s %d: %s fits into the store" % [id, k + 1, g])
				if last.has(g):
					check(float(p[g]) > float(last[g]) * 1.3 or float(p[g]) >= c.eco.cap * 0.89, "%s gets dearer: %s" % [id, g])
			last = p
			var before := {}
			for g: String in p:
				before[g] = c.amount(g)
			check(t.wind_up(id), "%s, spring %d" % [id, k + 1])
			for g: String in p:
				if g != "seeds":
					check(near(before[g] - c.amount(g), float(p[g]), 0.001), "%s paid in %s" % [id, g])
			check(t.level(id) == k + 1 and t.on(id) and is_equal_approx(t.turns(id), t.most(id)), "%s is wound up and running" % id)
		check(t.why_not(id) == "max" and not t.wind_up(id), id + " has the strongest spring")
	check(t.owned() == 6 and t.levels() == 18 and c.progress.count_for({kind = "toys"}) == 18.0, "eighteen springs in all")
	check(c.s.chronicle.filter(func(e: Dictionary) -> bool: return e.k == "toy").size() == 6, "the chronicle greets each of them once")
	var x := copy(c)
	check(var_to_bytes(x.s.toys) == var_to_bytes(c.s.toys), "toys are saved")


## Puts one chore in front of a toy, returns true when it is there.
func _chore(c: City, id: String) -> bool:
	match id:
		"mouse":
			c.stories.scatter("gift", 1)
		"frog":
			var n := 0
			for b in c.s.buildings:
				if b.type in ["field", "mill"] and b.active():
					b.ribbon = true
					n += 1
			return n > 1
		"duck":
			c.s.orders[1] = {id = 77, wants = [["buns", 10]], seeds = 5000.0, xp = 5.0, treasure = false, who = 0, wait = 0.0}
		"crab":
			c.s.boat = {left = 0.0, crates = [{of = "jam", n = 40.0, done = false, seeds = 900.0}, {of = "buns", n = 30.0, done = false, seeds = 700.0}], n = 3}
		"bear":
			c.s.boost_charge = 3.0
	return not c.toys.chore(id).is_empty()


func _toys_chores() -> void:
	for id: String in ["mouse", "frog", "duck", "crab", "bear"]:
		var c := _toy_town(2, id)
		var log_ := []
		c.happened.connect(func(k: String, d: Dictionary) -> void:
			if k.begins_with("toy_"):
				log_.append([k, d]))
		check(c.toys.chore(id).is_empty(), id + " has nothing to do at first")
		check(_chore(c, id), id + " sees the chore")
		for i in int(Toys.POLITE) - 2:
			c.tick(1.0)
		check(log_.is_empty(), "%s waits politely %s" % [id, log_])
		for i in 3:
			c.tick(1.0)
		check(log_.size() == 1 and log_[0][0] == "toy_go" and log_[0][1].at is Vector2 and c.toys.busy(id), "%s sets off after %d seconds" % [id, int(Toys.POLITE)])
		var seeds := c.s.seeds
		var turns := c.toys.turns(id)
		for i in int(Toys.WALK) + 2:
			c.tick(1.0)
		check(log_.size() >= 2 and log_[1][0] == "toy_done", "%s does it %s" % [id, log_.map(func(e: Array) -> String: return e[0])])
		match id:
			"mouse":
				check(c.s.finds.is_empty() and c.s.stat("finds") >= 1.0, "the find is picked up")
			"frog":
				check(c.s.seeds > seeds and log_[1][1].seeds > 0.0, "the ribbon is cut and the gift bigger")
			"duck":
				check(c.s.orders[1].get("id", 0) != 77 and c.s.seeds >= seeds + 5000.0, "the letter is on its way")
			"bear":
				check(c.s.boost_left > 0.0 and c.s.boost_charge < 2.1, "the wheel is spinning")
		if id == "crab":
			check(is_equal_approx(c.toys.turns(id), c.toys.most(id)), "loading costs no strength")
			for i in 60:
				c.tick(1.0)
			check(c.s.boat.left > 0.0 and int(c.toys.at(id).done) == 1, "loaded and sent off %s" % [c.s.boat])
		if id == "frog":
			var many := c.s.buildings.filter(func(b: Building) -> bool: return b.ribbon).size()
			for i in 600:
				c.tick(1.0)
			check(many > 0 and c.s.buildings.filter(func(b: Building) -> bool: return b.ribbon).size() == 1, "one ribbon is left for the player")
		check(c.toys.turns(id) <= turns, "%s used some of the spring (%.2f of %.2f)" % [id, c.toys.turns(id), turns])
		check(int(c.toys.at(id).done) >= 1 and c.s.stat("toy_chores") >= 1.0, id + " counts what it has done")
		# the player is quicker
		var q := _toy_town(2, id)
		_chore(q, id)
		var seen := []
		q.happened.connect(func(k: String, _d: Dictionary) -> void: seen.append(k))
		for i in int(Toys.POLITE) + 2:
			q.tick(1.0)
		var full := q.toys.turns(id)
		match id:
			"mouse":
				q.stories.pick_find(q.s.finds[0].id)
			"frog":
				for b in q.s.buildings:
					q.cut_ribbon(b)
			"duck":
				q.trade.fill_order(1)
			"crab":
				q.trade.load_crate(0)
			"bear":
				q.start_boost()
		for i in int(Toys.WALK) + 2:
			q.tick(1.0)
		check(seen.has("toy_miss") and not seen.has("toy_done") and q.toys.turns(id) >= full - 0.001, "%s comes too late and shrugs" % id)
		# at rest
		var r := _toy_town(2, id)
		r.toys.let_run(id, false)
		_chore(r, id)
		seen = []
		r.happened.connect(func(k: String, _d: Dictionary) -> void: seen.append(k))
		for i in 120:
			r.tick(1.0)
		check(not seen.has("toy_go") and not r.toys.chore(id).is_empty(), "%s at rest leaves everything alone" % id)
	# the elephant
	var e := _toy_town(1, "elephant")
	for k in 3:
		e.s.toys["elephant"].level = k + 1
		e.touch()
		e.tick(0.01)
		for b in e.s.buildings:
			if b.def.has("out") and b.workers.size() > 0:
				var with := e.full_rate(b)
				var keep := e.bonus.duplicate()
				e.bonus.erase("water")
				var without := e.full_rate(b)
				e.bonus = keep
				check(near(with / without, 1.0 + Toys.WATER[k] if b.type in Toys.FARM else 1.0, 0.0005), "%s with watering %d: %.3f" % [b.type, k + 1, with / without])
	e.toys.let_run("elephant", false)
	e.tick(0.01)
	check(e.bon("water") == 0.0, "no watering at rest")


func _toys_spring() -> void:
	var c := _toy_town(2, "duck")
	var t := c.toys
	c.s.toys["duck"].turns = 0.0
	var n := t.most("duck")
	check(near(t.wait("duck"), Toys.SPRING / n, 0.001), "the first turn is back after an eighth of eight hours")
	for i in 60:
		c.tick(60.0)
	check(near(t.turns("duck"), 3600.0 / Toys.SPRING * n, 0.001), "an hour winds up its share (%.3f)" % t.turns("duck"))
	for i in 9:
		c.tick(3600.0)
	check(is_equal_approx(t.turns("duck"), n), "never more than full")
	c.s.toys["duck"].turns = 0.4
	_chore(c, "duck")
	for i in 100:
		c.tick(1.0)
	check(c.s.orders[1].get("id", 0) == 77, "without strength it stays where it is")


func _toys_away() -> void:
	for level in [1, 3]:
		var c := _toy_town(level)
		c.stories.scatter("gift", 3)
		c.s.orders = [{wait = 5.0}, {wait = 5.0}, {wait = 5.0}]
		c.s.boat = {left = 60.0, crates = [], n = 1}
		c.s.boost_charge = 3.0
		for g in c.eco.n:
			c.s.stock[g] = c.eco.cap * 0.9
		var full := {}
		for id: String in c.s.toys:
			full[id] = c.toys.turns(id)
		var was := {seeds = c.s.seeds, orders = c.s.stat("orders"), boats = c.s.stat("boats"), boost = c.s.stat("boost")}
		var r := c.catch_up(T0 + 28800.0)
		var did := {}
		for e: Array in r.journal:
			if e[0] == "toy_done" and e[1].key[0] != "k":
				did[e[1].id] = did.get(e[1].id, 0) + 1
			check(e[0] != "toy_go", "nobody is on the way while nobody looks")
		for id: String in did:
			check(int(did[id]) <= full[id] + c.toys.most(id) + 0.01, "%s did not work more than its spring allows (%d)" % [id, did[id]])
			check(int(c.toys.at(id).done) == int(did[id]), "%s counted right" % id)
		check(did.has("duck") and did.has("bear") and c.s.stat("orders") > was.orders and c.s.stat("boost") > was.boost, "letters and the wheel in eight hours of absence %s" % [did])
		check(c.toys.at("duck").job.is_empty(), "nobody is left on the way")
		_sane(c, "toys away")
		print("INFO away with springs %d: %s, boats %d" % [level, did, c.s.stat("boats") - was.boats])
	# without toys the same hours are cut into no more pieces than before
	var x := _toy_town(1)
	x.s.toys = {}
	check(not x.toys.awake(), "nobody awake without toys")


func _toys_view() -> void:
	var c := _toy_town(2)
	var view := CityView.new()
	add_child(view)
	view.setup(c, 0.4)
	view.world.atmosphere.running = false
	view.toys.set_process(false)
	var layer := view.toys
	check(layer.tins.size() == 6, "all six are in the town")
	var m := view.world.map
	var late := 0
	var deep := 0
	var steps := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for round_ in 8:
		var goals := {}
		for id: String in layer.tins:
			if id == "elephant":
				continue
			var b: Building = c.s.buildings[rng.randi() % c.s.buildings.size()]
			goals[id] = b
			c.emit_event("toy_go", {id = id, key = "w", at = b.center()})
		for i in int(Toys.WALK / 0.033):
			layer._process(0.033)
			for id: String in layer.tins:
				var p: Vector3 = layer.where(id)
				steps += 1
				check(p.is_finite(), id + " is somewhere") if not p.is_finite() else null
				if absf(p.y - m.ground(Vector2(p.x, p.z))) > 0.6:
					deep += 1
		for id: String in goals:
			var x: ToyLayer.Tin = layer.tins[id]
			var b: Building = goals[id]
			var door := c.net.star.get_point_position(layer._door(b))
			if Vector2(x.root.position.x, x.root.position.z).distance_to(door) > 1.0:
				late += 1
				print("INFO late: %s to %s, %.1f away, act %d, leg %d of %d, pace %.2f" % [id, b.type, Vector2(x.root.position.x, x.root.position.z).distance_to(door), x.act, x.leg, x.path.size(), x.pace])
			c.emit_event("toy_done", {id = id, key = "w", seeds = 10.0})
			check(x.job == "" and x.act == ToyLayer.Act.WORK, id + " shows what it has done")
		for i in 200:
			layer._process(0.033)
	check(late == 0, "everybody is at the door in time (%d late)" % late)
	check(deep < steps / 200, "nobody flies or digs (%d of %d)" % [deep, steps])
	# strolling, watering, resting
	var been := {}
	for i in 5000:
		layer._process(0.05)
		for id: String in layer.tins:
			if layer.tins[id].act == ToyLayer.Act.IDLE or layer.tins[id].act == ToyLayer.Act.WORK:
				been[id + str(Vector3i(layer.where(id)))] = true
	for id: String in layer.tins:
		var n := been.keys().filter(func(k: String) -> bool: return k.begins_with(id)).size()
		check(n >= 3, "%s strolls about (%d places in four minutes)" % [id, n])
	for id: String in layer.tins:
		c.toys.let_run(id, false)
	for i in 2400:
		layer._process(0.05)
	var bed := layer._ground(layer._bed())
	for id: String in layer.tins:
		check(layer.tins[id].act == ToyLayer.Act.REST and layer.where(id).distance_to(bed) < 3.5, "%s rests by the workshop (%.1f away)" % [id, layer.where(id).distance_to(bed)])
	view.rig.fly_to(layer.where("bear") + Vector3(0, 0.5, 0), 14.0, -1.0)
	view.rig._process(0.016)
	check(layer.pick(view.rig.cam.unproject_position(layer.where("bear") + Vector3(0, 0.7, 0))) != "", "a finger finds a toy")
	check(layer.pick(Vector2(-900, -900)) == "", "and nothing where there is nothing")
	view.free()


# --- goals, dreams, badges and research without end ------------------------------------------------------------

func _suite_goals() -> void:
	Ui.setup()
	_goal_chain()
	_dreams()
	_endless_research()


## Everything the simulation counts, read from its source, so that no goal can ask for something nobody counts.
func _counted() -> Dictionary:
	var out := {}
	var bump := RegEx.create_from_string("bump\\(([^\n]+)")
	var word := RegEx.create_from_string("\"([a-z_]+)\"")
	for f in _files("res://src/sim"):
		for m in bump.search_all(FileAccess.get_file_as_string(f)):
			for w in word.search_all(m.get_string(1)):
				out[w.get_string(1)] = true
	var code := FileAccess.get_file_as_string("res://src/sim/progress.gd")
	code = code.substr(code.find("func count_for"), code.find("func goal_done") - code.find("func count_for"))
	for m in RegEx.create_from_string("\\t\"([a-z]+)\":").search_all(code):
		out[m.get_string(1)] = true
	return out


## Bloom level from which a goal can be met at all.
func _soonest(g: Dictionary) -> int:
	match String(g.kind):
		"have":
			return Defs.next_limit_level(g.of, int(g.n) - 1) if int(g.n) > 1 else Defs.unlock_level(g.of)
		"made":
			return Defs.unlock_level(Defs.maker[g.of].id)
		"level":
			return 1 if g.of == "town_hall" else Defs.unlock_level(g.of)
		"region":
			return int(Defs.region_of[g.of].level)
		"orders":
			return Defs.unlock_level("post")
		"boats":
			return Defs.unlock_level("harbor")
		"research":
			return Defs.unlock_level("library")
		"feasts":
			return maxi(Feasts.FROM, Defs.unlock_level("square"))
		"gates", "district":
			return Districts.FROM
		"stars":
			return int(Defs.building.observatory.at[[0, 3, 8].bsearch(int(g.n), false) - 1 if int(g.n) > 1 else 0])
		"toys":
			return int(Defs.toys[clampi(int(ceilf(g.n / 3.0)) - 1, 0, 5)].level)
		"works":
			var at := []
			for t: String in Works.ALL:
				at.append_array(Defs.building[t].at)
			at.sort()
			return int(at[int(g.n) - 1])
		"balloon":
			return Defs.unlock_level("balloon")
		"festyn":
			return 20
		"plans":
			return Shelf.FROM
	return 1


func _goal_chain() -> void:
	var known := _counted()
	var levels := []
	var top := 1
	for g: Dictionary in Defs.goals:
		check(known.has(g.kind), "somebody counts %s for %s" % [g.kind, g.id])
		check(Loc.has("goal." + g.id), "goal %s has its own words" % g.id)
		check(Ui.has_icon(GameUi.goal_icon(g)), "a picture for goal %s: %s" % [g.id, GameUi.goal_icon(g)])
		var lv := _soonest(g)
		check(lv <= top + 4, "goal %s comes too early: Bloom %d after %d" % [g.id, lv, top])
		top = maxi(top, lv)
		levels.append("%s %d" % [g.id, lv])
	print("INFO goals: ", ", ".join(levels))
	for a: Dictionary in Defs.achievements:
		check(known.has(a.stat), "somebody counts %s for the badge %s" % [a.stat, a.id])
		check(a.steps.size() == 3 and a.steps[0] < a.steps[1] and a.steps[1] < a.steps[2], "three steps for " + a.id)
		check(Loc.has("a.%s.d" % a.id), "the badge %s explains itself" % a.id)
	for t: String in Works.ALL:
		for k in range(1, 3):
			var at := int(Defs.building[t].at[k])
			var hits := Progress.new(town("early")).unlocks_at(at).filter(func(u: Dictionary) -> bool: return u.kind == "stage" and u.id == t and u.n == k + 1)
			check(hits.size() == 1, "stage %d of %s is announced at Bloom %d" % [k + 1, t, at])
	# goals met while a harder one takes its time
	var c := town("mid")
	c.s.ahead = {}
	var p := c.progress
	var list := Defs.goals.filter(func(g: Dictionary) -> bool: return g.id == "decor1")
	c.s.stats = {}
	c.s.decor.clear()
	for b in c.s.buildings:
		if b.type == "town_hall":
			b.level = 2
	c.s.goal = Defs.goals.find(list[0])
	check(p.goal().id != list[0].id or p.goal_done(), "something further down is ready: %s" % p.goal().id)
	var order := []
	while p.goal_done() and order.size() < 40:
		var id: String = p.claim_goal().id
		check(not order.has(id), "%s is handed in once" % id)
		order.append(id)
	check(order.size() > 0 and order.size() < 40 and not order.has(list[0].id), "handed in ahead: %s, still open: %s" % [order, p.goal().id])
	check(p.coming(Progress.AHEAD).all(func(g: Dictionary) -> bool: return not p._met(g)), "so many open ones hold up the rest")
	check(p.goal().id == list[0].id and Defs.goals[c.s.goal].id == list[0].id, "the hard one stays the present goal")
	check(copy(c).s.ahead == c.s.ahead and copy(c).progress.goal().id == p.goal().id, "claims ahead are saved")
	var before := c.s.goal
	for i in 3:
		c.s.decor.append({id = 900 + i, type = "tulips", pos = Vector2i(40 + i, 60), rot = 0})
	check(p.claim_goal().id == list[0].id and c.s.goal > before + 2, "then the chain jumps over everything that is done (%d to %d)" % [before, c.s.goal])
	for i in range(before + 1, c.s.goal):
		check(order.has(Defs.goals[i].id), "%s has been met" % Defs.goals[i].id)
	check(not order.has(Defs.goals[c.s.goal].id) and not c.s.ahead.has(Defs.goals[c.s.goal].id), "nothing is asked twice")
	c.s.goal = 2
	c.s.ahead = {}
	check(p.goal().id == Defs.goals[2].id, "the first goals keep their order")
	# the biggest badges are within reach
	check(Defs.achievements.filter(func(a: Dictionary) -> bool: return a.id == "tinker")[0].steps[2] == Defs.toys.size() * Toys.MOST, "all springs make a tinker")
	check(Defs.achievements.filter(func(a: Dictionary) -> bool: return a.id == "mason")[0].steps[2] == Works.ALL.size() * 3, "all stages make a mason")


## Meets the present goal the way the counters see it.
func _meet(c: City, g: Dictionary) -> void:
	var need := float(g.get("base", 0.0)) + float(g.n)
	match String(g.kind):
		"research":
			c.s.research["fame"] = int(c.s.research.get("fame", 0)) + 1
		"festyn":
			c.s.festyns += 1
		"made":
			c.s.stats["made_" + g.of] = need
		_:
			c.s.stats[g.kind] = need


func _dreams() -> void:
	for stage: String in ["mid", "late"]:
		var c := town(stage)
		_rich(c)
		c.touch()
		c.tick(0.1)
		c.s.goal = Defs.goals.size()
		c.s.dreams = {}
		var last := ""
		var kinds := {}
		var ofs := {}
		for i in 40:
			var p := c.progress
			var g := p.goal()
			if not check(not g.is_empty(), "%s: dream %d" % [stage, i]):
				break
			check(g.kind != last, "%s: %s does not come twice in a row" % [stage, g.kind])
			last = g.kind
			kinds[g.kind] = kinds.get(g.kind, 0) + 1
			if g.has("of"):
				ofs[g.of] = true
			check(not p.goal_done() and p.goal_have(g) == 0.0 and float(g.n) >= 1.0, "%s: %s starts at nothing (%s of %s)" % [stage, g.kind, p.goal_have(g), g.n])
			check(c.pop.by_id(int(g.who)) != null, "somebody dreams it")
			check(float(g.seeds) > 0.0 and float(g.seeds) <= maxf(c.eco.income * 32.0, 5000.0) and int(g.acorns) >= 2 and float(g.xp) > 0.0, "a fair reward %s" % [g])
			check(Ui.has_icon(GameUi.goal_icon(g)), "a picture for " + g.kind)
			for lang: String in ["en", "pl"]:
				Loc.lang = lang
				var t := GameUi.goal_text(g)
				check(t != "" and not t.contains("{") and not t.contains("task."), "words for a dream: " + t)
			var x := copy(c)
			check(var_to_bytes(x.progress.goal()) == var_to_bytes(g), "a dream survives a save")
			_meet(c, g)
			check(p.goal_done(), "%s: %s can be met" % [stage, g.kind])
			var acorns := c.s.acorns
			var got := p.claim_goal()
			check(got.id == g.id and c.s.acorns >= acorns + int(g.acorns) and int(c.s.dreams.n) == i + 1, "%s: dream %d comes true" % [stage, i])
			check(p.claim_goal().is_empty(), "only once")
		check(kinds.size() >= (8 if stage == "mid" else 10), "%s: many kinds of dreams %s" % [stage, kinds])
		print("INFO dreams in the %s town: %s, goods %s" % [stage, kinds, ofs.keys()])
	# a town that can do almost nothing keeps quiet or finds something small
	var e := town("early")
	for b in e.s.buildings.duplicate():
		if b.type != "town_hall":
			e.remove(b)
	e.tick(0.1)
	e.s.goal = Defs.goals.size()
	var g := e.progress.goal()
	check(g.is_empty() or g.kind in ["upgrades", "wishes", "plans"], "no dreams about buildings that are not there: %s" % [g])


func _endless_research() -> void:
	var c := town("late")
	c.s.research = {}
	for branch: String in ["trade", "work", "home", "tech"]:
		var list := Defs.research.filter(func(r: Dictionary) -> bool: return r.branch == branch)
		var r: Dictionary = list[-1]
		check(r.has("grow") and list.size() == 6, "the last page of %s has no end" % branch)
		check(not c.progress.research_open(r), "%s waits for the page before it" % r.id)
		for o: Dictionary in list:
			while c.progress.research_open(o) and not o.has("grow"):
				c.s.seeds = 1e15
				c.s.ideas = 1e12
				if not check(c.progress.do_research(o.id), "%s is learnt" % o.id):
					return
		check(c.progress.research_open(r), "%s is open at last" % r.id)
		var before := {ideas = 0.0, seeds = 0.0}
		for k in 12:
			var p := c.progress.research_cost(r)
			check(p.ideas > before.ideas and p.seeds > before.seeds and p.ideas < before.ideas * 1.8 + 3000.0, "%s %d is dearer than the last (%s)" % [r.id, k + 1, p])
			before = p
			c.touch()
			c.tick(0.01)
			var was := c.bonus.duplicate()
			c.s.ideas = p.ideas
			c.s.seeds = p.seeds
			check(c.progress.do_research(r.id), "%s, step %d" % [r.id, k + 1])
			c.tick(0.01)
			for e: String in (["raw", "mid", "product"] if r.effect == "make" else [r.effect]):
				check(near(c.bon(e) - was.get(e, 0.0), float(r.value), 0.0001), "%s adds %.2f to %s" % [r.id, r.value, e])
		print("INFO %s after 12 steps: %s" % [r.id, c.progress.research_cost(r)])


func _suite_monkey() -> void:
	var rng := RandomNumberGenerator.new()
	for round_ in 3:
		rng.seed = 100 + round_
		var c := town(["early", "mid", "late"][round_])
		var types := Defs.buildings.map(func(d: Dictionary) -> String: return d.id)
		var decos := Defs.decor.map(func(d: Dictionary) -> String: return d.id)
		var hits := {}
		var fine := true
		for i in 1100:
			c.s.seeds += 2000.0 * c.s.level
			var tile := Vector2i(rng.randi_range(0, 95), rng.randi_range(0, 95))
			var b: Building = c.s.buildings[rng.randi() % c.s.buildings.size()]
			var k := rng.randi() % 28
			var done: Variant = null
			var who: Resident = c.s.residents[rng.randi() % c.s.residents.size()] if c.s.residents.size() > 0 else null
			if who == null:
				k = mini(k, 19) if k < 24 else k
			match k:
				0, 1:
					var t: String = types[rng.randi() % types.size()]
					done = c.build(t, c.grid.find_spot(int(Defs.building[t].size), tile, Defs.building[t].region, 0, 8), rng.randi() % 4) != null
				2:
					done = c.upgrade(b)
				3:
					done = c.move(b, tile, rng.randi() % 4) if b.type != "harbor" else false
				4:
					done = c.remove(b) if b.type != "town_hall" and rng.randf() < 0.25 else false
				5:
					done = c.rush(b)
				6:
					done = not c.place_decor(decos[rng.randi() % decos.size()], tile, 0).is_empty()
				7:
					if c.s.decor.size() > 0:
						c.remove_decor(int(c.s.decor[rng.randi() % c.s.decor.size()].id))
						done = true
				8:
					done = c.pave(rng.randi() % (96 * 96), rng.randi() % 3)
				9:
					done = c.unlock_region(Defs.regions[rng.randi() % Defs.regions.size()].id)
				17:
					var list := Defs.specs_for(b.type)
					done = list.size() > 0 and c.choose_spec(b, list[rng.randi() % list.size()].id)
				18:
					done = c.paint(b, Defs.paints[rng.randi() % Defs.paints.size()].id)
				19:
					if not c.guests.here() and rng.randf() < 0.3:
						c.guests.come()
					done = not c.guests.choose(rng.randi() % 3).is_empty()
				24:
					var f := c.feasts
					if rng.randf() < 0.05:
						c.set_now(c.now + 86400.0)
						c.s.last_seen = c.now
					done = f.prepare(rng.randi() % 3) or not f.party().is_empty()
				25:
					var reg: String = Defs.regions[rng.randi() % Defs.regions.size()].id
					var way: String = Defs.districts[rng.randi() % Defs.districts.size()].id
					var plot := c.grid.find_spot(3, tile, reg, 0, 8)
					match rng.randi() % 4:
						0, 1:
							done = c.districts.put(reg, way, plot, rng.randi() % 4) or c.districts.turn_into(reg, way)
						2:
							done = c.districts.carry(reg, plot, rng.randi() % 4)
						3:
							done = c.districts.paint(reg, Defs.paints[rng.randi() % Defs.paints.size()].id)
				27:
					c.s.acorns += rng.randi() % 60
					done = not c.place_decor("statue", c.grid.find_spot(2, tile, "", 0, 8), rng.randi() % 4).is_empty() if rng.randf() < 0.3 else false
					for st in c.statues.all():
						c.statues.pose(int(st.id), Statues.POSES[rng.randi() % 6])
						done = c.statues.gild(int(st.id), rng.randi() % 4) or done
						if who:
							done = c.statues.cast(int(st.id), who.id) or done
						c.statues.next_line(int(st.id))
				26:
					var toy: String = Defs.toys[rng.randi() % Defs.toys.size()].id
					done = c.toys.wind_up(toy)
					if rng.randf() < 0.3:
						c.toys.let_run(toy, rng.randf() < 0.6)
				20:
					var item: String = Defs.wear[rng.randi() % Defs.wear.size()].id
					c.wardrobe.buy(item)
					done = c.wardrobe.put_on(who, item)
				21:
					var pal: Resident = c.s.residents[rng.randi() % c.s.residents.size()]
					if pal != who:
						c.bonds.meet(who.id, pal.id, rng.randf_range(1.0, 900.0), "play")
						done = c.bonds.are(who.id, pal.id) and c.bonds.pair_up(who, pal)
				22:
					for x in c.stories.wishes():
						done = not c.stories.grant(x).is_empty() or done
					for x in c.bonds.kids():
						done = c.bonds.grow_up(x, rng.randi() % 3) or done
				23:
					if rng.randf() < 0.1:
						done = c.coats.come(Defs.coats[rng.randi_range(14, 29)].id) != null
				10:
					c.set_paused(b, rng.randf() < 0.5)
					c.set_prio(b, rng.randi_range(-1, 1))
				11:
					c.set_mode(rng.randi() % c.eco.n, rng.randi() % 3)
				12:
					done = c.start_boost()
				13:
					done = c.cut_ribbon(b) > 0.0
				14:
					done = not c.progress.claim_goal().is_empty()
				15:
					if c.s.residents.size() > 0:
						var r: Resident = c.s.residents[rng.randi() % c.s.residents.size()]
						c.pop.assign(r, b)
				16:
					if i % 6 == 0:
						c.catch_up(c.s.last_seen + rng.randf_range(10.0, 40000.0))
			if done:
				hits[k] = hits.get(k, 0) + 1
			c.tick(rng.randf_range(0.2, 20.0))
			c.set_meta("room", maxf(c.get_meta("room", 0.0), c.eco.cap))
			if i % 40 == 0:
				fine = _healthy(c, "round %d step %d" % [round_, i]) and fine
				if not fine:
					break
		check(fine, "round %d stays healthy" % round_)
		_ways(c, "round %d" % round_)
		var d := c.s.to_dict()
		check(var_to_bytes(CityState.from_dict(d).to_dict()) == var_to_bytes(d), "a well-worn town still saves and loads")
		print("INFO round %d: level %d, %d buildings, %d hamsters, successful moves %s" % [round_, c.s.level, c.s.buildings.size(), c.s.residents.size(), hits])


func _healthy(c: City, tag: String) -> bool:
	var before := bad
	_sane(c, tag)
	check(_grid_ok(c), tag + ": occupied tiles match the buildings")
	var beds := {}
	for r in c.s.residents:
		if r.home != 0:
			check(c.by_id.has(r.home), "%s: %s lives in a house that is gone" % [tag, r.name])
			beds[r.home] = beds.get(r.home, 0) + 1
		if r.job != 0:
			check(c.by_id.has(r.job), "%s: %s works in a place that is gone" % [tag, r.name])
	for b in c.s.buildings:
		check(b.workers.size() <= maxi(b.slots(), 0), "%s: too many workers in %s (%d of %d)" % [tag, b.type, b.workers.size(), b.slots()])
		check(b.left >= 0.0 and b.level >= 1 and b.level <= Defs.max_level(b.type), "%s: %s has odd numbers" % [tag, b.type])
		for id in b.workers:
			var r := c.pop.by_id(id)
			check(r != null and r.job == b.id, "%s: a stranger works in %s" % [tag, b.type])
	return bad == before


# --- texts ---------------------------------------------------------------------------------------------------

func _suite_texts() -> void:
	var text: Dictionary = Loc._text
	var hole := RegEx.create_from_string("\\{(\\d)")
	var glyphs := {}
	for k: String in text:
		var v: Array = text[k]
		check(v.size() == 2 and v[0] != "" and v[1] != "", "both languages for " + k)
		var a := {}
		var b := {}
		for m in hole.search_all(v[0]):
			a[m.get_string(1)] = true
		for m in hole.search_all(v[1]):
			b[m.get_string(1)] = true
		check(a.size() == b.size() and a.has_all(b.keys()), "the same blanks in both languages for " + k)
		for s: String in v:
			for ch in s:
				glyphs[ch] = k
	var font: Font = load("res://assets/fonts/Pestka-Medium.ttf")
	var bold: Font = load("res://assets/fonts/Pestka-Bold.ttf")
	for ch: String in glyphs:
		if ch.unicode_at(0) > 32 and ch not in ["{", "}"]:
			check(font.has_char(ch.unicode_at(0)) and bold.has_char(ch.unicode_at(0)), "letter '%s' (U+%X) from %s is drawn in the typeface" % [ch, ch.unicode_at(0), glyphs[ch]])
	# keys written in the code
	var re := RegEx.create_from_string("Loc\\.[tn]\\(\"([a-z_]+\\.[a-z0-9_.]+)\"")
	var seen := {}
	for f in _files("res://src"):
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			seen[m.get_string(1)] = f.get_file()
	for k: String in seen:
		if not k.ends_with(".") and not k.ends_with("_"):
			check(text.has(k), "%s asks for the missing text %s" % [seen[k], k])
	# everything in the data has a name
	var sets := {"g.": Defs.goods, "b.": Defs.buildings, "d.": Defs.decor, "reg.": Defs.regions, "r.": Defs.research, "h.": Defs.heroes, "trait.": Defs.traits, "a.": Defs.achievements, "goal.": Defs.goals}
	for pre: String in sets:
		var hits := 0
		for d: Dictionary in sets[pre]:
			if text.has(pre + String(d.id)):
				hits += 1
			elif pre != "goal.":
				check(false, "no name for %s%s" % [pre, d.id])
		check(hits > 0, "names under " + pre)
	for id: String in Defs.treasure_ids:
		check(text.has("t." + id), "no name for treasure " + id)
	print("INFO %d texts, %d letters, %d keys used directly in code" % [text.size(), glyphs.size(), seen.size()])


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir + "/" + d))
	return out


# --- monuments ---------------------------------------------------------------------------------------

func _suite_statues() -> void:
	_decor_shelf()
	for part: Callable in [_statues_data, _statues_rules, _statues_old, _statues_view]:
		part.call()


## Whatever can be bought is in the shop, whatever comes next is announced.
func _decor_shelf() -> void:
	var sheet := preload("res://src/ui/sheets/build_sheet.gd")
	var c := _statue_town()
	for lv in range(1, 27):
		c.s.level = lv
		var list: Array = sheet.shelf(c)
		var ids := list.map(func(e: Array) -> String: return e[0].id)
		for d: Dictionary in Defs.decor:
			if c.decor_open(d):
				check(ids.has(d.id), "Bloom %d: %s is in the shop" % [lv, d.id])
		check(ids.size() == {}.merged(list.reduce(func(m: Dictionary, e: Array) -> Dictionary:
			m[e[0].id] = true
			return m, {})).size(), "Bloom %d: nothing twice" % lv)
		var soon := list.filter(func(e: Array) -> bool: return not e[1] and not e[0].has("feast"))
		check(soon.size() == mini(3, Defs.decor.filter(func(d: Dictionary) -> bool: return not d.has("feast") and not d.has("guest") and int(d.level) > lv).size()), "Bloom %d: the next three are announced" % lv)
		check(soon.all(func(e: Array) -> bool: return int(e[0].level) > lv), "Bloom %d: they really come later" % lv)


func _statue_town() -> City:
	if _late == null:
		_late = town("late")
	var c := copy(_late)
	c.set_now(T0)
	for d in c.statues.all():
		c.remove_decor(int(d.id))
	c.s.acorns = 1000
	c.touch()
	c.tick(0.1)
	return c


func _put_statue(c: City) -> Dictionary:
	return c.place_decor("statue", c.grid.find_spot(2, Vector2i(50, 68), "", 0), 1)


func _statues_data() -> void:
	for p: String in Statues.POSES:
		check(StatueLayer.POSE.has(p) and Loc.has("statue.pose." + p), "pose %s can be shown and has a name" % p)
	for p: String in StatueLayer.POSE:
		check(Statues.POSES.has(p), "pose %s can be chosen" % p)
		for g: String in StatueLayer.POSE[p][2]:
			check(Models.meshes("hamster_gear").has(g), "%s holds a real %s" % [p, g])
	for m: String in Statues.METALS:
		check(Loc.has("statue." + m), m + " has a name")
	for t: String in Defs.trait_of:
		check(Loc.has("plaque." + t), "a plaque for the trait " + t)
	check(Statues.PRICE.size() == 3 and Statues.BEAUTY.size() == 3 and Statues.PRIDE.size() == 3, "three metals throughout")
	for i in 2:
		check(Statues.PRICE[i + 1] > Statues.PRICE[i] and Statues.BEAUTY[i + 1] > Statues.BEAUTY[i] and Statues.PRIDE[i + 1] > Statues.PRIDE[i], "the nobler metal costs and gives more")


func _statues_rules() -> void:
	var c := _statue_town()
	var st := c.statues
	check(st.all().is_empty() and c.s.residents.all(func(r: Resident) -> bool: return r.pride == 0.0), "no monument, no pride")
	var beauty := c.beauty()
	check(c.decor_cost("statue").acorns == 25, "the first one costs 25 acorns")
	var a := _put_statue(c)
	check(not a.is_empty() and c.s.acorns == 975 and a.paid == 25, "paid and noted")
	check(near(c.beauty() - beauty, Statues.BEAUTY[0], 0.02), "bronze makes the town prettier")
	c.tick(0.1)
	var r := c.pop.by_id(int(a.who))
	check(r != null and r.kid == 0.0 and st.of(r) == a and a.name == r.name and int(a.look) == r.look(), "somebody grown-up stands there at once")
	check(is_equal_approx(r.pride, Statues.PRIDE[0]), "and is proud of it")
	check(c.decor_cost("statue").acorns == 40, "the second one costs more")
	var b := _put_statue(c)
	check(int(b.who) != int(a.who), "with another hamster on it")
	# metals
	var plain := r.efficiency("") - r.pride
	check(st.price(a, 1) == 45 and st.price(a, 2) == 135 and st.price(a, 0) == 0, "prices of the metals")
	check(not st.gild(int(a.id), 0) and not st.gild(int(a.id), 3), "only real and nobler metals")
	c.s.acorns = 44
	check(not st.gild(int(a.id), 1) and c.s.acorns == 44, "not without acorns")
	c.s.acorns = 300
	var xp := c.s.xp + c.s.level * 1e9
	check(st.gild(int(a.id), 1) and c.s.acorns == 255 and int(a.metal) == 1 and a.paid == 70, "silver")
	check(c.s.xp + c.s.level * 1e9 > xp, "the town grows with it")
	check(st.price(a, 2) == 90 and st.gild(int(a.id), 2) and c.s.acorns == 165 and a.paid == 160, "from silver to gold only the difference")
	check(not st.gild(int(a.id), 1), "never back to silver")
	c.tick(0.1)
	check(near(r.efficiency(""), plain + Statues.PRIDE[2], 0.001), "gold works best")
	# the same hamster twice does not count twice
	check(st.cast(int(b.id), r.id), "one hamster may have two monuments")
	c.tick(0.1)
	check(is_equal_approx(r.pride, Statues.PRIDE[2]), "but the pride is that of the better one")
	# who, pose, words
	var kids := c.s.residents.filter(func(x: Resident) -> bool: return x.kid > 0.0)
	check(kids.size() > 0 and not st.cast(int(b.id), kids[0].id), "little ones do not stand still")
	check(not st.cast(int(b.id), 999999) and not st.pose(int(b.id), "swim") and not st.pose(1, "wave"), "nonsense is refused")
	for p: String in Statues.POSES:
		check(st.pose(int(b.id), p) and b.pose == p, "pose " + p)
	for x in c.s.residents:
		if x.kid > 0.0:
			continue
		check(st.cast(int(b.id), x.id), x.name + " is cast")
		var n := st.lines(b).size()
		var seen := {}
		for i in n:
			var l := st.line(b)
			var t := Loc.t(l[0], l[1])
			check(Loc.has(l[0]) and not t.contains("{") and t.length() < 70, "a readable plaque: " + t)
			seen[l[0]] = true
			st.next_line(int(b.id))
		check(seen.size() == n and int(b.words) == 0, "all the lines come round")
	# clothes are kept as they were on that day
	var w: Resident = c.s.residents.filter(func(x: Resident) -> bool: return x.kid == 0.0 and x.hero == "")[0]
	c.s.wardrobe["crown"] = true
	c.wardrobe.put_on(w, "crown")
	st.cast(int(b.id), w.id)
	check(b.wear.has("crown"), "the crown is cast as well")
	c.wardrobe.put_on(w, "top")
	check(b.wear.has("crown") and not b.wear.has("top"), "and stays when the hamster changes")
	# taking one down
	var had := c.s.acorns
	c.remove_decor(int(a.id))
	c.tick(0.1)
	check(c.s.acorns == had + 80 and r.pride == (Statues.PRIDE[0] if w == r else 0.0), "half of all the acorns come back, the pride is gone")
	# saved and loaded
	var z := copy(c)
	z.tick(0.1)
	var y: Dictionary = z.statues.all()[0]
	check(z.statues.all().size() == 1 and y.name == b.name and y.pose == b.pose and Array(y.wear) == Array(b.wear) and int(y.who) == int(b.who), "a monument survives a save")
	check(z.pop.by_id(int(y.who)).pride > 0.0, "and so does the pride")
	# at work: a proud crew makes more
	var f: Building = null
	for q in c.s.buildings:
		if q.rate > 0.0 and q.workers.size() == 1 or (q.rate > 0.0 and f == null and q.workers.size() > 0):
			f = q
			break
	if check(f != null, "somebody works somewhere"):
		var before := c.full_rate(f)
		var hand := c.pop.by_id(f.workers[0])
		st.cast(int(b.id), hand.id)
		c.tick(0.1)
		check(c.full_rate(f) > before, "the workshop of the honoured one is faster")


func _statues_old() -> void:
	var c := _statue_town()
	var d := _put_statue(c)
	for k: String in d.keys():
		if not (k in ["id", "type", "pos", "rot"]):
			d.erase(k)
	var z := copy(c)
	z.tick(0.1)
	var y: Dictionary = z.statues.all()[0]
	check(y.has("who") and y.has("pose") and int(y.metal) == 0 and z.pop.by_id(int(y.who)) != null, "an old golden hamster gets a face")
	var had := z.s.acorns
	z.remove_decor(int(y.id))
	check(z.s.acorns == had + 12, "and is still worth what it was")
	# an empty town
	var e := City.new(CityState.new())
	e.s.decor.append({id = 5, type = "statue", pos = Vector2i(48, 64), rot = 0})
	e.statues.refresh()
	check(e.statues.line(e.s.decor[0])[0] == "plaque.any", "nobody there, nothing breaks")


func _statues_view() -> void:
	var c := _statue_town()
	var view := CityView.new()
	add_child(view)
	view.setup(c, 0.4)
	view.world.atmosphere.running = false
	var l := view.decor.statues
	var figures := func(n: String) -> int:
		return l._sets[n].multimesh.instance_count if l._sets.has(n) and l._sets[n].visible else 0
	check(figures.call("") == 0, "no figure without a plinth")
	var a := _put_statue(c)
	var b := _put_statue(c)
	check(figures.call("") == 2, "two figures on two plinths")
	c.statues.pose(int(a.id), "music")
	check(figures.call("banjo") == 1, "with a banjo")
	c.statues.pose(int(a.id), "wave")
	check(figures.call("banjo") == 0, "without a banjo")
	c.s.acorns = 500
	c.statues.gild(int(b.id), 2)
	var buf: PackedFloat32Array = l._sets[""].multimesh.buffer
	var metals := [buf[Agent.width - 1], buf[2 * Agent.width - 1]]
	metals.sort()
	check(metals == [0.0, 2.0], "one of bronze, one of gold: %s" % [metals])
	var to := c.grid.find_spot(2, Vector2i(44, 58), "", 0)
	check(c.move_decor(int(b.id), to, 2), "carried elsewhere")
	var found := false
	buf = l._sets[""].multimesh.buffer
	for i in 2:
		found = found or Vector2(buf[i * Agent.width + 3], buf[i * Agent.width + 11]).distance_to(Vector2(to) + Vector2.ONE) < 0.6
	check(found, "the figure moves with its plinth")
	for p: String in Statues.POSES:
		c.statues.pose(int(b.id), p)
	for r in c.s.residents:
		c.statues.cast(int(b.id), r.id)
	check(figures.call("") == 2, "still two")
	# the honoured one drops by now and then
	var who: Resident = c.pop.by_id(int(a.who))
	var ag: Agent = view.crowd.by_rid.get(who.id)
	check(ag != null, "the model walks the streets")
	c.remove_decor(int(a.id))
	c.remove_decor(int(b.id))
	check(figures.call("") == 0, "all gone")
	view.queue_free()
