class_name Fx
extends Node3D
## Pooled bursts: dust puffs, confetti, seeds, hearts, sparkles. Plain CPU arrays feeding MultiMeshes.

class Bit:
	var pos: Vector3
	var vel: Vector3
	var age := 0.0
	var life := 1.0
	var size := 0.1
	var spin := 0.0
	var axis := Vector3.UP
	var angle := 0.0
	var tint := Color(1, 1, 1, 0)
	var weight := 0.0          # gravity
	var drag := 1.0
	var grow := 0.0            # 0 pops in and shrinks, 1 swells like dust

const CAP := 128
const PARTY := [Color("e8574a"), Color("f2b23c"), Color("4aa79a"), Color("5b93c4"), Color("f7a5a0"), Color("8cbf55")]
var _bits := {}
var _sets := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/burst.gdshader")
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 8
	puff.rings = 5
	var chip := QuadMesh.new()
	chip.size = Vector2(1.0, 0.6)
	var meshes := {"puff": puff, "chip": chip, "seed": Models.mesh("goods", "seeds"), "heart": Models.mesh("goods", "heart"), "star": Models.mesh("goods", "star"), "leaf": Models.mesh("critters", "leaf"), "drop": puff, "note": Models.mesh("street", "note")}
	for k: String in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		Models.custom(mm)
		mm.mesh = meshes[k]
		mm.instance_count = CAP
		Models.whiten(mm)
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		if k in ["puff", "drop"]:
			var soft: ShaderMaterial = mat.duplicate()
			soft.set_shader_parameter("opacity", 0.62)
			mi.material_override = soft
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-20, -10, -20), Vector3(140, 40, 140))
		add_child(mi)
		_sets[k] = mm
		_bits[k] = []


func _bit(kind: String, pos: Vector3, vel: Vector3, life: float, size: float) -> Bit:
	var b := Bit.new()
	b.pos = pos
	b.vel = vel
	b.life = life
	b.size = size
	b.axis = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	b.angle = rng.randf() * TAU
	if _bits[kind].size() < CAP:
		_bits[kind].append(b)
	return b


## Dust ring when something lands or grows out of the ground.
func dust(at: Vector3, radius := 1.0, n := 12, tint := Color("e3cfa6")) -> void:
	for i in n:
		var a := i * TAU / n + rng.randf() * 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var b := _bit("puff", at + d * radius * 0.8 + Vector3(0, 0.12, 0), d * rng.randf_range(0.8, 1.6) + Vector3(0, rng.randf_range(0.2, 0.7), 0), rng.randf_range(0.45, 0.8), rng.randf_range(0.18, 0.34))
		b.tint = Color(tint, 1.0)
		b.drag = 3.5
		b.grow = 1.0


func confetti(at: Vector3, n := 40, power := 1.0) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var b := _bit("chip", at, Vector3(cos(a) * rng.randf_range(0.6, 2.2), rng.randf_range(3.0, 5.6), sin(a) * rng.randf_range(0.6, 2.2)) * power, rng.randf_range(1.5, 2.5), rng.randf_range(0.10, 0.17))
		b.tint = Color(PARTY[i % PARTY.size()].srgb_to_linear(), 1.0)
		b.weight = 4.2
		b.drag = 1.3
		b.spin = rng.randf_range(5, 13)


func seeds(at: Vector3, n := 8) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var b := _bit("seed", at, Vector3(cos(a) * rng.randf_range(0.3, 1.1), rng.randf_range(2.4, 3.8), sin(a) * rng.randf_range(0.3, 1.1)), rng.randf_range(0.8, 1.2), 0.42)
		b.weight = 7.0
		b.spin = rng.randf_range(3, 8)


func hearts(at: Vector3, n := 5) -> void:
	for i in n:
		var b := _bit("heart", at + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.6, 1.1), rng.randf_range(-0.2, 0.2)), rng.randf_range(1.1, 1.7), rng.randf_range(0.28, 0.42))
		b.axis = Vector3.UP
		b.angle = PI * 0.25
		b.spin = rng.randf_range(-1.5, 1.5)


func sparkle(at: Vector3, n := 6, radius := 0.5) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var b := _bit("star", at + Vector3(cos(a), rng.randf_range(0.0, 0.8), sin(a)) * radius, Vector3(0, rng.randf_range(0.3, 0.8), 0), rng.randf_range(0.5, 1.0), rng.randf_range(0.10, 0.20))
		b.spin = 5.0


## Music in the air.
func notes(at: Vector3, n := 1) -> void:
	for i in n:
		var b := _bit("note", at + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)), Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.5, 0.8), rng.randf_range(-0.25, 0.25)), rng.randf_range(1.2, 1.9), rng.randf_range(0.8, 1.2))
		b.tint = Color(PARTY[rng.randi() % PARTY.size()].srgb_to_linear(), 1.0)
		b.axis = Vector3.UP
		b.angle = PI * 0.25 + rng.randf_range(-0.4, 0.4)


## Sparks of a campfire.
func embers(at: Vector3, n := 4) -> void:
	for i in n:
		var b := _bit("drop", at + Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)), Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.8, 1.6), rng.randf_range(-0.15, 0.15)), rng.randf_range(0.7, 1.5), rng.randf_range(0.03, 0.055))
		b.tint = Color(2.4, 1.1, 0.25, 1.0)


func leaves(at: Vector3, n := 8, tint := Color("7cb342")) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var b := _bit("leaf", at + Vector3(0, 0.3, 0), Vector3(cos(a) * rng.randf_range(0.5, 1.6), rng.randf_range(1.6, 3.0), sin(a) * rng.randf_range(0.5, 1.6)), rng.randf_range(0.9, 1.5), rng.randf_range(0.4, 0.7))
		b.tint = Color(tint.srgb_to_linear(), 1.0)
		b.weight = 3.4
		b.drag = 1.6
		b.spin = rng.randf_range(3, 8)


## Leaves or petals carried along by a gust.
func gust(at: Vector3, dir: Vector3, n: int, season: String) -> void:
	for i in n:
		var b := _bit("leaf", at + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.8, 0.8)), dir * rng.randf_range(5.0, 7.5) + Vector3(0, rng.randf_range(0.2, 1.4), 0), rng.randf_range(2.0, 3.2), rng.randf_range(0.34, 0.6))
		b.tint = Color(Color({"spring": "f7b7c5", "summer": "9ccc65", "autumn": "e8963a", "winter": "dfe8f2"}[season]).srgb_to_linear(), 1.0)
		b.weight = 0.35
		b.drag = 0.25
		b.spin = rng.randf_range(4, 10)


func splash(at: Vector3, n := 8) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var b := _bit("drop", at, Vector3(cos(a) * 0.9, rng.randf_range(1.2, 2.2), sin(a) * 0.9), 0.6, 0.12)
		b.tint = Color(0.75, 0.93, 0.97, 1.0)
		b.weight = 6.0


func _process(dt: float) -> void:
	for k: String in _bits:
		var list: Array = _bits[k]
		var mm: MultiMesh = _sets[k]
		if list.is_empty():
			if mm.visible_instance_count > 0:
				mm.visible_instance_count = 0
			continue
		var n := 0
		var i := 0
		while i < list.size():
			var b: Bit = list[i]
			b.age += dt
			if b.age >= b.life:
				list[i] = list[-1]
				list.pop_back()
				continue
			b.vel.y -= b.weight * dt
			b.vel *= exp(-b.drag * dt * 0.5)
			b.pos += b.vel * dt
			b.angle += b.spin * dt
			var f := b.age / b.life
			var s := b.size * (lerpf(0.5, 1.4, sqrt(f)) * (1.0 - smoothstep(0.45, 1.0, f)) if b.grow > 0.5 else minf(f * 8.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, f)))
			mm.set_instance_transform(n, Transform3D(Basis(b.axis, b.angle).scaled(Vector3.ONE * maxf(s, 0.001)), b.pos))
			mm.set_instance_custom_data(n, b.tint)
			n += 1
			i += 1
		mm.visible_instance_count = n


## Forgets everything in flight (used after a time jump).
func clear() -> void:
	for k: String in _bits:
		_bits[k].clear()
