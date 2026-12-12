class_name MistTide
extends Node3D
## A low wall of mist that sweeps across the boss arena. Jump over it.

var player: Player
var terrain: Terrain
var direction := 1.0
var speed := 8.0
var damage := 14

var _t := 0.0
var _life := 2.2
var _hit := false


func _apply_data() -> void:
	var d := Content.enemy("mist_tide")
	if d == null:
		return
	if d.speed > 0.0:
		speed = d.speed
	if d.damage >= 0:
		damage = d.damage
	if d.life > 0.0:
		_life = d.life


func _ready() -> void:
	_apply_data()
	add_to_group("mist_tide")
	var shader: Shader = load("res://shaders/seal.gdshader")
	for i in 2:
		var q := QuadMesh.new()
		q.size = Vector2(7.0, 1.25)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tint", Color(0.55, 0.42, 1.0, 0.62 if i == 0 else 0.36))
		mat.set_shader_parameter("flow", 0.16)
		mat.set_shader_parameter("fade", 1.0)
		var wall := MeshInstance3D.new()
		wall.mesh = q
		wall.material_override = mat
		wall.position = Vector3(0.08 * float(i), 0.62, 0)
		wall.rotation.y = PI * 0.5
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wall)


func _process(delta: float) -> void:
	if Engine.get_meta("lanternfall_dialogue_safe", false):
		return
	_t += delta
	if terrain == null:
		queue_free()
		return
	var x := global_position.x + direction * speed * delta
	var pz := terrain.path_z(x)
	global_position = Vector3(x, terrain.ground_height(x, pz), pz)
	if _t >= _life:
		queue_free()
		return
	if _hit or player == null:
		return
	var pg := terrain.ground_height(player.global_position.x, player.global_position.z)
	if absf(player.global_position.x - x) < 0.95 and absf(player.global_position.z - pz) < 3.6 and player.global_position.y < pg + 1.1:
		_hit = true
		player.take_damage(damage, global_position)
