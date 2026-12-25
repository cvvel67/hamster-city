class_name CameraRig
extends Node3D
## Touch-first diorama camera: one finger pans with inertia, two fingers zoom and turn.
## The closer it gets, the lower it looks, so streets open up at close range.

signal tapped(screen_pos: Vector2)
signal pressed(screen_pos: Vector2)
signal dragged(screen_pos: Vector2, relative: Vector2)
signal released(screen_pos: Vector2)

const MIN_DIST := 11.0
const MAX_DIST := 92.0
const FOV := 26.0

var cam: Camera3D
var focus := Vector3.ZERO
var dist := 40.0
var yaw := deg_to_rad(45.0)
var t_focus := Vector3.ZERO
var t_dist := 40.0
var t_yaw := deg_to_rad(45.0)
var bounds: Array = []            # [Vector2 centre, radius]
var pan_locked := false           # set while a building ghost is being dragged
var view_shift := 0.0             # fraction of the screen covered from below by a sheet
var steep := 0.0                      # 1 while the map is open
var _steep := 0.0
var side_shift := 0.0             # the same from the right, in wide windows
var closest := MIN_DIST           # a conversation may lean in further
var follow: Callable              # returns a Vector3 to track, or invalid
var seated := false               # a passenger looks around instead of walking away
var glance := 0.0                 # how far the head is turned

var _touches := {}
var fingers: int:
	get: return _touches.size()
var _vel := Vector3.ZERO
var _moved := 0.0
var _down_at := 0
var _multi := false
var _shift := 0.0
var _side := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = FOV
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	add_child(cam)
	cam.make_current()
	_apply()


func snap() -> void:
	focus = t_focus
	dist = t_dist
	yaw = t_yaw
	_shift = view_shift
	_side = side_shift
	_steep = steep
	_apply()


## Tall screens look a little steeper from afar: the town fills them instead of the sky.
## For the map they look almost straight down, which makes the garden a good deal bigger there.
func pitch_for(d: float, up := _steep) -> float:
	var vs := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1080, 2280)
	var tall := clampf((vs.y / maxf(vs.x, 1.0) - 1.6) * 10.0, 0.0, 8.0)
	return deg_to_rad(lerpf(24.0, 41.0 + tall, smoothstep(0.0, 1.0, clampf((d - MIN_DIST) / 44.0, 0.0, 1.0))) + (5.0 + up * tall * 3.4) * smoothstep(55.0, 90.0, d))


func fly_to(p: Vector3, d := -1.0, time := 0.0) -> void:
	follow = Callable()
	_vel = Vector3.ZERO
	t_focus = p
	if d > 0.0:
		t_dist = clampf(d, closest, MAX_DIST)
	if time < 0.0:
		snap()


func _process(dt: float) -> void:
	if follow.is_valid():
		var p: Variant = follow.call()
		if p is Vector3:
			t_focus = p
		else:
			follow = Callable()
	if _touches.is_empty():
		t_focus += _vel * dt
		_vel *= exp(-dt * 5.5)
	_clamp()
	t_dist = maxf(t_dist, closest)
	var k := 1.0 - exp(-dt * 13.0)
	focus = focus.lerp(t_focus, k)
	dist = lerpf(dist, t_dist, 1.0 - exp(-dt * 9.0))
	yaw = lerp_angle(yaw, t_yaw, 1.0 - exp(-dt * 9.0))
	_shift = lerpf(_shift, view_shift, 1.0 - exp(-dt * 7.0))
	_side = lerpf(_side, side_shift, 1.0 - exp(-dt * 7.0))
	_steep = lerpf(_steep, steep, 1.0 - exp(-dt * 6.0))
	_keys(dt)
	_apply()


func _apply() -> void:
	var b := Basis.from_euler(Vector3(-pitch_for(dist), yaw, 0))
	cam.transform = Transform3D(b, focus + b.z * dist)
	cam.v_offset = 0.0
	cam.h_offset = 0.0
	var vs := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1080, 2280)
	var shape := vs.x / maxf(vs.y, 1.0)
	var half := _half(shape)
	cam.fov = rad_to_deg(atan(half)) * 2.0
	cam.near = maxf(dist - 45.0, 1.0)
	cam.far = maxf(dist + 90.0, 160.0) if Models.compat else dist + 90.0
	if absf(_shift) > 0.001:
		cam.v_offset = -dist * half / shape * _shift
	if absf(_side) > 0.001:
		cam.h_offset = dist * half * _side


## Half of the picture's width at distance 1. Wide windows look further to the sides, otherwise they
## would show a thin strip of the town.
func _half(shape: float) -> float:
	return tan(deg_to_rad(FOV * 0.5)) * pow(maxf(shape / 0.6, 1.0), 0.62)


## Where to stand so that all points fit into the free part of the screen: [focus, distance].
## `edge` is kept free around them, both in halves of the screen; low and right are covered by paper.
func frame(points: Array[Vector3], edge: Vector2, low: float, right: float, most := 200.0) -> Array:
	var vs := get_viewport().get_visible_rect().size
	var shape := vs.x / maxf(vs.y, 1.0)
	var half := _half(shape)
	var free := Vector2(maxf(1.0 - right - edge.x, 0.2), maxf(1.0 - low - edge.y, 0.2))
	var c := Vector3.ZERO
	for p in points:
		c += p / points.size()
	var d := 60.0
	while d < most:
		var b := Basis.from_euler(Vector3(-pitch_for(d, steep), yaw, 0))
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for turn in 4:
			lo = Vector2.INF
			hi = -Vector2.INF
			for p in points:
				var q := (p - c) * b
				var depth := maxf(d - q.z, 1.0) * half
				var s := Vector2(q.x / depth, q.y / depth * shape)
				lo = lo.min(s)
				hi = hi.max(s)
			# slide over the ground until the points sit in the middle
			var off := (lo + hi) * 0.5
			var ahead := Vector3(-b.z.x, 0, -b.z.z).normalized()
			c += b.x * off.x * d * half + ahead * off.y * d * half / shape / maxf(sin(pitch_for(d, steep)), 0.3)
		if maxf(-lo.x, hi.x) <= free.x and maxf(-lo.y, hi.y) <= free.y:
			break
		d += 3.0
	return [c, d]


## Arrow keys on a computer.
func _keys(dt: float) -> void:
	var way := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if way == Vector2.ZERO or get_viewport().gui_get_focus_owner() != null:
		return
	if seated:
		glance = clampf(glance + way.x * dt * 1.6, -2.4, 2.4)
		return
	follow = Callable()
	var step := Basis(Vector3.UP, yaw) * Vector3(way.x, 0, way.y) * t_dist * dt * 0.8
	t_focus += step


func _clamp() -> void:
	if bounds.is_empty():
		return
	var p := Vector2(t_focus.x, t_focus.z)
	var best := INF
	var q := p
	for b: Array in bounds:
		var d: Vector2 = p - b[0]
		var l := d.length()
		if l <= b[1]:
			return
		if l - b[1] < best:
			best = l - b[1]
			q = b[0] + d / l * b[1]
	t_focus.x = q.x
	t_focus.z = q.y


## Point on the horizontal plane y=h under a screen position.
func ground_point(screen: Vector2, h := 0.0) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return focus
	return o + d * ((h - o.y) / d.y)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
			_vel = Vector3.ZERO
			if _touches.size() == 1:
				_moved = 0.0
				_down_at = Time.get_ticks_msec()
				_multi = false
				pressed.emit(e.position)
			else:
				_multi = true
		else:
			_touches.erase(e.index)
			if _touches.is_empty():
				released.emit(e.position)
				if not _multi and not e.canceled and _moved < 18.0 and Time.get_ticks_msec() - _down_at < 450:
					tapped.emit(e.position)
	elif e is InputEventScreenDrag:
		if not _touches.has(e.index):
			return
		var prev: Vector2 = _touches[e.index]
		_touches[e.index] = e.position
		_moved += e.relative.length()
		if _touches.size() == 1:
			dragged.emit(e.position, e.relative)
			if seated:
				glance = clampf(glance - e.relative.x * 0.0035, -2.4, 2.4)
			elif not pan_locked and not _multi:
				pan(prev, e.position)
		elif _touches.size() == 2:
			var o := Vector2.ZERO
			for i: int in _touches:
				if i != e.index:
					o = _touches[i]
			var a := prev - o
			var b: Vector2 = e.position - o
			if a.length() > 20.0 and b.length() > 20.0:
				zoom_at((o + e.position) * 0.5, a.length() / b.length())
				if not seated:
					t_yaw += a.angle_to(b)
					yaw = t_yaw
			if seated:
				return
			pan(prev * 0.5 + o * 0.5, e.position * 0.5 + o * 0.5)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(e.position, 0.88)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(e.position, 1.0 / 0.88)
	elif e is InputEventMouseMotion and (e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)):
		t_yaw -= e.relative.x * 0.006
	elif e is InputEventMagnifyGesture:
		zoom_at(e.position, 1.0 / maxf(e.factor, 0.01))


func pan(from: Vector2, to: Vector2) -> void:
	follow = Callable()
	var d := ground_point(from, focus.y) - ground_point(to, focus.y)
	d.y = 0.0
	t_focus += d
	focus += d
	var dt := maxf(get_process_delta_time(), 0.004)
	_vel = _vel.lerp((d / dt).limit_length(70.0), 0.35)


func zoom_at(screen: Vector2, factor: float) -> void:
	var before := ground_point(screen, focus.y)
	var nd := clampf(t_dist * factor, MIN_DIST, MAX_DIST)
	var f := nd / t_dist
	t_dist = nd
	if not follow.is_valid():
		var d := (before - t_focus) * (1.0 - f)
		t_focus += Vector3(d.x, 0, d.z)
