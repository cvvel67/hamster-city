extends Sheet
## House paint: every swatch is tried on the real building behind the sheet before anything is paid.
## Opened with the name of a region it dresses the whole district at once.

var all: Array[Building] = []
var region := ""
var pick := ""


func prepare() -> void:
	if arg is String:
		region = arg
		all = city.districts.painted(region)
		pick = _common()
	else:
		all = [city.by_id.get(arg)]
		pick = _now(all[0])
	title = Loc.t("sheet.paint")
	pic = "gear_brush"
	share = 0.46


func _now(b: Building) -> String:
	return b.paint if b.paint != "" else "cherry"


## The colour most of them wear already.
func _common() -> String:
	var n := {}
	for b in all:
		n[_now(b)] = n.get(_now(b), 0) + 1
	var best := "cherry"
	for k: String in n:
		if n[k] > n.get(best, 0):
			best = k
	return best


func shut() -> void:
	for b in all:
		if city.by_id.has(b.id):
			ui.view.buildings.update(b)
	super()


func build() -> void:
	if region != "":
		var l := Ui.label(Loc.t("paint.all"), 34, Ui.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(l)
	var g := Ui.grid(5, 16)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(g)
	for p: Dictionary in Defs.paints:
		var s := Swatch.new()
		s.a = Color(p.a) if p.a != "" else Color("d5463f")
		s.b = Color(p.b) if p.b != "" else Color("3f9d93")
		s.on = pick == p.id
		s.locked = city.s.level < int(p.level)
		s.level = int(p.level)
		s.pressed.connect(func() -> void:
			if s.locked:
				Audio.play("error", -6.0)
				return
			Audio.tap("tab")
			pick = p.id
			for b in all:
				if ui.view.buildings.views.has(b.id):
					BuildingLayer.dress(ui.view.buildings.views[b.id].body, p.id)
			rebuild())
		spots["paint:" + p.id] = s
		g.add_child(s)
	var n := Ui.label(Loc.t("paint." + pick), 40, Ui.INK, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(n)
	var same := all.all(func(b: Building) -> bool: return _now(b) == pick)
	var cost := city.districts.paint_cost(region, pick) if region != "" else city.paint_cost(all[0])
	var go := Btn.make("", Ui.ORANGE, 44, 40, 22)
	go.sound = ""
	spots["go"] = go
	if same:
		go.word(Loc.t("paint.same"), 40)
		go.off(true)
	else:
		go.word(Loc.t("paint.go"), 44)
		go.box.add_child(Ui.amount("seeds", Loc.num(cost.seeds), 40, 56, Ui.WHITE))
		live(func() -> void: go.off(not city.has(cost)))
	go.pressed.connect(func() -> void:
		if city.districts.paint(region, pick) if region != "" else city.paint(all[0], pick):
			ui.close())
	foot.add_child(go)


## Two brush strokes on a round lid.
class Swatch extends BaseButton:
	var a := Color.RED
	var b := Color.TEAL
	var on := false
	var locked := false
	var level := 1

	func _init() -> void:
		custom_minimum_size = Vector2(168, 168)
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var c := size * 0.5
		var r := 74.0
		draw_circle(c + Vector2(0, 6), r, Color("dfc692"), true, -1, true)
		draw_circle(c, r, Ui.ORANGE if on else Ui.WHITE, true, -1, true)
		var k := 0.38 if locked else 1.0
		var inner := r - 11.0
		var pts := PackedVector2Array()
		for i in 25:
			pts.append(c + Vector2.from_angle(PI * 0.75 + PI * i / 24.0) * inner)
		draw_circle(c, inner, b.lerp(Ui.PAPER_LOW, 1.0 - k), true, -1, true)
		draw_colored_polygon(pts, a.lerp(Ui.PAPER_LOW, 1.0 - k))
		if locked:
			var fs := 40
			var t := Ui.G_LOCK + str(level)
			var w := Ui.bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(Ui.bold, c + Vector2(-w * 0.5, fs * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.SOFT)
