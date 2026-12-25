extends Node
## Autoload `Models`: cached access to generated meshes and the handful of shared materials.

var _cache := {}
var world_mat: ShaderMaterial
var leaf_mat: ShaderMaterial
var hamster_mat: ShaderMaterial
var site_mat: ShaderMaterial
var statue_mat: ShaderMaterial
var compat := false                    # the browser renderer: OpenGL instead of Vulkan


func _enter_tree() -> void:
	compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if compat:
		Agent.width = 20
	world_mat = _mat("world")
	leaf_mat = _mat("cover")
	hamster_mat = _mat("hamster")
	site_mat = _mat("world_site")
	statue_mat = _mat("statue")


func _mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/%s.gdshader" % n)
	return m


## Instances with custom data. The browser renderer also needs a colour for each, otherwise it
## multiplies the vertex colours by whatever lies in memory.
func custom(mm: MultiMesh) -> void:
	mm.use_custom_data = true
	mm.use_colors = compat


func whiten(mm: MultiMesh) -> void:
	if compat and mm.use_colors:
		for i in mm.instance_count:
			mm.set_instance_color(i, Color.WHITE)


## All meshes of a model file, keyed by node name.
func meshes(model: String) -> Dictionary:
	if not _cache.has(model):
		var out := {}
		var path := "res://assets/models/%s.glb" % model
		if not ResourceLoader.exists(path):
			path = "res://assets/world/%s.glb" % model
		var ps: PackedScene = load(path)
		if ps == null:
			push_error("Missing model " + model)
			return out
		var sc := ps.instantiate()
		for mi: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
			out[String(mi.name)] = mi.mesh
		sc.free()
		_cache[model] = out
	return _cache[model]


func mesh(model: String, node := "") -> Mesh:
	var d := meshes(model)
	if node == "":
		node = model
	if not d.has(node):
		return d.values()[0] if d.size() else null
	return d[node]


func instance(model: String, node := "", mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(model, node)
	mi.material_override = mat if mat else world_mat
	return mi
