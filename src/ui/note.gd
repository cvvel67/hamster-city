class_name Note
extends Btn
## A slip of paper from the board: what the town is saving up for and how far it has got.

const TONES := {"up": Color("fff0a8"), "build": Color("cfe6f3"), "region": Color("d9ecc0")}
var share := 0.0: set = _set_share
var pin_tint := Ui.RED


static func pinned(plan: Dictionary, d := 100.0) -> Note:
	var n := Note.new()
	n.pad = Vector2.ZERO
	n.radius = 14
	n._style(TONES[plan.kind])
	n.custom_minimum_size = Vector2(d, d + 8.0)
	n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.box = Ui.row(0)
	n.box.alignment = BoxContainer.ALIGNMENT_CENTER
	n.box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.box.offset_bottom = -LIP - d * 0.10
	n.add_child(n.box)
	n.box.add_child(Ui.icon(picture(plan), d * 0.66))
	n.share = Game.city.shelf.share(plan)
	return n


static func picture(plan: Dictionary) -> String:
	match String(plan.kind):
		"up":
			var b: Building = Game.city.by_id.get(int(plan.what))
			return Ui.building_icon(b.type, b.level + 1) if b else "hammer"
		"build":
			return Ui.building_icon(plan.what, 1)
	return "r_" + String(plan.what)


## What it says: "Młyn, poziom 6"
static func words(plan: Dictionary) -> String:
	match String(plan.kind):
		"up":
			var b: Building = Game.city.by_id.get(int(plan.what))
			return Loc.t("plans.up", [Loc.t("b." + b.type), b.level + (2 if b.phase == Building.Phase.UPGRADING else 1)]) if b else ""
		"build":
			return Loc.t("plans.build", [Loc.t("b." + String(plan.what))])
	return Loc.t("plans.region", [Loc.t("reg." + String(plan.what))])


func _set_share(v: float) -> void:
	if absf(v - share) > 0.004:
		share = v
		queue_redraw()


func _draw() -> void:
	super()
	var low := 6.0 if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else 0.0
	var h := size.x * 0.10
	var r := Rect2(size.x * 0.13, size.y - LIP - h * 2.0 + low, size.x * 0.74, h)
	draw_style_box(Ui.flat(Color(Ui.INK, 0.14), int(h * 0.5)), r)
	if share > 0.02:
		draw_style_box(Ui.flat(Ui.GREEN if share < 1.0 else Ui.ORANGE, int(h * 0.5)), Rect2(r.position, Vector2(maxf(r.size.x * share, h), h)))
	# the pin
	var p := Vector2(size.x * 0.5, 5.0 + low)
	draw_circle(p + Vector2(2, 5), size.x * 0.085, Color(Ui.INK, 0.18), true, -1, true)
	draw_circle(p, size.x * 0.095, Ui.darker(pin_tint), true, -1, true)
	draw_circle(p - Vector2(0, 2), size.x * 0.080, pin_tint, true, -1, true)
	draw_circle(p - Vector2(size.x * 0.025, size.x * 0.040), size.x * 0.024, Color(1, 1, 1, 0.75), true, -1, true)
