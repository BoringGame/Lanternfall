class_name Terrain
extends Node3D
## Procedural height-field mountain terrace: a lantern-lit path on a ledge,
## a village terrace above it, and a cliff dropping away in front.

const X_MIN := -54.0
const X_MAX := 114.0
const Z_MIN := -34.0
const Z_MAX := 8.0
const CELL := 0.7

var mesh_instance: MeshInstance3D
var body: StaticBody3D
var mesh: ArrayMesh

var shader_mat: ShaderMaterial


func _ready() -> void:
	_build()


func path_z(x: float) -> float:
	return 2.3 * sin(x * 0.085) + 1.0 * sin(x * 0.23 + 1.7)


func ground_height(x: float, z: float) -> float:
	var d := z - path_z(x)
	var h := 0.10 * sin(x * 1.1) * cos(z * 1.5) + 0.05 * sin(x * 2.3 + z * 0.7)
	if x > 36.0:
		var s := clampf((x - 36.0) / 11.0, 0.0, 1.0)
		h += smoothstep(0.0, 1.0, s) * 5.2

	if x > 60.0:
		var t := clampf((x - 60.0) / 8.0, 0.0, 1.0)
		var roll := 0.9 * sin((x - 60.0) * 0.16) + 0.35 * sin(x * 0.33 + 1.0)
		h += smoothstep(0.0, 1.0, t) * roll

	if d < -2.4:
		var t: float = clamp((-d - 2.4) / 3.2, 0.0, 1.0)
		h += smoothstep(0.0, 1.0, t) * 2.4
		h += (sin(x * 0.55 + z * 0.4) * 0.45 + sin(x * 1.7 + 1.0) * 0.2) * sin(t * PI)
		var u: float = clamp((-d - 8.0) / 14.0, 0.0, 1.0)
		h += smoothstep(0.0, 1.0, u) * 1.6
		var w: float = clamp((-d - 22.0) / 10.0, 0.0, 1.0)
		h += smoothstep(0.0, 1.0, w) * 1.0
		h += sin(x * 0.42 + z * 0.31) * 0.7 * u
	elif d > 2.4:
		var t: float = clamp((d - 2.4) / 3.2, 0.0, 1.0)
		h -= smoothstep(0.0, 1.0, t) * 13.5
		h += sin(x * 0.8 + z * 0.6) * 0.5 * sin(t * PI)
	return h


func slope(x: float, z: float) -> float:
	var e := 0.35
	var hx := ground_height(x + e, z) - ground_height(x - e, z)
	var hz := ground_height(x, z + e) - ground_height(x, z - e)
	return sqrt(hx * hx + hz * hz) / (2.0 * e)


func _build() -> void:
	var nx := int(round((X_MAX - X_MIN) / CELL)) + 1
	var nz := int(round((Z_MAX - Z_MIN) / CELL)) + 1

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	verts.resize(nx * nz)
	normals.resize(nx * nz)
	uvs.resize(nx * nz)
	colors.resize(nx * nz)

	for iz in nz:
		var z := Z_MIN + float(iz) * CELL
		for ix in nx:
			var x := X_MIN + float(ix) * CELL
			var idx := iz * nx + ix
			var y := ground_height(x, z)
			verts[idx] = Vector3(x, y, z)

			var e := CELL * 0.5
			var hx := ground_height(x + e, z) - ground_height(x - e, z)
			var hz := ground_height(x, z + e) - ground_height(x, z - e)
			normals[idx] = Vector3(-hx / (2.0 * e), 1.0, -hz / (2.0 * e)).normalized()
			uvs[idx] = Vector2(x, z)

			var d := z - path_z(x)
			var path := smoothstep(3.5, 1.7, abs(d))
			var dry := Art.fbm((x + 60.0) / 40.0, (z + 60.0) / 40.0, 4, 301, 3)
			var rocky := 0.0
			if d > 2.2:
				rocky = clamp((d - 2.2) / 1.4, 0.0, 1.0)
			colors[idx] = Color(path, dry * 0.5, rocky)

	var indices := PackedInt32Array()
	indices.resize((nx - 1) * (nz - 1) * 6)
	var k := 0
	for iz in nz - 1:
		for ix in nx - 1:
			var a := iz * nx + ix
			var b := a + 1
			var c := a + nx
			var d := c + 1
			indices[k] = a
			indices[k + 1] = b
			indices[k + 2] = c
			indices[k + 3] = b
			indices[k + 4] = d
			indices[k + 5] = c
			k += 6

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	shader_mat = ShaderMaterial.new()
	shader_mat.shader = load("res://shaders/terrain.gdshader")
	shader_mat.set_shader_parameter("tex_grass", Art.grass_tex())
	shader_mat.set_shader_parameter("tex_dirt", Art.dirt_tex())
	shader_mat.set_shader_parameter("tex_rock", Art.rock_tex())

	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "TerrainMesh"
	mesh_instance.mesh = mesh
	mesh_instance.material_override = shader_mat
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_instance)

	body = StaticBody3D.new()
	body.name = "TerrainBody"
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	add_child(body)
