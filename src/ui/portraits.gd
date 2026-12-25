class_name Portraits
extends SubViewport
## Photo booth: one viewport holds the bust of every hamster the interface has asked for,
## each in its own cell of a 12 x 12 grid. It renders only when a new face shows up.

const GRID := 12
const CELL := 128

static var booth: Portraits

var mat: ShaderMaterial
var _slot := {}                       # key -> cell
var _agent := {}                      # key -> Agent
var _used := {}                       # key -> last use
var _tick := 0
var _body: MultiMeshInstance3D
var _gear := {}                       # gear name -> MultiMeshInstance3D
var _names: Array = []
var _tops := PackedFloat32Array()     # how high each piece of gear reaches on a standing hamster
var _dirty := false


func _ready() -> void:
	booth = self
	size = Vector2i(GRID * CELL, GRID * CELL)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	mat = Models.hamster_mat.duplicate()
	mat.set_shader_parameter("studio", 1.0)
	mat.set_shader_parameter("cells", float(GRID))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.light_energy = 0.95
	sun.light_color = Color("fff0d6")
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = GRID
	cam.position = Vector3(GRID * 0.5, -GRID * 0.5, 10)
	cam.near = 1.0
	cam.far = 20.0
	add_child(cam)
	cam.make_current()
	_body = _layer(Models.mesh("hamster", "near"))
	_names = Models.meshes("hamster_gear").keys()
	for n: String in _names:
		_tops.append(Models.mesh("hamster_gear", n).get_aabb().end.y)


func _exit_tree() -> void:
	if booth == self:
		booth = null


func _layer(m: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	Models.custom(mm)
	mm.mesh = m
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.custom_aabb = AABB(Vector3(-2, -GRID - 2, -4), Vector3(GRID + 4, GRID + 4, 8))
	add_child(n)
	return n


## Texture region with the wanted face. `wear` lists gear names, hats included.
func face(key: String, look: int, wear: Array) -> AtlasTexture:
	_tick += 1
	var fresh := not _slot.has(key)
	if fresh:
		_slot[key] = _free_cell()
		var a := Agent.new()
		_agent[key] = a
	var ag: Agent = _agent[key]
	var gears := PackedInt32Array()
	for w: String in wear:
		var i := _names.find(w)
		if i >= 0:
			gears.append(i)
	if fresh or ag.look != look or ag.extras != gears:
		ag.look = look
		ag.extras = gears
		ag.clip = Agent.IDLE
		ag.phase = fposmod(look * 0.37, 2.0)
		ag.yaw = 0.30 if look % 2 else -0.24
		# tall hats: step back a little so that nothing is cut off at the top
		var top := 0.97
		for i in gears:
			top = maxf(top, _tops[i] + 0.03)
		ag.size = 1.16 / (1.0 + (top - 0.97) * 0.8)
		var c: int = _slot[key]
		ag.pos = Vector3(c % GRID + 0.5, -(c / GRID) - 0.5 - maxf(0.66, top * ag.size - 0.485), 0)
		_dirty = true
	_used[key] = _tick
	var t := AtlasTexture.new()
	t.atlas = get_texture()
	t.region = Rect2((_slot[key] % GRID) * CELL, (_slot[key] / GRID) * CELL, CELL, CELL)
	return t


func _free_cell() -> int:
	var taken := {}
	for k: String in _slot:
		taken[_slot[k]] = k
	for i in GRID * GRID:
		if not taken.has(i):
			return i
	var old := ""
	for k: String in _slot:
		if old == "" or _used[k] < _used[old]:
			old = k
	var c: int = _slot[old]
	_slot.erase(old)
	_agent.erase(old)
	_used.erase(old)
	return c


func _process(_dt: float) -> void:
	if not _dirty:
		return
	_dirty = false
	var buf := PackedFloat32Array()
	var by := {}
	for k: String in _agent:
		var a: Agent = _agent[k]
		a.write()
		buf.append_array(a.data)
		for g in a.extras:
			if not by.has(g):
				by[g] = PackedFloat32Array()
			by[g].append_array(a.data)
	_fill(_body, buf)
	for g: int in _gear:
		_gear[g].visible = by.has(g)
	for g: int in by:
		if not _gear.has(g):
			_gear[g] = _layer(Models.mesh("hamster_gear", _names[g]))
		_fill(_gear[g], by[g])
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _fill(n: MultiMeshInstance3D, buf: PackedFloat32Array) -> void:
	n.multimesh.instance_count = buf.size() / Agent.width
	n.multimesh.buffer = buf


## What a resident wears right now, same rules as in the streets. Things that tower over the head
## stay out of the picture, the face would become tiny.
static func wear_of(r: Resident) -> Array:
	var out := []
	var hat := Game.city.wardrobe.hat_of(r) if Game.city else ""
	if hat != "":
		out.append(hat)
	for w in r.wear:
		if w not in ["balloon", "parasol", "wings"]:
			out.append(w)
	return out
