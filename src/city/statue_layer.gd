class_name StatueLayer
extends Node3D
## The figures on the plinths: a chosen resident in one frozen moment, cast in metal together with hat,
## scarf and whatever the paws are holding.

const TOP := 0.95                     # height of the plinth
const SIZE := 1.30
const TURN := 0.45                    # figures look a little past the plaque, towards whoever is watching
const POSE := {                       # clip, moment of the movement, things held
	"wave": [Agent.WAVE, 0.157, []],
	"proud": [Agent.POSE, 0.75, []],
	"work": [Agent.HAMMER, 0.160, ["hammer"]],
	"music": [Agent.STRUM, 0.5, ["banjo"]],
	"flag": [Agent.TALK, 1.309, ["flag"]],
	"read": [Agent.READ, 0.8, ["c_book"]],
}

var city: City
var layer: DecorLayer
var _sets := {}                       # "" for bodies or name of a piece of gear -> MultiMeshInstance3D


func setup(c: City, l: DecorLayer) -> void:
	city = c
	layer = l


func sync() -> void:
	var by := {}
	for d in city.statues.all():
		if not layer.items.has(int(d.id)) or not d.has("look"):
			continue
		var a := agent(d, layer.items[int(d.id)][1].origin)
		var gear: Array = d.get("wear", []) + POSE[d.pose][2]
		for n: String in [""] + gear:
			if n != "" and not Models.meshes("hamster_gear").has(n):
				continue
			if not by.has(n):
				by[n] = PackedFloat32Array()
			by[n].append_array(a.data)
	for n: String in _sets:
		_sets[n].visible = by.has(n)
	for n: String in by:
		if not _sets.has(n):
			_sets[n] = _figure(n)
		var mm: MultiMesh = _sets[n].multimesh
		mm.instance_count = by[n].size() / Agent.width
		mm.buffer = by[n]


static func agent(d: Dictionary, at: Vector3) -> Agent:
	var p: Array = POSE[d.pose]
	var a := Agent.new()
	a.look = int(d.look)
	a.clip = p[0]
	a.prev = p[0]
	a.phase = p[1]
	a.yaw = int(d.rot) * PI * 0.5 + TURN
	a.size = SIZE
	a.pos = at + Vector3(0, TOP, 0)
	a.write()
	a.data[Agent.width - 1] = float(d.metal)
	return a


func _figure(n: String) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	Models.custom(mi.multimesh)
	mi.multimesh.mesh = Models.mesh("hamster", "near") if n == "" else Models.mesh("hamster_gear", n)
	mi.material_override = Models.statue_mat
	mi.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(120, 30, 120))
	if n != "":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
