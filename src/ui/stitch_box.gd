@tool
class_name StitchBox
extends StyleBox
## Paper or fabric patch: rounded fill, soft edge and a running stitch along the border.

var fill := Color("fff4dc")
var edge := Color("e6cf9f")
var thread := Color("d9bd86")
var radius := 44.0
var border := 4.0
var stitch := 15.0            # distance of the thread from the edge, 0 = none
var dash := 17.0
var gap := 13.0
var width := 4.0
var only_top := false         # sheets stand on the lower screen edge
var shadow := 0.0
var _flat := StyleBoxFlat.new()


static func make(f: Color, e: Color, t: Color, r := 44.0, inset := 15.0) -> StitchBox:
	var s := StitchBox.new()
	s.fill = f
	s.edge = e
	s.thread = t
	s.radius = r
	s.stitch = inset
	return s


func pad(x: float, y: float) -> StitchBox:
	content_margin_left = x
	content_margin_right = x
	content_margin_top = y
	content_margin_bottom = y
	return self


func _draw(ci: RID, rect: Rect2) -> void:
	_flat.bg_color = fill
	_flat.border_color = edge
	_flat.set_border_width_all(int(border))
	_flat.set_corner_radius_all(int(radius))
	_flat.corner_detail = 10
	_flat.shadow_color = Color(0.25, 0.14, 0.06, 0.20)
	_flat.shadow_size = int(shadow)
	_flat.shadow_offset = Vector2(0, shadow * 0.35)
	var r := rect
	if only_top:
		_flat.corner_radius_bottom_left = 0
		_flat.corner_radius_bottom_right = 0
		r.size.y += border + 2.0
	_flat.draw(ci, r)
	if stitch > 0.0 and r.size.x > radius and r.size.y > stitch * 3.0:
		_thread(ci, rect.grow(-stitch), maxf(radius - stitch, 6.0))


func _thread(ci: RID, r: Rect2, rad: float) -> void:
	var p := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var corners := [[Vector2(r.position.x + rad, r.position.y + rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5], [Vector2(r.end.x - rad, r.end.y - rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5]]
	if only_top:
		p.append(Vector2(r.position.x, r.end.y + stitch))
		corners = corners.slice(0, 2)
	for c: Array in corners:
		for i in 7:
			var a: float = c[1] + PI * 0.5 * i / 6.0
			p.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	if only_top:
		p.append(Vector2(r.end.x, r.end.y + stitch))
	else:
		p.append(p[0])
	var total := 0.0
	for i in range(1, p.size()):
		total += p[i].distance_to(p[i - 1])
	var n := maxi(roundi(total / (dash + gap)), 4)
	var unit := total / n
	var on := unit * dash / (dash + gap)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var seg := 1
	var walked := 0.0
	var h := width * 0.5
	for k in n:
		var a := k * unit
		var ends: Array[Vector2] = []
		for at: float in [a, a + on]:
			while seg < p.size() - 1 and walked + p[seg].distance_to(p[seg - 1]) < at:
				walked += p[seg].distance_to(p[seg - 1])
				seg += 1
			var l := p[seg].distance_to(p[seg - 1])
			ends.append(p[seg - 1].lerp(p[seg], clampf((at - walked) / maxf(l, 0.001), 0.0, 1.0)))
		var d := (ends[1] - ends[0]).normalized()
		var s := Vector2(-d.y, d.x) * h
		var b := pts.size()
		# hexagon: a stitch with rounded ends
		for v: Vector2 in [ends[0] - d * h, ends[0] + s, ends[1] + s, ends[1] + d * h, ends[1] - s, ends[0] - s]:
			pts.append(v)
			cols.append(thread)
		for t: int in [0, 1, 5, 1, 2, 5, 2, 4, 5, 2, 3, 4]:
			idx.append(b + t)
	RenderingServer.canvas_item_add_triangle_array(ci, idx, pts, cols)
