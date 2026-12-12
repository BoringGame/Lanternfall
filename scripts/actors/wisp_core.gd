class_name WispCore
extends Node3D
## A floating wisp core: walk into it to restore health.

signal picked_up(amount: int)

var player: Player
var value := 30
var taken := false
var sprite: Sprite3D
var light: OmniLight3D

var _t := 0.0
var _base_y := 0.0


func _ready() -> void:
	var img := _flame_image()
	sprite = Sprite3D.new()
	sprite.name = "Core"
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.pixel_size = 0.05
	sprite.position = Vector3(0, 0.0, 0)
	add_child(sprite)

	var beam := Sprite3D.new()
	beam.texture = Art.glow_tex()
	beam.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	beam.pixel_size = 0.028
	beam.scale = Vector3(0.65, 4.8, 1.0)
	beam.modulate = Color(1.0, 0.82, 0.48, 0.5)
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.albedo_texture = Art.glow_tex()
	bm.albedo_color = Color(1.0, 0.8, 0.45, 0.42)
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam.material_override = bm
	beam.position = Vector3(0, 0.9, 0)
	add_child(beam)

	var mark := Sprite3D.new()
	mark.name = "Mark"
	mark.texture = Art.marker_tex()
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.pixel_size = 0.009
	mark.modulate = Color(1.0, 0.8, 0.45)
	mark.position = Vector3(0, 0.78, 0)
	add_child(mark)

	var halo := Sprite3D.new()
	halo.texture = Art.glow_tex()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.pixel_size = 0.02
	halo.modulate = Color(1.0, 0.82, 0.45, 0.7)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_texture = Art.glow_tex()
	hm.albedo_color = Color(1.0, 0.8, 0.42, 0.4)
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo.material_override = hm
	add_child(halo)

	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.42)
	light.light_energy = 1.7
	light.omni_range = 4.2
	add_child(light)

	_base_y = position.y
	add_to_group("cores")


func _process(delta: float) -> void:
	if taken:
		return
	_t += delta
	position.y = _base_y + sin(_t * 2.2) * 0.1
	if sprite:
		sprite.scale = Vector3.ONE * (1.0 + sin(_t * 6.0) * 0.05)
	var mark := get_node_or_null("Mark") as Sprite3D
	if mark:
		mark.position.y = 0.78 + sin(_t * 2.4) * 0.05
	if light:
		light.light_energy = 1.0 + 0.3 * sin(_t * 5.0)

	if player and is_instance_valid(player):
		var d := player.global_position - global_position
		if Vector2(d.x, d.z).length() < 1.6 and absf(d.y) < 2.2:
			_take()


func _take() -> void:
	taken = true
	picked_up.emit(value)
	if light:
		light.light_energy = 4.0
	var t := create_tween()
	# if sprite:
	# 	t.tween_property(sprite, "scale", Vector3.ONE * 2.4, 0.25)
	# 	t.parallel().tween_property(sprite, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)


func _flame_image() -> Image:
	var img := Image.create(10, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var hot := Color("fff6cf")
	var mid := Color("ffd06a")
	var low := Color("ff9a3c")
	var dark := Color("c2542a")
	var rows := [
		[4, 5, dark],
		[4, 5, low],
		[3, 6, low],
		[3, 6, mid],
		[2, 7, mid],
		[2, 7, hot],
		[2, 7, hot],
		[3, 6, mid],
		[3, 6, low],
		[4, 5, low],
		[4, 5, dark],
	]
	for i in rows.size():
		var r: Array = rows[i]
		var x0: int = r[0]
		var x1: int = r[1]
		var c: Color = r[2]
		for x in range(x0, x1 + 1):
			img.set_pixel(x, i + 1, c)
	return img
