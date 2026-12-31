class_name Fleet
extends RefCounted
## Makes vehicle meshes. Each type shares one material, colour and lights are instance values.
const PAINTS := {
	"bus": [Color(0.62, 0.012, 0.018)],
	"taxi": [Color(0.012, 0.012, 0.014), Color(0.012, 0.012, 0.014), Color(0.015, 0.02, 0.05), Color(0.10, 0.012, 0.015)],
	"van": [Color(0.75, 0.75, 0.74), Color(0.75, 0.75, 0.74), Color(0.05, 0.10, 0.22), Color(0.10, 0.10, 0.11)],
	"hatch": [Color(0.55, 0.03, 0.03), Color(0.05, 0.13, 0.30), Color(0.72, 0.72, 0.72), Color(0.30, 0.31, 0.33), Color(0.02, 0.02, 0.025), Color(0.55, 0.38, 0.05), Color(0.10, 0.22, 0.17)],
	"saloon": [Color(0.02, 0.02, 0.025), Color(0.33, 0.34, 0.36), Color(0.62, 0.63, 0.64), Color(0.04, 0.06, 0.13), Color(0.12, 0.10, 0.09), Color(0.16, 0.02, 0.03)],
	"police": [Color(0.75, 0.76, 0.78)],
	"moto": [Color(0.03, 0.03, 0.035), Color(0.45, 0.03, 0.03), Color(0.65, 0.65, 0.63)],
}
var meta: Dictionary
var meshes := {}

func _init() -> void:
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/vehicles.json"))
	var sc: Node3D = (load("res://assets/vehicles.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		var w: Array = meta[n].wheels
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/vehicle.gdshader")
		mat.set_shader_parameter("atlas", load("res://assets/world/vehicle_atlas.jpg"))
		mat.set_shader_parameter("axle", Vector3(w[0][2], w[-1][2], w[0][3]))
		m.mesh.surface_set_material(0, mat)
		meshes[n] = m.mesh
	sc.free()

func make(n: String, seed_ := 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = meshes[n]
	var c: Color = PAINTS[n][seed_ % PAINTS[n].size()]
	c = c.linear_to_srgb()
	c.a = 1.0 if n == "bus" else 0.76
	m.set_instance_shader_parameter("paint", c)
	return m
