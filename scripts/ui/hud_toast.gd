class_name HudToast
extends Label
## Centered one-line toast used for lantern, boss and area messages.

var _tween: Tween


func setup(f: Font, fb: Font) -> void:
	name = "Toast"
	add_theme_font_override("font", fb)
	add_theme_font_size_override("font_size", 17)
	add_theme_color_override("font_color", Color(0.98, 0.86, 0.6))
	add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.9))
	add_theme_constant_override("outline_size", 4)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 152
	offset_bottom = 188
	modulate.a = 0.0


func show_text(value: String) -> void:
	text = value
	if _tween and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(1.8)
	_tween.tween_property(self, "modulate:a", 0.0, 0.6)


func clear() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
