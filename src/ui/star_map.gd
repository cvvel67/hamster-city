class_name StarMap
extends RefCounted
## Constellations drawn as embroidery: the round badges and the cloth on which they are sewn.

const NAVY := Color("2e3a66")


## Strokes shared by the big map and the small badges.
static func stitches(c: CanvasItem, a: Vector2, b: Vector2, tone: Color, w: float, dash: float) -> void:
	var d := b - a
	var n := maxi(int(d.length() / dash), 1)
	for i in n:
		var p := a + d * ((i + 0.10) / n)
		var q := a + d * ((i + 0.72) / n)
		c.draw_line(p, q, tone, w, true)


static func spark(c: CanvasItem, p: Vector2, r: float, tone: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.46))
	c.draw_colored_polygon(pts, tone)


## A constellation as a round sewn badge.
class Badge extends Control:
	var star: Dictionary

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var m := size * 0.5
		draw_circle(m, r, Color("4d5b8f"), true, -1, true)
		draw_circle(m, r - 5.0, NAVY, true, -1, true)
		var k := r * 1.38
		var o := m - Vector2(k, k) * 0.5
		for l: Array in star.art:
			var pts := PackedVector2Array()
			for p: Array in l:
				pts.append(o + Vector2(p[0], p[1]) * k)
			if pts.size() > 1:
				draw_polyline(pts, Color(0.62, 0.70, 0.95, 0.55), 2.5, true)
		for l: Array in star.lines:
			var a: Array = star.stars[l[0]]
			var b: Array = star.stars[l[1]]
			draw_line(o + Vector2(a[0], a[1]) * k, o + Vector2(b[0], b[1]) * k, Color("f2c14e"), 3.0, true)
		for p: Array in star.stars:
			StarMap.spark(self, o + Vector2(p[0], p[1]) * k, 8.0, Color("fff3c4"))


## The piece of cloth on which the thread is pulled from star to star.
class Cloth extends Control:
	signal sewn
	var star: Dictionary
	var done := {}                    # index of a line -> how far it is drawn
	var hand := Vector2.INF
	var from := -1
	var _t := 0.0
	var _pic := 0.0                   # how much of the picture shows
	var _over := false
	var _auto := false
	var _specks := []
	var _ping := {}

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(star.id)
		for i in 70:
			_specks.append([Vector2(rng.randf_range(0.03, 0.97), rng.randf_range(0.04, 0.96)), rng.randf_range(1.6, 4.0), rng.randf() * TAU])

	func complete(fresh: bool) -> void:
		_over = true
		_pic = 0.0 if fresh else 1.0
		for i in star.lines.size():
			done[i] = 1.0

	func finish() -> void:
		if not _over:
			_auto = true
			from = -1

	func _place(i: int) -> Vector2:
		var s: Array = star.stars[i]
		var k := minf(size.x, size.y) * 0.94
		return size * 0.5 + (Vector2(s[0], s[1]) - Vector2(0.5, 0.5)) * k

	func _spot(p: Array) -> Vector2:
		var k := minf(size.x, size.y) * 0.94
		return size * 0.5 + (Vector2(p[0], p[1]) - Vector2(0.5, 0.5)) * k

	func _near(p: Vector2, reach: float) -> int:
		var best := -1
		for i in star.stars.size():
			var d := _place(i).distance_to(p)
			if d < reach:
				reach = d
				best = i
		return best

	func _line(a: int, b: int) -> int:
		for i in star.lines.size():
			var l: Array = star.lines[i]
			if int(l[0]) == a and int(l[1]) == b or int(l[0]) == b and int(l[1]) == a:
				return i
		return -1

	func _gui_input(e: InputEvent) -> void:
		if _over or _auto:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				var i := _near(e.position, 78.0)
				if i >= 0:
					if from >= 0 and from != i:
						_pull(i)
					else:
						_take(i)
					hand = e.position
					accept_event()
			else:
				hand = Vector2.INF
				queue_redraw()
		elif e is InputEventMouseMotion and hand != Vector2.INF:
			hand = e.position
			var i := _near(e.position, 58.0)
			if i >= 0 and i != from:
				_pull(i)
			accept_event()
			queue_redraw()

	func _take(i: int) -> void:
		from = i
		_ping[i] = 1.0
		Audio.play("clink", -14.0, 1.0 + i * 0.05)
		queue_redraw()

	## Thread between the star under the finger and the last one, if they belong together.
	func _pull(i: int) -> void:
		var l := _line(from, i)
		if l >= 0 and not done.has(l):
			done[l] = 0.0
			Audio.play("stitch", -9.0, 1.0 + 0.04 * done.size())
			Audio.buzz(8)
		_take(i)

	func _process(dt: float) -> void:
		_t += dt
		var moving := false
		for l: int in done:
			if done[l] < 1.0:
				done[l] = minf(done[l] + dt * 5.0, 1.0)
				moving = true
		for i: int in _ping:
			_ping[i] = maxf(_ping[i] - dt * 2.5, 0.0)
		if _auto and not moving and done.size() < star.lines.size():
			for l in star.lines.size():
				if not done.has(l):
					done[l] = 0.0
					_ping[int(star.lines[l][1])] = 1.0
					Audio.play("stitch", -12.0, 1.0 + 0.04 * done.size())
					break
		if not _over and not moving and done.size() == star.lines.size():
			_over = true
			hand = Vector2.INF
			sewn.emit()
		if _over and _pic < 1.0:
			_pic = minf(_pic + dt * 0.7, 1.0)
		queue_redraw()

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, size)
		draw_style_box(Ui.flat(Color("4d5b8f"), 40), box)
		draw_style_box(Ui.flat(NAVY, 34), box.grow(-7.0))
		# running stitch along the hem
		var inner := box.grow(-20.0)
		for s: Array in [[inner.position, Vector2(inner.end.x, inner.position.y)], [Vector2(inner.position.x, inner.end.y), inner.end], [inner.position, Vector2(inner.position.x, inner.end.y)], [Vector2(inner.end.x, inner.position.y), inner.end]]:
			var d: Vector2 = (s[1] - s[0]).normalized() * 22.0
			StarMap.stitches(self, s[0] + d, s[1] - d, Color(0.55, 0.63, 0.86, 0.55), 3.0, 27.0)
		for e: Array in _specks:
			draw_circle(e[0] * size, e[1] * (0.75 + 0.35 * sin(_t * 1.6 + e[2])), Color(0.80, 0.86, 1.0, 0.45), true, -1, true)
		# the picture somebody saw in it long ago
		if _pic > 0.0:
			for l: Array in star.art:
				var n := int(ceilf(l.size() * clampf(_pic * 1.4, 0.0, 1.0)))
				var pts := PackedVector2Array()
				for i in n:
					pts.append(_spot(l[i]))
				if pts.size() > 1:
					draw_polyline(pts, Color(0.66, 0.74, 0.98, 0.62 * _pic), 6.0, true)
		for i in star.lines.size():
			var a := _place(int(star.lines[i][0]))
			var b := _place(int(star.lines[i][1]))
			if done.has(i):
				StarMap.stitches(self, a, a.lerp(b, done[i]), Color("f2c14e"), 8.0, 25.0)
			else:
				var c := maxi(int(a.distance_to(b) / 24.0), 2)
				for q in range(1, c):
					draw_circle(a.lerp(b, float(q) / c), 2.8, Color(0.75, 0.82, 1.0, 0.42), true, -1, true)
		if from >= 0 and hand != Vector2.INF and not _over:
			draw_line(_place(from), hand, Color("f2c14e"), 6.0, true)
		for i in star.stars.size():
			var p := _place(i)
			var ping: float = _ping.get(i, 0.0)
			var open: bool = star.lines.any(func(l: Array) -> bool: return (int(l[0]) == i or int(l[1]) == i) and not done.has(star.lines.find(l)))
			var r := 22.0 + 3.0 * sin(_t * 2.2 + i * 1.7) + ping * 14.0
			if open and not _over:
				draw_circle(p, r + 12.0, Color(1.0, 0.92, 0.62, 0.16), true, -1, true)
			StarMap.spark(self, p, r + 6.0, Color("fff8e0") if ping > 0.0 or i == from else Color("8fa0d6"))
			StarMap.spark(self, p, r, Color("ffe391") if open or _over else Color("f2c14e"))
