class_name Life
extends Node3D
## Small wild neighbours and the air itself: butterflies, bees, ladybirds, birds, seasonal drift, fireflies.

const DRIFT := {
	"spring": {mesh = "petal", n = 110, fall = 0.55, drift = 0.9, sway = 0.5, scale = 1.7, spin = 1.4},
	"summer": {mesh = "snowflake", n = 34, fall = -0.10, drift = 0.35, sway = 0.8, scale = 1.5, spin = 0.4},
	"autumn": {mesh = "leaf", n = 80, fall = 0.75, drift = 1.0, sway = 0.7, scale = 0.62, spin = 1.6},
	"winter": {mesh = "snowflake", n = 320, fall = 0.85, drift = 0.35, sway = 0.35, scale = 1.9, spin = 0.6},
}

class Critter:
	var kind := ""
	var pos := Vector3.ZERO
	var goal := Vector3.ZERO
	var yaw := 0.0
	var rest := 0.0
	var t := 0.0

var world: World
var rig: CameraRig
var amount := 1.0
var thick := 0.0                     # heavy snowfall
var gale := 0.0                      # strong wind carries more, faster
var _air_time := 0.0
var _air: MultiMeshInstance3D
var _air_mat: ShaderMaterial
var _flies: MultiMeshInstance3D
var _fly_mat: ShaderMaterial
var _sets := {}
var _all: Array[Critter] = []
var _flock: Array[Critter] = []
var _flock_wait := 14.0
var _season := ""
var rng := RandomNumberGenerator.new()


func setup(w: World, r: CameraRig, quality := 1.0) -> void:
	world = w
	rig = r
	amount = quality
	_air_mat = _drift_mat()
	_air = _drift_node(_air_mat)
	_fly_mat = _drift_mat()
	_fly_mat.set_shader_parameter("glow", 1.0)
	_fly_mat.set_shader_parameter("box", Vector3(34, 2.6, 34))
	_fly_mat.set_shader_parameter("fall", 0.02)
	_fly_mat.set_shader_parameter("drift", 0.10)
	_fly_mat.set_shader_parameter("sway", 0.9)
	_fly_mat.set_shader_parameter("scale", 1.35)
	_flies = _drift_node(_fly_mat)
	_flies.multimesh.mesh = Models.mesh("critters", "firefly")
	fill(_flies.multimesh, int(70 * quality))
	for k: String in ["butter_a", "butter_b", "butter_c", "bee", "ladybug", "bird"]:
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Models.mesh("critters", k)
		mm.instance_count = 8
		mm.visible_instance_count = 0
		mi.multimesh = mm
		mi.material_override = Models.world_mat
		mi.custom_aabb = AABB(Vector3(-20, -10, -20), Vector3(140, 40, 140))
		if k != "bird":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_sets[k] = mm
	for i in int(11 * quality) + 3:
		var c := Critter.new()
		c.kind = ["butter_a", "butter_b", "butter_c", "bee", "ladybug"][i % 5]
		c.pos = _spot(c.kind)
		c.goal = _spot(c.kind)
		c.t = rng.randf() * 10.0
		_all.append(c)


func _drift_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/drift.gdshader")
	return m


func _drift_node(m: ShaderMaterial) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -10, -20), Vector3(140, 40, 140))
	add_child(mi)
	return mi


## New instances start with an empty matrix and would stay invisible; the shader places them itself.
static func fill(mm: MultiMesh, n: int) -> void:
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)


func _apply_season(s: String) -> void:
	_season = s
	var d: Dictionary = DRIFT[s]
	_air.multimesh.instance_count = 0
	_air.multimesh.mesh = Models.mesh("critters", d.mesh)
	# room for bad weather is kept ready, a clear day shows a part of it
	fill(_air.multimesh, int(d.n * amount * (3.2 if s == "winter" else 1.8)))
	for k: String in ["fall", "drift", "sway", "scale", "spin"]:
		_air_mat.set_shader_parameter(k, d[k])


func _spot(kind: String) -> Vector3:
	var m := world.map
	for i in 12:
		var r: Dictionary = m.regions[rng.randi() % m.regions.size()]
		if not world.unlocked[r.id]:
			continue
		var a := rng.randf() * TAU
		var p := Vector2(r.cx, r.cz) + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * (float(r.r) - 1.5)
		if m.has_flag(Vector2i(p), WorldMap.WALK):
			return Vector3(p.x, m.ground(p) + (0.02 if kind == "ladybug" else rng.randf_range(0.5, 1.5)), p.y)
	return Vector3(48, 1, 66)


func _process(dt: float) -> void:
	if world == null:
		return
	if world.atmosphere.season != _season:
		_apply_season(world.atmosphere.season)
	var f := rig.focus
	var span := clampf(rig.dist * 1.1, 26.0, 62.0)
	var d: Dictionary = DRIFT[_season]
	_air.multimesh.visible_instance_count = int(d.n * amount * (1.0 + (2.2 * thick if _season == "winter" else 0.8 * gale)))
	# the shader multiplies time, so changing speed alone would make every flake jump
	_air_time += dt * (1.6 * gale + 0.9 * thick)
	_air_mat.set_shader_parameter("extra", _air_time)
	_air_mat.set_shader_parameter("focus", f)
	_air_mat.set_shader_parameter("box", Vector3(span, 13.0, span))
	_fly_mat.set_shader_parameter("focus", Vector3(f.x, world.map.ground(Vector2(f.x, f.z)) + 0.15, f.z))
	_fly_mat.set_shader_parameter("box", Vector3(span, 2.6, span))
	var night := world.atmosphere.night_amount
	_flies.visible = night > 0.5 and _season != "winter"
	var count := {}
	var day_life := night < 0.5 and _season != "winter"
	for c in _all:
		c.t += dt
		if day_life:
			_flutter(c, dt)
			_draw(c, count, 1.0 if c.kind != "ladybug" else 1.15)
	_birds(dt, count, night)
	for k: String in _sets:
		_sets[k].visible_instance_count = count.get(k, 0)


func _draw(c: Critter, count: Dictionary, s: float) -> void:
	var n: int = count.get(c.kind, 0)
	if n < 8:
		_sets[c.kind].set_instance_transform(n, Transform3D(Basis(Vector3.UP, c.yaw).scaled(Vector3.ONE * s), c.pos))
		count[c.kind] = n + 1


func _flutter(c: Critter, dt: float) -> void:
	if c.rest > 0.0:
		c.rest -= dt
		return
	var d := c.goal - c.pos
	var flat := Vector2(d.x, d.z).length()
	if flat < 0.25:
		c.goal = _spot(c.kind) if rng.randf() < 0.3 else c.pos + Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		if not world.map.has_flag(Vector2i(int(c.goal.x), int(c.goal.z)), WorldMap.WALK):
			c.goal = _spot(c.kind)
		c.goal.y = world.map.ground(Vector2(c.goal.x, c.goal.z)) + (0.02 if c.kind == "ladybug" else rng.randf_range(0.4, 1.5))
		c.rest = rng.randf_range(0.4, 2.5) if c.kind == "ladybug" else (0.0 if c.kind != "bee" else 0.6)
		return
	var sp := 0.28 if c.kind == "ladybug" else (1.5 if c.kind == "bee" else 0.95)
	var w := 0.0 if c.kind == "ladybug" else 1.0
	c.yaw = lerp_angle(c.yaw, atan2(d.x, d.z) + sin(c.t * 2.3) * 0.7 * w, 1.0 - exp(-dt * 4.0))
	c.pos += Vector3(sin(c.yaw), 0, cos(c.yaw)) * sp * dt
	c.pos.y = lerpf(c.pos.y, c.goal.y + sin(c.t * 5.1) * 0.16 * w, 1.0 - exp(-dt * 2.0))


## A few birds cross the sky every minute or so.
func _birds(dt: float, count: Dictionary, night: float) -> void:
	if _flock.is_empty():
		_flock_wait -= dt
		if _flock_wait <= 0.0 and night < 0.4:
			_flock_wait = rng.randf_range(35.0, 80.0)
			var a := rng.randf() * TAU
			var dir := Vector3(cos(a), 0, sin(a))
			for i in rng.randi_range(2, 4):
				var c := Critter.new()
				c.kind = "bird"
				var side := Vector3(-dir.z, 0, dir.x) * (i - 1.0) * 1.3
				c.pos = rig.focus - dir * (34.0 + absf(i - 1.0) * 1.2) + side + Vector3(0, 8.0 + rng.randf(), 0)
				c.yaw = atan2(dir.x, dir.z)
				c.t = rng.randf() * 4.0
				_flock.append(c)
		return
	for c in _flock:
		c.t += dt
		c.pos += Vector3(sin(c.yaw), 0, cos(c.yaw)) * 5.0 * dt
		c.pos.y += sin(c.t * 1.3) * 0.25 * dt
		_draw(c, count, 1.15)
	if Vector2(_flock[0].pos.x - rig.focus.x, _flock[0].pos.z - rig.focus.z).length() > 60.0:
		_flock.clear()
