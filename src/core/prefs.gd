extends Node
## Autoload `Prefs`: player settings kept apart from the town, so a new town keeps the volume.

signal changed(key: String)

const PATH := "user://prefs.cfg"
const DEFAULTS := {lang = "", music = 0.7, sound = 0.9, ambient = 0.8, haptics = true, quality = -1, fps = 60, clock_mode = 0, bubbles = true, hud_goods = true, drop = 0}

var data := DEFAULTS.duplicate()
var path := PATH


func _enter_tree() -> void:
	load_file()


func load_file() -> void:
	var f := ConfigFile.new()
	if f.load(path) == OK:
		for k: String in DEFAULTS:
			var v: Variant = f.get_value("prefs", k, DEFAULTS[k])
			if typeof(v) == typeof(DEFAULTS[k]) or (v is float and DEFAULTS[k] is int) or (v is int and DEFAULTS[k] is float):
				data[k] = v
	if data.lang == "":
		data.lang = "pl" if OS.get_locale_language() == "pl" else "en"
	Loc.set_lang(data.lang)


func at(k: String) -> Variant:
	return data[k]


func put(k: String, v: Variant) -> void:
	if data[k] == v:
		return
	data[k] = v
	if k == "quality":
		data.drop = 0
	var f := ConfigFile.new()
	for key: String in data:
		f.set_value("prefs", key, data[key])
	f.save(path)
	if k == "lang":
		Loc.set_lang(v)
	changed.emit(k)


## 0 light, 1 balanced, 2 full. The automatic choice looks at the kind of device; `drop` is what the
## game has taken back since because the pictures came too slowly.
func quality() -> int:
	var q := int(data.quality)
	return q if q >= 0 else maxi(_guess() - int(data.drop), 0)


func _guess() -> int:
	if OS.has_feature("mobile"):
		var mem: int = OS.get_memory_info().get("physical", 0)
		return 0 if mem > 0 and mem < 3_500_000_000 else (1 if mem < 7_500_000_000 else 2)
	if OS.has_feature("web"):
		if OS.has_feature("web_android") or OS.has_feature("web_ios"):
			return 1
		var chip := RenderingServer.get_video_adapter_name().to_lower()
		for strong: String in ["nvidia", "geforce", "radeon rx", "apple m"]:
			if strong in chip:
				return 2
		return 1
	return 2
