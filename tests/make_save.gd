extends Node
## Writes a ready-made town as a save file, to try it where no test can run (browser, phone):
##   tools/g.sh test res://tests/make_save.tscn stage=late to=build/towns/late.save


func _ready() -> void:
	var opt := {stage = "late", to = "build/towns/late.save"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var c: City = preload("res://tests/visual/demo_city.gd").make(opt.stage)
	var now := Time.get_unix_time_from_system()
	c.set_now(now)
	c.s.last_seen = now
	var f := SaveFile.new(ProjectSettings.globalize_path("res://" + opt.to))
	var ok := f.write(c.s.to_dict())
	print("INFO ", "saved " if ok else "failed %s " % f.last_error, opt.to, ", ", c.s.residents.size(), " residents, ", c.s.buildings.size(), " buildings")
	get_tree().quit()
