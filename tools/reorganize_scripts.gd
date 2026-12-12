extends Node
## One-shot migration: moves scripts into app/world/actors/ui/audio/art.
## Kept under tools/ as a record of the layout change; not autoloaded afterwards.

const MOVES := {
	"res://scripts/main.gd": "res://scripts/app/main.gd",
	"res://scripts/settings.gd": "res://scripts/app/settings.gd",
	"res://scripts/content.gd": "res://scripts/app/content.gd",
	"res://scripts/input_setup.gd": "res://scripts/app/input_setup.gd",
	"res://scripts/save_manager.gd": "res://scripts/app/save_manager.gd",
	"res://scripts/run_director.gd": "res://scripts/app/run_director.gd",

	"res://scripts/terrain.gd": "res://scripts/world/terrain.gd",
	"res://scripts/world.gd": "res://scripts/world/world.gd",
	"res://scripts/world_boss.gd": "res://scripts/world/world_boss.gd",
	"res://scripts/world_lantern_court.gd": "res://scripts/world/world_lantern_court.gd",
	"res://scripts/world_edges.gd": "res://scripts/world/world_edges.gd",
	"res://scripts/stage_builder.gd": "res://scripts/world/stage_builder.gd",
	"res://scripts/lantern_spot.gd": "res://scripts/world/lantern_spot.gd",
	"res://scripts/camera_rig.gd": "res://scripts/world/camera_rig.gd",

	"res://scripts/player.gd": "res://scripts/actors/player.gd",
	"res://scripts/npc.gd": "res://scripts/actors/npc.gd",
	"res://scripts/shadow.gd": "res://scripts/actors/shadow.gd",
	"res://scripts/mist_crow.gd": "res://scripts/actors/mist_crow.gd",
	"res://scripts/boss.gd": "res://scripts/actors/boss.gd",
	"res://scripts/mist_bolt.gd": "res://scripts/actors/mist_bolt.gd",
	"res://scripts/mist_tide.gd": "res://scripts/actors/mist_tide.gd",
	"res://scripts/wisp_core.gd": "res://scripts/actors/wisp_core.gd",
	"res://scripts/enemy_health_bar.gd": "res://scripts/actors/enemy_health_bar.gd",

	"res://scripts/hud.gd": "res://scripts/ui/hud.gd",
	"res://scripts/title_screen.gd": "res://scripts/ui/title_screen.gd",
	"res://scripts/dialogue_box.gd": "res://scripts/ui/dialogue_box.gd",
	"res://scripts/enemy_bar.gd": "res://scripts/ui/enemy_bar.gd",
	"res://scripts/end_screen.gd": "res://scripts/ui/end_screen.gd",
	"res://scripts/death_screen.gd": "res://scripts/ui/death_screen.gd",
	"res://scripts/status_panel.gd": "res://scripts/ui/status_panel.gd",
	"res://scripts/objective_panel.gd": "res://scripts/ui/objective_panel.gd",
	"res://scripts/interaction_prompt.gd": "res://scripts/ui/interaction_prompt.gd",
	"res://scripts/hud_toast.gd": "res://scripts/ui/hud_toast.gd",
	"res://scripts/skill_bar.gd": "res://scripts/ui/skill_bar.gd",
	"res://scripts/hud_flash.gd": "res://scripts/ui/hud_flash.gd",
	"res://scripts/hud_diamond.gd": "res://scripts/ui/hud_diamond.gd",
	"res://scripts/pause_menu.gd": "res://scripts/ui/pause_menu.gd",
	"res://scripts/touch_controls.gd": "res://scripts/ui/touch_controls.gd",
	"res://scripts/ui_button.gd": "res://scripts/ui/ui_button.gd",
	"res://scripts/ui_kit.gd": "res://scripts/ui/ui_kit.gd",

	"res://scripts/audio.gd": "res://scripts/audio/audio.gd",
	"res://scripts/art.gd": "res://scripts/art/art.gd",
	"res://scripts/character_art.gd": "res://scripts/art/character_art.gd",
}


func _ready() -> void:
	var moved := 0
	for from_path in MOVES:
		var to_path: String = MOVES[from_path]
		if _move(from_path, to_path):
			moved += 1
	print("reorganize_scripts: moved %d file(s)" % moved)
	get_tree().quit()


func _move(from_path: String, to_path: String) -> bool:
	var abs_from := ProjectSettings.globalize_path(from_path)
	var abs_to := ProjectSettings.globalize_path(to_path)
	if not FileAccess.file_exists(abs_from):
		return false
	DirAccess.make_dir_recursive_absolute(abs_to.get_base_dir())
	var err := DirAccess.rename_absolute(abs_from, abs_to)
	if err != OK:
		push_error("reorganize_scripts: failed %s -> %s (%s)" % [from_path, to_path, err])
		return false
	var uid_from := abs_from + ".uid"
	if FileAccess.file_exists(uid_from):
		DirAccess.rename_absolute(uid_from, abs_to + ".uid")
	return true
