class_name Main
extends Node3D
## Lanternfall — an HD-2D diorama demo.
## Orchestrates the stage, run content, save state and HUD wiring.

var terrain: Terrain
var diorama: Diorama
var rig: CameraRig
var run_director: RunDirector
var hud: HUD
var player: Player
var audio: AudioDirector
var run_root: Node3D
var lanterns_lit := 0
var spawn_pos := Vector3.ZERO
var checkpoint_pos := Vector3.ZERO
var _shrine_pos := Vector3.ZERO
var _shrine_marker: Sprite3D
var _shrine_used := false
var _sky_lanterns_spawned := false
var _loading_save := false


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	InputSetup.register_all()
	StageBuilder.build_environment(self)
	StageBuilder.build_lighting(self)

	terrain = Terrain.new()
	terrain.name = "Terrain"
	add_child(terrain)

	_create_diorama()

	var player_scene: PackedScene = load("res://scenes/player.tscn")
	player = player_scene.instantiate() as Player
	player.terrain = terrain
	add_child(player)
	var spawn_x := -29.3
	var area := Content.area("mistbound_pass")
	if area:
		spawn_x = area.player_spawn_x
	player.global_position = Vector3(spawn_x - 3, terrain.ground_height(spawn_x, terrain.path_z(spawn_x)) + 0.05, terrain.path_z(spawn_x))
	spawn_pos = player.global_position
	checkpoint_pos = spawn_pos

	run_root = Node3D.new()
	run_root.name = "RunContent"
	add_child(run_root)

	run_director = RunDirector.new()
	run_director.name = "RunDirector"
	add_child(run_director)
	run_director.setup(self)
	_build_shrine()
	run_director.spawn_initial()

	rig = StageBuilder.build_camera(self, player)
	player.attacked.connect(_on_player_attacked)
	player.damaged.connect(_on_player_damaged)
	player.burst_cast.connect(_on_player_burst)
	StageBuilder.build_post(self)
	audio = AudioDirector.new()
	audio.name = "Audio"
	add_child(audio)
	audio.setup(player)
	_build_hud()
	player.died.connect(_on_player_died)
	hud.restart_requested.connect(_on_restart)


func _on_restart(full_reset: bool) -> void:
	Engine.time_scale = 1.0
	if not is_instance_valid(player):
		return
	if full_reset:
		_full_restart()
	else:
		_checkpoint_restart()
	if rig:
		rig.set_ending(false)
		rig.snap_to_target()
	if hud:
		hud.refresh_objective()


func _create_diorama() -> void:
	diorama = Diorama.new()
	diorama.name = "Diorama"
	add_child(diorama)
	diorama.setup(terrain)
	for s in get_tree().get_nodes_in_group("lanterns"):
		s.lit_up.connect(_on_lantern_lit)


func _checkpoint_restart() -> void:
	run_director.restart_checkpoint()


func _full_restart() -> void:
	_dispose_run_content()
	if is_instance_valid(diorama):
		remove_child(diorama)
		diorama.queue_free()
	diorama = null
	lanterns_lit = 0
	_shrine_used = false
	_shrine_marker = null
	_sky_lanterns_spawned = false
	_loading_save = false
	checkpoint_pos = spawn_pos

	player.reset_for_run(spawn_pos, false)
	run_director.apply_player_stats()
	_create_diorama()

	run_root = Node3D.new()
	run_root.name = "RunContent"
	add_child(run_root)
	_build_shrine()
	run_director.spawn_initial()

	if hud:
		hud.diorama = diorama
		hud.boss_defeated = false
		hud.shrine_active = true
		hud.shrine_pos = _shrine_pos


func _dispose_run_content() -> void:
	if is_instance_valid(run_root):
		remove_child(run_root)
		run_root.queue_free()
	run_root = null
	run_director.reset()


func _on_player_died() -> void:
	if hud:
		hud.show_death()


func _on_lantern_lit() -> void:
	lanterns_lit += 1
	if _loading_save:
		if lanterns_lit >= 4 and diorama:
			diorama.open_gate()
		return
	if audio:
		audio.play_chime()
	if player:
		player.heal(20)
	if hud:
		hud.show_toast("灯亮了一盏，暖意顺着山道过来")
	if lanterns_lit >= 4 and diorama:
		diorama.open_gate()
	if hud:
		if lanterns_lit >= 4:
			hud.show_toast("山门的灯亮了。往雾里走。")
		else:
			hud.show_toast("山道亮起一盏灯    %d / 4" % lanterns_lit)
		hud.refresh_objective()


# ---------------------------------------------------------------------------
# Player feedback
# ---------------------------------------------------------------------------

func _on_player_attacked() -> void:
	if rig:
		rig.punch(0.18)


func _on_player_damaged(_amount: int) -> void:
	if rig:
		rig.punch(0.5)


func _on_player_burst() -> void:
	if rig:
		rig.punch(0.65)
	if hud:
		hud.flash_burst()
	if audio:
		audio.play_chime()


# ---------------------------------------------------------------------------
# Ending
# ---------------------------------------------------------------------------

func _on_ending_chosen(id: String) -> void:
	_save_game()
	if hud:
		hud.show_toast("灯留在了山上" if id == "stay" else "你提起了灯")
	# if audio:
	# 	audio.play_chime()


# ---------------------------------------------------------------------------
# Shrine and save / load
# ---------------------------------------------------------------------------

func _on_shrine_interact() -> void:
	if player == null or hud == null or hud.dead or hud.ended:
		return
	if player.global_position.distance_to(_shrine_pos) > 3.2:
		return
	_shrine_used = true
	if _shrine_marker:
		_shrine_marker.visible = false
	var cx := _shrine_pos.x
	checkpoint_pos = Vector3(cx, terrain.ground_height(cx, terrain.path_z(cx)) + 0.05, terrain.path_z(cx))
	player.hp = player.max_hp
	player.health_changed.emit(player.hp, player.max_hp)
	hud.show_toast("在石灯下歇了一会儿，这里是新的歇脚处")
	# if audio:
	# 	audio.play_chime()


func _save_game() -> void:
	if player == null:
		return
	if not SaveManager.write(SaveManager.capture(self)):
		if hud:
			hud.show_toast("灯路没能记下")
		return
	if hud:
		hud.update_save_hint(true)
		hud.show_toast("灯路已记下")


func _load_game() -> bool:
	var snap := SaveManager.read()
	if snap == null:
		return false
	SaveManager.apply(self, snap)
	return true


func _load_from_menu() -> void:
	if not SaveManager.exists():
		if hud:
			hud.show_toast("还没有存过灯")
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	if hud:
		hud.restart(false, false)
	_full_restart()
	_load_game()
	if rig:
		rig.set_ending(false)
		rig.snap_to_target()
	if hud:
		hud.refresh_objective()


# ---------------------------------------------------------------------------
# Ending effects
# ---------------------------------------------------------------------------

func _spawn_sky_lanterns() -> void:
	var parent: Node = run_root if is_instance_valid(run_root) else self
	var tex := _sky_lantern_tex()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.98)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.05
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.62, 0.28)
	mat.emission_energy_multiplier = 1.3
	quad.material = mat

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(31.0, 0.5, 18.0)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 1.65
	pm.gravity = Vector3(0, 0.2, 0.02)
	pm.scale_min = 0.45
	pm.scale_max = 1.35
	pm.angle_min = -12.0
	pm.angle_max = 12.0
	pm.angular_velocity_min = -5.0
	pm.angular_velocity_max = 5.0
	pm.color = Color(1.0, 0.86, 0.64, 1.0)

	var p := GPUParticles3D.new()
	p.name = "SkyLanterns"
	p.amount = 800
	p.lifetime = 10.0
	p.one_shot = true
	p.explosiveness = 0.08
	p.preprocess = 0.0
	p.position = Vector3(94, 5.2, -4)
	p.process_material = pm
	p.draw_pass_1 = quad
	p.emitting = true
	p.visibility_aabb = AABB(Vector3(-60, -15, -55), Vector3(120, 70, 100))
	parent.add_child(p)


func _sky_lantern_tex() -> ImageTexture:
	var img := Image.create_empty(20, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ctr := Vector2(10.0, 13.0)
	for y in 28:
		for x in 20:
			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(ctr)
			if d < 10.0:
				img.set_pixel(x, y, Color(1.0, 0.64, 0.28, (1.0 - d / 10.0) * 0.16))
	for y in range(5, 19):
		for x in range(5, 15):
			var edge := x <= 6 or x >= 13 or y <= 6 or y >= 17
			var c := Color(0.95, 0.55, 0.22, 1.0) if edge else Color(1.0, 0.79, 0.45, 1.0)
			img.set_pixel(x, y, c)
	for y in range(8, 16):
		for x in range(7, 13):
			img.set_pixel(x, y, Color(1.0, 0.95, 0.72, 1.0))
	for x in range(8, 12):
		img.set_pixel(x, 4, Color(0.8, 0.42, 0.16, 1.0))
		img.set_pixel(x, 19, Color(0.8, 0.42, 0.16, 1.0))
	img.set_pixel(9, 20, Color(0.9, 0.55, 0.2, 1.0))
	img.set_pixel(10, 20, Color(0.9, 0.55, 0.2, 1.0))
	img.set_pixel(9, 21, Color(0.9, 0.55, 0.2, 1.0))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------------------
# Shrine props
# ---------------------------------------------------------------------------

func _build_shrine() -> void:
	var sx := 14.0
	var z_offset := -2.2
	var area := Content.area("mistbound_pass")
	if area:
		sx = area.shrine_x
		z_offset = area.shrine_z_offset
	var sz := terrain.path_z(sx) + z_offset
	_shrine_pos = Vector3(sx, terrain.ground_height(sx, sz), sz)

	var root := Node3D.new()
	root.name = "RestShrine"
	root.position = _shrine_pos
	run_root.add_child(root)

	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.3, 0.31, 0.34)
	stone.roughness = 0.92

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.42, 0.9)
	base.mesh = bm
	base.material_override = stone
	base.position.y = 0.21
	root.add_child(base)

	var col := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.4, 0.8, 0.4)
	col.mesh = cm
	col.material_override = stone
	col.position.y = 0.8
	root.add_child(col)

	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(1.0, 0.84, 0.58)
	paper.emission_enabled = true
	paper.emission = Color(1.0, 0.7, 0.36)
	paper.emission_energy_multiplier = 2.4
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.44, 0.52, 0.44)
	lamp.mesh = lm
	lamp.material_override = paper
	lamp.position.y = 1.46
	root.add_child(lamp)

	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.7, 0.09, 0.7)
	roof.mesh = rm
	roof.material_override = stone
	roof.position.y = 1.76
	root.add_child(roof)

	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.68, 0.36)
	li.light_energy = 1.9
	li.omni_range = 6.5
	li.position.y = 1.5
	root.add_child(li)


	var g := Sprite3D.new()
	g.texture = Art.glow_tex()
	g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	g.pixel_size = 0.02
	g.position.y = 1.46
	g.modulate = Color(1.0, 0.78, 0.45, 0.55)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = Art.glow_tex()
	gm.albedo_color = Color(1.0, 0.72, 0.4, 0.4)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	g.material_override = gm
	root.add_child(g)


	_shrine_marker = Sprite3D.new()
	_shrine_marker.texture = Art.marker_tex()
	_shrine_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_shrine_marker.pixel_size = 0.0065
	_shrine_marker.modulate = Color(1.0, 0.8, 0.5)
	_shrine_marker.position.y = 2.25
	root.add_child(_shrine_marker)


# ---------------------------------------------------------------------------
# Runtime
# ---------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if player == null or hud == null:
		return
	if hud.boss_defeated and not hud.ended and player.global_position.x > 62.0:
		run_director.spawn_after_boss()
	if hud.ended and not _sky_lanterns_spawned:
		_sky_lanterns_spawned = true
		if rig:
			rig.set_ending(true)
		_spawn_sky_lanterns()
	if hud.dead or hud.ended:
		return
	if hud.boss_defeated and hud.ending_choice == "" and not hud.choice_open and not hud.is_dialogue_open() and player.global_position.x > 100.8:
		hud.show_ending_choice()
		return
	if _shrine_used:
		return
	var d := player.global_position - _shrine_pos
	if Vector2(d.x, d.z).length() < 2.6:
		_shrine_used = true
		if _shrine_marker:
			_shrine_marker.visible = false
		player.hp = player.max_hp
		player.health_changed.emit(player.hp, player.max_hp)
		var cx := _shrine_pos.x
		checkpoint_pos = Vector3(cx, terrain.ground_height(cx, terrain.path_z(cx)) + 0.05, terrain.path_z(cx))
		hud.show_toast("在石灯下歇了一会儿，这里是新的歇脚处")
		# if audio:
		# 	audio.play_chime()


# ---------------------------------------------------------------------------
# HUD wiring
# ---------------------------------------------------------------------------

func _build_hud() -> void:
	hud = HUD.new()
	hud.name = "HUD"
	var layer := CanvasLayer.new()
	layer.name = "UILayer"
	layer.layer = 30
	add_child(layer)
	layer.add_child(hud)
	hud.setup(player, terrain, diorama)
	hud.audio = audio
	hud.shrine_active = true
	hud.shrine_pos = _shrine_pos
	hud.update_save_hint(SaveManager.exists())
	hud.shrine_interact.connect(_on_shrine_interact)
	hud.load_requested.connect(_load_from_menu)
	hud.ending_chosen.connect(_on_ending_chosen)
	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	pause.hud = hud
	pause.audio = audio
	layer.add_child(pause)
	hud.pause_menu = pause
	pause.save_requested.connect(_save_game)
	pause.load_requested.connect(_load_from_menu)
	var touch := TouchControls.new()
	touch.name = "Touch"
	touch.hud = hud
	layer.add_child(touch)
