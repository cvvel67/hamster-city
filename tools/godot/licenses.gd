extends SceneTree
## Writes the notices of the engine and its libraries: godot --headless --path . -s tools/godot/licenses.gd -- out.txt

func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("Hamster City runs on Godot Engine (https://godotengine.org).\n\n" + Engine.get_license_text() + "\n\n=== Parts of the engine ===\n")
	for c: Dictionary in Engine.get_copyright_info():
		f.store_string("\n" + c.name + "\n")
		for p: Dictionary in c.parts:
			f.store_string("  Files: %s\n  Copyright: %s\n  Licence: %s\n" % [", ".join(PackedStringArray(p.files)), "; ".join(PackedStringArray(p.copyright)), p.license])
	f.store_string("\n=== Licences ===\n")
	var l := Engine.get_license_info()
	for k: String in l:
		f.store_string("\n--- %s ---\n\n%s\n" % [k, l[k]])
	f.close()
	quit()
