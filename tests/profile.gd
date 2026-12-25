extends Node
## Where the simulation spends its time. tools/g.sh test res://tests/profile.tscn
func _ready() -> void:
	Game.autosave = false
	for stage: String in ["early", "mid", "late"]:
		var c := DemoCity.make(stage)
		c.s.last_seen = 1.8e9
		c.set_now(1.8e9)
		var row := [stage]
		for e: Array in [["refresh", func() -> void: c.touch(); c.refresh()], ["logistics", c._logistics], ["neighbours", c._neighbours], ["mood", c.update_mood], ["rates", c.update_rates], ["assign", c.pop.auto_assign], ["solve", c.eco.solve], ["tick", c.tick.bind(0.25)]]:
			var k := 5
			var t := Time.get_ticks_usec()
			for i in k:
				(e[1] as Callable).call()
			row.append("%s %.2f" % [e[0], (Time.get_ticks_usec() - t) / 1000.0 / k])
		var solves := c.eco.solves
		var t := Time.get_ticks_usec()
		c.catch_up(1.8e9 + 8 * 3600.0)
		row.append("away8h %.0f (%d solves)" % [(Time.get_ticks_usec() - t) / 1000.0, c.eco.solves - solves])
		print("  ".join(row))
	get_tree().quit()
