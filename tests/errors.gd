class_name ErrorTrap
extends Logger
## Collects everything the engine complains about. The browser version runs a release engine: what is only a line
## in the console here can stop the whole game there, so any complaint makes a test fail.

var list: PackedStringArray = []
var _lock := Mutex.new()


static func set_up() -> ErrorTrap:
	var t := ErrorTrap.new()
	OS.add_logger(t)
	return t


func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
	if type == ERROR_TYPE_WARNING:
		return
	var at := "%s:%d %s" % [file, line, function]
	for t in traces:
		if t.get_frame_count() > 0:
			at = "%s:%d %s" % [t.get_frame_file(0), t.get_frame_line(0), t.get_frame_function(0)]
			break
	_lock.lock()
	list.append("%s (%s)" % [rationale if rationale != "" else code, at])
	_lock.unlock()


func take() -> PackedStringArray:
	_lock.lock()
	var out := list.duplicate()
	list.clear()
	_lock.unlock()
	return out
