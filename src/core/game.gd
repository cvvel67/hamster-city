extends Node
## Autoload `Game`: the running session. Owns the City, drives its clock, saves it and brings it back.

signal ready_to_play(report: Dictionary)
signal returned(report: Dictionary)
signal saved

const PATH := "user://town.save"
const STEP := 0.25                   # the simulation is stepped four times a second
const AUTOSAVE := 20.0
const SOON := 1.5                    # purchases reach the disk within a moment
const REPORT_AFTER := 300.0          # shorter breaks are caught up quietly
const JUMP := 20.0                   # wall clock ran ahead of play time by this much: the device slept
const URGENT := ["placed", "upgrading", "moved", "removed", "region", "research", "goal", "achievement", "daily_done", "festyn", "order_done", "crate", "sail", "caravan_sale", "found", "granted", "balloon", "boost", "hero", "set", "ribbon", "level", "decor", "decor_moved", "decor_removed", "paved", "jobs", "wish", "wound", "treasure", "spec", "painted", "guest", "guest_talk", "feast_work", "feast_step", "feast", "ride", "ride_over", "star", "patron", "cargo", "plan", "gate", "gate_grows"]

var city: City
var file := SaveFile.new(PATH)
var running := false
var speed := 1.0                     # only tests and the capture tool change this
var autosave := true
var _acc := 0.0
var _save_in := AUTOSAVE
var _wall := 0.0
var _paused_at := 0.0
var _page: JavaScriptObject          # keeps the browser callback alive


func _ready() -> void:
	if OS.has_feature("web"):
		# a browser tab goes to sleep or disappears without a word
		_page = JavaScriptBridge.create_callback(_page_left)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _page)
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _page)


func _page_left(_e: Array) -> void:
	if running and save():
		JavaScriptBridge.force_fs_sync()


func unix() -> float:
	return Time.get_unix_time_from_system()


func has_town() -> bool:
	return file.exists()


## Loads the saved town (or founds a new one) and settles everything that happened meanwhile.
func start(new_name := "") -> Dictionary:
	var d := file.read()
	var report := {}
	if d.is_empty():
		city = City.found(new_name if new_name != "" else Loc.t("town.default"), unix())
	else:
		city = City.new(CityState.from_dict(d))
		report = city.catch_up(unix())
	_begin()
	if report.get("gap", 0.0) < REPORT_AFTER:
		report = {}
	ready_to_play.emit(report)
	return report


## Uses an already prepared town (demo, tests).
func adopt(c: City) -> void:
	city = c
	_begin()


func _begin() -> void:
	city.happened.connect(_on_event)
	_wall = unix()
	_acc = 0.0
	running = true
	save()


func new_town(new_name: String) -> void:
	running = false
	file.retire()
	city = City.found(new_name, unix())
	_begin()


func save() -> bool:
	if city == null or not autosave:
		return false
	_save_in = AUTOSAVE
	city.s.last_seen = unix()
	city.s.rng_state = city.rng.state
	var ok := file.write(city.s.to_dict())
	if ok:
		saved.emit()
	return ok


func save_soon() -> void:
	_save_in = minf(_save_in, SOON)


func _on_event(kind: String, _d: Dictionary) -> void:
	if kind in URGENT:
		save_soon()


func _process(dt: float) -> void:
	if not running:
		return
	_acc += dt * speed
	if _acc >= STEP:
		city.tick(_acc)
		_acc = 0.0
		var w := unix()
		_wall += STEP
		if speed == 1.0 and w - _wall > JUMP and w - city.now > JUMP:
			_wake(w - city.now)
		_wall = w
	_save_in -= dt
	if _save_in <= 0.0:
		save()


## The device slept or the app was in the background: same rules as a closed app.
func _wake(gap: float) -> void:
	city.s.last_seen = unix() - gap
	var r := city.catch_up(unix())
	_wall = unix()
	_acc = 0.0
	save()
	if r.get("gap", 0.0) >= REPORT_AFTER:
		returned.emit(r)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST:
			if running and what == NOTIFICATION_APPLICATION_PAUSED:
				_paused_at = unix()
				save()
				running = false
		NOTIFICATION_APPLICATION_RESUMED:
			if not running and city != null and _paused_at > 0.0:
				running = true
				var gap := unix() - _paused_at
				_paused_at = 0.0
				_wake(gap)
		NOTIFICATION_WM_CLOSE_REQUEST:
			if running:
				save()
