class_name EnemyHealthBar
extends Sprite3D
## A crisp world-space health bar that floats above a small enemy's model.
## No textures on disk: the bar is redrawn into a 64×10 image whenever the
## health changes, then billboarded toward the camera.

const W := 64
const H := 8

var max_hp := 1
var hp := 1
var _img: Image
var _tex: ImageTexture


func setup(maximum: int, current: int, height: float, px_size: float = 0.012) -> void:
	max_hp = maxi(1, maximum)
	hp = clampi(current, 0, max_hp)
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pixel_size = px_size
	position = Vector3(0, height, 0)
	render_priority = 2
	_img = Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)
	texture = _tex
	visible = false
	_redraw()


func set_hp(value: int) -> void:
	hp = clampi(value, 0, max_hp)
	_redraw()
	visible = hp > 0 and hp < max_hp


func _process(_delta: float) -> void:
	visible = hp > 0 and hp < max_hp


func _redraw() -> void:
	if _img == null or _tex == null:
		return
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# frame / backing
	for x in range(1, W - 1):
		_img.set_pixel(x, 1, Color(0.05, 0.04, 0.03, 0.75))
		_img.set_pixel(x, H - 2, Color(0.05, 0.04, 0.03, 0.75))
	for y in range(1, H - 1):
		_img.set_pixel(1, y, Color(0.05, 0.04, 0.03, 0.75))
		_img.set_pixel(W - 2, y, Color(0.05, 0.04, 0.03, 0.75))
	for y in range(2, H - 2):
		for x in range(2, W - 2):
			_img.set_pixel(x, y, Color(0.01, 0.012, 0.018, 0.55))

	# fill, cooling from ember to hot orange as it drains
	var col := Color(1.0, 0.82, 0.5, 0.96)
	if ratio <= 0.3:
		col = Color(1.0, 0.42, 0.26, 0.96)
	elif ratio <= 0.6:
		col = Color(1.0, 0.66, 0.36, 0.96)
	var span := W - 4
	var length := int(round(ratio * float(span)))
	for y in range(2, H - 2):
		for x in range(2, 2 + length):
			_img.set_pixel(x, y, col)
	if length > 0:
		var hi := Color(minf(col.r + 0.18, 1.0), minf(col.g + 0.12, 1.0), minf(col.b + 0.08, 1.0), 1.0)
		for x in range(2, 2 + length):
			_img.set_pixel(x, 2, hi)
		# quarter ticks
		for tick in [16, 32, 48]:
			if tick < 2 + length:
				for y in range(3, H - 2):
					_img.set_pixel(tick, y, Color(0.0, 0.0, 0.0, 0.35))
	_tex.update(_img)
