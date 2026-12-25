class_name Postcard
extends Control
## The torn postcard: eight pieces with one line each. Found pieces lie in their place, the missing
## ones leave a dotted gap with the shadow of whoever may carry them.

const W := 1000.0
const H := 610.0
const PEN := Color("3d5f98")

var have: Array = []                  # indices of the found pieces
var fresh := -1                       # has just been found
var _cells: Array[PackedVector2Array] = []
var _mids: Array[Rect2] = []


static func make(pieces: Array, new_piece := -1, most := 0.0) -> Postcard:
	var p := Postcard.new()
	p.have = pieces
	p.fresh = new_piece
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if most > 0.0:
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.custom_minimum_size = Vector2(most, most * H / W)
		return p
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(300, 300 * H / W)
	p.resized.connect(func() -> void:
		var h := roundf(p.size.x * H / W)
		if absf(p.custom_minimum_size.y - h) > 1.0:
			p.custom_minimum_size.y = h)
	return p


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var nodes := {}
	for r in 5:
		for c in 3:
			var inner := c == 1 and r in [1, 2, 3]
			nodes[Vector2i(c, r)] = Vector2(c * W * 0.5 + (rng.randf_range(-34, 34) if c == 1 else 0.0), r * H * 0.25 + (rng.randf_range(-13, 13) if r in [1, 2, 3] else 0.0) + (rng.randf_range(-6, 6) if inner else 0.0))
	var across := {}
	var down := {}
	for r in 5:
		for c in 2:
			across[Vector2i(c, r)] = _tear(nodes[Vector2i(c, r)], nodes[Vector2i(c + 1, r)], 15, 7.0 if r in [1, 2, 3] else 0.0, rng)
	for r in 4:
		for c in 3:
			down[Vector2i(c, r)] = _tear(nodes[Vector2i(c, r)], nodes[Vector2i(c, r + 1)], 7, 8.0 if c == 1 else 0.0, rng)
	for r in 4:
		for c in 2:
			var p := PackedVector2Array()
			var top: PackedVector2Array = across[Vector2i(c, r)]
			var right: PackedVector2Array = down[Vector2i(c + 1, r)]
			var low: PackedVector2Array = across[Vector2i(c, r + 1)].duplicate()
			var left: PackedVector2Array = down[Vector2i(c, r)].duplicate()
			low.reverse()
			left.reverse()
			for part: PackedVector2Array in [top, right, low, left]:
				p.append_array(part.slice(0, -1))
			_cells.append(p)
			var a: Vector2 = nodes[Vector2i(c, r)]
			var b: Vector2 = nodes[Vector2i(c + 1, r + 1)]
			_mids.append(Rect2(a, b - a))


## A ragged line, straight when amp is 0.
static func _tear(a: Vector2, b: Vector2, n: int, amp: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	var side := (b - a).orthogonal().normalized()
	for i in range(1, n):
		if amp > 0.0:
			out.append(a.lerp(b, (i + rng.randf_range(-0.28, 0.28)) / n) + side * rng.randf_range(-amp, amp))
	out.append(b)
	return out


func _draw() -> void:
	var k := size.x / W
	var base := Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO)
	draw_set_transform_matrix(base)
	for i in 8:
		if not have.has(i):
			_gap(i)
	for i in 8:
		if have.has(i):
			_piece(i)
	for i in 8:
		if have.has(i):
			_words(i, base)


func _gap(i: int) -> void:
	var p := _cells[i]
	draw_colored_polygon(p, Color("ecdcb8"))
	for j in range(0, p.size(), 2):
		draw_line(p[j], p[(j + 1) % p.size()], Color("cdb585"), 4.0, true)
	var c := _mids[i].get_center()
	var who := ""
	for g: Dictionary in Defs.guests:
		if int(g.piece) == i:
			who = g.id
	draw_texture_rect(Ui.tex("guest_" + who), Rect2(c - Vector2(60, 60), Vector2(120, 120)), false, Color(0.45, 0.33, 0.2, 0.28))


func _piece(i: int) -> void:
	var p := _cells[i]
	var low := PackedVector2Array()
	for q in p:
		low.append(q + Vector2(3, 7))
	draw_colored_polygon(low, Color(0.35, 0.22, 0.1, 0.20))
	draw_colored_polygon(p, Color("fffdf4") if i != fresh else Color("fff3c4"))
	var rim := p.duplicate()
	rim.append(p[0])
	draw_polyline(rim, Color("d9c7a0") if i != fresh else Ui.GOLD, 2.5 if i != fresh else 6.0, true)
	# ruled lines and a stamp, like any postcard
	var r := _mids[i]
	if i % 2 == 1 and i > 1:
		for y in 2:
			draw_line(Vector2(r.position.x + 44, r.position.y + 62 + y * 48), Vector2(r.end.x - 40, r.position.y + 62 + y * 48), Color("e9dfc8"), 2.0, true)
	if i == 1:
		var s := Rect2(r.end.x - 128, r.position.y + 18, 104, 108)
		draw_rect(s, Color("f6cfa8"))
		for a in 9:
			for e: Vector2 in [Vector2(s.position.x + a * 13.0, s.position.y), Vector2(s.position.x + a * 13.0, s.end.y), Vector2(s.position.x, s.position.y + a * 13.5), Vector2(s.end.x, s.position.y + a * 13.5)]:
				draw_circle(e, 4.2, Color("fffdf4") if i != fresh else Color("fff3c4"), true, -1, true)
		draw_texture_rect(Ui.tex("clock"), s.grow(-13), false)
		for a in 3:
			draw_arc(s.position + Vector2(-6, 74), 30.0 + a * 9.0, 0, TAU, 40, Color(0.25, 0.22, 0.35, 0.28), 3.0, true)
	if i == 7:
		draw_texture_rect(Ui.tex("heart"), Rect2(r.position + Vector2(300, 34), Vector2(84, 84)), false)


## Slanted like quick handwriting.
func _words(i: int, base: Transform2D) -> void:
	var r := _mids[i]
	var t := Loc.t("postcard.%d" % i)
	var w := 300.0 if i == 1 else 425.0
	var fs := 39
	# the handwriting gets smaller until the sentence fits into two lines
	while fs > 26 and Ui.bold.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y > fs * 2.9:
		fs -= 1
	var lines := 1 if Ui.bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x < w else 2
	var o := Vector2(r.position.x + 50.0, r.position.y + r.size.y * 0.5 + (fs * 0.36 if lines == 1 else -fs * 0.24))
	draw_set_transform_matrix(base * Transform2D(Vector2(1, 0), Vector2(-0.20, 1), o))
	draw_multiline_string(Ui.bold, Vector2.ZERO, t, HORIZONTAL_ALIGNMENT_LEFT, w, fs, 2, PEN)
	draw_set_transform_matrix(base)
