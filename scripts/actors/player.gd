class_name Player
extends CharacterBody3D
## The lantern-bearing wanderer: movement, melee, dash and the lantern burst.
## Owns HP and stamina, and drives the CharacterArt animation set.

signal attacked
signal damaged(amount: int)
signal health_changed(hp: int, max_hp: int)
signal stepped
signal jumped
signal landed
signal died
signal hit_landed
signal burst_cast

var speed := 4.6
var accel := 38.0
var friction := 34.0
var jump_velocity := 9.4
var gravity := 30.0
var attack_duration := 0.34
var attack_cooldown := 0.46
var attack_hit_time := 0.21
var heavy_hit_time := 0.24
var attack_range := 2.4
var attack_z_half := 1.5
var heavy_z_half := 1.95
var attack_y_half := 2.2
var attack_damage := 34
var heavy_damage := 65
var heavy_range := 3.2
var dash_cost := 25.0
var heavy_cost := 30.0
var burst_cooldown := 8.0
var burst_damage := 40
var burst_radius := 4.5
var input_buffer := 0.12
var coyote_time := 0.1

var terrain: Terrain
var sprite: AnimatedSprite3D
var lantern_light: OmniLight3D
var lantern_glow: Sprite3D
var charge_glow: Sprite3D
var charge_ring: MeshInstance3D
var charge_ring_mat: StandardMaterial3D
var ground_shadow: MeshInstance3D
var burst_light := 0.0

var facing := 1
var base_max_hp := 100
var max_hp := 100
var hp := 100
var invuln := 0.0
var attack_timer := 0.0
var attack_cd := 0.0
var jump_buffer := 0.0
var attack_buffer := 0.0
var coyote := 0.0
var _did_hit := false
var _hit_timer := 0.0
var _walked := 0.0
var _was_on_floor := true
var _t := 0.0
var can_move := true
var speed_mult := 1.0
var damage_mul := 1.0
var dash_timer := 0.0
var dash_cd := 0.0
var dash_dir := 1
var stamina := 100.0
var max_stamina := 100.0
var burst_cd := 0.0
var _charging := false
var _charge := 0.0
var _heavy := false
var _after_step := false

var _anim := ""


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func _apply_data() -> void:
	var d := Content.player("wanderer")
	if d == null:
		return
	if d.max_hp > 0:
		base_max_hp = d.max_hp
		max_hp = d.max_hp
		hp = max_hp
	if d.max_stamina > 0.0:
		max_stamina = d.max_stamina
		stamina = max_stamina
	if d.speed > 0.0:
		speed = d.speed
	if d.accel > 0.0:
		accel = d.accel
	if d.friction > 0.0:
		friction = d.friction
	if d.jump_velocity > 0.0:
		jump_velocity = d.jump_velocity
	if d.gravity > 0.0:
		gravity = d.gravity
	if d.attack_duration > 0.0:
		attack_duration = d.attack_duration
	if d.attack_cooldown > 0.0:
		attack_cooldown = d.attack_cooldown
	if d.attack_hit_time > 0.0:
		attack_hit_time = d.attack_hit_time
	if d.heavy_hit_time > 0.0:
		heavy_hit_time = d.heavy_hit_time
	if d.attack_range > 0.0:
		attack_range = d.attack_range
	if d.attack_z_half > 0.0:
		attack_z_half = d.attack_z_half
	if d.heavy_z_half > 0.0:
		heavy_z_half = d.heavy_z_half
	if d.attack_y_half > 0.0:
		attack_y_half = d.attack_y_half
	if d.attack_damage > 0:
		attack_damage = d.attack_damage
	if d.heavy_damage > 0:
		heavy_damage = d.heavy_damage
	if d.heavy_range > 0.0:
		heavy_range = d.heavy_range
	if d.dash_cost >= 0.0:
		dash_cost = d.dash_cost
	if d.heavy_cost >= 0.0:
		heavy_cost = d.heavy_cost
	if d.burst_cooldown > 0.0:
		burst_cooldown = d.burst_cooldown
	if d.burst_damage > 0:
		burst_damage = d.burst_damage
	if d.burst_radius > 0.0:
		burst_radius = d.burst_radius
	if d.input_buffer > 0.0:
		input_buffer = d.input_buffer
	if d.coyote_time > 0.0:
		coyote_time = d.coyote_time


func _ready() -> void:
	_apply_data()
	sprite = $Sprite as AnimatedSprite3D
	sprite.sprite_frames = CharacterArt.build_wanderer()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.pixel_size = 0.037
	sprite.position = Vector3(0, 1.06, 0)
	sprite.modulate = Color(1.12, 1.1, 1.06)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.play("idle")
	_anim = "idle"

	lantern_light = OmniLight3D.new()
	lantern_light.name = "LanternLight"
	lantern_light.light_color = Color(1.0, 0.69, 0.38)
	lantern_light.light_energy = 1.5
	lantern_light.omni_range = 6.0
	lantern_light.omni_attenuation = 1.4
	lantern_light.shadow_enabled = false
	lantern_light.position = Vector3(0.42, 1.78, 0.15)
	add_child(lantern_light)

	lantern_glow = Sprite3D.new()
	lantern_glow.name = "LanternGlow"
	lantern_glow.texture = Art.glow_tex()
	lantern_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lantern_glow.pixel_size = 0.02
	lantern_glow.position = Vector3(0.42, 1.78, 0.15)
	lantern_glow.modulate = Color(1, 0.75, 0.42, 0.8)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = Art.glow_tex()
	gm.albedo_color = Color(1.0, 0.74, 0.42, 0.6)
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	lantern_glow.material_override = gm
	add_child(lantern_glow)

	charge_glow = Sprite3D.new()
	charge_glow.texture = Art.glow_tex()
	charge_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	charge_glow.pixel_size = 0.034
	charge_glow.position = Vector3(0, 1.15, 0)
	charge_glow.visible = false
	var cgm := StandardMaterial3D.new()
	cgm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cgm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cgm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cgm.albedo_texture = Art.glow_tex()
	cgm.albedo_color = Color(1.0, 0.78, 0.4, 0.7)
	cgm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cgm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	charge_glow.material_override = cgm
	add_child(charge_glow)

	var ctm := TorusMesh.new()
	ctm.inner_radius = 0.9
	ctm.outer_radius = 1.0
	ctm.rings = 40
	ctm.ring_segments = 6
	charge_ring_mat = StandardMaterial3D.new()
	charge_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	charge_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	charge_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	charge_ring_mat.albedo_color = Color(1.0, 0.78, 0.4, 0.0)
	charge_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	charge_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	charge_ring = MeshInstance3D.new()
	charge_ring.mesh = ctm
	charge_ring.material_override = charge_ring_mat
	charge_ring.position = Vector3(0, 0.08, 0)
	charge_ring.scale = Vector3.ONE * 0.2
	charge_ring.visible = false
	add_child(charge_ring)

	var shq := QuadMesh.new()
	shq.size = Vector2(1.65, 1.15)
	var shm := StandardMaterial3D.new()
	shm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shm.albedo_texture = Art.glow_tex()
	shm.albedo_color = Color(0.0, 0.0, 0.0, 0.38)
	shm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ground_shadow = MeshInstance3D.new()
	ground_shadow.name = "GroundShadow"
	ground_shadow.mesh = shq
	ground_shadow.material_override = shm
	ground_shadow.rotation_degrees = Vector3(-90, 0, 0)
	ground_shadow.position = Vector3(0, 0.035, 0)
	ground_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_shadow)

	add_to_group("player")


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	attack_cd = maxf(0.0, attack_cd - delta)
	invuln = maxf(0.0, invuln - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	jump_buffer = maxf(0.0, jump_buffer - delta)
	attack_buffer = maxf(0.0, attack_buffer - delta)
	if is_on_floor():
		coyote = coyote_time
	else:
		coyote = maxf(0.0, coyote - delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	var input := Vector2.ZERO
	if can_move:
		input = Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_up", "move_down")
		)
	if input.length() > 1.0:
		input = input.normalized()

	var wish := Vector3(input.x, 0.0, input.y)
	var target := wish * speed * speed_mult
	var rate := accel if wish.length() > 0.01 else friction
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)

	if can_move and Input.is_action_just_pressed("dash"):
		try_dash()
	if dash_timer > 0.0:
		velocity.x = float(dash_dir) * 11.5
		velocity.z = 0.0
		if _after_step and dash_timer < 0.09:
			_after_step = false
			_spawn_afterimage()

	if can_move and Input.is_action_just_pressed("jump"):
		jump_buffer = input_buffer
	if can_move and jump_buffer > 0.0 and coyote > 0.0 and attack_timer <= 0.0:
		jump_buffer = 0.0
		coyote = 0.0
		velocity.y = jump_velocity
		jumped.emit()

	if can_move and Input.is_action_just_pressed("attack"):
		attack_buffer = input_buffer
	if can_move and attack_buffer > 0.0 and attack_cd <= 0.0 and attack_timer <= 0.0:
		attack_buffer = 0.0
		_charging = true
		_charge = 0.0
	if _charging:
		_charge += delta
		if not Input.is_action_pressed("attack") or _charge >= 0.9:
			var heavy := _charge >= 0.28 and stamina >= heavy_cost
			_charging = false
			if heavy:
				stamina -= heavy_cost
			_start_attack(heavy)
	if can_move and Input.is_action_just_pressed("burst") and burst_cd <= 0.0:
		burst()

	move_and_slide()
	_clamp_to_path(delta)

	if is_on_floor() and not _was_on_floor:
		landed.emit()
	_was_on_floor = is_on_floor()

	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - delta)
		if not _did_hit:
			_hit_timer -= delta
			if _hit_timer <= 0.0:
				_did_hit = true
				_do_hit()

	_update_facing(input)
	_update_animation(input)
	_update_light()
	_update_charge_fx()
	_update_steps(delta, input)


func _process(delta: float) -> void:
	burst_cd = maxf(0.0, burst_cd - delta)
	burst_light = maxf(0.0, burst_light - delta * 2.8)
	var acting := attack_timer > 0.0 or dash_timer > 0.0 or _charging
	stamina = clampf(stamina + (-4.0 if acting else 26.0) * delta, 0.0, max_stamina)


func _clamp_to_path(delta: float) -> void:
	if terrain == null:
		return
	var x := clampf(global_position.x, -40, 106.0)
	var pz := terrain.path_z(x)
	var gy := terrain.ground_height(x, pz)
	if global_position.y < gy - 6.0:
		global_position = Vector3(x, gy + 0.6, pz)
		velocity = Vector3.ZERO
		return
	var z_half := 2.1
	if x > 43.0 and x < 63.4:
		z_half = 2.4
	var z := clampf(global_position.z, pz - z_half, pz + z_half)
	var v_input := Input.get_axis("move_up", "move_down")
	if can_move and absf(v_input) < 0.05 and absf(velocity.x) > 0.5:
		z = lerpf(z, pz, clampf(delta * 3.0, 0.0, 1.0))
	if not is_equal_approx(z, global_position.z):
		velocity.z = 0.0
	global_position = Vector3(x, global_position.y, z)


func _update_facing(input: Vector2) -> void:
	if absf(input.x) > 0.2:
		var f := 1 if input.x > 0.0 else -1
		if f != facing:
			facing = f
			sprite.flip_h = facing < 0
			lantern_light.position.x = 0.42 * float(facing)
			lantern_glow.position.x = 0.42 * float(facing)


func _update_animation(input: Vector2) -> void:
	var want := "idle"
	if attack_timer > 0.0:
		want = "attack"
	elif not is_on_floor():
		want = "jump"
	elif input.length() > 0.12:
		want = "walk"
	if want != _anim:
		_anim = want
		sprite.play(want)


func _update_light() -> void:
	var t := _t
	var flick := 0.9 + 0.07 * sin(t * 13.0) + 0.05 * sin(t * 31.0 + 1.0)
	var charge_k := clampf(_charge / 0.9, 0.0, 1.0) if _charging else 0.0
	var energy := 1.5 + charge_k * 3.4 + burst_light * 8.0
	lantern_light.light_energy = energy * flick
	lantern_light.omni_range = 6.0 + burst_light * 4.5


func _update_charge_fx() -> void:
	var active := _charging and attack_timer <= 0.0
	var k := clampf(_charge / 0.9, 0.0, 1.0) if active else 0.0
	var ready := _charge >= 0.28
	if charge_glow:
		charge_glow.visible = active
		if active:
			charge_glow.scale = Vector3.ONE * (0.65 + 1.8 * k)
			charge_glow.modulate = Color(1.0, 0.82, 0.46, 0.35 + 0.6 * k) if not ready else Color(1.0, 0.94, 0.7, 0.75 + 0.25 * k)
	if charge_ring and charge_ring_mat:
		charge_ring.visible = active
		if active:
			charge_ring.scale = Vector3.ONE * (0.45 + 2.1 * k)
			charge_ring_mat.albedo_color = Color(1.0, 0.78, 0.4, 0.08 + 0.5 * k) if not ready else Color(1.0, 0.94, 0.7, 0.2 + 0.55 * k)


func _update_steps(delta: float, input: Vector2) -> void:
	if is_on_floor() and input.length() > 0.12:
		_walked += velocity.length() * delta
		if _walked > 1.1:
			_walked = 0.0
			stepped.emit()
	else:
		_walked = 0.6


# ---------------------------------------------------------------------------
# Dash
# ---------------------------------------------------------------------------

func try_dash() -> void:
	if dash_cd > 0.0 or attack_timer > 0.0 or stamina < dash_cost:
		return
	stamina -= dash_cost
	dash_timer = 0.17
	dash_cd = 0.85
	dash_dir = facing
	invuln = maxf(invuln, 0.17)
	_after_step = true
	_spawn_afterimage()


# ---------------------------------------------------------------------------
# Combat
# ---------------------------------------------------------------------------

func _start_attack(heavy := false) -> void:
	_heavy = heavy
	attack_timer = 0.55 if heavy else attack_duration
	attack_cd = 0.95 if heavy else attack_cooldown
	_did_hit = false
	_hit_timer = heavy_hit_time if heavy else attack_hit_time
	sprite.play("attack")
	_anim = "attack"
	if heavy:
		_spawn_heavy_arc()
	attacked.emit()


func _do_hit() -> void:
	var origin := global_position + Vector3(0, 1.0, 0)
	for node in get_tree().get_nodes_in_group("hittable"):
		if not is_instance_valid(node):
			continue
		var np := node as Node3D
		if np == null:
			continue
		var to := np.global_position + Vector3(0, 0.6, 0) - origin
		var reach := heavy_range if _heavy else attack_range
		var z_half := heavy_z_half if _heavy else attack_z_half
		var forward := to.x * float(facing)
		if forward < -0.35 or forward > reach:
			continue
		if absf(to.z) > z_half:
			continue
		if absf(to.y) > attack_y_half:
			continue
		if node.has_method("take_damage"):
			var dmg := int(round(float(heavy_damage if _heavy else attack_damage) * damage_mul))
			node.take_damage(dmg, global_position)
			hit_landed.emit()
			_spawn_hit_fx(node.global_position + Vector3(0, 0.85, 0), dmg)


# ---------------------------------------------------------------------------
# Damage and reset
# ---------------------------------------------------------------------------

func take_damage(amount: int, from: Vector3 = Vector3.ZERO) -> void:
	if Engine.get_meta("lanternfall_dialogue_safe", false):
		return
	if invuln > 0.0 or hp <= 0:
		return
	invuln = 0.9
	hp = maxi(0, hp - amount)
	health_changed.emit(hp, max_hp)
	damaged.emit(amount)
	if from != Vector3.ZERO:
		var dir := (global_position - from)
		dir.y = 0
		if dir.length() < 0.01:
			dir = Vector3(-1, 0, 0)
		velocity += dir.normalized() * 4.5 + Vector3(0, 4.0, 0)
	var t := create_tween()
	sprite.modulate = Color(1.6, 0.6, 0.6)
	t.tween_property(sprite, "modulate", Color.WHITE, 0.35)
	if hp <= 0:
		died.emit()


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	health_changed.emit(hp, max_hp)


func reset_for_run(pos: Vector3, keep_progress: bool) -> void:
	if not keep_progress:
		max_hp = 100
		damage_mul = 1.0
	hp = max_hp
	stamina = max_stamina
	velocity = Vector3.ZERO
	global_position = pos
	can_move = true
	invuln = 1.4
	attack_timer = 0.0
	attack_cd = 0.0
	dash_timer = 0.0
	dash_cd = 0.0
	burst_cd = 0.0
	burst_light = 0.0
	_charging = false
	_charge = 0.0
	if charge_glow:
		charge_glow.visible = false
	if charge_ring:
		charge_ring.visible = false
	_heavy = false
	_did_hit = false
	_hit_timer = 0.0
	_after_step = false
	_walked = 0.6
	_was_on_floor = true
	facing = 1
	_anim = "idle"
	if sprite:
		sprite.flip_h = false
		sprite.modulate = Color(1.12, 1.1, 1.06)
		sprite.play("idle")
	if lantern_light:
		lantern_light.position.x = 0.42
		lantern_light.omni_range = 6.0
	if lantern_glow:
		lantern_glow.position.x = 0.42
	health_changed.emit(hp, max_hp)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ---------------------------------------------------------------------------
# Effects
# ---------------------------------------------------------------------------

func _spawn_afterimage() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var s := Sprite3D.new()
	s.texture = tex
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.pixel_size = sprite.pixel_size
	s.scale = sprite.scale
	s.modulate = Color(0.55, 0.72, 1.0, 0.5)
	parent.add_child(s)
	s.global_position = sprite.global_position
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.tween_callback(s.queue_free)


# ---------------------------------------------------------------------------
# Lantern burst
# ---------------------------------------------------------------------------

func burst() -> void:
	burst_cd = burst_cooldown
	burst_light = 1.0
	for node in get_tree().get_nodes_in_group("hittable"):
		if not is_instance_valid(node):
			continue
		var np := node as Node3D
		if np == null:
			continue
		var to := np.global_position - global_position
		to.y = 0.0
		if to.length() <= burst_radius and node.has_method("take_damage"):
			node.take_damage(int(round(float(burst_damage) * damage_mul)), global_position)
	_spawn_burst_ring()
	burst_cast.emit()
	attacked.emit()


func _burst_ring(y: float, color: Color, end_scale: float, duration: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 6
	m.mesh = tm
	m.scale = Vector3.ONE * 0.35
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	parent.add_child(m)
	m.global_position = global_position + Vector3(0, y, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(end_scale, 1.0, end_scale), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(m.queue_free)


func _spawn_burst_ring() -> void:
	_burst_ring(0.12, Color(1.0, 0.8, 0.45, 0.95), burst_radius * 1.2, 0.55)
	_burst_ring(0.72, Color(1.0, 0.95, 0.8, 0.65), burst_radius * 0.78, 0.4)
	var parent := get_parent()
	if parent == null:
		return

	var halo := Sprite3D.new()
	halo.texture = Art.glow_tex()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.pixel_size = 0.05
	halo.position = global_position + Vector3(0, 1.0, 0)
	halo.scale = Vector3.ONE * 0.5
	halo.modulate = Color(1.0, 0.88, 0.58, 0.9)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_texture = Art.glow_tex()
	hm.albedo_color = Color(1.0, 0.85, 0.52, 0.8)
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo.material_override = hm
	parent.add_child(halo)
	var ht := create_tween()
	ht.set_parallel(true)
	ht.tween_property(halo, "scale", Vector3.ONE * 2.6, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ht.tween_property(halo, "modulate:a", 0.0, 0.35)
	ht.chain().tween_callback(halo.queue_free)

	var beam := Sprite3D.new()
	beam.texture = Art.glow_tex()
	beam.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	beam.shaded = false
	beam.pixel_size = 0.04
	beam.scale = Vector3(1.0, 4.2, 1.0)
	beam.position = global_position + Vector3(0, 2.1, 0)
	beam.modulate = Color(1.0, 0.86, 0.55, 0.55)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.albedo_texture = Art.glow_tex()
	bm.albedo_color = Color(1.0, 0.82, 0.5, 0.5)
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam.material_override = bm
	parent.add_child(beam)
	var bt := create_tween()
	bt.set_parallel(true)
	bt.tween_property(beam, "modulate:a", 0.0, 0.45)
	bt.tween_property(beam, "scale:y", 0.2, 0.45)
	bt.chain().tween_callback(beam.queue_free)


func _spawn_heavy_arc() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var s := Sprite3D.new()
	s.texture = Art.glow_tex()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.pixel_size = 0.032
	s.scale = Vector3(1.2, 0.7, 1.0)
	s.position = global_position + Vector3(float(facing) * 1.5, 1.1, 0)
	s.modulate = Color(1.0, 0.86, 0.52, 0.9)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.albedo_texture = Art.glow_tex()
	sm.albedo_color = Color(1.0, 0.82, 0.48, 0.75)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	s.material_override = sm
	parent.add_child(s)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector3(2.6, 1.3, 1.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(s.queue_free)


# ---------------------------------------------------------------------------
# Hit feedback
# ---------------------------------------------------------------------------

func _spawn_hit_fx(pos: Vector3, amount: int = 0) -> void:
	if amount <= 0:
		amount = attack_damage
	_hit_stop()
	var parent := get_parent()
	if parent == null:
		return
	var num := Label3D.new()
	num.text = str(amount)
	num.font_size = 96
	num.outline_size = 20
	num.modulate = Color(1.0, 0.9, 0.55)
	num.outline_modulate = Color(0.14, 0.07, 0.02, 0.95)
	num.pixel_size = 0.0055
	num.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	num.no_depth_test = true
	num.position = pos + Vector3(0, 0.2, 0)
	parent.add_child(num)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(num, "position", num.position + Vector3(0, 1.0, 0), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(num, "modulate:a", 0.0, 0.5).set_delay(0.2)
	tw.chain().tween_callback(num.queue_free)

	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var fx := create_tween()
	fx.set_parallel(true)
	for i in 5:
		var s := Sprite3D.new()
		s.texture = Art.glow_tex()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.0065
		s.modulate = Color(1.0, 0.84, 0.5, 0.95)
		root.add_child(s)
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.1, 1.0), randf_range(-0.5, 0.5)).normalized()
		fx.tween_property(s, "position", dir * randf_range(0.5, 1.15), 0.3).set_ease(Tween.EASE_OUT)
		fx.tween_property(s, "modulate:a", 0.0, 0.3)
	fx.chain().tween_interval(0.36)
	fx.chain().tween_callback(root.queue_free)


func _hit_stop() -> void:
	if not is_inside_tree():
		return
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.06
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = 0.05
	t.ignore_time_scale = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(t)
	t.timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		t.queue_free()
	)
	t.start()
