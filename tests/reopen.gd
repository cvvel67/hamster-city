extends Node
## Closing, reopening, long absence and a crash, each in a process of its own with the real main scene.
## tools/g.sh reopen      runs: found -> again -> away -> crash (killed from outside) -> after
const FILE := "user://test_reopen.save"
const NOTE := "user://test_reopen.txt"
var main: Node
var bad := 0


func _ready() -> void:
	Prefs.path = "user://prefs_test.cfg"
	Prefs.data.lang = "pl"
	Prefs.data.quality = 0
	Loc.set_lang("pl")
	Audio.muted = true
	Game.file = SaveFile.new(FILE)
	call_deferred("_run", OS.get_cmdline_user_args()[0])


func check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1


func note(d: Dictionary) -> void:
	var f := FileAccess.open(NOTE, FileAccess.WRITE)
	f.store_string(var_to_str(d))
	f.close()


func noted() -> Dictionary:
	return str_to_var(FileAccess.get_file_as_string(NOTE))


func facts() -> Dictionary:
	var s := Game.city.s
	return {name = s.name, seeds = s.seeds, houses = s.buildings.size(), people = s.residents.size(), clock = s.clock, level = s.level, decor = s.decor.size()}


func _run(phase: String) -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	if phase == "found":
		for e: String in ["", ".tmp", ".bak", ".broken", ".old"]:
			if FileAccess.file_exists(FILE + e):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE + e))
	if phase == "away":
		var d := Game.file.read()
		d.last_seen -= 5 * 3600.0
		Game.file.write(d)
	var t := Time.get_ticks_msec()
	get_tree().change_scene_to_file("res://src/main/main.tscn")
	while main == null or main.get("ui") == null or main.ui == null or main.ui.guide == null:
		await get_tree().process_frame
		main = get_tree().current_scene
	print("INFO start to town %d ms" % (Time.get_ticks_msec() - t))
	await get_tree().create_timer(1.2).timeout
	var c := Game.city
	match phase:
		"found":
			check(c.s.buildings.size() == 1 and main.ui.modal != null, "a new player gets a town hall and a greeting")
			c.wind_clock()
			c.s.name = "Wracajewo"
			c.s.seeds = 3000
			c.s.stock[Defs.gi("twigs")] = 60
			for type: String in ["acorn_house", "field", "market"]:
				var p := c.grid.find_spot(int(Defs.building[type].size), Vector2i(48, 67))
				c.build(type, p, 0)
				await get_tree().create_timer(0.2).timeout
			c.place_decor("fence", c.grid.find_spot(1, Vector2i(47, 70)), 0)
			await get_tree().create_timer(3.0).timeout
			note(facts())
			# the same message the window button and the phone send
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().quit()
		"again":
			var was := noted()
			var now := facts()
			for k: String in ["name", "houses", "decor", "level"]:
				check(now[k] == was[k], "%s is the same after reopening (%s)" % [k, now[k]])
			check(now.people >= was.people and now.clock >= was.clock and now.seeds >= was.seeds * 0.98, "nothing went backwards")
			check(main.ui.modal == null, "no report after a short break")
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
			get_tree().quit()
		"away":
			check(c.s.clock > noted().clock + 4.5 * 3600.0, "five hours have passed in town")
			check(main.ui.modal != null, "the player is greeted with a report")
			c.s.seeds = 77777.0
			c.place_decor("fence", c.grid.find_spot(1, Vector2i(50, 70)), 0)
			await get_tree().create_timer(2.2).timeout      # purchases are written within a moment
			note(facts())
			get_tree().quit()                                  # no goodbye this time
		"crash":
			c.s.seeds = 99999.0
			c.place_decor("fence", c.grid.find_spot(1, Vector2i(45, 70)), 0)
			await get_tree().create_timer(2.0).timeout
			note(facts())
			print("READY TO BE KILLED")
			await get_tree().create_timer(30.0).timeout
			check(false, "should have been killed")
		"after":
			var was := noted()
			check(c.s.name == "Wracajewo" and c.s.decor.size() == was.decor, "after a crash the last purchase is still there (%d / %d)" % [c.s.decor.size(), was.decor])
			check(c.s.seeds > 90000.0, "and so is the money")
			for e: String in ["", ".tmp", ".bak", ".broken", ".old"]:
				if FileAccess.file_exists(FILE + e):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE + e))
			get_tree().quit()
	print("DONE ", phase, " failed ", bad)
