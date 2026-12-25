class_name SkyShow
extends Node3D
## What the weather looks like: rain and its splashes, thicker snow, mist, wind, heat, the rainbow
## and shooting stars. The rules live in `Weather`, this node only turns them into pictures.

signal star_landed(at: Vector3)

const FADE := 9.0

var world: World
var rig: CameraRig
var life: Life
var fx: Fx
var kind := ""
var rain := 0.0
var drops := 620
var _rain: MultiMeshInstance3D
var _rain_mat: ShaderMaterial
var _rings: MultiMeshInstance3D
var _ring_i := 0
var _ring_wait := 0.0
var _bow: MeshInstance3D
var _bow_mat: ShaderMaterial
var _bow_show := 0.0
var _stars: Array = []                 # [node, from, to, t, life, lands]
var _star_wait := 2.0
var _wind := 1.0
var _gust := 0.0
var _leaf_wait := 0.0
var rng := RandomNumberGenerator.new()


func setup(w: World, r: CameraRig, l: Life, f: Fx, quality := 1.0) -> void:
	world = w
	rig = r
	life = l
	fx = f
	drops = int(620 * quality)
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = load("res://assets/shaders/rain.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_rain = _layer(q, _rain_mat, drops, false)
	var rm := ShaderMaterial.new()
	rm.shader = load("res://assets/shaders/ring.gdshader")
	var p := PlaneMesh.new()
	p.size = Vector2(0.55, 0.55)
	_rings = _layer(p, rm, 72, true)
	for i in 72:
		_rings.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -50, 0)))
	_bow_mat = ShaderMaterial.new()
	_bow_mat.shader = load("res://assets/shaders/rainbow.gdshader")
	_bow = MeshInstance3D.new()
	_bow.mesh = _arch(0.80, 0.20, 56)
	_bow.material_override = _bow_mat
	_bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bow.visible = false
	add_child(_bow)


func _layer(m: Mesh, mat: Material, n: int, custom: bool) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if custom:
		Models.custom(mm)
	mm.mesh = m
	Life.fill(mm, n)
	Models.whiten(mm)
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -60, -20), Vector3(140, 90, 140))
	mi.visible = false
	add_child(mi)
	return mi


static func _arch(r: float, w: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		var a := PI * i / n
		for k in 2:
			st.set_uv(Vector2(float(i) / n, k))
			st.add_vertex(Vector3(-cos(a) * (r + w * k), sin(a) * (r + w * k), 0))
	for i in n:
		for q: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + q)
	return st.commit()


## Switches to another spell; `instant` is for loading a town and for pictures.
func show_kind(k: String, instant := false) -> void:
	kind = k
	if instant:
		for i in 60:
			_step(0.5)


func _process(dt: float) -> void:
	if world == null:
		return
	_step(minf(dt, 0.1))
	if _bow.visible:
		# like a real one it moves along with whoever is watching: always over the far end of the view
		var c := rig.cam
		var depth := rig.dist + 15.0
		var hh := depth * tan(deg_to_rad(c.fov) * 0.5)
		var size := get_viewport().get_visible_rect().size
		var hw := hh * size.x / size.y
		if c.keep_aspect == Camera3D.KEEP_WIDTH:
			hw = hh
			hh = hw * size.y / size.x
		var b := c.global_basis
		_bow.global_transform = Transform3D(Basis(b.x * hw * 1.12, b.y * hh * 0.46, b.z), c.global_position - b.z * depth + b.y * hh * 0.36)
	_draw_rain(dt)
	_meteors(dt)
	_wind_play(dt)


func _step(dt: float) -> void:
	var a := world.atmosphere
	a.view_dist = rig.dist
	rain = move_toward(rain, 1.0 if kind == "rain" else 0.0, dt / FADE)
	a.cloud = move_toward(a.cloud, {"rain": 1.0, "snowfall": 0.75, "fog": 0.35, "rainbow": 0.12}.get(kind, 0.0), dt / FADE)
	# the ground stays wet for a while after the last drop
	a.wet = move_toward(a.wet, 1.0 if kind == "rain" else 0.0, dt / (14.0 if kind == "rain" else 45.0))
	a.haze = move_toward(a.haze, 1.0 if kind == "fog" else (0.22 if kind == "snowfall" else 0.0), dt / 12.0)
	a.heat = move_toward(a.heat, 1.0 if kind == "heat" else 0.0, dt / FADE)
	_wind = move_toward(_wind, {"breeze": 2.7, "rain": 1.35, "heat": 0.45, "fog": 0.3, "stars": 0.5}.get(kind, 1.0), dt * 0.28)
	life.thick = move_toward(life.thick, 1.0 if kind == "snowfall" else 0.0, dt / FADE)
	life.gale = move_toward(life.gale, 1.0 if kind == "breeze" else 0.0, dt / FADE)
	_bow_show = move_toward(_bow_show, 1.0 if kind == "rainbow" else 0.0, dt / (7.0 if kind == "rainbow" else 10.0))
	_bow.visible = _bow_show > 0.001
	_bow_mat.set_shader_parameter("show", _bow_show)


func _draw_rain(dt: float) -> void:
	_rain.visible = rain > 0.01
	_rings.visible = world.atmosphere.wet > 0.05
	if not _rain.visible:
		return
	var f := rig.focus
	var span := clampf(rig.dist * 1.15, 24.0, 60.0)
	_rain_mat.set_shader_parameter("focus", f)
	_rain_mat.set_shader_parameter("box", Vector3(span, 15.0, span))
	_rain_mat.set_shader_parameter("amount", rain)
	_ring_wait -= dt
	if _ring_wait > 0.0:
		return
	_ring_wait = 0.05
	for i in int(ceilf(8.0 * rain)):
		var p := Vector2(f.x, f.z) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * span * 0.8
		var t := Vector2i(p)
		if not world.map.inside(t):
			continue
		var water := world.map.has_flag(t, WorldMap.WATER)
		var y := -0.18 if water else world.map.ground(p) + 0.03
		_ring_i = (_ring_i + 1) % 72
		_rings.multimesh.set_instance_transform(_ring_i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.55, 1.1)), Vector3(p.x, y, p.y)))
		_rings.multimesh.set_instance_custom_data(_ring_i, Color(world.atmosphere.city_time, 0, 0, 0))


## Gusts: strength breathes, a handful of leaves races over the roofs.
func _wind_play(dt: float) -> void:
	_gust += dt
	var a := world.atmosphere
	a.wind = _wind * (1.0 + 0.28 * sin(_gust * 0.7) * sin(_gust * 0.23 + 1.0))
	if kind != "breeze":
		return
	_leaf_wait -= dt
	if _leaf_wait <= 0.0:
		_leaf_wait = rng.randf_range(0.5, 1.4)
		var side := Vector3(-0.8, 0, -0.6)
		var across := Vector3(0.6, 0, -0.8) * rng.randf_range(-12, 12)
		fx.gust(rig.focus + side * rng.randf_range(4.0, 14.0) + across + Vector3(0, rng.randf_range(0.8, 3.5), 0), Vector3(0.8, 0, 0.6), rng.randi_range(1, 3), a.season)


func _meteors(dt: float) -> void:
	if kind == "stars" and world.atmosphere.night_amount > 0.4:
		_star_wait -= dt
		if _star_wait <= 0.0:
			_star_wait = rng.randf_range(1.6, 5.0)
			_launch(rng.randf() < 0.12)
	for i in range(_stars.size() - 1, -1, -1):
		var e: Array = _stars[i]
		e[3] += dt
		var k: float = e[3] / e[4]
		var n: MeshInstance3D = e[0]
		if k >= 1.0:
			if e[5]:
				fx.sparkle(e[2], 18, 0.8)
				star_landed.emit(e[2])
			n.queue_free()
			_stars.remove_at(i)
			continue
		n.position = (e[1] as Vector3).lerp(e[2], k)
		(n.material_override as ShaderMaterial).set_shader_parameter("show", smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.8, 1.0, k) * (0.0 if e[5] else 1.0)))


func _launch(lands: bool) -> void:
	var yaw := rig.cam.global_rotation.y
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var back := Vector3(-sin(yaw), 0, -cos(yaw))
	var from: Vector3
	var to: Vector3
	if lands:
		var t := Vector3(rig.focus.x + rng.randf_range(-4, 4), 0, rig.focus.z + rng.randf_range(-3, 3))
		t.y = world.map.ground(Vector2(t.x, t.z)) + 0.4
		to = t
		from = t - right * 9.0 + back * 6.0 + Vector3(0, 13, 0)
	else:
		from = rig.focus + back * rng.randf_range(4, 16) + right * rng.randf_range(-12, 4) + Vector3(0, rng.randf_range(9, 13), 0)
		to = from + right * rng.randf_range(8, 13) - Vector3(0, rng.randf_range(3, 6), 0) + back * rng.randf_range(-2, 3)
	var q := QuadMesh.new()
	q.size = Vector2(4.4, 0.5)
	q.center_offset = Vector3(-2.2, 0, 0)
	var n := MeshInstance3D.new()
	n.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/meteor.gdshader")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var d := (to - from).normalized()
	var look := rig.cam.global_basis.z
	var up := look.cross(d).normalized()
	n.basis = Basis(d, up, d.cross(up).normalized())
	n.position = from
	_stars.append([n, from, to, 0.0, from.distance_to(to) / rng.randf_range(13.0, 18.0), lands])
