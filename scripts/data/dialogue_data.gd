class_name DialogueData
extends Resource
## Speaker and lines for one talkable NPC.

@export var speaker := ""
@export var prompt_text := ""
@export var lines: Array[String] = []
@export var body_scale := 1.0
@export var tint := Color.WHITE
@export var kind := ""
@export var position_x := -999.0
@export var z_offset := 0.0
@export var ground_z_offset := 0.0
@export var ground_lift := 0.2
