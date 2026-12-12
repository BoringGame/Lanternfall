class_name NPC
extends Node3D
## A talkable villager that builds its own pixel sprite and holds a list of
## lines for the HUD to type out.

var display_name := "守灯人"
var lines: Array[String] = []
var prompt_text := "交谈"
var body_scale := 1.0
var tint := Color.WHITE
var kind := "elder"

var sprite: AnimatedSprite3D
var _t := 0.0


func _ready() -> void:
	sprite = AnimatedSprite3D.new()
	sprite.name = "Sprite"
	if kind == "elder":
		sprite.sprite_frames = CharacterArt.build_keeper()
	elif kind == "girl":
		sprite.sprite_frames = CharacterArt.build_girl()
	else:
		sprite.sprite_frames = CharacterArt.build_wanderer()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.pixel_size = 0.034
	sprite.position = Vector3(0, 0.99, 0)
	sprite.scale = Vector3.ONE * body_scale
	sprite.modulate = tint
	sprite.play("idle")
	add_child(sprite)
	if kind == "elder":
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.72, 0.4)
		lamp.light_energy = 0.9
		lamp.omni_range = 3.8
		lamp.position = Vector3(0.6, 1.55, 0.15)
		add_child(lamp)
	elif kind == "girl":
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.76, 0.46)
		lamp.light_energy = 0.55
		lamp.omni_range = 2.8
		lamp.position = Vector3(0.34, 0.86, 0.1)
		add_child(lamp)
	add_to_group("npcs")


func _process(delta: float) -> void:
	_t += delta
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p and sprite:
		sprite.flip_h = p.global_position.x < global_position.x
	# gentle idle sway
	if sprite:
		sprite.position.y = 0.99 + sin(_t * 1.3) * 0.012
