class_name Agent
extends RefCounted
## One hamster body in the world: where it is, what it plays, what it plans.

const IDLE := 0
const WALK := 1
const RUN := 2
const CARRY := 3
const HAMMER := 4
const DIG := 5
const STIR := 6
const SIT := 7
const EAT := 8
const SLEEP := 9
const CHEER := 10
const TALK := 11
const WAVE := 12
const GROOM := 13
const WOW := 14
const DANCE := 15
const ROW := 16
const PICK := 17
const READ := 18
const SITEAT := 19
const STRUM := 20
const KICK := 21
const COWER := 22
const BWALK := 23
const BSTAND := 24
const SKATE := 25
const BLOW := 26
const THROW := 27
const DRUM := 28
const JUMP := 29
const HUG := 30
const POSE := 31
const TAIL := 0                       # toddles behind the mate
const SIDE := 1                       # walks beside
const RIDE := 2                       # rides on the head
const CLIP := {"idle": 0, "walk": 1, "run": 2, "carry": 3, "hammer": 4, "dig": 5, "stir": 6, "sit": 7, "eat": 8, "sleep": 9, "cheer": 10, "talk": 11, "wave": 12, "groom": 13, "wow": 14, "dance": 15, "row": 16, "pick": 17, "read": 18, "siteat": 19}

var rid := 0                          # resident id, 0 for crews and guests
var crew := 0                         # building id a builder works on
var guest := false
var pos := Vector3.ZERO
var yaw := 0.0
var want_yaw := 0.0
var size := 1.0
var look := 0
var hat := -1
var extras := PackedInt32Array()      # permanent accessories
var tool := -1
var cargo := -1
var clip := 0
var prev := 0
var blend := 1.0
var phase := 0.0
var rate := 1.0
var cheek := 0
var hidden := false
var steps: Array = []                 # queue of [op, args...]
var path := PackedVector3Array()
var leg := 0
var lane := Vector2.ZERO              # personal offset from the middle of a path
var goal := -1                        # tile the last walk led to
var wait := 0.0
var speed := 1.0
var seed := 0
var plan := ""                        # what the hamster is up to, shown on its card
var data := PackedFloat32Array()
static var width := 16                 # floats per instance; 20 where a white instance colour is needed
var nap := 0.0                        # accumulated time while off-screen
var kid := false                      # a little one: short legs, big plans
var mate: Agent                       # somebody this hamster keeps up with instead of a plan of its own
var mode := TAIL
var mate_time := 0.0
var trail := PackedVector3Array()     # where the mate has just been
var perched := false                  # sits on somebody's head
var fidget := 0.0
var pose := false                     # stands model in front of the wardrobe
var brolly := -1                      # the umbrella this hamster owns, -1 for the brave ones
var umbrella := -1                    # the same while it is raining
var open := false                     # umbrella visible in the present frame
var scene: StreetScene                # street scene this hamster plays a part in
var hop := 0.0                        # height offset on stairs and bridges
var carried := Callable()             # sits in something that moves: carried(agent, seconds) puts it in place
var last_tile := -1


func _init() -> void:
	data.resize(width)
	for i in range(12, width - 4):
		data[i] = 1.0


func play(c: int, r := 1.0) -> void:
	rate = r
	if c == clip:
		return
	prev = clip
	clip = c
	blend = 0.0


func clear_plan() -> void:
	steps.clear()
	path = PackedVector3Array()
	leg = 0
	wait = 0.0
	mate = null
	trail.clear()
	if carried.is_valid():
		carried = Callable()
		hop = 0.0


func write() -> void:
	var c := cos(yaw) * size
	var s := sin(yaw) * size
	data[0] = c
	data[1] = phase                    # two idle cells of the matrix keep full precision everywhere
	data[2] = s
	data[3] = pos.x
	data[5] = size
	data[7] = pos.y + hop
	data[8] = -s
	data[9] = look
	data[10] = c
	data[11] = pos.z
	var now := clip
	var old := prev
	open = umbrella >= 0 and tool < 0 and cargo < 0 and clip in [IDLE, WALK, WAVE, TALK]
	if open:
		now = BWALK if clip == WALK else (BSTAND if clip in [IDLE, WAVE, TALK] else clip)
		old = BWALK if prev == WALK else (BSTAND if prev in [IDLE, WAVE, TALK] else prev)
	var k := width - 4
	data[k] = now + 32 * old
	data[k + 2] = minf(blend, 0.999) + 2 * cheek


## The same for a single hamster outside the crowd.
static func placed(t: Transform3D, at: float, who: int) -> Transform3D:
	t.basis.y = Vector3(at, t.basis.y.y, who)
	return t
