class_name SaveManager
extends RefCounted
## Single-slot save for Lanternfall: captures the run, writes a versioned
## ConfigFile and restores it into the game root.
##
## The save schema lives here; Main only decides when to call it. This keeps
## file I/O and save-format details out of the scene orchestrator.

const PATH := "user://lanternfall_save.cfg"
const VERSION := 1


class Snapshot:
	var lanterns: Array[float] = []
	var cores: Array[int] = []
	var boss_defeated := false
	var shrine_used := false
	var checkpoint_x := 14.0
	var player_pos := Vector3.ZERO
	var ending := ""
	var hp := 100


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


static func capture(host: Main) -> Snapshot:
	var snap := Snapshot.new()
	for n in host.get_tree().get_nodes_in_group("lanterns"):
		var ls := n as LanternSpot
		if ls and ls.lit:
			snap.lanterns.append(ls.global_position.x)
	snap.cores.assign(host.run_director.cores_picked)
	snap.boss_defeated = host.hud != null and host.hud.boss_defeated
	snap.shrine_used = host._shrine_used
	snap.checkpoint_x = host.checkpoint_pos.x
	snap.player_pos = host.player.global_position
	snap.ending = host.hud.ending_choice if host.hud else ""
	snap.hp = host.player.hp
	return snap


static func write(snap: Snapshot) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", VERSION)
	cfg.set_value("progress", "lanterns", snap.lanterns)
	cfg.set_value("progress", "cores", snap.cores)
	cfg.set_value("progress", "boss_defeated", snap.boss_defeated)
	cfg.set_value("progress", "shrine_used", snap.shrine_used)
	cfg.set_value("progress", "checkpoint_x", snap.checkpoint_x)
	cfg.set_value("progress", "player_x", snap.player_pos.x)
	cfg.set_value("progress", "player_z", snap.player_pos.z)
	cfg.set_value("progress", "ending", snap.ending)
	cfg.set_value("progress", "hp", snap.hp)
	return cfg.save(PATH) == OK


static func read() -> Snapshot:
	if not exists():
		return null
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return null
	var version := int(cfg.get_value("save", "version", 0))
	if version > VERSION:
		return null
	var snap := Snapshot.new()
	var raw_lanterns := cfg.get_value("progress", "lanterns", []) as Array
	for v in raw_lanterns:
		snap.lanterns.append(float(v))
	var raw_cores := cfg.get_value("progress", "cores", []) as Array
	for v in raw_cores:
		snap.cores.append(int(v))
	snap.boss_defeated = bool(cfg.get_value("progress", "boss_defeated", false))
	snap.shrine_used = bool(cfg.get_value("progress", "shrine_used", false))
	snap.checkpoint_x = float(cfg.get_value("progress", "checkpoint_x", 14.0))
	snap.player_pos = Vector3(
		float(cfg.get_value("progress", "player_x", 0.0)),
		0.0,
		float(cfg.get_value("progress", "player_z", 0.0))
	)
	snap.ending = str(cfg.get_value("progress", "ending", ""))
	snap.hp = int(cfg.get_value("progress", "hp", 100))
	return snap


static func apply(host: Main, snap: Snapshot) -> void:
	host._loading_save = true
	host.lanterns_lit = 0
	var lanterns: Array[LanternSpot] = []
	for n in host.get_tree().get_nodes_in_group("lanterns"):
		var ls := n as LanternSpot
		if ls:
			lanterns.append(ls)
	lanterns.sort_custom(func(a: LanternSpot, b: LanternSpot) -> bool:
		return a.global_position.x < b.global_position.x
	)
	for ls2 in lanterns:
		for lp in snap.lanterns:
			if absf(ls2.global_position.x - lp) < 0.75:
				ls2.light_up()
				break

	host.run_director.cores_picked.clear()
	host.run_director.cores_picked.append_array(snap.cores)
	for ci in snap.cores:
		var node := host.run_root.get_node_or_null("Core%d" % (ci + 1))
		if node:
			node.queue_free()

	host._shrine_used = snap.shrine_used
	if host._shrine_used:
		var cx := snap.checkpoint_x
		host.checkpoint_pos = Vector3(
			cx,
			host.terrain.ground_height(cx, host.terrain.path_z(cx)) + 0.05,
			host.terrain.path_z(cx)
		)
		if host._shrine_marker:
			host._shrine_marker.visible = false
	else:
		host.checkpoint_pos = host.spawn_pos

	if snap.boss_defeated:
		host.run_director.remove_boss()
		if host.diorama:
			host.diorama.open_final()
		if host.hud:
			host.hud.boss_defeated = true
		host.run_director.spawn_peak_guide()
	elif host.hud:
		host.hud.boss_defeated = false

	host.run_director.apply_player_stats()
	var px := clampf(snap.player_pos.x, -40.0, 106.0)
	var z_half := 2.1
	if px > 43.0 and px < 63.4:
		z_half = 2.7
	var pz := clampf(
		snap.player_pos.z,
		host.terrain.path_z(px) - z_half,
		host.terrain.path_z(px) + z_half
	)
	var pos := Vector3(px, host.terrain.ground_height(px, pz) + 0.05, pz)
	host.player.reset_for_run(pos, true)
	host.player.hp = host.player.max_hp
	host.player.health_changed.emit(host.player.hp, host.player.max_hp)

	if host.hud:
		host.hud.diorama = host.diorama
		host.hud.boss_defeated = snap.boss_defeated
		host.hud.shrine_active = true
		host.hud.shrine_pos = host._shrine_pos
		host.hud.ending_choice = snap.ending
		host.hud.refresh_objective()
		host.hud.update_save_hint(true)

	host._loading_save = false
	if host.rig:
		host.rig.snap_to_target()
	if host.hud:
		host.hud.show_toast("灯路接上了")
