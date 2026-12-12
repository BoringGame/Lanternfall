class_name ShadowWisp
extends Node3D
## A melee shadow that wakes when the player comes close, telegraphs its lunge
## and dissolves into ink when killed.

signal health_changed(hp: int, max_hp: int)
signal died

enum State { DORMANT, CHASE, WINDUP, LUNGE, RECOVER }

var chase_speed := 2.05
var lunge_speed := 9.5
var windup_time := 0.6
var lunge_time := 0.3
var recover_time := 0.55
const ATTACK_DAMAGE := 12
const TRIGGER_DIST := 13.0
const ATTACK_DIST := 2.75

var player: Player
var terrain: Terrain
var sprite: AnimatedSprite3D
var glow: Sprite3D
var light: OmniLight3D
var warn: Sprite3D
var hbar: EnemyHealthBar

var max_hp := 90
var hp := 90
var elite := false
var body_scale := 1.0
var speed_mul := 1.0
var damage := ATTACK_DAMAGE
var trigger_dist := TRIGGER_DIST
var attack_dist := ATTACK_DIST
var active := false
var dead := false
var min_x := -37.0
var max_x := 37.0
var z_half := 2.4
var state := State.DORMANT
var state_t := 0.0
var atk_cd := 0.7
var lunge_dir := Vector3.ZERO
var hit_done := false

var _t := 0.0
var _hurt := 0.0


func _apply_data() -> void:
	var d := Content.enemy("shadow_wisp")
	if d == null:
		return
	if d.max_hp > 0:
		max_hp = d.max_hp
		hp = max_hp
	if d.damage >= 0:
		damage = d.damage
	if d.speed_mul > 0.0:
		speed_mul = d.speed_mul
	if d.body_scale > 0.0:
		body_scale = d.body_scale
	if d.trigger_distance >= 0.0:
		trigger_dist = d.trigger_distance
	if d.attack_distance >= 0.0:
		attack_dist = d.attack_distance
	if d.chase_speed > 0.0:
		chase_speed = d.chase_speed
	if d.lunge_speed > 0.0:
		lunge_speed = d.lunge_speed
	if d.windup_time > 0.0:
		windup_time = d.windup_time
	if d.lunge_time > 0.0:
		lunge_time = d.lunge_time
	if d.recover_time > 0.0:
		recover_time = d.recover_time


func _ready() -> void:
	_apply_data()
	sprite = AnimatedSprite3D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = CharacterArt.build_shadow()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.pixel_size = 0.05
	sprite.position = Vector3(0, 0.0, 0)
	sprite.play("idle")
	add_child(sprite)

	glow = Sprite3D.new()
	glow.texture = Art.glow_tex()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.pixel_size = 0.035
	glow.position = Vector3(0, 0.1, 0.35)
	glow.modulate = Color(0.55, 0.35, 0.95, 0.55)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = Art.glow_tex()
	gm.albedo_color = Color(0.5, 0.3, 0.95, 0.35)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.material_override = gm
	add_child(glow)

	warn = Sprite3D.new()
	warn.texture = Art.marker_tex()
	warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warn.pixel_size = 0.0075
	warn.modulate = Color(1.0, 0.55, 0.35)
	warn.position = Vector3(0, 1.15, 0)
	warn.visible = false
	add_child(warn)

	light = OmniLight3D.new()
	light.light_color = Color(0.45, 0.3, 0.95)
	light.light_energy = 1.1
	light.omni_range = 4.0
	add_child(light)

	add_to_group("hittable")
	add_to_group("enemies")
	var sq := QuadMesh.new()
	sq.size = Vector2(1.25, 0.8) * body_scale
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = Art.glow_tex()
	sm.albedo_color = Color(0.0, 0.0, 0.0, 0.32)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var disc := MeshInstance3D.new()
	disc.name = "GroundShadow"
	disc.mesh = sq
	disc.material_override = sm
	disc.rotation_degrees = Vector3(-90, 0, 0)
	disc.position = Vector3(0, 0.025, 0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	hp = max_hp
	hbar = EnemyHealthBar.new()
	hbar.name = "HealthBar"
	add_child(hbar)
	hbar.setup(max_hp, hp, 1.42 * body_scale, 0.02 * body_scale)
	if body_scale != 1.0:
		sprite.scale = Vector3.ONE * body_scale
		glow.scale = Vector3.ONE * body_scale
		warn.scale = Vector3.ONE * body_scale
	if elite:
		light.light_color = Color(0.72, 0.28, 0.95)
		light.light_energy = 1.8
		glow.modulate = Color(0.72, 0.4, 1.0, 0.6)


func _process(delta: float) -> void:
	if dead or player == null:
		return
	if Engine.get_meta("lanternfall_dialogue_safe", false):
		if warn:
			warn.visible = false
		return
	_t += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	state_t += delta

	var p := player.global_position
	var d := p - global_position
	var dist := Vector2(d.x, d.z).length()

	if not active and dist < trigger_dist:
		active = true
		_enter(State.CHASE)

	match state:
		State.DORMANT:
			_hover(delta)
		State.CHASE:
			if dist > 1.7:
				var dir := Vector3(d.x, 0.0, d.z).normalized()
				_move(dir * chase_speed * speed_mul * delta)
			if dist < attack_dist and atk_cd <= 0.0:
				_enter(State.WINDUP)
		State.WINDUP:
			# telegraph: hold still, glow swells, "!" over the head
			if state_t >= windup_time:
				lunge_dir = Vector3(d.x, 0.0, d.z).normalized()
				if lunge_dir.length() < 0.01:
					lunge_dir = Vector3(1, 0, 0)
				hit_done = false
				_enter(State.LUNGE)
		State.LUNGE:
			_move(lunge_dir * lunge_speed * delta)
			if not hit_done and dist < 1.4:
				hit_done = true
				player.take_damage(damage, global_position)
			if state_t >= lunge_time:
				atk_cd = 1.25
				_enter(State.RECOVER)
		State.RECOVER:
			if state_t >= recover_time:
				_enter(State.CHASE)

	_face(d)
	_visuals()


func _enter(s: int) -> void:
	state = s
	state_t = 0.0


func _move(offset: Vector3) -> void:
	global_position += offset
	var x := clampf(global_position.x, min_x, max_x)
	var pz := terrain.path_z(x) if terrain else 0.0
	var z := clampf(global_position.z, pz - z_half, pz + z_half + 0.1)
	var gy := terrain.ground_height(x, z) if terrain else 0.0
	global_position = Vector3(x, gy + 1.2 + sin(_t * 2.6) * 0.12, z)


func _hover(delta: float) -> void:
	_move(Vector3.ZERO)


func _face(d: Vector3) -> void:
	if absf(d.x) > 0.05:
		sprite.flip_h = d.x < 0.0


func _visuals() -> void:
	if _hurt > 0.0:
		_hurt -= get_process_delta_time()
		if _hurt <= 0.0:
			sprite.play("idle")

	var k := 0.0
	if state == State.WINDUP:
		k = clampf(state_t / windup_time, 0.0, 1.0)
	warn.visible = state == State.WINDUP
	if warn.visible:
		warn.position.y = 1.15 + sin(_t * 22.0) * 0.045
		warn.modulate.a = 0.5 + 0.5 * k

	if _hurt > 0.0:
		sprite.modulate = Color(2.0, 0.7, 0.7)
	elif state == State.WINDUP:
		sprite.modulate = Color.WHITE.lerp(Color(1.7, 1.35, 0.95), k)
	elif state == State.LUNGE:
		sprite.modulate = Color(1.5, 1.3, 1.15)
	else:
		sprite.modulate = Color.WHITE

	if state == State.WINDUP:
		glow.modulate.a = 0.4 + 0.55 * k
		light.light_energy = 1.2 + 2.8 * k
		light.light_color = Color(0.9, 0.45, 0.3)
	elif state == State.LUNGE:
		glow.modulate.a = 0.85
		light.light_energy = 3.4
		light.light_color = Color(1.0, 0.5, 0.28)
	else:
		glow.modulate.a = 0.35 + 0.15 * sin(_t * 3.1)
		light.light_energy = 1.0 + 0.25 * sin(_t * 4.0)
		light.light_color = Color(0.45, 0.3, 0.95)


func take_damage(amount: int, from: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	hp = maxi(0, hp - amount)
	health_changed.emit(hp, max_hp)
	if hbar:
		hbar.set_hp(hp)
	if state == State.WINDUP:
		_enter(State.RECOVER)
		atk_cd = 0.9
	sprite.play("hurt")
	_hurt = 0.22
	var dir := global_position - from
	dir.y = 0.0
	if dir.length() > 0.01:
		global_position += dir.normalized() * 0.5
	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	died.emit()
	if light:
		light.light_energy = 4.0
	if warn:
		warn.visible = false
	if hbar:
		hbar.visible = false
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector3.ONE * 0.08, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(sprite, "modulate:a", 0.0, 0.55)
	t.parallel().tween_property(glow, "modulate:a", 0.0, 0.55)
	t.tween_callback(queue_free)
