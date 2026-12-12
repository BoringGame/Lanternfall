class_name PlayerData
extends Resource
## Tunable movement, combat, dash and lantern-burst values for the player.
## Values left at -1 keep the script default.

@export var max_hp := -1
@export var max_stamina := -1.0
@export var speed := -1.0
@export var accel := -1.0
@export var friction := -1.0
@export var jump_velocity := -1.0
@export var gravity := -1.0
@export var attack_duration := -1.0
@export var attack_cooldown := -1.0
@export var attack_hit_time := -1.0
@export var heavy_hit_time := -1.0
@export var attack_range := -1.0
@export var attack_z_half := -1.0
@export var heavy_z_half := -1.0
@export var attack_y_half := -1.0
@export var attack_damage := -1
@export var heavy_damage := -1
@export var heavy_range := -1.0
@export var dash_cost := -1.0
@export var heavy_cost := -1.0
@export var burst_cooldown := -1.0
@export var burst_damage := -1
@export var burst_radius := -1.0
@export var input_buffer := -1.0
@export var coyote_time := -1.0
