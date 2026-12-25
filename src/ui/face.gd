class_name Face
extends Control
## Round hamster portrait with a cloth-coloured backdrop.

const CLOTH := [Color("e9b7a4"), Color("a8cfe0"), Color("bcd99b"), Color("f3d58b"), Color("d3bfe3"), Color("a5dacf"), Color("f2bcc4"), Color("cfd9a0"), Color("f0c39a"), Color("b7c8ea"), Color("e6c9a2"), Color("c8dfc4")]
const DYE := [Color(0.835, 0.275, 0.247), Color(0.949, 0.698, 0.220), Color(0.247, 0.616, 0.576), Color(0.306, 0.565, 0.741), Color(0.482, 0.290, 0.470), Color(0.518, 0.714, 0.282), Color(0.925, 0.514, 0.212), Color(0.953, 0.647, 0.635), Color(0.220, 0.341, 0.498), Color(0.992, 0.925, 0.796), Color(0.773, 0.196, 0.310), Color(0.647, 0.561, 0.80)]   # same as CLOTH in hamster.gdshaderinc
var art: AtlasTexture
var riddle := false                   # nobody has seen this one yet: only its outline
var tone := 0
var ring := Ui.WHITE
var empty := false


static func of(r: Resident, px := 110.0) -> Face:
	var f := Face.make(px)
	f.show_resident(r)
	return f


static func make(px := 110.0) -> Face:
	var f := Face.new()
	f.custom_minimum_size = Vector2(px, px)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f


func show_resident(r: Resident) -> void:
	if r == null:
		art = null
		empty = true
	else:
		empty = false
		tone = r.cloth
		if r.hero != "":
			ring = Ui.GOLD
		art = Portraits.booth.face("r%d" % r.id, r.look(), Portraits.wear_of(r))
	queue_redraw()


func show_look(key: String, fur: int, cloth: int, wear: Array = []) -> Face:
	tone = cloth
	art = Portraits.booth.face(key, Resident.code(fur, cloth), wear)
	queue_redraw()
	return self


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	if empty:
		draw_circle(c, r, Color("e2cfa6"), true, -1, true)
		draw_arc(c, r * 0.86, 0, TAU, 32, Ui.WHITE, r * 0.07, true)
		return
	draw_circle(c, r, ring, true, -1, true)
	draw_circle(c, r * 0.90, CLOTH[tone % CLOTH.size()] if not riddle else Color("e6d3a9"), true, -1, true)
	if art:
		draw_texture_rect(art, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color.WHITE if not riddle else Color(0.36, 0.25, 0.18))
