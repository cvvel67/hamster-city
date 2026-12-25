extends Node
## Autoload `Audio`: buses, one-shot sounds, music that follows the hour and a living soundscape.

const SFX := "res://assets/audio/sfx/"
const MUSIC := "res://assets/audio/music/"
const VOICES := 14
const FADE := 3.5

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _beds := {}                       # ambience name -> player
var _bed_goal := {}
var _tracks: Array[AudioStreamPlayer] = []
var _front := 0
var _playing := ""
var _queue: Array = []
var _rest := 0.0
var muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n: String in ["Music", "Sound", "Ambient"]:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Sound"
		add_child(p)
		_pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -60.0
		add_child(p)
		_tracks.append(p)
	Prefs.changed.connect(func(_k: String) -> void: levels())
	levels()


func levels() -> void:
	for e: Array in [["Music", "music"], ["Sound", "sound"], ["Ambient", "ambient"]]:
		var i := AudioServer.get_bus_index(e[0])
		var v: float = Prefs.at(e[1])
		AudioServer.set_bus_mute(i, v <= 0.01)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))


func _stream(n: String) -> AudioStream:
	if not _streams.has(n):
		var p := SFX + n + ".ogg"
		_streams[n] = load(p) if ResourceLoader.exists(p) else null
	return _streams[n]


## Plays a sound, or one of its numbered variants (squeak -> squeak1, squeak2 …).
func play(n: String, db := 0.0, pitch := 1.0, spread := 0.04) -> void:
	if muted:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -1000)) < 45:
		return
	_last[n] = now
	var s := _stream(n)
	if s == null:
		var k := 0
		while _stream("%s%d" % [n, k + 1]) != null:
			k += 1
		if k == 0:
			return
		s = _stream("%s%d" % [n, randi() % k + 1])
	var p := _pool[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(1.0 - spread, 1.0 + spread)
	p.play()


func tap(kind := "tap") -> void:
	play(kind, -5.0)
	buzz(8)


func buzz(ms: int) -> void:
	if Prefs.at("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


# --- music ------------------------------------------------------------------------------

## Playlist for the present mood; tracks change with long crossfades and short silences.
func mood(tracks: Array) -> void:
	if tracks == _queue:
		return
	_queue = tracks
	if not _queue.has(_playing):
		_rest = 0.0
		_start(_queue[randi() % _queue.size()] if _queue.size() else "")


func _start(n: String) -> void:
	_playing = n
	_front = 1 - _front
	var p := _tracks[_front]
	if n == "" or not ResourceLoader.exists(MUSIC + n + ".ogg"):
		return
	p.stream = load(MUSIC + n + ".ogg")
	p.volume_db = -30.0
	p.play()


func _process(dt: float) -> void:
	for i in 2:
		var p := _tracks[i]
		if not p.playing:
			continue
		var goal := 0.0 if i == _front and _playing != "" else -50.0
		p.volume_db = move_toward(p.volume_db, goal, dt * 50.0 / FADE)
		if goal < -40.0 and p.volume_db <= -49.0:
			p.stop()
	if _playing != "" and not _tracks[_front].playing and not muted:
		_rest += dt
		if _rest > 9.0 and _queue.size() > 0:
			_rest = 0.0
			var other := _queue.filter(func(x: String) -> bool: return x != _playing)
			_start(other[randi() % other.size()] if other.size() else _queue[0])
	for n: String in _beds:
		var b: AudioStreamPlayer = _beds[n]
		var g: float = _bed_goal.get(n, 0.0)
		var v := db_to_linear(b.volume_db)
		v = move_toward(v, g, dt * 0.45)
		b.volume_db = linear_to_db(maxf(v, 0.0001))
		if v <= 0.001 and b.playing and g <= 0.0:
			b.stop()
		elif g > 0.0 and not b.playing and not muted:
			b.play()


## Loudness of an endless background layer, 0..1.
func bed(n: String, amount: float) -> void:
	if not _beds.has(n):
		if amount <= 0.0 or not ResourceLoader.exists(SFX + "bed_" + n + ".ogg"):
			return
		var p := AudioStreamPlayer.new()
		p.bus = "Ambient"
		var s: AudioStreamOggVorbis = load(SFX + "bed_" + n + ".ogg")
		s.loop = true
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		_beds[n] = p
	_bed_goal[n] = amount
