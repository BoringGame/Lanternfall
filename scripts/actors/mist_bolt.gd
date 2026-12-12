class_name MistBolt
extends Node3D
## A slow, telegraphed mist bolt fired by the Mist Crow. It travels in a
## straight line and can be dodged or i-framed through with a dash.

var player: Player
var terrain: Terrain
var velocity := Vector3.ZERO
var damage := 8
var life := 2.2

var sprite: Sprite3D
var light: OmniLight3D
var _t := 0.0
var _dead := false


func _apply_data() -> void:
	var d := Content.enemy("mist_bolt")
	if d == null:
		return
	if d.damage >= 0:
		damage = d.damage
	if d.life > 0.0:
		life = d.life


func _ready() -> void:
	_apply_data()
	add_to_group("enemy_bolts")

	sprite = Sprite3D.new()
	sprite.name = "Bolt"
	sprite.texture = Art.glow_tex()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.pixel_size = 0.013
	sprite.modulate = Color(0.62, 0.88, 1.0, 0.95)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Art.glow_tex()
	m.albedo_color = Color(0.55, 0.84, 1.0, 0.8)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sprite.material_override = m
	add_child(sprite)

	var core := Sprite3D.new()
	core.name = "Core"
	core.texture = Art.glow_tex()
	core.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	core.shaded = false
	core.pixel_size = 0.006
	core.modulate = Color(0.9, 0.97, 1.0, 0.95)
	var cm := m.duplicate() as StandardMaterial3D
	cm.albedo_color = Color(0.85, 0.95, 1.0, 0.9)
	core.material_override = cm
	add_child(core)

	light = OmniLight3D.new()
	light.light_color = Color(0.55, 0.8, 1.0)
	light.light_energy = 1.6
	light.omni_range = 3.0
	light.shadow_enabled = false
	add_child(light)


func _process(delta: float) -> void:
	if _dead:
		return
	if Engine.get_meta("lanternfall_dialogue_safe", false):
		return
	_t += delta
	life -= delta
	global_position += velocity * delta
	if sprite:
		sprite.rotation = Vector3(0, 0, sin(_t * 20.0) * 0.5)

	if player and is_instance_valid(player):
		var center := player.global_position + Vector3(0, 0.9, 0)
		if global_position.distance_to(center) < 0.85:
			player.take_damage(damage, global_position)
			_pop()
			return

	if terrain:
		var gy := terrain.ground_height(global_position.x, global_position.z)
		if global_position.y < gy + 0.12:
			_pop()
			return
	if life <= 0.0:
		_pop()


func _pop() -> void:
	if _dead:
		return
	_dead = true
	remove_from_group("enemy_bolts")
	if light:
		light.light_energy = 5.0
	var t := create_tween()
	t.set_parallel(true)
	if sprite:
		t.tween_property(sprite, "scale", Vector3.ONE * 2.6, 0.18)
		t.tween_property(sprite, "modulate:a", 0.0, 0.18)
	t.chain().tween_callback(queue_free)
