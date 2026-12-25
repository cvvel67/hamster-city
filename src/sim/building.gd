class_name Building
extends RefCounted
## One placed building. Plain data plus the runtime numbers filled in by the simulation.

enum Phase { READY, BUILDING, UPGRADING }

var id := 0
var type := ""
var def: Dictionary
var pos := Vector2i.ZERO       # corner tile
var rot := 0                   # quarter turns
var level := 1
var phase := Phase.READY
var left := 0.0                # seconds of work left
var total := 0.0
var queued := false            # waiting for a free crew
var ribbon := false            # freshly finished, a ribbon waits to be cut
var prio := 0                  # -1, 0, 1
var paused := false
var paid := {}                 # price of the work in progress, given back when it is called off
var workers: Array[int] = []
var spec := ""                 # chosen specialisation, see data/specs.json
var paint := ""                # colour set, see data/paints.json

# runtime only
var logistics := 1.0
var neighbours := 0.0
var rate := 0.0                # units per minute at full speed
var use := 0.0                 # 0..1 share of full speed reached now
var block := ""                # "", workers, input, full, paused


func size() -> int:
	return int(def.size)


func center() -> Vector2:
	return Vector2(pos) + Vector2.ONE * size() * 0.5


func rect() -> Rect2i:
	return Rect2i(pos, Vector2i(size(), size()))


## Running normally or being upgraded (upgrades never stop production).
func active() -> bool:
	return phase == Phase.READY or phase == Phase.UPGRADING


## Strength of the chosen specialisation when it works on `effect`, otherwise 0.
func spec_value(effect: String) -> float:
	var sp: Dictionary = Defs.spec_of.get(spec, {})
	if sp.get("effect", "") != effect:
		return 0.0
	return float(sp.value[1 if level >= Defs.spec_master(type) else 0])


## Units of a good that one finished piece takes.
func needs(good: String) -> float:
	return float(def["in"][good]) * (1.0 - spec_value("thrift"))


func slots() -> int:
	return Defs.slots(type, level) if active() else 0


func to_dict() -> Dictionary:
	return {id = id, type = type, pos = pos, rot = rot, level = level, phase = phase, left = left, total = total, queued = queued, ribbon = ribbon, prio = prio, paused = paused, paid = paid, spec = spec, paint = paint}


static func from_dict(d: Dictionary) -> Building:
	var b := Building.new()
	for k: String in d:
		b.set(k, d[k])
	b.def = Defs.building.get(b.type, {})
	return b
