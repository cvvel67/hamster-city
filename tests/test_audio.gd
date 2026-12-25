extends Node
## Every sound the code asks for must exist and load. tools/g.sh test res://tests/test_audio.tscn
func _ready() -> void:
	var bad := 0
	var names := {}
	var re := RegEx.create_from_string("(?:Audio\\.play|\\.sound = |Audio\\.tap)\\(?\"?([a-z0-9_]+)\"")
	for f in _files("res://src"):
		var t := FileAccess.get_file_as_string(f)
		for m in re.search_all(t):
			names[m.get_string(1)] = f
	for k: String in Soundscape.WORKS:
		names[Soundscape.WORKS[k]] = "soundscape"
	names["squeak"] = "soundscape"
	for k: String in ToyLayer.VOICE:
		names[ToyLayer.VOICE[k]] = "toys"
	names.erase("v_")
	for g: Dictionary in Defs.guests:
		names["v_" + g.id] = "guests"
	for n: String in names:
		var ok := ResourceLoader.exists(Audio.SFX + n + ".ogg") or ResourceLoader.exists(Audio.SFX + n + "1.ogg")
		if ok:
			var s: AudioStream = load(Audio.SFX + n + ".ogg") if ResourceLoader.exists(Audio.SFX + n + ".ogg") else load(Audio.SFX + n + "1.ogg")
			ok = s != null and s.get_length() > 0.01
		if not ok:
			bad += 1
			print("FAIL missing sound ", n, " wanted by ", names[n])
	for n: String in ["birds", "night", "wind", "water", "murmur", "rain"]:
		if not ResourceLoader.exists(Audio.SFX + "bed_" + n + ".ogg"):
			bad += 1
			print("FAIL missing bed ", n)
	for n: String in ["morning", "market", "night", "winter", "festyn", "carousel"]:
		if not ResourceLoader.exists(Audio.MUSIC + n + ".ogg"):
			bad += 1
			print("FAIL missing track ", n)
	print("AUDIO %d sounds wanted by code, %d missing" % [names.size(), bad])
	get_tree().quit(1 if bad else 0)


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir + "/" + d))
	return out
