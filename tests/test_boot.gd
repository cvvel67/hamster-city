extends Node
func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	var c := City.found("Test", 1.76e9)
	print("found ms ", (Time.get_ticks_usec() - t0) / 1000.0)
	c.s.seeds = 1e5
	c.s.level = 9
	for g in c.eco.n:
		c.s.stock[g] = 100
	for t: String in ["acorn_house", "acorn_house", "field", "twig_hut", "market", "mill", "bakery"]:
		var p := c.grid.find_spot(int(Defs.building[t].size), Vector2i(48, 67))
		var b := c.build(t, p, 0)
		print(t, p, b != null, " ", c.can_build(t))
		c.tick(30)
		c.tick(30)
	t0 = Time.get_ticks_usec()
	for i in 200:
		c.tick(0.5)
	print("tick us ", (Time.get_ticks_usec() - t0) / 200.0, " income ", c.eco.income, " mood ", c.mood, " res ", c.s.residents.size())
	c.s.last_seen = 1.76e9
	t0 = Time.get_ticks_usec()
	var r := c.catch_up(1.76e9 + 9 * 3600)
	print("offline ms ", (Time.get_ticks_usec() - t0) / 1000.0, " solves ", c.eco.solves, " ", r.seeds, " ", r.arrived, " ", r.full)
	for x in c.s.residents:
		print(x.name, " ", x.talent, " ", c.by_id[x.job].type if x.job else "-", " lv", x.level)
	get_tree().quit()
