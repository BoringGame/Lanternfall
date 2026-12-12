class_name MistWarden
extends Node3D
## The Mist Warden — the three-phase boss at the top of the stairs.

signal health_changed(hp: int, max_hp: int)
signal died
signal awakened
signal phase_changed(phase: int)

enum { DORMANT, CHASE, WINDUP, LUNGE, SHOCKWIND, SHOCK, RECOVER, ROAR, TIDE_WINDUP, TIDE }

const CHASE_SPEED := 2.3
var lunge_speed := 10.5
var windup_time := 0.65
var lunge_time := 0.32
var shock_windup := 0.95
var shock_time := 0.5
var recover_time := 0.6
const DAMAGE := 12
const SHOCK_DAMAGE := 14
const SHOCK_RADIUS := 7.5
const TRIGGER := 15.0
var roar_time := 1.0
var tide_windup_time := 0.9
var tide_time := 0.5

var player: Player
var terrain: Terrain
var display_name := "守 雾 者"
var subtitle := "雾 山 · 守 门 人"
var is_boss := true
var max_hp := 300
var hp := 300
var dead := false
var damage := DAMAGE
var shock_damage := SHOCK_DAMAGE
var shock_radius := SHOCK_RADIUS
var trigger_dist := TRIGGER

var sprite: AnimatedSprite3D
var glow: Sprite3D
var light: OmniLight3D
var warn: Sprite3D

var state := DORMANT
var state_t := 0.0
var atk_cd := 1.5
var lunge_dir := Vector3.ZERO
var hit_done := false
var attack_count := 0
var phase := 1
var _speed := CHASE_SPEED
var _t := 0.0
var _hurt := 0.0


func _apply_data() -> void:
	var d := Content.enemy("mist_warden")
	if d == null:
		return
	if d.display_name != "":
		display_name = d.display_name
	if d.subtitle != "":
		subtitle = d.subtitle
	if d.max_hp > 0:
		max_hp = d.max_hp
		hp = max_hp
	if d.damage >= 0:
		damage = d.damage
	if d.shock_damage >= 0:
		shock_damage = d.shock_damage
	if d.shock_radius > 0.0:
		shock_radius = d.shock_radius
	if d.trigger_distance >= 0.0:
		trigger_dist = d.trigger_distance
	if d.chase_speed > 0.0:
		_speed = d.chase_speed
	if d.lunge_speed > 0.0:
		lunge_speed = d.lunge_speed
	if d.windup_time > 0.0:
		windup_time = d.windup_time
	if d.lunge_time > 0.0:
		lunge_time = d.lunge_time
	if d.recover_time > 0.0:
		recover_time = d.recover_time
	if d.shock_windup > 0.0:
		shock_windup = d.shock_windup
	if d.shock_time > 0.0:
		shock_time = d.shock_time
	if d.roar_time > 0.0:
		roar_time = d.roar_time
	if d.tide_windup_time > 0.0:
		tide_windup_time = d.tide_windup_time
	if d.tide_time > 0.0:
		tide_time = d.tide_time


func _ready() -> void:
	_apply_data()
	sprite = AnimatedSprite3D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = CharacterArt.build_shadow()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.pixel_size = 0.085
	sprite.play("idle")
	add_child(sprite)

	glow = Sprite3D.new()
	glow.texture = Art.glow_tex()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.pixel_size = 0.08
	glow.position = Vector3(0, 0.1, 0.4)
	glow.modulate = Color(0.68, 0.42, 0.98, 0.6)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = Art.glow_tex()
	gm.albedo_color = Color(0.56, 0.34, 0.95, 0.4)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.material_override = gm
	add_child(glow)

	warn = Sprite3D.new()
	warn.texture = Art.marker_tex()
	warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warn.pixel_size = 0.014
	warn.modulate = Color(1.0, 0.5, 0.35)
	warn.position = Vector3(0, 2.0, 0)
	warn.visible = false
	add_child(warn)

	light = OmniLight3D.new()
	light.light_color = Color(0.6, 0.35, 0.95)
	light.light_energy = 2.0
	light.omni_range = 8.0
	add_child(light)

	hp = max_hp
	add_to_group("hittable")
	add_to_group("enemies")
	var sq := QuadMesh.new()
	sq.size = Vector2(2.4, 1.5)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = Art.glow_tex()
	sm.albedo_color = Color(0.0, 0.0, 0.0, 0.36)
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

	if state == DORMANT and dist < trigger_dist:
		state = CHASE
		state_t = 0.0
		awakened.emit()

	match state:
		DORMANT:
			_move(Vector3.ZERO)
		CHASE:
			if dist > 3.6:
				var dir := Vector3(d.x, 0.0, d.z).normalized()
				_move(dir * _speed * delta)
			if dist < 4.5 and atk_cd <= 0.0:
				attack_count += 1
				if phase >= 2 and attack_count % (4 if phase == 2 else 3) == 0:
					state = TIDE_WINDUP
				elif attack_count % 3 == 0:
					state = SHOCKWIND
				else:
					state = WINDUP
				state_t = 0.0
		WINDUP:
			if state_t >= windup_time:
				lunge_dir = Vector3(d.x, 0.0, d.z).normalized()
				if lunge_dir.length() < 0.01:
					lunge_dir = Vector3(1, 0, 0)
				hit_done = false
				state = LUNGE
				state_t = 0.0
		LUNGE:
			_move(lunge_dir * lunge_speed * delta)
			if not hit_done and dist < 2.0:
				hit_done = true
				player.take_damage(damage, global_position)
			if state_t >= lunge_time:
				atk_cd = 1.45
				state = RECOVER
				state_t = 0.0
		SHOCKWIND:
			if state_t >= shock_windup:
				_shock()
				state = SHOCK
				state_t = 0.0
		SHOCK:
			if state_t >= shock_time:
				atk_cd = 1.3
				state = RECOVER
				state_t = 0.0
		RECOVER:
			if state_t >= recover_time:
				state = CHASE
				state_t = 0.0
		ROAR:
			if state_t >= roar_time:
				state = CHASE
				state_t = 0.0
		TIDE_WINDUP:
			if state_t >= tide_windup_time:
				_spawn_tide()
				state = TIDE
				state_t = 0.0
		TIDE:
			if state_t >= tide_time:
				atk_cd = 1.1
				state = RECOVER
				state_t = 0.0

	_face(d)
	_visuals()


func _move(offset: Vector3) -> void:
	global_position += offset
	var x := clampf(global_position.x, 43.0, 63.0)
	var pz := terrain.path_z(x) if terrain else 0.0
	var z := clampf(global_position.z, pz - 3.2, pz + 3.2)
	var gy := terrain.ground_height(x, z) if terrain else 0.0
	global_position = Vector3(x, gy + 1.3 + sin(_t * 2.2) * 0.14, z)


func _face(d: Vector3) -> void:
	if absf(d.x) > 0.05:
		sprite.flip_h = d.x < 0.0


func _visuals() -> void:
	if _hurt > 0.0:
		_hurt -= get_process_delta_time()
		if _hurt <= 0.0:
			sprite.play("idle")

	var k := 0.0
	if state == WINDUP or state == SHOCKWIND or state == TIDE_WINDUP:
		var dur := windup_time if state == WINDUP else (tide_windup_time if state == TIDE_WINDUP else shock_windup)
		k = clampf(state_t / dur, 0.0, 1.0)
	warn.visible = k > 0.0
	if warn.visible:
		warn.position.y = 2.0 + sin(_t * 20.0) * 0.06
		warn.modulate = Color(0.65, 0.45, 1.0, 0.45 + 0.55 * k) if state == TIDE_WINDUP else Color(1.0, 0.55, 0.35, 0.45 + 0.55 * k)

	if _hurt > 0.0:
		sprite.modulate = Color(2.0, 0.7, 0.7)
	elif state == ROAR:
		sprite.modulate = Color(1.35, 1.05, 1.7)
	elif k > 0.0:
		sprite.modulate = Color.WHITE.lerp(Color(1.8, 1.3, 1.1), k)
	elif state == LUNGE:
		sprite.modulate = Color(1.5, 1.25, 1.2)
	else:
		sprite.modulate = Color.WHITE

	if state == SHOCK:
		glow.modulate.a = 1.0
		light.light_energy = 4.5
		light.light_color = Color(1.0, 0.45, 0.3)
	elif state == ROAR or state == TIDE:
		glow.modulate.a = 0.95
		light.light_energy = 4.2
		light.light_color = Color(0.72, 0.42, 1.0)
	elif k > 0.0:
		glow.modulate.a = 0.45 + 0.55 * k
		light.light_energy = 2.2 + 3.0 * k
		light.light_color = Color(0.72, 0.45, 1.0) if state == TIDE_WINDUP else (Color(1.0, 0.42, 0.3) if state == SHOCKWIND else Color(0.95, 0.5, 0.32))
	else:
		glow.modulate.a = 0.4 + 0.18 * sin(_t * 2.6)
		light.light_energy = 1.8 + 0.4 * sin(_t * 3.2)
		light.light_color = Color(0.6, 0.35, 0.95)


func _shock() -> void:
	if player:
		var p := player.global_position
		var dist := Vector2(p.x - global_position.x, p.z - global_position.z).length()
		if dist < shock_radius:
			player.take_damage(shock_damage, global_position)
	_spawn_ring()


func _spawn_ring() -> void:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 8
	m.mesh = tm
	m.scale = Vector3(0.4, 0.4, 0.4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.55, 1.0, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.position = Vector3(0, -1.7, 0)
	add_child(m)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(shock_radius, 1.0, shock_radius), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.5)
	tw.chain().tween_callback(m.queue_free)


func _enter_phase(p: int) -> void:
	state = ROAR
	state_t = 0.0
	atk_cd = 1.2
	attack_count = 0
	if p == 2:
		subtitle = "雾 山 · 裂 雾"
	else:
		subtitle = "雾 山 · 终 相"
	phase_changed.emit(p)
	if light:
		light.light_energy = 5.0
		light.light_color = Color(0.7, 0.42, 1.0)


func _spawn_tide() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dir := 1.0 if player == null or player.global_position.x >= global_position.x else -1.0
	var t := MistTide.new()
	t.player = player
	t.terrain = terrain
	t.direction = dir
	t.damage = 14
	var x := global_position.x + dir * 0.7
	var pz := terrain.path_z(x)
	t.position = Vector3(x, terrain.ground_height(x, pz), pz)
	parent.add_child(t)


func _summon(n: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in n:
		var s := ShadowWisp.new()
		s.player = player
		s.terrain = terrain
		s.min_x = 43.0
		s.max_x = 62.5
		s.z_half = 3.0
		var x := clampf(global_position.x + randf_range(-3.2, 3.2), 43.5, 62.5)
		var pz := terrain.path_z(x)
		var z := clampf(global_position.z + randf_range(-1.6, 1.6), pz - 3.0, pz + 3.0)
		s.position = Vector3(x, terrain.ground_height(x, z) + 1.2, z)
		s.add_to_group("summons")
		parent.add_child(s)


func take_damage(amount: int, from: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	hp = maxi(0, hp - amount)
	health_changed.emit(hp, max_hp)
	if state == WINDUP or state == SHOCKWIND:
		state = RECOVER
		state_t = 0.0
		atk_cd = 0.8
	sprite.play("hurt")
	_hurt = 0.2
	var dir := global_position - from
	dir.y = 0.0
	if dir.length() > 0.01:
		global_position += dir.normalized() * 0.25

	if phase == 1 and hp <= int(max_hp * 0.66):
		phase = 2
		_speed = 2.55
		_summon(2)
		_enter_phase(2)
	elif phase == 2 and hp <= int(max_hp * 0.33):
		phase = 3
		_speed = 2.9
		_summon(2)
		_enter_phase(3)

	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	# The mist that raised the summons goes with its master. Leaving them alive
	# also left a stray enemy bar on screen after the boss fell.
	for s in get_tree().get_nodes_in_group("summons"):
		if is_instance_valid(s):
			s.remove_from_group("enemies")
			s.remove_from_group("hittable")
			s.queue_free()
	for t in get_tree().get_nodes_in_group("mist_tide"):
		if is_instance_valid(t):
			t.queue_free()
	died.emit()
	if light:
		light.light_energy = 6.0
	if warn:
		warn.visible = false
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector3.ONE * 0.06, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(sprite, "modulate:a", 0.0, 0.9)
	t.parallel().tween_property(glow, "modulate:a", 0.0, 0.9)
	t.tween_callback(queue_free)
