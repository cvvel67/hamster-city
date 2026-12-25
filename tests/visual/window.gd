extends Node
## The game in a real window, photographed as the player sees it (the other tools draw into a texture).
## godot [--rendering-method gl_compatibility] --resolution 495x1045 res://tests/visual/window.tscn -- out=shots/w.png stage=mid
var opt := {"out": "shots/w.png", "stage": "mid", "t": "3.0", "time": "0.42"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	Game.autosave = false
	Moments.folder = "user://album_test"
	Prefs.path = "user://prefs_test.cfg"
	Audio.muted = true
	var c := DemoCity.make(opt.stage)
	c.s.flags["wound"] = true
	Game.adopt(c)
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://src/main/main.tscn")
	await get_tree().create_timer(1.0).timeout
	var main := get_tree().current_scene
	main.view.world.atmosphere.running = false
	main.view.world.atmosphere.time_of_day = float(opt.time)
	await get_tree().create_timer(float(opt.t)).timeout
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + opt.out))
	print("SHOT ", opt.out, "  fps ", Engine.get_frames_per_second(), "  method ", RenderingServer.get_current_rendering_method())
	get_tree().quit()
