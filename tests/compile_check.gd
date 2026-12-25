extends Node
## Loads every script of the project so parse errors surface in one go.
func _ready() -> void:
	var bad := 0
	for dir: String in ["res://src", "res://tests"]:
		bad += _scan(dir)
	print("COMPILE ", "OK" if bad == 0 else "FAILED %d" % bad)
	get_tree().quit(1 if bad else 0)

func _scan(path: String) -> int:
	var bad := 0
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".gd"):
			var s: Variant = load(path + "/" + f)
			if s == null or not (s as GDScript).can_instantiate():
				print("BAD ", path + "/" + f)
				bad += 1
	for d in DirAccess.get_directories_at(path):
		bad += _scan(path + "/" + d)
	return bad
