class_name Warmup
extends Node3D
## Shows one tiny sample of every material behind the opening picture. A browser prepares a material only
## when it is first seen; without this the picture would stop for seconds in the middle of play.

const MESH := ["backdrop3d", "world", "world_site", "terrain", "water", "glass", "fall", "plot", "rainbow", "meteor"]
const MANY := ["world", "cover", "hamster", "statue", "burst", "drift", "rain", "ring", "bubble"]
const SOLID := ["world", "world_site", "hamster", "statue", "terrain"]
const LAYER := 1 << 18


## Goes through the list one picture at a time; tell(share) is called after each. Meanwhile the camera
## and the sun see nothing but the samples, so the town does not ask for everything at once.
func run(cam: Camera3D, sun: DirectionalLight3D, tell: Callable) -> void:
	var before := [cam.cull_mask, sun.shadow_caster_mask, sun.layers]
	cam.cull_mask = LAYER
	sun.shadow_caster_mask = LAYER
	sun.layers = LAYER                # a camera only knows the lights of the layers it sees
	cam.add_child(self)
	position = Vector3(0, 0, -8.0)
	var all := []
	for s: String in MESH:
		all.append([s, false])
	for s: String in MANY:
		all.append([s, true])
	for i in all.size():
		_sample(all[i][0], all[i][1], Vector3((i % 5 - 2) * 0.3, (i / 5 - 1.5) * 0.3, 0))
		await get_tree().process_frame
		await get_tree().process_frame
		tell.call((i + 1.0) / all.size())
	cam.cull_mask = before[0]
	sun.shadow_caster_mask = before[1]
	sun.layers = before[2]
	queue_free()


func _sample(shader: String, many: bool, at: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.05
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/%s.gdshader" % shader)
	var n: GeometryInstance3D
	if many:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		Models.custom(mm)
		mm.mesh = box
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D())
		Models.whiten(mm)
		n = MultiMeshInstance3D.new()
		n.multimesh = mm
	else:
		n = MeshInstance3D.new()
		n.mesh = box
	n.material_override = mat
	n.custom_aabb = AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shader in SOLID else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	n.layers = LAYER
	add_child(n)
