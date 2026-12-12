class_name RunDirector
extends Node
## Owns the run's content lifetime: villagers, shadows, crows, wisp cores and
## the Mist Warden. Main keeps the stage, save state and flow; this node owns
## what gets spawned, cleared and respawned between checkpoints.

var main: Main
var area: AreaData
var shadows: Array[ShadowWisp] = []
var boss: MistWarden
var cores_picked: Array[int] = []
var _new_area_crows := false
var _peak_guide_spawned := false


func setup(host: Main) -> void:
	main = host
	area = Content.area("mistbound_pass")


func spawn_initial() -> void:
	_add_npcs()
	_add_shadow()
	_add_crows()
	_add_cores()
	_add_boss()


func reset() -> void:
	shadows.clear()
	boss = null
	cores_picked.clear()
	_new_area_crows = false
	_peak_guide_spawned = false


func restart_checkpoint() -> void:
	var boss_was_defeated := main.hud != null and main.hud.boss_defeated
	_new_area_crows = false
	clear_enemies()
	main.player.reset_for_run(main.checkpoint_pos, true)
	_add_shadow()
	_add_crows()
	if not boss_was_defeated:
		_add_boss()


func clear_enemies() -> void:
	for group in ["enemies", "ranged"]:
		for e in get_tree().get_nodes_in_group(group):
			if not is_instance_valid(e):
				continue
			var p := e.get_parent()
			if p:
				p.remove_child(e)
			e.queue_free()
	shadows.clear()
	boss = null


func remove_boss() -> void:
	if boss and is_instance_valid(boss):
		boss.queue_free()
	boss = null


func spawn_after_boss() -> void:
	if _new_area_crows:
		return
	_new_area_crows = true
	# These two only appear once the Mist Warden has fallen and the player
	# steps past the old arena, so the ridge does not read as an empty walk.
	var xs: Array[float] = [76.0, 88.0]
	if area and not area.peak_crow_xs.is_empty():
		xs = area.peak_crow_xs
	for i in xs.size():
		_spawn_crow(xs[i], false, "MistCrowPeak%d" % (i + 1))


func spawn_peak_guide() -> void:
	_add_peak_guide()


func apply_player_stats() -> void:
	var p := main.player
	if p == null:
		return
	p.max_hp = p.base_max_hp
	p.damage_mul = 1.0
	p.hp = mini(p.hp, p.max_hp)
	p.health_changed.emit(p.hp, p.max_hp)


func _add_npcs() -> void:
	var terrain := main.terrain
	var run_root := main.run_root

	var elder := NPC.new()
	elder.display_name = "守灯人 · 沅"
	elder.prompt_text = "守灯人"
	elder.body_scale = 1.05
	elder.tint = Color(0.92, 0.92, 0.98)
	elder.lines = [
		"灯落之夜，山道上的灯要一盏一盏点亮。",
		"四盏石灯，一盏都不能少。",
		"点齐了，山门的雾才会散。去吧。",
	]
	var elder_data := Content.dialogue("elder")
	if elder_data:
		elder.display_name = elder_data.speaker
		elder.prompt_text = elder_data.prompt_text
		elder.lines.assign(elder_data.lines)
		elder.body_scale = elder_data.body_scale
		elder.tint = elder_data.tint
		if elder_data.kind != "":
			elder.kind = elder_data.kind
	var ex := -24.2
	var ez := terrain.path_z(ex) + 1.6
	elder.position = Vector3(ex - 4, terrain.ground_height(ex, ez) + 0.2, ez - 2.2)
	if elder_data and elder_data.position_x > -900.0:
		var px := elder_data.position_x
		var pz := terrain.path_z(px) + elder_data.z_offset
		var gz := terrain.path_z(px) + elder_data.ground_z_offset
		elder.position = Vector3(px, terrain.ground_height(px, gz) + elder_data.ground_lift, pz)
	run_root.add_child(elder)

	var kid := NPC.new()
	kid.display_name = "阿萤"
	kid.prompt_text = "阿萤"
	kid.kind = "girl"
	kid.body_scale = 0.72
	kid.tint = Color(1.0, 0.96, 0.94)
	kid.lines = [
		"妈妈说，灯亮着的时候，影子就不敢出来。",
		"你的灯好亮呀！可以借我看看吗？",
		"……嗯！等我长大了，也要当守灯人。",
	]
	var kid_data := Content.dialogue("girl")
	if kid_data:
		kid.display_name = kid_data.speaker
		kid.prompt_text = kid_data.prompt_text
		kid.lines.assign(kid_data.lines)
		kid.body_scale = kid_data.body_scale
		kid.tint = kid_data.tint
		if kid_data.kind != "":
			kid.kind = kid_data.kind
	var kx := 12.0
	kid.position = Vector3(kx, terrain.ground_height(kx, terrain.path_z(kx) - 2.2), terrain.path_z(kx) - 1.1)
	if kid_data and kid_data.position_x > -900.0:
		var px := kid_data.position_x
		var pz := terrain.path_z(px) + kid_data.z_offset
		var gz := terrain.path_z(px) + kid_data.ground_z_offset
		kid.position = Vector3(px, terrain.ground_height(px, gz) + kid_data.ground_lift, pz)
	run_root.add_child(kid)


func _add_shadow() -> void:
	var terrain := main.terrain
	var run_root := main.run_root
	var xs: Array[float] = [-4.0, 6.0, 22.0]
	if area and not area.shadow_xs.is_empty():
		xs = area.shadow_xs
	for i in xs.size():
		var sx: float = xs[i]
		var s := ShadowWisp.new()
		s.name = "ShadowWisp%d" % (i + 1)
		s.player = main.player
		s.terrain = terrain
		s.position = Vector3(sx, terrain.ground_height(sx, terrain.path_z(sx)), terrain.path_z(sx))
		run_root.add_child(s)
		s.died.connect(_on_shadow_died.bind(s))
		shadows.append(s)


func _add_crows() -> void:
	# The first-phase crows were removed: their hover height made melee reach
	# feel unfair in the 2.5D lanes. Peak crows still spawn after the boss.
	pass


func _spawn_crow(x: float, is_elite: bool, node_name: String) -> void:
	var terrain := main.terrain
	var c := MistCrow.new()
	c.name = node_name
	c.player = main.player
	c.terrain = terrain
	if is_elite:
		c.elite = true
		c.max_hp = 140
		c.body_scale = 1.25
		c.damage = 10
		c.display_name = "雾 鸦 · 巡 夜"
		c.subtitle = "山 门 · 哨 长"
	c._apply_data()
	var z := terrain.path_z(x)
	c.position = Vector3(x, terrain.ground_height(x, z) + c.altitude, z)
	main.run_root.add_child(c)
	c.died.connect(_on_crow_died.bind(c))


func _add_peak_guide() -> void:
	if _peak_guide_spawned or main.run_root == null:
		return
	_peak_guide_spawned = true
	var terrain := main.terrain
	var guide := NPC.new()
	guide.display_name = "引路人 · 归"
	guide.prompt_text = "引路人"
	guide.body_scale = 0.98
	guide.tint = Color(1.0, 0.92, 0.82)
	guide.lines = [
		"过了这道月门，就出了雾隐山道。",
		"灯落之后，山外还有很长的夜路。",
		"你提的灯，记得带在身上。",
		"灯只有一盏。带走，还是留下，到了月门前再定。",
	]
	var guide_data := Content.dialogue("guide")
	if guide_data:
		guide.display_name = guide_data.speaker
		guide.prompt_text = guide_data.prompt_text
		guide.lines.assign(guide_data.lines)
		guide.body_scale = guide_data.body_scale
		guide.tint = guide_data.tint
		if guide_data.kind != "":
			guide.kind = guide_data.kind
	var gx := 94.0
	if area and area.guide_x > 0.0:
		gx = area.guide_x
	var gz := terrain.path_z(gx) + 1.8
	guide.position = Vector3(gx, terrain.ground_height(gx, gz) + 0.2, gz)
	if guide_data and guide_data.position_x > -900.0:
		var px := guide_data.position_x
		var pz := terrain.path_z(px) + guide_data.z_offset
		var gz2 := terrain.path_z(px) + guide_data.ground_z_offset
		guide.position = Vector3(px, terrain.ground_height(px, gz2) + guide_data.ground_lift, pz)
	main.run_root.add_child(guide)


func _on_crow_died(_c: MistCrow = null) -> void:
	if main.hud:
		main.hud.show_toast("雾鸦散了，山道静了一瞬")


func _add_cores() -> void:
	var terrain := main.terrain
	var run_root := main.run_root
	var spots: Array[Vector3] = [Vector3(28.0, 0, 0.7)]
	if area and not area.core_spots.is_empty():
		spots = area.core_spots
	for i in spots.size():
		var p: Vector3 = spots[i]
		var c := WispCore.new()
		c.name = "Core%d" % (i + 1)
		c.player = main.player
		if area:
			c.value = area.core_heal
		var cx := p.x
		var cz := terrain.path_z(cx) + p.z
		c.position = Vector3(cx, terrain.ground_height(cx, cz) + 1.45, cz)
		run_root.add_child(c)
		c.picked_up.connect(_on_core_picked.bind(i))


func _on_core_picked(value: int, index: int) -> void:
	if not cores_picked.has(index):
		cores_picked.append(index)
	if main.player:
		main.player.hp = mini(main.player.max_hp, main.player.hp + value)
		main.player.health_changed.emit(main.player.hp, main.player.max_hp)
	if main.hud:
		main.hud.show_toast("拾到一簇灯芯   恢复 %d 点血量" % value)
	if main.audio:
		main.audio.play_chime()


func _add_boss() -> void:
	var terrain := main.terrain
	boss = MistWarden.new()
	boss.name = "MistWarden"
	boss.player = main.player
	boss.terrain = terrain
	var bx := 52.5
	if area and area.boss_x > 0.0:
		bx = area.boss_x
	boss.position = Vector3(bx + 7, terrain.ground_height(bx, terrain.path_z(bx)) + 2.0, terrain.path_z(bx))
	main.run_root.add_child(boss)
	boss.died.connect(_on_boss_died)
	boss.awakened.connect(_on_boss_awakened)
	boss.phase_changed.connect(_on_boss_phase)


func _on_boss_awakened() -> void:
	if main.hud:
		main.hud.show_toast("守雾者从雾里站了起来")


func _on_boss_phase(p: int) -> void:
	if main.hud:
		main.hud.show_toast("守雾者裂开雾壳。低空雾潮会压过来，跳过去。" if p == 2 else "守雾者进入终相。雾潮更密了。")
	if main.diorama:
		main.diorama.pulse_final()
	if main.rig:
		main.rig.punch(0.7)


func _on_boss_died() -> void:
	if main.hud:
		main.hud.boss_defeated = true
		main.hud.hide_enemy_bar()
		main.hud.show_toast("守雾者散了。月门的方向亮了起来。")
		main.hud.refresh_objective()
	spawn_peak_guide()
	if main.diorama:
		main.diorama.open_final()


func _on_shadow_died(_s: ShadowWisp = null) -> void:
	if main.hud:
		main.hud.show_toast("影子散了，山道的灯又亮了一层")
	if main.diorama == null:
		return
	for l in main.diorama.lanterns:
		var lt: OmniLight3D = l["light"]
		if lt:
			var tw := create_tween()
			tw.tween_property(lt, "light_energy", l["energy"] * 2.2, 0.3)
			tw.tween_property(lt, "light_energy", l["energy"], 1.6)
