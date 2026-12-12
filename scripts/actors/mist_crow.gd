class_name MistCrow
extends Node3D
## A hovering ranged enemy. It keeps its distance, telegraphs with a glowing
## mark, then fires a straight mist bolt the player can dodge or dash through.

signal health_changed(hp: int, max_hp: int)
signal died

enum { DORMANT, HOVER, AIM, FIRE, RECOVER }

var hover_speed := 3.2
const KEEP_MIN := 4.2
const KEEP_MAX := 8.0
var aim_time := 0.7
var fire_time := 0.16
var recover_time := 1.4
const TRIGGER := 14.0
const BOLT_SPEED := 10.0
const DAMAGE := 8
const ALTITUDE := 2.45

var player: Player
var terrain: Terrain
var display_name := "雾 鸦"
var subtitle := "山 道 · 哨 兵"
var is_boss := false
var max_hp := 70
var hp := 70
var elite := false
var damage := DAMAGE
var body_scale := 1.0
var trigger_dist := TRIGGER
var keep_min := KEEP_MIN
var keep_max := KEEP_MAX
var altitude := ALTITUDE
var bolt_speed := BOLT_SPEED
var dead := false

var sprite: AnimatedSprite3D
var glow: Sprite3D
var light: OmniLight3D
var warn: Sprite3D
var hbar: EnemyHealthBar

var state := DORMANT
var state_t := 0.0
var atk_cd := 1.2
var home := Vector3.ZERO

var _t := 0.0
var _hurt := 0.0
var _strafe := 1.0
var _strafe_t := 0.0


func _apply_data() -> void:
	var d := Content.enemy("mist_crow")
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
	if d.body_scale > 0.0:
		body_scale = d.body_scale
	if d.trigger_distance >= 0.0:
		trigger_dist = d.trigger_distance
	if d.keep_min >= 0.0:
		keep_min = d.keep_min
	if d.keep_max >= 0.0:
		keep_max = d.keep_max
	if d.altitude >= 0.0:
		altitude = d.altitude
	if d.bolt_speed > 0.0:
		bolt_speed = d.bolt_speed
	if d.hover_speed > 0.0:
		hover_speed = d.hover_speed
	if d.aim_time > 0.0:
		aim_time = d.aim_time
	if d.fire_time > 0.0:
		fire_time = d.fire_time
	if d.recover_time > 0.0:
		recover_time = d.recover_time


func _ready() -> void:
	_apply_data()
	sprite = AnimatedSprite3D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = CharacterArt.build_crow()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.pixel_size = 0.042
	sprite.position = Vector3(0, 0.0, 0)
	sprite.modulate = Color.WHITE
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sprite.play("idle")
	add_child(sprite)

	glow = Sprite3D.new()
	glow.texture = Art.glow_tex()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.pixel_size = 0.028
	glow.position = Vector3(0, -0.12, 0.25)
	glow.modulate = Color(0.55, 0.78, 1.0, 0.5)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = Art.glow_tex()
	gm.albedo_color = Color(0.5, 0.72, 1.0, 0.4)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.material_override = gm
	add_child(glow)

	warn = Sprite3D.new()
	warn.texture = Art.marker_tex()
	warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	warn.pixel_size = 0.011
	warn.modulate = Color(0.62, 0.9, 1.0)
	warn.position = Vector3(0, 1.1, 0)
	warn.visible = false
	add_child(warn)

	light = OmniLight3D.new()
	light.light_color = Color(0.55, 0.72, 1.0)
	light.light_energy = 1.0
	light.omni_range = 4.5
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	add_child(light)

	if body_scale != 1.0:
		sprite.scale = Vector3.ONE * body_scale
		glow.scale = Vector3.ONE * body_scale
		warn.scale = Vector3.ONE * body_scale
		light.omni_range *= body_scale
		light.light_energy *= body_scale

	hp = max_hp
	home = global_position
	hbar = EnemyHealthBar.new()
	hbar.name = "HealthBar"
	add_child(hbar)
	hbar.setup(max_hp, hp, 1.3 * body_scale, 0.02 * body_scale)
	add_to_group("hittable")
	add_to_group("ranged")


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
		state = HOVER
		state_t = 0.0

	match state:
		DORMANT:
			_move(Vector3.ZERO)
		HOVER:
			_strafe_t += delta
			if _strafe_t > 1.6:
				_strafe_t = 0.0
				_strafe = -_strafe
			var move := Vector3.ZERO
			if dist < keep_min:
				move = Vector3(-d.x, 0, -d.z).normalized() * hover_speed
			elif dist > keep_max:
				move = Vector3(d.x, 0, d.z).normalized() * hover_speed
			else:
				move = Vector3(-d.z, 0, d.x).normalized() * _strafe * hover_speed * 0.65
			_move(move * delta)
			if dist > 2.2 and dist < 11.0 and atk_cd <= 0.0:
				state = AIM
				state_t = 0.0
		AIM:
			_move(Vector3.ZERO)
			if state_t >= aim_time:
				_fire()
				state = FIRE
				state_t = 0.0
		FIRE:
			if state_t >= fire_time:
				atk_cd = recover_time + (0.6 if elite else 0.0)
				state = RECOVER
				state_t = 0.0
		RECOVER:
			_move(Vector3.ZERO)
			if state_t >= recover_time:
				state = HOVER
				state_t = 0.0

	_face(d)
	_visuals()


func _move(offset: Vector3) -> void:
	global_position += offset
	var x := clampf(global_position.x, home.x - 5.5, home.x + 5.5)
	var pz := terrain.path_z(x) if terrain else 0.0
	var z := clampf(global_position.z, pz - 0.9, pz + 0.9)
	var gy := terrain.ground_height(x, z) if terrain else 0.0
	global_position = Vector3(x, gy + altitude + sin(_t * 2.0) * 0.12, z)


func _face(d: Vector3) -> void:
	if absf(d.x) > 0.05:
		sprite.flip_h = d.x < 0.0


func _fire() -> void:
	var a := get_tree().get_first_node_in_group("audio")
	if a and a.has_method("play_bolt"):
		a.play_bolt()

	if player == null:
		return
	var target := player.global_position + Vector3(0, 0.9, 0)
	var dir := (target - global_position).normalized()
	if dir.length() < 0.01:
		dir = Vector3(1, 0, 0)
	var n := 3 if elite else 1
	for i in n:
		var spread := (float(i) - float(n - 1) * 0.5) * 0.16
		var shot := dir.rotated(Vector3.UP, spread)
		var b := MistBolt.new()
		b.player = player
		b.terrain = terrain
		b.damage = damage
		b.velocity = shot * bolt_speed
		add_child(b)
		b.top_level = true
		b.global_position = global_position + shot * 0.72


func _visuals() -> void:
	if _hurt > 0.0:
		_hurt -= get_process_delta_time()
		if _hurt <= 0.0:
			sprite.play("idle")

	var k := 0.0
	if state == AIM:
		k = clampf(state_t / aim_time, 0.0, 1.0)
	warn.visible = state == AIM
	if warn.visible:
		warn.position.y = 1.1 + sin(_t * 22.0) * 0.05
		warn.modulate.a = 0.5 + 0.5 * k

	if _hurt > 0.0:
		sprite.modulate = Color(2.0, 0.7, 0.7)
	elif state == AIM:
		sprite.modulate = Color.WHITE.lerp(Color(1.7, 1.9, 2.2), k)
	elif state == FIRE:
		sprite.modulate = Color(1.8, 2.0, 2.3)
	else:
		sprite.modulate = Color.WHITE

	if state == AIM:
		glow.modulate.a = 0.45 + 0.55 * k
		light.light_energy = 1.2 + 2.6 * k
		light.light_color = Color(0.55, 0.9, 1.0)
	elif state == FIRE:
		glow.modulate.a = 1.0
		light.light_energy = 4.5
		light.light_color = Color(0.8, 0.95, 1.0)
	else:
		glow.modulate.a = 0.32 + 0.14 * sin(_t * 3.0)
		light.light_energy = 0.9 + 0.25 * sin(_t * 3.6)
		light.light_color = Color(0.55, 0.72, 1.0)


func take_damage(amount: int, from: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	hp = maxi(0, hp - amount)
	health_changed.emit(hp, max_hp)
	if hbar:
		hbar.set_hp(hp)
	if state == AIM or state == FIRE:
		state = RECOVER
		state_t = 0.0
		atk_cd = 0.8
	sprite.play("hurt")
	_hurt = 0.2
	if from != Vector3.ZERO:
		var dir := global_position - from
		dir.y = 0.0
		if dir.length() > 0.01:
			global_position += dir.normalized() * 0.2
	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("ranged")
	died.emit()
	if warn:
		warn.visible = false
	if light:
		light.light_energy = 5.0
	if hbar:
		hbar.visible = false
	_spawn_feathers()
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector3.ONE * 0.08, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(sprite, "modulate:a", 0.0, 0.45)
	t.parallel().tween_property(glow, "modulate:a", 0.0, 0.45)
	t.parallel().tween_property(light, "light_energy", 0.0, 0.45)
	t.tween_callback(queue_free)


func _spawn_feathers() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var root := Node3D.new()
	root.position = global_position
	parent.add_child(root)
	var tw := create_tween()
	tw.set_parallel(true)
	for i in 6:
		var s := Sprite3D.new()
		s.texture = Art.glow_tex()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.006
		s.modulate = Color(0.58, 0.78, 1.0, 0.9)
		root.add_child(s)
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 1.0), randf_range(-0.6, 0.6)).normalized()
		tw.tween_property(s, "position", dir * randf_range(0.45, 1.0), 0.4).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.chain().tween_interval(0.45)
	tw.chain().tween_callback(root.queue_free)
