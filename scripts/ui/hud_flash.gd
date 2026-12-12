class_name HudFlash
extends Control
## Full-screen hurt and lantern-burst flashes.

var _hurt: ColorRect
var _burst: ColorRect
var _hurt_tween: Tween
var _burst_tween: Tween


func setup() -> void:
	name = "FlashLayer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt = ColorRect.new()
	_hurt.color = Color(0.55, 0.06, 0.06, 0.0)
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt)
	_burst = ColorRect.new()
	_burst.color = Color(1.0, 0.84, 0.5, 0.0)
	_burst.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_burst)


func flash_hurt() -> void:
	if _hurt == null:
		return
	_hurt.color.a = 0.32
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(_hurt, "color:a", 0.0, 0.45)


func flash_burst() -> void:
	if _burst == null:
		return
	if _burst_tween and _burst_tween.is_valid():
		_burst_tween.kill()
	_burst.color = Color(1.0, 0.84, 0.5, 0.32)
	_burst_tween = create_tween()
	_burst_tween.tween_property(_burst, "color:a", 0.0, 0.35)


func reset() -> void:
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	if _burst_tween and _burst_tween.is_valid():
		_burst_tween.kill()
	if _hurt:
		_hurt.color.a = 0.0
	if _burst:
		_burst.color.a = 0.0
